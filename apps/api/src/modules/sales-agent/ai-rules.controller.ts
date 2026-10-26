import { Controller, Get, Query, UseGuards } from '@nestjs/common';
import { z } from 'zod';
import { CurrentUser, type AuthenticatedUser } from '../../auth/current-user.js';
import { ShopAccessService } from '../../auth/shop-access.service.js';
import { SupabaseAuthGuard } from '../../auth/supabase-auth.guard.js';
import { parse } from '../../http/parse.js';
import { PLATFORM_RULES, PROMPT_VERSION } from './prompt/v2.js';

const query = z.object({ shopId: z.uuid(), lang: z.string().max(5).optional() });

/**
 * « Configuration de l'IA » shows the fixed rules of the platform next to the seller's own instructions: this is the text the
 * AI follows before anything she writes. Read only; the same for every shop. The rules exist in French only: `language` says
 * which language the text is in, so the app can say so when it is not its own.
 */
@Controller('ai')
@UseGuards(SupabaseAuthGuard)
export class AiRulesController {
  constructor(private readonly access: ShopAccessService) {}

  @Get('rules')
  async rules(@CurrentUser() user: AuthenticatedUser, @Query() raw: unknown) {
    const { shopId } = parse(query, raw);
    await this.access.require(user.id, shopId, ['owner', 'admin', 'agent']);
    return { version: PROMPT_VERSION, language: 'fr', rules: PLATFORM_RULES };
  }
}
