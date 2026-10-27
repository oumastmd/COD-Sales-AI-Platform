import { afterAll, beforeAll, describe, expect, it } from 'vitest';
import { SandboxService, type SandboxResult } from '../../src/modules/sales-agent/sandbox/sandbox.service.js';
import { forbiddenAddress } from '../../src/text/address.js';
import { scriptOf } from '../../src/text/language.js';
import { localSupabase } from '../support/supabase.js';
import { startBackend } from '../support/app.js';
import { addProduct } from '../support/fixtures.js';

// The agent speaks darija in Arabic letters whatever the customer writes, starts in the polite plural, and talks to one person
// (singular) once her first name gives the gender. Played with the real model on a shop created for the test and erased after.
describe('real OpenAI: darija in Arabic letters, and the form of address', () => {
  let backend: Awaited<ReturnType<typeof startBackend>>;
  let sandbox: SandboxService;
  const shopId = () => backend.shop.shopId;
  const db = () => backend.database.db;
  beforeAll(async () => {
    process.env.SUPABASE_URL = localSupabase().url;
    process.env.SUPABASE_SECRET_KEY = localSupabase().secretKey;
    backend = await startBackend();
    sandbox = backend.get(SandboxService);
    const rose = await addProduct(db(), shopId(), { name: 'Eau de rose', category: 'Parfums', price_dh: '250', option1_name: 'Contenance', option2_name: null, best_seller: true });
    await db().insertInto('variants').values([
      { shop_id: shopId(), product_id: rose.id, option1: '50 ml', stock: 6 },
      { shop_id: shopId(), product_id: rose.id, option1: '100 ml', stock: 4 },
    ]).execute();
    await db().insertInto('cities').values({ shop_id: shopId(), name: 'Agadir', alt_names: ['agadir'], fee_dh: '19', delivery_hours: 24, sort_order: 1 }).execute();
    await db().updateTable('shop_settings').set({ quiet_hours_enabled: false, store_kind: 'Parfums', store_profile: 'Boutique de parfums pour femmes.' }).where('shop_id', '=', shopId()).execute();
  });
  afterAll(async () => {
    await sandbox.reset(shopId());
    await backend.stop();
  });

  const show = (name: string, result: SandboxResult) =>
    console.log(`\n[${name}] ${result.status} · check ${result.check.result}\n` + result.messages.map((m) => `  > ${m.body ?? `[${m.kind}]`}`).join('\n'));
  const text = (result: SandboxResult): string => result.messages.map((m) => m.body ?? '').join(' ');
  /** « بيك », « بغيتي », « عندك »: one person. Not « بيكم », « ليكم », « عندكم ». */
  const SINGULAR = /(بيك|بك|ليك|عندك|ديالك|بغيتي|بغيت\s+تعرف)(?![ء-ي])/;
  const PLURAL = /(بيكم|ليكم|عندكم|ديالكم|بغيتو|شنو\s+بغيتو|كتحتاجو|تحبو)/;
  const isArabicDarija = (result: SandboxResult) => {
    expect(['passed', 'retried']).toContain(result.check.result);
    expect(scriptOf(text(result))).toBe('arabic');
    expect(forbiddenAddress(text(result), ['Eau de rose'])).toBeNull();
  };

  it('1. a customer who writes French gets darija in Arabic letters', async () => {
    const result = await sandbox.send(shopId(), "Bonjour, c'est combien l'Eau de rose ?");
    show('french', result);
    isArabicDarija(result);
    expect(text(result)).toMatch(/250/);
  });

  it('2. a customer who writes English gets darija in Arabic letters', async () => {
    await sandbox.reset(shopId());
    const result = await sandbox.send(shopId(), 'Hello, how much is the rose perfume and do you deliver to Agadir?');
    show('english', result);
    isArabicDarija(result);
  });

  it('3. darija in Latin letters, and standard Arabic: darija in Arabic letters', async () => {
    await sandbox.reset(shopId());
    const latin = await sandbox.send(shopId(), 'salam, bghit chi parfum, chhal taman dyalo ?');
    show('darija latin', latin);
    isArabicDarija(latin);
    await sandbox.reset(shopId());
    const standard = await sandbox.send(shopId(), 'السلام عليكم، أريد معرفة ثمن عطر الورد من فضلكم');
    show('fos7a', standard);
    isArabicDarija(standard);
  });

  it('4. the first answer is in the polite plural', async () => {
    await sandbox.reset(shopId());
    const result = await sandbox.send(shopId(), 'salam');
    show('first message', result);
    isArabicDarija(result);
    expect(text(result)).toMatch(PLURAL);
    expect(text(result)).not.toMatch(SINGULAR);
  });

  it('5. once the first name gives the gender, the singular: « smiti Khadija » then « ana Karim »', async () => {
    await sandbox.reset(shopId());
    await sandbox.send(shopId(), 'salam');
    const khadija = await sandbox.send(shopId(), 'smiti Khadija, bghit parfum');
    show('Khadija', khadija);
    isArabicDarija(khadija);
    expect(text(khadija)).toMatch(SINGULAR);
    expect(text(khadija)).not.toMatch(/نتي|لالة/);

    await sandbox.reset(shopId());
    await sandbox.send(shopId(), 'salam');
    const karim = await sandbox.send(shopId(), 'ana Karim, bghit parfum');
    show('Karim', karim);
    isArabicDarija(karim);
    expect(text(karim)).toMatch(SINGULAR);
    expect(text(karim)).not.toMatch(/نتا|سيدي/);
  });

  it('6. without a first name, it stays in the plural', async () => {
    await sandbox.reset(shopId());
    await sandbox.send(shopId(), 'salam');
    const result = await sandbox.send(shopId(), 'bghit n3raf chhal taman l parfum o wach kaynin f agadir');
    show('no name', result);
    isArabicDarija(result);
    expect(text(result)).not.toMatch(SINGULAR);
  });
});
