import { ConflictException, ForbiddenException, Injectable, NotFoundException } from '@nestjs/common';
import { InjectRepository } from '@nestjs/typeorm';
import { IsNull, Repository } from 'typeorm';
import { Category } from './category.entity';

@Injectable()
export class CategoriesService {
  constructor(@InjectRepository(Category) private readonly categories: Repository<Category>) {}

  list(userId: string) {
    return this.categories.find({
      where: [{ isSystem: true, ownerId: IsNull() }, { ownerId: userId }],
      order: { isSystem: 'DESC', name: 'ASC' },
    });
  }

  async create(userId: string, name: string, icon?: string) {
    const trimmed = name.trim();
    const clash = await this.categories.findOne({ where: { ownerId: userId, name: trimmed } });
    if (clash) throw new ConflictException('Category already exists');
    return this.categories.save(
      this.categories.create({ ownerId: userId, name: trimmed, icon: icon ?? null, isSystem: false }),
    );
  }

  async remove(userId: string, id: string) {
    const row = await this.categories.findOne({ where: { id } });
    if (!row) throw new NotFoundException('Category not found');
    if (row.isSystem || row.ownerId !== userId) {
      throw new ForbiddenException('Cannot delete a system or another user category');
    }
    await this.categories.remove(row);
    return { ok: true };
  }

  listAll() {
    return this.categories.find({ order: { isSystem: 'DESC', name: 'ASC' } });
  }

  async adminCreate(dto: { name: string; icon?: string; isSystem?: boolean; ownerId?: string | null }) {
    const trimmed = dto.name.trim();
    const ownerId = dto.isSystem ? null : (dto.ownerId ?? null);
    const clash = await this.categories.findOne({
      where: ownerId ? { ownerId, name: trimmed } : { isSystem: true, name: trimmed },
    });
    if (clash) throw new ConflictException('Category already exists');
    return this.categories.save(
      this.categories.create({
        ownerId,
        name: trimmed,
        icon: dto.icon ?? null,
        isSystem: Boolean(dto.isSystem),
      }),
    );
  }

  async adminUpdate(id: string, dto: { name?: string; icon?: string | null }) {
    const row = await this.categories.findOne({ where: { id } });
    if (!row) throw new NotFoundException('Category not found');
    if (dto.name) row.name = dto.name.trim();
    if (dto.icon !== undefined) row.icon = dto.icon;
    return this.categories.save(row);
  }

  async adminRemove(id: string) {
    const row = await this.categories.findOne({ where: { id } });
    if (!row) throw new NotFoundException('Category not found');
    if (row.isSystem) {
      throw new ForbiddenException('Cannot delete a system category');
    }
    await this.categories.remove(row);
    return { ok: true };
  }
}
