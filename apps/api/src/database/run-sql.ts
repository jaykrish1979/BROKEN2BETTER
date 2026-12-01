import { existsSync, readFileSync } from 'node:fs';
import { join } from 'node:path';
import { QueryRunner } from 'typeorm';

export function resolveSqlFile(filename: string): string {
  const candidates = [
    join(__dirname, 'sql', filename),
    join(process.cwd(), 'src', 'database', 'sql', filename),
    join(process.cwd(), 'dist', 'database', 'sql', filename),
  ];
  const found = candidates.find((path) => existsSync(path));
  if (!found) {
    throw new Error(`${filename} not found (build should copy database/sql).`);
  }
  return found;
}

/** Run a .sql file as one script (preserves plpgsql $$ blocks). */
export async function runSqlFile(queryRunner: QueryRunner, filename: string): Promise<void> {
  const sql = readFileSync(resolveSqlFile(filename), 'utf8');
  await queryRunner.query(sql);
}
