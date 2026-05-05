import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../services/api_service.dart';


// API service singleton
final apiServiceProvider = Provider<ApiService>((ref) => ApiService());

// Settings (local prefs — persisted on device)
// settingsProvider is defined inside settings_screen.dart as a StateNotifierProvider

// Remote data providers
final isLoggedInProvider  = FutureProvider<bool>(
  (ref) => ref.watch(apiServiceProvider).isLoggedIn());

final dashboardProvider   = FutureProvider<Map<String, dynamic>>(
  (ref) => ref.watch(apiServiceProvider).getDashboard());

final goalsProvider       = FutureProvider<List<dynamic>>(
  (ref) => ref.watch(apiServiceProvider).getGoals());

final budgetProvider      = FutureProvider<Map<String, dynamic>>(
  (ref) => ref.watch(apiServiceProvider).getBudget());

final profileProvider     = FutureProvider<Map<String, dynamic>>(
  (ref) => ref.watch(apiServiceProvider).getProfile());

final investmentsProvider = FutureProvider<List<dynamic>>(
  (ref) => ref.watch(apiServiceProvider).getInvestments());

final bookmarksProvider   = FutureProvider<List<dynamic>>(
  (ref) => ref.watch(apiServiceProvider).getMyBookmarks());

final lessonsProvider     = FutureProvider<List<dynamic>>(
  (ref) => ref.watch(apiServiceProvider).getLessons());

final lessonProgressProvider = FutureProvider<Map<String, dynamic>>(
  (ref) => ref.watch(apiServiceProvider).getLessonProgress());

final businessPathsProvider  = FutureProvider<List<dynamic>>(
  (ref) => ref.watch(apiServiceProvider).getBusinessPaths());

final incomeLogSummaryProvider = FutureProvider<Map<String, dynamic>>(
  (ref) => ref.watch(apiServiceProvider).getIncomeLogSummary());

final dailyExpenseSummaryProvider = FutureProvider<Map<String, dynamic>>(
  (ref) => ref.watch(apiServiceProvider).getDailyExpenseSummary());

final chatHistoryProvider = FutureProvider<List<dynamic>>(
  (ref) => ref.watch(apiServiceProvider).getChatHistory());
