import { MigrationInterface, QueryRunner } from 'typeorm';
import { runSqlFile } from '../run-sql';

export class UserPin1733080000000 implements MigrationInterface {
  name = 'UserPin1733080000000';

  public async up(queryRunner: QueryRunner): Promise<void> {
    await runSqlFile(queryRunner, '005_user_pin.sql');
  }

  public async down(queryRunner: QueryRunner): Promise<void> {
    await queryRunner.query('ALTER TABLE users DROP COLUMN IF EXISTS pin_hash');
  }
}
