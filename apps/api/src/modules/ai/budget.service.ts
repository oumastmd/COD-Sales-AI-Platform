import { Injectable } from '@nestjs/common';
import { sql } from 'kysely';
import type { Db } from '../../database/database.service.js';
import { EventsService } from '../../events/events.service.js';

export type BudgetState = 'ok' | 'alert' | 'exceeded';

export interface BudgetStatus {
  state: BudgetState;
  /** Everything the shop spent this month (AI, WhatsApp, hosting), in dirhams. */
  spentDh: number;
  budgetDh: number;
  alertPercent: number;
  /** `2026-10`, in the time zone of the shop. */
  month: string;
}

@Injectable()
export class BudgetService {
  constructor(private readonly events: EventsService) {}

  /** Where the shop stands against its monthly budget. Sums the roll-up of the days of the current month. */
  async status(db: Db, shopId: string, at: Date = new Date()): Promise<BudgetStatus> {
    const { rows } = await sql<{ spent: string; budget: string; alert_percent: number; month: string }>`
      with shop as (select s.timezone, st.monthly_budget_dh, st.budget_alert_percent from public.shops s join public.shop_settings st on st.shop_id = s.id where s.id = ${shopId}),
      local as (select (${at}::timestamptz at time zone (select timezone from shop))::date as today)
      select
        coalesce((select sum(d.total_cost_dh) from public.daily_stats d
                  where d.shop_id = ${shopId} and date_trunc('month', d.day) = date_trunc('month', (select today from local))), 0) as spent,
        (select monthly_budget_dh from shop) as budget,
        (select budget_alert_percent from shop) as alert_percent,
        to_char((select today from local), 'YYYY-MM') as month`.execute(db);
    const row = rows[0];
    if (!row || row.budget === null) throw new Error(`Shop ${shopId} has no settings`);
    const spentDh = Number(row.spent);
    const budgetDh = Number(row.budget);
    const state: BudgetState = spentDh >= budgetDh ? 'exceeded' : spentDh >= (budgetDh * row.alert_percent) / 100 ? 'alert' : 'ok';
    return { state, spentDh, budgetDh, alertPercent: row.alert_percent, month: row.month };
  }

  /**
   * Writes `BudgetAlert` once per month and per level (alert, exceeded). Run in the transaction that added the cost; the lock
   * stops two runs finishing together from both writing it.
   */
  async notify(tx: Db, shopId: string, status: BudgetStatus): Promise<boolean> {
    if (status.state === 'ok') return false;
    await sql`select pg_advisory_xact_lock(hashtextextended(${`budget-alert:${shopId}`}, 0))`.execute(tx);
    const known = await tx
      .selectFrom('domain_events')
      .select('id')
      .where('shop_id', '=', shopId)
      .where('type', '=', 'BudgetAlert')
      .where(sql<string>`payload->>'month'`, '=', status.month)
      .where(sql<string>`payload->>'level'`, '=', status.state)
      .limit(1)
      .executeTakeFirst();
    if (known) return false;
    await this.events.record(tx, {
      shopId,
      type: 'BudgetAlert',
      actor: 'system',
      subjectType: 'shop',
      subjectId: shopId,
      payload: { level: status.state, month: status.month, spentDh: status.spentDh, budgetDh: status.budgetDh },
    });
    return true;
  }
}
