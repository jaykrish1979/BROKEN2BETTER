/** Demo merchants/budgets/recurring never run unless explicitly opted in. */
export function skipDemoSeed(env: NodeJS.Dict<string | undefined> = process.env): boolean {
  const demo = (env.SEED_DEMO ?? '').trim().toLowerCase();
  if (['1', 'true', 'yes'].includes(demo)) return false;

  const flag = (env.SKIP_DEMO_SEED ?? '').trim().toLowerCase();
  if (['1', 'true', 'yes'].includes(flag)) return true;
  if (['0', 'false', 'no'].includes(flag)) return false;

  return true;
}
