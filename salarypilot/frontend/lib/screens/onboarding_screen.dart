import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../theme.dart';
import '../providers/app_providers.dart';
import 'shell_screen.dart';

class OnboardingScreen extends ConsumerStatefulWidget {
  const OnboardingScreen({super.key});
  @override
  ConsumerState<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends ConsumerState<OnboardingScreen> {
  final _pageCtrl = PageController();
  int _page = 0;

  // Step 1 — user type
  String _userType = 'employed';
  // Step 2 — currency
  String _currency = 'GHS';
  String _country  = 'Ghana';
  // Step 3 — income
  final _incomeCtrl = TextEditingController();
  final _incomeMonth1Ctrl = TextEditingController();
  final _incomeMonth2Ctrl = TextEditingController();
  final _incomeMonth3Ctrl = TextEditingController();
  String _incomeType = 'salary';
  final _rentCtrl = TextEditingController();
  bool _customRent = false;
  bool _loading = false;
  String? _error;

  static const _userTypes = [
    {'value': 'employed',   'label': 'Employed',        'sub': 'Regular salary or wages',      'icon': Icons.work_outline_rounded},
    {'value': 'freelance',  'label': 'Freelancer',       'sub': 'Gigs, contracts, projects',    'icon': Icons.laptop_outlined},
    {'value': 'business',   'label': 'Business Owner',   'sub': 'Running your own business',    'icon': Icons.storefront_outlined},
    {'value': 'unemployed', 'label': 'No Regular Income','sub': 'Building toward stability',    'icon': Icons.trending_up_outlined},
    {'value': 'student',    'label': 'Student',          'sub': 'Stipend, part-time, or saving','icon': Icons.school_outlined},
  ];

  static const _currencies = [
    {'value': 'GHS', 'label': 'Ghana Cedi (₵)',       'country': 'Ghana'},
    {'value': 'NGN', 'label': 'Nigerian Naira (₦)',    'country': 'Nigeria'},
    {'value': 'KES', 'label': 'Kenyan Shilling (KSh)', 'country': 'Kenya'},
    {'value': 'UGX', 'label': 'Ugandan Shilling (USh)','country': 'Uganda'},
    {'value': 'TZS', 'label': 'Tanzanian Shilling (TSh)','country':'Tanzania'},
    {'value': 'ZAR', 'label': 'South African Rand (R)','country': 'South Africa'},
    {'value': 'ETB', 'label': 'Ethiopian Birr (Br)',   'country': 'Ethiopia'},
    {'value': 'XOF', 'label': 'CFA Franc (CFA)',       'country': 'West Africa'},
    {'value': 'USD', 'label': 'US Dollar (\$)',         'country': 'International'},
  ];

  static const _incomeTypes = [
    {'value': 'salary',    'label': 'Monthly salary'},
    {'value': 'daily',     'label': 'Daily earnings'},
    {'value': 'weekly',    'label': 'Weekly earnings'},
    {'value': 'irregular', 'label': 'Irregular / Project-based'},
  ];

  void _next() {
    if (_page < 2) {
      _pageCtrl.nextPage(duration: const Duration(milliseconds: 300), curve: Curves.easeInOut);
      setState(() => _page++);
    } else {
      _finish();
    }
  }

  void _back() {
    if (_page > 0) {
      _pageCtrl.previousPage(duration: const Duration(milliseconds: 300), curve: Curves.easeInOut);
      setState(() => _page--);
    }
  }

  String get _incomeTitle {
    switch (_incomeType) {
      case 'daily':
        return 'What do you\nearn per day?';
      case 'weekly':
        return 'What do you\nearn per week?';
      case 'irregular':
        return 'What have you\nearned recently?';
      default:
        return 'What is your\nmonthly income?';
    }
  }

  String get _incomeDescription {
    switch (_incomeType) {
      case 'daily':
        return 'Enter your usual daily earnings. We will convert it into a monthly plan.';
      case 'weekly':
        return 'Enter your usual weekly earnings. We will convert it into a monthly plan.';
      case 'irregular':
        return 'Enter your last 3 months so we can average them into a realistic monthly plan.';
      default:
        return 'We will build your spending plan instantly.';
    }
  }

  String get _primaryIncomeLabel {
    switch (_incomeType) {
      case 'daily':
        return 'Daily income';
      case 'weekly':
        return 'Weekly income';
      default:
        return 'Monthly income';
    }
  }

  double? _parseAmount(String value) {
    return double.tryParse(value.replaceAll(',', ''));
  }

  Future<void> _finish() async {
    double? income;
    final month1 = _parseAmount(_incomeMonth1Ctrl.text) ?? 0;
    final month2 = _parseAmount(_incomeMonth2Ctrl.text) ?? 0;
    final month3 = _parseAmount(_incomeMonth3Ctrl.text) ?? 0;

    if (_incomeType == 'irregular') {
      final values = [month1, month2, month3].where((value) => value > 0).toList();
      if (values.isEmpty) {
        setState(() => _error = 'Enter at least one recent month');
        return;
      }
      income = values.reduce((a, b) => a + b) / values.length;
    } else {
      income = _parseAmount(_incomeCtrl.text);
      if (income == null || income <= 0) {
        setState(() => _error = 'Please enter a valid amount');
        return;
      }
    }

    setState(() { _loading = true; _error = null; });
    try {
      final api = ref.read(apiServiceProvider);
      final data = <String, dynamic>{
        'user_type': _userType,
        'currency': _currency,
        'country': _country,
        'monthly_income': income,
        'income_type': _incomeType,
        'income_month1': _incomeType == 'irregular' ? month1 : 0,
        'income_month2': _incomeType == 'irregular' ? month2 : 0,
        'income_month3': _incomeType == 'irregular' ? month3 : 0,
      };
      if (_customRent && _rentCtrl.text.isNotEmpty) {
        final rent = double.tryParse(_rentCtrl.text.replaceAll(',', ''));
        if (rent != null) data['rent_override'] = rent;
      }
      await api.updateProfile(data);
      await api.calculateBudget();
      if (mounted) Navigator.of(context).pushAndRemoveUntil(
        MaterialPageRoute(builder: (_) => const ShellScreen()), (_) => false);
    } catch (_) {
      setState(() => _error = 'Something went wrong. Please try again.');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: SPTheme.bg(context),
      body: SafeArea(
        child: Column(children: [
          // Progress dots
          Padding(
            padding: EdgeInsets.fromLTRB(24, 20, 24, 0),
            child: Row(children: [
              if (_page > 0)
                GestureDetector(
                  onTap: _back,
                  child: Icon(Icons.arrow_back_rounded, size: 20, color: SPTheme.textSecondary(context))),
              const Spacer(),
              Row(children: List.generate(3, (i) => Container(
                width: i == _page ? 24 : 8, height: 4,
                margin: EdgeInsets.only(left: 4),
                decoration: BoxDecoration(
                  color: i == _page ? SPTheme.accent : SPTheme.surfaceHigh(context),
                  borderRadius: BorderRadius.circular(2)),
              ))),
            ]),
          ),
          Expanded(
            child: PageView(
              controller: _pageCtrl,
              physics: const NeverScrollableScrollPhysics(),
              children: [_step1(), _step2(), _step3()],
            ),
          ),
          Padding(
            padding: EdgeInsets.fromLTRB(24, 0, 24, 24),
            child: SPButton(
              label: _page < 2 ? 'Continue' : 'Build My Plan',
              onPressed: _next,
              loading: _loading,
              height: 54,
            ),
          ),
        ]),
      ),
    );
  }

  Widget _step1() => SingleChildScrollView(
    padding: EdgeInsets.fromLTRB(24, 24, 24, 0),
    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text('Who are you?', style: SPTheme.display(context, 30)),
      const SizedBox(height: 6),
      Text('We personalise your plan based on your situation.', style: SPTheme.body(context, 14)),
      const SizedBox(height: 28),
      ..._userTypes.map((t) {
        final selected = _userType == t['value'];
        return GestureDetector(
          onTap: () => setState(() => _userType = t['value'] as String),
          child: Container(
            margin: EdgeInsets.only(bottom: 10),
            padding: EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: selected ? SPTheme.accent.withOpacity(0.08) : SPTheme.surface(context),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(
                color: selected ? SPTheme.accent.withOpacity(0.5) : SPTheme.divider(context),
                width: selected ? 1.5 : 1),
            ),
            child: Row(children: [
              Container(
                width: 40, height: 40,
                decoration: BoxDecoration(
                  color: selected ? SPTheme.accent.withOpacity(0.15) : SPTheme.surfaceMid(context),
                  borderRadius: BorderRadius.circular(11)),
                child: Icon(t['icon'] as IconData, size: 20,
                  color: selected ? SPTheme.accent : SPTheme.textSecondary(context)),
              ),
              const SizedBox(width: 14),
              Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(t['label'] as String, style: SPTheme.label(context, 14,
                  color: selected ? SPTheme.textPrimary(context) : SPTheme.textPrimary(context))),
                Text(t['sub'] as String, style: SPTheme.body(context, 12)),
              ])),
              if (selected)
                Icon(Icons.check_circle_rounded, size: 18, color: SPTheme.accent),
            ]),
          ),
        );
      }),
    ]),
  );

  Widget _step2() => SingleChildScrollView(
    padding: EdgeInsets.fromLTRB(24, 24, 24, 0),
    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text('Your currency', style: SPTheme.display(context, 30)),
      const SizedBox(height: 6),
      Text('Select your local currency and country.', style: SPTheme.body(context, 14)),
      const SizedBox(height: 28),
      ..._currencies.map((c) {
        final selected = _currency == c['value'];
        return GestureDetector(
          onTap: () => setState(() {
            _currency = c['value'] as String;
            _country  = c['country'] as String;
          }),
          child: Container(
            margin: EdgeInsets.only(bottom: 8),
            padding: EdgeInsets.symmetric(horizontal: 16, vertical: 14),
            decoration: BoxDecoration(
              color: selected ? SPTheme.accent.withOpacity(0.08) : SPTheme.surface(context),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: selected ? SPTheme.accent.withOpacity(0.5) : SPTheme.divider(context),
                width: selected ? 1.5 : 1),
            ),
            child: Row(children: [
              Expanded(child: Text(c['label'] as String, style: SPTheme.label(context, 14))),
              if (selected) Icon(Icons.check_circle_rounded, size: 16, color: SPTheme.accent),
            ]),
          ),
        );
      }),
    ]),
  );

  Widget _step3() => SingleChildScrollView(
    padding: EdgeInsets.fromLTRB(24, 24, 24, 0),
    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text(_incomeTitle, style: SPTheme.display(context, 28)),
      const SizedBox(height: 6),
      Text(_incomeDescription, style: SPTheme.body(context, 14)),
      const SizedBox(height: 28),

      // Income type selector
      Row(children: _incomeTypes.map((t) {
        final selected = _incomeType == t['value'];
        return Expanded(child: GestureDetector(
          onTap: () => setState(() => _incomeType = t['value'] as String),
          child: Container(
            margin: EdgeInsets.only(right: 6),
            padding: EdgeInsets.symmetric(vertical: 8),
            decoration: BoxDecoration(
              color: selected ? SPTheme.accent.withOpacity(0.1) : SPTheme.surface(context),
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: selected ? SPTheme.accent.withOpacity(0.4) : Colors.white12),
            ),
            child: Center(child: Text(t['label'] as String,
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 10, fontWeight: FontWeight.w600,
                color: selected ? SPTheme.accent : SPTheme.textSecondary(context)))),
          ),
        ));
      }).toList()),
      const SizedBox(height: 16),

      if (_incomeType == 'irregular') ...[
        _IncomeField(
          controller: _incomeMonth1Ctrl,
          currency: _currency,
          label: 'Last month',
          autofocus: true,
          onChanged: () => setState(() => _error = null),
        ),
        const SizedBox(height: 10),
        _IncomeField(
          controller: _incomeMonth2Ctrl,
          currency: _currency,
          label: '2 months ago',
          onChanged: () => setState(() => _error = null),
        ),
        const SizedBox(height: 10),
        _IncomeField(
          controller: _incomeMonth3Ctrl,
          currency: _currency,
          label: '3 months ago',
          onChanged: () => setState(() => _error = null),
        ),
      ] else
        _IncomeField(
          controller: _incomeCtrl,
          currency: _currency,
          label: _primaryIncomeLabel,
          autofocus: true,
          large: true,
          onChanged: () => setState(() => _error = null),
        ),

      if (_error != null) ...[
        const SizedBox(height: 8),
        Text(_error!, style: TextStyle(color: SPTheme.danger, fontSize: 13)),
      ],

      const SizedBox(height: 14),
      GestureDetector(
        onTap: () => setState(() => _customRent = !_customRent),
        child: Container(
          padding: EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          decoration: BoxDecoration(color: SPTheme.surface(context), borderRadius: BorderRadius.circular(10)),
          child: Row(children: [
            Icon(Icons.home_outlined, size: 16, color: SPTheme.textSecondary(context)),
            const SizedBox(width: 10),
            Expanded(child: Text('Set custom rent amount', style: TextStyle(fontSize: 13, color: SPTheme.textSecondary(context)))),
            AnimatedRotation(
              turns: _customRent ? 0.25 : 0,
              duration: const Duration(milliseconds: 180),
              child: Icon(Icons.chevron_right_rounded, size: 16, color: SPTheme.textSecondary(context))),
          ]),
        ),
      ),
      AnimatedSize(
        duration: const Duration(milliseconds: 200),
        curve: Curves.easeInOut,
        child: _customRent ? Padding(
          padding: EdgeInsets.only(top: 10),
          child: TextField(
            controller: _rentCtrl,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'[\d,.]'))],
            style: SPTheme.label(context, 15),
            decoration: InputDecoration(
              labelText: 'Monthly rent',
              labelStyle: SPTheme.body(context, 13),
              prefixText: '  ',
              filled: true, fillColor: SPTheme.surfaceMid(context),
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: BorderSide.none),
              focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(10),
                borderSide: BorderSide(color: SPTheme.accent, width: 1.5)),
              contentPadding: EdgeInsets.symmetric(horizontal: 14, vertical: 14),
            ),
          ),
        ) : const SizedBox.shrink(),
      ),
      const SizedBox(height: 20),
    ]),
  );

  @override
  void dispose() {
    _pageCtrl.dispose();
    _incomeCtrl.dispose();
    _incomeMonth1Ctrl.dispose();
    _incomeMonth2Ctrl.dispose();
    _incomeMonth3Ctrl.dispose();
    _rentCtrl.dispose();
    super.dispose();
  }
}

class _IncomeField extends StatelessWidget {
  final TextEditingController controller;
  final String currency;
  final String label;
  final bool autofocus;
  final bool large;
  final VoidCallback onChanged;

  const _IncomeField({
    required this.controller,
    required this.currency,
    required this.label,
    required this.onChanged,
    this.autofocus = false,
    this.large = false,
  });

  String get _symbol {
    switch (currency) {
      case 'USD':
        return '\$';
      case 'NGN':
        return '₦';
      case 'KES':
        return 'KSh ';
      case 'ZAR':
        return 'R';
      default:
        return '₵';
    }
  }

  @override
  Widget build(BuildContext context) {
    final fontSize = large ? 32.0 : 22.0;

    return Container(
      decoration: BoxDecoration(
        color: SPTheme.surface(context),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: SPTheme.accent.withOpacity(0.2)),
      ),
      padding: EdgeInsets.symmetric(horizontal: 20, vertical: large ? 4 : 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: SPTheme.body(context, 12)),
          Row(children: [
            Text(
              _symbol,
              style: TextStyle(fontSize: 26, fontWeight: FontWeight.w700, color: SPTheme.accent),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: TextField(
                controller: controller,
                autofocus: autofocus,
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'[\d,.]'))],
                style: TextStyle(
                  fontSize: fontSize,
                  fontWeight: FontWeight.w800,
                  color: SPTheme.textPrimary(context),
                  letterSpacing: -0.5,
                ),
                decoration: InputDecoration(
                  hintText: '0.00',
                  hintStyle: TextStyle(
                    fontSize: fontSize,
                    fontWeight: FontWeight.w800,
                    color: SPTheme.textTertiary(context),
                    letterSpacing: -0.5,
                  ),
                  border: InputBorder.none,
                ),
                onChanged: (_) => onChanged(),
              ),
            ),
          ]),
        ],
      ),
    );
  }
}
