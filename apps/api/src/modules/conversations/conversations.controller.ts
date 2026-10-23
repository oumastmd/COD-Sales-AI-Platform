import { Body, Controller, HttpCode, NotFoundException, Param, ParseUUIDPipe, Post, UseGuards } from '@nestjs/common';
import { z } from 'zod';
import { CurrentUser, type AuthenticatedUser } from '../../auth/current-user.js';
import { ShopAccessService } from '../../auth/shop-access.service.js';
import { SupabaseAuthGuard } from '../../auth/supabase-auth.guard.js';
import { parse } from '../../http/parse.js';
import { OutboundMessageService } from '../outbound/outbound-message.service.js';
import { ConversationsService } from './conversations.service.js';

// WhatsApp limits a text message to 4096 characters.
const sendBody = z.discriminatedUnion('type', [
  z.object({ type: z.literal('text'), text: z.string().trim().min(1).max(4096) }),
  z.object({ type: z.literal('template'), name: z.string().min(1).max(512), language: z.string().regex(/^[a-z]{2}(_[A-Z]{2})?$/), text: z.string().trim().min(1).max(4096) }),
]);

@Controller('conversations')
@UseGuards(SupabaseAuthGuard)
export class ConversationsController {
  constructor(
    private readonly conversations: ConversationsService,
    private readonly outbound: OutboundMessageService,
    private readonly access: ShopAccessService,
  ) {}

  /** A member of the shop acts on one of its conversations (404 if it does not exist, 403 if it is another shop's). */
  private async shopFor(user: AuthenticatedUser, conversationId: string): Promise<string> {
    const shopId = await this.conversations.shopOf(conversationId);
    if (!shopId) throw new NotFoundException('conversation not found');
    await this.access.require(user.id, shopId);
    return shopId;
  }

  @Post(':id/messages')
  @HttpCode(202)
  async send(@CurrentUser() user: AuthenticatedUser, @Param('id', ParseUUIDPipe) id: string, @Body() body: unknown) {
    const shopId = await this.shopFor(user, id);
    const content = parse(sendBody, body);
    const { id: messageId } = await this.outbound.queueSellerMessage(shopId, id, content);
    return { id: messageId, status: 'pending' };
  }

  @Post(':id/read')
  @HttpCode(200)
  async read(@CurrentUser() user: AuthenticatedUser, @Param('id', ParseUUIDPipe) id: string) {
    const shopId = await this.shopFor(user, id);
    await this.conversations.markRead(shopId, id);
    return { unread: 0 };
  }

  @Post(':id/takeover')
  @HttpCode(200)
  async takeover(@CurrentUser() user: AuthenticatedUser, @Param('id', ParseUUIDPipe) id: string) {
    const shopId = await this.shopFor(user, id);
    return { mode: await this.conversations.takeover(shopId, id) };
  }

  @Post(':id/handback')
  @HttpCode(200)
  async handback(@CurrentUser() user: AuthenticatedUser, @Param('id', ParseUUIDPipe) id: string) {
    const shopId = await this.shopFor(user, id);
    return { mode: await this.conversations.handback(shopId, id) };
  }
}
