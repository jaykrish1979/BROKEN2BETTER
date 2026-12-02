import { Alert, Snackbar } from '@mui/material';
import { useState } from 'react';

export function useToast() {
  const [message, setMessage] = useState<string | null>(null);
  const [severity, setSeverity] = useState<'success' | 'error'>('success');
  return {
    show: (text: string, level: 'success' | 'error' = 'success') => {
      setSeverity(level);
      setMessage(text);
    },
    node: (
      <Snackbar open={Boolean(message)} autoHideDuration={4000} onClose={() => setMessage(null)}>
        <Alert severity={severity} variant="filled" onClose={() => setMessage(null)}>
          {message}
        </Alert>
      </Snackbar>
    ),
  };
}

export function errorMessage(err: unknown): string {
  if (err instanceof Error) return err.message;
  return 'Something went wrong';
}
