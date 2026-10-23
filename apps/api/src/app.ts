import { NestFactory } from '@nestjs/core';
import { FastifyAdapter, type NestFastifyApplication } from '@nestjs/platform-fastify';
import { Logger } from 'nestjs-pino';
import { AppModule } from './app.module.js';
import { ENV } from './config/config.module.js';
import type { Env } from './config/env.js';
import { corsOrigin } from './http/cors.js';

export async function createApp(): Promise<NestFastifyApplication> {
  // rawBody keeps the exact bytes of a request: the WhatsApp signature is computed on them (step 4).
  const app = await NestFactory.create<NestFastifyApplication>(AppModule, new FastifyAdapter(), {
    bufferLogs: true,
    rawBody: true,
  });
  app.useLogger(app.get(Logger));
  const env = app.get<Env>(ENV);
  app.enableCors({
    origin: corsOrigin(env),
    methods: ['GET', 'POST', 'PUT', 'PATCH', 'DELETE', 'OPTIONS'],
    allowedHeaders: ['Authorization', 'Content-Type', 'Idempotency-Key'],
  });
  app.enableShutdownHooks();
  return app;
}
