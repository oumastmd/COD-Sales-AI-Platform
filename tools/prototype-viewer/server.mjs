// Local viewer for the Claude Design prototype in prototype/canvas.
// Listens on 127.0.0.1 only; serves the canvas files read-only plus a replacement support.js.
import { createServer } from 'node:http';
import { readFile } from 'node:fs/promises';
import { extname, join, resolve, sep } from 'node:path';
import { fileURLToPath } from 'node:url';

const HOST = '127.0.0.1';
const PORT = Number(process.env.PORT) || 4173;

const here = fileURLToPath(new URL('.', import.meta.url));
const repo = resolve(here, '..', '..');

const FILES = new Map([
  ['/', join(here, 'index.html')],
  ['/canvas/support.js', join(here, 'support.js')],
]);
const DIRS = [
  ['/canvas/', join(repo, 'prototype', 'canvas')],
  ['/screenshots/', join(repo, 'prototype', 'screenshots')],
];
const TYPES = {
  '.html': 'text/html; charset=utf-8',
  '.js': 'text/javascript; charset=utf-8',
  '.json': 'application/json; charset=utf-8',
  '.png': 'image/png',
  '.svg': 'image/svg+xml',
};

function resolvePath(pathname) {
  if (FILES.has(pathname)) return FILES.get(pathname);
  for (const [prefix, dir] of DIRS) {
    if (!pathname.startsWith(prefix)) continue;
    const file = resolve(dir, '.' + pathname.slice(prefix.length - 1));
    return file.startsWith(dir + sep) ? file : null;
  }
  return null;
}

const server = createServer(async (req, res) => {
  if (req.method !== 'GET' && req.method !== 'HEAD') {
    res.writeHead(405).end();
    return;
  }
  let pathname;
  try {
    pathname = decodeURIComponent(new URL(req.url, `http://${HOST}`).pathname);
  } catch {
    res.writeHead(400).end();
    return;
  }
  const file = resolvePath(pathname);
  if (!file) {
    res.writeHead(404).end('Not found');
    return;
  }
  try {
    const body = await readFile(file);
    res.writeHead(200, { 'Content-Type': TYPES[extname(file)] || 'application/octet-stream', 'Cache-Control': 'no-store' });
    res.end(req.method === 'HEAD' ? undefined : body);
  } catch {
    res.writeHead(404).end('Not found');
  }
});

server.listen(PORT, HOST, () => {
  console.log(`Prototype viewer: http://${HOST}:${PORT}/`);
});
