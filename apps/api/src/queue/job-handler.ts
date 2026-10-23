import type { Queue, WorkOptions } from 'pg-boss';

/**
 * A kind of background job. A module declares one and registers it with `QueueService.register` (in `onModuleInit`);
 * the queue is created and the worker started when the server boots.
 *
 * Rules every handler follows: run twice, it must not produce two effects (a job can be replayed after a crash or a retry),
 * and it throws on failure so the queue retries it.
 */
export interface JobHandler<Data extends object = Record<string, never>> {
  readonly queue: string;
  readonly queueOptions?: Omit<Queue, 'name'>;
  readonly workOptions?: WorkOptions;
  /** A recurring job: `cron` is a cron expression, in UTC. */
  readonly schedule?: { cron: string; data?: object };
  handle(data: Data): Promise<void>;
}
