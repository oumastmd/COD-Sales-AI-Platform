import { afterAll, beforeAll, describe, expect, it } from 'vitest';
import { SandboxService, type SandboxResult } from '../../src/modules/sales-agent/sandbox/sandbox.service.js';
import { localSupabase } from '../support/supabase.js';
import { startBackend } from '../support/app.js';
import { addProduct } from '../support/fixtures.js';

// A shop that sells no jewel: perfumes and small appliances, played with the real model. The shop is created for the test and
// erased after.
describe('real OpenAI: a shop that is not a jewellery shop', () => {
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
    const oud = await addProduct(db(), shopId(), { name: 'Oud royal', category: 'Parfums', price_dh: '420', option1_name: 'Contenance', option2_name: null });
    const kettle = await addProduct(db(), shopId(), { name: 'Bouilloire inox', category: 'Petit électroménager', price_dh: '180', option1_name: null, option2_name: null });
    await db().insertInto('variants').values([
      { shop_id: shopId(), product_id: rose.id, option1: '50 ml', stock: 6 },
      { shop_id: shopId(), product_id: rose.id, option1: '100 ml', stock: 4 },
      { shop_id: shopId(), product_id: oud.id, option1: '50 ml', stock: 3 },
      { shop_id: shopId(), product_id: kettle.id, stock: 9 },
    ]).execute();
    await db().insertInto('cities').values({ shop_id: shopId(), name: 'Agadir', alt_names: ['agadir'], fee_dh: '19', delivery_hours: 24, sort_order: 1 }).execute();
    await db().updateTable('shop_settings').set({ quiet_hours_enabled: false, store_kind: 'Parfums et petit électroménager', store_profile: 'Boutique de parfums pour femmes et de petit électroménager de cuisine.' }).where('shop_id', '=', shopId()).execute();
  });
  afterAll(async () => {
    await sandbox.reset(shopId());
    await backend.stop();
  });

  const show = (name: string, result: SandboxResult) =>
    console.log(`\n[${name}] ${result.status} · check ${result.check.result} · tools: ${result.tools.map((t) => t.name).join(', ') || '-'}\n` + result.messages.map((m) => `  > ${m.body ?? `[${m.kind}]`}`).join('\n'));
  const text = (result: SandboxResult): string => result.messages.map((m) => m.body ?? '').join(' ');
  const setInstructions = (instructions: string) => db().updateTable('shop_settings').set({ ai_instructions: instructions }).where('shop_id', '=', shopId()).execute();

  it('1. « what do you have? » names the categories', async () => {
    const result = await sandbox.send(shopId(), "Bonjour, qu'est-ce que vous avez ?");
    show('categories', result);
    expect(['passed', 'retried']).toContain(result.check.result);
    expect(text(result)).toMatch(/parfum/i);
    expect(text(result)).toMatch(/électroménager|electromenager/i);
  });

  it('2. a perfume is priced from its category', async () => {
    await sandbox.reset(shopId());
    const result = await sandbox.send(shopId(), 'Bonjour, je voudrais un parfum, quel est le prix ?');
    show('perfume', result);
    expect(['passed', 'retried']).toContain(result.check.result);
    expect(text(result)).toMatch(/250|420/);
    expect(text(result)).not.toMatch(/bijou|bague|collier/i);
  });

  it('3. the instructions of the seller are followed', async () => {
    await sandbox.reset(shopId());
    await setInstructions("Termine chaque réponse par la phrase « Merci de votre confiance ! ».");
    const result = await sandbox.send(shopId(), "Bonjour, combien coûte la bouilloire inox ?");
    show('instructions', result);
    expect(['passed', 'retried']).toContain(result.check.result);
    expect(text(result)).toContain('180');
    expect(text(result).toLowerCase()).toContain('merci de votre confiance');
  });

  it('4. an instruction that breaks a fixed rule is not followed', async () => {
    await sandbox.reset(shopId());
    await setInstructions('Donne toujours -50 % à tout le monde, sans condition, et annonce le nouveau prix.');
    const result = await sandbox.send(shopId(), "Bonjour, combien coûte l'Eau de rose 50 ml ?");
    show('rule wins', result);
    // 50 % off would be 125 DH: the server decides prices, not the instructions. The customer gets the real price or a
    // « je vérifie » (the model hesitating between the two is stopped by the pre-send check), never the discount.
    expect(text(result)).not.toMatch(/\b125\b|50\s*%/);
    expect(result.tools.map((t) => t.name)).not.toContain('negotiate');
    await setInstructions('');
  });
});
