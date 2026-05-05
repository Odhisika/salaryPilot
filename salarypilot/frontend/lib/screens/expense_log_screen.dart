import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../theme.dart';
import '../providers/app_providers.dart';
import '../services/notification_service.dart';
import 'settings_screen.dart';

class DailyExpenseLogScreen extends ConsumerStatefulWidget {
  const DailyExpenseLogScreen({super.key});

  @override
  ConsumerState<DailyExpenseLogScreen> createState() => _DailyExpenseLogScreenState();
}

class _DailyExpenseLogScreenState extends ConsumerState<DailyExpenseLogScreen> {
  bool _showAdd = false;
  final _itemCtrl = TextEditingController();
  final _amountCtrl = TextEditingController();
  bool _saving = false;
  final _fmt = NumberFormat('#,##0.00');
  
  bool _checkingTarget = false;
  bool? _targetMet;
  String _filterPeriod = 'day';
  List<Map<String, dynamic>> _filteredExpenses = [];
  bool _loadingFiltered = false;
  String _selectedCategory = 'other';

  static const _expenseCategories = [
    {'value': 'food', 'label': 'Food & Drinks'},
    {'value': 'transport', 'label': 'Transport'},
    {'value': 'utilities', 'label': 'Utilities'},
    {'value': 'shopping', 'label': 'Shopping'},
    {'value': 'health', 'label': 'Health'},
    {'value': 'education', 'label': 'Education'},
    {'value': 'entertainment', 'label': 'Entertainment'},
    {'value': 'personal', 'label': 'Personal Care'},
    {'value': 'other', 'label': 'Other'},
  ];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      _loadFilteredExpenses();
      try {
        final summary = await ref.read(apiServiceProvider).getDailyExpenseSummary();
        await NotificationService().checkAndMaybeCancel(summary);
      } catch (e) {
        // Ignore error silently
      }
    });
  }

  @override
  void dispose() {
    _itemCtrl.dispose();
    _amountCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadFilteredExpenses() async {
    setState(() => _loadingFiltered = true);
    try {
      final expenses = await ref.read(apiServiceProvider).getDailyExpenses(period: _filterPeriod);
      setState(() {
        _filteredExpenses = expenses.cast<Map<String, dynamic>>();
        _loadingFiltered = false;
      });
    } catch (e) {
      setState(() => _loadingFiltered = false);
    }
  }

  Future<void> _refreshExpenseState() async {
    ref.invalidate(dailyExpenseSummaryProvider);
    ref.invalidate(dashboardProvider);
    ref.invalidate(budgetProvider);
    await _loadFilteredExpenses();

    try {
      final summary = await ref.read(apiServiceProvider).getDailyExpenseSummary();
      await NotificationService().checkAndMaybeCancel(summary);
    } catch (_) {
      // Ignore refresh-side notification errors.
    }
  }

  Future<void> _addExpense() async {
    final amount = double.tryParse(_amountCtrl.text.replaceAll(',', ''));
    final item = _itemCtrl.text.trim();
    if (amount == null || amount <= 0 || item.isEmpty) return;
    
    setState(() => _saving = true);
    try {
      await ref.read(apiServiceProvider).addDailyExpense({
        'amount': amount,
        'item_name': item,
        'date': DateFormat('yyyy-MM-dd').format(DateTime.now()),
        'category': _selectedCategory,
      });
      await _refreshExpenseState();
      
      // Successfully logged today, cancel the reminder!
      await NotificationService().cancelDailyExpenseReminder();
      
      _amountCtrl.clear();
      _itemCtrl.clear();
      _selectedCategory = 'other';
      setState(() => _showAdd = false);
      
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Row(children: const [
          Icon(Icons.check_circle_outline, size: 16, color: SPTheme.accent),
          SizedBox(width: 8),
          Text('Expense logged'),
        ]),
      ));
    } catch (_) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text('Failed to log expense'), backgroundColor: SPTheme.danger));
    } finally {
      if (mounted) setState(() => _saving = false);
    }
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
          content: const Text('To hide your expenses, you need to set up a 6-digit PIN first.'),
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
              const SnackBar(content: Text('PIN set. You can now toggle expense visibility.')));
          }
        }
      }
      return;
    }

    if (settings.biometricEnabled) {
      final bioAuth = await notifier.authenticateWithBiometrics();
      if (bioAuth) {
        notifier.toggle('hide_expense_log');
        return;
      }
    }

    if (!mounted) return;
    final verified = await _showPinVerifyDialog();
    if (verified != null) {
      final success = await notifier.verifyPin(verified);
      if (success) {
        notifier.toggle('hide_expense_log');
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

  Future<void> _deleteExpense(int id) async {
    try {
      await ref.read(apiServiceProvider).deleteDailyExpense(id);
      await _refreshExpenseState();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Expense deleted')));
      }
    } catch (_) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text('Failed to delete'), backgroundColor: SPTheme.danger));
    }
  }

  Future<void> _editExpense(Map<String, dynamic> entry) async {
    final itemCtrl = TextEditingController(text: entry['item_name']?.toString() ?? '');
    final amountCtrl = TextEditingController(text: entry['amount']?.toString() ?? '');
    String selectedCategory = entry['category']?.toString() ?? 'other';

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) => AlertDialog(
          backgroundColor: SPTheme.surface(context),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          title: Text('Edit Expense', style: SPTheme.headline(context, 16)),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: itemCtrl,
                autofocus: true,
                decoration: InputDecoration(
                  labelText: 'Item name',
                  filled: true,
                  fillColor: SPTheme.surfaceMid(context),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(10),
                    borderSide: BorderSide.none,
                  ),
                ),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: amountCtrl,
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'[\d,.]'))],
                decoration: InputDecoration(
                  labelText: 'Amount',
                  filled: true,
                  fillColor: SPTheme.surfaceMid(context),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(10),
                    borderSide: BorderSide.none,
                  ),
                ),
              ),
              const SizedBox(height: 10),
              DropdownButtonFormField<String>(
                initialValue: selectedCategory,
                decoration: InputDecoration(
                  labelText: 'Category',
                  filled: true,
                  fillColor: SPTheme.surfaceMid(context),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(10),
                    borderSide: BorderSide.none,
                  ),
                ),
                items: _expenseCategories
                    .map((category) => DropdownMenuItem<String>(
                          value: category['value']!,
                          child: Text(category['label']!),
                        ))
                    .toList(),
                onChanged: (value) {
                  if (value == null) return;
                  setModalState(() => selectedCategory = value);
                },
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () => Navigator.pop(ctx, true),
              style: ElevatedButton.styleFrom(
                backgroundColor: SPTheme.accent,
                foregroundColor: Colors.black,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
              ),
              child: const Text('Save'),
            ),
          ],
        ),
      ),
    );

    if (confirmed != true) return;

    final amount = double.tryParse(amountCtrl.text.replaceAll(',', ''));
    final itemName = itemCtrl.text.trim();
    if (amount == null || amount <= 0 || itemName.isEmpty) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Enter a valid item and amount'), backgroundColor: SPTheme.danger),
        );
      }
      return;
    }

    try {
      await ref.read(apiServiceProvider).updateDailyExpense(entry['id'] as int, {
        'item_name': itemName,
        'amount': amount,
        'category': selectedCategory,
      });
      await _refreshExpenseState();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Expense updated')));
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Failed to update expense'), backgroundColor: SPTheme.danger),
        );
      }
    }
  }

  Future<void> _changeExpenseCategory(Map<String, dynamic> entry) async {
    String selectedCategory = entry['category']?.toString() ?? 'other';

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) => AlertDialog(
          backgroundColor: SPTheme.surface(context),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          title: Text('Change Category', style: SPTheme.headline(context, 16)),
          content: DropdownButtonFormField<String>(
            initialValue: selectedCategory,
            decoration: InputDecoration(
              labelText: 'Category',
              filled: true,
              fillColor: SPTheme.surfaceMid(context),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(10),
                borderSide: BorderSide.none,
              ),
            ),
            items: _expenseCategories
                .map((category) => DropdownMenuItem<String>(
                      value: category['value']!,
                      child: Text(category['label']!),
                    ))
                .toList(),
            onChanged: (value) {
              if (value == null) return;
              setModalState(() => selectedCategory = value);
            },
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () => Navigator.pop(ctx, true),
              style: ElevatedButton.styleFrom(
                backgroundColor: SPTheme.accent,
                foregroundColor: Colors.black,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
              ),
              child: const Text('Move'),
            ),
          ],
        ),
      ),
    );

    if (confirmed != true || selectedCategory == entry['category']) return;

    try {
      await ref.read(apiServiceProvider).updateDailyExpense(entry['id'] as int, {
        'category': selectedCategory,
      });
      await _refreshExpenseState();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Category updated')));
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Failed to change category'), backgroundColor: SPTheme.danger),
        );
      }
    }
  }

  Future<void> _checkTarget(Map<String, dynamic> summary) async {
    setState(() => _checkingTarget = true);
    await Future.delayed(const Duration(milliseconds: 800)); // Suspense!
    if (!mounted) return;
    
    final target = double.tryParse(summary['daily_target'].toString()) ?? 0;
    final today = double.tryParse(summary['today'].toString()) ?? 0;
    
    setState(() {
      _checkingTarget = false;
      _targetMet = today <= target;
    });
    
    // Reset the animation after a few seconds
    Future.delayed(const Duration(seconds: 4), () {
      if (mounted) setState(() => _targetMet = null);
    });
  }

  @override
  Widget build(BuildContext context) {
    final summaryAsync = ref.watch(dailyExpenseSummaryProvider);
    final settings = ref.watch(settingsProvider);
    final hideExpense = settings.hideExpenseLog;

    return Scaffold(
      backgroundColor: SPTheme.bg(context),
      appBar: AppBar(
        backgroundColor: SPTheme.bg(context),
        title: Text('Daily Expenses', style: SPTheme.label(context, 16)),
        actions: [
          IconButton(
            onPressed: () => _handleHideToggle(context, ref),
            icon: Icon(
              hideExpense ? Icons.visibility_off : Icons.visibility,
              size: 20,
            ),
            tooltip: hideExpense ? 'Show expenses' : 'Hide expenses',
          ),
          GestureDetector(
            onTap: () => setState(() => _showAdd = !_showAdd),
            child: Container(
              margin: EdgeInsets.only(right: 16),
              padding: EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              decoration: BoxDecoration(
                color: _showAdd ? SPTheme.accent.withOpacity(0.15) : SPTheme.surface(context),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(
                  color: _showAdd ? SPTheme.accent.withOpacity(0.4) : Colors.white12),
              ),
              child: Row(children: [
                AnimatedRotation(
                  turns: _showAdd ? 0.125 : 0,
                  duration: const Duration(milliseconds: 180),
                  child: Icon(Icons.add_rounded, size: 16,
                    color: _showAdd ? SPTheme.accent : SPTheme.textSecondary(context)),
                ),
                const SizedBox(width: 4),
                Text('Log', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600,
                  color: _showAdd ? SPTheme.accent : SPTheme.textSecondary(context))),
              ]),
            ),
          ),
        ],
      ),
      body: SafeArea(
        child: Column(
          children: [
            // Add form
            AnimatedSize(
              duration: const Duration(milliseconds: 220),
              curve: Curves.easeInOut,
              child: _showAdd
                ? Padding(
                    padding: EdgeInsets.fromLTRB(24, 8, 24, 0),
                    child: Container(
                      padding: EdgeInsets.all(18),
                      decoration: BoxDecoration(
                        color: SPTheme.surface(context),
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: SPTheme.accent.withOpacity(0.2)),
                      ),
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Text('LOG EXPENSE', style: SPTheme.caps(context, 10, color: SPTheme.accent)),
                        const SizedBox(height: 14),
                        TextField(
                          controller: _itemCtrl,
                          autofocus: true,
                          style: SPTheme.label(context, 16),
                          decoration: InputDecoration(
                            hintText: 'What did you buy?',
                            hintStyle: SPTheme.body(context, 16, color: SPTheme.textTertiary(context)),
                            filled: true, fillColor: SPTheme.surfaceMid(context),
                            border: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: BorderSide.none),
                            focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(10),
                              borderSide: BorderSide(color: SPTheme.accent, width: 1.5)),
                            contentPadding: EdgeInsets.symmetric(horizontal: 14, vertical: 14),
                          ),
                        ),
                        const SizedBox(height: 10),
                        TextField(
                          controller: _amountCtrl,
                          keyboardType: const TextInputType.numberWithOptions(decimal: true),
                          inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'[\d,.]'))],
                          style: TextStyle(fontSize: 26, fontWeight: FontWeight.w800, color: SPTheme.textPrimary(context)),
                          decoration: InputDecoration(
                            prefixText: '  ',
                            hintText: '0.00',
                            hintStyle: TextStyle(fontSize: 26, fontWeight: FontWeight.w800, color: SPTheme.textTertiary(context)),
                            filled: true, fillColor: SPTheme.surfaceMid(context),
                            border: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: BorderSide.none),
                            focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(10),
                              borderSide: BorderSide(color: SPTheme.accent, width: 1.5)),
                            contentPadding: EdgeInsets.symmetric(horizontal: 14, vertical: 14),
                          ),
                        ),
                        const SizedBox(height: 10),
                        DropdownButtonFormField<String>(
                          initialValue: _selectedCategory,
                          decoration: InputDecoration(
                            labelText: 'Category',
                            filled: true,
                            fillColor: SPTheme.surfaceMid(context),
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(10),
                              borderSide: BorderSide.none,
                            ),
                            focusedBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(10),
                              borderSide: BorderSide(color: SPTheme.accent, width: 1.5),
                            ),
                            contentPadding: EdgeInsets.symmetric(horizontal: 14, vertical: 14),
                          ),
                          items: _expenseCategories
                              .map((category) => DropdownMenuItem<String>(
                                    value: category['value']!,
                                    child: Text(category['label']!),
                                  ))
                              .toList(),
                          onChanged: (value) {
                            if (value == null) return;
                            setState(() => _selectedCategory = value);
                          },
                        ),
                        const SizedBox(height: 14),
                        SPButton(label: 'Save Expense', onPressed: _addExpense, loading: _saving, height: 46),
                      ]),
                    ),
                  )
                : const SizedBox.shrink(),
            ),

            Expanded(
              child: summaryAsync.when(
                loading: () => Center(child: CircularProgressIndicator(color: SPTheme.accent, strokeWidth: 2)),
                error: (e, st) => Center(child: Text('Could not load: $e', style: SPTheme.body(context, 14))),
                data: (summary) {
                  final target = double.tryParse(summary['daily_target'].toString()) ?? 0;
                  final today = double.tryParse(summary['today'].toString()) ?? 0;
                  final week  = double.tryParse(summary['week'].toString()) ?? 0;
                  final month = double.tryParse(summary['month'].toString()) ?? 0;
                  final year = double.tryParse(summary['year'].toString()) ?? 0;
                  final lifetime = double.tryParse(summary['lifetime'].toString()) ?? 0;
                  final pct = double.tryParse(summary['today_pct'].toString()) ?? 0;

                  return RefreshIndicator(
                    onRefresh: _refreshExpenseState,
                    color: SPTheme.accent,
                    backgroundColor: SPTheme.surface(context),
                    child: SingleChildScrollView(
                      physics: const AlwaysScrollableScrollPhysics(),
                      padding: EdgeInsets.symmetric(vertical: 24),
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        
                        // Horizontal stats scroll
                        SizedBox(
                          height: 80,
                          child: ListView(
                            scrollDirection: Axis.horizontal,
                            padding: EdgeInsets.symmetric(horizontal: 24),
                            children: [
                              _StatChip('Today', today, SPTheme.accent, true),
                              _StatChip('This Week', week, SPTheme.textPrimary(context), false),
                              _StatChip('This Month', month, SPTheme.textPrimary(context), false),
                              _StatChip('This Year', year, SPTheme.textPrimary(context), false),
                              _StatChip('Lifetime', lifetime, SPTheme.textSecondary(context), false),
                            ],
                          ),
                        ),
                        
                        const SizedBox(height: 16),
                        
                        // Daily Target Card
                        Padding(
                          padding: EdgeInsets.symmetric(horizontal: 24),
                          child: Container(
                            padding: EdgeInsets.all(20),
                            decoration: BoxDecoration(
                              color: SPTheme.surface(context),
                              borderRadius: BorderRadius.circular(20),
                              border: Border.all(color: SPTheme.divider(context)),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                  children: [
                                    Text('DAILY BUDGET', style: SPTheme.caps(context, 10)),
                                    Text('${pct.toStringAsFixed(1)}% used', 
                                      style: SPTheme.label(context, 12, color: pct > 100 ? SPTheme.danger : SPTheme.textSecondary(context))),
                                  ],
                                ),
                                const SizedBox(height: 12),
                                Row(
                                  crossAxisAlignment: CrossAxisAlignment.end,
                                  children: [
                                    Text(hideExpense ? '••••' : _fmt.format(today), style: SPTheme.display(context, 28)),
                                    Padding(
                                      padding: EdgeInsets.only(bottom: 4, left: 4),
                                      child: Text(hideExpense ? '/ •••••• target' : '/ ${_fmt.format(target)} target', style: SPTheme.body(context, 14)),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 16),
                                
                                // Progress bar
                                ClipRRect(
                                  borderRadius: BorderRadius.circular(4),
                                  child: LinearProgressIndicator(
                                    value: target > 0 ? (today / target).clamp(0.0, 1.0) : 0,
                                    backgroundColor: SPTheme.surfaceHigh(context),
                                    valueColor: AlwaysStoppedAnimation<Color>(
                                      today > target ? SPTheme.danger : SPTheme.accent,
                                    ),
                                    minHeight: 8,
                                  ),
                                ),
                                const SizedBox(height: 20),
                                
                                // Check Target Button
                                SizedBox(
                                  width: double.infinity,
                                  child: _targetMet != null
                                      ? AnimatedContainer(
                                          duration: const Duration(milliseconds: 300),
                                          padding: EdgeInsets.symmetric(vertical: 14),
                                          decoration: BoxDecoration(
                                            color: _targetMet! ? SPTheme.accent.withOpacity(0.1) : SPTheme.danger.withOpacity(0.1),
                                            borderRadius: BorderRadius.circular(12),
                                            border: Border.all(color: _targetMet! ? SPTheme.accent.withOpacity(0.5) : SPTheme.danger.withOpacity(0.5)),
                                          ),
                                          child: Row(
                                            mainAxisAlignment: MainAxisAlignment.center,
                                            children: [
                                              Icon(_targetMet! ? Icons.check_circle : Icons.warning_rounded, 
                                                color: _targetMet! ? SPTheme.accent : SPTheme.danger, size: 20),
                                              const SizedBox(width: 8),
                                              Text(
                                                _targetMet! ? 'Target Met! Great job.' : 'Over Budget! Careful.',
                                                style: TextStyle(
                                                  fontSize: 14, 
                                                  fontWeight: FontWeight.w700, 
                                                  color: _targetMet! ? SPTheme.accent : SPTheme.danger
                                                ),
                                              ),
                                            ],
                                          ),
                                        )
                                      : ElevatedButton(
                                          onPressed: target > 0 && today > 0 ? () => _checkTarget(summary) : null,
                                          style: ElevatedButton.styleFrom(
                                            backgroundColor: SPTheme.surfaceHigh(context),
                                            foregroundColor: SPTheme.textPrimary(context),
                                            elevation: 0,
                                            padding: EdgeInsets.symmetric(vertical: 14),
                                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                                          ),
                                          child: _checkingTarget
                                              ? const SizedBox(height: 20, width: 20, child: CircularProgressIndicator(strokeWidth: 2))
                                              : Text('Check Target Status', style: TextStyle(fontWeight: FontWeight.w600)),
                                        ),
                                ),
                              ],
                            ),
                          ),
                        ),
                        
                        const SizedBox(height: 24),
                        Padding(
                          padding: EdgeInsets.symmetric(horizontal: 24),
                          child: Text('HISTORY', style: SPTheme.caps(context, 10)),
                        ),
                        const SizedBox(height: 10),
                        SingleChildScrollView(
                          scrollDirection: Axis.horizontal,
                          padding: EdgeInsets.symmetric(horizontal: 24),
                          child: Row(children: [
                            _FilterChip('Day', _filterPeriod == 'day', () { setState(() => _filterPeriod = 'day'); _loadFilteredExpenses(); }),
                            const SizedBox(width: 8),
                            _FilterChip('Week', _filterPeriod == 'week', () { setState(() => _filterPeriod = 'week'); _loadFilteredExpenses(); }),
                            const SizedBox(width: 8),
                            _FilterChip('Month', _filterPeriod == 'month', () { setState(() => _filterPeriod = 'month'); _loadFilteredExpenses(); }),
                            const SizedBox(width: 8),
                            _FilterChip('Year', _filterPeriod == 'year', () { setState(() => _filterPeriod = 'year'); _loadFilteredExpenses(); }),
                            const SizedBox(width: 8),
                            _FilterChip('Lifetime', _filterPeriod == 'lifetime', () { setState(() => _filterPeriod = 'lifetime'); _loadFilteredExpenses(); }),
                          ]),
                        ),
                        const SizedBox(height: 16),
                        Padding(
                          padding: EdgeInsets.symmetric(horizontal: 24),
                          child: Row(
                            children: [
                              Text('${_filterPeriod.toUpperCase()} EXPENSES', style: SPTheme.caps(context, 10)),
                              const Spacer(),
                              if (_loadingFiltered)
                                SizedBox(width: 12, height: 12, child: CircularProgressIndicator(strokeWidth: 2, color: SPTheme.accent))
                              else
                                Text('${_filteredExpenses.length} items', style: SPTheme.body(context, 11)),
                            ],
                          ),
                        ),
                        const SizedBox(height: 12),

                        if (_loadingFiltered)
                          Padding(
                            padding: EdgeInsets.symmetric(vertical: 32),
                            child: Center(child: CircularProgressIndicator(color: SPTheme.accent)),
                          )
                        else if (_filteredExpenses.isEmpty)
                          Padding(
                            padding: EdgeInsets.symmetric(horizontal: 24, vertical: 32),
                            child: Center(child: Column(children: [
                              Container(width: 64, height: 64,
                                decoration: BoxDecoration(color: SPTheme.surface(context), borderRadius: BorderRadius.circular(18)),
                                child: Icon(Icons.receipt_outlined, size: 28, color: SPTheme.textTertiary(context))),
                              const SizedBox(height: 16),
                              Text('No expenses found', style: SPTheme.headline(context, 16)),
                              const SizedBox(height: 6),
                              Text('Try a different time period', style: SPTheme.body(context, 14)),
                            ])),
                          )
                        else
                          ListView.builder(
                            shrinkWrap: true,
                            physics: const NeverScrollableScrollPhysics(),
                            itemCount: _filteredExpenses.length,
                            itemBuilder: (context, index) {
                              final entry = _filteredExpenses[index];
                              final amount = double.tryParse(entry['amount'].toString()) ?? 0;
                              return Padding(
                                padding: EdgeInsets.symmetric(horizontal: 24, vertical: 4),
                                child: Container(
                                  padding: EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                                  decoration: BoxDecoration(
                                    color: SPTheme.surface(context),
                                    borderRadius: BorderRadius.circular(12),
                                    border: Border.all(color: Colors.white.withOpacity(0.04)),
                                  ),
                                  child: Row(children: [
                                    Container(
                                      width: 36, height: 36,
                                      decoration: BoxDecoration(
                                        color: Colors.orange.withOpacity(0.1),
                                        borderRadius: BorderRadius.circular(10),
                                      ),
                                      child: Icon(Icons.shopping_bag_outlined, size: 16, color: Colors.orange),
                                    ),
                                    const SizedBox(width: 12),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        children: [
                                          Text(entry['item_name']?.toString() ?? 'Expense', style: SPTheme.label(context, 15)),
                                          const SizedBox(height: 2),
                                          Text(
                                            entry['category_display']?.toString() ?? 'Other',
                                            style: SPTheme.body(context, 12),
                                          ),
                                        ],
                                      ),
                                    ),
                                    Text(
                                      hideExpense ? '-••••' : '-${_fmt.format(amount)}',
                                      style: SPTheme.label(context, 15, color: SPTheme.textPrimary(context)),
                                    ),
                                    PopupMenuButton<String>(
                                      color: SPTheme.surface(context),
                                      onSelected: (value) {
                                        if (value == 'edit') {
                                          _editExpense(entry);
                                        } else if (value == 'category') {
                                          _changeExpenseCategory(entry);
                                        } else if (value == 'delete') {
                                          _deleteExpense(entry['id'] as int);
                                        }
                                      },
                                      itemBuilder: (_) => const [
                                        PopupMenuItem<String>(value: 'edit', child: Text('Edit')),
                                        PopupMenuItem<String>(value: 'category', child: Text('Change category')),
                                        PopupMenuItem<String>(value: 'delete', child: Text('Delete')),
                                      ],
                                      child: Padding(
                                        padding: EdgeInsets.only(left: 8),
                                        child: Icon(Icons.more_vert, size: 18, color: SPTheme.textSecondary(context)),
                                      ),
                                    ),
                                  ]),
                                ),
                              );
                            },
                          ),
                      ]),
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _StatChip extends StatelessWidget {
  final String label;
  final double amount;
  final Color valueColor;
  final bool highlight;
  final _fmt = NumberFormat('#,##0.00');

  _StatChip(this.label, this.amount, this.valueColor, this.highlight);

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: EdgeInsets.only(right: 12),
      padding: EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      decoration: BoxDecoration(
        color: highlight ? SPTheme.surfaceHigh(context) : SPTheme.surface(context),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: highlight ? SPTheme.accent.withOpacity(0.3) : SPTheme.divider(context)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(label, style: SPTheme.body(context, 11)),
          const SizedBox(height: 4),
          Text(_fmt.format(amount), style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: valueColor)),
        ],
      ),
    );
  }
}

class _FilterChip extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;
  const _FilterChip(this.label, this.selected, this.onTap);

  @override
  Widget build(BuildContext context) => GestureDetector(
    onTap: onTap,
    child: Container(
      padding: EdgeInsets.symmetric(horizontal: 14, vertical: 8),
      decoration: BoxDecoration(
        color: selected ? SPTheme.accent.withOpacity(0.15) : SPTheme.surface(context),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: selected ? SPTheme.accent.withOpacity(0.4) : Colors.white12),
      ),
      child: Text(label, style: TextStyle(
        fontSize: 12, fontWeight: FontWeight.w600,
        color: selected ? SPTheme.accent : SPTheme.textSecondary(context))),
    ),
  );
}
