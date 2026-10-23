import { createParamDecorator, type ExecutionContext } from '@nestjs/common';
import type { FastifyRequest } from 'fastify';

export interface AuthenticatedUser {
  id: string;
  email: string | undefined;
}

export type AuthenticatedRequest = FastifyRequest & { user?: AuthenticatedUser };

/** The signed-in user, set by `SupabaseAuthGuard`. */
export const CurrentUser = createParamDecorator((_data: unknown, context: ExecutionContext): AuthenticatedUser => {
  const request = context.switchToHttp().getRequest<AuthenticatedRequest>();
  if (!request.user) throw new Error('CurrentUser used on a route without SupabaseAuthGuard');
  return request.user;
});
