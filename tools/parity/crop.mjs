// usage: node crop.mjs <key> <x> <y> <w> <h> [scale]  -> test-results/parity/<key>.crop.png (prototype | Flutter)
import fs from 'node:fs';
import { PNG } from 'pngjs';
const [key, x, y, w, h, scale = '2'] = process.argv.slice(2);
const dir = 'test-results/parity/';
const [X, Y, W, H, S] = [x, y, w, h, scale].map(Number);
const out = new PNG({ width: (W * 2 + 4) * S, height: H * S });
out.data.fill(255);
['proto', 'flutter'].forEach((side, i) => {
  const img = PNG.sync.read(fs.readFileSync(`${dir}${key}.${side}.png`));
  for (let yy = 0; yy < H * S; yy++) for (let xx = 0; xx < W * S; xx++) {
    const sx = X + Math.floor(xx / S), sy = Y + Math.floor(yy / S);
    if (sx >= img.width || sy >= img.height) continue;
    const si = (sy * img.width + sx) * 4, di = (yy * out.width + xx + i * (W + 2) * S) * 4;
    for (let k = 0; k < 4; k++) out.data[di + k] = img.data[si + k];
  }
});
fs.writeFileSync(`${dir}${key}.crop.png`, PNG.sync.write(out));
