import {
  Alert,
  Box,
  Button,
  Card,
  CardContent,
  TextField,
  Typography,
} from '@mui/material';
import { FormEvent, useState } from 'react';
import { useNavigate } from 'react-router-dom';
import { useAuth } from '../auth/AuthProvider';
import { errorMessage } from '../components/Feedback';
import { ROAVAN } from '../lib/constants';
import { isPartnerSuperAdmin } from '../lib/privacy';

export function LoginPage() {
  const { login, logout } = useAuth();
  const navigate = useNavigate();
  const [pin, setPin] = useState('');
  const [email, setEmail] = useState('');
  const [showGmail, setShowGmail] = useState(false);
  const [error, setError] = useState<string | null>(null);
  const [busy, setBusy] = useState(false);

  async function onSubmit(event: FormEvent) {
    event.preventDefault();
    setBusy(true);
    setError(null);
    try {
      const user = await login(pin, showGmail ? email : undefined);
      if (!isPartnerSuperAdmin(user)) {
        await logout();
        setError('This console is for Jayan and Shinoj (partner super-admins).');
        return;
      }
      navigate('/');
    } catch (err) {
      const message = errorMessage(err);
      if (message.includes('Gmail') || message.includes('GMAIL_REQUIRED')) {
        setShowGmail(true);
      }
      setError(message);
    } finally {
      setBusy(false);
    }
  }

  return (
    <Box
      sx={{
        minHeight: '100vh',
        display: 'grid',
        placeItems: 'center',
        p: 2,
        bgcolor: 'background.default',
      }}
    >
      <Card sx={{ width: 'min(440px, 100%)' }}>
        <CardContent sx={{ p: 4 }}>
          <Typography variant="h5" gutterBottom>
            JASP Super Admin
          </Typography>
          <Typography variant="body2" color="text.secondary" sx={{ mb: 3 }}>
            Jayan and Shinoj both have full access. Sign in with your PIN. Enter Gmail
            only if two members share the same PIN. Manage {ROAVAN} shared expenses,
            users, catalogs, and settings. Personal expenses stay private to their owner.
          </Typography>
          {error && (
            <Alert severity="error" sx={{ mb: 2 }}>
              {error}
            </Alert>
          )}
          <Box component="form" onSubmit={onSubmit} sx={{ display: 'grid', gap: 2 }}>
            <TextField
              label="PIN"
              type="password"
              value={pin}
              onChange={(e) => setPin(e.target.value.replace(/\D/g, '').slice(0, 8))}
              required
              inputProps={{ inputMode: 'numeric', minLength: 4, maxLength: 8, pattern: '\\d{4,8}' }}
              helperText="4–8 digit PIN you chose at registration"
            />
            {showGmail && (
              <TextField
                label="Gmail"
                type="email"
                value={email}
                onChange={(e) => setEmail(e.target.value)}
                required
                autoComplete="username"
              />
            )}
            <Button type="button" onClick={() => setShowGmail((value) => !value)}>
              {showGmail ? 'Hide Gmail' : 'Need Gmail?'}
            </Button>
            <Button type="submit" variant="contained" size="large" disabled={busy}>
              {busy ? 'Signing in…' : 'Sign in'}
            </Button>
          </Box>
        </CardContent>
      </Card>
    </Box>
  );
}
