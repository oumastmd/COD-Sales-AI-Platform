import { Inject, Injectable, Logger, type BeforeApplicationShutdown, type OnApplicationBootstrap } from '@nestjs/common';
import { PgBoss, type Queue } from 'pg-boss';
import { ENV } from '../config/config.module.js';
import type { Env } from '../config/env.js';
import type { JobHandler } from './job-handler.js';

// A failing job is retried with a growing delay (5 s, 10 s, 20 s... up to 5 min), 5 times, then kept as failed.
const DEFAULT_QUEUE_OPTIONS: Omit<Queue, 'name'> = {
  retryLimit: 5,
  retryDelay: 5,
  retryBackoff: true,
  retryDelayMax: 300,
  expireInSeconds: 300,
  // Failed and finished jobs stay visible for a while (the logs name them).
  deleteAfterSeconds: 7 * 24 * 3600,
};

@Injectable()
export class QueueService implements OnApplicationBootstrap, BeforeApplicationShutdown {
  private readonly logger = new Logger(QueueService.name);
  private readonly handlers: JobHandler<any>[] = [];
  private boss: PgBoss | undefined;

  constructor(@Inject(ENV) private readonly env: Env) {}

  /** Adds a kind of job. Must happen before the server boots (`onModuleInit`). */
  register(handler: JobHandler<any>): void {
    this.handlers.push(handler);
  }

  get running(): boolean {
    return this.boss !== undefined;
  }

  async onApplicationBootstrap(): Promise<void> {
    if (!this.env.QUEUE_ENABLED) return;
    // pg-boss keeps its tables in its own schema (`pgboss`), which the data API does not expose.
    const boss = new PgBoss({ connectionString: this.env.DATABASE_URL, schema: 'pgboss', max: 5 });
    boss.on('error', (error) => this.logger.error({ err: error }, 'queue error'));
    await boss.start();
    for (const handler of this.handlers) {
      await boss.createQueue(handler.queue, { ...DEFAULT_QUEUE_OPTIONS, ...handler.queueOptions });
      await boss.work(handler.queue, handler.workOptions ?? {}, async (jobs) => {
        for (const job of jobs) {
          try {
            await handler.handle(job.data as never);
          } catch (error) {
            this.logger.error({ err: error, queue: handler.queue, jobId: job.id }, 'job failed');
            throw error;
          }
        }
      });
      if (handler.schedule) await boss.schedule(handler.queue, handler.schedule.cron, handler.schedule.data ?? {});
    }
    this.boss = boss;
    this.logger.log(`queue started (${this.handlers.map((h) => h.queue).join(', ')})`);
  }

  /** Lets the running jobs finish, then stops. Pending jobs stay in the database for the next start. */
  async beforeApplicationShutdown(): Promise<void> {
    const boss = this.boss;
    this.boss = undefined;
    await boss?.stop({ graceful: true, timeout: 20_000 });
  }

  /** Sends a job. Returns null when the queue is off, or when the queue's policy already holds one. */
  async enqueue(queue: string, data: object = {}, options: { delaySeconds?: number; singletonKey?: string } = {}): Promise<string | null> {
    // On a `short` queue, a job without a key is the ONLY one allowed to wait in the whole queue: jobs about different things
    // (conversations, orders) must carry their own key, or one of two simultaneous jobs is silently dropped.
    return (await this.boss?.send(queue, data, { ...(options.delaySeconds ? { startAfter: options.delaySeconds } : {}), ...(options.singletonKey ? { singletonKey: options.singletonKey } : {}) })) ?? null;
  }

  /**
   * One job per `key`, run `delaySeconds` after the LAST call: calling again before it runs pushes it back
   * (the queue must have the `short` policy).
   */
  async debounce(queue: string, key: string, data: object, delaySeconds: number): Promise<void> {
    await this.boss?.upsert(queue, data, { singletonKey: key, startAfter: new Date(Date.now() + delaySeconds * 1000) });
  }
}
