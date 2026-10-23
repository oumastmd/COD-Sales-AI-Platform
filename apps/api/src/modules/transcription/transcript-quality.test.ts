import { describe, expect, it } from 'vitest';
import { assessTranscript, sameTranscript } from './transcript-quality.js';

describe('trusting a transcript', () => {
  it('trusts normal speech, in darija, Arabic letters or French', () => {
    expect(assessTranscript('salam, bghit bague dyal dahab, chhal taman ?', 6)).toEqual({ uncertain: false });
    expect(assessTranscript('سلام، بغيت خاتم ديال الذهب، شحال الثمن؟', 5)).toEqual({ uncertain: false });
    expect(assessTranscript('Bonjour, je voudrais la parure Lune', undefined)).toEqual({ uncertain: false });
  });
  it('doubts silence and nothing', () => {
    expect(assessTranscript('', 8)).toEqual({ uncertain: true, reason: 'empty' });
    expect(assessTranscript('...', 8)).toEqual({ uncertain: true, reason: 'empty' });
    expect(assessTranscript('hm', 3)).toEqual({ uncertain: true, reason: 'too_short' });
  });
  it('doubts far too few words for the length of the audio', () => {
    expect(assessTranscript('oui', 20)).toEqual({ uncertain: true, reason: 'sparse' });
    expect(assessTranscript('safi', 3)).toEqual({ uncertain: false });
  });
  it('doubts a phrase repeated over and over', () => {
    expect(assessTranscript('yallah yallah yallah yallah yallah yallah', 6)).toEqual({ uncertain: true, reason: 'repetitive' });
  });
  it('doubts what the model makes up on silence', () => {
    expect(assessTranscript('Thank you for watching!', 4)).toEqual({ uncertain: true, reason: 'known_noise' });
    expect(assessTranscript("Sous-titres réalisés par la communauté d'Amara.org", 4)).toEqual({ uncertain: true, reason: 'known_noise' });
  });
});

describe('sameTranscript', () => {
  it('accepts a pass that only fixes a word', () => {
    expect(sameTranscript('سلام، بغيت خاتم ديال التهب، شحال الثمن دياله؟', 'سلام، بغيت خاتم ديال الذهب، شحال الثمن ديالو؟')).toBe(true);
  });
  it('refuses a pass that says something else', () => {
    expect(sameTranscript('Salam, wakha', "Salut, j'ai vu tes bijoux, peux-tu me dire les prix ?")).toBe(false);
    expect(sameTranscript('', 'salam, kayn chi bijoux jdod ?')).toBe(false);
  });
});
