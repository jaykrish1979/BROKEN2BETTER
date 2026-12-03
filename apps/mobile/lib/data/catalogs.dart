/// Seeded catalogs for Phase 1 (Jayan / Shinoj, INR, English).
/// Users may add custom rows; those stay owner-scoped.
library;

class CatalogItem {
  const CatalogItem({
    required this.id,
    required this.name,
    required this.iconName,
    this.isCustom = false,
    this.ownerId,
  });

  final String id;
  final String name;
  final String iconName;
  final bool isCustom;
  final String? ownerId;

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'iconName': iconName,
        'isCustom': isCustom,
        if (ownerId != null) 'ownerId': ownerId,
      };

  factory CatalogItem.fromJson(Map<String, dynamic> json) {
    return CatalogItem(
      id: json['id'] as String,
      name: json['name'] as String,
      iconName: json['iconName'] as String? ?? json['icon'] as String? ?? 'category',
      isCustom: json['isCustom'] as bool? ?? false,
      ownerId: json['ownerId'] as String?,
    );
  }

  CatalogItem copyWith({String? name, String? iconName}) {
    return CatalogItem(
      id: id,
      name: name ?? this.name,
      iconName: iconName ?? this.iconName,
      isCustom: isCustom,
      ownerId: ownerId,
    );
  }
}

const seededCategories = <CatalogItem>[
  CatalogItem(id: 'cat-groceries', name: 'Groceries', iconName: 'shopping_cart'),
  CatalogItem(id: 'cat-dining', name: 'Dining', iconName: 'restaurant'),
  CatalogItem(id: 'cat-fuel', name: 'Fuel', iconName: 'local_gas_station'),
  CatalogItem(id: 'cat-transport', name: 'Transport', iconName: 'directions_bus'),
  CatalogItem(id: 'cat-hotel', name: 'Hotel', iconName: 'hotel'),
  CatalogItem(id: 'cat-shopping', name: 'Shopping', iconName: 'shopping_bag'),
  CatalogItem(id: 'cat-health', name: 'Health', iconName: 'medical_services'),
  CatalogItem(id: 'cat-entertainment', name: 'Entertainment', iconName: 'movie'),
  CatalogItem(id: 'cat-bills', name: 'Bills & utilities', iconName: 'receipt_long'),
  CatalogItem(id: 'cat-rent', name: 'Rent', iconName: 'home'),
  CatalogItem(id: 'cat-internet', name: 'Internet', iconName: 'wifi'),
  CatalogItem(id: 'cat-mileage', name: 'Mileage', iconName: 'directions_car'),
  CatalogItem(id: 'cat-travel', name: 'Travel', iconName: 'flight'),
  CatalogItem(id: 'cat-education', name: 'Education', iconName: 'school'),
  CatalogItem(id: 'cat-other', name: 'Other', iconName: 'more_horiz'),
];

const seededPaymentMethods = <CatalogItem>[
  CatalogItem(id: 'pay-cash', name: 'Cash', iconName: 'payments'),
  CatalogItem(id: 'pay-upi', name: 'UPI', iconName: 'qr_code_2'),
  CatalogItem(id: 'pay-gpay', name: 'Google Pay', iconName: 'qr_code_2'),
  CatalogItem(id: 'pay-phonepe', name: 'PhonePe', iconName: 'qr_code_2'),
  CatalogItem(id: 'pay-paytm', name: 'Paytm', iconName: 'account_balance_wallet'),
  CatalogItem(id: 'pay-credit', name: 'Credit card', iconName: 'credit_card'),
  CatalogItem(id: 'pay-debit', name: 'Debit card', iconName: 'credit_score'),
  CatalogItem(id: 'pay-netbanking', name: 'Net banking', iconName: 'account_balance'),
  CatalogItem(id: 'pay-wallet', name: 'Wallet', iconName: 'account_balance_wallet'),
];
