import type { Env } from '../config/env.js';

const LOCALHOST = /^https?:\/\/(localhost|127\.0\.0\.1)(:\d+)?$/;

/** Which browser origins may call the API: the listed ones, or any localhost outside production. */
export function corsOrigin(env: Pick<Env, 'NODE_ENV' | 'CORS_ORIGINS'>): (origin: string | undefined, done: (error: Error | null, allow: boolean) => void) => void {
  return (origin, done) => {
    if (!origin) return done(null, true);
    const allowed = env.CORS_ORIGINS.includes(origin) || (env.CORS_ORIGINS.length === 0 && env.NODE_ENV !== 'production' && LOCALHOST.test(origin));
    done(null, allowed);
  };
}
