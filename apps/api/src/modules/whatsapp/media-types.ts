// What the `chat-media` bucket accepts, and the biggest file we take for each kind of message (WhatsApp's own limits).
const MB = 1024 * 1024;

export const MEDIA_LIMIT_BYTES: Record<'voice' | 'image' | 'video', number> = { voice: 16 * MB, image: 5 * MB, video: 16 * MB };

const EXTENSIONS: Record<string, string> = {
  'audio/ogg': 'ogg',
  'audio/mpeg': 'mp3',
  'audio/mp4': 'm4a',
  'audio/aac': 'aac',
  'image/jpeg': 'jpg',
  'image/png': 'png',
  'image/webp': 'webp',
  'video/mp4': 'mp4',
};

/** `audio/ogg; codecs=opus` → `audio/ogg`. */
export const baseMimeType = (mime: string): string => mime.split(';')[0]!.trim().toLowerCase();

/** The file extension for an accepted type, or undefined for a type the bucket would refuse. */
export const extensionFor = (mime: string): string | undefined => EXTENSIONS[baseMimeType(mime)];
