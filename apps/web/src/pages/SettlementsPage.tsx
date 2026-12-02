import {
  Button,
  Card,
  CardContent,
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
import { adminGet, adminSend } from '../lib/api';
import { ROAVAN } from '../lib/constants';
import { displayName, formatInr } from '../lib/format';
import type { AdminUser, Settlement, SettlementSummary, Trip } from '../lib/types';

export function SettlementsPage() {
  const toast = useToast();
  const [rows, setRows] = useState<Settlement[]>([]);
  const [users, setUsers] = useState<AdminUser[]>([]);
  const [trips, setTrips] = useState<Trip[]>([]);
  const [summary, setSummary] = useState<SettlementSummary | null>(null);
  const [open, setOpen] = useState(false);
  const [editing, setEditing] = useState<Settlement | null>(null);
  const [form, setForm] = useState({
    fromUserId: '',
    toUserId: '',
    amountInr: '',
    tripId: '',
    note: '',
    settledOn: new Date().toISOString().slice(0, 10),
  });
  const [pending, setPending] = useState<Settlement | null>(null);

  async function load() {
    const [s, u, t, sum] = await Promise.all([
      adminGet<Settlement[]>('/settlements'),
      adminGet<AdminUser[]>('/users'),
      adminGet<Trip[]>('/trips'),
      adminGet<SettlementSummary>('/settlements/summary'),
    ]);
    setRows(s);
    setUsers(u);
    setTrips(t);
    setSummary(sum);
  }

  useEffect(() => {
    void load().catch((err) => toast.show(errorMessage(err), 'error'));
  }, []);

  const name = (id?: string) => displayName(id, users);

  async function save() {
    try {
      const payload = {
        fromUserId: form.fromUserId,
        toUserId: form.toUserId,
        amountInr: Number(form.amountInr),
        tripId: form.tripId || undefined,
        note: form.note || undefined,
        settledOn: form.settledOn,
      };
      if (editing) await adminSend(`/settlements/${editing.id}`, 'PATCH', payload);
      else await adminSend('/settlements', 'POST', payload);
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
        title="Settlements"
        subtitle={`${ROAVAN} paybacks. Suggested transfers come from shared expenses only.`}
        actionLabel="Record settlement"
        onAction={() => {
          setEditing(null);
          setForm({
            fromUserId: users[0]?.id ?? '',
            toUserId: users[1]?.id ?? '',
            amountInr: '',
            tripId: '',
            note: '',
            settledOn: new Date().toISOString().slice(0, 10),
          });
          setOpen(true);
        }}
      />
      <Card sx={{ mb: 3 }}>
        <CardContent>
          <Typography variant="h6" gutterBottom>
            Who owes whom
          </Typography>
          <Table size="small">
            <TableHead>
              <TableRow>
                <TableCell>From</TableCell>
                <TableCell>To</TableCell>
                <TableCell align="right">Suggested</TableCell>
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
      <Table>
        <TableHead>
          <TableRow>
            <TableCell>Date</TableCell>
            <TableCell>From</TableCell>
            <TableCell>To</TableCell>
            <TableCell align="right">Amount</TableCell>
            <TableCell>Note</TableCell>
            <TableCell />
          </TableRow>
        </TableHead>
        <TableBody>
          {rows.map((row) => (
            <TableRow key={row.id}>
              <TableCell>{row.settledOn}</TableCell>
              <TableCell>{name(row.fromUserId)}</TableCell>
              <TableCell>{name(row.toUserId)}</TableCell>
              <TableCell align="right">{formatInr(row.amountInr)}</TableCell>
              <TableCell>{row.note ?? '—'}</TableCell>
              <TableCell align="right">
                <Button
                  onClick={() => {
                    setEditing(row);
                    setForm({
                      fromUserId: row.fromUserId,
                      toUserId: row.toUserId,
                      amountInr: String(row.amountInr),
                      tripId: row.tripId ?? '',
                      note: row.note ?? '',
                      settledOn: row.settledOn,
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
        <DialogTitle>{editing ? 'Edit settlement' : 'Record settlement'}</DialogTitle>
        <DialogContent>
          <Stack spacing={2} sx={{ mt: 1 }}>
            <TextField
              select
              label="From"
              value={form.fromUserId}
              onChange={(e) => setForm({ ...form, fromUserId: e.target.value })}
            >
              {users.map((u) => (
                <MenuItem key={u.id} value={u.id}>
                  {u.displayName}
                </MenuItem>
              ))}
            </TextField>
            <TextField
              select
              label="To"
              value={form.toUserId}
              onChange={(e) => setForm({ ...form, toUserId: e.target.value })}
            >
              {users.map((u) => (
                <MenuItem key={u.id} value={u.id}>
                  {u.displayName}
                </MenuItem>
              ))}
            </TextField>
            <TextField
              label="Amount (INR)"
              type="number"
              value={form.amountInr}
              onChange={(e) => setForm({ ...form, amountInr: e.target.value })}
            />
            <TextField
              select
              label="Trip / group"
              value={form.tripId}
              onChange={(e) => setForm({ ...form, tripId: e.target.value })}
            >
              <MenuItem value="">None</MenuItem>
              {trips.map((t) => (
                <MenuItem key={t.id} value={t.id}>
                  {t.name}
                </MenuItem>
              ))}
            </TextField>
            <TextField
              label="Settled on"
              type="date"
              value={form.settledOn}
              onChange={(e) => setForm({ ...form, settledOn: e.target.value })}
              slotProps={{ inputLabel: { shrink: true } }}
            />
            <TextField label="Note" value={form.note} onChange={(e) => setForm({ ...form, note: e.target.value })} />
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
        title="Delete settlement"
        body="Remove this settlement?"
        onClose={() => setPending(null)}
        onConfirm={() => {
          if (!pending) return;
          void adminSend(`/settlements/${pending.id}`, 'DELETE')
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
