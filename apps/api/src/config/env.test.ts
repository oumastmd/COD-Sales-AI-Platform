import { describe, expect, it } from 'vitest';
import { ConfigError, parseEnv } from './env.js';

const DATABASE_URL = 'postgresql://postgres:postgres@127.0.0.1:54322/postgres';

describe('parseEnv', () => {
  it('applies defaults and stays on localhost', () => {
    expect(parseEnv({ DATABASE_URL })).toMatchObject({ NODE_ENV: 'development', HOST: '127.0.0.1', PORT: 3000, LOG_LEVEL: 'info' });
  });

  it('refuses to start on a wrong value', () => {
    expect(() => parseEnv({ DATABASE_URL, PORT: 'abc' })).toThrow(ConfigError);
    expect(() => parseEnv({})).toThrow(/DATABASE_URL/);
    expect(() => parseEnv({ DATABASE_URL: 'mysql://x' })).toThrow(/DATABASE_URL/);
    expect(() => parseEnv({ DATABASE_URL, NODE_ENV: 'staging' })).toThrow(/NODE_ENV/);
  });
});
