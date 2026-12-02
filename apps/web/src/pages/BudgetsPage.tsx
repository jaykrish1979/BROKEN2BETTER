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
} from '@mui/material';
import { useEffect, useState } from 'react';
import { ConfirmDialog } from '../components/ConfirmDialog';
import { errorMessage, useToast } from '../components/Feedback';
import { PageHeader } from '../components/PageHeader';
import { adminGet, adminSend } from '../lib/api';
import { ROAVAN } from '../lib/constants';
import { displayName, formatInr } from '../lib/format';
import type { AdminUser, Budget, Category } from '../lib/types';

export function BudgetsPage() {
  const toast = useToast();
  const [rows, setRows] = useState<Budget[]>([]);
  const [users, setUsers] = useState<AdminUser[]>([]);
  const [categories, setCategories] = useState<Category[]>([]);
  const [open, setOpen] = useState(false);
  const [editing, setEditing] = useState<Budget | null>(null);
  const now = new Date();
  const [form, setForm] = useState({
    ownerId: '',
    categoryId: '',
    year: String(now.getFullYear()),
    month: String(now.getMonth() + 1),
    amountInr: '',
    warnAtPercent: '80',
  });
  const [pending, setPending] = useState<Budget | null>(null);
  const [status, setStatus] = useState<Record<string, { spentInr: string; percentUsed: number }>>({});

  async function load() {
    const [b, u, c] = await Promise.all([
      adminGet<Budget[]>('/budgets'),
      adminGet<AdminUser[]>('/users'),
      adminGet<Category[]>('/categories'),
    ]);
    setRows(b);
    setUsers(u);
    setCategories(c);
    const pairs = await Promise.all(
      b.map(async (row) => {
        try {
          const s = await adminGet<{ spentInr: string; percentUsed: number }>(`/budgets/${row.id}/status`);
          return [row.id, s] as const;
        } catch {
          return [row.id, { spentInr: '0.00', percentUsed: 0 }] as const;
        }
      }),
    );
    setStatus(Object.fromEntries(pairs));
  }

  useEffect(() => {
    void load().catch((err) => toast.show(errorMessage(err), 'error'));
  }, []);

  async function save() {
    try {
      const payload = {
        ownerId: form.ownerId,
        categoryId: form.categoryId || undefined,
        year: Number(form.year),
        month: Number(form.month),
        amountInr: Number(form.amountInr),
        warnAtPercent: Number(form.warnAtPercent),
      };
      if (editing) await adminSend(`/budgets/${editing.id}`, 'PATCH', payload);
      else await adminSend('/budgets', 'POST', payload);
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
        title="Budgets"
        subtitle={`Caps per user. Status uses ${ROAVAN} spend only — personal lines are excluded.`}
        actionLabel="Add budget"
        onAction={() => {
          setEditing(null);
          setForm({
            ownerId: users[0]?.id ?? '',
            categoryId: '',
            year: String(now.getFullYear()),
            month: String(now.getMonth() + 1),
            amountInr: '',
            warnAtPercent: '80',
          });
          setOpen(true);
        }}
      />
      <Table>
        <TableHead>
          <TableRow>
            <TableCell>Owner</TableCell>
            <TableCell>Month</TableCell>
            <TableCell>Category</TableCell>
            <TableCell align="right">Cap</TableCell>
            <TableCell align="right">{ROAVAN} spent</TableCell>
            <TableCell />
          </TableRow>
        </TableHead>
        <TableBody>
          {rows.map((row) => (
            <TableRow key={row.id}>
              <TableCell>{displayName(row.ownerId, users)}</TableCell>
              <TableCell>
                {row.year}-{String(row.month).padStart(2, '0')}
              </TableCell>
              <TableCell>{categories.find((c) => c.id === row.categoryId)?.name ?? 'Overall'}</TableCell>
              <TableCell align="right">{formatInr(row.amountInr)}</TableCell>
              <TableCell align="right">
                {formatInr(status[row.id]?.spentInr)} ({status[row.id]?.percentUsed ?? 0}%)
              </TableCell>
              <TableCell align="right">
                <Button
                  onClick={() => {
                    setEditing(row);
                    setForm({
                      ownerId: row.ownerId,
                      categoryId: row.categoryId ?? '',
                      year: String(row.year),
                      month: String(row.month),
                      amountInr: String(row.amountInr),
                      warnAtPercent: String(row.warnAtPercent),
                    });
                    setOpen(true);
                  }}
                >
                  Edit
                </Button>
                <Button color="error" onClick={() => setPending(row)}>
                  Delete
                </Button>
              </TableCell>
            </TableRow>
          ))}
        </TableBody>
      </Table>
      <Dialog open={open} onClose={() => setOpen(false)} fullWidth maxWidth="sm">
        <DialogTitle>{editing ? 'Edit budget' : 'Add budget'}</DialogTitle>
        <DialogContent>
          <Stack spacing={2} sx={{ mt: 1 }}>
            <TextField
              select
              label="Owner"
              value={form.ownerId}
              onChange={(e) => setForm({ ...form, ownerId: e.target.value })}
              disabled={Boolean(editing)}
            >
              {users.map((u) => (
                <MenuItem key={u.id} value={u.id}>
                  {u.displayName}
                </MenuItem>
              ))}
            </TextField>
            <TextField
              select
              label="Category"
              value={form.categoryId}
              onChange={(e) => setForm({ ...form, categoryId: e.target.value })}
            >
              <MenuItem value="">Overall</MenuItem>
              {categories.map((c) => (
                <MenuItem key={c.id} value={c.id}>
                  {c.name}
                </MenuItem>
              ))}
            </TextField>
            <TextField label="Year" type="number" value={form.year} onChange={(e) => setForm({ ...form, year: e.target.value })} />
            <TextField label="Month" type="number" value={form.month} onChange={(e) => setForm({ ...form, month: e.target.value })} />
            <TextField
              label="Amount (INR)"
              type="number"
              value={form.amountInr}
              onChange={(e) => setForm({ ...form, amountInr: e.target.value })}
            />
            <TextField
              label="Warn at %"
              type="number"
              value={form.warnAtPercent}
              onChange={(e) => setForm({ ...form, warnAtPercent: e.target.value })}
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
        open={Boolean(pending)}
        title="Delete budget"
        body="Remove this budget?"
        onClose={() => setPending(null)}
        onConfirm={() => {
          if (!pending) return;
          void adminSend(`/budgets/${pending.id}`, 'DELETE')
            .then(() => load())
            .then(() => toast.show('Deleted'))
            .catch((err) => toast.show(errorMessage(err), 'error'))
            .finally(() => setPending(null));
        }}
      />
      {toast.node}
    </>
  );
}
