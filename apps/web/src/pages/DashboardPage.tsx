import {
  Alert,
  Box,
  Card,
  CardContent,
  Stack,
  Table,
  TableBody,
  TableCell,
  TableHead,
  TableRow,
  Typography,
} from '@mui/material';
import { useEffect, useState } from 'react';
import { adminExpenses, adminGet } from '../lib/api';
import { ROAVAN } from '../lib/constants';
import { displayName, formatInr } from '../lib/format';
import { roavanBreakdown } from '../lib/privacy';
import type { AdminUser, Expense, SettlementSummary } from '../lib/types';

export function DashboardPage() {
  const [users, setUsers] = useState<AdminUser[]>([]);
  const [expenses, setExpenses] = useState<Expense[]>([]);
  const [summary, setSummary] = useState<SettlementSummary | null>(null);
  const [error, setError] = useState<string | null>(null);

  useEffect(() => {
    void (async () => {
      try {
        const [u, e, s] = await Promise.all([
          adminGet<AdminUser[]>('/users'),
          adminExpenses('?limit=100'),
          adminGet<SettlementSummary>('/settlements/summary'),
        ]);
        setUsers(u);
        setExpenses(e.items as Expense[]);
        setSummary(s);
      } catch (err) {
        setError(err instanceof Error ? err.message : 'Failed to load dashboard');
      }
    })();
  }, []);

  const total = expenses.reduce((sum, row) => sum + Number(row.amountInr ?? 0), 0);
  const name = (id?: string) => displayName(id, users);

  return (
    <Stack spacing={3}>
      <div>
        <Typography variant="h5">{ROAVAN} overview</Typography>
        <Typography variant="body2" color="text.secondary">
          Shared household only. Personal lines for Jayan and Shinoj are never loaded here.
        </Typography>
      </div>
      {error && <Alert severity="error">{error}</Alert>}
      <Stack direction={{ xs: 'column', md: 'row' }} spacing={2}>
        <Box sx={{ flex: 1 }}>
          <Stat title={`${ROAVAN} total`} value={formatInr(total)} />
        </Box>
        <Box sx={{ flex: 1 }}>
          <Stat title="Shared expenses" value={String(expenses.length)} />
        </Box>
        <Box sx={{ flex: 1 }}>
          <Stat title="Users" value={String(users.length)} />
        </Box>
      </Stack>
      <Card>
        <CardContent>
          <Typography variant="h6" gutterBottom>
            Who owes whom
          </Typography>
          <Table size="small">
            <TableHead>
              <TableRow>
                <TableCell>From</TableCell>
                <TableCell>To</TableCell>
                <TableCell align="right">Amount</TableCell>
              </TableRow>
            </TableHead>
            <TableBody>
              {(summary?.suggested ?? []).length === 0 && (
                <TableRow>
                  <TableCell colSpan={3}>Settled up</TableCell>
                </TableRow>
              )}
              {(summary?.suggested ?? []).map((row, i) => (
                <TableRow key={i}>
                  <TableCell>{name(row.fromUserId)}</TableCell>
                  <TableCell>{name(row.toUserId)}</TableCell>
                  <TableCell align="right">{formatInr(row.amountInr)}</TableCell>
                </TableRow>
              ))}
            </TableBody>
          </Table>
        </CardContent>
      </Card>
      <Card>
        <CardContent>
          <Typography variant="h6" gutterBottom>
            Recent {ROAVAN} expenses
          </Typography>
          <Table size="small">
            <TableHead>
              <TableRow>
                <TableCell>When</TableCell>
                <TableCell>Merchant</TableCell>
                <TableCell>Paid by</TableCell>
                <TableCell>Shares</TableCell>
                <TableCell align="right">Total</TableCell>
              </TableRow>
            </TableHead>
            <TableBody>
              {expenses.slice(0, 8).map((row) => {
                const view = roavanBreakdown(row, row.participants ?? row.shares ?? []);
                return (
                  <TableRow key={row.id}>
                    <TableCell>{row.occurredOn}</TableCell>
                    <TableCell>{row.merchant ?? '—'}</TableCell>
                    <TableCell>{name(view.paidByUserId)}</TableCell>
                    <TableCell>
                      {view.shares
                        .map((s) => `${name(s.userId)} ${formatInr(s.shareAmountInr)}`)
                        .join(' · ')}
                    </TableCell>
                    <TableCell align="right">{formatInr(view.totalInr)}</TableCell>
                  </TableRow>
                );
              })}
            </TableBody>
          </Table>
        </CardContent>
      </Card>
    </Stack>
  );
}

function Stat({ title, value }: { title: string; value: string }) {
  return (
    <Card>
      <CardContent>
        <Typography variant="body2" color="text.secondary">
          {title}
        </Typography>
        <Typography variant="h5">{value}</Typography>
      </CardContent>
    </Card>
  );
}
