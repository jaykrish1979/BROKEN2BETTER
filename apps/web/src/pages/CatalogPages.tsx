import {
  Button,
  Dialog,
  DialogActions,
  DialogContent,
  DialogTitle,
  FormControlLabel,
  MenuItem,
  Stack,
  Switch,
  Table,
  TableBody,
  TableCell,
  TableHead,
  TableRow,
  TextField,
} from '@mui/material';
import { useEffect, useState, type ReactNode } from 'react';
import { ConfirmDialog } from '../components/ConfirmDialog';
import { errorMessage, useToast } from '../components/Feedback';
import { PageHeader } from '../components/PageHeader';
import { adminGet, adminSend } from '../lib/api';
import { PAYMENT_KINDS } from '../lib/constants';
import type { Category, PaymentMethod } from '../lib/types';

export function CategoriesPage() {
  return (
    <CatalogTable
      title="Categories"
      subtitle="System and custom categories used by Roavan and personal expenses."
      path="/categories"
      columns={['Name', 'Icon', 'System']}
      render={(row: Category) => [row.name, row.icon ?? '—', row.isSystem ? 'Yes' : 'No']}
      fields={(form, setForm) => (
        <>
          <TextField label="Name" value={form.name} onChange={(e) => setForm({ ...form, name: e.target.value })} />
          <TextField label="Icon" value={form.icon} onChange={(e) => setForm({ ...form, icon: e.target.value })} />
          <FormControlLabel
            control={
              <Switch
                checked={Boolean(form.isSystem)}
                onChange={(e) => setForm({ ...form, isSystem: e.target.checked })}
              />
            }
            label="System category"
          />
        </>
      )}
      toPayload={(form) => ({ name: form.name, icon: form.icon || undefined, isSystem: form.isSystem })}
      empty={{ name: '', icon: '', isSystem: false }}
    />
  );
}

export function PaymentMethodsPage() {
  return (
    <CatalogTable
      title="Payment methods"
      subtitle="UPI, cards, cash, and custom methods."
      path="/payment-methods"
      columns={['Name', 'Kind', 'System']}
      render={(row: PaymentMethod) => [row.name, row.kind, row.isSystem ? 'Yes' : 'No']}
      fields={(form, setForm) => (
        <>
          <TextField label="Name" value={form.name} onChange={(e) => setForm({ ...form, name: e.target.value })} />
          <TextField
            select
            label="Kind"
            value={form.kind}
            onChange={(e) => setForm({ ...form, kind: e.target.value })}
          >
            {PAYMENT_KINDS.map((kind) => (
              <MenuItem key={kind} value={kind}>
                {kind}
              </MenuItem>
            ))}
          </TextField>
          <FormControlLabel
            control={
              <Switch
                checked={Boolean(form.isSystem)}
                onChange={(e) => setForm({ ...form, isSystem: e.target.checked })}
              />
            }
            label="System method"
          />
        </>
      )}
      toPayload={(form) => ({
        name: form.name,
        kind: form.kind,
        isSystem: form.isSystem,
      })}
      empty={{ name: '', kind: 'upi', isSystem: false }}
    />
  );
}

function CatalogTable<T extends { id: string; isSystem?: boolean }>(props: {
  title: string;
  subtitle: string;
  path: string;
  columns: string[];
  render: (row: T) => string[];
  fields: (form: Record<string, unknown>, setForm: (next: Record<string, unknown>) => void) => ReactNode;
  toPayload: (form: Record<string, unknown>) => unknown;
  empty: Record<string, unknown>;
}) {
  const toast = useToast();
  const [rows, setRows] = useState<T[]>([]);
  const [open, setOpen] = useState(false);
  const [editing, setEditing] = useState<T | null>(null);
  const [form, setForm] = useState<Record<string, unknown>>(props.empty);
  const [pending, setPending] = useState<T | null>(null);

  async function load() {
    setRows(await adminGet<T[]>(props.path));
  }

  useEffect(() => {
    void load().catch((err) => toast.show(errorMessage(err), 'error'));
  }, []);

  return (
    <>
      <PageHeader title={props.title} subtitle={props.subtitle} actionLabel="Add" onAction={() => {
        setEditing(null);
        setForm(props.empty);
        setOpen(true);
      }} />
      <Table>
        <TableHead>
          <TableRow>
            {props.columns.map((c) => (
              <TableCell key={c}>{c}</TableCell>
            ))}
            <TableCell />
          </TableRow>
        </TableHead>
        <TableBody>
          {rows.map((row) => (
            <TableRow key={row.id}>
              {props.render(row).map((cell, i) => (
                <TableCell key={i}>{cell}</TableCell>
              ))}
              <TableCell align="right">
                <Button
                  onClick={() => {
                    setEditing(row);
                    setForm(row as unknown as Record<string, unknown>);
                    setOpen(true);
                  }}
                >
                  Edit
                </Button>
                {!row.isSystem && (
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
        <DialogTitle>{editing ? 'Edit' : 'Add'}</DialogTitle>
        <DialogContent>
          <Stack spacing={2} sx={{ mt: 1 }}>
            {props.fields(form, setForm)}
          </Stack>
        </DialogContent>
        <DialogActions>
          <Button onClick={() => setOpen(false)}>Cancel</Button>
          <Button
            variant="contained"
            onClick={() => {
              void (async () => {
                try {
                  if (editing) await adminSend(`${props.path}/${editing.id}`, 'PATCH', props.toPayload(form));
                  else await adminSend(props.path, 'POST', props.toPayload(form));
                  setOpen(false);
                  await load();
                  toast.show('Saved');
                } catch (err) {
                  toast.show(errorMessage(err), 'error');
                }
              })();
            }}
          >
            Save
          </Button>
        </DialogActions>
      </Dialog>
      <ConfirmDialog
        open={Boolean(pending)}
        title="Delete"
        body="Remove this catalog item?"
        onClose={() => setPending(null)}
        onConfirm={() => {
          if (!pending) return;
          void adminSend(`${props.path}/${pending.id}`, 'DELETE')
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
