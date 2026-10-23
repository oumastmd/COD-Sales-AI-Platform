import { Inject, Injectable } from '@nestjs/common';
import { sql } from 'kysely';
import { ENV } from '../../config/config.module.js';
import type { Env } from '../../config/env.js';
import type { Db } from '../../database/database.service.js';
import { messageCostDh, type Pricing } from './whatsapp-pricing.js';

@Injectable()
export class CostsService {
  constructor(@Inject(ENV) private readonly env: Env) {}

  whatsappMessageCostDh(pricing: Pricing): number | null {
    return messageCostDh(pricing, { usd: this.env.WHATSAPP_RATES_USD, usdToDh: this.env.USD_TO_DH });
  }

  /**
   * Recomputes the cost totals touched by a message from the messages themselves (never by adding): the conversation (WhatsApp
   * and AI), and the
   * day of the message in the shop's time zone (cost of WhatsApp and share of free messages). Safe to run any number of times.
   */
  async rollUp(tx: Db, shopId: string, conversationId: string, messageAt: Date): Promise<void> {
    await sql`
      update public.conversations c
      set cost_dh = coalesce((select sum(m.cost_dh) from public.messages m where m.conversation_id = c.id and m.shop_id = c.shop_id), 0)
                  + coalesce((select sum(r.cost_dh) from public.ai_runs r where r.conversation_id = c.id and r.shop_id = c.shop_id and not r.sandbox), 0)
      where c.id = ${conversationId} and c.shop_id = ${shopId}`.execute(tx);
    await sql`
      with shop as (select timezone from public.shops where id = ${shopId}),
      day as (select (${messageAt}::timestamptz at time zone (select timezone from shop))::date as d),
      totals as (
        select
          coalesce(sum(m.cost_dh), 0) as cost,
          count(*) filter (where m.billable is not null) as priced,
          count(*) filter (where m.billable = false) as free
        from public.messages m
        where m.shop_id = ${shopId}
          and (m.created_at at time zone (select timezone from shop))::date = (select d from day)
      )
      insert into public.daily_stats (shop_id, day, whatsapp_cost_dh, free_percent)
      select ${shopId}, (select d from day), round(totals.cost, 2),
             case when totals.priced = 0 then null else round(100.0 * totals.free / totals.priced)::smallint end
      from totals
      on conflict (shop_id, day) do update
        set whatsapp_cost_dh = excluded.whatsapp_cost_dh, free_percent = excluded.free_percent`.execute(tx);
  }

  /** Recomputes the AI cost of the day of `at` (time zone of the shop) from the runs. The sandbox is not counted. */
  async rollUpAiCost(tx: Db, shopId: string, at: Date): Promise<void> {
    await sql`
      with shop as (select timezone from public.shops where id = ${shopId}),
      day as (select (${at}::timestamptz at time zone (select timezone from shop))::date as d)
      insert into public.daily_stats (shop_id, day, ai_cost_dh)
      select ${shopId}, (select d from day), round(coalesce(sum(r.cost_dh), 0), 2)
      from public.ai_runs r
      where r.shop_id = ${shopId} and not r.sandbox
        and (r.created_at at time zone (select timezone from shop))::date = (select d from day)
      on conflict (shop_id, day) do update set ai_cost_dh = excluded.ai_cost_dh`.execute(tx);
  }
}
