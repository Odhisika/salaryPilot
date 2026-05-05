import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../theme.dart';
import '../providers/app_providers.dart';

class BusinessScreen extends ConsumerStatefulWidget {
  const BusinessScreen({super.key});
  @override
  ConsumerState<BusinessScreen> createState() => _BusinessScreenState();
}

class _BusinessScreenState extends ConsumerState<BusinessScreen> {
  Map<String, dynamic> _selectedFilter = {
    'label': 'All',
    'min': null,
    'max': null
  };

  static const _capitalFilters = [
    {'label': 'All', 'min': null, 'max': null},
    {'label': 'No Capital', 'min': 0, 'max': 0},
    {'label': 'Under \$100', 'min': 1, 'max': 100},
    {'label': '\$100-\$500', 'min': 100, 'max': 500},
    {'label': 'Over \$500', 'min': 500, 'max': 999999},
  ];

  static const _catColors = {
    'Food & Beverage': Color(0xFFEC4899),
    'Technology': Color(0xFF60A5FA),
    'Digital & Online': Color(0xFF6366F1),
    'Beauty & Wellness': Color(0xFFF59E0B),
    'Retail & Trade': Color(0xFF00D46A),
    'Transport & Logistics': Color(0xFFFF6B6B),
    'Education': Color(0xFF34D399),
    'Trade & Import': Color(0xFFF97316),
  };

  @override
  Widget build(BuildContext context) {
    final pathsAsync = ref.watch(businessPathsProvider);
    final selectedFilter = _selectedFilter;

    return Scaffold(
      backgroundColor: SPTheme.bg(context),
      appBar: AppBar(backgroundColor: SPTheme.bg(context), elevation: 0, iconTheme: IconThemeData(color: Colors.white)),
      body: SafeArea(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: EdgeInsets.fromLTRB(24, 24, 24, 16),
            child:
                Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('Start a Business', style: SPTheme.display(context, 26)),
              Text('Practical paths based on your capital',
                  style: SPTheme.body(context, 13)),
              const SizedBox(height: 14),
              Container(
                padding: EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: SPTheme.surface(context),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: SPTheme.divider(context)),
                ),
                child: Row(children: [
                  Icon(Icons.info_outline_rounded,
                      size: 16, color: SPTheme.textSecondary(context)),
                  const SizedBox(width: 10),
                  Expanded(
                      child: Text(
                          'All ideas are tested across Africa. Capital shown in USD equivalent.',
                          style: SPTheme.body(context, 12))),
                ]),
              ),
              const SizedBox(height: 12),
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: _capitalFilters.map((f) {
                    final selected = _selectedFilter == f;
                    return GestureDetector(
                      onTap: () => setState(() => _selectedFilter = f),
                      child: Container(
                        margin: EdgeInsets.only(right: 8),
                        padding: EdgeInsets.symmetric(
                            horizontal: 12, vertical: 7),
                        decoration: BoxDecoration(
                          color: selected
                              ? SPTheme.accent.withOpacity(0.15)
                              : SPTheme.surface(context),
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(
                              color: selected
                                  ? SPTheme.accent.withOpacity(0.4)
                                  : Colors.white12),
                        ),
                        child: Text(f['label'] as String,
                            style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                                color: selected
                                    ? SPTheme.accent
                                    : SPTheme.textSecondary(context))),
                      ),
                    );
                  }).toList(),
                ),
              ),
            ]),
          ),
          Expanded(
            child: pathsAsync.when(
              loading: () => const Center(
                  child: CircularProgressIndicator(
                      color: SPTheme.accent, strokeWidth: 2)),
              error: (_, __) => Center(
                  child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                    Icon(Icons.wifi_off_rounded,
                        size: 40, color: SPTheme.textTertiary(context)),
                    const SizedBox(height: 12),
                    Text('Could not load business paths',
                        style: SPTheme.body(context, 14)),
                    TextButton(
                        onPressed: () => ref.refresh(businessPathsProvider),
                        child: Text('Retry',
                            style: TextStyle(color: SPTheme.accent))),
                  ])),
              data: (paths) {
                final filtered = selectedFilter['min'] == null
                    ? paths
                    : paths.where((p) {
                        final minC =
                            double.tryParse(p['min_capital_usd'].toString()) ??
                                0;
                        final maxC =
                            double.tryParse(p['max_capital_usd'].toString()) ??
                                999999;
                        final filterMin = selectedFilter['min'] as int? ?? 0;
                        final filterMax =
                            selectedFilter['max'] as int? ?? 999999;
                        if (filterMin == 0 && filterMax == 0) return minC == 0;
                        return minC >= filterMin && maxC <= filterMax;
                      }).toList();

                if (filtered.isEmpty)
                  return Center(
                      child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                        Icon(Icons.search_off_rounded,
                            size: 40, color: SPTheme.textTertiary(context)),
                        const SizedBox(height: 12),
                        Text('No paths for this capital range',
                            style: SPTheme.body(context, 14)),
                      ]));

                return RefreshIndicator(
                  color: SPTheme.accent,
                  backgroundColor: SPTheme.surface(context),
                  onRefresh: () async => ref.refresh(businessPathsProvider),
                  child: ListView.builder(
                    padding: EdgeInsets.fromLTRB(24, 0, 24, 24),
                    itemCount: filtered.length,
                    itemBuilder: (_, i) {
                      final p = filtered[i] as Map<String, dynamic>;
                      final catColor =
                          _catColors[p['category']] ?? SPTheme.accent;
                      final minC =
                          double.tryParse(p['min_capital_usd'].toString()) ?? 0;
                      final maxC =
                          double.tryParse(p['max_capital_usd'].toString()) ?? 0;

                      return GestureDetector(
                        onTap: () => Navigator.of(context).push(
                            MaterialPageRoute(
                                builder: (_) =>
                                    _BusinessDetailScreen(path: p))),
                        child: Container(
                          margin: EdgeInsets.only(bottom: 10),
                          padding: EdgeInsets.all(18),
                          decoration: BoxDecoration(
                            color: SPTheme.surface(context),
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(
                                color: Colors.white.withOpacity(0.04)),
                          ),
                          child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(children: [
                                  Container(
                                    padding: EdgeInsets.symmetric(
                                        horizontal: 10, vertical: 4),
                                    decoration: BoxDecoration(
                                      color: catColor.withOpacity(0.12),
                                      borderRadius: BorderRadius.circular(20),
                                      border: Border.all(
                                          color: catColor.withOpacity(0.3)),
                                    ),
                                    child: Text(p['category'] ?? '',
                                        style: TextStyle(
                                            fontSize: 10,
                                            fontWeight: FontWeight.w700,
                                            color: catColor)),
                                  ),
                                  const Spacer(),
                                  Text(
                                      minC == 0
                                          ? 'No capital needed'
                                          : '\$${minC.toStringAsFixed(0)} - \$${maxC.toStringAsFixed(0)}',
                                      style: SPTheme.label(context, 12,
                                          color: SPTheme.accent)),
                                ]),
                                const SizedBox(height: 10),
                                Text(p['title'] ?? '',
                                    style: SPTheme.label(context, 15)),
                                const SizedBox(height: 5),
                                Text(p['description'] ?? '',
                                    style: SPTheme.body(context, 13),
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis),
                                const SizedBox(height: 10),
                                Row(children: [
                                  Icon(
                                      Icons.account_balance_wallet_outlined,
                                      size: 13,
                                      color: SPTheme.textSecondary(context)),
                                  const SizedBox(width: 5),
                                  Text(
                                      'Expected: ${p['expected_income'] ?? ''}',
                                      style: SPTheme.body(context, 12)),
                                ]),
                              ]),
                        ),
                      );
                    },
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

class _BusinessDetailScreen extends StatelessWidget {
  final Map<String, dynamic> path;
  const _BusinessDetailScreen({required this.path});

  @override
  Widget build(BuildContext context) {
    final steps = (path['steps_to_start'] as List? ?? []).cast<String>();
    final skills = (path['skills_needed'] as List? ?? []).cast<String>();
    final risks = (path['risks'] as List? ?? []).cast<String>();
    final tips = (path['tips'] as List? ?? []).cast<String>();
    final minC = double.tryParse(path['min_capital_usd'].toString()) ?? 0;
    final maxC = double.tryParse(path['max_capital_usd'].toString()) ?? 0;

    return Scaffold(
      backgroundColor: SPTheme.bg(context),
      appBar: AppBar(
          backgroundColor: SPTheme.bg(context),
          title: Text('Business Guide', style: SPTheme.label(context, 16))),
      body: SingleChildScrollView(
        padding: EdgeInsets.fromLTRB(24, 8, 24, 40),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(path['title'] ?? '', style: SPTheme.display(context, 24)),
          const SizedBox(height: 8),
          Row(children: [
            _Badge(
                'Capital: ${minC == 0 ? "None" : "\$${minC.toStringAsFixed(0)}-\$${maxC.toStringAsFixed(0)}"}',
                SPTheme.accent),
            const SizedBox(width: 8),
            _Badge('Income: ${path['expected_income'] ?? ''}',
                const Color(0xFF60A5FA)),
          ]),
          const SizedBox(height: 16),
          Text(path['description'] ?? '',
              style: TextStyle(
                  fontSize: 15, color: SPTheme.textPrimary(context), height: 1.7)),
          if (skills.isNotEmpty) ...[
            const SizedBox(height: 24),
            _Section(
                'Skills You Need',
                skills
                    .map((s) => _BulletItem(
                        s, Icons.check_circle_outline_rounded, SPTheme.accent))
                    .toList()),
          ],
          const SizedBox(height: 24),
          Text('Step-by-Step: How to Start', style: SPTheme.label(context, 15)),
          const SizedBox(height: 12),
          ...steps.asMap().entries.map((e) => Container(
                margin: EdgeInsets.only(bottom: 10),
                padding: EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: SPTheme.surface(context),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: Colors.white.withOpacity(0.04)),
                ),
                child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        width: 24,
                        height: 24,
                        decoration: BoxDecoration(
                          color: SPTheme.accent.withOpacity(0.12),
                          shape: BoxShape.circle,
                        ),
                        child: Center(
                            child: Text('${e.key + 1}',
                                style: TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w800,
                                    color: SPTheme.accent))),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                          child: Text(e.value,
                              style: TextStyle(
                                  fontSize: 14,
                                  color: SPTheme.textPrimary(context),
                                  height: 1.5))),
                    ]),
              )),
          if (risks.isNotEmpty) ...[
            const SizedBox(height: 8),
            _Section(
                'Risks to Know',
                risks
                    .map((r) => _BulletItem(
                        r, Icons.warning_amber_rounded, Color(0xFFF59E0B)))
                    .toList()),
          ],
          if (tips.isNotEmpty) ...[
            const SizedBox(height: 16),
            _Section(
                'Success Tips',
                tips
                    .map((t) => _BulletItem(
                        t, Icons.lightbulb_outline_rounded, SPTheme.accent))
                    .toList()),
          ],
        ]),
      ),
    );
  }
}

class _Section extends StatelessWidget {
  final String title;
  final List<Widget> children;
  const _Section(this.title, this.children);
  @override
  Widget build(BuildContext context) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: SPTheme.label(context, 15)),
          const SizedBox(height: 10),
          ...children,
        ],
      );
}

class _BulletItem extends StatelessWidget {
  final String text;
  final IconData icon;
  final Color color;
  const _BulletItem(this.text, this.icon, this.color);
  @override
  Widget build(BuildContext context) => Padding(
        padding: EdgeInsets.only(bottom: 8),
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Icon(icon, size: 15, color: color),
          const SizedBox(width: 8),
          Expanded(child: Text(text, style: SPTheme.body(context, 13))),
        ]),
      );
}

class _Badge extends StatelessWidget {
  final String text;
  final Color color;
  const _Badge(this.text, this.color);
  @override
  Widget build(BuildContext context) => Container(
        padding: EdgeInsets.symmetric(horizontal: 10, vertical: 5),
        decoration: BoxDecoration(
          color: color.withOpacity(0.1),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: color.withOpacity(0.3)),
        ),
        child: Text(text,
            style: TextStyle(
                fontSize: 11, fontWeight: FontWeight.w600, color: color)),
      );
}
