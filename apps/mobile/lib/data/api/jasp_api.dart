import '../catalogs.dart';
import '../models.dart';
import 'api_client.dart';

/// Nest REST contract used by the Android client.
///
/// Typical `/v1` routes. The OCR slice already exposes `/v1/attachments`
/// and `/v1/attachments/:id/ocr`. Auth/expenses/trips may land later; the
/// repository falls back to on-device data when a route 404s or is offline.
class JaspApi {
  JaspApi(this.client);

  final ApiClient client;

  Future<Session> login({required String email, required String password}) async {
    final body = await client.post('/auth/login', body: {
      'email': email,
      'password': password,
    }) as Map<String, dynamic>;
    return _sessionFrom(body);
  }

  Future<Session> loginWithPin({required String pin}) async {
    final body = await client.post('/auth/pin-login', body: {
      'pin': pin,
    }) as Map<String, dynamic>;
    return _sessionFrom(body);
  }

  Future<Session> register({
    required String email,
    required String displayName,
    required String pin,
    String? password,
  }) async {
    final body = await client.post('/auth/register', body: {
      'email': email,
      'displayName': displayName,
      'pin': pin,
      if (password != null && password.isNotEmpty) 'password': password,
    }) as Map<String, dynamic>;
    return _sessionFrom(body);
  }

  Future<Session> refresh(String refreshToken) async {
    final body = await client.post('/auth/refresh', body: {
      'refreshToken': refreshToken,
    }) as Map<String, dynamic>;
    return _sessionFrom(body);
  }

  Future<void> forgotPassword(String email) async {
    await client.post('/auth/forgot-password', body: {'email': email});
  }

  Future<void> logout() async {
    try {
      await client.post('/auth/logout');
    } on ApiException {
      // Local logout still proceeds.
    }
  }

  Future<UserAccount> me() async {
    final body = await client.get('/auth/me') as Map<String, dynamic>;
    return UserAccount.fromJson(body['user'] as Map<String, dynamic>? ?? body);
  }

  Future<List<UserAccount>> users() async {
    final body = await client.get('/users');
    return _mapRows(body, UserAccount.fromJson);
  }

  Future<List<CatalogItem>> categories() async {
    final body = await client.get('/categories');
    return _mapRows(body, CatalogItem.fromJson);
  }

  Future<CatalogItem> createCategory(CatalogItem item) async {
    final body = await client.post('/categories', body: item.toJson()) as Map<String, dynamic>;
    return CatalogItem.fromJson(body);
  }

  Future<List<CatalogItem>> paymentMethods() async {
    final body = await client.get('/payment-methods');
    return _mapRows(body, CatalogItem.fromJson);
  }

  Future<CatalogItem> createPaymentMethod(CatalogItem item) async {
    final body =
        await client.post('/payment-methods', body: item.toJson()) as Map<String, dynamic>;
    return CatalogItem.fromJson(body);
  }

  Future<List<Expense>> expenses({ExpenseFilters? filters}) async {
    final f = filters ?? const ExpenseFilters();
    final visibility = f.sharedOnly ? 'shared' : f.kind?.name;
    final body = await client.get('/expenses', query: {
      'q': f.query,
      'visibility': visibility,
      'kind': visibility,
      'necessity': f.necessity?.name,
      'categoryId': f.categoryId,
      'paymentMethodId': f.paymentMethodId,
      'from': f.from?.toUtc().toIso8601String().substring(0, 10),
      'to': f.to?.toUtc().toIso8601String().substring(0, 10),
      'tripId': f.tripId,
      'limit': '100',
    });
    return _mapRows(body, Expense.fromJson);
  }

  Future<Expense> getExpense(String id) async {
    final body = await client.get('/expenses/$id') as Map<String, dynamic>;
    return Expense.fromJson(body);
  }

  Future<Expense> createExpense(Expense expense) async {
    final body = await client.post('/expenses', body: expense.toJson()) as Map<String, dynamic>;
    return Expense.fromJson(body);
  }

  Future<Expense> updateExpense(Expense expense) async {
    final body =
        await client.patch('/expenses/${expense.id}', body: expense.toJson()) as Map<String, dynamic>;
    return Expense.fromJson(body);
  }

  Future<void> deleteExpense(String id) async {
    await client.delete('/expenses/$id');
  }

  Future<List<Trip>> trips() async {
    final body = await client.get('/trips');
    return _mapRows(body, Trip.fromJson);
  }

  Future<Trip> getTrip(String id) async {
    final body = await client.get('/trips/$id') as Map<String, dynamic>;
    return Trip.fromJson(body);
  }

  Future<Trip> createTrip(Trip trip) async {
    final body = await client.post('/trips', body: trip.toJson()) as Map<String, dynamic>;
    return Trip.fromJson(body);
  }

  Future<List<Settlement>> settlements() async {
    final body = await client.get('/settlements');
    return _mapRows(body, Settlement.fromJson);
  }

  Future<Settlement> createSettlement(Settlement settlement) async {
    final body =
        await client.post('/settlements', body: settlement.toJson()) as Map<String, dynamic>;
    return Settlement.fromJson(body);
  }

  Future<List<Budget>> budgets() async {
    final body = await client.get('/budgets');
    return _mapRows(body, Budget.fromJson);
  }

  Future<Budget> upsertBudget(Budget budget) async {
    try {
      final body =
          await client.patch('/budgets/${budget.id}', body: budget.toJson()) as Map<String, dynamic>;
      return Budget.fromJson(body);
    } on ApiException catch (e) {
      if (!e.isNotFound && e.statusCode != 0) rethrow;
      final body = await client.post('/budgets', body: budget.toJson()) as Map<String, dynamic>;
      return Budget.fromJson(body);
    }
  }

  Future<List<AppNotice>> notices() async {
    final body = await client.get('/notifications');
    return _mapRows(body, AppNotice.fromJson);
  }

  Future<void> markNoticeRead(String id) async {
    await client.patch('/notifications/$id/read');
  }

  Future<List<RecurringTemplate>> recurring() async {
    final body = await client.get('/recurring');
    return _mapRows(body, RecurringTemplate.fromJson);
  }

  Future<RecurringTemplate> createRecurring(RecurringTemplate item) async {
    final body = await client.post('/recurring', body: item.toJson()) as Map<String, dynamic>;
    return RecurringTemplate.fromJson(body);
  }

  Future<Expense> generateRecurring(String id) async {
    final body = await client.post('/recurring/$id/generate') as Map<String, dynamic>;
    final expense = body['expense'] as Map<String, dynamic>? ?? body;
    return Expense.fromJson(expense);
  }

  Future<List<ReceiptInboxItem>> attachments({bool unattached = false}) async {
    final body = await client.get('/attachments', query: {
      if (unattached) 'unattached': 'true',
    });
    return _mapRows(body, ReceiptInboxItem.fromJson);
  }

  Future<Map<String, dynamic>> monthlyReport({required int year, required int month}) async {
    return await client.get('/reports/monthly', query: {
      'year': '$year',
      'month': '$month',
    }) as Map<String, dynamic>;
  }

  Future<MonthlyReport> closeMonth({
    required int year,
    required int month,
    required ExpenseKind kind,
  }) async {
    final body = await client.post('/reports/monthly/close', body: {
      'year': year,
      'month': month,
      'visibility': kind.name,
    }) as Map<String, dynamic>;
    return MonthlyReport.fromJson(body);
  }

  Future<List<Settlement>> settleUp() async {
    final body = await client.post('/settlements/settle-up');
    if (body is Map<String, dynamic>) {
      return _mapRows(body['items'], Settlement.fromJson);
    }
    return _mapRows(body, Settlement.fromJson);
  }

  Session _sessionFrom(Map<String, dynamic> body) {
    final userJson = (body['user'] as Map<String, dynamic>?) ?? body;
    return Session(
      user: UserAccount.fromJson(userJson),
      accessToken: body['accessToken'] as String? ?? body['access_token'] as String?,
      refreshToken: body['refreshToken'] as String? ?? body['refresh_token'] as String?,
      remote: true,
    );
  }

  List<T> _mapRows<T>(dynamic body, T Function(Map<String, dynamic>) parse) {
    final out = <T>[];
    for (final row in _asList(body)) {
      try {
        out.add(parse(row));
      } catch (_) {
        // Skip a malformed row rather than dropping the whole list.
      }
    }
    return out;
  }

  List<Map<String, dynamic>> _asList(dynamic body) {
    List<dynamic>? raw;
    if (body is List) {
      raw = body;
    } else if (body is Map) {
      final nested = body['data'] ?? body['items'] ?? body['results'];
      if (nested is List) raw = nested;
    }
    if (raw == null) return const [];
    return [
      for (final e in raw)
        if (e is Map) Map<String, dynamic>.from(e),
    ];
  }
}
