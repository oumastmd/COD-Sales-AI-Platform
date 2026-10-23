import { Module } from '@nestjs/common';
import { CostsModule } from '../costs/costs.module.js';
import { AiProvider } from './ai-provider.js';
import { AiRunsService } from './ai-runs.service.js';
import { AiService } from './ai.service.js';
import { BudgetService } from './budget.service.js';

@Module({
  imports: [CostsModule],
  providers: [AiProvider, AiService, AiRunsService, BudgetService],
  exports: [AiService, AiRunsService, BudgetService, AiProvider],
})
export class AiModule {}
