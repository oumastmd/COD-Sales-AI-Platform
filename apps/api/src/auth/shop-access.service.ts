import { ForbiddenException, Injectable } from '@nestjs/common';
import { DatabaseService } from '../database/database.service.js';
import type { MemberRole } from '../database/types.js';

/** What a signed-in user may do on a shop: she must belong to it (`shop_members`), with a role the action allows. */
@Injectable()
export class ShopAccessService {
  constructor(private readonly database: DatabaseService) {}

  /** Throws 403 unless the user is a member of the shop with one of the roles (any role when none is given). */
  async require(userId: string, shopId: string, roles?: readonly MemberRole[]): Promise<MemberRole> {
    const member = await this.database.db
      .selectFrom('shop_members')
      .select('role')
      .where('user_id', '=', userId)
      .where('shop_id', '=', shopId)
      .executeTakeFirst();
    if (!member) throw new ForbiddenException('not a member of this shop');
    if (roles && !roles.includes(member.role)) throw new ForbiddenException('your role does not allow this');
    return member.role;
  }
}
