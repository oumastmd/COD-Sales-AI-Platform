import { Inject, Injectable, type OnApplicationShutdown } from '@nestjs/common';
import { Kysely, PostgresDialect, type Transaction } from 'kysely';
import pg from 'pg';
import { ENV } from '../config/config.module.js';
import type { Env } from '../config/env.js';
import type { DB } from './types.js';

/** A connection that is either the pool or a transaction: commands take it so a caller can group them in one transaction. */
export type Db = Kysely<DB> | Transaction<DB>;

@Injectable()
export class DatabaseService implements OnApplicationShutdown {
  readonly db: Kysely<DB>;

  constructor(@Inject(ENV) env: Env) {
    this.db = new Kysely<DB>({
      dialect: new PostgresDialect({ pool: new pg.Pool({ connectionString: env.DATABASE_URL, max: 10 }) }),
    });
  }

  /** Runs `work` in one transaction: everything commits together or nothing does. */
  transaction<T>(work: (tx: Transaction<DB>) => Promise<T>): Promise<T> {
    return this.db.transaction().execute(work);
  }

  // After the queue has stopped (it runs in beforeApplicationShutdown): its running jobs still need the pool.
  async onApplicationShutdown(): Promise<void> {
    await this.db.destroy();
  }
}
