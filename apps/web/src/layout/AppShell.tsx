import AccountBalanceWalletOutlined from '@mui/icons-material/AccountBalanceWalletOutlined';
import Brightness4 from '@mui/icons-material/Brightness4';
import Brightness7 from '@mui/icons-material/Brightness7';
import CategoryOutlined from '@mui/icons-material/CategoryOutlined';
import CreditCardOutlined from '@mui/icons-material/CreditCardOutlined';
import DashboardOutlined from '@mui/icons-material/DashboardOutlined';
import FlightTakeoffOutlined from '@mui/icons-material/FlightTakeoffOutlined';
import LogoutOutlined from '@mui/icons-material/LogoutOutlined';
import PaymentsOutlined from '@mui/icons-material/PaymentsOutlined';
import PeopleOutlined from '@mui/icons-material/PeopleOutlined';
import ReceiptLongOutlined from '@mui/icons-material/ReceiptLongOutlined';
import SettingsOutlined from '@mui/icons-material/SettingsOutlined';
import {
  AppBar,
  Box,
  Divider,
  IconButton,
  List,
  ListItemButton,
  ListItemIcon,
  ListItemText,
  Toolbar,
  Tooltip,
  Typography,
  useColorScheme,
  useMediaQuery,
} from '@mui/material';
import { useTheme } from '@mui/material/styles';
import { NavLink, Outlet, useLocation } from 'react-router-dom';
import { useAuth } from '../auth/AuthProvider';
import { ROAVAN } from '../lib/constants';

const NAV = [
  { to: '/', label: 'Dashboard', icon: <DashboardOutlined /> },
  { to: '/expenses', label: `${ROAVAN} expenses`, icon: <ReceiptLongOutlined /> },
  { to: '/settlements', label: 'Settlements', icon: <PaymentsOutlined /> },
  { to: '/trips', label: 'Trips', icon: <FlightTakeoffOutlined /> },
  { to: '/users', label: 'Users', icon: <PeopleOutlined /> },
  { to: '/categories', label: 'Categories', icon: <CategoryOutlined /> },
  { to: '/payment-methods', label: 'Payment methods', icon: <CreditCardOutlined /> },
  { to: '/budgets', label: 'Budgets', icon: <AccountBalanceWalletOutlined /> },
  { to: '/settings', label: 'Settings', icon: <SettingsOutlined /> },
];

export function AppShell() {
  const { user, logout } = useAuth();
  const { mode, setMode, systemMode } = useColorScheme();
  const location = useLocation();
  const theme = useTheme();
  const compact = useMediaQuery(theme.breakpoints.down('md'));
  const resolved = mode === 'system' ? systemMode : mode;
  const width = compact ? 72 : 248;

  return (
    <Box sx={{ display: 'flex', minHeight: '100vh' }}>
      <Box
        component="nav"
        sx={{
          width,
          flexShrink: 0,
          borderRight: 1,
          borderColor: 'divider',
          bgcolor: 'background.paper',
          position: 'sticky',
          top: 0,
          height: '100vh',
          overflow: 'auto',
        }}
      >
        <Box sx={{ px: compact ? 1 : 2.5, py: 2.5 }}>
          <Typography variant={compact ? 'subtitle2' : 'h6'} color="primary">
            {compact ? 'J' : 'JASP'}
          </Typography>
          {!compact && (
            <Typography variant="caption" color="text.secondary">
              Super-admin · {ROAVAN}
            </Typography>
          )}
        </Box>
        <List dense>
          {NAV.map((item) => (
            <ListItemButton
              key={item.to}
              component={NavLink}
              to={item.to}
              selected={item.to === '/' ? location.pathname === '/' : location.pathname.startsWith(item.to)}
              sx={{ borderRadius: 2, mx: 1, mb: 0.5 }}
            >
              <ListItemIcon sx={{ minWidth: compact ? 0 : 40, justifyContent: 'center' }}>
                {item.icon}
              </ListItemIcon>
              {!compact && <ListItemText primary={item.label} />}
            </ListItemButton>
          ))}
        </List>
      </Box>
      <Box sx={{ flex: 1, minWidth: 0 }}>
        <AppBar color="inherit" elevation={0} position="sticky" sx={{ borderBottom: 1, borderColor: 'divider' }}>
          <Toolbar>
            <Typography variant="subtitle1" sx={{ flex: 1 }}>
              {user?.displayName} · {user?.email}
            </Typography>
            <Tooltip title={resolved === 'dark' ? 'Light mode' : 'Dark mode'}>
              <IconButton
                onClick={() => setMode(resolved === 'dark' ? 'light' : 'dark')}
                color="inherit"
              >
                {resolved === 'dark' ? <Brightness7 /> : <Brightness4 />}
              </IconButton>
            </Tooltip>
            <Tooltip title="Sign out">
              <IconButton onClick={() => void logout()} color="inherit">
                <LogoutOutlined />
              </IconButton>
            </Tooltip>
          </Toolbar>
        </AppBar>
        <Divider />
        <Box sx={{ p: { xs: 2, md: 3 } }}>
          <Outlet />
        </Box>
      </Box>
    </Box>
  );
}
