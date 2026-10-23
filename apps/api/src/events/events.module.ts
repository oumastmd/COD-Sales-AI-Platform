import { Global, Module } from '@nestjs/common';
import { DispatchEventsHandler } from './dispatch-events.handler.js';
import { EventsService } from './events.service.js';

@Global()
@Module({ providers: [EventsService, DispatchEventsHandler], exports: [EventsService] })
export class EventsModule {}
