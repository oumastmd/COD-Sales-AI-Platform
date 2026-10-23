import { Module } from '@nestjs/common';
import { AgentActionsService } from './agent-actions.service.js';

@Module({ providers: [AgentActionsService], exports: [AgentActionsService] })
export class AgentsModule {}
