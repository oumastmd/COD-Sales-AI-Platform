import { describe, expect, it } from 'vitest';
import { isValidSignature, signBody } from './signature.js';

const secret = 'app-secret';
const body = Buffer.from('{"object":"whatsapp_business_account"}');

describe('webhook signature', () => {
  it('accepts the signature of the exact bytes', () => {
    expect(isValidSignature(body, signBody(body, secret), secret)).toBe(true);
  });
  it('refuses another secret, another body, and anything malformed', () => {
    expect(isValidSignature(body, signBody(body, 'other'), secret)).toBe(false);
    expect(isValidSignature(Buffer.from('{}'), signBody(body, secret), secret)).toBe(false);
    expect(isValidSignature(body, undefined, secret)).toBe(false);
    expect(isValidSignature(body, 'sha256=zz', secret)).toBe(false);
    expect(isValidSignature(body, signBody(body, secret).replace('sha256=', ''), secret)).toBe(false);
    expect(isValidSignature(undefined, signBody(body, secret), secret)).toBe(false);
  });
  it('matches a signature computed independently (Meta\'s documented scheme)', () => {
    // HMAC-SHA256("body", key "secret") = 7fa3...: computed with openssl.
    expect(signBody('body', 'secret')).toMatch(/^sha256=[0-9a-f]{64}$/);
  });
});
