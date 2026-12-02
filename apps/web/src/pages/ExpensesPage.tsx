import {
  Button,
  Dialog,
  DialogActions,
  DialogContent,
  DialogTitle,
  MenuItem,
  Stack,
  Table,
  TableBody,
  TableCell,
  TableHead,
  TableRow,
  TextField,
  Typography,
} from '@mui/material';
import { useEffect, useState } from 'react';
import { ConfirmDialog } from '../components/ConfirmDialog';
import { errorMessage, useToast } from '../components/Feedback';
import { PageHeader } from '../components/PageHeader';
import { adminExpenses, adminGet, adminSend } from '../lib/api';
import { NECESSITIES, ROAVAN, ROAVAN_GROUP_ID, SPLIT_METHODS } from '../lib/constants';
import { displayName, formatInr } from '../lib/format';
import { rejectPersonalLines, roavanBreakdown } from '../lib/privacy';
import type { AdminUser, Category, Expense, PaymentMethod, Trip } from '../lib/types';

type FormState = {
  amountInr: string;
  occurredOn: string;
  merchant: string;
  note: string;
  paidByUserId: string;
  tripId: string;
  categoryId: string;
  paymentMethodId: string;
  necessity: string;
  splitMethod: string;
  participantIds: string[];
};

const today = () => new Date().toISOString().slice(0, 10);

function emptyForm(users: AdminUser[]): FormState {
  return {
    amountInr: '',
    occurredOn: today(),
    merchant: '',
    note: '',
    paidByUserId: users[0]?.id ?? '',
    tripId: ROAVAN_GROUP_ID,
    categoryId: '',
    paymentMethodId: '',
    necessity: 'necessary',
    splitMethod: 'equal',
    participantIds: users.map((u) => u.id),
  };
}

export function ExpensesPage() {
  const toast = useToast();
  const [users, setUsers] = useState<AdminUser[]>([]);
  const [categories, setCategories] = useState<Category[]>([]);
  const [methods, setMethods] = useState<PaymentMethod[]>([]);
  const [trips, setTrips] = useState<Trip[]>([]);
  const [rows, setRows] = useState<Expense[]>([]);
  const [open, setOpen] = useState(false);
  const [editing, setEditing] = useState<Expense | null>(null);
  const [form, setForm] = useState<FormState>(emptyForm([]));
  const [pendingDelete, setPendingDelete] = useState<Expense | null>(null);

  async function load() {
    const [u, c, m, t, e] = await Promise.all([
      adminGet<AdminUser[]>('/users'),
      adminGet<Category[]>('/categories'),
      adminGet<PaymentMethod[]>('/payment-methods'),
      adminGet<Trip[]>('/trips'),
      adminExpenses('?limit=100'),
    ]);
    setUsers(u);
    setCategories(c);
    setMethods(m);
    setTrips(t);
    setRows(rejectPersonalLines(e.items as Expense[]));
  }

  useEffect(() => {
    void load().catch((err) => toast.show(errorMessage(err), 'error'));
  }, []);

  const name = (id?: string | null) => displayName(id ?? undefined, users);

  function startCreate() {
    setEditing(null);
    setForm(emptyForm(users));
    setOpen(true);
  }

  function startEdit(row: Expense) {
    setEditing(row);
    setForm({
      amountInr: String(row.amountInr),
      occurredOn: row.occurredOn,
      merchant: row.merchant ?? '',
      note: row.note ?? '',
      paidByUserId: row.paidByUserId,
      tripId: row.tripId ?? ROAVAN_GROUP_ID,
      categoryId: row.categoryId ?? '',
      paymentMethodId: row.paymentMethodId ?? '',
      necessity: row.necessity,
      splitMethod: row.splitMethod,
      participantIds: (row.participants ?? row.shares ?? []).map((p) => p.userId),
    });
    setOpen(true);
  }

  function body() {
    const participantIds = form.participantIds.length >= 2 ? form.participantIds : users.map((u) => u.id);
    return {
      amountInr: Number(form.amountInr),
      visibility: 'shared',
      splitMethod: form.splitMethod,
      necessity: form.necessity,
      paidByUserId: form.paidByUserId,
      tripId: form.tripId || ROAVAN_GROUP_ID,
      categoryId: form.categoryId || undefined,
      paymentMethodId: form.paymentMethodId || undefined,
      merchant: form.merchant || undefined,
      note: form.note || undefined,
      occurredOn: form.occurredOn,
      participants: participantIds.map((userId) => ({ userId })),
    };
  }

  async function save() {
    try {
      if (editing) await adminSend(`/expenses/${editing.id}`, 'PATCH', body());
      else await adminSend('/expenses', 'POST', body());
      setOpen(false);
      await load();
      toast.show('Saved');
    } catch (err) {
      toast.show(errorMessage(err), 'error');
    }
  }

  return (
    <>
      <PageHeader
        title={`${ROAVAN} expenses`}
        subtitle="Shared household only. Totals, each person's share, who paid, and who owes whom. Personal expenses are never listed."
        actionLabel="Add expense"
        onAction={startCreate}
      />
      <Table>
        <TableHead>
          <TableRow>
            <TableCell>Date</TableCell>
            <TableCell>Merchant</TableCell>
            <TableCell>Paid by</TableCell>
            <TableCell>Shares</TableCell>
            <TableCell>Owes</TableCell>
            <TableCell align="right">Total</TableCell>
            <TableCell />
          </TableRow>
        </TableHead>
        <TableBody>
          {rows.map((row) => {
            const view = roavanBreakdown(row, row.participants ?? row.shares ?? []);
            return (
              <TableRow key={row.id}>
                <TableCell>{row.occurredOn}</TableCell>
                <TableCell>
                  <Typography variant="body2">{row.merchant ?? '—'}</Typography>
                  <Typography variant="caption" color="text.secondary">
                    {ROAVAN}
                  </Typography>
                </TableCell>
                <TableCell>{name(view.paidByUserId)}</TableCell>
                <TableCell>
                  {view.shares.map((s) => (
                    <Typography key={s.userId} variant="body2">
                      {name(s.userId)} · {formatInr(s.shareAmountInr)}
                    </Typography>
                  ))}
                </TableCell>
                <TableCell>
                  {view.owes.length === 0
                    ? '—'
                    : view.owes.map((o) => (
                        <Typography key={`${o.fromUserId}-${o.toUserId}`} variant="body2">
                          {name(o.fromUserId)} → {name(o.toUserId)} {formatInr(o.amountInr)}
                        </Typography>
                      ))}
                </TableCell>
                <TableCell align="right">{formatInr(view.totalInr)}</TableCell>
                <TableCell align="right">
                  <Button onClick={() => startEdit(row)}>Edit</Button>
                  <Button color="error" onClick={() => setPendingDelete(row)}>
                    Delete
                  </Button>
                </TableCell>
              </TableRow>
            );
          })}
        </TableBody>
      </Table>
      <Dialog open={open} onClose={() => setOpen(false)} fullWidth maxWidth="sm">
        <DialogTitle>{editing ? 'Edit Roavan expense' : 'Add Roavan expense'}</DialogTitle>
        <DialogContent>
          <Stack spacing={2} sx={{ mt: 1 }}>
            <TextField
              label="Amount (INR)"
              type="number"
              value={form.amountInr}
              onChange={(e) => setForm({ ...form, amountInr: e.target.value })}
              required
            />
            <TextField
              label="Date"
              type="date"
              value={form.occurredOn}
              onChange={(e) => setForm({ ...form, occurredOn: e.target.value })}
              slotProps={{ inputLabel: { shrink: true } }}
            />
            <TextField
              label="Merchant"
              value={form.merchant}
              onChange={(e) => setForm({ ...form, merchant: e.target.value })}
            />
            <TextField
              select
              label="Paid by"
              value={form.paidByUserId}
              onChange={(e) => setForm({ ...form, paidByUserId: e.target.value })}
            >
              {users.map((u) => (
                <MenuItem key={u.id} value={u.id}>
                  {u.displayName}
                </MenuItem>
              ))}
            </TextField>
            <TextField
              select
              label="Participants"
              value={form.participantIds}
              onChange={(e) => {
                const value = e.target.value;
                setForm({
                  ...form,
                  participantIds: typeof value === 'string' ? value.split(',') : value,
                });
              }}
              slotProps={{ select: { multiple: true } }}
            >
              {users.map((u) => (
                <MenuItem key={u.id} value={u.id}>
                  {u.displayName}
                </MenuItem>
              ))}
            </TextField>
            <TextField
              select
              label="Trip / group"
              value={form.tripId}
              onChange={(e) => setForm({ ...form, tripId: e.target.value })}
            >
              {trips.map((t) => (
                <MenuItem key={t.id} value={t.id}>
                  {t.name}
                </MenuItem>
              ))}
            </TextField>
            <TextField
              select
              label="Category"
              value={form.categoryId}
              onChange={(e) => setForm({ ...form, categoryId: e.target.value })}
            >
              <MenuItem value="">None</MenuItem>
              {categories.map((c) => (
                <MenuItem key={c.id} value={c.id}>
                  {c.name}
                </MenuItem>
              ))}
            </TextField>
            <TextField
              select
              label="Payment method"
              value={form.paymentMethodId}
              onChange={(e) => setForm({ ...form, paymentMethodId: e.target.value })}
            >
              <MenuItem value="">None</MenuItem>
              {methods.map((c) => (
                <MenuItem key={c.id} value={c.id}>
                  {c.name}
                </MenuItem>
              ))}
            </TextField>
            <TextField
              select
              label="Split"
              value={form.splitMethod}
              onChange={(e) => setForm({ ...form, splitMethod: e.target.value })}
            >
              {SPLIT_METHODS.map((m) => (
                <MenuItem key={m} value={m}>
                  {m}
                </MenuItem>
              ))}
            </TextField>
            <TextField
              select
              label="Necessity"
              value={form.necessity}
              onChange={(e) => setForm({ ...form, necessity: e.target.value })}
            >
              {NECESSITIES.map((m) => (
                <MenuItem key={m} value={m}>
                  {m}
                </MenuItem>
              ))}
            </TextField>
            <TextField
              label="Note"
              value={form.note}
              onChange={(e) => setForm({ ...form, note: e.target.value })}
            />
          </Stack>
        </DialogContent>
        <DialogActions>
          <Button onClick={() => setOpen(false)}>Cancel</Button>
          <Button variant="contained" onClick={() => void save()}>
            Save
          </Button>
        </DialogActions>
      </Dialog>
      <ConfirmDialog
        open={Boolean(pendingDelete)}
        title="Delete Roavan expense"
        body="Remove this shared expense? Personal expenses cannot appear here."
        onClose={() => setPendingDelete(null)}
        onConfirm={() => {
          if (!pendingDelete) return;
          void adminSend(`/expenses/${pendingDelete.id}`, 'DELETE')
            .then(() => load())
            .then(() => toast.show('Deleted'))
            .catch((err) => toast.show(errorMessage(err), 'error'))
            .finally(() => setPendingDelete(null));
        }}
      />
      {toast.node}
    </>
  );
}
