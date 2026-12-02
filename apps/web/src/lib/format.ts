export function formatInr(value: string | number | null | undefined): string {
  const n = Number(value ?? 0);
  if (Number.isNaN(n)) return '₹0.00';
  return new Intl.NumberFormat('en-IN', {
    style: 'currency',
    currency: 'INR',
    minimumFractionDigits: 2,
  }).format(n);
}

export function shortId(id: string | undefined): string {
  return id ? id.slice(0, 8) : '—';
}

export function displayName(
  id: string | undefined,
  users: { id: string; displayName: string }[],
): string {
  if (!id) return '—';
  return users.find((u) => u.id === id)?.displayName ?? shortId(id);
}
