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
}
