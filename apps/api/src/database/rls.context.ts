import { DataSource, EntityManager } from 'typeorm';

/** Run work inside a transaction with SET LOCAL jasp.user_id for Postgres RLS. */
export async function withUserRls<T>(
  dataSource: DataSource,
  userId: string,
  work: (manager: EntityManager) => Promise<T>,
): Promise<T> {
  return dataSource.transaction(async (manager) => {
    await manager.query(`SELECT set_config('jasp.user_id', $1, true)`, [userId]);
    return work(manager);
  });
}
