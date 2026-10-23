import { Module } from '@nestjs/common';
import { GraphModule } from '../whatsapp/graph.module.js';
import { OutboundMessageService } from './outbound-message.service.js';
import { SendMessageFailedHandler, SendMessageHandler } from './send-message.handler.js';

@Module({
  imports: [GraphModule],
  // The failed-queue handler registers first: its queue is the dead letter queue of the other.
  providers: [OutboundMessageService, SendMessageFailedHandler, SendMessageHandler],
  exports: [OutboundMessageService],
})
export class OutboundModule {}
