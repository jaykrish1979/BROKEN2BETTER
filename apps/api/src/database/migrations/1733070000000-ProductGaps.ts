import { MigrationInterface, QueryRunner } from 'typeorm';
import { runSqlFile } from '../run-sql';

export class ProductGaps1733070000000 implements MigrationInterface {
  name = 'ProductGaps1733070000000';

  public async up(queryRunner: QueryRunner): Promise<void> {
    await runSqlFile(queryRunner, '004_product_gaps.sql');
  }

  public async down(queryRunner: QueryRunner): Promise<void> {
    await queryRunner.query('DROP POLICY IF EXISTS monthly_reports_visible ON monthly_reports');
    await queryRunner.query('DROP TABLE IF EXISTS monthly_reports');
    await queryRunner.query('ALTER TABLE expenses DROP COLUMN IF EXISTS title');
    await queryRunner.query('ALTER TABLE expenses DROP COLUMN IF EXISTS distance_km');
    await queryRunner.query('ALTER TABLE expenses DROP COLUMN IF EXISTS rate_inr_per_km');
    await queryRunner.query('ALTER TABLE budgets DROP CONSTRAINT IF EXISTS budgets_visibility_check');
    await queryRunner.query('ALTER TABLE budgets DROP COLUMN IF EXISTS visibility');
  }
}
