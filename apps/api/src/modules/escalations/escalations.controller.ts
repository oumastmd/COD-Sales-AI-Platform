import { Body, Controller, HttpCode, NotFoundException, Param, ParseUUIDPipe, Post, UseGuards } from '@nestjs/common';
import { z } from 'zod';
import { CurrentUser, type AuthenticatedUser } from '../../auth/current-user.js';
import { ShopAccessService } from '../../auth/shop-access.service.js';
import { SupabaseAuthGuard } from '../../auth/supabase-auth.guard.js';
import { parse } from '../../http/parse.js';
import { EscalationAnswerService } from './escalation-answer.service.js';

const answerBody = z.object({
  text: z.string().trim().min(1).max(2000),
  scope: z.enum(['general', 'particular']),
  /** For an unknown city: the city to add to the delivery table. */
  city: z
    .object({
      name: z.string().trim().min(1).max(80),
      altNames: z.array(z.string().trim().min(1).max(80)).max(20).default([]),
      feeDh: z.number().int().min(0).max(10000),
      deliveryHours: z.number().int().min(1).max(720),
    })
    .optional(),
});

@Controller('escalations')
@UseGuards(SupabaseAuthGuard)
export class EscalationsController {
  constructor(
    private readonly answers: EscalationAnswerService,
    private readonly access: ShopAccessService,
  ) {}

  @Post(':id/answer')
  @HttpCode(200)
  async answer(@CurrentUser() user: AuthenticatedUser, @Param('id', ParseUUIDPipe) id: string, @Body() body: unknown) {
    const shopId = await this.answers.shopOf(id);
    if (!shopId) throw new NotFoundException('question not found');
    await this.access.require(user.id, shopId);
    const { text, scope, city } = parse(answerBody, body);
    return this.answers.answer({ shopId, escalationId: id, userId: user.id, text, scope, ...(city ? { cityToAdd: city } : {}) });
  }
}

@Controller('human-requests')
@UseGuards(SupabaseAuthGuard)
export class HumanRequestsController {
  constructor(
    private readonly answers: EscalationAnswerService,
    private readonly access: ShopAccessService,
  ) {}

  @Post(':id/handled')
  @HttpCode(200)
  async handled(@CurrentUser() user: AuthenticatedUser, @Param('id', ParseUUIDPipe) id: string) {
    const shopId = await this.answers.shopOfRequest(id);
    if (!shopId) throw new NotFoundException('request not found');
    await this.access.require(user.id, shopId);
    await this.answers.markHandled(shopId, id, user.id);
    return { status: 'handled' };
  }
}
