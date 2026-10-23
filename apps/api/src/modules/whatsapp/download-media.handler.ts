import { Injectable, Logger, type OnModuleInit } from '@nestjs/common';
import { sql } from 'kysely';
import { DatabaseService } from '../../database/database.service.js';
import type { JobHandler } from '../../queue/job-handler.js';
import { QueueService } from '../../queue/queue.service.js';
import { GraphClient, PermanentMediaError } from './graph-client.js';
import { MediaStorageService } from './media-storage.service.js';
import { TRANSCRIBE_QUEUE } from '../transcription/queues.js';
import { MEDIA_LIMIT_BYTES, baseMimeType, extensionFor } from './media-types.js';

export const DOWNLOAD_MEDIA_QUEUE = 'download-media';
export const DOWNLOAD_MEDIA_FAILED_QUEUE = 'download-media-failed';

interface MediaJob {
  messageId: string;
}

/** Writes why a message has no file (visible in the message payload), keeping everything else. */
async function markMediaError(database: DatabaseService, messageId: string, reason: string): Promise<void> {
  await database.db
    .updateTable('messages')
    .set({ payload: sql`payload || ${JSON.stringify({ media_error: reason })}::jsonb` })
    .where('id', '=', messageId)
    .where('media_path', 'is', null)
    .execute();
}

/**
 * Fetches the voice note, photo or video of a message from Meta and stores it in `chat-media`
 * (`<shop_id>/<conversation_id>/<message_id>.<ext>`). Replayed, it does nothing once the file is there.
 */
@Injectable()
export class DownloadMediaHandler implements JobHandler<MediaJob>, OnModuleInit {
  private readonly logger = new Logger(DownloadMediaHandler.name);
  readonly queue = DOWNLOAD_MEDIA_QUEUE;
  readonly queueOptions = { deadLetter: DOWNLOAD_MEDIA_FAILED_QUEUE } as const;

  constructor(
    private readonly database: DatabaseService,
    private readonly graph: GraphClient,
    private readonly storage: MediaStorageService,
    private readonly jobs: QueueService,
  ) {}

  onModuleInit(): void {
    this.jobs.register(this);
  }

  async handle({ messageId }: MediaJob): Promise<void> {
    const message = await this.database.db
      .selectFrom('messages')
      .select(['id', 'shop_id', 'conversation_id', 'kind', 'media_path', 'payload'])
      .where('id', '=', messageId)
      .executeTakeFirst();
    if (!message || message.media_path) return;
    const payload = message.payload as { wa_media_id?: string | null };
    if (!payload.wa_media_id || (message.kind !== 'voice' && message.kind !== 'image' && message.kind !== 'video')) return;

    try {
      const info = await this.graph.mediaInfo(payload.wa_media_id);
      const extension = extensionFor(info.mimeType);
      if (!extension) throw new PermanentMediaError(`media type not accepted (${baseMimeType(info.mimeType)})`);
      const limit = MEDIA_LIMIT_BYTES[message.kind];
      if (info.fileSize !== undefined && info.fileSize > limit) throw new PermanentMediaError('the media is too large');
      const bytes = await this.graph.download(info.url, limit);
      const path = `${message.shop_id}/${message.conversation_id}/${message.id}.${extension}`;
      await this.storage.upload(path, bytes, baseMimeType(info.mimeType));
      await this.database.db
        .updateTable('messages')
        .set({ media_path: path, payload: sql`payload - 'media_error'` })
        .where('id', '=', message.id)
        .execute();
      // A voice note is read as soon as it is stored (the agent waits for it).
      if (message.kind === 'voice') await this.jobs.enqueue(TRANSCRIBE_QUEUE, { messageId: message.id });
    } catch (error) {
      if (!(error instanceof PermanentMediaError)) throw error; // retried, then handed to the failed queue
      this.logger.warn(`message ${messageId}: ${error.message}`);
      await markMediaError(this.database, messageId, error.message);
    }
  }
}

/** The retries are over: the message stays without its file and says so. */
@Injectable()
export class DownloadMediaFailedHandler implements JobHandler<MediaJob>, OnModuleInit {
  private readonly logger = new Logger(DownloadMediaFailedHandler.name);
  readonly queue = DOWNLOAD_MEDIA_FAILED_QUEUE;
  // No retry here and a long retention: this is where a person looks.
  readonly queueOptions = { retryLimit: 0 } as const;

  constructor(
    private readonly database: DatabaseService,
    private readonly jobs: QueueService,
  ) {}

  onModuleInit(): void {
    this.jobs.register(this);
  }

  async handle({ messageId }: MediaJob): Promise<void> {
    this.logger.error(`message ${messageId}: media download failed after all retries`);
    await markMediaError(this.database, messageId, 'download failed after several attempts');
  }
}
