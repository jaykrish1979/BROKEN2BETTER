import { ForbiddenException, Injectable, NotFoundException } from '@nestjs/common';
import { InjectRepository } from '@nestjs/typeorm';
import { Repository } from 'typeorm';
import { AuditService } from '../audit/audit.service';
import { CreateTripDto, UpdateTripDto } from './dto';
import { TripMember } from './trip-member.entity';
import { Trip } from './trip.entity';

@Injectable()
export class TripsService {
  constructor(
    @InjectRepository(Trip) private readonly trips: Repository<Trip>,
    @InjectRepository(TripMember) private readonly members: Repository<TripMember>,
    private readonly audit: AuditService,
  ) {}

  async list(userId: string) {
    const memberships = await this.members.find({ where: { userId } });
    const ids = memberships.map((m) => m.tripId);
    if (ids.length === 0) return [];
    return this.trips
      .createQueryBuilder('t')
      .where('t.id IN (:...ids)', { ids })
      .andWhere('t.deleted_at IS NULL')
      .orderBy('t.starts_on', 'DESC')
      .getMany();
  }

  async getVisible(userId: string, id: string) {
    const trip = await this.trips.findOne({ where: { id } });
    if (!trip) throw new NotFoundException('Trip not found');
    const member = await this.members.findOne({ where: { tripId: id, userId } });
    if (!member) throw new ForbiddenException('Not a member of this trip');
    const roster = await this.members.find({ where: { tripId: id } });
    return { ...trip, members: roster };
  }

  async create(userId: string, dto: CreateTripDto) {
    const trip = await this.trips.save(
      this.trips.create({
        ownerId: userId,
        name: dto.name.trim(),
        place: dto.place ?? null,
        startsOn: dto.startsOn ?? null,
        endsOn: dto.endsOn ?? null,
        notes: dto.notes ?? null,
      }),
    );
    const memberIds = new Set([userId, ...(dto.memberIds ?? [])]);
    for (const memberId of memberIds) {
      await this.members.save(
        this.members.create({
          tripId: trip.id,
          userId: memberId,
          role: memberId === userId ? 'owner' : 'member',
        }),
      );
    }
    await this.audit.record({
      actorId: userId,
      action: 'trip.create',
      entityType: 'trip',
      entityId: trip.id,
    });
    return this.getVisible(userId, trip.id);
  }

  async update(userId: string, id: string, dto: UpdateTripDto) {
    const trip = await this.requireOwner(userId, id);
    if (dto.name != null) trip.name = dto.name.trim();
    if (dto.place !== undefined) trip.place = dto.place ?? null;
    if (dto.startsOn !== undefined) trip.startsOn = dto.startsOn ?? null;
    if (dto.endsOn !== undefined) trip.endsOn = dto.endsOn ?? null;
    if (dto.notes !== undefined) trip.notes = dto.notes ?? null;
    await this.trips.save(trip);
    return this.getVisible(userId, id);
  }

  async remove(userId: string, id: string) {
    await this.requireOwner(userId, id);
    await this.trips.softDelete(id);
    await this.audit.record({
      actorId: userId,
      action: 'trip.delete',
      entityType: 'trip',
      entityId: id,
    });
    return { ok: true };
  }

  async addMember(userId: string, tripId: string, memberId: string) {
    await this.requireOwner(userId, tripId);
    const existing = await this.members.findOne({ where: { tripId, userId: memberId } });
    if (existing) return this.getVisible(userId, tripId);
    await this.members.save(
      this.members.create({ tripId, userId: memberId, role: 'member' }),
    );
    return this.getVisible(userId, tripId);
  }

  async removeMember(userId: string, tripId: string, memberId: string) {
    const trip = await this.requireOwner(userId, tripId);
    if (memberId === trip.ownerId) {
      throw new ForbiddenException('Cannot remove the trip owner');
    }
    await this.members.delete({ tripId, userId: memberId });
    return this.getVisible(userId, tripId);
  }

  async assertMember(userId: string, tripId: string) {
    const member = await this.members.findOne({ where: { tripId, userId } });
    if (!member) throw new ForbiddenException('Not a member of this trip');
    return member;
  }

  async adminList() {
    return this.trips.find({ order: { startsOn: 'DESC', createdAt: 'DESC' } });
  }

  async adminGet(id: string) {
    const trip = await this.trips.findOne({ where: { id } });
    if (!trip || trip.deletedAt) throw new NotFoundException('Trip not found');
    const roster = await this.members.find({ where: { tripId: id } });
    return { ...trip, members: roster };
  }

  async adminCreate(adminId: string, dto: CreateTripDto) {
    return this.create(adminId, dto);
  }

  async adminUpdate(id: string, dto: UpdateTripDto) {
    const trip = await this.trips.findOne({ where: { id } });
    if (!trip || trip.deletedAt) throw new NotFoundException('Trip not found');
    if (dto.name != null) trip.name = dto.name.trim();
    if (dto.place !== undefined) trip.place = dto.place ?? null;
    if (dto.startsOn !== undefined) trip.startsOn = dto.startsOn ?? null;
    if (dto.endsOn !== undefined) trip.endsOn = dto.endsOn ?? null;
    if (dto.notes !== undefined) trip.notes = dto.notes ?? null;
    await this.trips.save(trip);
    return this.adminGet(id);
  }

  async adminRemove(adminId: string, id: string) {
    const trip = await this.trips.findOne({ where: { id } });
    if (!trip || trip.deletedAt) throw new NotFoundException('Trip not found');
    await this.trips.softDelete(id);
    await this.audit.record({
      actorId: adminId,
      action: 'trip.delete',
      entityType: 'trip',
      entityId: id,
    });
    return { ok: true };
  }

  async adminAddMember(tripId: string, memberId: string) {
    await this.adminGet(tripId);
    const existing = await this.members.findOne({ where: { tripId, userId: memberId } });
    if (!existing) {
      await this.members.save(this.members.create({ tripId, userId: memberId, role: 'member' }));
    }
    return this.adminGet(tripId);
  }

  async adminRemoveMember(tripId: string, memberId: string) {
    const trip = await this.trips.findOne({ where: { id: tripId } });
    if (!trip || trip.deletedAt) throw new NotFoundException('Trip not found');
    if (memberId === trip.ownerId) {
      throw new ForbiddenException('Cannot remove the trip owner');
    }
    await this.members.delete({ tripId, userId: memberId });
    return this.adminGet(tripId);
  }

  private async requireOwner(userId: string, id: string) {
    const trip = await this.trips.findOne({ where: { id } });
    if (!trip) throw new NotFoundException('Trip not found');
    if (trip.ownerId !== userId) throw new ForbiddenException('Only the trip owner can do that');
    return trip;
  }
}
