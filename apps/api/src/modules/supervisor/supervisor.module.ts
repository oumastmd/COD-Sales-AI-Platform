import { Module } from '@nestjs/common';
import { AgentsModule } from '../agents/agents.module.js';
import { AiModule } from '../ai/ai.module.js';
import { AssessOrderHandler, AssessPendingOrdersHandler, SupervisorTrigger } from './assess-order.handler.js';
import { SupervisorService } from './supervisor.service.js';

@Module({ imports: [AgentsModule, AiModule], providers: [SupervisorService, AssessOrderHandler, AssessPendingOrdersHandler, SupervisorTrigger], exports: [SupervisorService] })
export class SupervisorModule {}
