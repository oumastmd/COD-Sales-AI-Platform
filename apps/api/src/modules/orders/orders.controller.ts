import { Body, Controller, HttpCode, NotFoundException, Param, ParseUUIDPipe, Post, UseGuards } from '@nestjs/common';
import { z } from 'zod';
import { CurrentUser, type AuthenticatedUser } from '../../auth/current-user.js';
import { ShopAccessService } from '../../auth/shop-access.service.js';
import { SupabaseAuthGuard } from '../../auth/supabase-auth.guard.js';
import { parse } from '../../http/parse.js';
import { OrdersService } from './orders.service.js';

const statusBody = z.object({
  to: z.enum(['new', 'to_validate', 'confirmed', 'preparing', 'shipped', 'delivered', 'paid', 'unreachable', 'postponed', 'cancelled', 'returned', 'duplicate']),
  /** The version the seller saw: if the order changed since, the change is refused (409). */
  expectedVersion: z.number().int().positive().optional(),
  note: z.string().trim().max(1000).optional(),
});

@Controller('orders')
@UseGuards(SupabaseAuthGuard)
export class OrdersController {
  constructor(
    private readonly orders: OrdersService,
    private readonly access: ShopAccessService,
  ) {}

  /** Only the owner and the admins change the status of an order (an agent reads and answers). */
  @Post(':id/status')
  @HttpCode(200)
  async changeStatus(@CurrentUser() user: AuthenticatedUser, @Param('id', ParseUUIDPipe) id: string, @Body() body: unknown) {
    const shopId = await this.orders.shopOf(id);
    if (!shopId) throw new NotFoundException('order not found');
    await this.access.require(user.id, shopId, ['owner', 'admin']);
    const { to, expectedVersion, note } = parse(statusBody, body);
    return this.orders.changeOrderStatus({
      shopId,
      orderId: id,
      actor: 'seller',
      to,
      ...(expectedVersion !== undefined ? { expectedVersion } : {}),
      ...(note ? { note } : {}),
    });
  }
}
