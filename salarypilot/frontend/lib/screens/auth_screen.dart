import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../theme.dart';
import '../providers/app_providers.dart';
import 'shell_screen.dart';
import 'onboarding_screen.dart';

class AuthScreen extends ConsumerStatefulWidget {
  const AuthScreen({super.key});

  @override
  ConsumerState<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends ConsumerState<AuthScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tab;
  bool _loading = false;

  // Login fields
  final _loginUser = TextEditingController();
  final _loginPass = TextEditingController();
  String? _loginError;

  // Register fields
  final _regUser = TextEditingController();
  final _regEmail = TextEditingController();
  final _regPass = TextEditingController();
  String? _regError;

  bool _showLoginPass = false;
  bool _showRegPass = false;

  @override
  void initState() {
    super.initState();
    _tab = TabController(length: 2, vsync: this);
  }

  @override
  void dispose() {
    _tab.dispose();
    _loginUser.dispose(); _loginPass.dispose();
    _regUser.dispose(); _regEmail.dispose(); _regPass.dispose();
    super.dispose();
  }

  Future<void> _login() async {
    if (_loginUser.text.isEmpty || _loginPass.text.isEmpty) {
      setState(() => _loginError = 'Please fill in all fields');
      return;
    }
    setState(() { _loading = true; _loginError = null; });
    try {
      await ref.read(apiServiceProvider).login(
        _loginUser.text.trim(), _loginPass.text);
      if (mounted) {
        Navigator.of(context).pushAndRemoveUntil(
          MaterialPageRoute(builder: (_) => const ShellScreen()), (_) => false);
      }
    } catch (_) {
      setState(() => _loginError = 'Invalid username or password');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _register() async {
    if (_regUser.text.isEmpty || _regPass.text.isEmpty) {
      setState(() => _regError = 'Username and password are required');
      return;
    }
    if (_regPass.text.length < 6) {
      setState(() => _regError = 'Password must be at least 6 characters');
      return;
    }
    setState(() { _loading = true; _regError = null; });
    try {
      await ref.read(apiServiceProvider).register(
        _regUser.text.trim(), _regEmail.text.trim(), _regPass.text);
      if (mounted) {
        Navigator.of(context).pushAndRemoveUntil(
          MaterialPageRoute(builder: (_) => const OnboardingScreen()), (_) => false);
      }
    } catch (_) {
      setState(() => _regError = 'Username already taken or registration failed');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: SPTheme.bg(context),
      body: SafeArea(
        child: Padding(
          padding: EdgeInsets.symmetric(horizontal: 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SizedBox(height: 48),

              // Logo
              Row(
                children: [
                  Container(
                    width: 40, height: 40,
                    decoration: BoxDecoration(
                      color: SPTheme.accent,
                      borderRadius: BorderRadius.circular(11),
                    ),
                    child: Icon(Icons.trending_up_rounded,
                      color: Colors.black, size: 22),
                  ),
                  const SizedBox(width: 12),
                  Text('SalaryPilot', style: SPTheme.headline(context, 20)),
                ],
              ),
              const SizedBox(height: 32),

              Text('Manage your\nsalary with clarity.',
                style: SPTheme.display(context, 30)),
              const SizedBox(height: 8),
              Text('Know exactly where every cedi goes.',
                style: SPTheme.body(context, 15)),
              const SizedBox(height: 40),

              // Tab switcher
              Container(
                height: 44,
                decoration: BoxDecoration(
                  color: SPTheme.surface(context),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: TabBar(
                  controller: _tab,
                  indicator: BoxDecoration(
                    color: SPTheme.surfaceHigh(context),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  indicatorSize: TabBarIndicatorSize.tab,
                  labelStyle: SPTheme.label(context, 14),
                  unselectedLabelStyle: SPTheme.body(context, 14),
                  labelColor: SPTheme.textPrimary(context),
                  unselectedLabelColor: SPTheme.textSecondary(context),
                  dividerColor: Colors.transparent,
                  padding: EdgeInsets.all(4),
                  tabs: const [Tab(text: 'Sign In'), Tab(text: 'Create Account')],
                ),
              ),
              const SizedBox(height: 24),

              Expanded(
                child: TabBarView(
                  controller: _tab,
                  children: [_loginForm(), _registerForm()],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _loginForm() {
    return SingleChildScrollView(
      child: Column(
        children: [
          SPTextField(
            controller: _loginUser,
            label: 'Username',
            prefix: Icon(Icons.person_outline_rounded,
              size: 18, color: SPTheme.textSecondary(context)),
          ),
          const SizedBox(height: 12),
          SPTextField(
            controller: _loginPass,
            label: 'Password',
            obscureText: !_showLoginPass,
            prefix: Icon(Icons.lock_outline_rounded,
              size: 18, color: SPTheme.textSecondary(context)),
            suffix: IconButton(
              icon: Icon(
                _showLoginPass ? Icons.visibility_off_outlined : Icons.visibility_outlined,
                size: 18, color: SPTheme.textSecondary(context)),
              onPressed: () => setState(() => _showLoginPass = !_showLoginPass),
            ),
          ),
          if (_loginError != null) ...[
            const SizedBox(height: 12),
            _ErrorBanner(_loginError!),
          ],
          const SizedBox(height: 24),
          SPButton(label: 'Sign In', onPressed: _login, loading: _loading),
          const SizedBox(height: 32),
        ],
      ),
    );
  }

  Widget _registerForm() {
    return SingleChildScrollView(
      child: Column(
        children: [
          SPTextField(
            controller: _regUser,
            label: 'Username',
            prefix: Icon(Icons.person_outline_rounded,
              size: 18, color: SPTheme.textSecondary(context)),
          ),
          const SizedBox(height: 12),
          SPTextField(
            controller: _regEmail,
            label: 'Email (optional)',
            keyboardType: TextInputType.emailAddress,
            prefix: Icon(Icons.mail_outline_rounded,
              size: 18, color: SPTheme.textSecondary(context)),
          ),
          const SizedBox(height: 12),
          SPTextField(
            controller: _regPass,
            label: 'Password',
            obscureText: !_showRegPass,
            prefix: Icon(Icons.lock_outline_rounded,
              size: 18, color: SPTheme.textSecondary(context)),
            suffix: IconButton(
              icon: Icon(
                _showRegPass ? Icons.visibility_off_outlined : Icons.visibility_outlined,
                size: 18, color: SPTheme.textSecondary(context)),
              onPressed: () => setState(() => _showRegPass = !_showRegPass),
            ),
          ),
          if (_regError != null) ...[
            const SizedBox(height: 12),
            _ErrorBanner(_regError!),
          ],
          const SizedBox(height: 24),
          SPButton(label: 'Create Account', onPressed: _register, loading: _loading),
          const SizedBox(height: 32),
        ],
      ),
    );
  }
}

class _ErrorBanner extends StatelessWidget {
  final String message;
  const _ErrorBanner(this.message);

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: SPTheme.danger.withOpacity(0.1),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: SPTheme.danger.withOpacity(0.25)),
      ),
      child: Row(
        children: [
          Icon(Icons.error_outline_rounded,
            size: 16, color: SPTheme.danger),
          const SizedBox(width: 8),
          Expanded(child: Text(message,
            style: TextStyle(fontSize: 13, color: SPTheme.danger))),
        ],
      ),
    );
  }
}
