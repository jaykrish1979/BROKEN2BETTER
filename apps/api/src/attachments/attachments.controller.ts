import {
  Body,
  Controller,
  Get,
  Param,
  ParseUUIDPipe,
  Patch,
  Post,
  Query,
  UploadedFile,
  UseInterceptors,
} from '@nestjs/common';
import { ApiBearerAuth, ApiTags } from '@nestjs/swagger';
import { FileInterceptor } from '@nestjs/platform-express';
import { memoryStorage } from 'multer';
import { CurrentUserId } from '../auth/current-user.decorator';
import { AttachmentsService } from './attachments.service';
import { CreateAttachmentDto } from './dto/create-attachment.dto';

@ApiTags('attachments')
@ApiBearerAuth()
@Controller('attachments')
export class AttachmentsController {
  constructor(private readonly attachments: AttachmentsService) {}

  @Post()
  @UseInterceptors(
    FileInterceptor('file', {
      storage: memoryStorage(),
      limits: { fileSize: 10 * 1024 * 1024 },
    }),
  )
  create(
    @CurrentUserId() ownerId: string,
    @Body() dto: CreateAttachmentDto,
    @UploadedFile() file?: Express.Multer.File,
  ) {
    return this.attachments.create(ownerId, dto, file);
  }

  @Get()
  list(@CurrentUserId() ownerId: string, @Query('unattached') unattached?: string) {
    return this.attachments.list(ownerId, unattached === 'true' || unattached === '1');
  }

  @Get(':id')
  get(@CurrentUserId() ownerId: string, @Param('id', ParseUUIDPipe) id: string) {
    return this.attachments.getOwned(id, ownerId);
  }

  @Patch(':id')
  attach(
    @CurrentUserId() ownerId: string,
    @Param('id', ParseUUIDPipe) id: string,
    @Body() body: { expenseId?: string | null },
  ) {
    return this.attachments.attachToExpense(ownerId, id, body.expenseId ?? null);
  }
}
