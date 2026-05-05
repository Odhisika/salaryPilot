import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../theme.dart';
import '../providers/app_providers.dart';
import 'auth_screen.dart';
import 'settings_screen.dart';

class _PinVerifyDialog extends StatefulWidget {
  final Function(String) onVerify;
  final VoidCallback? onCancel;
  final bool isSetup;
  const _PinVerifyDialog({required this.onVerify, this.onCancel, this.isSetup = false});

  @override
  State<_PinVerifyDialog> createState() => _PinVerifyDialogState();
}

class _PinVerifyDialogState extends State<_PinVerifyDialog> {
  final _pinCtrl = TextEditingController();
  final _confirmCtrl = TextEditingController();
  String? _error;

  @override
  void dispose() {
    _pinCtrl.dispose();
    _confirmCtrl.dispose();
    super.dispose();
  }

  void _submit() {
    if (widget.isSetup) {
      if (_pinCtrl.text.length != 6) {
        setState(() => _error = 'PIN must be 6 digits');
        return;
      }
      if (_pinCtrl.text != _confirmCtrl.text) {
        setState(() => _error = 'PINs do not match');
        return;
      }
      widget.onVerify(_pinCtrl.text);
    } else {
      if (_pinCtrl.text.length != 6) {
        setState(() => _error = 'Enter 6-digit PIN');
        return;
      }
      widget.onVerify(_pinCtrl.text);
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      backgroundColor: SPTheme.surface(context),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      title: Text(widget.isSetup ? 'Set Up PIN' : 'Enter PIN', style: SPTheme.headline(context, 17)),
      content: Column(mainAxisSize: MainAxisSize.min, children: [
        if (widget.isSetup) ...[
          TextField(
            controller: _pinCtrl,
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
            controller: _confirmCtrl,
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
        ] else ...[
          TextField(
            controller: _pinCtrl,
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
        ],
        if (_error != null) ...[
          const SizedBox(height: 12),
          Text(_error!, style: TextStyle(color: SPTheme.danger, fontSize: 12)),
        ],
      ]),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text('Cancel', style: TextStyle(color: SPTheme.textSecondary(context)))),
        ElevatedButton(
          onPressed: _submit,
          style: ElevatedButton.styleFrom(
            backgroundColor: SPTheme.accent,
            foregroundColor: Colors.black,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
          ),
          child: Text(widget.isSetup ? 'Set PIN' : 'Verify', style: const TextStyle(fontWeight: FontWeight.w700)),
        ),
      ],
    );
  }
}

class ProfileScreen extends ConsumerStatefulWidget {
  const ProfileScreen({super.key});
  @override
  ConsumerState<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends ConsumerState<ProfileScreen> {
  bool _editingIncome = false;
  final _incomeCtrl = TextEditingController();
  final _rentCtrl   = TextEditingController();
  bool _saving      = false;

  @override
  void dispose() {
    _incomeCtrl.dispose();
    _rentCtrl.dispose();
    super.dispose();
  }

  void _startEdit(Map<String, dynamic> profile) {
    final income = double.tryParse(profile['monthly_income'].toString()) ?? 0;
    final rent   = profile['rent_override'];
    _incomeCtrl.text = income > 0 ? income.toStringAsFixed(2) : '';
    _rentCtrl.text   = rent != null ? rent.toString() : '';
    setState(() => _editingIncome = true);
  }

  Future<void> _saveIncome(String symbol) async {
    final income = double.tryParse(_incomeCtrl.text.replaceAll(',', ''));
    if (income == null || income <= 0) return;
    setState(() => _saving = true);
    try {
      final api = ref.read(apiServiceProvider);
      final data = <String, dynamic>{'monthly_income': income};
      final rent = _rentCtrl.text.isNotEmpty
        ? double.tryParse(_rentCtrl.text.replaceAll(',', ''))
        : null;
      if (rent != null) data['rent_override'] = rent;
      await api.updateProfile(data);
      await api.calculateBudget();
      ref.refresh(profileProvider);
      ref.refresh(budgetProvider);
      ref.refresh(dashboardProvider);
      setState(() => _editingIncome = false);
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Row(children: [
          Icon(Icons.check_circle_outline, size: 16, color: SPTheme.accent),
          const SizedBox(width: 8),
          Text('Income updated'),
        ]),
      ));
    } catch (_) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text('Failed to update'), backgroundColor: SPTheme.danger));
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _logout() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        backgroundColor: SPTheme.surface(context),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Text('Sign out', style: SPTheme.headline(context, 18)),
        content: Text('Are you sure you want to sign out?', style: SPTheme.body(context, 14)),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text('Cancel', style: TextStyle(color: SPTheme.textSecondary(context)))),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text('Sign out', style: TextStyle(color: SPTheme.danger))),
        ],
      ),
    );
    if (confirmed == true && mounted) {
      await ref.read(apiServiceProvider).logout();
      Navigator.of(context).pushAndRemoveUntil(
        MaterialPageRoute(builder: (_) => const AuthScreen()), (_) => false);
    }
  }

  Future<void> _handleHideBalanceToggle(BuildContext context, WidgetRef ref) async {
    final settings = ref.read(settingsProvider);
    final notifier = ref.read(settingsProvider.notifier);

    if (!settings.hasPin && !settings.biometricEnabled) {
      final setup = await showDialog<bool>(
        context: context,
        builder: (_) => AlertDialog(
          backgroundColor: SPTheme.surface(context),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          title: Text('Set Up PIN', style: SPTheme.headline(context, 17)),
          content: Text('To hide your balance, you need to set up a 6-digit PIN first.',
            style: SPTheme.body(context, 14)),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: Text('Cancel', style: TextStyle(color: SPTheme.textSecondary(context)))),
            ElevatedButton(
              onPressed: () => Navigator.pop(context, true),
              style: ElevatedButton.styleFrom(
                backgroundColor: SPTheme.accent,
                foregroundColor: Colors.black,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
              ),
              child: const Text('Set PIN', style: TextStyle(fontWeight: FontWeight.w700)),
            ),
          ],
        ),
      );
      if (setup == true) {
        if (!context.mounted) return;
        final pin = await showDialog<String>(
          context: context,
          barrierDismissible: false,
          builder: (_) => _PinVerifyDialog(
            isSetup: true,
            onVerify: (pin) => Navigator.pop(context, pin),
          ),
        );
        if (pin != null && pin.length == 6) {
          await notifier.setPin(pin);
          if (context.mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(content: Text('PIN set. You can now toggle balance visibility.')));
          }
        }
      }
      return;
    }

    if (settings.biometricEnabled) {
      final bioAuth = await notifier.authenticateWithBiometrics();
      if (bioAuth) {
        notifier.toggle('hide_balances');
        return;
      }
    }

    if (!context.mounted) return;
    final verified = await showDialog<String>(
      context: context,
      barrierDismissible: false,
      builder: (_) => _PinVerifyDialog(
        isSetup: false,
        onVerify: (pin) => Navigator.pop(context, pin),
      ),
    );
    if (verified != null) {
      final success = await notifier.verifyPin(verified);
      if (success) {
        notifier.toggle('hide_balances');
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text(settings.hideBalances ? 'Balance shown' : 'Balance hidden')));
        }
      } else {
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Incorrect PIN'), backgroundColor: SPTheme.danger));
        }
      }
    }
  }

  String _symbolFor(String code) {
    const map = {
      'GHS': '₵', 'NGN': '₦', 'KES': 'KSh ', 'UGX': 'USh ',
      'TZS': 'TSh ', 'ZAR': 'R', 'ETB': 'Br ', 'XOF': 'CFA ', 'USD': '\$',
    };
    return map[code] ?? code;
  }

  @override
  Widget build(BuildContext context) {
    final profileAsync = ref.watch(profileProvider);
    final budgetAsync  = ref.watch(budgetProvider);
    final settings     = ref.watch(settingsProvider);
    final fmt          = NumberFormat('#,##0.00');

    return SafeArea(
      child: profileAsync.when(
        loading: () => const Center(child: CircularProgressIndicator(color: SPTheme.accent)),
        error:   (_, __) => Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text('Could not load profile', style: SPTheme.body(context, 14)),
              const SizedBox(height: 16),
              TextButton(
                onPressed: () => ref.refresh(profileProvider),
                child: Text('Retry', style: TextStyle(color: SPTheme.accent))),
            ],
          ),
        ),
        data: (profile) {
          final income      = double.tryParse(profile['monthly_income'].toString()) ?? 0;
          final userType    = profile['user_type_display'] ?? '';
          final currency    = profile['currency'] ?? 'GHS';
          final incomeType  = profile['income_type'] ?? 'salary';
          final symbol      = _symbolFor(currency);
          final hideBalances = settings.hideBalances;

          return SingleChildScrollView(
            padding: EdgeInsets.fromLTRB(24, 20, 24, 32),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [

                // ── Header with Settings gear ─────────────────────────────
                Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text('Profile', style: SPTheme.display(context, 26)),
                      Text('Your account & finances', style: SPTheme.body(context, 13)),
                    ]),
                    const Spacer(),
                    GestureDetector(
                      onTap: () => Navigator.push(
                        context,
                        MaterialPageRoute(builder: (_) => const SettingsScreen())),
                      child: Container(
                        width: 42, height: 42,
                        decoration: BoxDecoration(
                          color: SPTheme.surface(context),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: SPTheme.divider(context)),
                        ),
                        child: Icon(Icons.settings_outlined,
                          size: 20, color: SPTheme.textSecondary(context)),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 24),

                // ── Active settings badges ───────────────────────────────
                _ActiveBadges(settings: settings),
                const SizedBox(height: 20),

                // ── Income card ──────────────────────────────────────────
                Container(
                  padding: EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    color: SPTheme.surface(context),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: SPTheme.divider(context)),
                  ),
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Row(children: [
                      Text('MONTHLY INCOME', style: SPTheme.caps(context, 10)),
                      const Spacer(),
                      if (!_editingIncome)
                        GestureDetector(
                          onTap: () => _startEdit(profile),
                          child: Row(children: [
                            Icon(Icons.edit_outlined, size: 13, color: SPTheme.accent),
                            const SizedBox(width: 4),
                            Text('Edit', style: SPTheme.label(context, 12, color: SPTheme.accent)),
                          ]),
                        ),
                    ]),
                    const SizedBox(height: 12),

                    if (!_editingIncome) ...[
                      // User type & currency pill
                      Row(children: [
                        _Pill(userType, const Color(0xFF6366F1)),
                        const SizedBox(width: 6),
                        _Pill(currency, const Color(0xFF60A5FA)),
                        const SizedBox(width: 6),
                        _Pill(incomeType.replaceAll('_', ' '), SPTheme.accent),
                      ]),
                      const SizedBox(height: 14),
                      // Income amount — blurred if hide_balances on
                      AnimatedSwitcher(
                        duration: const Duration(milliseconds: 200),
                        child: hideBalances
                          ? Container(
                              key: const ValueKey('hidden'),
                              width: 180, height: 40,
                              decoration: BoxDecoration(
                                color: SPTheme.surfaceHigh(context),
                                borderRadius: BorderRadius.circular(8)),
                            )
                          : Text(
                              key: const ValueKey('visible'),
                              '$symbol${fmt.format(income)}',
                              style: SPTheme.display(context, 30)),
                      ),
                      const SizedBox(height: 4),
                      Text('per month', style: SPTheme.body(context, 13)),
                    ] else ...[
                      // Edit form
                      TextField(
                        controller: _incomeCtrl,
                        autofocus: true,
                        keyboardType: const TextInputType.numberWithOptions(decimal: true),
                        inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'[\d,.]'))],
                        style: SPTheme.display(context, 26),
                        decoration: InputDecoration(
                          prefixText: '$symbol  ',
                          prefixStyle: TextStyle(
                            fontSize: 26, fontWeight: FontWeight.w800, color: SPTheme.accent),
                          hintText: '0.00',
                          hintStyle: TextStyle(
                            fontSize: 26, fontWeight: FontWeight.w800,
                            color: SPTheme.textTertiary(context)),
                          filled: true, fillColor: SPTheme.surfaceMid(context),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
                          focusedBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                            borderSide: BorderSide(color: SPTheme.accent, width: 1.5)),
                          contentPadding: EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                        ),
                      ),
                      const SizedBox(height: 10),
                      TextField(
                        controller: _rentCtrl,
                        keyboardType: const TextInputType.numberWithOptions(decimal: true),
                        inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'[\d,.]'))],
                        style: SPTheme.label(context, 15),
                        decoration: InputDecoration(
                          labelText: 'Custom rent (optional)',
                          labelStyle: SPTheme.body(context, 13),
                          prefixText: '$symbol  ',
                          filled: true, fillColor: SPTheme.surfaceMid(context),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
                          focusedBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                            borderSide: BorderSide(color: SPTheme.accent, width: 1.5)),
                          contentPadding: EdgeInsets.symmetric(horizontal: 14, vertical: 14),
                        ),
                      ),
                      const SizedBox(height: 14),
                      Row(children: [
                        Expanded(child: SPButton(
                          label: 'Cancel', outlined: true, height: 44,
                          onPressed: () => setState(() => _editingIncome = false))),
                        const SizedBox(width: 10),
                        Expanded(child: SPButton(
                          label: 'Save', height: 44,
                          onPressed: () => _saveIncome(symbol), loading: _saving)),
                      ]),
                    ],
                  ]),
                ),

                const SizedBox(height: 16),

                // ── Budget breakdown ─────────────────────────────────────
                budgetAsync.when(
                  loading: () => _SkeletonCard(height: 130),
                  error:   (_, __) => const SizedBox.shrink(),
                  data: (budget) => Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('CURRENT BREAKDOWN', style: SPTheme.caps(context, 10)),
                      const SizedBox(height: 12),
                      Row(children: [
                        Expanded(child: _StatTile(
                          icon: Icons.home_outlined, label: 'Rent',
                          value: hideBalances ? '••••' : '$symbol${fmt.format(double.tryParse(budget['rent'].toString()) ?? 0)}',
                          pct: budget['rent_pct'])),
                        const SizedBox(width: 10),
                        Expanded(child: _StatTile(
                          icon: Icons.restaurant_outlined, label: 'Food',
                          value: hideBalances ? '••••' : '$symbol${fmt.format(double.tryParse(budget['food'].toString()) ?? 0)}',
                          pct: budget['food_pct'])),
                      ]),
                      const SizedBox(height: 10),
                      Row(children: [
                        Expanded(child: _StatTile(
                          icon: Icons.savings_outlined, label: 'Savings',
                          value: hideBalances ? '••••' : '$symbol${fmt.format(double.tryParse(budget['savings'].toString()) ?? 0)}',
                          pct: budget['savings_pct'], highlight: true)),
                        const SizedBox(width: 10),
                        Expanded(child: _StatTile(
                          icon: Icons.trending_up_rounded, label: 'Invest',
                          value: hideBalances ? '••••' : '$symbol${fmt.format(double.tryParse(budget['investment'].toString()) ?? 0)}',
                          pct: budget['investment_pct'])),
                      ]),
                    ],
                  ),
                ),

                const SizedBox(height: 24),

                // ── Quick settings shortcuts ─────────────────────────────
                Text('QUICK SETTINGS', style: SPTheme.caps(context, 10)),
                const SizedBox(height: 12),
                _QuickSettingRow(
                  icon: settings.hideBalances
                    ? Icons.visibility_off_outlined
                    : Icons.visibility_outlined,
                  label: settings.hideBalances ? 'Balances hidden' : 'Balances visible',
                  trailing: Switch(
                    value: settings.hideBalances,
                    onChanged: (_) => _handleHideBalanceToggle(context, ref),
                    activeColor: SPTheme.accent,
                    activeTrackColor: SPTheme.accent.withOpacity(0.3),
                    inactiveThumbColor: SPTheme.textTertiary(context),
                    inactiveTrackColor: SPTheme.surfaceMid(context),
                    materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  ),
                ),
                const SizedBox(height: 8),
                _QuickSettingRow(
                  icon: Icons.fingerprint_rounded,
                  label: settings.biometricEnabled ? 'Biometric lock on' : 'Biometric lock off',
                  trailing: Switch(
                    value: settings.biometricEnabled,
                    onChanged: (_) => ref.read(settingsProvider.notifier).toggle('biometric_enabled'),
                    activeColor: SPTheme.accent,
                    activeTrackColor: SPTheme.accent.withOpacity(0.3),
                    inactiveThumbColor: SPTheme.textTertiary(context),
                    inactiveTrackColor: SPTheme.surfaceMid(context),
                    materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  ),
                ),
                const SizedBox(height: 8),
                GestureDetector(
                  onTap: () => Navigator.push(
                    context, MaterialPageRoute(builder: (_) => const SettingsScreen())),
                  child: Container(
                    padding: EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                    decoration: BoxDecoration(
                      color: SPTheme.surface(context),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: SPTheme.divider(context)),
                    ),
                    child: Row(children: [
                      Icon(Icons.settings_outlined, size: 17, color: SPTheme.textSecondary(context)),
                      const SizedBox(width: 12),
                      Text('All Settings', style: SPTheme.label(context, 14)),
                      const Spacer(),
                      Icon(Icons.chevron_right_rounded, size: 16, color: SPTheme.textTertiary(context)),
                    ]),
                  ),
                ),

                const SizedBox(height: 24),

                // ── Sign out ─────────────────────────────────────────────
                GestureDetector(
                  onTap: _logout,
                  child: Container(
                    width: double.infinity,
                    padding: EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: SPTheme.surface(context),
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: SPTheme.danger.withOpacity(0.2)),
                    ),
                    child: Row(children: [
                      Icon(Icons.logout_rounded, size: 17, color: SPTheme.danger),
                      const SizedBox(width: 12),
                      Text('Sign out', style: SPTheme.label(context, 14, color: SPTheme.danger)),
                      const Spacer(),
                      Icon(Icons.chevron_right_rounded, size: 16, color: SPTheme.danger),
                    ]),
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}

// ─── Active Settings Badges ───────────────────────────────────────────────────

class _ActiveBadges extends StatelessWidget {
  final AppSettings settings;
  const _ActiveBadges({required this.settings});

  @override
  Widget build(BuildContext context) {
    final badges = <_Badge>[];
    if (settings.biometricEnabled)
      badges.add(_Badge(Icons.fingerprint_rounded, 'Biometric', const Color(0xFF00D46A)));
    if (settings.hideBalances)
      badges.add(_Badge(Icons.visibility_off_outlined, 'Hidden', const Color(0xFFF59E0B)));
    if (settings.notifyBudgetAlerts)
      badges.add(_Badge(Icons.notifications_outlined, 'Alerts on', const Color(0xFF60A5FA)));
    badges.add(_Badge(Icons.language_rounded, settings.currency, const Color(0xFF6366F1)));

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(children: badges.map((b) => Container(
        margin: EdgeInsets.only(right: 8),
        padding: EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(
          color: b.color.withOpacity(0.1),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: b.color.withOpacity(0.25)),
        ),
        child: Row(children: [
          Icon(b.icon, size: 12, color: b.color),
          const SizedBox(width: 5),
          Text(b.label, style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: b.color)),
        ]),
      )).toList()),
    );
  }
}

class _Badge {
  final IconData icon;
  final String label;
  final Color color;
  const _Badge(this.icon, this.label, this.color);
}

// ─── Shared Sub-widgets ───────────────────────────────────────────────────────

class _Pill extends StatelessWidget {
  final String text;
  final Color color;
  const _Pill(this.text, this.color);
  @override
  Widget build(BuildContext context) => Container(
    padding: EdgeInsets.symmetric(horizontal: 8, vertical: 3),
    decoration: BoxDecoration(
      color: color.withOpacity(0.1),
      borderRadius: BorderRadius.circular(20),
      border: Border.all(color: color.withOpacity(0.25)),
    ),
    child: Text(text, style: TextStyle(fontSize: 10, fontWeight: FontWeight.w700, color: color)),
  );
}

class _StatTile extends StatelessWidget {
  final IconData icon;
  final String label, value;
  final dynamic pct;
  final bool highlight;
  const _StatTile({required this.icon, required this.label,
    required this.value, required this.pct, this.highlight = false});
  @override
  Widget build(BuildContext context) => Container(
    padding: EdgeInsets.all(14),
    decoration: BoxDecoration(
      color: SPTheme.surface(context),
      borderRadius: BorderRadius.circular(14),
      border: Border.all(color: highlight
        ? SPTheme.accent.withOpacity(0.2) : Colors.white.withOpacity(0.04))),
    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Row(children: [
        Icon(icon, size: 14, color: highlight ? SPTheme.accent : SPTheme.textSecondary(context)),
        const SizedBox(width: 6),
        Text(label, style: SPTheme.body(context, 12)),
        const Spacer(),
        Text('${double.tryParse(pct?.toString() ?? '0')?.toStringAsFixed(0)}%',
          style: SPTheme.body(context, 11)),
      ]),
      const SizedBox(height: 8),
      Text(value, style: SPTheme.label(context, 15,
        color: highlight ? SPTheme.accent : SPTheme.textPrimary(context))),
    ]),
  );
}

class _QuickSettingRow extends StatelessWidget {
  final IconData icon;
  final String label;
  final Widget trailing;
  const _QuickSettingRow({required this.icon, required this.label, required this.trailing});
  @override
  Widget build(BuildContext context) => Container(
    padding: EdgeInsets.symmetric(horizontal: 16, vertical: 10),
    decoration: BoxDecoration(
      color: SPTheme.surface(context),
      borderRadius: BorderRadius.circular(12),
      border: Border.all(color: SPTheme.divider(context)),
    ),
    child: Row(children: [
      Icon(icon, size: 17, color: SPTheme.textSecondary(context)),
      const SizedBox(width: 12),
      Expanded(child: Text(label, style: SPTheme.label(context, 14))),
      trailing,
    ]),
  );
}

class _SkeletonCard extends StatelessWidget {
  final double height;
  const _SkeletonCard({this.height = 160});
  @override
  Widget build(BuildContext context) => Container(
    height: height,
    decoration: BoxDecoration(
      color: SPTheme.surface(context), borderRadius: BorderRadius.circular(16)));
}
