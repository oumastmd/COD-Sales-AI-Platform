import { Body, Controller, HttpCode, NotFoundException, Param, ParseUUIDPipe, Post, UseGuards } from '@nestjs/common';
import { z } from 'zod';
import { CurrentUser, type AuthenticatedUser } from '../../auth/current-user.js';
import { ShopAccessService } from '../../auth/shop-access.service.js';
import { SupabaseAuthGuard } from '../../auth/supabase-auth.guard.js';
import { parse } from '../../http/parse.js';
import { OrderActionsService } from './order-actions.service.js';
import { OrdersService } from './orders.service.js';

const versionBody = z.object({ expectedVersion: z.number().int().positive().optional() });
const courierBody = z.object({ courierId: z.uuid(), expectedVersion: z.number().int().positive().optional() });
const manualBody = z.object({
  shopId: z.uuid(),
  customerName: z.string().trim().min(1).max(120),
  phone: z.string().trim().min(8).max(30),
  city: z.string().trim().min(1).max(80),
  productId: z.uuid(),
  metal: z.enum(['gold', 'silver', 'rose']),
});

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
    private readonly actions: OrderActionsService,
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
    return this.actions.changeStatus({
      shopId,
      orderId: id,
      actor: 'seller',
      to,
      ...(expectedVersion !== undefined ? { expectedVersion } : {}),
      ...(note ? { note } : {}),
    });
  }

  /** The shop of an order the seller acts on, after checking she may (owner or admin). */
  private async adminShopFor(user: AuthenticatedUser, orderId: string): Promise<string> {
    const shopId = await this.orders.shopOf(orderId);
    if (!shopId) throw new NotFoundException('order not found');
    await this.access.require(user.id, shopId, ['owner', 'admin']);
    return shopId;
  }

  @Post(':id/validate')
  @HttpCode(200)
  async validate(@CurrentUser() user: AuthenticatedUser, @Param('id', ParseUUIDPipe) id: string, @Body() body: unknown) {
    const shopId = await this.adminShopFor(user, id);
    const { expectedVersion } = parse(versionBody, body ?? {});
    return this.actions.validate({ shopId, orderId: id, actor: 'seller', ...(expectedVersion !== undefined ? { expectedVersion } : {}) });
  }

  @Post(':id/undo-validation')
  @HttpCode(200)
  async undoValidation(@CurrentUser() user: AuthenticatedUser, @Param('id', ParseUUIDPipe) id: string, @Body() body: unknown) {
    const shopId = await this.adminShopFor(user, id);
    const { expectedVersion } = parse(versionBody, body ?? {});
    return this.actions.undoValidation({ shopId, orderId: id, actor: 'seller', ...(expectedVersion !== undefined ? { expectedVersion } : {}) });
  }

  @Post(':id/courier')
  @HttpCode(200)
  async courier(@CurrentUser() user: AuthenticatedUser, @Param('id', ParseUUIDPipe) id: string, @Body() body: unknown) {
    const shopId = await this.adminShopFor(user, id);
    const { courierId, expectedVersion } = parse(courierBody, body);
    return this.orders.assignCourier({ shopId, orderId: id, actor: 'seller', courierId, ...(expectedVersion !== undefined ? { expectedVersion } : {}) });
  }

  /** An order the seller enters herself (phone or shop). Not tied to an existing order, so the body names the shop. */
  @Post()
  @HttpCode(201)
  async createManual(@CurrentUser() user: AuthenticatedUser, @Body() body: unknown) {
    const input = parse(manualBody, body);
    await this.access.require(user.id, input.shopId, ['owner', 'admin']);
    return this.actions.createManual(input);
  }
}
