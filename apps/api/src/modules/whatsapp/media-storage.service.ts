import { Inject, Injectable } from '@nestjs/common';
import { createClient, type SupabaseClient } from '@supabase/supabase-js';
import { ENV } from '../../config/config.module.js';
import type { Env } from '../../config/env.js';

export const CHAT_MEDIA_BUCKET = 'chat-media';

/** The private `chat-media` bucket (customers' voice notes, photos and videos), written with the secret key. */
@Injectable()
export class MediaStorageService {
  private client: SupabaseClient | undefined;

  constructor(@Inject(ENV) private readonly env: Env) {}

  get configured(): boolean {
    return Boolean(this.env.SUPABASE_URL && this.env.SUPABASE_SECRET_KEY);
  }

  /** Stores the file (replacing one at the same path, so a replayed job is harmless). */
  async upload(path: string, bytes: Buffer, contentType: string): Promise<void> {
    this.client ??= createClient(this.env.SUPABASE_URL!, this.env.SUPABASE_SECRET_KEY!, { auth: { persistSession: false, autoRefreshToken: false } });
    const { error } = await this.client.storage.from(CHAT_MEDIA_BUCKET).upload(path, bytes, { contentType, upsert: true });
    if (error) throw new Error(`storage upload failed: ${error.message}`);
  }
}
