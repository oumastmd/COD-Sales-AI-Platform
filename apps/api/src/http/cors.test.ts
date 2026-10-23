import { describe, expect, it } from 'vitest';
import { corsOrigin } from './cors.js';

const check = (env: { NODE_ENV: 'development' | 'production'; CORS_ORIGINS: string[] }, origin?: string) => {
  let allowed = false;
  corsOrigin(env)(origin, (_error, allow) => (allowed = allow));
  return allowed;
};

describe('corsOrigin', () => {
  it('allows any localhost in development, nothing else', () => {
    const env = { NODE_ENV: 'development' as const, CORS_ORIGINS: [] };
    expect(check(env, 'http://localhost:8765')).toBe(true);
    expect(check(env, 'https://evil.example')).toBe(false);
    expect(check(env, undefined)).toBe(true);
  });

  it('allows only the listed origins when set, and none in production by default', () => {
    expect(check({ NODE_ENV: 'production', CORS_ORIGINS: [] }, 'http://localhost:8765')).toBe(false);
    const env = { NODE_ENV: 'production' as const, CORS_ORIGINS: ['https://app.example'] };
    expect(check(env, 'https://app.example')).toBe(true);
    expect(check(env, 'http://localhost:8765')).toBe(false);
  });
});
