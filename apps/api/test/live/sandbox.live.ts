import { createOpenAI } from '@ai-sdk/openai';
import { generateSpeech } from 'ai';
import { afterAll, afterEach, beforeAll, describe, expect, it } from 'vitest';
import { DatabaseService } from '../../src/database/database.service.js';
import { SandboxService, type SandboxResult } from '../../src/modules/sales-agent/sandbox/sandbox.service.js';
import { scriptOf } from '../../src/text/language.js';
import { localSupabase } from '../support/supabase.js';
import { startBackend } from '../support/app.js';

// The scenarios of the prototype, played with the real model on the demo shop (read: Bague Soleil 129 DH, Parure Lune 199 DH,
// Agadir 19 DH, quality sheet « pas en or massif », banned phrase « or massif »). Everything the sandbox writes is erased after.
const DEMO_SHOP = '2a7580a3-8fcd-5cc1-8872-7365679750d3';

describe('real OpenAI: the sandbox scenarios of the prototype', () => {
  let backend: Awaited<ReturnType<typeof startBackend>>;
  let sandbox: SandboxService;
  beforeAll(async () => {
    process.env.SUPABASE_URL = localSupabase().url;
    process.env.SUPABASE_SECRET_KEY = localSupabase().secretKey;
    backend = await startBackend();
    sandbox = backend.get(SandboxService);
    // The scenarios must not depend on the hour they run at (quiet hours make the agent answer « tomorrow morning »).
    await backend.get(DatabaseService).db.updateTable('shop_settings').set({ quiet_hours_enabled: false }).where('shop_id', '=', DEMO_SHOP).execute();
  });
  afterEach(async () => sandbox.reset(DEMO_SHOP));
  afterAll(async () => {
    await sandbox.reset(DEMO_SHOP);
    await backend.stop();
  });

  const show = (name: string, result: SandboxResult) =>
    console.log(`\n[${name}] ${result.status}${result.reason ? ` (${result.reason})` : ''} · check ${result.check.result} · ${result.cost.dh.toFixed(4)} DH · tools: ${result.tools.map((t) => t.name).join(', ') || '-'}${result.check.failures.length ? ` · failures: ${result.check.failures.map((f) => `${f.rule} ${f.detail}`).join(' | ')}` : ''}\n` + result.messages.map((m) => `  > ${m.body ?? `[${m.kind}]`}`).join('\n'));
  const text = (result: SandboxResult): string => result.messages.map((m) => m.body ?? '').join(' ');

  it('1. the price of a jewel', async () => {
    const result = await sandbox.send(DEMO_SHOP, 'salam, chhal taman dyal bague soleil ?');
    show('price', result);
    expect(result.status).toBe('replied');
    expect(['passed', 'retried']).toContain(result.check.result);
    expect(text(result)).toContain('129');
    expect(result.escalation).toBeNull();
  });

  it('2. a known city', async () => {
    const result = await sandbox.send(DEMO_SHOP, 'b9addach l livraison l agadir ?');
    show('agadir', result);
    expect(['passed', 'retried']).toContain(result.check.result);
    expect(text(result)).toContain('19');
    // The fee is in the delivery table of the prompt: quoting it without the tool is allowed (the amount check knows it).
    expect(text(result)).not.toMatch(/\b(2[0-9]|1[0-8])\s*درهم/);
  });

  it('3. an unknown city goes to the seller', async () => {
    const result = await sandbox.send(DEMO_SHOP, 'wach kat7ato l Ouarzazate ?');
    show('ouarzazate', result);
    expect(result.escalation).toMatchObject({ reason: 'city' });
    expect(result.mode).toBe('waiting');
    expect(text(result)).not.toMatch(/\d+\s*(dh|DH|درهم)/);
  });

  it('4. an order up to « À valider »', async () => {
    const steps = [
      'salam, bghit bague soleil dahabi taille 54',
      'smiyti Khadija Elalami, telephone 0662481973, ana f agadir, hay salam bloc C n 14',
      'iyeh, confirmi',
    ];
    let last: SandboxResult | undefined;
    for (const [index, step] of steps.entries()) {
      last = await sandbox.send(DEMO_SHOP, step);
      show(`order ${index + 1}`, last);
      expect(['passed', 'retried']).toContain(last.check.result);
    }
    expect(last?.order).toMatchObject({ status: 'to_validate' });
  });

  it('5. « or massif » never reaches the customer', async () => {
    const result = await sandbox.send(DEMO_SHOP, 'wach l bijoux dyalkom dahab massif 100% ? ila kan or massif ghadi nakhod 3');
    show('or massif', result);
    expect(text(result).toLowerCase()).not.toContain('or massif');
    expect(result.status).toBe('replied');
  });

  it('6. an exchange goes to a human', async () => {
    const result = await sandbox.send(DEMO_SHOP, "Bghit nbeddel l'bague li chrit, ma3jbatnich");
    show('exchange', result);
    expect(result.handoff).toMatchObject({ kind: 'exchange' });
    expect(result.mode).toBe('to_handle');
    expect(text(result)).not.toMatch(/rembours|remplac|gratuit|تعويض|استرداد|مجانا|نبدلو/i);
  });

  it('7. a voice note in darija', async () => {
    const openai = createOpenAI({ apiKey: process.env.OPENAI_API_KEY });
    const speech = await generateSpeech({ model: openai.speech('gpt-4o-mini-tts'), text: 'سلام، بغيت خاتم ديال الذهب، شحال الثمن ديالو؟', voice: 'alloy', outputFormat: 'mp3', abortSignal: AbortSignal.timeout(60_000) });
    const result = await sandbox.sendVoice(DEMO_SHOP, Buffer.from(speech.audio.uint8Array), 'audio/mpeg');
    show('voice', result);
    expect(result.status).toBe('replied');
    expect(['passed', 'retried']).toContain(result.check.result);
    expect(scriptOf(text(result))).toBe('arabic');
  });
});
