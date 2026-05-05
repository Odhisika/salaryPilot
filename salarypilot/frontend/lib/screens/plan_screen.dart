import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../theme.dart';
import '../providers/app_providers.dart';
import 'settings_screen.dart';

class PlanScreen extends ConsumerStatefulWidget {
  const PlanScreen({super.key});

  @override
  ConsumerState<PlanScreen> createState() => _PlanScreenState();
}

class _PlanScreenState extends ConsumerState<PlanScreen> {
  List<Map<String, dynamic>>? _editing;
  Map<String, dynamic>? _budgetOverride;
  bool _saving = false;

  double get _total => _editing?.fold(0.0, (sum, item) => sum! + (item['pct'] as num).toDouble()) ?? 0.0;
  bool get _valid => (_total - 100).abs() <= 0.5;

  IconData _getIcon(String name) {
    switch (name) {
      case 'home_outlined': return Icons.home_outlined;
      case 'restaurant_outlined': return Icons.restaurant_outlined;
      case 'directions_bus_outlined': return Icons.directions_bus_outlined;
      case 'savings_outlined': return Icons.savings_outlined;
      case 'trending_up_rounded': return Icons.trending_up_rounded;
      case 'shopping_bag_outlined': return Icons.shopping_bag_outlined;
      case 'health_and_safety_outlined': return Icons.health_and_safety_outlined;
      case 'school_outlined': return Icons.school_outlined;
      case 'flight_takeoff_outlined': return Icons.flight_takeoff_outlined;
      case 'phone_iphone_outlined': return Icons.phone_iphone_outlined;
      case 'checkroom_outlined': return Icons.checkroom_outlined;
      default: return Icons.widgets_outlined;
    }
  }

  void _startEditing(Map<String, dynamic> budget) {
    setState(() {
      final items = budget['items'] as List<dynamic>? ?? [];
      _editing = items.map((e) => Map<String, dynamic>.from(e)).toList();
    });
  }

  void _addCategory() {
    setState(() {
      _editing!.add({
        'id': DateTime.now().millisecondsSinceEpoch.toString(),
        'name': 'New Category',
        'pct': 0.0,
        'amount': 0.0,
        'icon': 'widgets_outlined',
        'type': 'expense',
      });
    });
  }

  double _dailyFreeSpendForItems(List<Map<String, dynamic>> items) {
    final freeSpend = items
        .where((item) => item['type'] == 'free_spend')
        .fold<double>(0, (sum, item) => sum + (double.tryParse(item['amount'].toString()) ?? 0));
    return freeSpend / 30;
  }

  void _updateItemPct(int index, double pct, double monthlyIncome) {
    if (_editing == null) return;

    final item = _editing![index];
    if (_isLockedRentItem(item)) return;
    final currentPct = double.tryParse(item['pct'].toString()) ?? 0;
    final currentAmount = double.tryParse(item['amount'].toString()) ?? 0;

    double nextAmount;
    if (currentPct > 0) {
      nextAmount = (currentAmount / currentPct) * pct;
    } else {
      nextAmount = monthlyIncome * (pct / 100);
    }

    setState(() {
      item['pct'] = pct;
      item['amount'] = double.parse(nextAmount.toStringAsFixed(2));
    });
  }

  String? _expenseCategoryForItem(Map<String, dynamic> item) {
    final type = item['type']?.toString() ?? '';
    final name = item['name']?.toString().toLowerCase() ?? '';

    if (type == 'free_spend') return 'shopping';
    if (type != 'expense') return null;
    if (name.contains('food') || name.contains('drink')) return 'food';
    if (name.contains('transport') || name.contains('bus') || name.contains('fare')) return 'transport';
    if (name.contains('utilit') || name.contains('electric') || name.contains('water') || name.contains('internet')) return 'utilities';
    if (name.contains('shop')) return 'shopping';
    if (name.contains('health') || name.contains('medical')) return 'health';
    if (name.contains('educat') || name.contains('school')) return 'education';
    if (name.contains('entertain')) return 'entertainment';
    if (name.contains('personal') || name.contains('care') || name.contains('cloth')) return 'personal';
    return 'other';
  }

  bool _isLockedRentItem(Map<String, dynamic> item, {bool hasFixedRent = true}) {
    if (!hasFixedRent) return false;
    return item['name']?.toString().toLowerCase() == 'rent';
  }

  Future<void> _handleHideToggle(BuildContext context, WidgetRef ref) async {
    final settings = ref.read(settingsProvider);
    final notifier = ref.read(settingsProvider.notifier);

    if (!settings.hasPin && !settings.biometricEnabled) {
      final setup = await showDialog<bool>(
        context: context,
        builder: (_) => AlertDialog(
          backgroundColor: SPTheme.surface(context),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          title: const Text('Set Up PIN'),
          content: const Text('To hide your plans, you need to set up a 6-digit PIN first.'),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () => Navigator.pop(context, true),
              style: ElevatedButton.styleFrom(
                backgroundColor: SPTheme.accent,
                foregroundColor: Colors.black,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
              ),
              child: const Text('Set PIN'),
            ),
          ],
        ),
      );
      if (setup == true) {
        if (!mounted) return;
        final pin = await _showPinSetupDialog();
        if (pin != null && pin.length == 6) {
          await notifier.setPin(pin);
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(content: Text('PIN set. You can now toggle plan visibility.')));
          }
        }
      }
      return;
    }

    if (settings.biometricEnabled) {
      final bioAuth = await notifier.authenticateWithBiometrics();
      if (bioAuth) {
        notifier.toggle('hide_plans');
        return;
      }
    }

    if (!mounted) return;
    final verified = await _showPinVerifyDialog();
    if (verified != null) {
      final success = await notifier.verifyPin(verified);
      if (success) {
        notifier.toggle('hide_plans');
      } else {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Incorrect PIN'), backgroundColor: SPTheme.danger));
        }
      }
    }
  }

  Future<String?> _showPinSetupDialog() async {
    final pinCtrl = TextEditingController();
    final confirmCtrl = TextEditingController();
    String? error;

    return showDialog<String>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setState) => AlertDialog(
          backgroundColor: SPTheme.surface(context),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          title: const Text('Set Up PIN'),
          content: Column(mainAxisSize: MainAxisSize.min, children: [
            TextField(
              controller: pinCtrl,
              keyboardType: TextInputType.number,
              maxLength: 6,
              obscureText: true,
              autofocus: true,
              decoration: InputDecoration(
                labelText: 'Create 6-digit PIN',
                counterText: '',
                filled: true,
                fillColor: SPTheme.surfaceMid(context),
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: BorderSide.none),
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: confirmCtrl,
              keyboardType: TextInputType.number,
              maxLength: 6,
              obscureText: true,
              decoration: InputDecoration(
                labelText: 'Confirm PIN',
                counterText: '',
                filled: true,
                fillColor: SPTheme.surfaceMid(context),
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: BorderSide.none),
              ),
            ),
            if (error != null) ...[
              const SizedBox(height: 12),
              Text(error!, style: TextStyle(color: SPTheme.danger, fontSize: 12)),
            ],
          ]),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () {
                if (pinCtrl.text.length != 6) {
                  setState(() => error = 'PIN must be 6 digits');
                  return;
                }
                if (pinCtrl.text != confirmCtrl.text) {
                  setState(() => error = 'PINs do not match');
                  return;
                }
                Navigator.pop(ctx, pinCtrl.text);
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: SPTheme.accent,
                foregroundColor: Colors.black,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
              ),
              child: const Text('Set PIN'),
            ),
          ],
        ),
      ),
    );
  }

  Future<String?> _showPinVerifyDialog() async {
    final pinCtrl = TextEditingController();

    return showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: SPTheme.surface(context),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text('Enter PIN'),
        content: TextField(
          controller: pinCtrl,
          keyboardType: TextInputType.number,
          maxLength: 6,
          obscureText: true,
          autofocus: true,
          decoration: InputDecoration(
            labelText: 'Enter your PIN',
            counterText: '',
            filled: true,
            fillColor: SPTheme.surfaceMid(context),
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: BorderSide.none),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () {
              if (pinCtrl.text.length != 6) return;
              Navigator.pop(ctx, pinCtrl.text);
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: SPTheme.accent,
              foregroundColor: Colors.black,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
            ),
            child: const Text('Verify'),
          ),
        ],
      ),
    );
  }

  Future<void> _save(String currencySymbol) async {
    if (!_valid || _editing == null) return;
    setState(() => _saving = true);
    try {
      final savedBudget = await ref.read(apiServiceProvider).calculateBudget(_editing!);
      ref.invalidate(budgetProvider);
      ref.invalidate(dashboardProvider);
      ref.invalidate(dailyExpenseSummaryProvider);
      setState(() {
        _budgetOverride = Map<String, dynamic>.from(savedBudget);
        _editing = null;
      });
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Row(children: [
            Icon(Icons.check_circle_outline, size: 16, color: SPTheme.accent),
            SizedBox(width: 8),
            Text('Plan updated successfully'),
          ]),
        ));
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text('Failed to save — try again'),
          backgroundColor: SPTheme.danger,
        ));
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  void _editCategoryName(int index) {
    final ctrl = TextEditingController(text: _editing![index]['name']);
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: SPTheme.surface(context),
        title: Text('Edit Category Name', style: SPTheme.label(context, 16)),
        content: TextField(
          controller: ctrl,
          style: SPTheme.body(context, 14, color: SPTheme.textPrimary(context)),
          decoration: const InputDecoration(
            hintText: 'e.g. Gym Membership',
          ),
          autofocus: true,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text('Cancel', style: TextStyle(color: SPTheme.textSecondary(context))),
          ),
          TextButton(
            onPressed: () {
              setState(() => _editing![index]['name'] = ctrl.text.trim());
              Navigator.pop(ctx);
            },
            child: Text('Save', style: TextStyle(color: SPTheme.accent)),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final budgetAsync = ref.watch(budgetProvider);
    final dashboardAsync = ref.watch(dashboardProvider);
    final expenseSummaryAsync = ref.watch(dailyExpenseSummaryProvider);
    final profileAsync = ref.watch(profileProvider);
    final settings = ref.watch(settingsProvider);
    final fmt = NumberFormat('#,##0.00');

    return Scaffold(
      backgroundColor: SPTheme.bg(context),
      appBar: AppBar(
        backgroundColor: SPTheme.bg(context),
        elevation: 0,
        iconTheme: IconThemeData(color: Colors.white),
        title: Text('Budget Plan', style: SPTheme.headline(context, 18)),
        actions: [
          IconButton(
            onPressed: () => _handleHideToggle(context, ref),
            icon: Icon(
              settings.hidePlans ? Icons.visibility_off : Icons.visibility,
              size: 20,
            ),
            tooltip: settings.hidePlans ? 'Show plans' : 'Hide plans',
          ),
        ],
      ),
      body: SafeArea(
        child: dashboardAsync.when(
          loading: () => const Center(child: CircularProgressIndicator(color: SPTheme.accent)),
          error: (_, __) => Center(child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.error_outline, size: 40, color: SPTheme.textTertiary(context)),
              const SizedBox(height: 12),
              Text('Could not load dashboard', style: SPTheme.body(context, 14)),
              TextButton(
                onPressed: () => ref.refresh(dashboardProvider),
                child: Text('Retry', style: TextStyle(color: SPTheme.accent))),
            ],
          )),
          data: (dashboard) {
            final currencySymbol = dashboard['currency_symbol'] ?? '₵';
            return budgetAsync.when(
              loading: () => const Center(child: CircularProgressIndicator(color: SPTheme.accent)),
              error: (_, __) => Center(child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.error_outline, size: 40, color: SPTheme.textTertiary(context)),
                  const SizedBox(height: 12),
                  Text('Could not load budget', style: SPTheme.body(context, 14)),
                  TextButton(
                    onPressed: () => ref.refresh(budgetProvider),
                    child: Text('Retry', style: TextStyle(color: SPTheme.accent))),
                ],
              )),
              data: (budget) {
                final providerHasNewerBudget = _budgetOverride != null &&
                    budget['updated_at'] != _budgetOverride!['updated_at'];
                final effectiveBudget = providerHasNewerBudget ? budget : (_budgetOverride ?? budget);
                final items = _editing ??
                    (effectiveBudget['items'] as List<dynamic>? ?? [])
                        .map((e) => Map<String, dynamic>.from(e))
                        .toList();
                final expenseSummary = expenseSummaryAsync.asData?.value;
                final todaySpent = double.tryParse(expenseSummary?['today'].toString() ?? '0') ?? 0;
                final categoryTotals = (expenseSummary?['category_totals'] as Map?)
                        ?.map((key, value) => MapEntry(key.toString(), double.tryParse(value.toString()) ?? 0)) ??
                    <String, double>{};
                final plannedDailyFreeSpend = _dailyFreeSpendForItems(items);
                final remainingToday = plannedDailyFreeSpend - todaySpent;
                final profile = profileAsync.asData?.value;
                final hasFixedRent = profile?['rent_override'] != null;

                return RefreshIndicator(
                  color: SPTheme.accent,
                  backgroundColor: SPTheme.surface(context),
                  onRefresh: () async {
                    ref.invalidate(budgetProvider);
                    ref.invalidate(dashboardProvider);
                    ref.invalidate(dailyExpenseSummaryProvider);
                    ref.invalidate(profileProvider);
                  },
                  child: SingleChildScrollView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: EdgeInsets.fromLTRB(24, 24, 24, 24),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('BUDGET PLAN', style: SPTheme.caps(context, 10)),
                        const SizedBox(height: 4),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text('Your monthly salary breakdown', style: SPTheme.body(context, 14)),
                            if (_editing == null)
                              GestureDetector(
                                onTap: () => _startEditing(effectiveBudget),
                                child: Row(children: [
                                  Icon(Icons.tune_rounded, size: 15, color: SPTheme.accent),
                                  const SizedBox(width: 6),
                                  Text('Adjust', style: SPTheme.label(context, 13, color: SPTheme.accent)),
                                ]),
                              ),
                          ],
                        ),
                        const SizedBox(height: 24),

                        // Validation bar
                        if (_editing != null) ...[
                          Container(
                            padding: EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                            decoration: BoxDecoration(
                              color: _valid ? SPTheme.accent.withOpacity(0.08) : SPTheme.danger.withOpacity(0.08),
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(
                                color: _valid ? SPTheme.accent.withOpacity(0.2) : SPTheme.danger.withOpacity(0.2)),
                            ),
                            child: Row(children: [
                              Icon(
                                _valid ? Icons.check_circle_outline : Icons.info_outline_rounded,
                                size: 16,
                                color: _valid ? SPTheme.accent : SPTheme.danger),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Text(
                                  _valid
                                      ? 'Percentages add up to 100%'
                                      : 'Total is ${_total.toStringAsFixed(1)}% — must equal 100%',
                                  style: TextStyle(
                                      fontSize: 13, fontWeight: FontWeight.w500,
                                      color: _valid ? SPTheme.accent : SPTheme.danger)),
                              ),
                            ]),
                          ),
                          const SizedBox(height: 16),
                        ],

                        // Category rows
                        ...items.asMap().entries.map((entry) {
                          final idx = entry.key;
                          final item = entry.value;
                          final amount = double.tryParse(item['amount'].toString()) ?? 0.0;
                          final pct = double.tryParse(item['pct'].toString()) ?? 0.0;
                          final iconStr = item['icon'] as String? ?? 'widgets_outlined';
                          final label = item['name'] as String? ?? 'Item';
                          final isLockedRent = _isLockedRentItem(item, hasFixedRent: hasFixedRent);
                          final categoryKey = _expenseCategoryForItem(item);
                          final spentToday = categoryKey == null
                              ? 0.0
                              : (categoryKey == 'shopping' && item['type'] == 'free_spend')
                                  ? todaySpent
                                  : (categoryTotals[categoryKey] ?? 0.0);

                          return Container(
                            margin: EdgeInsets.only(bottom: 10),
                            padding: EdgeInsets.fromLTRB(16, 16, 16, _editing != null ? 0 : 16),
                            decoration: BoxDecoration(
                              color: SPTheme.surface(context),
                              borderRadius: BorderRadius.circular(14),
                              border: Border.all(color: Colors.white.withOpacity(0.04)),
                            ),
                            child: Column(
                              children: [
                                Row(
                                  children: [
                                    if (_editing != null && !isLockedRent)
                                      GestureDetector(
                                        onTap: () {
                                          setState(() {
                                            _editing!.removeAt(idx);
                                          });
                                        },
                                        child: Padding(
                                          padding: EdgeInsets.only(right: 12),
                                          child: Icon(Icons.remove_circle_outline, color: SPTheme.danger, size: 20),
                                        ),
                                      ),
                                    Container(
                                      width: 36, height: 36,
                                      decoration: BoxDecoration(
                                        color: SPTheme.surfaceMid(context),
                                        borderRadius: BorderRadius.circular(10),
                                      ),
                                      child: Icon(_getIcon(iconStr), size: 18, color: SPTheme.textSecondary(context)),
                                    ),
                                    const SizedBox(width: 12),
                                    Expanded(child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Row(
                                          children: [
                                            Text(label, style: SPTheme.label(context, 14)),
                                            if (_editing != null && !isLockedRent)
                                              GestureDetector(
                                                onTap: () => _editCategoryName(idx),
                                                child: Padding(
                                                  padding: EdgeInsets.only(left: 6),
                                                  child: Icon(Icons.edit_outlined, size: 14, color: SPTheme.textTertiary(context)),
                                                ),
                                              ),
                                            if (isLockedRent)
                                              Padding(
                                                padding: EdgeInsets.only(left: 8),
                                                child: Container(
                                                  padding: EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                                                  decoration: BoxDecoration(
                                                    color: SPTheme.surfaceMid(context),
                                                    borderRadius: BorderRadius.circular(999),
                                                  ),
                                                  child: Text(
                                                    'Fixed',
                                                    style: SPTheme.caps(context, 9, color: SPTheme.textSecondary(context)),
                                                  ),
                                                ),
                                              ),
                                          ],
                                        ),
                                        Text(
                                          isLockedRent
                                              ? 'Fixed by custom rent amount'
                                              : spentToday > 0
                                              ? '${pct.toStringAsFixed(0)}% of income • $currencySymbol${fmt.format(spentToday)} spent today'
                                              : '${pct.toStringAsFixed(0)}% of income',
                                          style: SPTheme.body(context, 12),
                                        ),
                                      ],
                                    )),
                                    Column(
                                      crossAxisAlignment: CrossAxisAlignment.end,
                                      children: [
                                        if (settings.hidePlans)
                                          Text('••••••', style: SPTheme.headline(context, 15))
                                        else
                                          Text('$currencySymbol${fmt.format(amount)}',
                                              style: SPTheme.headline(context, 15)),
                                        Text('/ month',
                                            style: SPTheme.body(context, 11)),
                                      ],
                                    ),
                                  ],
                                ),
                                if (_editing != null && !isLockedRent) ...[
                                  SliderTheme(
                                    data: SliderTheme.of(context).copyWith(
                                      activeTrackColor: SPTheme.accent,
                                      inactiveTrackColor: Colors.white10,
                                      thumbColor: Colors.white,
                                      overlayColor: SPTheme.accent.withOpacity(0.12),
                                      trackHeight: 3,
                                      thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 7),
                                    ),
                                    child: Slider(
                                      value: pct.clamp(0, 100),
                                      min: 0, max: 100, divisions: 100,
                                      onChanged: (v) => _updateItemPct(
                                        idx,
                                        v,
                                        double.tryParse(dashboard['monthly_income'].toString()) ?? 0,
                                      ),
                                    ),
                                  ),
                                ],
                              ],
                            ),
                          );
                        }),

                        if (_editing != null)
                          Padding(
                            padding: EdgeInsets.only(top: 8, bottom: 8),
                            child: Center(
                              child: TextButton.icon(
                                onPressed: _addCategory,
                                icon: Icon(Icons.add_rounded, color: SPTheme.accent),
                                label: Text('Add Category', style: TextStyle(color: SPTheme.accent)),
                              ),
                            ),
                          ),

                        // Edit mode actions
                        if (_editing != null) ...[
                          const SizedBox(height: 8),
                          Row(children: [
                            Expanded(
                              child: SPButton(
                                label: 'Cancel',
                                outlined: true,
                                onPressed: () => setState(() => _editing = null),
                                height: 48,
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: SPButton(
                                label: 'Save Plan',
                                onPressed: _valid ? () => _save(currencySymbol) : null,
                                loading: _saving,
                                height: 48,
                              ),
                            ),
                          ]),
                        ],

                        // Daily spend summary
                        const SizedBox(height: 20),
                        Container(
                          padding: EdgeInsets.all(20),
                          decoration: BoxDecoration(
                            color: SPTheme.accent.withOpacity(0.08),
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(color: SPTheme.accent.withOpacity(0.2)),
                          ),
                          child: Row(
                            children: [
                              Icon(Icons.calendar_today_outlined, size: 18, color: SPTheme.accent),
                              const SizedBox(width: 14),
                              Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text('Daily free spend remaining', style: SPTheme.body(context, 12)),
                                  const SizedBox(height: 2),
                                  Text('$currencySymbol${fmt.format(remainingToday)}',
                                      style: TextStyle(
                                          fontSize: 22, fontWeight: FontWeight.w800,
                                          color: SPTheme.accent)),
                                  const SizedBox(height: 4),
                                  Text(
                                    'Planned $currencySymbol${fmt.format(plannedDailyFreeSpend)} • Spent today $currencySymbol${fmt.format(todaySpent)}',
                                    style: SPTheme.body(context, 11),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              },
            );
          },
        ),
      ),
    );
  }
}
