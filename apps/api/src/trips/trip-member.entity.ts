import { Column, Entity, PrimaryColumn } from 'typeorm';
import { TripRole } from '../common/enums';

@Entity({ name: 'trip_members' })
export class TripMember {
  @PrimaryColumn({ name: 'trip_id', type: 'uuid' })
  tripId!: string;

  @PrimaryColumn({ name: 'user_id', type: 'uuid' })
  userId!: string;

  @Column({ type: 'text', default: 'member' })
  role!: TripRole;

  @Column({ name: 'joined_at', type: 'timestamptz', default: () => 'now()' })
  joinedAt!: Date;
}
