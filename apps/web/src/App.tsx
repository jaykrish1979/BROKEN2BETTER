import { Alert, Box, Button, Typography } from '@mui/material';
import type { ReactNode } from 'react';
import { Navigate, Route, Routes } from 'react-router-dom';
import { useAuth } from './auth/AuthProvider';
import { isJayanSuperAdmin } from './lib/privacy';
import { AppShell } from './layout/AppShell';
import { BudgetsPage } from './pages/BudgetsPage';
import { CategoriesPage, PaymentMethodsPage } from './pages/CatalogPages';
import { DashboardPage } from './pages/DashboardPage';
import { ExpensesPage } from './pages/ExpensesPage';
import { LoginPage } from './pages/LoginPage';
import { SettingsPage } from './pages/SettingsPage';
import { SettlementsPage } from './pages/SettlementsPage';
import { TripsPage } from './pages/TripsPage';
import { UsersPage } from './pages/UsersPage';

function Guard({ children }: { children: ReactNode }) {
  const { user } = useAuth();
  if (!user) return <Navigate to="/login" replace />;
  if (!isJayanSuperAdmin(user)) {
    return (
      <Box sx={{ p: 4, maxWidth: 560 }}>
        <Typography variant="h5" gutterBottom>
          Super-admin only
        </Typography>
        <Alert severity="warning" sx={{ mb: 2 }}>
          Sign in as Jayan (jayan@jasp.local). This console never shows personal expenses.
        </Alert>
        <Button href="/login" variant="contained">
          Back to sign in
        </Button>
      </Box>
    );
  }
  return children;
}

export function App() {
  return (
    <Routes>
      <Route path="/login" element={<LoginPage />} />
      <Route
        element={
          <Guard>
            <AppShell />
          </Guard>
        }
      >
        <Route path="/" element={<DashboardPage />} />
        <Route path="/expenses" element={<ExpensesPage />} />
        <Route path="/settlements" element={<SettlementsPage />} />
        <Route path="/trips" element={<TripsPage />} />
        <Route path="/users" element={<UsersPage />} />
        <Route path="/categories" element={<CategoriesPage />} />
        <Route path="/payment-methods" element={<PaymentMethodsPage />} />
        <Route path="/budgets" element={<BudgetsPage />} />
        <Route path="/settings" element={<SettingsPage />} />
      </Route>
      <Route path="*" element={<Navigate to="/" replace />} />
    </Routes>
  );
}
