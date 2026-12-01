import { BadRequestException } from '@nestjs/common';
import { AttachmentsService } from './attachments.service';
import { ObjectStorage } from './storage/object-storage';

describe('AttachmentsService', () => {
  const ownerId = '11111111-1111-4111-8111-111111111111';
  const saved: unknown[] = [];

  const repo = {
    create: (row: unknown) => row,
    save: jest.fn(async (row: unknown) => {
      saved.push(row);
      return { id: 'att-1', ...(row as object) };
    }),
    findOne: jest.fn(),
  };

  const storage: ObjectStorage = {
    put: jest.fn(async () => ({
      backend: 'local' as const,
      key: 'local/x/file.jpg',
      checksumSha256: 'abc',
      byteSize: 12,
    })),
  };

  const service = new AttachmentsService(repo as never, storage);

  beforeEach(() => {
    saved.length = 0;
    jest.clearAllMocks();
  });

  it('stores an uploaded JPEG on the local backend', async () => {
    const row = await service.create(
      ownerId,
      {},
      {
        originalname: 'bill.jpg',
        mimetype: 'image/jpeg',
        buffer: Buffer.from('hello'),
        size: 5,
      },
    );
    expect(storage.put).toHaveBeenCalled();
    expect(row.storageKey).toBe('local/x/file.jpg');
    expect(row.originalFilename).toBe('bill.jpg');
  });

  it('accepts metadata-only rows without bytes', async () => {
    const row = await service.create(ownerId, {
      originalFilename: 'on-device.jpg',
      mimeType: 'image/jpeg',
      byteSize: 2048,
    });
    expect(storage.put).not.toHaveBeenCalled();
    expect(row.storageKey).toMatch(/^pending\//);
    expect(row.byteSize).toBe('2048');
  });

  it('rejects non-image metadata', async () => {
    await expect(
      service.create(ownerId, {
        originalFilename: 'notes.txt',
        mimeType: 'text/plain',
        byteSize: 10,
      }),
    ).rejects.toBeInstanceOf(BadRequestException);
  });
});
