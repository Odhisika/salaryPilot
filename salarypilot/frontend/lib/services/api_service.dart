import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

class ApiService {
  static const String _configuredBaseUrl =
      String.fromEnvironment('API_BASE_URL', defaultValue: '');
  late final Dio _dio;

  ApiService() {
    _dio = Dio(BaseOptions(
      baseUrl: _resolveBaseUrl(),
      connectTimeout: const Duration(seconds: 10),
      receiveTimeout: const Duration(seconds: 10),
      headers: {'Content-Type': 'application/json'},
    ));
    _dio.interceptors.add(InterceptorsWrapper(
      onRequest: (options, handler) async {
        final prefs = await SharedPreferences.getInstance();
        final token = prefs.getString('access_token');
        if (token != null) options.headers['Authorization'] = 'Bearer $token';
        handler.next(options);
      },
      onError: (error, handler) async {
        final path = error.requestOptions.path;
        final isRefreshRequest = path.endsWith('/token/refresh') || path == '/token/refresh';
        if (error.response?.statusCode == 401 && !isRefreshRequest) {
          if (await _refreshToken()) {
            final opts = error.requestOptions;
            final prefs = await SharedPreferences.getInstance();
            opts.headers['Authorization'] = 'Bearer ${prefs.getString('access_token')}';
            return handler.resolve(await _dio.fetch(opts));
          }
          await logout();
        }
        handler.next(error);
      },
    ));
  }

  static String _resolveBaseUrl() {
    if (_configuredBaseUrl.isNotEmpty) {
      return _normalizeBaseUrl(_configuredBaseUrl);
    }

    if (kIsWeb) {
      final scheme = Uri.base.scheme == 'https' ? 'https' : 'http';
      final host = Uri.base.host.isEmpty ? 'localhost' : Uri.base.host;
      return '$scheme://$host:8000/api';
    }

    return 'http://localhost:8000/api';
  }

  static String _normalizeBaseUrl(String value) {
    final trimmed = value.trim().replaceAll(RegExp(r'/+$'), '');
    return trimmed.endsWith('/api') ? trimmed : '$trimmed/api';
  }

  // Auth
  Future<Map<String, dynamic>> register(String username, String email, String password) async {
    final res = await _dio.post('/register', data: {'username': username, 'email': email, 'password': password});
    await _saveTokens(res.data['access'], res.data['refresh']);
    return res.data;
  }
  Future<Map<String, dynamic>> login(String username, String password) async {
    final res = await _dio.post('/login', data: {'username': username, 'password': password});
    await _saveTokens(res.data['access'], res.data['refresh']);
    return res.data;
  }
  Future<void> logout() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('access_token');
    await prefs.remove('refresh_token');
  }
  Future<bool> isLoggedIn() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString('access_token') != null;
  }

  // Profile
  Future<Map<String, dynamic>> getProfile() async => (await _dio.get('/profile')).data;
  Future<Map<String, dynamic>> updateProfile(Map<String, dynamic> data) async =>
    (await _dio.patch('/profile', data: data)).data;

  // Budget
  Future<Map<String, dynamic>> getBudget() async => (await _dio.get('/budget')).data;
  Future<Map<String, dynamic>> calculateBudget([List<Map<String, dynamic>>? items]) async {
    final data = items != null ? {'items': items} : <String, dynamic>{};
    return (await _dio.post('/calculate-budget', data: data)).data;
  }

  // Goals
  Future<List<dynamic>> getGoals() async => (await _dio.get('/goals')).data;
  Future<Map<String, dynamic>> createGoal(Map<String, dynamic> data) async =>
    (await _dio.post('/goals', data: data)).data;
  Future<Map<String, dynamic>> updateGoal(int id, Map<String, dynamic> data) async =>
    (await _dio.patch('/goals/$id', data: data)).data;
  Future<void> deleteGoal(int id) async => await _dio.delete('/goals/$id');

  // Income log
  Future<Map<String, dynamic>> getIncomeLogSummary() async => (await _dio.get('/income-log/summary')).data;
  Future<List<dynamic>> getIncomeLogs({String? month, String? period}) async {
    final params = <String, dynamic>{};
    if (month != null) params['month'] = month;
    if (period != null) params['period'] = period;
    return (await _dio.get('/income-log', queryParameters: params)).data;
  }
  Future<Map<String, dynamic>> addIncomeLog(Map<String, dynamic> data) async =>
    (await _dio.post('/income-log', data: data)).data;
  Future<void> deleteIncomeLog(int id) async => await _dio.delete('/income-log/$id');

  // Daily Expense Log
  Future<Map<String, dynamic>> getDailyExpenseSummary() async =>
    (await _dio.get('/expenses/summary')).data;
  Future<List<dynamic>> getDailyExpenses({String? date, String? period}) async {
    final params = <String, dynamic>{};
    if (date != null) params['date'] = date;
    if (period != null) params['period'] = period;
    return (await _dio.get('/expenses', queryParameters: params)).data;
  }
  Future<Map<String, dynamic>> addDailyExpense(Map<String, dynamic> data) async =>
    (await _dio.post('/expenses', data: data)).data;
  Future<Map<String, dynamic>> updateDailyExpense(int id, Map<String, dynamic> data) async =>
    (await _dio.patch('/expenses/$id', data: data)).data;
  Future<void> deleteDailyExpense(int id) async => await _dio.delete('/expenses/$id');
  Future<Map<String, dynamic>> updateDailyExpenseTarget(double target) async =>
    (await _dio.patch('/expenses/target', data: {'daily_expense_target': target})).data;

  // Investments
  Future<List<dynamic>> getInvestments({String? risk}) async {
    final params = risk != null ? {'risk': risk} : <String, dynamic>{};
    return (await _dio.get('/investments', queryParameters: params)).data;
  }
  Future<Map<String, dynamic>> getInvestmentDetail(int id) async =>
    (await _dio.get('/investments/$id')).data;
  Future<void> bookmarkInvestment(int id) async => await _dio.post('/investments/$id/bookmark');
  Future<void> unbookmarkInvestment(int id) async => await _dio.delete('/investments/$id/bookmark');
  Future<List<dynamic>> getMyBookmarks() async => (await _dio.get('/investments/bookmarks')).data;

  // Business paths
  Future<List<dynamic>> getBusinessPaths({double? savingsUsd}) async {
    final params = savingsUsd != null ? {'savings_usd': savingsUsd} : <String, dynamic>{};
    return (await _dio.get('/business-paths', queryParameters: params)).data;
  }
  Future<Map<String, dynamic>> getBusinessPathDetail(int id) async =>
    (await _dio.get('/business-paths/$id')).data;

  // Lessons
  Future<List<dynamic>> getLessons({String? category}) async {
    final params = category != null ? {'category': category} : <String, dynamic>{};
    return (await _dio.get('/lessons', queryParameters: params)).data;
  }
  Future<Map<String, dynamic>> getLessonDetail(int id) async =>
    (await _dio.get('/lessons/$id')).data;
  Future<void> completeLesson(int id) async => await _dio.post('/lessons/$id/complete');
  Future<Map<String, dynamic>> getLessonProgress() async =>
    (await _dio.get('/lessons/progress')).data;

  // AI Chat
  Future<String> sendChatMessage(String message) async {
    final res = await _dio.post('/chat', data: {'message': message});
    return res.data['reply'] as String;
  }
  Future<List<dynamic>> getChatHistory() async => (await _dio.get('/chat/history')).data;
  Future<void> clearChat() async => await _dio.delete('/chat/clear');

  // Dashboard
  Future<Map<String, dynamic>> getDashboard() async => (await _dio.get('/dashboard')).data;

  Future<void> _saveTokens(String access, String refresh) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('access_token', access);
    await prefs.setString('refresh_token', refresh);
  }
  Future<bool> _refreshToken() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final refresh = prefs.getString('refresh_token');
      if (refresh == null) return false;
      final res = await _dio.post('/token/refresh', data: {'refresh': refresh});
      await prefs.setString('access_token', res.data['access']);
      return true;
    } catch (_) {
      return false;
    }
  }
}
