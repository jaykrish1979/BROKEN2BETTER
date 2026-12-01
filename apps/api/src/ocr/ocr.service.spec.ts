import { NotImplementedException } from '@nestjs/common';
import { OcrService } from './ocr.service';

describe('OcrService', () => {
  const ownerId = '11111111-1111-4111-8111-111111111111';
  const attachments = {
    getOwned: jest.fn(async () => ({ id: 'att-1', ownerId })),
  };
  const results = {
    create: (row: unknown) => row,
    save: jest.fn(async (row: unknown) => ({ id: 'ocr-1', ...(row as object) })),
    find: jest.fn(),
  };

  const service = new OcrService(results as never, attachments as never);

  it('reparses rawText when parsed fields are omitted', async () => {
    const row = await service.record(ownerId, 'att-1', {
      engine: 'mlkit',
      rawText: 'SAFFRON KITCHEN\nGrand Total ₹766.50\nDate: 01/12/2026\n',
      reparse: true,
    });
    expect(row.parsedMerchant).toContain('SAFFRON');
    expect(row.parsedAmountInr).toBe('766.50');
    expect(row.parsedDate).toBe('2026-12-01');
  });

  it('keeps cloud recognize as an explicit swap stub', () => {
    expect(() => service.cloudRecognize()).toThrow(NotImplementedException);
  });
});
