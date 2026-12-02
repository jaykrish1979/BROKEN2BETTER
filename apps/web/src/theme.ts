import { createTheme } from '@mui/material/styles';

export const jaspTheme = createTheme({
  cssVariables: { colorSchemeSelector: 'class' },
  colorSchemes: {
    light: {
      palette: {
        primary: { main: '#0F766E' },
        secondary: { main: '#0369A1' },
        background: { default: '#F4F7F7', paper: '#FFFFFF' },
      },
    },
    dark: {
      palette: {
        primary: { main: '#2DD4BF' },
        secondary: { main: '#38BDF8' },
        background: { default: '#0B1120', paper: '#111827' },
      },
    },
  },
  palette: { primary: { main: '#0F766E' }, secondary: { main: '#0369A1' } },
  shape: { borderRadius: 12 },
  typography: {
    fontFamily: 'Roboto, Helvetica, Arial, sans-serif',
    h4: { fontWeight: 700 },
    h5: { fontWeight: 700 },
    h6: { fontWeight: 600 },
  },
  components: {
    MuiButton: { styleOverrides: { root: { textTransform: 'none', fontWeight: 600 } } },
    MuiCard: { styleOverrides: { root: { backgroundImage: 'none' } } },
  },
});
