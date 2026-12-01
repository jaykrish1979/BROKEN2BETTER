import { Module } from '@nestjs/common';
import { TypeOrmModule } from '@nestjs/typeorm';
import { AttachmentsModule } from '../attachments/attachments.module';
import { OcrController } from './ocr.controller';
import { OcrService } from './ocr.service';
import { ReceiptOcrResult } from './receipt-ocr-result.entity';

@Module({
  imports: [TypeOrmModule.forFeature([ReceiptOcrResult]), AttachmentsModule],
  controllers: [OcrController],
  providers: [OcrService],
})
export class OcrModule {}
