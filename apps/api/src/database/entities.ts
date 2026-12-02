import { Attachment } from '../attachments/attachment.entity';
import { AuditLog } from '../audit/audit-log.entity';
import { RefreshToken } from '../auth/refresh-token.entity';
import { Budget } from '../budgets/budget.entity';
import { Category } from '../categories/category.entity';
import { ExpenseParticipant } from '../expenses/expense-participant.entity';
import { Expense } from '../expenses/expense.entity';
import { Notification } from '../notifications/notification.entity';
import { ReceiptOcrResult } from '../ocr/receipt-ocr-result.entity';
import { PaymentMethod } from '../payment-methods/payment-method.entity';
import { RecurringExpense } from '../recurring/recurring-expense.entity';
import { MonthlyReport } from '../reports/monthly-report.entity';
import { Settlement } from '../settlements/settlement.entity';
import { TripMember } from '../trips/trip-member.entity';
import { Trip } from '../trips/trip.entity';
import { Profile } from '../users/profile.entity';
import { User } from '../users/user.entity';

export const ALL_ENTITIES = [
  User,
  Profile,
  RefreshToken,
  Category,
  PaymentMethod,
  Trip,
  TripMember,
  Expense,
  ExpenseParticipant,
  Settlement,
  Budget,
  RecurringExpense,
  MonthlyReport,
  Notification,
  AuditLog,
  Attachment,
  ReceiptOcrResult,
];
