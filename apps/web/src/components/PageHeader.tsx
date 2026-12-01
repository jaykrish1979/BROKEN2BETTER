import { Box, Button, Typography } from '@mui/material';
import type { ReactNode } from 'react';

export function PageHeader(props: {
  title: string;
  subtitle?: string;
  actionLabel?: string;
  onAction?: () => void;
  extra?: ReactNode;
}) {
  return (
    <Box sx={{ display: 'flex', alignItems: 'flex-start', gap: 2, mb: 3, flexWrap: 'wrap' }}>
      <Box sx={{ flex: 1, minWidth: 200 }}>
        <Typography variant="h5">{props.title}</Typography>
        {props.subtitle && (
          <Typography variant="body2" color="text.secondary" sx={{ mt: 0.5 }}>
            {props.subtitle}
          </Typography>
        )}
      </Box>
      {props.extra}
      {props.onAction && (
        <Button variant="contained" onClick={props.onAction}>
          {props.actionLabel ?? 'Add'}
        </Button>
      )}
    </Box>
  );
}
