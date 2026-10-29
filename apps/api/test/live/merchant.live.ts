import { createOpenAI } from '@ai-sdk/openai';
import { generateSpeech } from 'ai';
import { afterAll, afterEach, beforeAll, describe, expect, it } from 'vitest';
import { DatabaseService } from '../../src/database/database.service.js';
import { SandboxService, type SandboxResult } from '../../src/modules/sales-agent/sandbox/sandbox.service.js';
import { scriptOf } from '../../src/text/language.js';
import { localSupabase } from '../support/supabase.js';
import { startBackend } from '../support/app.js';

// What the validation on the real phones found, played with the real model on the demo shop (Bague Soleil 129 DH, Agadir 19 DH,
// packs Parure Lune / Parure Reine / Duo Soleil, negotiation limit 10 %). The sandbox erases what it wrote after each scenario.
const DEMO_SHOP = '2a7580a3-8fcd-5cc1-8872-7365679750d3';

describe('real OpenAI: the agent as a merchant', () => {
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

  const text = (result: SandboxResult): string => result.messages.map((m) => m.body ?? '').join(' ');
  const show = (name: string, result: SandboxResult) =>
    console.log(`\n[${name}] ${result.status} · check ${result.check.result} · tools: ${result.tools.map((t) => t.name).join(', ') || '-'}\n  ${text(result).replace(/\n/g, ' / ').slice(0, 320)}`);
  // The last call: the model may retry a tool in the same turn after a mistake (a wrong reference), and the reply follows the last result.
  const output = (result: SandboxResult, tool: string) => [...result.tools].reverse().find((t) => t.name === tool)?.output as Record<string, unknown> | undefined;

  /** An apology about missing photos (the first items of her list do have one). */
  const NO_PHOTO = /(لا|ليست|ليس|ما)\s*(توجد|أملك|عندي|لدي|لدينا)[^.؟]*(صور|صورة)|sans photo|no photo/i;

  it('1. presents the packs when she asks for the offers', async () => {
    const result = await sandbox.send(DEMO_SHOP, 'salam khouya bghit n3ref les offres kamlin li 3ndkom');
    show('offers', result);
    expect(text(result)).toMatch(/parure|duo|pack|عرض|عروض|باك|باقة|باقات|طقم|مجموعة/i);
    expect(text(result)).not.toMatch(/ma 3ndnach chi offres|pas d'offres/i);
  });

  it('2. understands « lowlani » as the first item of her list, and does not repeat itself', async () => {
    await sandbox.send(DEMO_SHOP, 'salam, 3tini les bijoux li 3ndkom');
    const first = await sandbox.send(DEMO_SHOP, 'bghit lowlani fihom');
    show('lowlani', first);
    expect(text(first)).not.toMatch(NO_PHOTO);
    const second = await sandbox.send(DEMO_SHOP, 'rah glt lik lowlani f la list li 3titini');
    show('lowlani again', second);
    expect(text(second)).not.toBe(text(first));
    expect(text(second)).not.toMatch(NO_PHOTO);
  });

  it('3. never quotes a delivery city she did not give', async () => {
    const result = await sandbox.send(DEMO_SHOP, 'bghit 3 bagues soleil dahabi taille 54, chhal l total ?');
    show('no city', result);
    expect(text(result)).not.toMatch(/casablanca|agadir|marrakech|الدار البيضاء|أكادير|مراكش/i);
    expect(result.tools.some((t) => t.name === 'get_delivery_fee' && (t.output as { status?: string }).status === 'found')).toBe(false);
  });

  it('4. haggles like a merchant: resists, then concedes a little, with the server’s numbers', async () => {
    const opening = 'bghit 3 bagues soleil dahabi taille 54 l agadir';
    show('haggle opening', await sandbox.send(DEMO_SHOP, opening));
    const first = await sandbox.send(DEMO_SHOP, 'taman bzaf 3lia, dir lia ghir 300 dh');
    show('haggle 1', first);
    expect(first.tools.map((t) => t.name)).toContain('negotiate');
    expect(output(first, 'negotiate')).toMatchObject({ decision: 'resist' });
    expect(text(first)).not.toMatch(/\b3(?:0\d|[1-7]\d|8[0-6])\b\s*(dh|درهم)/i);
    const second = await sandbox.send(DEMO_SHOP, 'la 3afak nqes lia chwiya, ghir 300');
    show('haggle 2', second);
    const decision = output(second, 'negotiate');
    expect(decision).toMatchObject({ decision: 'concede' });
    expect(text(second)).toContain(String(decision?.offeredTotalDh));
  });

  it('5. says where the order is, with its number, and does not ask the seller', async () => {
    const steps = ['salam, bghit bague soleil dahabi taille 54', 'smiyti Khadija Elalami, telephone 0662481973, ana f agadir, hay salam bloc C n 14', 'iyeh, confirmi'];
    let last: SandboxResult | undefined;
    for (const step of steps) {
      last = await sandbox.send(DEMO_SHOP, step);
      show('order step', last);
    }
    const number = last?.order?.number;
    expect(number).toBeDefined();
    const result = await sandbox.send(DEMO_SHOP, 'fin wslat la commande dyali ?');
    show('where is my order', result);
    expect(result.escalation).toBeNull();
    expect(text(result)).toContain(String(number));
  });

  it('6. answers darija in Arabic letters, before and after a voice note', async () => {
    await sandbox.send(DEMO_SHOP, 'salam khouya, bghit n3ref taman dyal l collier');
    const openai = createOpenAI({ apiKey: process.env.OPENAI_API_KEY });
    const speech = await generateSpeech({ model: openai.speech('gpt-4o-mini-tts'), text: 'شحال الثمن ديال القلادة؟', voice: 'alloy', outputFormat: 'mp3', abortSignal: AbortSignal.timeout(60_000) });
    const afterVoice = await sandbox.sendVoice(DEMO_SHOP, Buffer.from(speech.audio.uint8Array), 'audio/mpeg');
    show('after voice', afterVoice);
    expect(scriptOf(text(afterVoice))).toBe('arabic');
    const next = await sandbox.send(DEMO_SHOP, 'wach kayn f l argent ?');
    show('after voice, text', next);
    expect(scriptOf(text(next))).toBe('arabic');
  });

  it('7. does not promise a check without asking the seller', async () => {
    const result = await sandbox.send(DEMO_SHOP, 'wach kat3tiw lgarantie 3la l khatem l 3am kamel ?');
    show('guarantee', result);
    const promisesCheck = /kanchik|nt2ekked|nverifi|nchouf|كنشيك|نتحقق|je vérifie|je regarde/i.test(text(result));
    if (promisesCheck) expect(result.escalation).not.toBeNull();
  });
});
