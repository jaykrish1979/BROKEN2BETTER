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
import { ROAVAN, ROAVAN_GROUP_ID } from '../lib/constants';
import { displayName } from '../lib/format';
import type { AdminUser, Trip } from '../lib/types';

export function TripsPage() {
  const toast = useToast();
  const [rows, setRows] = useState<Trip[]>([]);
  const [users, setUsers] = useState<AdminUser[]>([]);
  const [open, setOpen] = useState(false);
  const [editing, setEditing] = useState<Trip | null>(null);
  const [form, setForm] = useState({
    name: '',
    place: '',
    startsOn: '',
    endsOn: '',
    notes: '',
    memberIds: [] as string[],
  });
  const [pending, setPending] = useState<Trip | null>(null);

  async function load() {
    const [t, u] = await Promise.all([adminGet<Trip[]>('/trips'), adminGet<AdminUser[]>('/users')]);
    const withMembers = await Promise.all(
      t.map(async (trip) => {
        try {
          return await adminGet<Trip>(`/trips/${trip.id}`);
        } catch {
          return trip;
        }
      }),
    );
    setRows(withMembers);
    setUsers(u);
  }

  useEffect(() => {
    void load().catch((err) => toast.show(errorMessage(err), 'error'));
  }, []);

  function startCreate() {
    setEditing(null);
    setForm({
      name: '',
      place: '',
      startsOn: '',
      endsOn: '',
      notes: '',
      memberIds: users.map((u) => u.id),
    });
    setOpen(true);
  }

  function startEdit(row: Trip) {
    setEditing(row);
    setForm({
      name: row.name,
      place: row.place ?? '',
      startsOn: row.startsOn ?? '',
      endsOn: row.endsOn ?? '',
      notes: row.notes ?? '',
      memberIds: (row.members ?? []).map((m) => m.userId),
    });
    setOpen(true);
  }

  async function save() {
    try {
      const payload = {
        name: form.name,
        place: form.place || undefined,
        startsOn: form.startsOn || undefined,
        endsOn: form.endsOn || undefined,
        notes: form.notes || undefined,
        memberIds: form.memberIds,
      };
      if (editing) await adminSend(`/trips/${editing.id}`, 'PATCH', payload);
      else await adminSend('/trips', 'POST', payload);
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
        title="Trips"
        subtitle={`${ROAVAN} is the default shared group. Other trips stay visible to members.`}
        actionLabel="Add trip"
        onAction={startCreate}
      />
      <Table>
        <TableHead>
          <TableRow>
            <TableCell>Name</TableCell>
            <TableCell>Place</TableCell>
            <TableCell>Dates</TableCell>
            <TableCell>Members</TableCell>
            <TableCell />
          </TableRow>
        </TableHead>
        <TableBody>
          {rows.map((row) => (
            <TableRow key={row.id}>
              <TableCell>
                {row.name}
                {row.id === ROAVAN_GROUP_ID ? ' · default group' : ''}
              </TableCell>
              <TableCell>{row.place ?? '—'}</TableCell>
              <TableCell>
                {[row.startsOn, row.endsOn].filter(Boolean).join(' → ') || '—'}
              </TableCell>
              <TableCell>
                {(row.members ?? []).map((m) => displayName(m.userId, users)).join(', ') || '—'}
              </TableCell>
              <TableCell align="right">
                <Button onClick={() => startEdit(row)}>Edit</Button>
                {row.id !== ROAVAN_GROUP_ID && (
                  <Button color="error" onClick={() => setPending(row)}>
                    Delete
                  </Button>
                )}
              </TableCell>
            </TableRow>
          ))}
        </TableBody>
      </Table>
      <Dialog open={open} onClose={() => setOpen(false)} fullWidth maxWidth="sm">
        <DialogTitle>{editing ? 'Edit trip' : 'Add trip'}</DialogTitle>
        <DialogContent>
          <Stack spacing={2} sx={{ mt: 1 }}>
            <TextField label="Name" value={form.name} onChange={(e) => setForm({ ...form, name: e.target.value })} />
            <TextField label="Place" value={form.place} onChange={(e) => setForm({ ...form, place: e.target.value })} />
            <TextField
              label="Starts on"
              type="date"
              value={form.startsOn}
              onChange={(e) => setForm({ ...form, startsOn: e.target.value })}
              slotProps={{ inputLabel: { shrink: true } }}
            />
            <TextField
              label="Ends on"
              type="date"
              value={form.endsOn}
              onChange={(e) => setForm({ ...form, endsOn: e.target.value })}
              slotProps={{ inputLabel: { shrink: true } }}
            />
            <TextField
              select
              label="Members"
              value={form.memberIds}
              onChange={(e) => {
                const value = e.target.value;
                setForm({ ...form, memberIds: typeof value === 'string' ? value.split(',') : value });
              }}
              slotProps={{ select: { multiple: true } }}
            >
              {users.map((u) => (
                <MenuItem key={u.id} value={u.id}>
                  {u.displayName}
                </MenuItem>
              ))}
            </TextField>
            <TextField label="Notes" value={form.notes} onChange={(e) => setForm({ ...form, notes: e.target.value })} />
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
        title="Delete trip"
        body="Soft-delete this trip?"
        onClose={() => setPending(null)}
        onConfirm={() => {
          if (!pending) return;
          void adminSend(`/trips/${pending.id}`, 'DELETE')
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
