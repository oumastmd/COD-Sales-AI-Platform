import { Module } from '@nestjs/common';
import { GraphClient } from './graph-client.js';
import { MediaStorageService } from './media-storage.service.js';

/** The Graph API client and the chat media storage, shared by receiving (media) and sending. */
@Module({ providers: [GraphClient, MediaStorageService], exports: [GraphClient, MediaStorageService] })
export class GraphModule {}
