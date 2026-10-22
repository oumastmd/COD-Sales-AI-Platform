// Runs the data part of the prototype (prototype/canvas/Main.dc.html) in a Node sandbox and writes
// its initial state as JSON, so the Flutter mock data (apps/app/lib/data/mock) can be checked
// value by value against the original. Read-only on prototype/.
//
//   node export-data.mjs   (or: npm run export-data)
import { readFileSync, writeFileSync, mkdirSync } from 'node:fs';
import { dirname, join } from 'node:path';
import { fileURLToPath } from 'node:url';
import vm from 'node:vm';

const root = join(dirname(fileURLToPath(import.meta.url)), '..', '..');
const html = readFileSync(join(root, 'prototype', 'canvas', 'Main.dc.html'), 'utf8');

const start = html.indexOf('>', html.indexOf('data-dc-script')) + 1;
const end = html.indexOf('</script>', start);
const script = html.slice(start, end);
const data = script.slice(0, script.indexOf('class Component extends DCLogic'));

const exported = `${data}
;({ initState, CU, ADS, COSTS, QUALITY0, BANNED0, NOW, fmtNum, dh, dh2, hhmm, rnd })`;
const P = vm.runInNewContext(exported, {}, { filename: 'Main.dc.html' });
const s = P.initState();

const samples = [0, 7, 19, 129, 1024, 1500, 2086, 12345.5, 1.35, 0.21, -42, 1234567];
const out = {
  now: P.NOW,
  rnd: [0, 1, 2, 3, 40, 90, 117, 9999].map((i) => [i, P.rnd(i)]),
  formats: {
    fmtNum: samples.map((n) => [n, P.fmtNum(n)]),
    dh: samples.map((n) => [n, P.dh(n)]),
    dh2: [0, 1.35, 6.1, 24.3, 1234.5].map((n) => [n, P.dh2(n)]),
    hhmm: [0, 59, 1302, 1440 + 72, -1].map((m) => [m, P.hhmm(m)]),
  },
  products: s.products,
  cities: s.cities,
  customers: Object.values(P.CU),
  ads: P.ADS,
  couriers: s.couriers,
  orders: s.orders,
  conversations: s.convs,
  escalations: s.escs,
  human: s.human,
  learned: s.learned,
  quality: P.QUALITY0,
  banned: P.BANNED0,
  policy: s.policy,
  costs: P.COSTS,
  packs: s.packs,
  offers: s.offers,
  settings: s.settings,
  activity: s.activity,
};

const target = join(root, 'apps', 'app', 'test', 'fixtures', 'prototype_data.json');
mkdirSync(dirname(target), { recursive: true });
writeFileSync(target, JSON.stringify(out, null, 1) + '\n');
console.log(`${target}: ${s.products.length} products, ${s.convs.length} conversations, ${s.orders.length} orders, ${P.COSTS.length} days`);
