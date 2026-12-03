import 'reflect-metadata';
import { DataSource } from 'typeorm';
import { ALL_ENTITIES } from './entities';
import { CreateAttachmentsAndOcr1733050000000 } from './migrations/1733050000000-CreateAttachmentsAndOcr';
import { JaspCore1733060000000 } from './migrations/1733060000000-JaspCore';
import { ProductGaps1733070000000 } from './migrations/1733070000000-ProductGaps';
import { UserPin1733080000000 } from './migrations/1733080000000-UserPin';

export default new DataSource({
  type: 'postgres',
  host: process.env.DATABASE_HOST ?? 'localhost',
  port: Number(process.env.DATABASE_PORT ?? 5432),
  username: process.env.DATABASE_USER ?? 'jasp',
  password: process.env.DATABASE_PASSWORD ?? 'jasp',
  database: process.env.DATABASE_NAME ?? 'jasp',
  entities: ALL_ENTITIES,
  migrations: [
    CreateAttachmentsAndOcr1733050000000,
    JaspCore1733060000000,
    ProductGaps1733070000000,
    UserPin1733080000000,
  ],
  synchronize: false,
});
