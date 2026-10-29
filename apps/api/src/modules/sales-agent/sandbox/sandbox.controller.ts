import { Body, Controller, HttpCode, Post, UseGuards } from '@nestjs/common';
import { z } from 'zod';
import { CurrentUser, type AuthenticatedUser } from '../../../auth/current-user.js';
import { ShopAccessService } from '../../../auth/shop-access.service.js';
import { SupabaseAuthGuard } from '../../../auth/supabase-auth.guard.js';
import { parse } from '../../../http/parse.js';
import { SandboxService } from './sandbox.service.js';

const messageBody = z.object({ shopId: z.uuid(), text: z.string().trim().min(1).max(1000), replyId: z.string().trim().min(1).max(256).optional() });
/** A short voice note (about a minute): sent inside the JSON body, which Fastify limits to 1 MB. */
const voiceBody = z.object({ shopId: z.uuid(), mimeType: z.string().min(1).max(100), audioBase64: z.string().min(1).max(900_000) });
const resetBody = z.object({ shopId: z.uuid() });

/** The sandbox of the app: talk to your own agent without writing to any customer. Owner and admins only. */
@Controller('sandbox')
@UseGuards(SupabaseAuthGuard)
export class SandboxController {
  constructor(
    private readonly sandbox: SandboxService,
    private readonly access: ShopAccessService,
  ) {}

  @Post('messages')
  @HttpCode(200)
  async send(@CurrentUser() user: AuthenticatedUser, @Body() body: unknown) {
    const { shopId, text, replyId } = parse(messageBody, body);
    await this.access.require(user.id, shopId, ['owner', 'admin']);
    return this.sandbox.send(shopId, text, replyId);
  }

  @Post('voice')
  @HttpCode(200)
  async voice(@CurrentUser() user: AuthenticatedUser, @Body() body: unknown) {
    const { shopId, mimeType, audioBase64 } = parse(voiceBody, body);
    await this.access.require(user.id, shopId, ['owner', 'admin']);
    return this.sandbox.sendVoice(shopId, Buffer.from(audioBase64, 'base64'), mimeType);
  }

  @Post('reset')
  @HttpCode(200)
  async reset(@CurrentUser() user: AuthenticatedUser, @Body() body: unknown) {
    const { shopId } = parse(resetBody, body);
    await this.access.require(user.id, shopId, ['owner', 'admin']);
    await this.sandbox.reset(shopId);
    return { ok: true };
  }
}
