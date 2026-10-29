import { appendFileSync } from 'node:fs';
import { afterAll, afterEach, beforeAll, describe, it } from 'vitest';
import { DatabaseService } from '../../src/database/database.service.js';
import { SandboxService, type SandboxResult } from '../../src/modules/sales-agent/sandbox/sandbox.service.js';
import { localSupabase } from '../support/supabase.js';
import { startBackend } from '../support/app.js';

// Whole conversations with the real model on the demo shop, printed for reading (prompt work, 28/10/2026). Run one with
// `npm run test:live -- test/live/conversation.live.ts -t "<name>"`. The checks that must hold are in fusha.live.ts.
const DEMO_SHOP = '2a7580a3-8fcd-5cc1-8872-7365679750d3';

/** A turn is a text, or a tap: `[title, id]` of a button or a row of a menu the AI sent. */
export const CONVERSATIONS: Record<string, (string | [string, string])[]> = {
  taps: ['Salamo alaykom', ['المنتجات', 'm:cats'], ['Bagues', 'TAP_FIRST_ROW'], ['Bague Soleil', 'TAP_FIRST_ROW'], ['اطلب الآن', 'TAP_FIRST_ROW'], 'smiti Salima, 0662481973, agadir hay salam rue 5, doré 54', ['تأكيد الطلب', 'confirm:yes']],
  owner: ['Salamo alaykom khoya', 'wash ba9i 3ndkom had l offre dyal l bague soleil', 'wash momkin t3tini tsawer dyal lba9a lowlaniya', 'wash momkin t9leb lia f google ana ma3jbnish hadshi'],
  french: ['Bonjour', "Vous avez quoi comme bijoux ?", 'Le collier, il coûte combien ?', 'Ok je le prends, je suis à Agadir'],
  offtopic: ['salam', 'chno rayk f lmatch dyal lbare7 ?', '3tini wahed recette dyal tajine', 'ok safi, chno 3ndkom ?'],
  name: ['salam, smiti Khadija', 'bghit chi cadeau l khti', 'chhal taman dyal parure ?'],
  haggle: ['salam bghit bague soleil', 'ghalia bzaf', 'nqes lia chwiya 3afak'],
  order: ['salam bghit bague soleil doré taille 54', 'smiti Salima, 0662481973, agadir hay salam rue 5', 'iyeh confirmi'],
};

describe('real OpenAI: whole conversations, printed', () => {
  let backend: Awaited<ReturnType<typeof startBackend>>;
  let sandbox: SandboxService;
  beforeAll(async () => {
    process.env.SUPABASE_URL = localSupabase().url;
    process.env.SUPABASE_SECRET_KEY = localSupabase().secretKey;
    backend = await startBackend();
    sandbox = backend.get(SandboxService);
    await backend.get(DatabaseService).db.updateTable('shop_settings').set({ quiet_hours_enabled: false }).where('shop_id', '=', DEMO_SHOP).execute();
  });
  afterEach(async () => sandbox.reset(DEMO_SHOP));
  afterAll(async () => {
    await sandbox.reset(DEMO_SHOP);
    await backend.stop();
  });

  const line = (r: SandboxResult) =>
    `${r.messages.map((m) => (m.kind === 'choices' ? `[menu: ${(m.body ?? '').replace(/\n/g, ' / ')} → ${((m.payload as { choices: { items: { title: string }[] } }).choices.items.map((i) => i.title)).join(' · ')}]` : m.body ? m.body.replace(/\n/g, ' / ') : `[${m.kind}]`)).join(' | ') || `(${r.status}${r.reason ? ` ${r.reason}` : ''})`}   {${r.check.result}${r.check.failures.length ? ` ${r.check.failures.map((f) => f.rule).join(',')}` : ''}; ${r.tools.map((t) => t.name).join(',') || '-'}}`;

  for (const [name, turns] of Object.entries(CONVERSATIONS)) {
    it(name, async () => {
      const out: string[] = [`\n===== ${name} =====`];
      let last: SandboxResult | undefined;
      for (const turn of turns) {
        // « TAP_FIRST_ROW »: the first choice of the last menu the AI sent (its ids change with every database).
        const [title, id] = typeof turn === 'string' ? [turn, undefined] : turn;
        const menu = [...(last?.messages ?? [])].reverse().find((m) => (m.payload as { choices?: unknown } | null)?.choices);
        const first = (menu?.payload as { choices?: { items: { id: string; title: string }[] } } | undefined)?.choices?.items[0];
        const replyId = id === 'TAP_FIRST_ROW' ? first?.id : id;
        const shown = id === 'TAP_FIRST_ROW' && first ? first.title : title;
        const result = await sandbox.send(DEMO_SHOP, shown, replyId);
        out.push(`C: ${shown}${replyId ? ` [tap ${replyId}]` : ''}`, `A: ${line(result)}`);
        last = result;
      }
      // Printed and, with CONVERSATION_OUT=<file>, written to a file (the live runner hides the console of passing tests).
      console.log(out.join('\n'));
      if (process.env.CONVERSATION_OUT) appendFileSync(process.env.CONVERSATION_OUT, `${out.join('\n')}\n`);
    }, 240_000);
  }
});
