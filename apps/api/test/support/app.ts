import { Test, type TestingModule } from '@nestjs/testing';
import { AppModule } from '../../src/app.module.js';
import { useTestEnv } from './env.js';
import { createShop } from './fixtures.js';
import { DatabaseService } from '../../src/database/database.service.js';

/** The whole backend module on the local database, plus a throw-away shop. */
export async function startBackend() {
  useTestEnv();
  const moduleRef: TestingModule = await Test.createTestingModule({ imports: [AppModule] }).compile();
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
