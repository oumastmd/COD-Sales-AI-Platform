import { Global, Module } from '@nestjs/common';
import { ShopAccessService } from './shop-access.service.js';
import { SupabaseAuthGuard } from './supabase-auth.guard.js';

@Global()
@Module({ providers: [SupabaseAuthGuard, ShopAccessService], exports: [SupabaseAuthGuard, ShopAccessService] })
export class AuthModule {}
