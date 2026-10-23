import { Inject, Injectable, Logger } from '@nestjs/common';
import { sql } from 'kysely';
import { ENV } from '../../config/config.module.js';
import type { Env } from '../../config/env.js';
import { DatabaseService, type Db } from '../../database/database.service.js';
import { BudgetExceededError } from '../ai/ai-pricing.js';
import { AiService } from '../ai/ai.service.js';

export interface LearnedAnswer {
  id: string;
  question: string;
  answer: string;
  /** 1 = same question, 0 = nothing in common. */
  similarity: number;
}

const BATCH = 50;
const vectorLiteral = (vector: number[]): string => `[${vector.join(',')}]`;

/**
 * « Ce que l'IA a appris »: the answers the seller asked the AI to remember. Each question is turned into a vector once;
 * a customer's question is compared with them and the closest answers go to the agent. The catalog does not go through
 * here (it is entirely in the prompt).
 */
@Injectable()
export class KnowledgeService {
  private readonly logger = new Logger(KnowledgeService.name);

  constructor(
    @Inject(ENV) private readonly env: Env,
    private readonly database: DatabaseService,
    private readonly ai: AiService,
  ) {}

  /**
   * Computes the vector of every active answer that has none (new, or its question was edited: the database drops the old
   * vector), of one shop or of all. Returns how many were done. Stops quietly when the monthly budget is used up.
   */
  async embedPending(shopId?: string): Promise<number> {
    let query = this.database.db
      .selectFrom('knowledge_entries as e')
      .leftJoin('knowledge_embeddings as m', (join) => join.onRef('m.entry_id', '=', 'e.id').onRef('m.shop_id', '=', 'e.shop_id'))
      .select(['e.id', 'e.shop_id', 'e.question'])
      .where('e.active', '=', true)
      .where('m.entry_id', 'is', null);
    if (shopId) query = query.where('e.shop_id', '=', shopId);
    const pending = await query.orderBy('e.created_at').limit(BATCH).execute();
    let done = 0;
    for (const shop of new Set(pending.map((p) => p.shop_id))) {
      const entries = pending.filter((p) => p.shop_id === shop);
      try {
        const result = await this.ai.embed({ shopId: shop }, entries.map((e) => e.question));
        for (const [index, entry] of entries.entries()) {
          const vector = result.value[index];
          if (!vector) continue;
          await sql`
            insert into public.knowledge_embeddings (entry_id, shop_id, embedding, model)
            values (${entry.id}, ${shop}, ${vectorLiteral(vector)}::extensions.vector, ${result.model})
            on conflict (entry_id) do nothing`.execute(this.database.db);
          done += 1;
        }
      } catch (error) {
        if (!(error instanceof BudgetExceededError)) throw error;
        this.logger.warn({ shopId: shop }, 'learned answers not embedded: monthly budget used up');
      }
    }
    return done;
  }

  /**
   * The answers closest to what the customer wrote, if they are close enough (otherwise none: a weak match would mislead the
   * agent more than it helps). Costs one tiny embedding call, and only for shops that have learned something.
   */
  async search(shopId: string, customerTexts: string[], options: { sandbox?: boolean; conversationId?: string } = {}): Promise<LearnedAnswer[]> {
    const text = customerTexts.slice(-4).join('\n').trim();
    if ((text.match(/\p{L}/gu) ?? []).length < 4) return [];
    const known = await this.database.db.selectFrom('knowledge_embeddings').select('entry_id').where('shop_id', '=', shopId).limit(1).executeTakeFirst();
    if (!known) return [];
    let vector: number[] | undefined;
    try {
      vector = (await this.ai.embed({ shopId, conversationId: options.conversationId, sandbox: options.sandbox }, [text.slice(0, 2000)])).value[0];
    } catch (error) {
      if (error instanceof BudgetExceededError) return [];
      throw error;
    }
    if (!vector) return [];
    const literal = vectorLiteral(vector);
    const { rows } = await sql<{ id: string; question: string; answer: string; similarity: number }>`
      select e.id, e.question, e.answer, 1 - (m.embedding operator(extensions.<=>) ${literal}::extensions.vector) as similarity
      from public.knowledge_entries e
      join public.knowledge_embeddings m on m.entry_id = e.id and m.shop_id = e.shop_id
      where e.shop_id = ${shopId} and e.active
      order by m.embedding operator(extensions.<=>) ${literal}::extensions.vector
      limit ${this.env.KNOWLEDGE_MAX_RESULTS}`.execute(this.database.db);
    return rows.filter((row) => Number(row.similarity) >= this.env.KNOWLEDGE_MIN_SIMILARITY).map((row) => ({ id: row.id, question: row.question, answer: row.answer, similarity: Number(row.similarity) }));
  }

  /** Counts a use of each answer given to the agent (shown to the seller as « utilisée N fois »). */
  async markUsed(tx: Db, shopId: string, ids: string[]): Promise<void> {
    if (ids.length === 0) return;
    await tx.updateTable('knowledge_entries').set({ uses: sql<number>`uses + 1` }).where('shop_id', '=', shopId).where('id', 'in', ids).execute();
  }
}
