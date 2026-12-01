import { Injectable, NotImplementedException } from '@nestjs/common';
import { ObjectStorage, StoredObject } from './object-storage';

/**
 * DigitalOcean Spaces backend — not wired in this slice.
 * Swap: set STORAGE_BACKEND=spaces and implement put() with AWS SDK v3
 * (S3-compatible: endpoint, region, bucket, key/secret from env).
 */
@Injectable()
export class SpacesObjectStorage implements ObjectStorage {
  async put(_params: {
    ownerId: string;
    filename: string;
    body: Buffer;
    mimeType: string;
  }): Promise<StoredObject> {
    throw new NotImplementedException(
      'DigitalOcean Spaces is not enabled. Keep STORAGE_BACKEND=local or implement SpacesObjectStorage.',
    );
  }
}
