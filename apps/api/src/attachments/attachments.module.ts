import { Module } from '@nestjs/common';
import { ConfigService } from '@nestjs/config';
import { TypeOrmModule } from '@nestjs/typeorm';
import { Attachment } from './attachment.entity';
import { AttachmentsController } from './attachments.controller';
import { AttachmentsService } from './attachments.service';
import { LocalDiskStorage } from './storage/local-disk.storage';
import { SpacesObjectStorage } from './storage/spaces.storage';
import { OBJECT_STORAGE } from './storage/storage.token';

@Module({
  imports: [TypeOrmModule.forFeature([Attachment])],
  controllers: [AttachmentsController],
  providers: [
    AttachmentsService,
    LocalDiskStorage,
    SpacesObjectStorage,
    {
      provide: OBJECT_STORAGE,
      inject: [ConfigService, LocalDiskStorage, SpacesObjectStorage],
      useFactory: (
        config: ConfigService,
        local: LocalDiskStorage,
        spaces: SpacesObjectStorage,
      ) => (config.get('STORAGE_BACKEND') === 'spaces' ? spaces : local),
    },
  ],
  exports: [AttachmentsService],
})
export class AttachmentsModule {}
