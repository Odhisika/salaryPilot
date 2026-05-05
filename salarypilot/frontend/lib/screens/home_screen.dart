import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../theme.dart';
import '../providers/app_providers.dart';
import '../widgets/sliding_messages.dart';
import 'settings_screen.dart';

class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final dashAsync = ref.watch(dashboardProvider);
    final expenseSummaryAsync = ref.watch(dailyExpenseSummaryProvider);
    final settings = ref.watch(settingsProvider);
    final fmt = NumberFormat('#,##0.00');
    final today = DateFormat('EEEE, MMM d').format(DateTime.now());
    final inviteLink = settings.inviteLink;

    return SafeArea(
      child: dashAsync.when(
        loading: () => const Center(
          child: CircularProgressIndicator(color: SPTheme.accent, strokeWidth: 2)),
        error: (_, __) => _ErrorState(onRetry: () => ref.refresh(dashboardProvider)),
          data: (data) {
            final plannedDaily = double.tryParse(data['daily_spend'].toString()) ?? 0;
            final todayRemaining = double.tryParse(
              expenseSummaryAsync.asData?.value['today_remaining'].toString() ?? plannedDaily.toString(),
            ) ?? plannedDaily;
            final income = double.tryParse(data['monthly_income'].toString()) ?? 0;
            final savings = double.tryParse(data['savings'].toString()) ?? 0;
            final advice = data['advice'] as String? ?? '';
            final messages = (data['dynamic_messages'] as List? ?? []).cast<String>();
            final goals  = (data['goals'] as List? ?? []).cast<Map<String, dynamic>>();
            final budget = data['budget'] as Map<String, dynamic>? ?? {};
            final currencySymbol = data['currency_symbol'] as String? ?? '₵';

            return RefreshIndicator(

            color: SPTheme.accent,
            backgroundColor: SPTheme.surface(context),
            onRefresh: () async {
              ref.invalidate(dashboardProvider);
              ref.invalidate(dailyExpenseSummaryProvider);
            },
            child: CustomScrollView(
              physics: const AlwaysScrollableScrollPhysics(),
              slivers: [
                // App bar
                SliverToBoxAdapter(
                  child: Padding(
                    padding: EdgeInsets.fromLTRB(24, 20, 24, 0),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Row(children: [
                          Container(
                            width: 32, height: 32,
                            decoration: BoxDecoration(
                              color: SPTheme.accent,
                              borderRadius: BorderRadius.circular(9),
                            ),
                            child: Icon(Icons.trending_up_rounded,
                              color: Colors.black, size: 18),
                          ),
                          const SizedBox(width: 10),
                          Text('SalaryPilot', style: SPTheme.label(context, 16)),
                        ]),
                        Text(today, style: SPTheme.body(context, 12)),
                      ],
                    ),
                  ),
                ),

                // Hero card — daily spend
                SliverToBoxAdapter(
                  child: Padding(
                    padding: EdgeInsets.fromLTRB(24, 24, 24, 0),
                    child: Container(
                      width: double.infinity,
                      padding: EdgeInsets.all(24),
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
                              Text("FREE MONEY TODAY",
                                style: SPTheme.caps(context, 10, color: SPTheme.accent)),
                              Container(
                                padding: EdgeInsets.symmetric(
                                  horizontal: 10, vertical: 4),
                                decoration: BoxDecoration(
                                  color: SPTheme.accent.withOpacity(0.1),
                                  borderRadius: BorderRadius.circular(20),
                                ),
                                child: Row(children: [
                                  Icon(Icons.circle,
                                    size: 6, color: SPTheme.accent),
                                  const SizedBox(width: 5),
                                  Text('Live', style: SPTheme.caps(context, 10,
                                    color: SPTheme.accent)),
                                ]),
                              ),
                            ],
                          ),
                          const SizedBox(height: 16),
                          if (settings.hideBalances)
                            Container(
                              width: 180, height: 50,
                              decoration: BoxDecoration(
                                color: SPTheme.surfaceHigh(context),
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Center(
                                child: Text('••••••', style: TextStyle(
                                  fontSize: 32, fontWeight: FontWeight.w900,
                                  color: SPTheme.textTertiary(context))),
                              ),
                            )
                          else
                            FittedBox(
                              fit: BoxFit.scaleDown,
                              alignment: Alignment.centerLeft,
                              child: Text('$currencySymbol${fmt.format(todayRemaining)}',
                                style: TextStyle(
                                  fontSize: 60, fontWeight: FontWeight.w900,
                                  color: SPTheme.textPrimary(context), letterSpacing: -2,
                                  height: 1)),
                            ),
                          const SizedBox(height: 6),
                          Text('Based on your plan, you can spend this as free money today.',
                            style: SPTheme.body(context, 14)),
                          const SizedBox(height: 20),
                          Divider(color: SPTheme.divider(context), height: 1),
                          const SizedBox(height: 16),
                          Row(
                            children: [
                              Expanded(child: _MiniStat(
                                label: 'Monthly Income',
                                value: settings.hideBalances ? '••••' : '$currencySymbol${fmt.format(income)}',
                              )),
                              Container(width: 1, height: 32, color: SPTheme.divider(context)),
                              Expanded(child: _MiniStat(
                                label: 'Monthly Savings',
                                value: settings.hideBalances ? '••••' : '$currencySymbol${fmt.format(savings)}',
                                valueColor: SPTheme.accent,
                              )),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                ),

                // Sliding Dynamic Messages / Advice
                SliverToBoxAdapter(
                  child: SlidingMessages(
                    messages: messages,
                    fallbackAdvice: advice,
                    inviteLink: inviteLink,
                  ),
                ),

                // Budget breakdown bar
                SliverToBoxAdapter(
                  child: Padding(
                    padding: EdgeInsets.fromLTRB(24, 20, 24, 0),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('BUDGET BREAKDOWN', style: SPTheme.caps(context, 10)),
                        const SizedBox(height: 14),
                        ClipRRect(
                          borderRadius: BorderRadius.circular(6),
                          child: Row(
                            children: (budget['items'] as List<dynamic>? ?? []).asMap().entries.map((e) {
                              return _BarSegment(e.value['pct'], _getColor(e.key));
                            }).toList(),
                          ),
                        ),
                        const SizedBox(height: 12),
                        Wrap(
                          spacing: 12, runSpacing: 8,
                          children: (budget['items'] as List<dynamic>? ?? []).asMap().entries.map((e) {
                            return _LegendDot(e.value['name'].toString(), _getColor(e.key));
                          }).toList(),
                        ),
                      ],
                    ),
                  ),
                ),

                // Goals section
                if (goals.isNotEmpty) ...[
                  SliverToBoxAdapter(
                    child: Padding(
                      padding: EdgeInsets.fromLTRB(24, 28, 24, 0),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text('GOALS', style: SPTheme.caps(context, 10)),
                          Text('${goals.length} active',
                            style: SPTheme.body(context, 12)),
                        ],
                      ),
                    ),
                  ),
                  SliverList(
                    delegate: SliverChildBuilderDelegate(
                      (_, i) => _GoalRow(goal: goals[i], fmt: fmt, currencySymbol: data['currency_symbol'] ?? '₵'),
                      childCount: goals.length,
                    ),
                  ),
                ],

                const SliverToBoxAdapter(child: SizedBox(height: 24)),
              ],
            ),
          );
        },
      ),
    );
  }
}

class _MiniStat extends StatelessWidget {
  final String label;
  final String value;
  final Color? valueColor;
  const _MiniStat({required this.label, required this.value, this.valueColor});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.symmetric(horizontal: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: SPTheme.body(context, 11)),
          const SizedBox(height: 4),
          Text(value, style: TextStyle(
            fontSize: 15, fontWeight: FontWeight.w700,
            color: valueColor ?? SPTheme.textPrimary(context))),
        ],
      ),
    );
  }
}

class _BarSegment extends StatelessWidget {
  final dynamic pct;
  final Color color;
  const _BarSegment(this.pct, this.color);

  @override
  Widget build(BuildContext context) {
    final v = double.tryParse(pct?.toString() ?? '0') ?? 0;
    return Expanded(
      flex: v.round(),
      child: Container(height: 10, color: color),
    );
  }
}

  Color _getColor(int index) {
    const colors = [
      Color(0xFF6366F1), Color(0xFFEC4899), Color(0xFFF59E0B),
      SPTheme.accent, Color(0xFF60A5FA), Color(0xFF10B981),
      Color(0xFF8B5CF6), Color(0xFFF43F5E), Color(0xFF06B6D4)
    ];
    return colors[index % colors.length];
  }

class _LegendDot extends StatelessWidget {
  final String label;
  final Color color;
  const _LegendDot(this.label, this.color);

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(width: 6, height: 6,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle)),
        const SizedBox(width: 4),
        Text(label, style: TextStyle(
          fontSize: 10, color: SPTheme.textSecondary(context))),
      ],
    );
  }
}

class _GoalRow extends StatelessWidget {
  final Map<String, dynamic> goal;
  final NumberFormat fmt;
  final String currencySymbol;
  const _GoalRow({required this.goal, required this.fmt, required this.currencySymbol});

  @override
  Widget build(BuildContext context) {
    final pct = (double.tryParse(goal['progress_pct'].toString()) ?? 0).clamp(0.0, 100.0);
    final saved = double.tryParse(goal['saved_amount'].toString()) ?? 0;
    final target = double.tryParse(goal['target_amount'].toString()) ?? 0;

    return Container(
      margin: EdgeInsets.fromLTRB(24, 8, 24, 0),
      padding: EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: SPTheme.surface(context),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: Colors.white.withOpacity(0.04)),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(goal['name'] ?? '',
                  style: SPTheme.label(context, 14)),
                const SizedBox(height: 8),
                ClipRRect(
                  borderRadius: BorderRadius.circular(4),
                  child: LinearProgressIndicator(
                    value: pct / 100,
                    minHeight: 4,
                    backgroundColor: Colors.white10,
                    valueColor: AlwaysStoppedAnimation<Color>(SPTheme.accent),
                  ),
                ),
                const SizedBox(height: 6),
                Text('$currencySymbol${fmt.format(saved)} of $currencySymbol${fmt.format(target)}',
                  style: SPTheme.body(context, 12)),
              ],
            ),
          ),
          const SizedBox(width: 16),
          Text('${pct.toStringAsFixed(0)}%',
            style: SPTheme.label(context, 14,
              color: pct >= 100 ? SPTheme.accent : SPTheme.textSecondary(context))),
        ],
      ),
    );
  }
}

class _ErrorState extends StatelessWidget {
  final VoidCallback onRetry;
  const _ErrorState({required this.onRetry});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: EdgeInsets.all(32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.wifi_off_rounded, size: 44, color: SPTheme.textTertiary(context)),
            const SizedBox(height: 16),
            Text('Could not load dashboard', style: SPTheme.label(context, 16)),
            const SizedBox(height: 8),
            Text('Check your connection and try again', style: SPTheme.body(context, 14)),
            const SizedBox(height: 24),
            TextButton(
              onPressed: onRetry,
              child: Text('Retry', style: TextStyle(color: SPTheme.accent)),
            ),
          ],
        ),
      ),
    );
  }
}
