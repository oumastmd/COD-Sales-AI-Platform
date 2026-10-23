// Fake Graph API: serves media descriptions and files like Meta does (a description with a temporary URL, then the bytes).
// The media id decides what happens, so a test names the case it wants.
import { createServer, type Server } from 'node:http';
import type { AddressInfo } from 'node:net';

const OGG = Buffer.concat([Buffer.from('OggS'), Buffer.alloc(60, 1)]);
const JPEG = Buffer.concat([Buffer.from([0xff, 0xd8, 0xff, 0xe0]), Buffer.alloc(60, 2), Buffer.from([0xff, 0xd9])]);
const MP4 = Buffer.concat([Buffer.alloc(4), Buffer.from('ftypmp42'), Buffer.alloc(60, 3)]);

interface Description {
  mime: string;
  bytes: Buffer;
  /** Size announced in the description (can differ from the file, to test the limits). */
  announced?: number;
}

function describe(mediaId: string): Description | undefined {
  if (mediaId.startsWith('media-gone')) return undefined;
  if (mediaId.startsWith('media-exe')) return { mime: 'application/x-msdownload', bytes: Buffer.alloc(10) };
  if (mediaId.startsWith('media-huge')) return { mime: 'image/jpeg', bytes: JPEG, announced: 30 * 1024 * 1024 };
  if (mediaId.startsWith('media-vid')) return { mime: 'video/mp4', bytes: MP4 };
  if (mediaId.startsWith('media-v')) return { mime: 'audio/ogg; codecs=opus', bytes: OGG };
  if (mediaId.startsWith('media-i')) return { mime: 'image/jpeg', bytes: JPEG };
  return { mime: 'image/jpeg', bytes: JPEG };
}

export interface FakeGraph {
  baseUrl: string;
  /** Graph requests received, `GET /v23.0/<id>` and `GET /files/<id>`. */
  requests: string[];
  /** Makes the next `count` requests for this media fail with a 500. */
  failNext(mediaId: string, count: number): void;
  close(): Promise<void>;
}

export async function startFakeGraph(expectedToken: string): Promise<FakeGraph> {
  const requests: string[] = [];
  const failures = new Map<string, number>();
  const server: Server = createServer((request, response) => {
    requests.push(`${request.method} ${request.url}`);
    if (request.headers.authorization !== `Bearer ${expectedToken}`) {
      response.writeHead(401).end(JSON.stringify({ error: { message: 'Invalid OAuth access token' } }));
      return;
    }
    const url = new URL(request.url ?? '/', 'http://localhost');
    const file = /^\/files\/(.+)$/.exec(url.pathname);
    const mediaId = decodeURIComponent((file ?? /^\/v[0-9.]+\/(.+)$/.exec(url.pathname))?.[1] ?? '');
    const remaining = failures.get(mediaId) ?? 0;
    if (remaining > 0) {
      failures.set(mediaId, remaining - 1);
      response.writeHead(500).end('{}');
      return;
    }
    const media = describe(mediaId);
    if (!media) {
      response.writeHead(404).end(JSON.stringify({ error: { message: 'Media not found' } }));
      return;
    }
    if (file) {
      response.writeHead(200, { 'content-type': media.mime.split(';')[0]!, 'content-length': media.bytes.length }).end(media.bytes);
      return;
    }
    const { port } = server.address() as AddressInfo;
    response.writeHead(200, { 'content-type': 'application/json' }).end(
      JSON.stringify({
        messaging_product: 'whatsapp',
        url: `http://127.0.0.1:${port}/files/${encodeURIComponent(mediaId)}`,
        mime_type: media.mime,
        sha256: 'sim',
        file_size: media.announced ?? media.bytes.length,
        id: mediaId,
      }),
    );
  });
  await new Promise<void>((resolve) => server.listen(0, '127.0.0.1', resolve));
  const { port } = server.address() as AddressInfo;
  return {
    baseUrl: `http://127.0.0.1:${port}`,
    requests,
    failNext: (mediaId, count) => void failures.set(mediaId, count),
    close: () => new Promise<void>((resolve) => server.close(() => resolve())),
  };
}
