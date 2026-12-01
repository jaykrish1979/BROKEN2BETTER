import { createHash } from 'node:crypto';
import { mkdir, writeFile } from 'node:fs/promises';
import { dirname, join } from 'node:path';
import { Injectable } from '@nestjs/common';
import { ConfigService } from '@nestjs/config';
import { randomUUID } from 'node:crypto';
import { ObjectStorage, StoredObject } from './object-storage';

@Injectable()
export class LocalDiskStorage implements ObjectStorage {
  constructor(private readonly config: ConfigService) {}

  async put(params: {
    ownerId: string;
    filename: string;
    body: Buffer;
    mimeType: string;
  }): Promise<StoredObject> {
    const safe = params.filename.replace(/[^A-Za-z0-9._-]+/g, '_').slice(0, 80);
    const key = `local/${params.ownerId}/${randomUUID()}-${safe || 'receipt'}`;
    const root = this.config.get<string>('UPLOADS_DIR') ?? './uploads';
    const absolute = join(root, key);
    await mkdir(dirname(absolute), { recursive: true });
    await writeFile(absolute, params.body);
    const checksumSha256 = createHash('sha256').update(params.body).digest('hex');
    return {
      backend: 'local',
      key,
      checksumSha256,
      byteSize: params.body.length,
    };
  }
}
