import { MockEmbeddingModelV4, MockLanguageModelV4, MockTranscriptionModelV4 } from 'ai/test';
import type { EmbeddingModel, LanguageModel, TranscriptionModel } from 'ai';
import { normalizeText } from '../../src/text/normalize.js';
import type { Env } from '../../src/config/env.js';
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
const DEFAULT_MODELS = { AI_MODEL: 'gpt-4o-mini', AI_TRANSCRIBE_MODEL: 'gpt-4o-mini-transcribe', AI_EMBEDDING_MODEL: 'text-embedding-3-small' };

/** A text as a unit vector of 1536 dimensions: each word lights up one dimension (hashed). */
export function bagOfWords(text: string): number[] {
  const vector = new Array<number>(1536).fill(0);
  for (const word of normalizeText(text).split(' ').filter(Boolean)) {
    let hash = 2166136261;
    for (const char of word) hash = Math.imul(hash ^ char.charCodeAt(0), 16777619);
    vector[Math.abs(hash) % 1536] = (vector[Math.abs(hash) % 1536] ?? 0) + 1;
  }
  const norm = Math.sqrt(vector.reduce((sum, v) => sum + v * v, 0)) || 1;
  return vector.map((v) => v / norm);
}

export class FakeAiProvider extends AiProvider {
  constructor(env: Pick<Env, 'AI_MODEL' | 'AI_TRANSCRIBE_MODEL' | 'AI_EMBEDDING_MODEL'> = DEFAULT_MODELS) {
    super(env as Env);
  }

  replies: FakeReply[] = [];
  calls: unknown[] = [];
  /** What the fake speech-to-text hears, one entry per voice note. */
  transcripts: { text: string; durationInSeconds?: number }[] = [];
  transcribeCalls = 0;
  /** Answer the background jobs that write in another language on their own, without using the scripted replies (for tests that run the real queue). */
  autoTranslate = false;
  /** Answer the supervisor's one-word tone check on its own (« calme »), without using the scripted replies. */
  autoTone = false;
  embeddingTokens = 10;
  /** Runs before each model call (to simulate the world moving while the model thinks). */
  beforeReply: (() => Promise<void>) | undefined;
  embedCalls = 0;
  /** Vector of a text (1536 dimensions, like the database): a bag of its words, so texts that share words are close. */
  embed: (value: string) => number[] = bagOfWords;
  private model: MockLanguageModelV4 | undefined;

  override languageModel(): LanguageModel {
    this.model ??= new MockLanguageModelV4({
      doGenerate: async (options) => {
        // The background jobs that write in another language (Arabic text of a question, darija versions of a learned question, a
        // Latin-letter darija customer in Arabic letters) take no scripted reply.
        const asked = this.autoTranslate ? JSON.stringify(options.prompt) : '';
        if (asked.includes('Tu traduis en arabe') || asked.includes('est écrit en darija avec des lettres latines')) {
          return { content: [{ type: 'text', text: '[ترجمة]' }], finishReason: { unified: 'stop', raw: 'stop' }, usage: usageOf({ input: 50, output: 5 }), warnings: [] };
        }
        if (asked.includes('Tu aides à retrouver une réponse')) {
          return { content: [{ type: 'text', text: 'AR: [ترجمة]\nLATIN: [tarjama]' }], finishReason: { unified: 'stop', raw: 'stop' }, usage: usageOf({ input: 50, output: 5 }), warnings: [] };
        }
        if (this.autoTone && JSON.stringify(options.prompt).includes('Réponds par UN seul mot')) {
          return { content: [{ type: 'text', text: 'calme' }], finishReason: { unified: 'stop', raw: 'stop' }, usage: usageOf({ input: 50, output: 2 }), warnings: [] };
        }
        this.calls.push(options);
        await this.beforeReply?.();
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

  override transcriptionModel(): TranscriptionModel {
    return new MockTranscriptionModelV4({
      doGenerate: async () => {
        this.transcribeCalls += 1;
        const heard = this.transcripts.shift();
        if (!heard) throw new Error('The fake speech-to-text has nothing left to hear');
        return { text: heard.text, segments: [], language: undefined, durationInSeconds: heard.durationInSeconds, warnings: [], response: { timestamp: new Date(), modelId: 'fake', headers: {} } };
      },
    });
  }

  override embeddingModel(): EmbeddingModel {
    return new MockEmbeddingModelV4({
      maxEmbeddingsPerCall: 100,
      doEmbed: async ({ values }) => (this.embedCalls++, { embeddings: values.map((v) => this.embed(v)), usage: { tokens: this.embeddingTokens }, warnings: [] }),
    });
  }
}
