import { Module } from '@nestjs/common';
import { AiModule } from '../ai/ai.module.js';
import { AnswerAdapterService } from './answer-adapter.service.js';
import { EscalationAnswerService } from './escalation-answer.service.js';
import { EscalationsController, HumanRequestsController } from './escalations.controller.js';
import { EscalationsService } from './escalations.service.js';
import { RelayAnswerHandler } from './relay-answer.handler.js';

@Module({
  imports: [AiModule],
  controllers: [EscalationsController, HumanRequestsController],
  providers: [EscalationsService, EscalationAnswerService, AnswerAdapterService, RelayAnswerHandler],
  exports: [EscalationsService],
})
export class EscalationsModule {}
