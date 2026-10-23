import { afterAll, beforeAll, describe, expect, it } from 'vitest';
import { AiService } from '../../src/modules/ai/ai.service.js';
import { startBackend } from '../support/app.js';

describe('real OpenAI: the AI foundations', () => {
  let backend: Awaited<ReturnType<typeof startBackend>>;
  let ai: AiService;
  beforeAll(async () => {
    backend = await startBackend();
    ai = backend.get(AiService);
  });
  afterAll(async () => backend.stop());

  it('answers, reports its tokens and prices them', async () => {
    const result = await ai.generateText({ shopId: backend.shop.shopId, sandbox: true }, { prompt: 'Réponds par le seul mot : ok' });
    expect(result.value.text.toLowerCase()).toContain('ok');
    expect(result.usage.inputTokens).toBeGreaterThan(0);
    expect(result.usage.outputTokens).toBeGreaterThan(0);
    expect(result.costDh).toBeGreaterThan(0);
  });

  it('reports cached tokens when the start of the prompt repeats (cache needs 1024+ tokens)', async () => {
    // A fresh marker each run: OpenAI's server-side cache survives several minutes, so a fixed text would already be
    // cached by an earlier run and make the first call misleadingly cheap.
    const marker = `lot ${Date.now()}`;
    const fixed = Array.from({ length: 120 }, (_, i) => `Bijou ${i} (${marker}): bague plaquée, taille 54, prix ${100 + i} DH, en stock.`).join('\n');
    const ask = () => ai.generateText({ shopId: backend.shop.shopId, sandbox: true }, { system: `Catalogue:\n${fixed}`, prompt: 'Combien de bijoux ? Réponds par un nombre.' });
    const first = await ask();
    await new Promise((resolve) => setTimeout(resolve, 2000));
    const second = await ask();
    console.log('prompt tokens', first.usage.inputTokens, '→ cached on the second call', second.usage.cachedInputTokens, '| cost', first.costDh, '→', second.costDh);
    expect(first.usage.inputTokens).toBeGreaterThan(1024);
    expect(second.usage.cachedInputTokens).toBeGreaterThan(0);
    expect(second.costDh).toBeLessThan(first.costDh);
  });

  it('embeds with 1536 dimensions, like the database column', async () => {
    const result = await ai.embed({ shopId: backend.shop.shopId, sandbox: true }, ['bague en argent']);
    expect(result.value[0]).toHaveLength(1536);
  });
});
