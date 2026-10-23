import type { Provider } from '@nestjs/common';
import { Test, type TestingModule } from '@nestjs/testing';
import { AppModule } from '../../src/app.module.js';
import { useTestEnv } from './env.js';
import { createShop } from './fixtures.js';
import { DatabaseService } from '../../src/database/database.service.js';

/** The whole backend module on the local database, plus a throw-away shop. */
export async function startBackend(options: { queue?: boolean; providers?: Provider[]; overrides?: { provide: unknown; useValue: unknown }[] } = {}) {
  useTestEnv({ queue: options.queue });
  const builder = Test.createTestingModule({ imports: [AppModule], providers: options.providers ?? [] });
  for (const override of options.overrides ?? []) builder.overrideProvider(override.provide as never).useValue(override.useValue);
  const moduleRef: TestingModule = await builder.compile();
  await moduleRef.init();
  const database = moduleRef.get(DatabaseService);
  const shop = await createShop(database.db);
  return {
    moduleRef,
    database,
    shop,
    get: moduleRef.get.bind(moduleRef) as TestingModule['get'],
    async stop() {
      await shop.cleanup();
      await moduleRef.close();
    },
  };
}
