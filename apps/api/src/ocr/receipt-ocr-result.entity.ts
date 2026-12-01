import {
  Column,
  CreateDateColumn,
  Entity,
  PrimaryGeneratedColumn,
} from 'typeorm';

export type OcrEngineName = 'mlkit' | 'cloud_vision' | 'textract' | 'manual';

@Entity({ name: 'receipt_ocr_results' })
export class ReceiptOcrResult {
  @PrimaryGeneratedColumn('uuid')
  id!: string;

  @Column({ name: 'attachment_id', type: 'uuid' })
  attachmentId!: string;

  @Column({ type: 'text' })
  engine!: OcrEngineName;

  @Column({ name: 'raw_text', type: 'text', nullable: true })
  rawText!: string | null;

  @Column({
    name: 'parsed_amount_inr',
    type: 'numeric',
    precision: 14,
    scale: 2,
    nullable: true,
  })
  parsedAmountInr!: string | null;

  @Column({ name: 'parsed_merchant', type: 'text', nullable: true })
  parsedMerchant!: string | null;

  @Column({ name: 'parsed_date', type: 'date', nullable: true })
  parsedDate!: string | null;

  @Column({ type: 'jsonb', nullable: true })
  confidence!: Record<string, number> | null;

  @CreateDateColumn({ name: 'created_at', type: 'timestamptz' })
  createdAt!: Date;
}
