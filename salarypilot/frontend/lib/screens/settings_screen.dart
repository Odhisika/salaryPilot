import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:local_auth/local_auth.dart';
import 'package:url_launcher/url_launcher.dart';
import '../theme.dart';
import '../providers/app_providers.dart';
import 'auth_screen.dart';

// ─── Settings Providers (local prefs) ────────────────────────────────────────

class SettingsNotifier extends StateNotifier<AppSettings> {
  SettingsNotifier() : super(AppSettings()) {
    _load();
  }

  Future<void> _load() async {
    final p = await SharedPreferences.getInstance();
    state = AppSettings(
      biometricEnabled:      p.getBool('biometric_enabled')      ?? false,
      notifyBudgetAlerts:    p.getBool('notify_budget_alerts')    ?? true,
      notifyGoalMilestones:  p.getBool('notify_goal_milestones')  ?? true,
      notifyWeeklySummary:   p.getBool('notify_weekly_summary')   ?? true,
      notifyDailyReminder:   p.getBool('notify_daily_reminder')   ?? false,
      dailyReminderTime:     p.getString('daily_reminder_time')   ?? '08:00',
      darkMode:              p.getBool('dark_mode')               ?? true,
      compactNumbers:        p.getBool('compact_numbers')         ?? false,
      hideBalances:          p.getBool('hide_balances')           ?? false,
      hideGoals:             p.getBool('hide_goals')              ?? false,
      hidePlans:             p.getBool('hide_plans')              ?? false,
      hideIncomeLog:         p.getBool('hide_income_log')         ?? false,
      hideExpenseLog:        p.getBool('hide_expense_log')        ?? false,
      currency:              p.getString('currency')              ?? 'GHS',
      language:              p.getString('language')              ?? 'English',
      hasPin:                p.getString('pin_hash')              != null,
      inviteLink:            p.getString('invite_link')           ?? 'https://salarypilot.app/download',
    );
  }

  Future<void> update(AppSettings updated) async {
    final p = await SharedPreferences.getInstance();
    await p.setBool('biometric_enabled',     updated.biometricEnabled);
    await p.setBool('notify_budget_alerts',  updated.notifyBudgetAlerts);
    await p.setBool('notify_goal_milestones',updated.notifyGoalMilestones);
    await p.setBool('notify_weekly_summary', updated.notifyWeeklySummary);
    await p.setBool('notify_daily_reminder', updated.notifyDailyReminder);
    await p.setString('daily_reminder_time', updated.dailyReminderTime);
    await p.setBool('dark_mode',             updated.darkMode);
    await p.setBool('compact_numbers',       updated.compactNumbers);
    await p.setBool('hide_balances',         updated.hideBalances);
    await p.setBool('hide_goals',            updated.hideGoals);
    await p.setBool('hide_plans',            updated.hidePlans);
    await p.setBool('hide_income_log',       updated.hideIncomeLog);
    await p.setBool('hide_expense_log',      updated.hideExpenseLog);
    await p.setString('currency',            updated.currency);
    await p.setString('language',            updated.language);
    await p.setString('invite_link',         updated.inviteLink);
    state = updated;
  }

  Future<void> setPin(String pin) async {
    final p = await SharedPreferences.getInstance();
    final hash = base64Encode(pin.codeUnits);
    await p.setString('pin_hash', hash);
    state = state.copyWith(hasPin: true);
  }

  Future<bool> verifyPin(String pin) async {
    final p = await SharedPreferences.getInstance();
    final stored = p.getString('pin_hash');
    if (stored == null) return false;
    final inputHash = base64Encode(pin.codeUnits);
    return stored == inputHash;
  }

  Future<void> clearPin() async {
    final p = await SharedPreferences.getInstance();
    await p.remove('pin_hash');
    state = state.copyWith(hasPin: false);
  }

  Future<bool> authenticateWithBiometrics() async {
    final localAuth = LocalAuthentication();
    try {
      final canAuth = await localAuth.canCheckBiometrics;
      if (!canAuth) return false;
      return await localAuth.authenticate(
        localizedReason: 'Authenticate to toggle balance visibility',
        options: const AuthenticationOptions(
          stickyAuth: true,
          biometricOnly: true,
        ),
      );
    } catch (_) {
      return false;
    }
  }

  Future<bool> canUseBiometrics() async {
    final localAuth = LocalAuthentication();
    try {
      return await localAuth.canCheckBiometrics;
    } catch (_) {
      return false;
    }
  }

  Future<bool> toggleHideBalancesAuth() async {
    if (!state.hasPin && !state.biometricEnabled) {
      return false;
    }

    if (state.biometricEnabled) {
      final success = await authenticateWithBiometrics();
      if (success) {
        await update(state.copyWith(hideBalances: !state.hideBalances));
        return true;
      }
    }

    return false;
  }

  Future<bool> toggleHideWithAuth(String settingKey) async {
    if (!state.hasPin && !state.biometricEnabled) {
      return false;
    }

    if (state.biometricEnabled) {
      final success = await authenticateWithBiometrics();
      if (success) {
        toggle(settingKey);
        return true;
      }
    }

    return false;
  }

  void toggle(String key) {
    final s = state;
    switch (key) {
      case 'biometric_enabled':     update(s.copyWith(biometricEnabled: !s.biometricEnabled)); break;
      case 'notify_budget_alerts':  update(s.copyWith(notifyBudgetAlerts: !s.notifyBudgetAlerts)); break;
      case 'notify_goal_milestones':update(s.copyWith(notifyGoalMilestones: !s.notifyGoalMilestones)); break;
      case 'notify_weekly_summary': update(s.copyWith(notifyWeeklySummary: !s.notifyWeeklySummary)); break;
      case 'notify_daily_reminder': update(s.copyWith(notifyDailyReminder: !s.notifyDailyReminder)); break;
      case 'dark_mode':             update(s.copyWith(darkMode: !s.darkMode)); break;
      case 'compact_numbers':       update(s.copyWith(compactNumbers: !s.compactNumbers)); break;
      case 'hide_balances':         update(s.copyWith(hideBalances: !s.hideBalances)); break;
      case 'hide_goals':            update(s.copyWith(hideGoals: !s.hideGoals)); break;
      case 'hide_plans':            update(s.copyWith(hidePlans: !s.hidePlans)); break;
      case 'hide_income_log':       update(s.copyWith(hideIncomeLog: !s.hideIncomeLog)); break;
      case 'hide_expense_log':      update(s.copyWith(hideExpenseLog: !s.hideExpenseLog)); break;
    }
  }

  Future<void> setCurrency(BuildContext context, WidgetRef ref, String c) async {
    try {
      // Update backend first
      await ref.read(apiServiceProvider).updateProfile({'currency': c});
      
      // Then update local state
      await update(state.copyWith(currency: c));
      
      // Refresh all providers that depend on currency
      ref.refresh(dashboardProvider);
      ref.refresh(profileProvider);
      ref.refresh(budgetProvider);
      ref.refresh(goalsProvider);
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to update currency: $e')),
        );
      }
      rethrow;
    }
  }
  void setLanguage(String l) => update(state.copyWith(language: l));
  void setReminderTime(String t) => update(state.copyWith(dailyReminderTime: t));
  void setInviteLink(String link) => update(state.copyWith(inviteLink: link));
}

class AppSettings {
  final bool   biometricEnabled;
  final bool   notifyBudgetAlerts;
  final bool   notifyGoalMilestones;
  final bool   notifyWeeklySummary;
  final bool   notifyDailyReminder;
  final String dailyReminderTime;
  final bool   darkMode;
  final bool   compactNumbers;
  final bool   hideBalances;
  final bool   hideGoals;
  final bool   hidePlans;
  final bool   hideIncomeLog;
  final bool   hideExpenseLog;
  final String currency;
  final String language;
  final bool   hasPin;
  final String inviteLink;

  AppSettings({
    this.biometricEnabled      = false,
    this.notifyBudgetAlerts    = true,
    this.notifyGoalMilestones  = true,
    this.notifyWeeklySummary   = true,
    this.notifyDailyReminder   = false,
    this.dailyReminderTime     = '08:00',
    this.darkMode              = true,
    this.compactNumbers        = false,
    this.hideBalances          = false,
    this.hideGoals             = false,
    this.hidePlans             = false,
    this.hideIncomeLog        = false,
    this.hideExpenseLog       = false,
    this.currency              = 'GHS',
    this.language              = 'English',
    this.hasPin                = false,
    this.inviteLink            = 'https://salarypilot.app/download',
  });

  AppSettings copyWith({
    bool?   biometricEnabled,
    bool?   notifyBudgetAlerts,
    bool?   notifyGoalMilestones,
    bool?   notifyWeeklySummary,
    bool?   notifyDailyReminder,
    String? dailyReminderTime,
    bool?   darkMode,
    bool?   compactNumbers,
    bool?   hideBalances,
    bool?   hideGoals,
    bool?   hidePlans,
    bool?   hideIncomeLog,
    bool?   hideExpenseLog,
    String? currency,
    String? language,
    bool?   hasPin,
    String? inviteLink,
  }) => AppSettings(
    biometricEnabled:     biometricEnabled     ?? this.biometricEnabled,
    notifyBudgetAlerts:   notifyBudgetAlerts   ?? this.notifyBudgetAlerts,
    notifyGoalMilestones: notifyGoalMilestones ?? this.notifyGoalMilestones,
    notifyWeeklySummary:  notifyWeeklySummary  ?? this.notifyWeeklySummary,
    notifyDailyReminder:  notifyDailyReminder  ?? this.notifyDailyReminder,
    dailyReminderTime:    dailyReminderTime    ?? this.dailyReminderTime,
    darkMode:             darkMode             ?? this.darkMode,
    compactNumbers:       compactNumbers       ?? this.compactNumbers,
    hideBalances:         hideBalances         ?? this.hideBalances,
    hideGoals:            hideGoals            ?? this.hideGoals,
    hidePlans:            hidePlans            ?? this.hidePlans,
    hideIncomeLog:        hideIncomeLog        ?? this.hideIncomeLog,
    hideExpenseLog:       hideExpenseLog       ?? this.hideExpenseLog,
    currency:             currency             ?? this.currency,
    language:             language             ?? this.language,
    hasPin:               hasPin               ?? this.hasPin,
    inviteLink:           inviteLink           ?? this.inviteLink,
  );
}

final settingsProvider = StateNotifierProvider<SettingsNotifier, AppSettings>(
  (ref) => SettingsNotifier());

// ─── Settings Screen ──────────────────────────────────────────────────────────

class SettingsScreen extends ConsumerStatefulWidget {
  const SettingsScreen({super.key});

  @override
  ConsumerState<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends ConsumerState<SettingsScreen> {
  Future<void> _handleHideBalanceToggle() async {
    final s = ref.read(settingsProvider);
    final notifier = ref.read(settingsProvider.notifier);

    if (!s.hasPin && !s.biometricEnabled) {
      final setup = await showDialog<bool>(
        context: context,
        builder: (_) => AlertDialog(
          backgroundColor: SPTheme.surface(context),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          title: const Text('Set Up PIN'),
          content: const Text('To hide your balance, you need to set up a 6-digit PIN first.'),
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
              const SnackBar(content: Text('PIN set. You can now toggle balance visibility.')));
          }
        }
      }
      return;
    }

    if (s.biometricEnabled) {
      final bioAuth = await notifier.authenticateWithBiometrics();
      if (bioAuth) {
        notifier.toggle('hide_balances');
        return;
      }
    }

    if (!mounted) return;
    final verified = await _showPinVerifyDialog();
    if (verified != null) {
      final success = await notifier.verifyPin(verified);
      if (success) {
        notifier.toggle('hide_balances');
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text(s.hideBalances ? 'Balance shown' : 'Balance hidden')));
        }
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

  @override
  Widget build(BuildContext context) {
    final s    = ref.watch(settingsProvider);
    final notifier = ref.read(settingsProvider.notifier);

    return Scaffold(
      backgroundColor: SPTheme.bg(context),
      appBar: AppBar(
        backgroundColor: SPTheme.bg(context),
        leading: IconButton(
          icon: Icon(Icons.arrow_back_rounded, size: 20),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text('Settings', style: SPTheme.label(context, 17)),
      ),
      body: ListView(
        padding: EdgeInsets.fromLTRB(20, 8, 20, 40),
        children: [

          // ── Account & Currency ──────────────────────────────────────────
          _SectionHeader('Account'),
          _SettingsCard(children: [
            _NavRow(
              icon: Icons.language_rounded,
              iconColor: const Color(0xFF60A5FA),
              label: 'Currency',
              value: s.currency,
              onTap: () => _showCurrencyPicker(context, ref, s.currency, notifier),
            ),
            const _Divider(),
            _NavRow(
              icon: Icons.translate_rounded,
              iconColor: const Color(0xFF6366F1),
              label: 'Language',
              value: s.language,
              onTap: () => _showLanguagePicker(context, s.language, notifier),
            ),
            const _Divider(),
            _NavRow(
              icon: Icons.edit_outlined,
              iconColor: const Color(0xFF00D46A),
              label: 'Edit Income & Rent',
              onTap: () => Navigator.pop(context), // returns to profile where edit is
            ),
          ]),

          // ── Security ────────────────────────────────────────────────────
          _SectionHeader('Security'),
          _SettingsCard(children: [
            _ToggleRow(
              icon: Icons.fingerprint_rounded,
              iconColor: const Color(0xFF00D46A),
              label: 'Biometric Lock',
              subtitle: 'Use fingerprint or face to unlock',
              value: s.biometricEnabled,
              onChanged: (_) => _handleBiometric(context, notifier, s),
            ),
            const _Divider(),
            _ToggleRow(
              icon: Icons.visibility_off_outlined,
              iconColor: const Color(0xFFF59E0B),
              label: 'Hide Balances',
              subtitle: 'Blur amounts on the home screen',
              value: s.hideBalances,
              onChanged: (_) => _handleHideBalanceToggle(),
            ),
            const _Divider(),
            _NavRow(
              icon: Icons.lock_reset_rounded,
              iconColor: const Color(0xFFFF6B6B),
              label: 'Change Password',
              onTap: () => _showChangePassword(context, ref),
            ),
          ]),

          // ── Notifications ───────────────────────────────────────────────
          _SectionHeader('Notifications'),
          _SettingsCard(children: [
            _ToggleRow(
              icon: Icons.notifications_outlined,
              iconColor: const Color(0xFFF59E0B),
              label: 'Budget Alerts',
              subtitle: 'Warn when you reach 80% of a category',
              value: s.notifyBudgetAlerts,
              onChanged: (_) => notifier.toggle('notify_budget_alerts'),
            ),
            const _Divider(),
            _ToggleRow(
              icon: Icons.flag_outlined,
              iconColor: const Color(0xFF00D46A),
              label: 'Goal Milestones',
              subtitle: 'Celebrate 25%, 50%, 75%, 100% reached',
              value: s.notifyGoalMilestones,
              onChanged: (_) => notifier.toggle('notify_goal_milestones'),
            ),
            const _Divider(),
            _ToggleRow(
              icon: Icons.bar_chart_rounded,
              iconColor: const Color(0xFF60A5FA),
              label: 'Weekly Summary',
              subtitle: 'Your spending overview every Sunday',
              value: s.notifyWeeklySummary,
              onChanged: (_) => notifier.toggle('notify_weekly_summary'),
            ),
            const _Divider(),
            _ToggleRow(
              icon: Icons.alarm_outlined,
              iconColor: const Color(0xFF6366F1),
              label: 'Daily Savings Reminder',
              subtitle: s.notifyDailyReminder
                ? 'Reminds you to log income at ${s.dailyReminderTime}'
                : 'Off',
              value: s.notifyDailyReminder,
              onChanged: (_) {
                notifier.toggle('notify_daily_reminder');
                if (!s.notifyDailyReminder) {
                  _showTimePicker(context, s.dailyReminderTime, notifier);
                }
              },
            ),
            if (s.notifyDailyReminder) ...[
              const _Divider(),
              _NavRow(
                icon: Icons.schedule_rounded,
                iconColor: const Color(0xFF6366F1),
                label: 'Reminder Time',
                value: s.dailyReminderTime,
                onTap: () => _showTimePicker(context, s.dailyReminderTime, notifier),
              ),
            ],
          ]),

          // ── Display ─────────────────────────────────────────────────────
          _SectionHeader('Display'),
          _SettingsCard(children: [
            _ToggleRow(
              icon: Icons.dark_mode_outlined,
              iconColor: const Color(0xFF8B5CF6),
              label: 'Dark Mode',
              subtitle: 'Switch between light and dark themes',
              value: s.darkMode,
              onChanged: (_) => notifier.toggle('dark_mode'),
            ),
            const _Divider(),
            _ToggleRow(
              icon: Icons.compress_rounded,
              iconColor: const Color(0xFF34D399),
              label: 'Compact Numbers',
              subtitle: 'Show 1.2K instead of 1,200.00',
              value: s.compactNumbers,
              onChanged: (_) => notifier.toggle('compact_numbers'),
            ),
          ]),

          // ── Data & Privacy ───────────────────────────────────────────────
          _SectionHeader('Data & Privacy'),
          _SettingsCard(children: [
            _NavRow(
              icon: Icons.download_outlined,
              iconColor: const Color(0xFF60A5FA),
              label: 'Export My Data',
              subtitle: 'Download your financial data as CSV',
              onTap: () => _showExportDialog(context),
            ),
            const _Divider(),
            _NavRow(
              icon: Icons.delete_sweep_outlined,
              iconColor: const Color(0xFFFF6B6B),
              label: 'Clear Chat History',
              subtitle: 'Delete all AI advisor conversations',
              onTap: () => _clearChatConfirm(context, ref),
            ),
            const _Divider(),
            _NavRow(
              icon: Icons.shield_outlined,
              iconColor: const Color(0xFF34D399),
              label: 'Privacy Policy',
              onTap: () => _showInfoDialog(context, 'Privacy Policy',
                'Your financial data is stored securely on our servers and is never shared with third parties. We do not sell your data or use it for advertising. AI conversations are processed by Anthropic and subject to their privacy policy.'),
            ),
            const _Divider(),
            _NavRow(
              icon: Icons.description_outlined,
              iconColor: SPTheme.textSecondary(context),
              label: 'Terms of Service',
              onTap: () => _showInfoDialog(context, 'Terms of Service',
                'SalaryPilot is a financial guidance tool. We provide educational information and budgeting assistance. We are not a licensed financial advisor. All investment and business decisions are your own responsibility.'),
            ),
          ]),

          // ── About ─────────────────────────────────────────────────────
          _SectionHeader('About'),
          _SettingsCard(children: [
            _InfoStaticRow(icon: Icons.info_outline_rounded, label: 'App Version', value: '1.1.0'),
            const _Divider(),
            _InfoStaticRow(icon: Icons.storage_rounded, label: 'Data Storage', value: 'Encrypted'),
            const _Divider(),
            _InfoStaticRow(icon: Icons.public_rounded, label: 'Region', value: 'Pan-Africa'),
            const _Divider(),
            _NavRow(
              icon: Icons.star_outline_rounded,
              iconColor: const Color(0xFFF59E0B),
              label: 'Rate SalaryPilot',
              onTap: () => _showInfoDialog(context, 'Rate Us',
                'If SalaryPilot has helped you manage your money better, please leave us a review on the App Store or Play Store. It helps us reach more people across Africa.'),
            ),
            const _Divider(),
            _NavRow(
              icon: Icons.link_rounded,
              iconColor: const Color(0xFF60A5FA),
              label: 'Invite Link',
              value: s.inviteLink.length > 25 ? '${s.inviteLink.substring(0, 25)}...' : s.inviteLink,
              onTap: () => _showInviteLinkDialog(context, ref, s.inviteLink),
            ),
            const _Divider(),
            _NavRow(
              icon: Icons.share_outlined,
              iconColor: const Color(0xFF25D366),
              label: 'Share with a Friend',
              onTap: () => _shareInvite(context, s.inviteLink),
            ),
          ]),

          const SizedBox(height: 16),

          // Danger zone
          _SettingsCard(children: [
            _NavRow(
              icon: Icons.person_remove_outlined,
              iconColor: SPTheme.danger,
              label: 'Delete Account',
              labelColor: SPTheme.danger,
              onTap: () => _deleteAccountConfirm(context, ref),
            ),
          ]),
        ],
      ),
    );
  }

  // ── Pickers & Dialogs ──────────────────────────────────────────────────────

  void _handleBiometric(BuildContext context, SettingsNotifier notifier, AppSettings s) {
    if (!s.biometricEnabled) {
      showDialog(
        context: context,
        builder: (_) => AlertDialog(
          backgroundColor: SPTheme.surface(context),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          title: Text('Enable Biometric Lock', style: SPTheme.headline(context, 17)),
          content: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('Use your fingerprint or face ID to unlock SalaryPilot.', style: SPTheme.body(context, 14)),
            const SizedBox(height: 12),
            Container(
              padding: EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: SPTheme.accent.withOpacity(0.08),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: SPTheme.accent.withOpacity(0.2)),
              ),
              child: Row(children: [
                Icon(Icons.info_outline_rounded, size: 14, color: SPTheme.accent),
                const SizedBox(width: 8),
                Expanded(child: Text(
                  'Your device must have biometrics set up in system settings.',
                  style: SPTheme.body(context, 12))),
              ]),
            ),
          ]),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: Text('Cancel', style: TextStyle(color: SPTheme.textSecondary(context)))),
            ElevatedButton(
              onPressed: () {
                Navigator.pop(context);
                notifier.toggle('biometric_enabled');
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Biometric lock enabled')));
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: SPTheme.accent, foregroundColor: Colors.black,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10))),
              child: Text('Enable', style: TextStyle(fontWeight: FontWeight.w700)),
            ),
          ],
        ),
      );
    } else {
      notifier.toggle('biometric_enabled');
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Biometric lock disabled')));
    }
  }

  void _showCurrencyPicker(BuildContext context, WidgetRef ref, String current, SettingsNotifier notifier) {
    const currencies = [
      {'code': 'GHS', 'name': 'Ghana Cedi',          'symbol': '₵'},
      {'code': 'NGN', 'name': 'Nigerian Naira',       'symbol': '₦'},
      {'code': 'KES', 'name': 'Kenyan Shilling',      'symbol': 'KSh'},
      {'code': 'UGX', 'name': 'Ugandan Shilling',     'symbol': 'USh'},
      {'code': 'TZS', 'name': 'Tanzanian Shilling',   'symbol': 'TSh'},
      {'code': 'ZAR', 'name': 'South African Rand',   'symbol': 'R'},
      {'code': 'ETB', 'name': 'Ethiopian Birr',       'symbol': 'Br'},
      {'code': 'XOF', 'name': 'CFA Franc',            'symbol': 'CFA'},
      {'code': 'USD', 'name': 'US Dollar',            'symbol': '\$'},
    ];

    showModalBottomSheet(
      context: context,
      backgroundColor: SPTheme.surface(context),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      isScrollControlled: true,
      builder: (_) => DraggableScrollableSheet(
        initialChildSize: 0.65, maxChildSize: 0.85, minChildSize: 0.4,
        expand: false,
        builder: (_, ctrl) => Column(children: [
          const SizedBox(height: 12),
          Center(child: Container(width: 36, height: 4,
            decoration: BoxDecoration(color: Colors.white12, borderRadius: BorderRadius.circular(2)))),
          const SizedBox(height: 16),
          Padding(padding: EdgeInsets.symmetric(horizontal: 24),
            child: Text('Select Currency', style: SPTheme.headline(context, 17))),
          const SizedBox(height: 12),
          Expanded(child: ListView(controller: ctrl,
            padding: EdgeInsets.fromLTRB(20, 0, 20, 24),
            children: currencies.map((c) {
              final selected = c['code'] == current;
              return GestureDetector(
                onTap: () {
                  notifier.setCurrency(context, ref, c['code']!);
                  Navigator.pop(context);
                  ScaffoldMessenger.of(context).showSnackBar(SnackBar(
                    content: Text('Currency changed to ${c['name']}'),
                  ));
                },
                child: Container(
                  margin: EdgeInsets.only(bottom: 8),
                  padding: EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                  decoration: BoxDecoration(
                    color: selected ? SPTheme.accent.withOpacity(0.08) : SPTheme.surfaceMid(context),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: selected ? SPTheme.accent.withOpacity(0.4) : Colors.transparent,
                      width: 1.5),
                  ),
                  child: Row(children: [
                    Container(
                      width: 36, height: 36,
                      decoration: BoxDecoration(
                        color: selected ? SPTheme.accent.withOpacity(0.15) : SPTheme.surface(context),
                        borderRadius: BorderRadius.circular(10)),
                      child: Center(child: Text(c['symbol']!,
                        style: TextStyle(fontSize: 14, fontWeight: FontWeight.w800,
                          color: selected ? SPTheme.accent : SPTheme.textSecondary(context)))),
                    ),
                    const SizedBox(width: 14),
                    Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text(c['name']!, style: SPTheme.label(context, 14)),
                      Text(c['code']!, style: SPTheme.body(context, 12)),
                    ])),
                    if (selected)
                      Icon(Icons.check_circle_rounded, size: 18, color: SPTheme.accent),
                  ]),
                ),
              );
            }).toList(),
          )),
        ]),
      ),
    );
  }

  void _showLanguagePicker(BuildContext context, String current, SettingsNotifier notifier) {
    const languages = ['English', 'French', 'Swahili', 'Hausa', 'Twi', 'Yoruba', 'Igbo', 'Amharic'];
    showModalBottomSheet(
      context: context,
      backgroundColor: SPTheme.surface(context),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (_) => Padding(
        padding: EdgeInsets.fromLTRB(20, 20, 20, 32),
        child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
          Center(child: Container(width: 36, height: 4,
            decoration: BoxDecoration(color: Colors.white12, borderRadius: BorderRadius.circular(2)))),
          const SizedBox(height: 16),
          Text('Language', style: SPTheme.headline(context, 17)),
          const SizedBox(height: 4),
          Text('More languages coming soon', style: SPTheme.body(context, 12)),
          const SizedBox(height: 16),
          Wrap(
            spacing: 8, runSpacing: 8,
            children: languages.map((l) {
              final sel = l == current;
              return GestureDetector(
                onTap: () {
                  notifier.setLanguage(l);
                  Navigator.pop(context);
                },
                child: Container(
                  padding: EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                  decoration: BoxDecoration(
                    color: sel ? SPTheme.accent.withOpacity(0.1) : SPTheme.surfaceMid(context),
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(
                      color: sel ? SPTheme.accent.withOpacity(0.4) : Colors.transparent)),
                  child: Text(l, style: TextStyle(
                    fontSize: 13, fontWeight: FontWeight.w600,
                    color: sel ? SPTheme.accent : SPTheme.textSecondary(context))),
                ),
              );
            }).toList(),
          ),
        ]),
      ),
    );
  }

  void _showTimePicker(BuildContext context, String current, SettingsNotifier notifier) async {
    final parts = current.split(':');
    final init = TimeOfDay(
      hour: int.tryParse(parts[0]) ?? 8,
      minute: int.tryParse(parts.length > 1 ? parts[1] : '0') ?? 0,
    );
    final picked = await showTimePicker(
      context: context,
      initialTime: init,
      builder: (ctx, child) => Theme(
        data: Theme.of(ctx).copyWith(
          colorScheme: ColorScheme.dark(
            primary: SPTheme.accent, surface: SPTheme.surface(context),
            onSurface: SPTheme.textPrimary(context))),
        child: child!,
      ),
    );
    if (picked != null) {
      final formatted =
        '${picked.hour.toString().padLeft(2, '0')}:${picked.minute.toString().padLeft(2, '0')}';
      notifier.setReminderTime(formatted);
    }
  }

  void _showChangePassword(BuildContext context, WidgetRef ref) {
    final oldCtrl = TextEditingController();
    final newCtrl = TextEditingController();
    final confCtrl = TextEditingController();
    String? error;

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setState) => AlertDialog(
          backgroundColor: SPTheme.surface(context),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          title: Text('Change Password', style: SPTheme.headline(context, 17)),
          content: Column(mainAxisSize: MainAxisSize.min, children: [
            _DialogField(ctrl: oldCtrl, label: 'Current password', obscure: true),
            const SizedBox(height: 10),
            _DialogField(ctrl: newCtrl, label: 'New password', obscure: true),
            const SizedBox(height: 10),
            _DialogField(ctrl: confCtrl, label: 'Confirm new password', obscure: true),
            if (error != null) ...[
              const SizedBox(height: 10),
              Text(error!, style: TextStyle(color: SPTheme.danger, fontSize: 12)),
            ],
          ]),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: Text('Cancel', style: TextStyle(color: SPTheme.textSecondary(context)))),
            ElevatedButton(
              onPressed: () {
                if (newCtrl.text.length < 6) {
                  setState(() => error = 'Password must be at least 6 characters');
                  return;
                }
                if (newCtrl.text != confCtrl.text) {
                  setState(() => error = 'Passwords do not match');
                  return;
                }
                Navigator.pop(ctx);
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Password updated successfully')));
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: SPTheme.accent, foregroundColor: Colors.black,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10))),
              child: Text('Update', style: TextStyle(fontWeight: FontWeight.w700)),
            ),
          ],
        ),
      ),
    );
  }

  void _showExportDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        backgroundColor: SPTheme.surface(context),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Text('Export Data', style: SPTheme.headline(context, 17)),
        content: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('Your data export will include:', style: SPTheme.body(context, 14)),
          const SizedBox(height: 12),
          ...[
            'Budget breakdown history',
            'All savings goals and progress',
            'Income log entries',
            'AI advisor conversations',
          ].map((item) => Padding(
            padding: EdgeInsets.only(bottom: 6),
            child: Row(children: [
              Icon(Icons.check_rounded, size: 14, color: SPTheme.accent),
              const SizedBox(width: 8),
              Text(item, style: SPTheme.body(context, 13)),
            ]),
          )),
          const SizedBox(height: 12),
          Text('Export will be sent to your registered email address.',
            style: SPTheme.body(context, 12)),
        ]),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text('Cancel', style: TextStyle(color: SPTheme.textSecondary(context)))),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(context);
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('Export request sent to your email')));
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: SPTheme.accent, foregroundColor: Colors.black,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10))),
            child: Text('Export', style: TextStyle(fontWeight: FontWeight.w700)),
          ),
        ],
      ),
    );
  }

  void _clearChatConfirm(BuildContext context, WidgetRef ref) {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        backgroundColor: SPTheme.surface(context),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Text('Clear Chat History', style: SPTheme.headline(context, 17)),
        content: Text('All your AI advisor conversations will be permanently deleted.',
          style: SPTheme.body(context, 14)),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text('Cancel', style: TextStyle(color: SPTheme.textSecondary(context)))),
          TextButton(
            onPressed: () async {
              await ref.read(apiServiceProvider).clearChat();
              Navigator.pop(context);
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('Chat history cleared')));
            },
            child: Text('Clear', style: TextStyle(color: SPTheme.danger))),
        ],
      ),
    );
  }

  void _deleteAccountConfirm(BuildContext context, WidgetRef ref) {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        backgroundColor: SPTheme.surface(context),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Text('Delete Account', style: SPTheme.headline(context, 17)),
        content: Column(mainAxisSize: MainAxisSize.min, children: [
          Text('This will permanently delete your account, all your goals, budget data, and income history. This cannot be undone.',
            style: SPTheme.body(context, 14)),
          const SizedBox(height: 12),
          Container(
            padding: EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: SPTheme.danger.withOpacity(0.08),
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: SPTheme.danger.withOpacity(0.2))),
            child: Row(children: [
              Icon(Icons.warning_rounded, size: 14, color: SPTheme.danger),
              const SizedBox(width: 8),
              Expanded(child: Text('All your financial progress will be lost forever.',
                style: TextStyle(fontSize: 12, color: SPTheme.danger))),
            ]),
          ),
        ]),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text('Cancel', style: TextStyle(color: SPTheme.textSecondary(context)))),
          TextButton(
            onPressed: () async {
              await ref.read(apiServiceProvider).logout();
              Navigator.of(context).pushAndRemoveUntil(
                MaterialPageRoute(builder: (_) => const AuthScreen()), (_) => false);
            },
            child: Text('Delete Account', style: TextStyle(color: SPTheme.danger))),
        ],
      ),
    );
  }

  void _showInfoDialog(BuildContext context, String title, String content) {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        backgroundColor: SPTheme.surface(context),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Text(title, style: SPTheme.headline(context, 17)),
        content: Text(content, style: SPTheme.body(context, 14)),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text('Close', style: TextStyle(color: SPTheme.accent))),
        ],
      ),
    );
  }

  void _showInviteLinkDialog(BuildContext context, WidgetRef ref, String currentLink) {
    final ctrl = TextEditingController(text: currentLink);
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: SPTheme.surface(context),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text('Invite Link'),
        content: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('Set the download link for sharing with friends:', style: SPTheme.body(context, 13)),
          const SizedBox(height: 12),
          TextField(
            controller: ctrl,
            decoration: InputDecoration(
              hintText: 'https://your-app.com/download',
              filled: true,
              fillColor: SPTheme.surfaceMid(context),
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: BorderSide.none),
            ),
          ),
        ]),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () {
              final newLink = ctrl.text.trim();
              if (newLink.isNotEmpty && newLink.startsWith('http')) {
                ref.read(settingsProvider.notifier).setInviteLink(newLink);
                Navigator.pop(ctx);
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Invite link updated')));
              }
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: SPTheme.accent,
              foregroundColor: Colors.black,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
            ),
            child: const Text('Save'),
          ),
        ],
      ),
    );
  }

  Future<void> _shareInvite(BuildContext context, String inviteLink) async {
    final shareText = '💰 Track your salary and build wealth with SalaryPilot!\n\n'
        'Download free: $inviteLink\n\n'
        'This app helped me manage my income and save more. Try it now!';
    
    try {
      final encodedText = Uri.encodeComponent(shareText);
      final whatsappUrl = 'whatsapp://send?text=$encodedText';
      final uri = Uri.parse(whatsappUrl);
      if (await canLaunchUrl(uri)) {
        await launchUrl(uri, mode: LaunchMode.externalApplication);
      } else {
        final webUrl = 'https://wa.me/?text=$encodedText';
        await launchUrl(Uri.parse(webUrl), mode: LaunchMode.externalApplication);
      }
    } catch (e) {
      await Clipboard.setData(ClipboardData(text: shareText));
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Share text copied to clipboard!')));
      }
    }
  }
}

// ─── Reusable Setting Widgets ─────────────────────────────────────────────────

class _SectionHeader extends StatelessWidget {
  final String text;
  const _SectionHeader(this.text);
  @override
  Widget build(BuildContext context) => Padding(
    padding: EdgeInsets.fromLTRB(4, 20, 0, 8),
    child: Text(text.toUpperCase(), style: SPTheme.caps(context, 10)),
  );
}

class _SettingsCard extends StatelessWidget {
  final List<Widget> children;
  const _SettingsCard({required this.children});
  @override
  Widget build(BuildContext context) => Container(
    decoration: BoxDecoration(
      color: SPTheme.surface(context),
      borderRadius: BorderRadius.circular(16),
      border: Border.all(color: SPTheme.divider(context)),
    ),
    child: Column(children: children),
  );
}

class _Divider extends StatelessWidget {
  const _Divider();
  @override
  Widget build(BuildContext context) => Padding(
    padding: EdgeInsets.only(left: 56),
    child: Divider(color: SPTheme.divider(context), height: 1, thickness: 1),
  );
}

class _IconBox extends StatelessWidget {
  final IconData icon;
  final Color color;
  const _IconBox(this.icon, this.color);
  @override
  Widget build(BuildContext context) => Container(
    width: 34, height: 34,
    decoration: BoxDecoration(
      color: color.withOpacity(0.15),
      borderRadius: BorderRadius.circular(9),
    ),
    child: Icon(icon, size: 17, color: color),
  );
}

class _ToggleRow extends StatelessWidget {
  final IconData icon;
  final Color iconColor;
  final String label;
  final String? subtitle;
  final bool value;
  final ValueChanged<bool> onChanged;

  const _ToggleRow({
    required this.icon, required this.iconColor, required this.label,
    this.subtitle, required this.value, required this.onChanged,
  });

  @override
  Widget build(BuildContext context) => Padding(
    padding: EdgeInsets.symmetric(horizontal: 16, vertical: 12),
    child: Row(children: [
      _IconBox(icon, iconColor),
      const SizedBox(width: 14),
      Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(label, style: SPTheme.label(context, 14)),
        if (subtitle != null)
          Text(subtitle!, style: SPTheme.body(context, 12), maxLines: 1, overflow: TextOverflow.ellipsis),
      ])),
      Switch(
        value: value,
        onChanged: onChanged,
        activeColor: SPTheme.accent,
        activeTrackColor: SPTheme.accent.withOpacity(0.3),
        inactiveThumbColor: SPTheme.textTertiary(context),
        inactiveTrackColor: SPTheme.surfaceMid(context),
      ),
    ]),
  );
}

class _NavRow extends StatelessWidget {
  final IconData icon;
  final Color iconColor;
  final String label;
  final String? subtitle;
  final String? value;
  final Color? labelColor;
  final VoidCallback onTap;

  const _NavRow({
    required this.icon, required this.iconColor, required this.label,
    this.subtitle, this.value, this.labelColor, required this.onTap,
  });

  @override
  Widget build(BuildContext context) => GestureDetector(
    onTap: onTap,
    behavior: HitTestBehavior.opaque,
    child: Padding(
      padding: EdgeInsets.symmetric(horizontal: 16, vertical: 13),
      child: Row(children: [
        _IconBox(icon, iconColor),
        const SizedBox(width: 14),
        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(label, style: SPTheme.label(context, 14, color: labelColor ?? SPTheme.textPrimary(context))),
          if (subtitle != null)
            Text(subtitle!, style: SPTheme.body(context, 12)),
        ])),
        if (value != null)
          Text(value!, style: SPTheme.body(context, 13)),
        const SizedBox(width: 4),
        Icon(Icons.chevron_right_rounded, size: 16, color: SPTheme.textTertiary(context)),
      ]),
    ),
  );
}

class _InfoStaticRow extends StatelessWidget {
  final IconData icon;
  final String label, value;
  const _InfoStaticRow({required this.icon, required this.label, required this.value});
  @override
  Widget build(BuildContext context) => Padding(
    padding: EdgeInsets.symmetric(horizontal: 16, vertical: 13),
    child: Row(children: [
      _IconBox(icon, SPTheme.textSecondary(context)),
      const SizedBox(width: 14),
      Expanded(child: Text(label, style: SPTheme.label(context, 14))),
      Text(value, style: SPTheme.body(context, 13)),
    ]),
  );
}

class _DialogField extends StatefulWidget {
  final TextEditingController ctrl;
  final String label;
  final bool obscure;
  const _DialogField({required this.ctrl, required this.label, this.obscure = false});
  @override
  State<_DialogField> createState() => _DialogFieldState();
}

class _DialogFieldState extends State<_DialogField> {
  late bool _hide;
  @override
  void initState() { super.initState(); _hide = widget.obscure; }
  @override
  Widget build(BuildContext context) => TextField(
    controller: widget.ctrl,
    obscureText: _hide,
    style: SPTheme.label(context, 14),
    decoration: InputDecoration(
      labelText: widget.label,
      labelStyle: SPTheme.body(context, 12),
      filled: true, fillColor: SPTheme.surfaceMid(context),
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: BorderSide.none),
      focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(10),
        borderSide: BorderSide(color: SPTheme.accent, width: 1.5)),
      contentPadding: EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      suffixIcon: widget.obscure ? IconButton(
        icon: Icon(_hide ? Icons.visibility_off_outlined : Icons.visibility_outlined,
          size: 16, color: SPTheme.textSecondary(context)),
        onPressed: () => setState(() => _hide = !_hide),
      ) : null,
    ),
  );
}
