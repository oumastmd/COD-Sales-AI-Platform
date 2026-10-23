import { Module } from '@nestjs/common';
import { GraphClient } from './graph-client.js';

/** The Graph API client, shared by receiving (media) and sending. */
@Module({ providers: [GraphClient], exports: [GraphClient] })
export class GraphModule {}
