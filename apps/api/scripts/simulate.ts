// Sends a fake WhatsApp webhook to the local API, signed like Meta does:
//   WHATSAPP_APP_SECRET=... npm run sim -- text "Salam, bch7al hadi ?"
//   npm run sim -- voice | image [caption] | video | location | ad <ad_external_id> [text] | status <wamid> <sent|delivered|read|failed>
// Settings (environment): WHATSAPP_APP_SECRET (required), SIM_URL (default http://127.0.0.1:3000),
// SIM_PHONE_NUMBER_ID (default: the demo channel), SIM_FROM (default 212612345678).
import * as meta from '../test/fake-meta/payloads.ts';

const secret = process.env.WHATSAPP_APP_SECRET;
if (!secret) {
  console.error('Set WHATSAPP_APP_SECRET (the same value as the API).');
  process.exit(1);
}
const url = new URL('/webhooks/whatsapp', process.env.SIM_URL ?? 'http://127.0.0.1:3000');
if (!['127.0.0.1', 'localhost'].includes(url.hostname)) {
  console.error('The simulator only talks to a local API.');
  process.exit(1);
}
const ctx: meta.SimContext = {
  phoneNumberId: process.env.SIM_PHONE_NUMBER_ID ?? '100000000000001',
  from: process.env.SIM_FROM ?? '212612345678',
  ...(process.env.SIM_NAME ? { profileName: process.env.SIM_NAME } : {}),
};

const [kind, ...args] = process.argv.slice(2);
const payload = (() => {
  switch (kind) {
    case 'text': return meta.text(ctx, args.join(' ') || 'Salam');
    case 'voice': return meta.voice(ctx);
    case 'image': return meta.image(ctx, args.join(' ') || undefined);
    case 'video': return meta.video(ctx);
    case 'location': return meta.location(ctx);
    case 'ad': return meta.adReply(ctx, args[0] ?? 'ad-demo', args.slice(1).join(' ') || undefined);
    case 'status': return meta.status(ctx, args[0] ?? '', (args[1] ?? 'delivered') as meta.SimStatus);
    default:
      console.error('Usage: npm run sim -- text|voice|image|video|location|ad|status ...');
      process.exit(1);
  }
})();

const { body, signature } = meta.sign(payload, secret);
const response = await fetch(url, { method: 'POST', headers: { 'content-type': 'application/json', 'x-hub-signature-256': signature }, body });
console.log(response.status, await response.text());
