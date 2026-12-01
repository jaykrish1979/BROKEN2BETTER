import { MigrationInterface, QueryRunner } from 'typeorm';
import { runSqlFile } from '../run-sql';

export class JaspCore1733060000000 implements MigrationInterface {
  name = 'JaspCore1733060000000';

  public async up(queryRunner: QueryRunner): Promise<void> {
    await runSqlFile(queryRunner, '002_jasp_core.sql');
    await runSqlFile(queryRunner, '003_rls.sql');
  }

  public async down(queryRunner: QueryRunner): Promise<void> {
    await queryRunner.query('DROP TABLE IF EXISTS audit_logs');
    await queryRunner.query('DROP TABLE IF EXISTS notifications');
    await queryRunner.query('DROP TABLE IF EXISTS recurring_expenses');
    await queryRunner.query('DROP TABLE IF EXISTS budgets');
    await queryRunner.query('DROP TABLE IF EXISTS settlements');
    await queryRunner.query('ALTER TABLE attachments DROP CONSTRAINT IF EXISTS attachments_expense_id_fkey');
    await queryRunner.query('DROP TABLE IF EXISTS expense_participants');
    await queryRunner.query('DROP TABLE IF EXISTS expenses');
    await queryRunner.query('DROP TABLE IF EXISTS trip_members');
    await queryRunner.query('DROP TABLE IF EXISTS trips');
    await queryRunner.query('DROP TABLE IF EXISTS payment_methods');
    await queryRunner.query('DROP TABLE IF EXISTS categories');
    await queryRunner.query('DROP TABLE IF EXISTS refresh_tokens');
    await queryRunner.query('DROP TABLE IF EXISTS profiles');
    await queryRunner.query('DROP FUNCTION IF EXISTS jasp_current_user_id()');
  }
}
