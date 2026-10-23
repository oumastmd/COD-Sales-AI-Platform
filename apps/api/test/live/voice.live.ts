import { createOpenAI } from '@ai-sdk/openai';
import { generateSpeech } from 'ai';
import { afterAll, beforeAll, describe, expect, it } from 'vitest';
import { AiService } from '../../src/modules/ai/ai.service.js';
import { assessTranscript } from '../../src/modules/transcription/transcript-quality.js';
import { TranslationService, needsFrenchTranslation } from '../../src/modules/transcription/translation.service.js';
import { scriptOf } from '../../src/text/language.js';
import { startBackend } from '../support/app.js';

describe('real OpenAI: a voice note in darija', () => {
  let backend: Awaited<ReturnType<typeof startBackend>>;
  beforeAll(async () => {
    backend = await startBackend();
  });
  afterAll(async () => backend.stop());

  it('is transcribed, trusted, and translated for the seller', async () => {
    const openai = createOpenAI({ apiKey: process.env.OPENAI_API_KEY });
    // The voice note of the demo, spoken by the text-to-speech model (no real recording is needed).
    const speech = await generateSpeech({ model: openai.speech('gpt-4o-mini-tts'), text: 'سلام، بغيت خاتم ديال الذهب، شحال الثمن ديالو؟', voice: 'alloy', outputFormat: 'mp3' });
    const ctx = { shopId: backend.shop.shopId, sandbox: true };
    const heard = await backend.get(AiService).transcribe(ctx, Buffer.from(speech.audio.uint8Array), { hint: 'Message vocal WhatsApp en darija marocaine, parfois mélangée avec du français. Bijoux, prix, livraison, commande.' });
    console.log('transcript:', heard.value.text, '| seconds:', heard.value.durationSeconds);
    expect(scriptOf(heard.value.text)).toBe('arabic');
    expect(assessTranscript(heard.value.text, heard.value.durationSeconds).uncertain).toBe(false);
    expect(needsFrenchTranslation(heard.value.text)).toBe(true);
    const french = await backend.get(TranslationService).toFrench(ctx, heard.value.text);
    console.log('translation:', french);
    expect(french?.toLowerCase()).toMatch(/bague|or|prix/);
  });

  it('is doubtful about silence', async () => {
    const silence = Buffer.alloc(16000 * 2 * 4); // 4 seconds of raw zeros is not a valid file: build a tiny WAV
    const wav = Buffer.concat([wavHeader(silence.length), silence]);
    const heard = await backend.get(AiService).transcribe({ shopId: backend.shop.shopId, sandbox: true }, wav);
    console.log('silence heard as:', JSON.stringify(heard.value.text));
    expect(assessTranscript(heard.value.text, heard.value.durationSeconds ?? 4).uncertain).toBe(true);
  });
});

function wavHeader(dataLength: number): Buffer {
  const header = Buffer.alloc(44);
  header.write('RIFF', 0);
  header.writeUInt32LE(36 + dataLength, 4);
  header.write('WAVEfmt ', 8);
  header.writeUInt32LE(16, 16);
  header.writeUInt16LE(1, 20);
  header.writeUInt16LE(1, 22);
  header.writeUInt32LE(16000, 24);
  header.writeUInt32LE(32000, 28);
  header.writeUInt16LE(2, 32);
  header.writeUInt16LE(16, 34);
  header.write('data', 36);
  header.writeUInt32LE(dataLength, 40);
  return header;
}
