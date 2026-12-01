import { Test } from '@nestjs/testing';
import { HealthController } from './health.controller';

describe('HealthController', () => {
  it('reports the core API', async () => {
    const module = await Test.createTestingModule({
      controllers: [HealthController],
    }).compile();
    const controller = module.get(HealthController);
    expect(controller.check()).toEqual({
      ok: true,
      service: 'jasp-api',
      currency: 'INR',
      slice: 'core+admin',
    });
  });
});
