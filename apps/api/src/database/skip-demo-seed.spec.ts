import { skipDemoSeed } from './skip-demo-seed';

describe('skipDemoSeed', () => {
  it('skips by default so production restarts cannot restore dummy merchants', () => {
    expect(skipDemoSeed({})).toBe(true);
    expect(skipDemoSeed({ NODE_ENV: 'development' })).toBe(true);
    expect(skipDemoSeed({ NODE_ENV: 'production' })).toBe(true);
  });

  it('skips when SKIP_DEMO_SEED is set', () => {
    expect(skipDemoSeed({ SKIP_DEMO_SEED: '1' })).toBe(true);
    expect(skipDemoSeed({ SKIP_DEMO_SEED: 'true' })).toBe(true);
  });

  it('inserts demo rows only when SEED_DEMO or SKIP_DEMO_SEED=0 is set', () => {
    expect(skipDemoSeed({ SEED_DEMO: '1' })).toBe(false);
    expect(skipDemoSeed({ SKIP_DEMO_SEED: '0' })).toBe(false);
    expect(skipDemoSeed({ SKIP_DEMO_SEED: '1', SEED_DEMO: '1' })).toBe(false);
  });
});
