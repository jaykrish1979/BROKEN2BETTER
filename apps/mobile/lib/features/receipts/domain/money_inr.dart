/// INR stored as integer paise to avoid binary floating error.
class MoneyInr {
  const MoneyInr(this.paise);

  final int paise;

  factory MoneyInr.fromRupeeString(String raw) {
    final parts = raw.split('.');
    final rupees = int.parse(parts[0].replaceAll(',', ''));
    final fraction = parts.length > 1 ? parts[1].padRight(2, '0').substring(0, 2) : '00';
    return MoneyInr(rupees * 100 + int.parse(fraction));
  }

  String get rupees => '${paise < 0 ? '-' : ''}${paise.abs() ~/ 100}.${(paise.abs() % 100).toString().padLeft(2, '0')}';

  String get label => '₹$rupees';
}
