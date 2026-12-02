import 'package:flutter/material.dart';

import '../data/models.dart';
import '../data/money.dart';

IconData catalogIcon(String name) {
  switch (name) {
    case 'shopping_cart':
      return Icons.shopping_cart_outlined;
    case 'restaurant':
      return Icons.restaurant_outlined;
    case 'local_gas_station':
      return Icons.local_gas_station_outlined;
    case 'directions_bus':
      return Icons.directions_bus_outlined;
    case 'hotel':
      return Icons.hotel_outlined;
    case 'shopping_bag':
      return Icons.shopping_bag_outlined;
    case 'medical_services':
      return Icons.medical_services_outlined;
    case 'movie':
      return Icons.movie_outlined;
    case 'receipt_long':
      return Icons.receipt_long_outlined;
    case 'flight':
      return Icons.flight_outlined;
    case 'school':
      return Icons.school_outlined;
    case 'home':
      return Icons.home_outlined;
    case 'wifi':
      return Icons.wifi_outlined;
    case 'directions_car':
      return Icons.directions_car_outlined;
    case 'payments':
      return Icons.payments_outlined;
    case 'qr_code_2':
      return Icons.qr_code_2_outlined;
    case 'credit_card':
      return Icons.credit_card_outlined;
    case 'credit_score':
      return Icons.credit_score_outlined;
    case 'account_balance':
      return Icons.account_balance_outlined;
    case 'account_balance_wallet':
      return Icons.account_balance_wallet_outlined;
    default:
      return Icons.category_outlined;
  }
}

class MoneyText extends StatelessWidget {
  const MoneyText(this.paise, {super.key, this.style, this.color});

  final int paise;
  final TextStyle? style;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    return Text(
      formatPaise(paise),
      style: (style ?? Theme.of(context).textTheme.titleMedium)?.copyWith(color: color),
    );
  }
}

class NecessityChip extends StatelessWidget {
  const NecessityChip(this.value, {super.key});

  final Necessity value;

  @override
  Widget build(BuildContext context) {
    final (label, color) = switch (value) {
      Necessity.necessary => ('Necessary', Colors.teal),
      Necessity.optional => ('Optional', Colors.orange),
      Necessity.luxury => ('Luxury', Colors.purple),
    };
    return Chip(
      visualDensity: VisualDensity.compact,
      label: Text(label),
      side: BorderSide(color: color.withValues(alpha: 0.4)),
    );
  }
}

class EmptyState extends StatelessWidget {
  const EmptyState({
    super.key,
    required this.icon,
    required this.title,
    this.subtitle,
    this.action,
  });

  final IconData icon;
  final String title;
  final String? subtitle;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 48, color: Theme.of(context).colorScheme.outline),
            const SizedBox(height: 12),
            Text(title, style: Theme.of(context).textTheme.titleMedium),
            if (subtitle != null) ...[
              const SizedBox(height: 6),
              Text(subtitle!, textAlign: TextAlign.center),
            ],
            if (action != null) ...[const SizedBox(height: 16), action!],
          ],
        ),
      ),
    );
  }
}

class ModeBanner extends StatelessWidget {
  const ModeBanner({super.key, required this.remote});

  final bool remote;

  @override
  Widget build(BuildContext context) {
    if (remote) return const SizedBox.shrink();
    return Material(
      color: Theme.of(context).colorScheme.secondaryContainer,
      child: const Padding(
        padding: EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        child: Text('Local demo mode — Nest JWT will attach when /v1/auth is up.'),
      ),
    );
  }
}

String necessityLabel(Necessity n) => switch (n) {
      Necessity.necessary => 'Necessary',
      Necessity.optional => 'Optional',
      Necessity.luxury => 'Luxury',
    };

String kindLabel(ExpenseKind k) => k == ExpenseKind.personal ? 'Personal' : 'Roavan';

String splitLabel(SplitMethod m) => switch (m) {
      SplitMethod.equal => 'Equal',
      SplitMethod.exact => 'Exact amounts',
      SplitMethod.percentage => 'Percentage',
      SplitMethod.shares => 'Shares',
    };
