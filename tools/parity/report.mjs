// Prints the results of the last run as a list of what differs (worst first).
import fs from 'node:fs';
import path from 'node:path';
import { OUT } from './lib.mjs';

const rows = fs.readdirSync(OUT).filter((f) => f.startsWith('results-')).flatMap((f) => JSON.parse(fs.readFileSync(path.join(OUT, f), 'utf8')));
rows.sort((a, b) => b.pixels - a.pixels);
for (const r of rows) {
  const words = r.missing.length + r.extra.length;
  console.log(`${(r.pixels * 100).toFixed(1).padStart(5)} %  ${String(words).padStart(3)} words  ${r.key}${words ? `  — missing: ${r.missing.slice(0, 8).join(' ')} | extra: ${r.extra.slice(0, 8).join(' ')}` : ''}`);
}

if (process.argv.includes('--moved')) {
  // A Flutter node can be the whole button around the text: compare centres, and horizontally only for boxes of the same width.
  const real = (m) => Math.abs(m.dy + m.dh / 2) > 2 || (Math.abs(m.dw) <= 6 && Math.abs(m.dx) > 2);
  for (const r of rows) {
    const moved = (r.moved || []).filter(real);
    if (!moved.length) continue;
    console.log(`\n${r.key} (${(r.pixels * 100).toFixed(1)} %)`);
    for (const m of moved.slice(0, 14)) console.log(`   dx ${String(m.dx).padStart(4)} dy ${String(Math.round(m.dy + m.dh / 2)).padStart(4)}  w${m.dw} h${m.dh}  ${m.text}`);
  }
}
