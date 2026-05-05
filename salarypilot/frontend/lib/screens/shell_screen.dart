import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../theme.dart';
import 'home_screen.dart';
import 'plan_screen.dart';
import 'goals_screen.dart';
import 'invest_screen.dart';
import 'learn_screen.dart';
import 'business_screen.dart';
import 'advisor_screen.dart';
import 'profile_screen.dart';
import 'income_log_screen.dart';
import 'expense_log_screen.dart';

class ShellScreen extends ConsumerStatefulWidget {
  const ShellScreen({super.key});
  @override
  ConsumerState<ShellScreen> createState() => _ShellScreenState();
}

class _ShellScreenState extends ConsumerState<ShellScreen> {
  int _index = 0;

  // Main bottom nav destinations
  static const _screens = [
    HomeScreen(),
    _ExploreTab(),
    AdvisorScreen(),
    ProfileScreen(),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: SPTheme.bg(context),
      body: IndexedStack(index: _index, children: _screens),
      bottomNavigationBar: Container(
        decoration: BoxDecoration(
          border: Border(top: BorderSide(color: SPTheme.divider(context), width: 1))),
        child: NavigationBar(
          selectedIndex: _index,
          onDestinationSelected: (i) => setState(() => _index = i),
          destinations: const [
            NavigationDestination(
              icon: Icon(Icons.home_outlined),
              selectedIcon: Icon(Icons.home_rounded),
              label: 'Home'),
            NavigationDestination(
              icon: Icon(Icons.explore_outlined),
              selectedIcon: Icon(Icons.explore_rounded),
              label: 'Explore'),
            NavigationDestination(
              icon: Icon(Icons.auto_awesome_outlined),
              selectedIcon: Icon(Icons.auto_awesome_rounded),
              label: 'Advisor'),
            NavigationDestination(
              icon: Icon(Icons.person_outline_rounded),
              selectedIcon: Icon(Icons.person_rounded),
              label: 'Profile'),
          ],
        ),
      ),
    );
  }
}

/// Explore tab — grid launcher for Plan, Goals, Invest, Learn, Business, Income Log
class _ExploreTab extends ConsumerStatefulWidget {
  const _ExploreTab();

  @override
  ConsumerState<_ExploreTab> createState() => _ExploreTabState();
}

class _ExploreTabState extends ConsumerState<_ExploreTab> {
  final TextEditingController _searchCtrl = TextEditingController();
  bool _isSearching = false;
  String _query = '';

  final List<_FeatureData> _allFeatures = [
    _FeatureData(
      icon: Icons.account_balance_wallet_outlined,
      title: 'Financial Plan',
      subtitle: 'Smart budget allocation & breakdown',
      color: const Color(0xFF6366F1),
      size: _CardSize.wide,
      screen: const PlanScreen(),
    ),
    _FeatureData(
      icon: Icons.ads_click_rounded,
      title: 'Goals',
      subtitle: 'Track savings',
      color: const Color(0xFF00D46A),
      size: _CardSize.standard,
      screen: const GoalsScreen(),
    ),
    _FeatureData(
      icon: Icons.show_chart_rounded,
      title: 'Invest',
      subtitle: 'Wealth guide',
      color: const Color(0xFFF59E0B),
      size: _CardSize.standard,
      screen: const InvestScreen(),
    ),
    _FeatureData(
      icon: Icons.business_center_outlined,
      title: 'Business Center',
      subtitle: 'Launch and scale your ventures',
      color: const Color(0xFFEC4899),
      size: _CardSize.wide,
      screen: const BusinessScreen(),
    ),
    _FeatureData(
      icon: Icons.school_outlined,
      title: 'Learn',
      subtitle: 'Academy',
      color: const Color(0xFF60A5FA),
      size: _CardSize.standard,
      screen: const LearnScreen(),
    ),
    _FeatureData(
      icon: Icons.add_chart_outlined,
      title: 'Income',
      subtitle: 'Earnings',
      color: const Color(0xFFFF6B6B),
      size: _CardSize.standard,
      screen: const IncomeLogScreen(),
    ),
    _FeatureData(
      icon: Icons.payments_outlined,
      title: 'Expenses Log',
      subtitle: 'Transaction tracking & analytics',
      color: const Color(0xFFF97316),
      size: _CardSize.wide,
      screen: const DailyExpenseLogScreen(),
    ),
  ];

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final filtered = _allFeatures.where((f) {
      final t = f.title.toLowerCase();
      final s = f.subtitle.toLowerCase();
      final q = _query.toLowerCase();
      return t.contains(q) || s.contains(q);
    }).toList();

    return Scaffold(
      backgroundColor: SPTheme.bg(context),
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Header section
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 24, 20, 0),
              child: AnimatedCrossFade(
                duration: const Duration(milliseconds: 200),
                crossFadeState: _isSearching ? CrossFadeState.showSecond : CrossFadeState.showFirst,
                firstChild: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Explore', style: SPTheme.display(context, 32)),
                        const SizedBox(height: 4),
                        Text('Financial Command Center', style: SPTheme.body(context, 14)),
                      ],
                    ),
                    _HeaderAction(
                      icon: Icons.search_rounded,
                      onTap: () => setState(() => _isSearching = true),
                    ),
                  ],
                ),
                secondChild: Container(
                  height: 60,
                  decoration: BoxDecoration(
                    color: SPTheme.surfaceMid(context),
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: TextField(
                    controller: _searchCtrl,
                    autofocus: true,
                    style: SPTheme.label(context, 16),
                    onChanged: (v) => setState(() => _query = v),
                    decoration: InputDecoration(
                      hintText: 'Search features...',
                      hintStyle: SPTheme.body(context, 14, color: SPTheme.textTertiary(context)),
                      prefixIcon: Icon(Icons.search_rounded, color: SPTheme.accent, size: 20),
                      suffixIcon: IconButton(
                        icon: const Icon(Icons.close_rounded, size: 20),
                        onPressed: () {
                          setState(() {
                            _isSearching = false;
                            _query = '';
                            _searchCtrl.clear();
                          });
                        },
                      ),
                      border: InputBorder.none,
                      contentPadding: const EdgeInsets.symmetric(vertical: 18),
                    ),
                  ),
                ),
              ),
            ),

            const SizedBox(height: 24),

            // Bento Box Grid
            Expanded(
              child: filtered.isEmpty
                ? _NoResults(query: _query)
                : SingleChildScrollView(
                    physics: const BouncingScrollPhysics(),
                    padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 0),
                    child: Column(
                      children: [
                        // We use a custom layout for the filtered list to keep the Bento feel if possible,
                        // but if filtered, a simple list might be better or just the same structure.
                        // Let's use a smart layout that adjusts.
                        ..._buildFeatureGrid(filtered),
                        const SizedBox(height: 40),
                      ],
                    ),
                  ),
            ),
          ],
        ),
      ),
    );
  }

  List<Widget> _buildFeatureGrid(List<_FeatureData> items) {
    List<Widget> widgets = [];
    
    // If we are searching, we show all cards as wide for easier scannability
    if (_query.isNotEmpty) {
      for (int i = 0; i < items.length; i++) {
        widgets.add(
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: _FeatureCard(
              icon: items[i].icon,
              title: items[i].title,
              subtitle: items[i].subtitle,
              color: items[i].color,
              size: _CardSize.wide,
              onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => items[i].screen)),
            ),
          )
        );
      }
      return widgets;
    }

    // Default Bento Layout
    // We group them into rows manually for the "senior" look
    // Row 1: Plan (Wide)
    final plan = items.where((f) => f.title == 'Financial Plan').firstOrNull;
    if (plan != null) widgets.add(_FeatureItem(plan));

    // Row 2: Goals & Invest
    final goals = items.where((f) => f.title == 'Goals').firstOrNull;
    final invest = items.where((f) => f.title == 'Invest').firstOrNull;
    if (goals != null || invest != null) {
      widgets.add(const SizedBox(height: 12));
      widgets.add(Row(
        children: [
          if (goals != null) Expanded(child: _FeatureCard(icon: goals.icon, title: goals.title, subtitle: goals.subtitle, color: goals.color, onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => goals.screen)))),
          if (goals != null && invest != null) const SizedBox(width: 12),
          if (invest != null) Expanded(child: _FeatureCard(icon: invest.icon, title: invest.title, subtitle: invest.subtitle, color: invest.color, onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => invest.screen)))),
        ],
      ));
    }

    // Row 3: Business (Wide)
    final business = items.where((f) => f.title == 'Business Center').firstOrNull;
    if (business != null) {
      widgets.add(const SizedBox(height: 12));
      widgets.add(_FeatureItem(business));
    }

    // Row 4: Learn & Income
    final learn = items.where((f) => f.title == 'Learn').firstOrNull;
    final income = items.where((f) => f.title == 'Income').firstOrNull;
    if (learn != null || income != null) {
      widgets.add(const SizedBox(height: 12));
      widgets.add(Row(
        children: [
          if (learn != null) Expanded(child: _FeatureCard(icon: learn.icon, title: learn.title, subtitle: learn.subtitle, color: learn.color, onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => learn.screen)))),
          if (learn != null && income != null) const SizedBox(width: 12),
          if (income != null) Expanded(child: _FeatureCard(icon: income.icon, title: income.title, subtitle: income.subtitle, color: income.color, onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => income.screen)))),
        ],
      ));
    }

    // Row 5: Expense (Wide)
    final expense = items.where((f) => f.title == 'Expenses Log').firstOrNull;
    if (expense != null) {
      widgets.add(const SizedBox(height: 12));
      widgets.add(_FeatureItem(expense));
    }

    return widgets;
  }

  Widget _FeatureItem(_FeatureData f) {
    return _FeatureCard(
      icon: f.icon,
      title: f.title,
      subtitle: f.subtitle,
      color: f.color,
      size: f.size,
      onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => f.screen)),
    );
  }
}

class _FeatureData {
  final IconData icon;
  final String title, subtitle;
  final Color color;
  final _CardSize size;
  final Widget screen;

  const _FeatureData({
    required this.icon, required this.title, required this.subtitle,
    required this.color, required this.size, required this.screen,
  });
}

class _NoResults extends StatelessWidget {
  final String query;
  const _NoResults({required this.query});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.search_off_rounded, size: 64, color: SPTheme.textTertiary(context)),
          const SizedBox(height: 16),
          Text('No results for "$query"', style: SPTheme.label(context, 16)),
          const SizedBox(height: 8),
          Text('Try searching for something else', style: SPTheme.body(context, 14)),
        ],
      ),
    );
  }
}

class _HeaderAction extends StatelessWidget {
  final IconData icon;
  final VoidCallback onTap;
  const _HeaderAction({required this.icon, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 44, height: 44,
        decoration: BoxDecoration(
          color: SPTheme.surfaceMid(context),
          borderRadius: BorderRadius.circular(14),
        ),
        child: Icon(icon, color: SPTheme.textSecondary(context), size: 20),
      ),
    );
  }
}

enum _CardSize { standard, wide, tall }

class _FeatureCard extends StatefulWidget {
  final IconData icon;
  final String title, subtitle;
  final Color color;
  final VoidCallback onTap;
  final _CardSize size;

  const _FeatureCard({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.color,
    required this.onTap,
    this.size = _CardSize.standard,
  });

  @override
  State<_FeatureCard> createState() => _FeatureCardState();
}

class _FeatureCardState extends State<_FeatureCard> with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _scaleAnimation;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(vsync: this, duration: const Duration(milliseconds: 100));
    _scaleAnimation = Tween<double>(begin: 1.0, end: 0.96).animate(
      CurvedAnimation(parent: _controller, curve: Curves.easeInOut),
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isWide = widget.size == _CardSize.wide;
    
    return GestureDetector(
      onTapDown: (_) => _controller.forward(),
      onTapUp: (_) => _controller.reverse(),
      onTapCancel: () => _controller.reverse(),
      onTap: widget.onTap,
      child: ScaleTransition(
        scale: _scaleAnimation,
        child: Container(
          width: double.infinity,
          height: isWide ? 100 : 150,
          clipBehavior: Clip.antiAlias,
          decoration: BoxDecoration(
            color: SPTheme.surface(context),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: SPTheme.divider(context), width: 1),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.02),
                blurRadius: 10,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Stack(
            children: [
              // Subtle corner accent
              Positioned(
                top: 0, right: 0,
                child: Container(
                  width: 40, height: 40,
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topRight,
                      end: Alignment.bottomLeft,
                      colors: [
                        widget.color.withOpacity(0.1),
                        Colors.transparent,
                      ],
                    ),
                  ),
                ),
              ),

              // Content
              Padding(
                padding: const EdgeInsets.all(20),
                child: isWide 
                  ? Row(
                      children: [
                        _IconBox(icon: widget.icon, color: widget.color),
                        const SizedBox(width: 16),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Text(widget.title, style: SPTheme.label(context, 16, weight: FontWeight.w700)),
                              const SizedBox(height: 2),
                              Text(widget.subtitle, style: SPTheme.body(context, 12, color: SPTheme.textSecondary(context)), maxLines: 1, overflow: TextOverflow.ellipsis),
                            ],
                          ),
                        ),
                        Icon(Icons.arrow_forward_ios_rounded, color: SPTheme.textTertiary(context), size: 14),
                      ],
                    )
                  : Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _IconBox(icon: widget.icon, color: widget.color),
                        const Spacer(),
                        Text(widget.title, style: SPTheme.label(context, 15, weight: FontWeight.w700)),
                        const SizedBox(height: 4),
                        Text(widget.subtitle, 
                          style: SPTheme.body(context, 11, color: SPTheme.textSecondary(context)), 
                          maxLines: 2, 
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _IconBox extends StatelessWidget {
  final IconData icon;
  final Color color;
  const _IconBox({required this.icon, required this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 48, height: 48,
      decoration: BoxDecoration(
        color: color.withOpacity(0.12),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Icon(icon, color: color, size: 24),
    );
  }
}
