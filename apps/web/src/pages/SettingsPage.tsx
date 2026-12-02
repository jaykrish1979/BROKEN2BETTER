import { Alert, Button, Card, CardContent, MenuItem, Stack, TextField, Typography } from '@mui/material';
import { useColorScheme } from '@mui/material/styles';
import { useEffect, useState } from 'react';
import { errorMessage, useToast } from '../components/Feedback';
import { PageHeader } from '../components/PageHeader';
import { adminGet, adminSend } from '../lib/api';
import { ROAVAN, THEMES } from '../lib/constants';

type Settings = {
  superAdmin: { id: string; email: string; displayName: string };
  partners?: { id: string; email: string; displayName: string }[];
  profile: { locale: string; currency: string; theme: string; timezone: string };
  group?: { id: string; name: string };
  isolation?: { note: string; sharedGroup: string };
};

export function SettingsPage() {
  const toast = useToast();
  const { setMode } = useColorScheme();
  const [settings, setSettings] = useState<Settings | null>(null);
  const [form, setForm] = useState({
    displayName: '',
    locale: 'en-IN',
    currency: 'INR',
    theme: 'system',
    timezone: 'Asia/Calcutta',
  });

  useEffect(() => {
    void (async () => {
      try {
        const data = await adminGet<Settings>('/settings');
        setSettings(data);
        setForm({
          displayName: data.superAdmin.displayName,
          locale: data.profile.locale,
          currency: data.profile.currency,
          theme: data.profile.theme,
          timezone: data.profile.timezone,
        });
      } catch (err) {
        toast.show(errorMessage(err), 'error');
      }
    })();
  }, []);

  async function save() {
    try {
      const data = await adminSend<Settings>('/settings', 'PATCH', form);
      setSettings({ ...settings, ...data } as Settings);
      if (form.theme === 'light' || form.theme === 'dark' || form.theme === 'system') {
        setMode(form.theme);
      }
      toast.show('Settings saved');
    } catch (err) {
      toast.show(errorMessage(err), 'error');
    }
  }

  return (
    <>
      <PageHeader
        title="Settings"
        subtitle="Jayan and Shinoj are equal partner super-admins. Each edits their own profile."
      />
      <Alert severity="info" sx={{ mb: 3 }}>
        {settings?.isolation?.note ??
          `Personal expenses stay owner-only. Both partners manage ${ROAVAN} shared expenses, catalogs, users, and settings.`}
      </Alert>
      {(settings?.partners ?? []).length > 0 && (
        <Card sx={{ mb: 3 }}>
          <CardContent>
            <Typography variant="h6" gutterBottom>
              Partners
            </Typography>
            {settings?.partners?.map((p) => (
              <Typography key={p.id} variant="body2">
                {p.displayName} · {p.email}
              </Typography>
            ))}
          </CardContent>
        </Card>
      )}
      <Card>
        <CardContent>
          <Typography variant="h6" gutterBottom>
            Your profile
          </Typography>
          <Stack spacing={2} sx={{ maxWidth: 480 }}>
            <TextField
              label="Display name"
              value={form.displayName}
              onChange={(e) => setForm({ ...form, displayName: e.target.value })}
            />
            <TextField label="Email" value={settings?.superAdmin.email ?? ''} disabled />
            <TextField
              label="Locale"
              value={form.locale}
              onChange={(e) => setForm({ ...form, locale: e.target.value })}
            />
            <TextField
              label="Currency"
              value={form.currency}
              onChange={(e) => setForm({ ...form, currency: e.target.value })}
            />
            <TextField
              select
              label="Theme"
              value={form.theme}
              onChange={(e) => setForm({ ...form, theme: e.target.value })}
            >
              {THEMES.map((theme) => (
                <MenuItem key={theme} value={theme}>
                  {theme}
                </MenuItem>
              ))}
            </TextField>
            <TextField
              label="Timezone"
              value={form.timezone}
              onChange={(e) => setForm({ ...form, timezone: e.target.value })}
            />
            <TextField label="Shared group" value={settings?.group?.name ?? ROAVAN} disabled />
            <Button variant="contained" onClick={() => void save()} sx={{ alignSelf: 'flex-start' }}>
              Save settings
            </Button>
          </Stack>
        </CardContent>
      </Card>
      {toast.node}
    </>
  );
}
