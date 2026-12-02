import { Module } from '@nestjs/common';
import { APP_GUARD } from '@nestjs/core';
import { ConfigModule, ConfigService } from '@nestjs/config';
import { TypeOrmModule } from '@nestjs/typeorm';
import { AdminModule } from './admin/admin.module';
import { AttachmentsModule } from './attachments/attachments.module';
import { AuditModule } from './audit/audit.module';
import { AuthModule } from './auth/auth.module';
import { JwtAuthGuard } from './auth/jwt-auth.guard';
import { BudgetsModule } from './budgets/budgets.module';
import { CategoriesModule } from './categories/categories.module';
import { ALL_ENTITIES } from './database/entities';
import { ExpensesModule } from './expenses/expenses.module';
import { ExportsModule } from './exports/exports.module';
import { HealthModule } from './health/health.module';
import { InsightsModule } from './insights/insights.module';
import { NotificationsModule } from './notifications/notifications.module';
import { OcrModule } from './ocr/ocr.module';
import { PaymentMethodsModule } from './payment-methods/payment-methods.module';
import { RecurringModule } from './recurring/recurring.module';
import { ReportsModule } from './reports/reports.module';
import { SearchModule } from './search/search.module';
import { SettlementsModule } from './settlements/settlements.module';
import { TripsModule } from './trips/trips.module';
import { UsersModule } from './users/users.module';

@Module({
  imports: [
    ConfigModule.forRoot({ isGlobal: true, envFilePath: ['.env'] }),
    TypeOrmModule.forRootAsync({
      inject: [ConfigService],
      useFactory: (config: ConfigService) => ({
        type: 'postgres',
        host: config.get('DATABASE_HOST', 'localhost'),
        port: Number(config.get('DATABASE_PORT', 5432)),
        username: config.get('DATABASE_USER', 'jasp'),
        password: config.get('DATABASE_PASSWORD', 'jasp'),
        database: config.get('DATABASE_NAME', 'jasp'),
        entities: ALL_ENTITIES,
        synchronize: false,
        migrationsRun: false,
      }),
    }),
    HealthModule,
    AuthModule,
    AdminModule,
    UsersModule,
    CategoriesModule,
    PaymentMethodsModule,
    TripsModule,
    ExpensesModule,
    SettlementsModule,
    BudgetsModule,
    RecurringModule,
    ReportsModule,
    NotificationsModule,
    InsightsModule,
    SearchModule,
    ExportsModule,
    AttachmentsModule,
    OcrModule,
    AuditModule,
  ],
  providers: [
    {
      provide: APP_GUARD,
      useClass: JwtAuthGuard,
    },
  ],
})
export class AppModule {}
