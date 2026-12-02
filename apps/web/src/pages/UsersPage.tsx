import {
  Button,
  Dialog,
  DialogActions,
  DialogContent,
  DialogTitle,
  FormControlLabel,
  Stack,
  Switch,
  Table,
  TableBody,
  TableCell,
  TableHead,
  TableRow,
  TextField,
  Chip,
} from '@mui/material';
import { useEffect, useState } from 'react';
import { ConfirmDialog } from '../components/ConfirmDialog';
import { errorMessage, useToast } from '../components/Feedback';
import { PageHeader } from '../components/PageHeader';
import { adminGet, adminSend } from '../lib/api';
import type { AdminUser } from '../lib/types';

const empty = {
  email: '',
  displayName: '',
  password: '',
  isActive: true,
};

export function UsersPage() {
  const toast = useToast();
  const [rows, setRows] = useState<AdminUser[]>([]);
  const [open, setOpen] = useState(false);
  const [editing, setEditing] = useState<AdminUser | null>(null);
  const [form, setForm] = useState(empty);
  const [pendingDelete, setPendingDelete] = useState<AdminUser | null>(null);

  async function load() {
    setRows(await adminGet<AdminUser[]>('/users'));
  }

  useEffect(() => {
    void load().catch((err) => toast.show(errorMessage(err), 'error'));
  }, []);

  function startCreate() {
    setEditing(null);
    setForm(empty);
    setOpen(true);
  }

  function startEdit(row: AdminUser) {
    setEditing(row);
    setForm({
      email: row.email,
      displayName: row.displayName,
      password: '',
      isActive: row.isActive,
    });
    setOpen(true);
  }

  async function save() {
    try {
      if (editing) {
        await adminSend(`/users/${editing.id}`, 'PATCH', {
          email: form.email,
          displayName: form.displayName,
          isActive: form.isActive,
          password: form.password || undefined,
        });
      } else {
        await adminSend('/users', 'POST', form);
      }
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
        title="Users"
        subtitle="Create and manage JASP accounts. Partner super-admins (Jayan and Shinoj) cannot be deactivated."
        actionLabel="Add user"
        onAction={startCreate}
      />
      <Table>
        <TableHead>
          <TableRow>
            <TableCell>Name</TableCell>
            <TableCell>Email</TableCell>
            <TableCell>Role</TableCell>
            <TableCell>Active</TableCell>
            <TableCell />
          </TableRow>
        </TableHead>
        <TableBody>
          {rows.map((row) => (
            <TableRow key={row.id}>
              <TableCell>{row.displayName}</TableCell>
              <TableCell>{row.email}</TableCell>
              <TableCell>
                {row.isSuperAdmin ? <Chip size="small" color="primary" label="Super-admin" /> : 'Member'}
              </TableCell>
              <TableCell>{row.isActive ? 'Yes' : 'No'}</TableCell>
              <TableCell align="right">
                <Button onClick={() => startEdit(row)}>Edit</Button>
                {!row.isSuperAdmin && (
                  <Button color="error" onClick={() => setPendingDelete(row)}>
                    Deactivate
                  </Button>
                )}
              </TableCell>
            </TableRow>
          ))}
        </TableBody>
      </Table>
      <Dialog open={open} onClose={() => setOpen(false)} fullWidth maxWidth="sm">
        <DialogTitle>{editing ? 'Edit user' : 'Add user'}</DialogTitle>
        <DialogContent>
          <Stack spacing={2} sx={{ mt: 1 }}>
            <TextField
              label="Display name"
              value={form.displayName}
              onChange={(e) => setForm({ ...form, displayName: e.target.value })}
            />
            <TextField
              label="Email"
              type="email"
              value={form.email}
              onChange={(e) => setForm({ ...form, email: e.target.value })}
            />
            <TextField
              label={editing ? 'New password (optional)' : 'Password'}
              type="password"
              value={form.password}
              onChange={(e) => setForm({ ...form, password: e.target.value })}
            />
            <FormControlLabel
              control={
                <Switch
                  checked={form.isActive}
                  onChange={(e) => setForm({ ...form, isActive: e.target.checked })}
                />
              }
              label="Active"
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
        title="Deactivate user"
        body={`Deactivate ${pendingDelete?.displayName ?? ''}? They will not be able to sign in.`}
        onClose={() => setPendingDelete(null)}
        onConfirm={() => {
          if (!pendingDelete) return;
          void adminSend(`/users/${pendingDelete.id}`, 'DELETE')
            .then(() => load())
            .then(() => toast.show('Deactivated'))
            .catch((err) => toast.show(errorMessage(err), 'error'))
            .finally(() => setPendingDelete(null));
        }}
      />
      {toast.node}
    </>
  );
}
