import { Body, Controller, Get, Param, ParseUUIDPipe, Post } from '@nestjs/common';
import { ApiBearerAuth, ApiTags } from '@nestjs/swagger';
import { CurrentUserId } from '../auth/current-user.decorator';
import { CloudOcrStubDto, CreateOcrResultDto } from './dto/create-ocr-result.dto';
import { OcrService } from './ocr.service';

@ApiTags('ocr')
@ApiBearerAuth()
@Controller()
export class OcrController {
  constructor(private readonly ocr: OcrService) {}

  @Post('attachments/:id/ocr')
  record(
    @CurrentUserId() ownerId: string,
    @Param('id', ParseUUIDPipe) id: string,
    @Body() dto: CreateOcrResultDto,
  ) {
    return this.ocr.record(ownerId, id, dto);
  }

  @Get('attachments/:id/ocr')
  list(@CurrentUserId() ownerId: string, @Param('id', ParseUUIDPipe) id: string) {
    return this.ocr.listForAttachment(ownerId, id);
  }

  /** Swap point for Vision / Textract. Intentionally 501. */
  @Post('ocr/cloud')
  cloud(@Body() _dto: CloudOcrStubDto) {
    return this.ocr.cloudRecognize();
  }
}
