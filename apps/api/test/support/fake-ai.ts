import { MockEmbeddingModelV4, MockLanguageModelV4 } from 'ai/test';
import type { EmbeddingModel, LanguageModel } from 'ai';
import { AiProvider } from '../../src/modules/ai/ai-provider.js';

export interface FakeUsage {
  input: number;
  cached?: number;
  output: number;
}

/** What the fake model answers once: some text, or tool calls, with the tokens it "used". */
export type FakeReply = { text: string; usage: FakeUsage } | { toolCalls: { name: string; input: unknown }[]; usage: FakeUsage };

function usageOf({ input, cached = 0, output }: FakeUsage) {
  return {
    inputTokens: { total: input, noCache: input - cached, cacheRead: cached, cacheWrite: undefined },
    outputTokens: { total: output, text: output, reasoning: undefined },
  };
}

/**
 * The AI provider of the tests: the SDK's fake models replay written replies, nothing goes to OpenAI. `calls` keeps what the
 * agent sent to the model (to check the prompt).
 */
export class FakeAiProvider extends AiProvider {
  replies: FakeReply[] = [];
  calls: unknown[] = [];
  embeddingTokens = 10;
  /** Vector of a text; the default is a unit vector made from its length, enough to count calls. */
  embed: (value: string) => number[] = (value) => [value.length, 1];
  private model: MockLanguageModelV4 | undefined;

  override languageModel(): LanguageModel {
    this.model ??= new MockLanguageModelV4({
      doGenerate: async (options) => {
        this.calls.push(options);
        const reply = this.replies.shift();
        if (!reply) throw new Error('The fake model has no reply left');
        const usage = usageOf(reply.usage);
        if ('text' in reply) {
          return { content: [{ type: 'text', text: reply.text }], finishReason: { unified: 'stop', raw: 'stop' }, usage, warnings: [] };
        }
        return {
          content: reply.toolCalls.map((call, index) => ({ type: 'tool-call' as const, toolCallId: `call-${index}`, toolName: call.name, input: JSON.stringify(call.input) })),
          finishReason: { unified: 'tool-calls', raw: 'tool_calls' },
          usage,
          warnings: [],
        };
      },
    });
    return this.model;
  }

  override embeddingModel(): EmbeddingModel {
    return new MockEmbeddingModelV4({
      maxEmbeddingsPerCall: 100,
      doEmbed: async ({ values }) => ({ embeddings: values.map((v) => this.embed(v)), usage: { tokens: this.embeddingTokens }, warnings: [] }),
    });
  }
}
