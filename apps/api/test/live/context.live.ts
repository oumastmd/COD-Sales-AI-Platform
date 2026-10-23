import { afterAll, beforeAll, describe, expect, it } from 'vitest';
import { AiService } from '../../src/modules/ai/ai.service.js';
import { SalesContextService } from '../../src/modules/sales-agent/context/sales-context.service.js';
import { startBackend } from '../support/app.js';

const DEMO_SHOP = '2a7580a3-8fcd-5cc1-8872-7365679750d3';
const KHADIJA = '6c181216-816b-5af8-a474-b54ff4f0efe7';

describe('real OpenAI: the prompt of the demo shop', () => {
  let backend: Awaited<ReturnType<typeof startBackend>>;
  beforeAll(async () => {
    backend = await startBackend();
  });
  afterAll(async () => backend.stop());

  it('is long enough for the cache and is served from it on the second call', async () => {
    const context = await backend.get(SalesContextService).build(backend.database.db, DEMO_SHOP, KHADIJA);
    const ai = backend.get(AiService);
    const ask = () => ai.generateText({ shopId: DEMO_SHOP, sandbox: true }, { system: context.system, messages: context.messages, maxOutputTokens: 80 });
    const first = await ask();
    await new Promise((resolve) => setTimeout(resolve, 2000));
    const second = await ask();
    console.log('fixed part', context.system.length, 'characters;', first.usage.inputTokens, 'prompt tokens;', second.usage.cachedInputTokens, 'cached on the second call');
    console.log('answer:', second.value.text);
    expect(first.usage.inputTokens).toBeGreaterThan(1024);
    expect(second.usage.cachedInputTokens).toBeGreaterThan(900);
  });
});
