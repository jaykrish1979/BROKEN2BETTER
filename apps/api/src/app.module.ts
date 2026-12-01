import { Module } from '@nestjs/common';
import { ConfigModule, ConfigService } from '@nestjs/config';
import { TypeOrmModule } from '@nestjs/typeorm';
import { AttachmentsModule } from './attachments/attachments.module';
import { Attachment } from './attachments/attachment.entity';
import { HealthModule } from './health/health.module';
import { OcrModule } from './ocr/ocr.module';
import { ReceiptOcrResult } from './ocr/receipt-ocr-result.entity';
import { User } from './users/user.entity';

@Module({
  imports: [
    ConfigModule.forRoot({ isGlobal: true, envFilePath: ['.env'] }),
    TypeOrmModule.forRootAsync({
      inject: [ConfigService],
      useFactory: (config: ConfigService) => ({
        type: 'postgres',
        host: config.get('DATABASE_HOST', 'localhost'),
        port: Number(config.get('DATABASE_PORT', 5432)),
        username: config.get('DATABASE_USER', 'jasp'),
        password: config.get('DATABASE_PASSWORD', 'jasp'),
        database: config.get('DATABASE_NAME', 'jasp'),
        entities: [User, Attachment, ReceiptOcrResult],
        synchronize: false,
        migrationsRun: false,
      }),
    }),
    HealthModule,
    AttachmentsModule,
    OcrModule,
  ],
})
export class AppModule {}
