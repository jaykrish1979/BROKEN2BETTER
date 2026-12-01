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

  Future<Session> register({
    required String email,
    required String password,
    required String displayName,
  }) async {
    final body = await client.post('/auth/register', body: {
      'email': email,
      'password': password,
      'displayName': displayName,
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
    return _asList(body).map(UserAccount.fromJson).toList();
  }

  Future<List<CatalogItem>> categories() async {
    final body = await client.get('/categories');
    return _asList(body).map(CatalogItem.fromJson).toList();
  }

  Future<CatalogItem> createCategory(CatalogItem item) async {
    final body = await client.post('/categories', body: item.toJson()) as Map<String, dynamic>;
    return CatalogItem.fromJson(body);
  }

  Future<List<CatalogItem>> paymentMethods() async {
    final body = await client.get('/payment-methods');
    return _asList(body).map(CatalogItem.fromJson).toList();
  }

  Future<CatalogItem> createPaymentMethod(CatalogItem item) async {
    final body =
        await client.post('/payment-methods', body: item.toJson()) as Map<String, dynamic>;
    return CatalogItem.fromJson(body);
  }

  Future<List<Expense>> expenses({ExpenseFilters? filters}) async {
    final f = filters ?? const ExpenseFilters();
    final kind = f.sharedOnly ? 'shared' : f.kind?.name;
    final body = await client.get('/expenses', query: {
      'q': f.query,
      'kind': kind,
      'necessity': f.necessity?.name,
      'categoryId': f.categoryId,
      'paymentMethodId': f.paymentMethodId,
      'from': f.from?.toUtc().toIso8601String(),
      'to': f.to?.toUtc().toIso8601String(),
      'tripId': f.tripId,
    });
    return _asList(body).map(Expense.fromJson).toList();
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
    return _asList(body).map(Trip.fromJson).toList();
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
    return _asList(body).map(Settlement.fromJson).toList();
  }

  Future<Settlement> createSettlement(Settlement settlement) async {
    final body =
        await client.post('/settlements', body: settlement.toJson()) as Map<String, dynamic>;
    return Settlement.fromJson(body);
  }

  Future<List<Budget>> budgets() async {
    final body = await client.get('/budgets');
    return _asList(body).map(Budget.fromJson).toList();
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
    return _asList(body).map(AppNotice.fromJson).toList();
  }

  Future<void> markNoticeRead(String id) async {
    await client.patch('/notifications/$id/read');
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

  List<Map<String, dynamic>> _asList(dynamic body) {
    if (body is List) {
      return body.cast<Map<String, dynamic>>();
    }
    if (body is Map<String, dynamic>) {
      final nested = body['data'] ?? body['items'] ?? body['results'];
      if (nested is List) return nested.cast<Map<String, dynamic>>();
    }
    return const [];
  }
}
