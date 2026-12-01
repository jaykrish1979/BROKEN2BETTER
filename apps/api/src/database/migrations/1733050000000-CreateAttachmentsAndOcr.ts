import { existsSync, readFileSync } from 'node:fs';
import { join } from 'node:path';
import { MigrationInterface, QueryRunner } from 'typeorm';

export class CreateAttachmentsAndOcr1733050000000 implements MigrationInterface {
  name = 'CreateAttachmentsAndOcr1733050000000';

  public async up(queryRunner: QueryRunner): Promise<void> {
    const sql = readFileSync(this.sqlPath(), 'utf8');
    const statements = sql
      .split(';')
      .map((part) => part.trim())
      .filter((part) => part.length > 0);
    for (const statement of statements) {
      await queryRunner.query(statement);
    }
  }

  private sqlPath(): string {
    const candidates = [
      join(__dirname, '..', 'sql', '001_attachments.sql'),
      join(process.cwd(), 'src', 'database', 'sql', '001_attachments.sql'),
    ];
    const found = candidates.find((path) => existsSync(path));
    if (!found) {
      throw new Error('001_attachments.sql not found (build should copy database/sql).');
    }
    return found;
  }

  public async down(queryRunner: QueryRunner): Promise<void> {
    await queryRunner.query('DROP TABLE IF EXISTS receipt_ocr_results');
    await queryRunner.query('DROP TABLE IF EXISTS attachments');
    await queryRunner.query('DROP TABLE IF EXISTS users');
  }
}
