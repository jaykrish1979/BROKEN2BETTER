import { Injectable, NotImplementedException } from '@nestjs/common';
import { InjectRepository } from '@nestjs/typeorm';
import { Repository } from 'typeorm';
import { AttachmentsService } from '../attachments/attachments.service';
import { CreateOcrResultDto } from './dto/create-ocr-result.dto';
import { parseReceiptText } from './receipt-text.parser';
import { ReceiptOcrResult } from './receipt-ocr-result.entity';

@Injectable()
export class OcrService {
  constructor(
    @InjectRepository(ReceiptOcrResult)
    private readonly results: Repository<ReceiptOcrResult>,
    private readonly attachments: AttachmentsService,
  ) {}

  async record(
    ownerId: string,
    attachmentId: string,
    dto: CreateOcrResultDto,
  ): Promise<ReceiptOcrResult> {
    await this.attachments.getOwned(attachmentId, ownerId);

    let merchant = dto.parsedMerchant ?? null;
    let amount = dto.parsedAmountInr ?? null;
    let date = dto.parsedDate ?? null;
    let confidence = dto.confidence ?? null;

    if (dto.reparse && dto.rawText) {
      const parsed = parseReceiptText(dto.rawText);
      merchant = merchant ?? parsed.merchant;
      amount = amount ?? parsed.amountInr;
      date = date ?? parsed.date;
      confidence = confidence ?? parsed.confidence;
    }

    const row = this.results.create({
      attachmentId,
      engine: dto.engine,
      rawText: dto.rawText ?? null,
      parsedMerchant: merchant,
      parsedAmountInr: amount,
      parsedDate: date,
      confidence,
    });
    return this.results.save(row);
  }

  async listForAttachment(ownerId: string, attachmentId: string) {
    await this.attachments.getOwned(attachmentId, ownerId);
    return this.results.find({
      where: { attachmentId },
      order: { createdAt: 'DESC' },
    });
  }

  cloudRecognize(): never {
    throw new NotImplementedException(
      'Cloud OCR is not enabled. Use on-device ML Kit and POST /v1/attachments/:id/ocr. ' +
        'To swap later: implement Google Cloud Vision or Textract here and set Flutter OcrEngine to CloudOcrEngine.',
    );
  }
}
