import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../theme.dart';
import '../providers/app_providers.dart';
import 'settings_screen.dart';

class IncomeLogScreen extends ConsumerStatefulWidget {
  const IncomeLogScreen({super.key});
  @override
  ConsumerState<IncomeLogScreen> createState() => _IncomeLogScreenState();
}

class _IncomeLogScreenState extends ConsumerState<IncomeLogScreen> {
  bool _showAdd = false;
  final _amountCtrl = TextEditingController();
  final _sourceCtrl = TextEditingController();
  bool _saving = false;
  DateTime _selectedDate = DateTime.now();
  final _fmt = NumberFormat('#,##0.00');
  final _dateFmt = DateFormat('MMM d, yyyy');
  String _filterPeriod = 'month';
  List<Map<String, dynamic>> _filteredIncome = [];
  bool _loadingFiltered = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _loadFilteredIncome());
  }

  @override
  void dispose() {
    _amountCtrl.dispose();
    _sourceCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadFilteredIncome() async {
    setState(() => _loadingFiltered = true);
    try {
      final income = await ref.read(apiServiceProvider).getIncomeLogs(period: _filterPeriod);
      setState(() {
        _filteredIncome = income.cast<Map<String, dynamic>>();
        _loadingFiltered = false;
      });
    } catch (e) {
      setState(() => _loadingFiltered = false);
    }
  }

  Future<void> _addEntry() async {
    final amount = double.tryParse(_amountCtrl.text.replaceAll(',', ''));
    if (amount == null || amount <= 0) return;
    setState(() => _saving = true);
    try {
      await ref.read(apiServiceProvider).addIncomeLog({
        'amount': amount,
        'source': _sourceCtrl.text.trim(),
        'date': '${_selectedDate.year}-${_selectedDate.month.toString().padLeft(2,'0')}-${_selectedDate.day.toString().padLeft(2,'0')}',
      });
      ref.refresh(incomeLogSummaryProvider);
      _amountCtrl.clear();
      _sourceCtrl.clear();
      setState(() { _showAdd = false; _selectedDate = DateTime.now(); });
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Row(children: [
          Icon(Icons.check_circle_outline, size: 16, color: SPTheme.accent),
          const SizedBox(width: 8),
          Text('Income logged'),
        ]),
      ));
    } catch (_) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text('Failed to log'), backgroundColor: SPTheme.danger));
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
          content: const Text('To hide your income, you need to set up a 6-digit PIN first.'),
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
              const SnackBar(content: Text('PIN set. You can now toggle income visibility.')));
          }
        }
      }
      return;
    }

    if (settings.biometricEnabled) {
      final bioAuth = await notifier.authenticateWithBiometrics();
      if (bioAuth) {
        notifier.toggle('hide_income_log');
        return;
      }
    }

    if (!mounted) return;
    final verified = await _showPinVerifyDialog();
    if (verified != null) {
      final success = await notifier.verifyPin(verified);
      if (success) {
        notifier.toggle('hide_income_log');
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

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate,
      firstDate: DateTime.now().subtract(const Duration(days: 365)),
      lastDate: DateTime.now(),
      builder: (context, child) => Theme(
        data: ThemeData.dark().copyWith(
          colorScheme: ColorScheme.dark(
            primary: SPTheme.accent,
            onPrimary: Colors.black,
            surface: SPTheme.surface(context),
          ),
          dialogBackgroundColor: SPTheme.surface(context),
        ),
        child: child!,
      ),
    );
    if (picked != null) setState(() => _selectedDate = picked);
  }

  Future<void> _deleteEntry(int id) async {
    try {
      await ref.read(apiServiceProvider).deleteIncomeLog(id);
      ref.refresh(incomeLogSummaryProvider);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Row(children: [
            Icon(Icons.check_circle_outline, size: 16, color: SPTheme.accent),
            const SizedBox(width: 8),
            Text('Entry deleted'),
          ]),
        ));
      }
    } catch (_) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text('Failed to delete'), backgroundColor: SPTheme.danger));
    }
  }

  @override
  Widget build(BuildContext context) {
    final summaryAsync = ref.watch(incomeLogSummaryProvider);
    final settings = ref.watch(settingsProvider);
    final hideIncome = settings.hideIncomeLog;

    return Scaffold(
      backgroundColor: SPTheme.bg(context),
      appBar: AppBar(
        backgroundColor: SPTheme.bg(context),
        title: Text('Income Tracker', style: SPTheme.label(context, 16)),
        actions: [
          IconButton(
            onPressed: () => _handleHideToggle(context, ref),
            icon: Icon(
              hideIncome ? Icons.visibility_off : Icons.visibility,
              size: 20,
            ),
            tooltip: hideIncome ? 'Show income' : 'Hide income',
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
                        Text('LOG INCOME', style: SPTheme.caps(context, 10, color: SPTheme.accent)),
                        const SizedBox(height: 14),
                        GestureDetector(
                          onTap: _pickDate,
                          child: Container(
                            padding: EdgeInsets.symmetric(horizontal: 14, vertical: 14),
                            decoration: BoxDecoration(
                              color: SPTheme.surfaceMid(context),
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: Row(children: [
                              Icon(Icons.calendar_today_rounded, size: 16, color: SPTheme.accent),
                              const SizedBox(width: 10),
                              Text(_dateFmt.format(_selectedDate),
                                style: SPTheme.label(context, 14)),
                              const Spacer(),
                              Text('Change', style: TextStyle(fontSize: 12, color: SPTheme.accent)),
                            ]),
                          ),
                        ),
                        const SizedBox(height: 10),
                        TextField(
                          controller: _amountCtrl,
                          autofocus: false,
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
                        TextField(
                          controller: _sourceCtrl,
                          style: SPTheme.label(context, 14),
                          decoration: InputDecoration(
                            labelText: 'Source (e.g. Sold goods, Uber, Salary)',
                            labelStyle: SPTheme.body(context, 13),
                            filled: true, fillColor: SPTheme.surfaceMid(context),
                            border: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: BorderSide.none),
                            focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(10),
                              borderSide: BorderSide(color: SPTheme.accent, width: 1.5)),
                            contentPadding: EdgeInsets.symmetric(horizontal: 14, vertical: 14),
                          ),
                        ),
                        const SizedBox(height: 14),
                        SPButton(label: 'Save Entry', onPressed: _addEntry, loading: _saving, height: 46),
                      ]),
                    ),
                  )
                : const SizedBox.shrink(),
            ),

            Expanded(
              child: summaryAsync.when(
                loading: () => Center(child: CircularProgressIndicator(color: SPTheme.accent, strokeWidth: 2)),
                error: (_, __) => Center(child: Text('Could not load', style: SPTheme.body(context, 14))),
                data: (summary) {
                  final today = double.tryParse(summary['today'].toString()) ?? 0;
                  final week  = double.tryParse(summary['week'].toString()) ?? 0;
                  final month = double.tryParse(summary['month'].toString()) ?? 0;
                  final recent = (summary['recent'] as List? ?? []).cast<Map<String, dynamic>>();

                  return SingleChildScrollView(
                    padding: EdgeInsets.all(24),
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      // Summary cards
                      Row(children: [
                        Expanded(child: _SummaryCard('Today', hideIncome ? '••••' : _fmt.format(today), Icons.wb_sunny_outlined)),
                        const SizedBox(width: 10),
                        Expanded(child: _SummaryCard('This Week', hideIncome ? '••••' : _fmt.format(week), Icons.calendar_view_week_outlined)),
                        const SizedBox(width: 10),
                        Expanded(child: _SummaryCard('This Month', hideIncome ? '••••' : _fmt.format(month), Icons.calendar_month_outlined, highlight: true)),
                      ]),
                      const SizedBox(height: 24),

                      // History filter
                      Text('HISTORY', style: SPTheme.caps(context, 10)),
                      const SizedBox(height: 10),
                      SingleChildScrollView(
                        scrollDirection: Axis.horizontal,
                        child: Row(children: [
                          _FilterChip('Day', _filterPeriod == 'day', () { setState(() => _filterPeriod = 'day'); _loadFilteredIncome(); }),
                          const SizedBox(width: 8),
                          _FilterChip('Week', _filterPeriod == 'week', () { setState(() => _filterPeriod = 'week'); _loadFilteredIncome(); }),
                          const SizedBox(width: 8),
                          _FilterChip('Month', _filterPeriod == 'month', () { setState(() => _filterPeriod = 'month'); _loadFilteredIncome(); }),
                          const SizedBox(width: 8),
                          _FilterChip('Year', _filterPeriod == 'year', () { setState(() => _filterPeriod = 'year'); _loadFilteredIncome(); }),
                          const SizedBox(width: 8),
                          _FilterChip('Lifetime', _filterPeriod == 'lifetime', () { setState(() => _filterPeriod = 'lifetime'); _loadFilteredIncome(); }),
                        ]),
                      ),
                      const SizedBox(height: 16),

                      if (_loadingFiltered)
                        Center(child: Padding(
                          padding: EdgeInsets.all(32),
                          child: CircularProgressIndicator(color: SPTheme.accent),
                        ))
                      else if (_filteredIncome.isEmpty)
                        Center(child: Column(children: [
                          const SizedBox(height: 40),
                          Container(width: 64, height: 64,
                            decoration: BoxDecoration(color: SPTheme.surface(context), borderRadius: BorderRadius.circular(18)),
                            child: Icon(Icons.receipt_long_outlined, size: 28, color: SPTheme.textTertiary(context))),
                          const SizedBox(height: 16),
                          Text('No income found', style: SPTheme.headline(context, 16)),
                          const SizedBox(height: 6),
                          Text('Try a different time period', style: SPTheme.body(context, 14)),
                        ]))
                      else ...[
                        Row(children: [
                          Text('${_filterPeriod.toUpperCase()} INCOME', style: SPTheme.caps(context, 10)),
                          const Spacer(),
                          Text('${_filteredIncome.length} entries', style: SPTheme.body(context, 11)),
                        ]),
                        const SizedBox(height: 12),
                        ..._filteredIncome.map((entry) {
                          final amount = double.tryParse(entry['amount'].toString()) ?? 0;
                          final date   = entry['date'] as String? ?? '';
                          DateTime? dt;
                          try { dt = DateTime.parse(date); } catch (_) {}
                          return Dismissible(
                            key: ValueKey(entry['id']),
                            direction: DismissDirection.endToStart,
                            background: Container(
                              margin: EdgeInsets.only(bottom: 8),
                              padding: EdgeInsets.symmetric(horizontal: 20),
                              decoration: BoxDecoration(
                                color: SPTheme.danger.withOpacity(0.15),
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(color: SPTheme.danger.withOpacity(0.3)),
                              ),
                              child: Row(
                                mainAxisAlignment: MainAxisAlignment.end,
                                children: const [
                                  Icon(Icons.delete_outline_rounded, color: SPTheme.danger),
                                  SizedBox(width: 8),
                                  Text('Delete', style: TextStyle(color: SPTheme.danger, fontWeight: FontWeight.w600)),
                                ],
                              ),
                            ),
                            confirmDismiss: (direction) async {
                              return await showDialog<bool>(
                                context: context,
                                builder: (_) => AlertDialog(
                                  backgroundColor: SPTheme.surface(context),
                                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                                  title: Text('Delete Entry?', style: SPTheme.headline(context, 16)),
                                  content: Text('Remove this income entry permanently?',
                                    style: SPTheme.body(context, 14)),
                                  actions: [
                                    TextButton(
                                      onPressed: () => Navigator.pop(context, false),
                                      child: Text('Cancel', style: TextStyle(color: SPTheme.textSecondary(context)))),
                                    TextButton(
                                      onPressed: () => Navigator.pop(context, true),
                                      child: Text('Delete', style: TextStyle(color: SPTheme.danger))),
                                  ],
                                ),
                              );
                            },
                            onDismissed: (_) => _deleteEntry(entry['id'] as int),
                            child: Container(
                              margin: EdgeInsets.only(bottom: 8),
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
                                    color: SPTheme.accent.withOpacity(0.1),
                                    borderRadius: BorderRadius.circular(10)),
                                  child: Icon(Icons.arrow_downward_rounded, size: 16, color: SPTheme.accent),
                                ),
                                const SizedBox(width: 12),
                                Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                                  Text(entry['source']?.toString().isNotEmpty == true
                                    ? entry['source'].toString()
                                    : 'Income',
                                    style: SPTheme.label(context, 14)),
                                  if (dt != null)
                                    Text(DateFormat('MMM d, yyyy').format(dt), style: SPTheme.body(context, 12)),
                                ])),
                                Text(hideIncome ? '••••' : _fmt.format(amount),
                                  style: SPTheme.label(context, 15, color: SPTheme.accent)),
                              ]),
                            ),
                          );
                        }),
                      ],
                    ]),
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

class _SummaryCard extends StatelessWidget {
  final String label, value;
  final IconData icon;
  final bool highlight;
  const _SummaryCard(this.label, this.value, this.icon, {this.highlight = false});

  @override
  Widget build(BuildContext context) => Container(
    padding: EdgeInsets.all(12),
    decoration: BoxDecoration(
      color: SPTheme.surface(context),
      borderRadius: BorderRadius.circular(14),
      border: Border.all(color: highlight ? SPTheme.accent.withOpacity(0.2) : Colors.white.withOpacity(0.04)),
    ),
    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Icon(icon, size: 15, color: highlight ? SPTheme.accent : SPTheme.textSecondary(context)),
      const SizedBox(height: 8),
      Text(value, style: TextStyle(fontSize: 14, fontWeight: FontWeight.w800,
        color: highlight ? SPTheme.accent : SPTheme.textPrimary(context))),
      const SizedBox(height: 2),
      Text(label, style: SPTheme.body(context, 11)),
    ]),
  );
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
