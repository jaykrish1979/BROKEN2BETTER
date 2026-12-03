import 'catalogs.dart';
import 'defaults.dart';
import 'money.dart';
export 'defaults.dart';

enum ExpenseKind { personal, shared }

enum Necessity { necessary, optional, luxury }

enum SplitMethod { equal, exact, percentage, shares }

enum ThemeChoice { system, light, dark }

ExpenseKind expenseKindFrom(String? raw) => ExpenseKind.values.firstWhere(
      (e) => e.name == raw,
      orElse: () => ExpenseKind.personal,
    );

Necessity necessityFrom(String? raw) => Necessity.values.firstWhere(
      (e) => e.name == raw,
      orElse: () => Necessity.necessary,
    );

SplitMethod splitMethodFrom(String? raw) => SplitMethod.values.firstWhere(
      (e) => e.name == raw,
      orElse: () => SplitMethod.equal,
    );

ThemeChoice themeChoiceFrom(String? raw) => ThemeChoice.values.firstWhere(
      (e) => e.name == raw,
      orElse: () => ThemeChoice.system,
    );

class UserAccount {
  const UserAccount({
    required this.id,
    required this.email,
    required this.displayName,
  });

  final String id;
  final String email;
  final String displayName;

  Map<String, dynamic> toJson() => {
        'id': id,
        'email': email,
        'displayName': displayName,
      };

  factory UserAccount.fromJson(Map<String, dynamic> json) {
    return UserAccount(
      id: json['id'] as String,
      email: json['email'] as String,
      displayName: (json['displayName'] ?? json['name'] ?? json['email']) as String,
    );
  }
}

class Session {
  const Session({
    required this.user,
    this.accessToken,
    this.refreshToken,
    this.remote = false,
  });

  final UserAccount user;
  final String? accessToken;
  final String? refreshToken;
  final bool remote;

  Map<String, dynamic> toJson() => {
        'user': user.toJson(),
        if (accessToken != null) 'accessToken': accessToken,
        if (refreshToken != null) 'refreshToken': refreshToken,
        'remote': remote,
      };

  factory Session.fromJson(Map<String, dynamic> json) {
    return Session(
      user: UserAccount.fromJson(json['user'] as Map<String, dynamic>),
      accessToken: json['accessToken'] as String?,
      refreshToken: json['refreshToken'] as String?,
      remote: json['remote'] as bool? ?? false,
    );
  }

  Session copyWith({
    UserAccount? user,
    String? accessToken,
    String? refreshToken,
    bool? remote,
  }) {
    return Session(
      user: user ?? this.user,
      accessToken: accessToken ?? this.accessToken,
      refreshToken: refreshToken ?? this.refreshToken,
      remote: remote ?? this.remote,
    );
  }
}

class ExpenseParticipant {
  const ExpenseParticipant({
    required this.userId,
    this.sharePaise = 0,
    this.percent,
    this.shares,
    this.exactPaise,
  });

  final String userId;
  final int sharePaise;
  final double? percent;
  final int? shares;
  final int? exactPaise;

  Map<String, dynamic> toJson() => {
        'userId': userId,
        'sharePaise': sharePaise,
        if (percent != null) 'percent': percent,
        if (shares != null) 'shares': shares,
        if (exactPaise != null) 'exactPaise': exactPaise,
      };

  factory ExpenseParticipant.fromJson(Map<String, dynamic> json) {
    return ExpenseParticipant(
      userId: (json['userId'] ?? json['user_id']) as String,
      sharePaise: paiseFromJson(
        json,
        inrKey: 'shareAmountInr',
        paiseKey: 'sharePaise',
        extraInrKeys: const ['amountInr', 'limitInr', 'amount'],
        extraPaiseKeys: const ['shareAmountPaise', 'exactPaise'],
      ),
      percent: asDouble(json['percent'] ?? json['percentage']),
      shares: asInt(json['shares']),
      exactPaise: asInt(json['exactPaise']),
    );
  }

  ExpenseParticipant copyWith({int? sharePaise, double? percent, int? shares, int? exactPaise}) {
    return ExpenseParticipant(
      userId: userId,
      sharePaise: sharePaise ?? this.sharePaise,
      percent: percent ?? this.percent,
      shares: shares ?? this.shares,
      exactPaise: exactPaise ?? this.exactPaise,
    );
  }
}

class Expense {
  const Expense({
    required this.id,
    required this.title,
    required this.amountPaise,
    required this.kind,
    required this.necessity,
    required this.categoryId,
    required this.paymentMethodId,
    required this.spentAt,
    required this.ownerId,
    required this.paidByUserId,
    required this.splitMethod,
    required this.participants,
    required this.createdAt,
    this.merchant,
    this.notes,
    this.tripId,
    this.attachmentId,
    this.distanceKm,
    this.ratePaisePerKm,
  });

  final String id;
  final String title;
  final String? merchant;
  final int amountPaise;
  final ExpenseKind kind;
  final Necessity necessity;
  final String categoryId;
  final String paymentMethodId;
  final DateTime spentAt;
  final String? notes;
  final String ownerId;
  final String paidByUserId;
  final String? tripId;
  final String? attachmentId;
  final double? distanceKm;
  final int? ratePaisePerKm;
  final SplitMethod splitMethod;
  final List<ExpenseParticipant> participants;
  final DateTime createdAt;

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'merchant': merchant,
        'amountPaise': amountPaise,
        'amountInr': amountPaise / 100,
        'kind': kind.name,
        'visibility': kind.name,
        'necessity': necessity.name,
        'categoryId': categoryId,
        'paymentMethodId': paymentMethodId,
        'spentAt': spentAt.toUtc().toIso8601String(),
        'occurredOn':
            '${spentAt.toLocal().year.toString().padLeft(4, '0')}-${spentAt.toLocal().month.toString().padLeft(2, '0')}-${spentAt.toLocal().day.toString().padLeft(2, '0')}',
        'notes': notes,
        'note': notes,
        if (distanceKm != null) 'distanceKm': distanceKm,
        if (ratePaisePerKm != null) 'rateInrPerKm': ratePaisePerKm! / 100,
        'ownerId': ownerId,
        'paidByUserId': paidByUserId,
        'tripId': tripId,
        'attachmentId': attachmentId,
        'splitMethod': splitMethod.name,
        'participants': participants.map((p) => p.toJson()).toList(),
        'createdAt': createdAt.toUtc().toIso8601String(),
      };

  factory Expense.fromJson(Map<String, dynamic> json) {
    final amountPaise = paiseFromJson(json);
    final titleRaw = (json['title'] as String?)?.trim();
    final merchant = (json['merchant'] as String?)?.trim();
    final title = (titleRaw != null && titleRaw.isNotEmpty)
        ? titleRaw
        : (merchant != null && merchant.isNotEmpty ? merchant : 'Expense');
    final occurred = json['spentAt'] ?? json['occurredOn'] ?? json['date'] ?? json['createdAt'];
    final created = json['createdAt'] ?? json['spentAt'] ?? json['occurredOn'] ?? json['date'];
    return Expense(
      id: json['id'] as String,
      title: title,
      merchant: merchant,
      amountPaise: amountPaise,
      kind: expenseKindFrom(json['kind'] as String? ?? json['visibility'] as String?),
      necessity: necessityFrom(json['necessity'] as String?),
      categoryId: json['categoryId'] as String? ?? 'cat-other',
      paymentMethodId: json['paymentMethodId'] as String? ?? 'pay-upi',
      spentAt: parseJsonDate(occurred),
      notes: json['notes'] as String? ?? json['note'] as String?,
      distanceKm: asDouble(json['distanceKm']),
      ratePaisePerKm: json.containsKey('ratePaisePerKm') && json['ratePaisePerKm'] != null
          ? asInt(json['ratePaisePerKm'])
          : (json.containsKey('rateInrPerKm') && json['rateInrPerKm'] != null
              ? inrToPaiseValue(json['rateInrPerKm'])
              : null),
      ownerId: (json['ownerId'] ?? json['paidByUserId']) as String,
      paidByUserId: (json['paidByUserId'] ?? json['ownerId']) as String,
      tripId: json['tripId'] as String?,
      attachmentId: json['attachmentId'] as String?,
      splitMethod: splitMethodFrom(json['splitMethod'] as String?),
      participants: ((json['participants'] as List?) ?? const [])
          .whereType<Map>()
          .map((e) => ExpenseParticipant.fromJson(Map<String, dynamic>.from(e)))
          .toList(),
      createdAt: parseJsonDate(created),
    );
  }
}

class Trip {
  const Trip({
    required this.id,
    required this.name,
    required this.startsOn,
    required this.memberIds,
    required this.ownerId,
    this.place,
    this.endsOn,
    this.notes,
  });

  final String id;
  final String name;
  final String? place;
  final DateTime startsOn;
  final DateTime? endsOn;
  final List<String> memberIds;
  final String ownerId;
  final String? notes;

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'place': place,
        'startsOn': startsOn.toUtc().toIso8601String(),
        'endsOn': endsOn?.toUtc().toIso8601String(),
        'memberIds': memberIds,
        'ownerId': ownerId,
        'notes': notes,
      };

  factory Trip.fromJson(Map<String, dynamic> json) {
    return Trip(
      id: json['id'] as String,
      name: json['name'] as String,
      place: json['place'] as String?,
      startsOn: DateTime.parse(json['startsOn'] as String),
      endsOn: json['endsOn'] == null ? null : DateTime.parse(json['endsOn'] as String),
      memberIds: ((json['memberIds'] as List?) ?? const []).cast<String>(),
      ownerId: json['ownerId'] as String,
      notes: json['notes'] as String?,
    );
  }
}

class Settlement {
  const Settlement({
    required this.id,
    required this.fromUserId,
    required this.toUserId,
    required this.amountPaise,
    required this.settledAt,
    this.note,
    this.tripId,
  });

  final String id;
  final String fromUserId;
  final String toUserId;
  final int amountPaise;
  final DateTime settledAt;
  final String? note;
  final String? tripId;

  Map<String, dynamic> toJson() => {
        'id': id,
        'fromUserId': fromUserId,
        'toUserId': toUserId,
        'amountPaise': amountPaise,
        'settledAt': settledAt.toUtc().toIso8601String(),
        'note': note,
        'tripId': tripId,
      };

  factory Settlement.fromJson(Map<String, dynamic> json) {
    final amountPaise = paiseFromJson(json);
    return Settlement(
      id: json['id'] as String,
      fromUserId: json['fromUserId'] as String,
      toUserId: json['toUserId'] as String,
      amountPaise: amountPaise,
      settledAt: DateTime.parse(json['settledAt'] as String),
      note: json['note'] as String?,
      tripId: json['tripId'] as String?,
    );
  }
}

class Budget {
  const Budget({
    required this.id,
    required this.month,
    required this.year,
    required this.limitPaise,
    required this.ownerId,
    this.categoryId,
    this.kind = ExpenseKind.personal,
  });

  final String id;
  final String? categoryId;
  final int month;
  final int year;
  final int limitPaise;
  final String ownerId;
  final ExpenseKind kind;

  bool get isOverall => categoryId == null;

  Map<String, dynamic> toJson() => {
        'id': id,
        'categoryId': categoryId,
        'month': month,
        'year': year,
        'limitPaise': limitPaise,
        'amountInr': limitPaise / 100,
        'ownerId': ownerId,
        'kind': kind.name,
        'visibility': kind.name,
      };

  factory Budget.fromJson(Map<String, dynamic> json) {
    return Budget(
      id: json['id'] as String,
      categoryId: json['categoryId'] as String?,
      month: asInt(json['month']) ?? 0,
      year: asInt(json['year']) ?? 0,
      limitPaise: paiseFromJson(
        json,
        inrKey: 'amountInr',
        paiseKey: 'limitPaise',
        extraInrKeys: const ['limitInr', 'amount'],
      ),
      ownerId: json['ownerId'] as String,
      kind: expenseKindFrom(json['kind'] as String? ?? json['visibility'] as String?),
    );
  }
}

class AppNotice {
  const AppNotice({
    required this.id,
    required this.title,
    required this.body,
    required this.createdAt,
    this.read = false,
    this.expenseId,
    this.kind = 'info',
  });

  final String id;
  final String title;
  final String body;
  final DateTime createdAt;
  final bool read;
  final String? expenseId;
  final String kind;

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'body': body,
        'createdAt': createdAt.toUtc().toIso8601String(),
        'read': read,
        'expenseId': expenseId,
        'kind': kind,
      };

  factory AppNotice.fromJson(Map<String, dynamic> json) {
    return AppNotice(
      id: json['id'] as String,
      title: json['title'] as String,
      body: json['body'] as String? ?? '',
      createdAt: DateTime.parse(json['createdAt'] as String),
      read: json['read'] == true || json['readAt'] != null,
      expenseId: json['expenseId'] as String?,
      kind: json['kind'] as String? ?? 'info',
    );
  }

  AppNotice copyWith({bool? read}) => AppNotice(
        id: id,
        title: title,
        body: body,
        createdAt: createdAt,
        read: read ?? this.read,
        expenseId: expenseId,
        kind: kind,
      );
}

class AppSettings {
  const AppSettings({
    this.theme = ThemeChoice.system,
    this.biometricEnabled = false,
    this.apiBaseUrl = kDefaultApiBaseUrl,
  });

  final ThemeChoice theme;
  final bool biometricEnabled;
  final String apiBaseUrl;

  Map<String, dynamic> toJson() => {
        'theme': theme.name,
        'biometricEnabled': biometricEnabled,
        'apiBaseUrl': apiBaseUrl,
      };

  factory AppSettings.fromJson(Map<String, dynamic> json) {
    return AppSettings(
      theme: themeChoiceFrom(json['theme'] as String?),
      biometricEnabled: json['biometricEnabled'] as bool? ?? false,
      apiBaseUrl: normalizeApiBaseUrl(json['apiBaseUrl'] as String?),
    );
  }

  AppSettings copyWith({
    ThemeChoice? theme,
    bool? biometricEnabled,
    String? apiBaseUrl,
  }) {
    return AppSettings(
      theme: theme ?? this.theme,
      biometricEnabled: biometricEnabled ?? this.biometricEnabled,
      apiBaseUrl: apiBaseUrl ?? this.apiBaseUrl,
    );
  }
}

enum RecurringInterval { daily, weekly, monthly, yearly }

RecurringInterval recurringIntervalFrom(String? raw) => RecurringInterval.values.firstWhere(
      (e) => e.name == raw,
      orElse: () => RecurringInterval.monthly,
    );

class RecurringTemplate {
  const RecurringTemplate({
    required this.id,
    required this.title,
    required this.amountPaise,
    required this.kind,
    required this.interval,
    required this.nextRunOn,
    required this.ownerId,
    required this.paidByUserId,
    required this.categoryId,
    required this.paymentMethodId,
    this.merchant,
    this.notes,
    this.isActive = true,
  });

  final String id;
  final String title;
  final int amountPaise;
  final ExpenseKind kind;
  final RecurringInterval interval;
  final DateTime nextRunOn;
  final String ownerId;
  final String paidByUserId;
  final String categoryId;
  final String paymentMethodId;
  final String? merchant;
  final String? notes;
  final bool isActive;

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'merchant': merchant ?? title,
        'amountPaise': amountPaise,
        'amountInr': amountPaise / 100,
        'kind': kind.name,
        'visibility': kind.name,
        'interval': interval.name,
        'nextRunOn': nextRunOn.toUtc().toIso8601String().substring(0, 10),
        'ownerId': ownerId,
        'paidByUserId': paidByUserId,
        'categoryId': categoryId,
        'paymentMethodId': paymentMethodId,
        'notes': notes,
        'note': notes,
        'isActive': isActive,
      };

  factory RecurringTemplate.fromJson(Map<String, dynamic> json) {
    final amountPaise = paiseFromJson(json);
    return RecurringTemplate(
      id: json['id'] as String,
      title: json['title'] as String? ?? json['merchant'] as String? ?? 'Recurring',
      amountPaise: amountPaise,
      kind: expenseKindFrom(json['kind'] as String? ?? json['visibility'] as String?),
      interval: recurringIntervalFrom(json['interval'] as String?),
      nextRunOn: DateTime.parse(json['nextRunOn'] as String),
      ownerId: json['ownerId'] as String,
      paidByUserId: json['paidByUserId'] as String? ?? json['ownerId'] as String,
      categoryId: json['categoryId'] as String? ?? 'cat-other',
      paymentMethodId: json['paymentMethodId'] as String? ?? 'pay-upi',
      merchant: json['merchant'] as String?,
      notes: json['notes'] as String? ?? json['note'] as String?,
      isActive: json['isActive'] != false,
    );
  }
}

class ReceiptInboxItem {
  const ReceiptInboxItem({
    required this.id,
    required this.filename,
    required this.createdAt,
    this.expenseId,
    this.merchant,
    this.amountPaise,
    this.notes,
  });

  final String id;
  final String filename;
  final DateTime createdAt;
  final String? expenseId;
  final String? merchant;
  final int? amountPaise;
  final String? notes;

  bool get isUnattached => expenseId == null || expenseId!.isEmpty;

  Map<String, dynamic> toJson() => {
        'id': id,
        'filename': filename,
        'originalFilename': filename,
        'createdAt': createdAt.toUtc().toIso8601String(),
        'expenseId': expenseId,
        'merchant': merchant,
        'amountPaise': amountPaise,
        'notes': notes,
      };

  factory ReceiptInboxItem.fromJson(Map<String, dynamic> json) {
    return ReceiptInboxItem(
      id: json['id'] as String,
      filename: json['filename'] as String? ?? json['originalFilename'] as String? ?? 'receipt',
      createdAt: DateTime.parse(json['createdAt'] as String),
      expenseId: json['expenseId'] as String?,
      merchant: json['merchant'] as String?,
      amountPaise: json.containsKey('amountPaise') || json.containsKey('amountInr')
          ? paiseFromJson(json)
          : asInt(json['amountPaise']),
      notes: json['notes'] as String?,
    );
  }

  ReceiptInboxItem copyWith({String? expenseId}) => ReceiptInboxItem(
        id: id,
        filename: filename,
        createdAt: createdAt,
        expenseId: expenseId ?? this.expenseId,
        merchant: merchant,
        amountPaise: amountPaise,
        notes: notes,
      );
}

class MonthlyReport {
  const MonthlyReport({
    required this.id,
    required this.kind,
    required this.year,
    required this.month,
    required this.status,
    required this.snapshot,
    this.closedAt,
    this.closedBy,
  });

  final String id;
  final ExpenseKind kind;
  final int year;
  final int month;
  final String status;
  final Map<String, dynamic> snapshot;
  final DateTime? closedAt;
  final String? closedBy;

  bool get isClosed => status == 'closed';

  Map<String, dynamic> toJson() => {
        'id': id,
        'kind': kind.name,
        'visibility': kind.name,
        'year': year,
        'month': month,
        'status': status,
        'snapshot': snapshot,
        'closedAt': closedAt?.toUtc().toIso8601String(),
        'closedBy': closedBy,
      };

  factory MonthlyReport.fromJson(Map<String, dynamic> json) {
    return MonthlyReport(
      id: json['id'] as String,
      kind: expenseKindFrom(json['kind'] as String? ?? json['visibility'] as String?),
      year: asInt(json['year']) ?? 0,
      month: asInt(json['month']) ?? 0,
      status: json['status'] as String? ?? 'open',
      snapshot: Map<String, dynamic>.from(json['snapshot'] as Map? ?? const {}),
      closedAt: json['closedAt'] == null ? null : DateTime.parse(json['closedAt'] as String),
      closedBy: json['closedBy'] as String?,
    );
  }
}

class Snapshot {
  const Snapshot({
    required this.users,
    required this.categories,
    required this.paymentMethods,
    required this.expenses,
    required this.trips,
    required this.settlements,
    required this.budgets,
    required this.notices,
    this.recurring = const [],
    this.receipts = const [],
    this.reports = const [],
  });

  final List<UserAccount> users;
  final List<CatalogItem> categories;
  final List<CatalogItem> paymentMethods;
  final List<Expense> expenses;
  final List<Trip> trips;
  final List<Settlement> settlements;
  final List<Budget> budgets;
  final List<AppNotice> notices;
  final List<RecurringTemplate> recurring;
  final List<ReceiptInboxItem> receipts;
  final List<MonthlyReport> reports;

  Map<String, dynamic> toJson() => {
        'users': users.map((e) => e.toJson()).toList(),
        'categories': categories.map((e) => e.toJson()).toList(),
        'paymentMethods': paymentMethods.map((e) => e.toJson()).toList(),
        'expenses': expenses.map((e) => e.toJson()).toList(),
        'trips': trips.map((e) => e.toJson()).toList(),
        'settlements': settlements.map((e) => e.toJson()).toList(),
        'budgets': budgets.map((e) => e.toJson()).toList(),
        'notices': notices.map((e) => e.toJson()).toList(),
        'recurring': recurring.map((e) => e.toJson()).toList(),
        'receipts': receipts.map((e) => e.toJson()).toList(),
        'reports': reports.map((e) => e.toJson()).toList(),
      };

  factory Snapshot.fromJson(Map<String, dynamic> json) {
    List<T> list<T>(String key, T Function(Map<String, dynamic>) parse) {
      return ((json[key] as List?) ?? const [])
          .map((e) => parse(e as Map<String, dynamic>))
          .toList();
    }

    return Snapshot(
      users: list('users', UserAccount.fromJson),
      categories: list('categories', CatalogItem.fromJson),
      paymentMethods: list('paymentMethods', CatalogItem.fromJson),
      expenses: list('expenses', Expense.fromJson),
      trips: list('trips', Trip.fromJson),
      settlements: list('settlements', Settlement.fromJson),
      budgets: list('budgets', Budget.fromJson),
      notices: list('notices', AppNotice.fromJson),
      recurring: list('recurring', RecurringTemplate.fromJson),
      receipts: list('receipts', ReceiptInboxItem.fromJson),
      reports: list('reports', MonthlyReport.fromJson),
    );
  }
}

class BalanceRow {
  const BalanceRow({
    required this.userId,
    required this.netPaise,
  });

  final String userId;

  /// Positive = they are owed; negative = they owe.
  final int netPaise;
}

class ExpenseFilters {
  const ExpenseFilters({
    this.query = '',
    this.kind,
    this.necessity,
    this.categoryId,
    this.paymentMethodId,
    this.from,
    this.to,
    this.tripId,
    this.sharedOnly = false,
  });

  final String query;
  final ExpenseKind? kind;
  final Necessity? necessity;
  final String? categoryId;
  final String? paymentMethodId;
  final DateTime? from;
  final DateTime? to;
  final String? tripId;
  final bool sharedOnly;

  ExpenseFilters copyWith({
    String? query,
    ExpenseKind? kind,
    Necessity? necessity,
    String? categoryId,
    String? paymentMethodId,
    DateTime? from,
    DateTime? to,
    String? tripId,
    bool? sharedOnly,
    bool clearKind = false,
    bool clearNecessity = false,
    bool clearCategory = false,
    bool clearPayment = false,
    bool clearFrom = false,
    bool clearTo = false,
  }) {
    return ExpenseFilters(
      query: query ?? this.query,
      kind: clearKind ? null : (kind ?? this.kind),
      necessity: clearNecessity ? null : (necessity ?? this.necessity),
      categoryId: clearCategory ? null : (categoryId ?? this.categoryId),
      paymentMethodId: clearPayment ? null : (paymentMethodId ?? this.paymentMethodId),
      from: clearFrom ? null : (from ?? this.from),
      to: clearTo ? null : (to ?? this.to),
      tripId: tripId ?? this.tripId,
      sharedOnly: sharedOnly ?? this.sharedOnly,
    );
  }
}
