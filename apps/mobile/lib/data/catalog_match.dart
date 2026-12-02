import 'catalogs.dart';

CatalogItem? matchCatalog(Iterable<CatalogItem> items, Iterable<String> names) {
  final byLower = <String, CatalogItem>{
    for (final item in items) item.name.toLowerCase(): item,
  };
  for (final name in names) {
    final hit = byLower[name.trim().toLowerCase()];
    if (hit != null) return hit;
  }
  return null;
}

/// Ordered names to try against live catalogs (local demo vs Nest seed).
List<String> paymentLookupNames(String? suggested) {
  switch ((suggested ?? '').trim().toLowerCase()) {
    case 'google pay':
    case 'gpay':
    case 'g pay':
      return const ['Google Pay', 'GPay', 'G Pay', 'UPI'];
    case 'phonepe':
    case 'phone pe':
      return const ['PhonePe', 'Phone Pe', 'UPI'];
    case 'paytm':
      return const ['Paytm', 'Wallet', 'UPI'];
    case 'cash':
      return const ['Cash'];
    case 'credit card':
      return const ['Credit card'];
    case 'debit card':
      return const ['Debit card'];
    case 'net banking':
    case 'netbanking':
      return const ['Net banking'];
    case 'wallet':
      return const ['Wallet', 'UPI'];
    case 'upi':
      return const ['UPI'];
    default:
      return [
        if (suggested != null && suggested.trim().isNotEmpty) suggested.trim(),
        'UPI',
      ];
  }
}

List<String> categoryLookupNames(String? suggested) {
  switch ((suggested ?? '').trim().toLowerCase()) {
    case 'dining':
    case 'food':
    case 'restaurant':
      return const ['Dining', 'Food', 'Restaurant'];
    case 'bills & utilities':
    case 'utilities':
    case 'bills':
      return const ['Bills & utilities', 'Utilities', 'Bills'];
    case 'transport':
      return const ['Transport', 'Travel'];
    default:
      return [
        if (suggested != null && suggested.trim().isNotEmpty) suggested.trim(),
      ];
  }
}
