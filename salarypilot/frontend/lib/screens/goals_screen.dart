import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../theme.dart';
import '../providers/app_providers.dart';
import 'settings_screen.dart';

class GoalsScreen extends ConsumerStatefulWidget {
  const GoalsScreen({super.key});

  @override
  ConsumerState<GoalsScreen> createState() => _GoalsScreenState();
}

class _GoalsScreenState extends ConsumerState<GoalsScreen> {
  bool _showAdd = false;
  final _nameCtrl = TextEditingController();
  final _targetCtrl = TextEditingController();
  bool _saving = false;

  @override
  void dispose() {
    _nameCtrl.dispose();
    _targetCtrl.dispose();
    super.dispose();
  }

  Future<void> _create(String currencySymbol) async {
    final name = _nameCtrl.text.trim();
    final target = double.tryParse(_targetCtrl.text.replaceAll(',', ''));
    if (name.isEmpty || target == null || target <= 0) return;

    setState(() => _saving = true);
    try {
      await ref.read(apiServiceProvider).createGoal({'name': name, 'target_amount': target});
      ref.refresh(goalsProvider);
      ref.refresh(dashboardProvider);
      _nameCtrl.clear();
      _targetCtrl.clear();
      setState(() => _showAdd = false);
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text('Failed to create goal'),
          backgroundColor: SPTheme.danger));
      }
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
          content: const Text('To hide your goals, you need to set up a 6-digit PIN first.'),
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
              const SnackBar(content: Text('PIN set. You can now toggle goal visibility.')));
          }
        }
      }
      return;
    }

    if (settings.biometricEnabled) {
      final bioAuth = await notifier.authenticateWithBiometrics();
      if (bioAuth) {
        notifier.toggle('hide_goals');
        return;
      }
    }

    if (!mounted) return;
    final verified = await _showPinVerifyDialog();
    if (verified != null) {
      final success = await notifier.verifyPin(verified);
      if (success) {
        notifier.toggle('hide_goals');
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

  void _showUpdateSheet(Map<String, dynamic> goal, String currencySymbol) {
    final fmt = NumberFormat('#,##0.00');
    final current = double.tryParse(goal['saved_amount'].toString()) ?? 0;
    final target = double.tryParse(goal['target_amount'].toString()) ?? 0;
    final ctrl = TextEditingController(text: current > 0 ? fmt.format(current) : '');
    final isCompleted = (goal['progress_pct'] ?? 0) >= 100;

    showModalBottomSheet(
      context: context,
      backgroundColor: SPTheme.surface(context),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      isScrollControlled: true,
      builder: (_) => Padding(
        padding: EdgeInsets.only(
          left: 24, right: 24, top: 24,
          bottom: MediaQuery.of(context).viewInsets.bottom + 32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(child: Container(
              width: 36, height: 4,
              decoration: BoxDecoration(
                color: Colors.white12,
                borderRadius: BorderRadius.circular(2)))),
            const SizedBox(height: 20),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text('Update Progress', style: SPTheme.headline(context, 18)),
                if (!isCompleted)
                  IconButton(
                    onPressed: () => _confirmDelete(goal),
                    icon: Icon(Icons.delete_outline_rounded,
                      color: SPTheme.danger, size: 20),
                  ),
              ],
            ),
            const SizedBox(height: 4),
            Text(goal['name'] ?? '', style: SPTheme.body(context, 14)),
            const SizedBox(height: 12),
            // Progress preview
            Container(
              padding: EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: SPTheme.surfaceMid(context),
                borderRadius: BorderRadius.circular(12)),
              child: Column(children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text('Target: $currencySymbol${fmt.format(target)}',
                      style: SPTheme.body(context, 12)),
                    Text('${goal['progress_pct']?.toStringAsFixed(0) ?? '0'}%',
                      style: SPTheme.label(context, 12, color: SPTheme.accent)),
                  ],
                ),
                const SizedBox(height: 8),
                ClipRRect(
                  borderRadius: BorderRadius.circular(4),
                  child: LinearProgressIndicator(
                    value: ((goal['progress_pct'] ?? 0) / 100).clamp(0.0, 1.0),
                    minHeight: 6,
                    backgroundColor: SPTheme.divider(context),
                    valueColor: AlwaysStoppedAnimation<Color>(
                      isCompleted ? SPTheme.accent : Color(0xFF60A5FA)),
                  ),
                ),
              ]),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: ctrl,
              autofocus: true,
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'[\d,.]'))],
              style: TextStyle(
                fontSize: 28, fontWeight: FontWeight.w700,
                color: SPTheme.textPrimary(context)),
              decoration: InputDecoration(
                prefixText: '$currencySymbol  ',
                prefixStyle: TextStyle(
                  fontSize: 28, fontWeight: FontWeight.w700, color: SPTheme.accent),
                hintText: '0.00',
                hintStyle: TextStyle(fontSize: 28, color: SPTheme.textTertiary(context)),
                filled: true,
                fillColor: SPTheme.surfaceMid(context),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide.none),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide(color: SPTheme.accent, width: 1.5)),
                contentPadding: EdgeInsets.symmetric(
                  horizontal: 16, vertical: 16),
              ),
            ),
            const SizedBox(height: 16),
            SPButton(
              label: 'Save Progress',
              height: 48,
              onPressed: () async {
                final saved = double.tryParse(ctrl.text.replaceAll(',', ''));
                if (saved == null) return;
                try {
                  await ref.read(apiServiceProvider).updateGoal(
                    goal['id'], {'saved_amount': saved});
                  ref.refresh(goalsProvider);
                  ref.refresh(dashboardProvider);
                  Navigator.pop(context);
                } catch (_) {
                  if (mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
                      content: Text('Failed to update'),
                      backgroundColor: SPTheme.danger));
                  }
                }
              },
            ),
          ],
        ),
      ),
    );
  }

  void _showAddSheet(String currencySymbol) {
    _nameCtrl.clear();
    _targetCtrl.clear();
    showModalBottomSheet(
      context: context,
      backgroundColor: SPTheme.surface(context),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      isScrollControlled: true,
      builder: (_) => Padding(
        padding: EdgeInsets.only(
          left: 24, right: 24, top: 24,
          bottom: MediaQuery.of(context).viewInsets.bottom + 32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(child: Container(
              width: 36, height: 4,
              decoration: BoxDecoration(
                color: Colors.white12,
                borderRadius: BorderRadius.circular(2)))),
            const SizedBox(height: 20),
            Text('New Goal', style: SPTheme.headline(context, 18)),
            const SizedBox(height: 16),
            TextField(
              controller: _nameCtrl,
              autofocus: true,
              style: SPTheme.label(context, 15),
              decoration: InputDecoration(
                labelText: 'Goal name',
                labelStyle: SPTheme.body(context, 13),
                hintText: 'e.g. New Laptop',
                filled: true, fillColor: SPTheme.surfaceMid(context),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide(color: SPTheme.accent, width: 1.5)),
                contentPadding: EdgeInsets.symmetric(horizontal: 14, vertical: 14),
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _targetCtrl,
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'[\d,.]'))],
              style: TextStyle(
                fontSize: 28, fontWeight: FontWeight.w700,
                color: SPTheme.textPrimary(context)),
              decoration: InputDecoration(
                labelText: 'Target amount ($currencySymbol)',
                labelStyle: SPTheme.body(context, 13),
                prefixText: '$currencySymbol  ',
                prefixStyle: TextStyle(
                  fontSize: 28, fontWeight: FontWeight.w700, color: SPTheme.accent),
                hintText: '0.00',
                hintStyle: TextStyle(fontSize: 28, color: SPTheme.textTertiary(context)),
                filled: true,
                fillColor: SPTheme.surfaceMid(context),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide(color: SPTheme.accent, width: 1.5)),
                contentPadding: EdgeInsets.symmetric(horizontal: 16, vertical: 16),
              ),
            ),
            const SizedBox(height: 20),
            SPButton(
              label: 'Create Goal',
              height: 48,
              loading: _saving,
              onPressed: () => _create(currencySymbol),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _confirmDelete(Map<String, dynamic> goal) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        backgroundColor: SPTheme.surface(context),
        title: Text('Delete Goal', style: SPTheme.headline(context, 18)),
        content: Text('Remove "${goal['name']}" permanently?',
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
    if (confirmed == true) {
      try {
        await ref.read(apiServiceProvider).deleteGoal(goal['id']);
        ref.refresh(goalsProvider);
        ref.refresh(dashboardProvider);
        if (mounted) Navigator.pop(context);
      } catch (_) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(SnackBar(
            content: Text('Failed to delete'),
            backgroundColor: SPTheme.danger));
        }
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final goalsAsync = ref.watch(goalsProvider);
    final dashboardAsync = ref.watch(dashboardProvider);
    final settings = ref.watch(settingsProvider);
    final fmt = NumberFormat('#,##0.00');

    return Scaffold(
      backgroundColor: SPTheme.bg(context),
      appBar: AppBar(
        backgroundColor: SPTheme.bg(context),
        elevation: 0,
        iconTheme: IconThemeData(color: Colors.white),
        title: Text('Goals', style: SPTheme.headline(context, 18)),
        actions: [
          IconButton(
            onPressed: () => _handleHideToggle(context, ref),
            icon: Icon(
              settings.hideGoals ? Icons.visibility_off : Icons.visibility,
              size: 20,
            ),
            tooltip: settings.hideGoals ? 'Show goals' : 'Hide goals',
          ),
          IconButton(
            onPressed: () {
              final currencySymbol = dashboardAsync.maybeWhen(
                data: (data) => data['currency_symbol'] ?? '₵',
                orElse: () => '₵',
              );
              _showAddSheet(currencySymbol);
            },
            icon: Icon(Icons.add_rounded, size: 24),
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
              Text('Could not load data', style: SPTheme.body(context, 14)),
              TextButton(
                onPressed: () => ref.refresh(dashboardProvider),
                child: Text('Retry', style: TextStyle(color: SPTheme.accent))),
            ],
          )),
          data: (dashboard) {
            final currencySymbol = dashboard['currency_symbol'] ?? '₵';
            return goalsAsync.when(
              loading: () => const Center(child: CircularProgressIndicator(color: SPTheme.accent)),
              error: (_, __) => Center(child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.error_outline, size: 40, color: SPTheme.textTertiary(context)),
                  const SizedBox(height: 12),
                  Text('Could not load goals', style: SPTheme.body(context, 14)),
                  TextButton(
                    onPressed: () => ref.refresh(goalsProvider),
                    child: Text('Retry', style: TextStyle(color: SPTheme.accent))),
                ],
              )),
              data: (goals) {
                if (goals.isEmpty) {
                  return Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.flag_outlined, size: 48, color: SPTheme.textTertiary(context)),
                        const SizedBox(height: 16),
                        Text('No goals yet', style: SPTheme.headline(context, 18)),
                        const SizedBox(height: 8),
                        Text('Tap + to add your first savings goal',
                          style: SPTheme.body(context, 14)),
                      ],
                    ),
                  );
                }
                return RefreshIndicator(
                  color: SPTheme.accent,
                  backgroundColor: SPTheme.surface(context),
                  onRefresh: () async {
                    ref.refresh(goalsProvider);
                    ref.refresh(dashboardProvider);
                  },
                  child: ListView.builder(
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: EdgeInsets.fromLTRB(24, 16, 24, 24),
                    itemCount: goals.length,
                    itemBuilder: (_, i) {
                      final goal = goals[i] as Map<String, dynamic>;
                      final saved = double.tryParse(goal['saved_amount'].toString()) ?? 0;
                      final target = double.tryParse(goal['target_amount'].toString()) ?? 0;
                      final pct = (goal['progress_pct'] ?? 0).clamp(0, 100);
                      final done = pct >= 100;

                      return Container(
                        margin: EdgeInsets.only(bottom: 12),
                        padding: EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: SPTheme.surface(context),
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(color: Colors.white.withOpacity(0.04)),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Expanded(
                                  child: Text(goal['name'] ?? '',
                                    style: SPTheme.label(context, 15)),
                                ),
                                IconButton(
                                  onPressed: () => _showUpdateSheet(goal, currencySymbol),
                                  icon: Icon(Icons.edit_outlined,
                                    size: 16, color: SPTheme.textTertiary(context)),
                                  padding: EdgeInsets.zero,
                                  constraints: BoxConstraints(),
                                ),
                              ],
                            ),
                            const SizedBox(height: 8),
                            ClipRRect(
                              borderRadius: BorderRadius.circular(4),
                              child: LinearProgressIndicator(
                                value: (pct / 100).clamp(0.0, 1.0),
                                minHeight: 6,
                                backgroundColor: SPTheme.divider(context),
                                valueColor: AlwaysStoppedAnimation<Color>(
                                  done ? SPTheme.accent : Color(0xFF60A5FA)),
                              ),
                            ),
                            const SizedBox(height: 10),
                            if (settings.hideGoals)
                              Text('•••••• / ••••••', style: SPTheme.body(context, 12))
                            else
                              Row(
                                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                children: [
                                  Text('$currencySymbol${fmt.format(saved)} saved',
                                    style: SPTheme.body(context, 12)),
                                  Text('of $currencySymbol${fmt.format(target)}',
                                    style: SPTheme.body(context, 12)),
                                ],
                              ),
                          ],
                        ),
                      );
                    },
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
