import { Inject, Injectable } from '@nestjs/common';
import { ENV } from '../../config/config.module.js';
import type { Env } from '../../config/env.js';

/** A failure retrying cannot fix (expired media, wrong type, too large): the job stops and the message is marked. */
export class PermanentMediaError extends Error {
  constructor(message: string) {
    super(message);
    this.name = 'PermanentMediaError';
  }
}

export interface MediaInfo {
  url: string;
  mimeType: string;
  fileSize: number | undefined;
}

// Where Meta serves media from (the download URL it returns is only followed if it points here, or to the Graph API itself).
const META_MEDIA_HOSTS = /(^|\.)(fbcdn\.net|facebook\.com|fbsbx\.com|whatsapp\.net)$/;

/** The Graph API of WhatsApp Cloud. Its address is configurable: Meta itself, or the local simulator. */
@Injectable()
export class GraphClient {
  constructor(@Inject(ENV) private readonly env: Env) {}

  get configured(): boolean {
    return Boolean(this.env.WHATSAPP_ACCESS_TOKEN);
  }

  /** `GET /{version}/{media-id}`: the temporary download URL of a media. */
  async mediaInfo(mediaId: string): Promise<MediaInfo> {
    const base = this.env.WHATSAPP_GRAPH_BASE_URL.replace(/\/$/, '');
    const response = await this.get(`${base}/${this.env.WHATSAPP_GRAPH_VERSION}/${encodeURIComponent(mediaId)}`);
    const json = (await response.json()) as { url?: unknown; mime_type?: unknown; file_size?: unknown };
    if (typeof json.url !== 'string' || typeof json.mime_type !== 'string') throw new Error('unexpected media description');
    return { url: json.url, mimeType: json.mime_type, fileSize: typeof json.file_size === 'number' ? json.file_size : undefined };
  }

  /** Downloads the bytes, refusing to follow a URL that is not Meta's (nor the configured Graph address), or a file over `maxBytes`. */
  async download(url: string, maxBytes: number): Promise<Buffer> {
    const target = new URL(url);
    const graph = new URL(this.env.WHATSAPP_GRAPH_BASE_URL);
    const sameOrigin = target.origin === graph.origin;
    if (!sameOrigin && !(target.protocol === 'https:' && META_MEDIA_HOSTS.test(target.hostname))) {
      throw new PermanentMediaError('the media URL is not served by Meta');
    }
    const response = await this.get(target.toString());
    const declared = Number(response.headers.get('content-length') ?? 0);
    if (declared > maxBytes) throw new PermanentMediaError('the media is too large');
    const bytes = Buffer.from(await response.arrayBuffer());
    if (bytes.length > maxBytes) throw new PermanentMediaError('the media is too large');
    return bytes;
  }

  private async get(url: string): Promise<Response> {
    const response = await fetch(url, {
      headers: { authorization: `Bearer ${this.env.WHATSAPP_ACCESS_TOKEN}` },
      signal: AbortSignal.timeout(20_000),
    });
    // Gone or never existed: asking again will not change that. Anything else (5xx, 429, network) is retried.
    if (response.status === 404 || response.status === 410) throw new PermanentMediaError('the media no longer exists');
    if (!response.ok) throw new Error(`Graph API answered ${response.status}`);
    return response;
  }
}
