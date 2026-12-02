import {
  BadRequestException,
  ForbiddenException,
  Inject,
  Injectable,
  NotFoundException,
} from '@nestjs/common';
import { InjectRepository } from '@nestjs/typeorm';
import { Repository } from 'typeorm';
import { randomUUID } from 'node:crypto';
import { CreateAttachmentDto } from './dto/create-attachment.dto';
import { Attachment } from './attachment.entity';
import { ObjectStorage } from './storage/object-storage';
import { OBJECT_STORAGE } from './storage/storage.token';

const ALLOWED_MIME = new Set(['image/jpeg', 'image/png', 'image/webp']);

@Injectable()
export class AttachmentsService {
  constructor(
    @InjectRepository(Attachment)
    private readonly attachments: Repository<Attachment>,
    @Inject(OBJECT_STORAGE) private readonly storage: ObjectStorage,
  ) {}

  async create(
    ownerId: string,
    dto: CreateAttachmentDto,
    file?: { originalname: string; mimetype: string; buffer: Buffer; size: number },
  ): Promise<Attachment> {
    if (file) {
      if (!ALLOWED_MIME.has(file.mimetype)) {
        throw new BadRequestException('Receipts must be JPEG, PNG, or WebP.');
      }
      const stored = await this.storage.put({
        ownerId,
        filename: file.originalname,
        body: file.buffer,
        mimeType: file.mimetype,
      });
      const row = this.attachments.create({
        ownerId,
        expenseId: dto.expenseId ?? null,
        originalFilename: file.originalname,
        mimeType: file.mimetype,
        byteSize: String(stored.byteSize),
        storageBackend: stored.backend,
        storageKey: stored.key,
        checksumSha256: stored.checksumSha256,
      });
      return this.attachments.save(row);
    }

    if (!dto.originalFilename || !dto.mimeType || dto.byteSize == null) {
      throw new BadRequestException(
        'Metadata-only uploads need originalFilename, mimeType, and byteSize.',
      );
    }
    if (!ALLOWED_MIME.has(dto.mimeType)) {
      throw new BadRequestException('Receipts must be JPEG, PNG, or WebP.');
    }

    const row = this.attachments.create({
      ownerId,
      expenseId: dto.expenseId ?? null,
      originalFilename: dto.originalFilename,
      mimeType: dto.mimeType,
      byteSize: String(dto.byteSize),
      storageBackend: 'local',
      storageKey: `pending/${ownerId}/${randomUUID()}`,
      checksumSha256: dto.checksumSha256 ?? null,
    });
    return this.attachments.save(row);
  }

  async getOwned(id: string, ownerId: string): Promise<Attachment> {
    const row = await this.attachments.findOne({ where: { id } });
    if (!row) throw new NotFoundException('Attachment not found');
    if (row.ownerId !== ownerId) {
      throw new ForbiddenException('Attachment belongs to another user');
    }
    return row;
  }

  list(ownerId: string, unattached?: boolean) {
    const qb = this.attachments
      .createQueryBuilder('a')
      .where('a.owner_id = :ownerId', { ownerId })
      .andWhere('a.deleted_at IS NULL')
      .orderBy('a.created_at', 'DESC');
    if (unattached) qb.andWhere('a.expense_id IS NULL');
    return qb.getMany();
  }

  async attachToExpense(ownerId: string, id: string, expenseId: string | null) {
    const row = await this.getOwned(id, ownerId);
    row.expenseId = expenseId;
    return this.attachments.save(row);
  }
}
