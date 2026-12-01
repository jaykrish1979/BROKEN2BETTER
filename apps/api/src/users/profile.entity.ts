import { Column, CreateDateColumn, Entity, PrimaryColumn, UpdateDateColumn } from 'typeorm';
import { Theme } from '../common/enums';

@Entity({ name: 'profiles' })
export class Profile {
  @PrimaryColumn({ name: 'user_id', type: 'uuid' })
  userId!: string;

  @Column({ type: 'text', default: 'en-IN' })
  locale!: string;

  @Column({ type: 'text', default: 'INR' })
  currency!: string;

  @Column({ type: 'text', default: 'system' })
  theme!: Theme;

  @Column({ type: 'text', default: 'Asia/Calcutta' })
  timezone!: string;

  @Column({ name: 'avatar_url', type: 'text', nullable: true })
  avatarUrl!: string | null;

  @CreateDateColumn({ name: 'created_at', type: 'timestamptz' })
  createdAt!: Date;

  @UpdateDateColumn({ name: 'updated_at', type: 'timestamptz' })
  updatedAt!: Date;
}
