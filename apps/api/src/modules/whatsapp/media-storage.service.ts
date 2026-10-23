import { Inject, Injectable } from '@nestjs/common';
import { createClient, type SupabaseClient } from '@supabase/supabase-js';
import { ENV } from '../../config/config.module.js';
import type { Env } from '../../config/env.js';

export const CHAT_MEDIA_BUCKET = 'chat-media';
export const PRODUCT_MEDIA_BUCKET = 'product-media';

/** The private `chat-media` bucket (customers' voice notes, photos and videos), written with the secret key. */
@Injectable()
export class MediaStorageService {
  private client: SupabaseClient | undefined;

  constructor(@Inject(ENV) private readonly env: Env) {}

  get configured(): boolean {
    return Boolean(this.env.SUPABASE_URL && this.env.SUPABASE_SECRET_KEY);
  }

  private storage() {
    this.client ??= createClient(this.env.SUPABASE_URL!, this.env.SUPABASE_SECRET_KEY!, { auth: { persistSession: false, autoRefreshToken: false } });
    return this.client.storage;
  }

  /** Puts a copy of a jewel's photo or video (private `product-media` bucket) in the conversation's media, where the app reads it. */
  async copyProductMedia(fromPath: string, toPath: string): Promise<void> {
    const { error } = await this.storage().from(PRODUCT_MEDIA_BUCKET).copy(fromPath, toPath, { destinationBucket: CHAT_MEDIA_BUCKET });
    // A replayed turn finds the copy already there.
    if (error && !/already exists|duplicate/i.test(error.message)) throw new Error(`storage copy failed: ${error.message}`);
  }

  /** The bytes of a file of the conversation's media. */
  async download(path: string): Promise<Buffer> {
    const { data, error } = await this.storage().from(CHAT_MEDIA_BUCKET).download(path);
    if (error || !data) throw new Error(`storage download failed: ${error?.message ?? 'no data'}`);
    return Buffer.from(await data.arrayBuffer());
  }

  /** A short-lived link Meta can fetch the file from (the bucket is private). */
  async signedUrl(path: string, seconds = 600): Promise<string> {
    const { data, error } = await this.storage().from(CHAT_MEDIA_BUCKET).createSignedUrl(path, seconds);
    if (error || !data) throw new Error(`storage signed url failed: ${error?.message ?? 'no url'}`);
    return data.signedUrl;
  }

  /** Stores the file (replacing one at the same path, so a replayed job is harmless). */
  async upload(path: string, bytes: Buffer, contentType: string): Promise<void> {
    const { error } = await this.storage().from(CHAT_MEDIA_BUCKET).upload(path, bytes, { contentType, upsert: true });
    if (error) throw new Error(`storage upload failed: ${error.message}`);
  }
}
