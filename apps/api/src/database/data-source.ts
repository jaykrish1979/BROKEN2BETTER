import 'reflect-metadata';
import { DataSource } from 'typeorm';
import { Attachment } from '../attachments/attachment.entity';
import { ReceiptOcrResult } from '../ocr/receipt-ocr-result.entity';
import { User } from '../users/user.entity';
import { CreateAttachmentsAndOcr1733050000000 } from './migrations/1733050000000-CreateAttachmentsAndOcr';

export default new DataSource({
  type: 'postgres',
  host: process.env.DATABASE_HOST ?? 'localhost',
  port: Number(process.env.DATABASE_PORT ?? 5432),
  username: process.env.DATABASE_USER ?? 'jasp',
  password: process.env.DATABASE_PASSWORD ?? 'jasp',
  database: process.env.DATABASE_NAME ?? 'jasp',
  entities: [User, Attachment, ReceiptOcrResult],
  migrations: [CreateAttachmentsAndOcr1733050000000],
  synchronize: false,
});
