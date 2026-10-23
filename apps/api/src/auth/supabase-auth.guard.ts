import { type CanActivate, type ExecutionContext, Inject, Injectable, ServiceUnavailableException, UnauthorizedException } from '@nestjs/common';
import { createClient, type SupabaseClient } from '@supabase/supabase-js';
import { ENV } from '../config/config.module.js';
import type { Env } from '../config/env.js';
import type { AuthenticatedRequest } from './current-user.js';

/**
 * Proves who is calling: the Supabase token of the user (`Authorization: Bearer <jwt>`) is checked by Supabase Auth itself
 * (signature, expiry, revoked sessions). What the user may do on which shop is `ShopAccessService`'s job.
 */
@Injectable()
export class SupabaseAuthGuard implements CanActivate {
  private client: SupabaseClient | undefined;

  constructor(@Inject(ENV) private readonly env: Env) {}

  async canActivate(context: ExecutionContext): Promise<boolean> {
    if (!this.env.SUPABASE_URL || !this.env.SUPABASE_SECRET_KEY) throw new ServiceUnavailableException('authentication not configured');
    const request = context.switchToHttp().getRequest<AuthenticatedRequest>();
    const header = request.headers.authorization;
    const token = header?.startsWith('Bearer ') ? header.slice(7).trim() : '';
    if (!token) throw new UnauthorizedException('missing token');

    this.client ??= createClient(this.env.SUPABASE_URL, this.env.SUPABASE_SECRET_KEY, { auth: { persistSession: false, autoRefreshToken: false } });
    const { data, error } = await this.client.auth.getUser(token);
    if (error || !data.user) throw new UnauthorizedException('invalid token');
    request.user = { id: data.user.id, email: data.user.email };
    return true;
  }
}
