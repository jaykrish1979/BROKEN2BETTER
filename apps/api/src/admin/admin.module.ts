import { Module } from '@nestjs/common';
import { BudgetsModule } from '../budgets/budgets.module';
import { CategoriesModule } from '../categories/categories.module';
import { ExpensesModule } from '../expenses/expenses.module';
import { PaymentMethodsModule } from '../payment-methods/payment-methods.module';
import { SettlementsModule } from '../settlements/settlements.module';
import { TripsModule } from '../trips/trips.module';
import { UsersModule } from '../users/users.module';
import { AdminBudgetsController } from './admin-budgets.controller';
import { AdminCategoriesController, AdminPaymentMethodsController } from './admin-catalogs.controller';
import { AdminExpensesController } from './admin-expenses.controller';
import { AdminSettingsController } from './admin-settings.controller';
import { AdminSettlementsController } from './admin-settlements.controller';
import { AdminTripsController } from './admin-trips.controller';
import { AdminUsersController } from './admin-users.controller';

@Module({
  imports: [
    UsersModule,
    ExpensesModule,
    CategoriesModule,
    PaymentMethodsModule,
    TripsModule,
    BudgetsModule,
    SettlementsModule,
  ],
  controllers: [
    AdminUsersController,
    AdminExpensesController,
    AdminCategoriesController,
    AdminPaymentMethodsController,
    AdminTripsController,
    AdminBudgetsController,
    AdminSettlementsController,
    AdminSettingsController,
  ],
})
export class AdminModule {}
