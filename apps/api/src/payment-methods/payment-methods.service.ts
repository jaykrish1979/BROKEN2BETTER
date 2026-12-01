import { ConflictException, ForbiddenException, Injectable, NotFoundException } from '@nestjs/common';
import { InjectRepository } from '@nestjs/typeorm';
import { IsNull, Repository } from 'typeorm';
import { PaymentKind } from '../common/enums';
import { PaymentMethod } from './payment-method.entity';

@Injectable()
export class PaymentMethodsService {
  constructor(
    @InjectRepository(PaymentMethod) private readonly methods: Repository<PaymentMethod>,
  ) {}

  list(userId: string) {
    return this.methods.find({
      where: [{ isSystem: true, ownerId: IsNull() }, { ownerId: userId }],
      order: { isSystem: 'DESC', name: 'ASC' },
    });
  }

  async create(userId: string, name: string, kind: PaymentKind) {
    const trimmed = name.trim();
    const clash = await this.methods.findOne({ where: { ownerId: userId, name: trimmed } });
    if (clash) throw new ConflictException('Payment method already exists');
    return this.methods.save(
      this.methods.create({ ownerId: userId, name: trimmed, kind, isSystem: false }),
    );
  }

  async remove(userId: string, id: string) {
    const row = await this.methods.findOne({ where: { id } });
    if (!row) throw new NotFoundException('Payment method not found');
    if (row.isSystem || row.ownerId !== userId) {
      throw new ForbiddenException('Cannot delete a system or another user payment method');
    }
    await this.methods.remove(row);
    return { ok: true };
  }
}
