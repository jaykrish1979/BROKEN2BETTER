import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:uuid/uuid.dart';

import '../features/receipts/data/attachments_api.dart';
import '../seed/phase1_users.dart';
import 'api/api_client.dart';
import 'api/jasp_api.dart';
import 'catalogs.dart';
import 'defaults.dart';
import 'models.dart';
import 'money.dart';
import 'seed.dart';
import 'split.dart';
import 'store.dart';

const _kSession = 'jasp.session';
const _kSnapshot = 'jasp.snapshot';
const _kSettings = 'jasp.settings';
const _kLastEmail = 'jasp.lastEmail';
const _kLocalMembers = 'jasp.localMembers';

class JaspController extends ChangeNotifier {
  JaspController({
    required KeyValueStore store,
    http.Client? httpClient,
    DateTime Function()? clock,
    this.biometricAuth,
  })  : _store = store,
        _clock = clock ?? DateTime.now,
        _http = httpClient ?? http.Client() {
    settings = AppSettings.fromJson(_store.getJson(_kSettings) ?? {'apiBaseUrl': kDefaultApiBaseUrl});
    _apiClient = ApiClient(
      client: _http,
      baseUrl: settings.apiBaseUrl,
      onUnauthorized: _refreshIfPossible,
    );
    api = JaspApi(_apiClient);
    attachments = AttachmentsApi(client: _http, baseUrl: settings.apiBaseUrl);
  }

  final KeyValueStore _store;
  final http.Client _http;
  final DateTime Function() _clock;
  final Future<bool> Function()? biometricAuth;
  final _uuid = const Uuid();
  final splitEngine = const SplitEngine();

  late ApiClient _apiClient;
  late JaspApi api;
  late AttachmentsApi attachments;

  AppSettings settings = const AppSettings();
  Session? session;
  Snapshot snapshot = const Snapshot(
    users: demoUsers,
    categories: seededCategories,
    paymentMethods: seededPaymentMethods,
    expenses: [],
    trips: [],
    settlements: [],
    budgets: [],
    notices: [],
  );
  bool booting = true;
  bool busy = false;
  String? lastError;
  bool awaitingBiometric = false;

  UserAccount? get me => session?.user;
  bool get isLoggedIn => session != null;
  bool get usingRemote => session?.remote == true;
  String? lastEmail;

  List<UserAccount> get users => snapshot.users;
  List<CatalogItem> get categories => snapshot.categories;
  List<CatalogItem> get paymentMethods => snapshot.paymentMethods;
  List<Expense> get expenses => snapshot.expenses;
  List<Trip> get trips => snapshot.trips;
  List<Settlement> get settlements => snapshot.settlements;
  List<Budget> get budgets => snapshot.budgets;
  List<AppNotice> get notices => snapshot.notices;
  List<RecurringTemplate> get recurring => snapshot.recurring;
  List<ReceiptInboxItem> get receipts => snapshot.receipts;
  List<MonthlyReport> get reports => snapshot.reports;

  int get unreadNotices => notices.where((n) => !n.read).length;

  Future<void> bootstrap() async {
    booting = true;
    notifyListeners();
    settings = AppSettings.fromJson(_store.getJson(_kSettings) ?? settings.toJson());
    lastEmail = _store.getJson(_kLastEmail)?['email'] as String?;
    _applyBaseUrl(settings.apiBaseUrl);
    final cached = _store.getJson(_kSnapshot);
    if (cached != null) {
      snapshot = Snapshot.fromJson(cached);
    }
    final rawSession = _store.getJson(_kSession);
    if (rawSession != null) {
      session = Session.fromJson(rawSession);
      _bindIdentity();
      if (settings.biometricEnabled) {
        awaitingBiometric = true;
        booting = false;
        notifyListeners();
        return;
      }
      await _hydrateFromRemote();
    }
    booting = false;
    notifyListeners();
  }

  Future<bool> unlockBiometric() async {
    final ok = biometricAuth == null ? true : await biometricAuth!();
    if (!ok) return false;
    awaitingBiometric = false;
    await _hydrateFromRemote();
    notifyListeners();
    return true;
  }

  void skipBiometricToLogin() {
    session = null;
    awaitingBiometric = false;
    notifyListeners();
  }

  Future<void> login({String? pin, String? email, String? password}) async {
    busy = true;
    lastError = null;
    notifyListeners();
    try {
      if (email != null && email.isNotEmpty && password != null && password.isNotEmpty) {
        session = await api.login(email: email, password: password);
      } else {
        final enteredPin = pin?.trim() ?? '';
        try {
          session = await api.loginWithPin(pin: enteredPin);
        } catch (_) {
          session = _localPinLogin(enteredPin);
        }
      }
      lastEmail = session!.user.email;
      await _store.setJson(_kLastEmail, {'email': lastEmail});
      _bindIdentity();
      await _persistSession();
      if (session!.remote) {
        await _hydrateFromRemote();
      }
    } catch (e) {
      lastError = e.toString();
      rethrow;
    } finally {
      busy = false;
      notifyListeners();
    }
  }

  Future<void> register({
    required String email,
    required String displayName,
    required String pin,
    String? password,
  }) async {
    busy = true;
    lastError = null;
    notifyListeners();
    try {
      try {
        session = await api.register(
          email: email,
          displayName: displayName,
          pin: pin,
          password: password,
        );
      } on ApiException catch (e) {
        if (e.statusCode != 0) rethrow;
        await _registerLocal(email: email, displayName: displayName, pin: pin);
      } catch (_) {
        await _registerLocal(email: email, displayName: displayName, pin: pin);
      }
      lastEmail = session!.user.email;
      await _store.setJson(_kLastEmail, {'email': lastEmail});
      _bindIdentity();
      await _persistSession();
      if (session!.remote) await _hydrateFromRemote();
    } catch (e) {
      lastError = e.toString();
      rethrow;
    } finally {
      busy = false;
      notifyListeners();
    }
  }

  Future<String> forgotPassword(String email) async {
    try {
      await api.forgotPassword(email);
      return 'Sign in with your PIN. No email or OTP is sent.';
    } on ApiException {
      return 'Sign in with your PIN. No email or OTP is sent.';
    }
  }

  Future<void> logout() async {
    if (session?.remote == true) {
      await api.logout();
    }
    session = null;
    awaitingBiometric = false;
    await _store.remove(_kSession);
    notifyListeners();
  }

  Future<void> updateSettings(AppSettings next) async {
    settings = next.copyWith(apiBaseUrl: normalizeApiBaseUrl(next.apiBaseUrl));
    _applyBaseUrl(settings.apiBaseUrl);
    await _store.setJson(_kSettings, next.toJson());
    notifyListeners();
  }

  List<Expense> visibleExpenses([ExpenseFilters filters = const ExpenseFilters()]) {
    final uid = me?.id;
    var list = expenses.where((e) {
      if (uid == null) return false;
      if (e.kind == ExpenseKind.personal) return e.ownerId == uid;
      return e.ownerId == uid ||
          e.paidByUserId == uid ||
          e.participants.any((p) => p.userId == uid);
    }).toList();

    if (filters.sharedOnly || filters.kind == ExpenseKind.shared) {
      list = list.where((e) => e.kind == ExpenseKind.shared).toList();
    } else if (filters.kind != null) {
      list = list.where((e) => e.kind == filters.kind).toList();
    }
    if (filters.necessity != null) {
      list = list.where((e) => e.necessity == filters.necessity).toList();
    }
    if (filters.categoryId != null) {
      list = list.where((e) => e.categoryId == filters.categoryId).toList();
    }
    if (filters.paymentMethodId != null) {
      list = list.where((e) => e.paymentMethodId == filters.paymentMethodId).toList();
    }
    if (filters.tripId != null) {
      list = list.where((e) => e.tripId == filters.tripId).toList();
    }
    if (filters.from != null) {
      list = list.where((e) => !e.spentAt.isBefore(filters.from!)).toList();
    }
    if (filters.to != null) {
      list = list.where((e) => !e.spentAt.isAfter(filters.to!)).toList();
    }
    final q = filters.query.trim().toLowerCase();
    if (q.isNotEmpty) {
      list = list.where((e) {
        return e.title.toLowerCase().contains(q) ||
            (e.merchant ?? '').toLowerCase().contains(q) ||
            (e.notes ?? '').toLowerCase().contains(q);
      }).toList();
    }
    list.sort((a, b) => b.spentAt.compareTo(a.spentAt));
    return list;
  }

  int spentInRange({
    required DateTime from,
    required DateTime to,
    String? categoryId,
    ExpenseKind? kind,
  }) {
    return visibleExpenses(ExpenseFilters(from: from, to: to, categoryId: categoryId, kind: kind))
        .fold<int>(0, (sum, e) => sum + _myShare(e));
  }

  int householdSpentInRange({
    required DateTime from,
    required DateTime to,
    ExpenseKind? kind,
    String? categoryId,
  }) {
    return visibleExpenses(ExpenseFilters(from: from, to: to, categoryId: categoryId, kind: kind))
        .fold<int>(0, (sum, e) => sum + e.amountPaise);
  }

  Map<String, int> categoryBreakdown({required DateTime from, required DateTime to, ExpenseKind? kind}) {
    final map = <String, int>{};
    for (final e in visibleExpenses(ExpenseFilters(from: from, to: to, kind: kind))) {
      map[e.categoryId] = (map[e.categoryId] ?? 0) + _myShare(e);
    }
    return map;
  }

  Map<String, int> paymentBreakdown({required DateTime from, required DateTime to}) {
    final map = <String, int>{};
    for (final e in visibleExpenses(ExpenseFilters(from: from, to: to))) {
      map[e.paymentMethodId] = (map[e.paymentMethodId] ?? 0) + _myShare(e);
    }
    return map;
  }

  int _myShare(Expense e) {
    final uid = me?.id;
    if (uid == null) return 0;
    if (e.kind == ExpenseKind.personal) return e.amountPaise;
    final mine = e.participants.where((p) => p.userId == uid);
    if (mine.isEmpty) return 0;
    return mine.first.sharePaise;
  }

  Map<String, int> nets() {
    final uid = me?.id;
    if (uid == null) return {};
    return splitEngine.nets(me: uid, expenses: visibleExpenses(), settlements: settlements);
  }

  List<Expense> get roavanExpenses =>
      visibleExpenses(const ExpenseFilters(kind: ExpenseKind.shared, sharedOnly: true));

  Map<String, int> roavanPaidTotals() {
    final map = <String, int>{};
    for (final e in roavanExpenses) {
      map[e.paidByUserId] = (map[e.paidByUserId] ?? 0) + e.amountPaise;
    }
    return map;
  }

  Map<String, int> roavanShareTotals() {
    final map = <String, int>{};
    for (final e in roavanExpenses) {
      for (final p in e.participants) {
        map[p.userId] = (map[p.userId] ?? 0) + p.sharePaise;
      }
    }
    return map;
  }

  Future<Expense> saveExpense(Expense draft, {bool isNew = true}) async {
    final allocated = draft.kind == ExpenseKind.shared
        ? splitEngine.allocate(
            amountPaise: draft.amountPaise,
            method: draft.splitMethod,
            participants: draft.participants,
          )
        : [
            ExpenseParticipant(userId: draft.ownerId, sharePaise: draft.amountPaise),
          ];
    var saved = Expense(
      id: draft.id,
      title: draft.title,
      merchant: draft.merchant,
      amountPaise: draft.amountPaise,
      kind: draft.kind,
      necessity: draft.necessity,
      categoryId: draft.categoryId,
      paymentMethodId: draft.paymentMethodId,
      spentAt: draft.spentAt,
      notes: draft.notes,
      ownerId: draft.ownerId,
      paidByUserId: draft.paidByUserId,
      tripId: draft.tripId,
      attachmentId: draft.attachmentId,
      distanceKm: draft.distanceKm,
      ratePaisePerKm: draft.ratePaisePerKm,
      splitMethod: draft.splitMethod,
      participants: allocated,
      createdAt: draft.createdAt,
    );

    if (usingRemote) {
      try {
        saved = isNew ? await api.createExpense(saved) : await api.updateExpense(saved);
      } on ApiException {
        // Keep local copy.
      }
    }

    final next = [...expenses.where((e) => e.id != saved.id), saved];
    snapshot = _copySnapshot(expenses: next);
    await _persistSnapshot();
    await _refreshBudgetNotices();
    notifyListeners();
    return saved;
  }

  Future<void> deleteExpense(String id) async {
    if (usingRemote) {
      try {
        await api.deleteExpense(id);
      } on ApiException {
        // still drop locally
      }
    }
    snapshot = _copySnapshot(expenses: expenses.where((e) => e.id != id).toList());
    await _persistSnapshot();
    notifyListeners();
  }

  Future<Trip> saveTrip(Trip trip) async {
    var saved = trip;
    if (usingRemote) {
      try {
        saved = await api.createTrip(trip);
      } on ApiException {/* local */}
    }
    snapshot = _copySnapshot(trips: [...trips.where((t) => t.id != saved.id), saved]);
    await _persistSnapshot();
    notifyListeners();
    return saved;
  }

  Future<Settlement> saveSettlement(Settlement settlement) async {
    var saved = settlement;
    if (usingRemote) {
      try {
        saved = await api.createSettlement(settlement);
      } on ApiException {/* local */}
    }
    snapshot = _copySnapshot(
      settlements: [...settlements.where((s) => s.id != saved.id), saved],
    );
    await _persistSnapshot();
    notifyListeners();
    return saved;
  }

  Future<List<Settlement>> settleUp() async {
    final netsNow = nets();
    if (usingRemote) {
      try {
        final created = await api.settleUp();
        snapshot = _copySnapshot(settlements: [...settlements, ...created]);
        await _persistSnapshot();
        notifyListeners();
        return created;
      } on ApiException {/* local */}
    }
    final created = <Settlement>[];
    for (final e in netsNow.entries) {
      if (e.value == 0) continue;
      final theyOweMe = e.value > 0;
      created.add(
        await saveSettlement(
          Settlement(
            id: newId(),
            fromUserId: theyOweMe ? e.key : me!.id,
            toUserId: theyOweMe ? me!.id : e.key,
            amountPaise: e.value.abs(),
            settledAt: _clock(),
            note: 'Roavan settle-up',
          ),
        ),
      );
    }
    return created;
  }

  Future<Budget> saveBudget(Budget budget) async {
    var saved = budget;
    if (usingRemote) {
      try {
        saved = await api.upsertBudget(budget);
      } on ApiException {/* local */}
    }
    snapshot = _copySnapshot(budgets: [...budgets.where((b) => b.id != saved.id), saved]);
    await _persistSnapshot();
    await _refreshBudgetNotices();
    notifyListeners();
    return saved;
  }

  Future<CatalogItem> addCustomCategory(String name) async {
    final item = CatalogItem(
      id: _uuid.v4(),
      name: name,
      iconName: 'category',
      isCustom: true,
      ownerId: me?.id,
    );
    var saved = item;
    if (usingRemote) {
      try {
        saved = await api.createCategory(item);
      } on ApiException {/* local */}
    }
    snapshot = _copySnapshot(categories: [...categories, saved]);
    await _persistSnapshot();
    notifyListeners();
    return saved;
  }

  Future<CatalogItem> addCustomPayment(String name) async {
    final item = CatalogItem(
      id: _uuid.v4(),
      name: name,
      iconName: 'payments',
      isCustom: true,
      ownerId: me?.id,
    );
    var saved = item;
    if (usingRemote) {
      try {
        saved = await api.createPaymentMethod(item);
      } on ApiException {/* local */}
    }
    snapshot = _copySnapshot(paymentMethods: [...paymentMethods, saved]);
    await _persistSnapshot();
    notifyListeners();
    return saved;
  }

  Future<void> markNoticeRead(String id) async {
    if (usingRemote) {
      try {
        await api.markNoticeRead(id);
      } on ApiException {/* local */}
    }
    snapshot = _copySnapshot(
      notices: notices.map((n) => n.id == id ? n.copyWith(read: true) : n).toList(),
    );
    await _persistSnapshot();
    notifyListeners();
  }

  String newId() => _uuid.v4();

  UserAccount userById(String id) {
    return users.firstWhere(
      (u) => u.id == id,
      orElse: () => UserAccount(id: id, email: id, displayName: 'Unknown'),
    );
  }

  CatalogItem categoryById(String id) {
    return categories.firstWhere(
      (c) => c.id == id,
      orElse: () => const CatalogItem(id: 'cat-other', name: 'Other', iconName: 'more_horiz'),
    );
  }

  CatalogItem paymentById(String id) {
    return paymentMethods.firstWhere(
      (c) => c.id == id,
      orElse: () => const CatalogItem(id: 'pay-upi', name: 'UPI', iconName: 'qr_code_2'),
    );
  }

  Expense? expenseById(String id) {
    for (final e in expenses) {
      if (e.id == id) return e;
    }
    return null;
  }

  Trip? tripById(String id) {
    for (final t in trips) {
      if (t.id == id) return t;
    }
    return null;
  }

  BudgetFlag budgetFlag(Budget budget) {
    final from = DateTime(budget.year, budget.month, 1);
    final to = DateTime(budget.year, budget.month + 1, 1).subtract(const Duration(milliseconds: 1));
    final spent = budget.kind == ExpenseKind.shared
        ? householdSpentInRange(from: from, to: to, kind: ExpenseKind.shared, categoryId: budget.categoryId)
        : spentInRange(from: from, to: to, categoryId: budget.categoryId, kind: ExpenseKind.personal);
    if (budget.limitPaise <= 0) return BudgetFlag(spent: spent, ratio: 0);
    final ratio = spent / budget.limitPaise;
    return BudgetFlag(spent: spent, ratio: ratio);
  }

  Future<RecurringTemplate> saveRecurring(RecurringTemplate item) async {
    var saved = item;
    if (usingRemote) {
      try {
        saved = await api.createRecurring(item);
      } on ApiException {/* local */}
    }
    snapshot = _copySnapshot(recurring: [...recurring.where((r) => r.id != saved.id), saved]);
    await _persistSnapshot();
    notifyListeners();
    return saved;
  }

  Future<Expense?> generateRecurring(RecurringTemplate item) async {
    if (usingRemote) {
      try {
        final expense = await api.generateRecurring(item.id);
        snapshot = _copySnapshot(expenses: [...expenses.where((e) => e.id != expense.id), expense]);
        await _persistSnapshot();
        notifyListeners();
        return expense;
      } on ApiException {/* local */}
    }
    final expense = Expense(
      id: newId(),
      title: item.title,
      merchant: item.merchant ?? item.title,
      amountPaise: item.amountPaise,
      kind: item.kind,
      necessity: Necessity.necessary,
      categoryId: item.categoryId,
      paymentMethodId: item.paymentMethodId,
      spentAt: _clock(),
      notes: item.notes,
      ownerId: me!.id,
      paidByUserId: item.paidByUserId,
      splitMethod: item.kind == ExpenseKind.shared ? SplitMethod.equal : SplitMethod.equal,
      participants: item.kind == ExpenseKind.shared
          ? users.map((u) => ExpenseParticipant(userId: u.id)).toList()
          : [ExpenseParticipant(userId: me!.id, sharePaise: item.amountPaise)],
      createdAt: _clock(),
    );
    return saveExpense(expense);
  }

  Future<ReceiptInboxItem> saveReceipt(ReceiptInboxItem item) async {
    snapshot = _copySnapshot(receipts: [...receipts.where((r) => r.id != item.id), item]);
    await _persistSnapshot();
    notifyListeners();
    return item;
  }

  Future<void> attachReceiptToExpense(String receiptId, String expenseId) async {
    snapshot = _copySnapshot(
      receipts: receipts.map((r) => r.id == receiptId ? r.copyWith(expenseId: expenseId) : r).toList(),
    );
    await _persistSnapshot();
    notifyListeners();
  }

  MonthlyReport? closedReport({required int year, required int month, required ExpenseKind kind}) {
    for (final r in reports) {
      if (r.year == year && r.month == month && r.kind == kind && r.isClosed) return r;
    }
    return null;
  }

  Map<String, dynamic> liveMonthSnapshot({required int year, required int month, required ExpenseKind kind}) {
    final from = DateTime(year, month, 1);
    final to = DateTime(year, month + 1, 1).subtract(const Duration(milliseconds: 1));
    final items = visibleExpenses(ExpenseFilters(from: from, to: to, kind: kind));
    final byCat = <String, int>{};
    final byPay = <String, int>{};
    var total = 0;
    for (final e in items) {
      final share = kind == ExpenseKind.shared ? e.amountPaise : _myShare(e);
      total += share;
      byCat[e.categoryId] = (byCat[e.categoryId] ?? 0) + share;
      byPay[e.paymentMethodId] = (byPay[e.paymentMethodId] ?? 0) + share;
    }
    return {
      'year': year,
      'month': month,
      'visibility': kind.name,
      'totalInr': (total / 100).toStringAsFixed(2),
      'count': items.length,
      'byCategory': [
        for (final e in byCat.entries) {'key': e.key, 'amountInr': (e.value / 100).toStringAsFixed(2)},
      ],
      'byPaymentMethod': [
        for (final e in byPay.entries) {'key': e.key, 'amountInr': (e.value / 100).toStringAsFixed(2)},
      ],
      'lines': [
        for (final e in items)
          {
            'id': e.id,
            'title': e.title,
            'merchant': e.merchant,
            'amountInr': (e.amountPaise / 100).toStringAsFixed(2),
            'occurredOn': ymd(e.spentAt),
          },
      ],
    };
  }

  Future<MonthlyReport> closeMonth({required int year, required int month, required ExpenseKind kind}) async {
    if (usingRemote) {
      try {
        final saved = await api.closeMonth(year: year, month: month, kind: kind);
        snapshot = _copySnapshot(reports: [...reports.where((r) => r.id != saved.id), saved]);
        await _persistSnapshot();
        notifyListeners();
        return saved;
      } on ApiException {/* local */}
    }
    final existing = closedReport(year: year, month: month, kind: kind);
    if (existing != null) return existing;
    final saved = MonthlyReport(
      id: newId(),
      kind: kind,
      year: year,
      month: month,
      status: 'closed',
      snapshot: liveMonthSnapshot(year: year, month: month, kind: kind),
      closedAt: _clock(),
      closedBy: me?.id,
    );
    snapshot = _copySnapshot(reports: [...reports, saved]);
    await _persistSnapshot();
    notifyListeners();
    return saved;
  }

  Session _localPinLogin(String pin) {
    final matches = <UserAccount>[];
    final seen = <String>{};
    void add(UserAccount user) {
      if (seen.add(user.email.toLowerCase())) matches.add(user);
    }

    for (final member in _localMembers()) {
      if (member['pin'] == pin) {
        add(
          UserAccount(
            id: member['id'] as String,
            email: member['email'] as String,
            displayName: member['displayName'] as String,
          ),
        );
      }
    }
    if (pin == jayanPin) add(jayan);
    if (pin == shinojPin) add(shinoj);

    if (matches.length != 1) throw ApiException(401, 'Invalid PIN');
    return Session(user: matches.first, remote: false);
  }

  List<Map<String, dynamic>> _localMembers() {
    final raw = _store.getJson(_kLocalMembers);
    final list = raw?['members'];
    if (list is! List) return const [];
    return list.whereType<Map>().map((e) => Map<String, dynamic>.from(e)).toList();
  }

  Future<void> _registerLocal({
    required String email,
    required String displayName,
    required String pin,
  }) async {
    final taken = {
      ..._localMembers().map((m) => m['pin'] as String),
      jayanPin,
      shinojPin,
    };
    if (taken.contains(pin)) {
      throw ApiException(409, 'PIN already in use. Choose a different PIN.');
    }
    final user = UserAccount(id: _uuid.v4(), email: email, displayName: displayName);
    await _rememberLocalMember(user, pin);
    final existing = snapshot.users.where((u) => u.email.toLowerCase() != email.toLowerCase());
    snapshot = Snapshot(
      users: [...existing, user],
      categories: snapshot.categories.isEmpty ? seededCategories : snapshot.categories,
      paymentMethods:
          snapshot.paymentMethods.isEmpty ? seededPaymentMethods : snapshot.paymentMethods,
      expenses: snapshot.expenses,
      trips: snapshot.trips,
      settlements: snapshot.settlements,
      budgets: snapshot.budgets,
      notices: snapshot.notices,
    );
    session = Session(user: user, remote: false);
    await _persistSnapshot();
  }

  Future<void> _rememberLocalMember(UserAccount user, String pin) async {
    final next = [
      ..._localMembers().where((m) => (m['email'] as String?)?.toLowerCase() != user.email.toLowerCase()),
      {
        'id': user.id,
        'email': user.email,
        'displayName': user.displayName,
        'pin': pin,
      },
    ];
    await _store.setJson(_kLocalMembers, {'members': next});
  }

  Future<bool> _refreshIfPossible() async {
    final token = session?.refreshToken;
    if (token == null || token.isEmpty) return false;
    try {
      final next = await api.refresh(token);
      session = session!.copyWith(
        accessToken: next.accessToken,
        refreshToken: next.refreshToken ?? token,
        user: next.user,
      );
      _bindIdentity();
      await _persistSession();
      return true;
    } catch (_) {
      return false;
    }
  }

  Future<void> refreshFromRemote() async {
    await _hydrateFromRemote();
    notifyListeners();
  }

  Future<void> _hydrateFromRemote() async {
    if (session?.remote != true) return;
    List<UserAccount> users = snapshot.users;
    List<CatalogItem> cats = snapshot.categories;
    List<CatalogItem> pays = snapshot.paymentMethods;
    List<Expense> exps = snapshot.expenses;
    List<Trip> tps = snapshot.trips;
    List<Settlement> sets = snapshot.settlements;
    List<Budget> buds = snapshot.budgets;
    List<AppNotice> notes = snapshot.notices;
    List<RecurringTemplate> rec = snapshot.recurring;
    List<ReceiptInboxItem> recpts = snapshot.receipts;
    try {
      users = await api.users();
    } catch (_) {/* keep cached */}
    try {
      cats = await api.categories();
    } catch (_) {/* keep cached */}
    try {
      pays = await api.paymentMethods();
    } catch (_) {/* keep cached */}
    try {
      exps = await api.expenses();
    } catch (_) {/* keep cached */}
    try {
      tps = await api.trips();
    } catch (_) {/* optional */}
    try {
      sets = await api.settlements();
    } catch (_) {/* optional */}
    try {
      buds = await api.budgets();
    } catch (_) {/* optional */}
    try {
      notes = await api.notices();
    } catch (_) {/* optional */}
    try {
      rec = await api.recurring();
    } catch (_) {/* optional */}
    try {
      recpts = await api.attachments();
    } catch (_) {/* optional */}
    snapshot = Snapshot(
      users: users.isEmpty ? demoUsers : users,
      categories: cats.isEmpty ? seededCategories : cats,
      paymentMethods: pays.isEmpty ? seededPaymentMethods : pays,
      expenses: exps,
      trips: tps,
      settlements: sets,
      budgets: buds,
      notices: notes,
      recurring: rec,
      receipts: recpts,
      reports: snapshot.reports,
    );
    await _persistSnapshot();
  }

  Future<void> _refreshBudgetNotices() async {
    final uid = me?.id;
    if (uid == null) return;
    final now = _clock();
    final extra = <AppNotice>[];
    for (final b in budgets.where((b) {
      if (b.month != now.month || b.year != now.year) return false;
      if (b.kind == ExpenseKind.shared) return true;
      return b.ownerId == uid;
    })) {
      final flag = budgetFlag(b);
      if (flag.ratio >= 1) {
        extra.add(AppNotice(
          id: 'n-100-${b.id}',
          title: 'Budget reached 100%',
          body: '${b.isOverall ? 'Overall' : categoryById(b.categoryId!).name} is at the monthly cap.',
          createdAt: now,
          kind: 'budget_100',
        ));
      } else if (flag.ratio >= 0.8) {
        extra.add(AppNotice(
          id: 'n-80-${b.id}',
          title: 'Budget reached 80%',
          body: '${b.isOverall ? 'Overall' : categoryById(b.categoryId!).name} is over 80% of the cap.',
          createdAt: now,
          kind: 'budget_80',
        ));
      }
    }
    final existingIds = notices.map((n) => n.id).toSet();
    final merged = [...notices, ...extra.where((n) => !existingIds.contains(n.id))];
    snapshot = _copySnapshot(notices: merged);
    await _persistSnapshot();
  }

  void _bindIdentity() {
    _apiClient.accessToken = session?.accessToken;
    _apiClient.userId = session?.user.id;
    attachments.user = _phase1Of(session?.user.id);
    attachments.accessToken = session?.accessToken;
  }

  Phase1User _phase1Of(String? id) {
    if (id == shinoj.id) return phase1Shinoj;
    return phase1Jayan;
  }

  void _applyBaseUrl(String url) {
    _apiClient.baseUrl = url;
    attachments.baseUrl = url;
  }

  Future<void> _persistSession() async {
    if (session == null) {
      await _store.remove(_kSession);
    } else {
      await _store.setJson(_kSession, session!.toJson());
    }
  }

  Future<void> _persistSnapshot() => _store.setJson(_kSnapshot, snapshot.toJson());

  Snapshot _copySnapshot({
    List<UserAccount>? users,
    List<CatalogItem>? categories,
    List<CatalogItem>? paymentMethods,
    List<Expense>? expenses,
    List<Trip>? trips,
    List<Settlement>? settlements,
    List<Budget>? budgets,
    List<AppNotice>? notices,
    List<RecurringTemplate>? recurring,
    List<ReceiptInboxItem>? receipts,
    List<MonthlyReport>? reports,
  }) {
    return Snapshot(
      users: users ?? snapshot.users,
      categories: categories ?? snapshot.categories,
      paymentMethods: paymentMethods ?? snapshot.paymentMethods,
      expenses: expenses ?? snapshot.expenses,
      trips: trips ?? snapshot.trips,
      settlements: settlements ?? snapshot.settlements,
      budgets: budgets ?? snapshot.budgets,
      notices: notices ?? snapshot.notices,
      recurring: recurring ?? snapshot.recurring,
      receipts: receipts ?? snapshot.receipts,
      reports: reports ?? snapshot.reports,
    );
  }
}

class BudgetFlag {
  const BudgetFlag({required this.spent, required this.ratio});

  final int spent;
  final double ratio;

  bool get hit80 => ratio >= 0.8;
  bool get hit100 => ratio >= 1;
}
