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

/** Meta refused the message (invalid number, window closed, bad template...): sending again will not help. */
export class PermanentSendError extends Error {
  constructor(
    message: string,
    readonly code?: number,
  ) {
    super(message);
    this.name = 'PermanentSendError';
  }
}

export type MediaReference = { link: string; id?: never } | { id: string; link?: never };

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

  // -- Sending ---------------------------------------------------------------------------------------------------------

  /** `POST /{version}/{phone-number-id}/messages`: returns the `wamid` Meta gives the message. */
  async send(phoneNumberId: string, payload: Record<string, unknown>): Promise<string> {
    const base = this.env.WHATSAPP_GRAPH_BASE_URL.replace(/\/$/, '');
    const response = await fetch(`${base}/${this.env.WHATSAPP_GRAPH_VERSION}/${encodeURIComponent(phoneNumberId)}/messages`, {
      method: 'POST',
      headers: { authorization: `Bearer ${this.env.WHATSAPP_ACCESS_TOKEN}`, 'content-type': 'application/json' },
      body: JSON.stringify({ messaging_product: 'whatsapp', recipient_type: 'individual', ...payload }),
      signal: AbortSignal.timeout(20_000),
    });
    if (!response.ok) {
      const detail = (await response.json().catch(() => ({}))) as { error?: { message?: string; code?: number } };
      const message = `Graph API answered ${response.status}${detail.error?.message ? `: ${detail.error.message}` : ''}`;
      // 4xx other than « slow down » / « timeout »: the request itself is wrong. Anything else is worth another try.
      if (response.status >= 400 && response.status < 500 && ![408, 429].includes(response.status)) throw new PermanentSendError(message, detail.error?.code);
      throw new Error(message);
    }
    const json = (await response.json()) as { messages?: Array<{ id?: unknown }> };
    const wamid = json.messages?.[0]?.id;
    if (typeof wamid !== 'string') throw new Error('unexpected answer: no message id');
    return wamid;
  }

  sendText(phoneNumberId: string, to: string, body: string): Promise<string> {
    return this.send(phoneNumberId, { to, type: 'text', text: { body, preview_url: false } });
  }

  /** Reply buttons (3 at most) or a list (10 rows at most): what the customer taps comes back as an `interactive` message. */
  sendInteractive(phoneNumberId: string, to: string, body: string, choices: { type: 'buttons' | 'list'; button?: string; items: { id: string; title: string; description?: string }[] }): Promise<string> {
    const interactive =
      choices.type === 'buttons'
        ? { type: 'button', body: { text: body.slice(0, 1024) }, action: { buttons: choices.items.slice(0, 3).map((i) => ({ type: 'reply', reply: { id: i.id, title: i.title.slice(0, 20) } })) } }
        : {
            type: 'list',
            body: { text: body.slice(0, 1024) },
            action: { button: (choices.button ?? 'اختر').slice(0, 20), sections: [{ title: (choices.button ?? 'اختر').slice(0, 24), rows: choices.items.slice(0, 10).map((i) => ({ id: i.id, title: i.title.slice(0, 24), ...(i.description ? { description: i.description.slice(0, 72) } : {}) })) }] },
          };
    return this.send(phoneNumberId, { to, type: 'interactive', interactive });
  }

  sendImage(phoneNumberId: string, to: string, media: MediaReference, caption?: string): Promise<string> {
    return this.send(phoneNumberId, { to, type: 'image', image: { ...media, ...(caption ? { caption } : {}) } });
  }

  sendVideo(phoneNumberId: string, to: string, media: MediaReference, caption?: string): Promise<string> {
    return this.send(phoneNumberId, { to, type: 'video', video: { ...media, ...(caption ? { caption } : {}) } });
  }

  /** An approved template: the only message allowed outside the 24-hour window. */
  sendTemplate(phoneNumberId: string, to: string, name: string, language: string, components?: unknown[]): Promise<string> {
    return this.send(phoneNumberId, {
      to,
      type: 'template',
      template: { name, language: { code: language }, ...(components ? { components } : {}) },
    });
  }
}
