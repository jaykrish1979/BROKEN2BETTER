export type StoredObject = {
  backend: 'local' | 'spaces';
  key: string;
  checksumSha256: string;
  byteSize: number;
};

export interface ObjectStorage {
  put(params: {
    ownerId: string;
    filename: string;
    body: Buffer;
    mimeType: string;
  }): Promise<StoredObject>;
}
