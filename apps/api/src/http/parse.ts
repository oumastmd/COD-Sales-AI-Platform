import { BadRequestException } from '@nestjs/common';
import type { z } from 'zod';

/** Validates a request body or parameter; a wrong one is a 400 that names the fields, never half-handled. */
export function parse<T extends z.ZodType>(schema: T, value: unknown): z.output<T> {
  const result = schema.safeParse(value);
  if (!result.success) {
    throw new BadRequestException({ message: 'invalid request', issues: result.error.issues.map((i) => `${i.path.join('.') || 'body'}: ${i.message}`) });
  }
  return result.data;
}
