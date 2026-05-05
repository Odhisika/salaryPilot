import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../theme.dart';
import '../providers/app_providers.dart';

class InvestScreen extends ConsumerStatefulWidget {
  const InvestScreen({super.key});
  @override
  ConsumerState<InvestScreen> createState() => _InvestScreenState();
}

class _InvestScreenState extends ConsumerState<InvestScreen> {
  String? _selectedRisk;
  bool _showBookmarked = false;

  static const _riskFilters = [
    {'label': 'All',       'value': null},
    {'label': 'Very Low',  'value': 'very_low'},
    {'label': 'Low',       'value': 'low'},
    {'label': 'Medium',    'value': 'medium'},
    {'label': 'High',      'value': 'high'},
  ];

  static const _riskColors = {
    'very_low': Color(0xFF00D46A),
    'low':      Color(0xFF60A5FA),
    'medium':   Color(0xFFF59E0B),
    'high':     Color(0xFFFF6B6B),
    'very_high':Color(0xFFFF453A),
  };

  @override
  Widget build(BuildContext context) {
    final investAsync = ref.watch(investmentsProvider);
    final bookmarksAsync = ref.watch(bookmarksProvider);

    return Scaffold(
      backgroundColor: SPTheme.bg(context),
      appBar: AppBar(backgroundColor: SPTheme.bg(context), elevation: 0, iconTheme: IconThemeData(color: Colors.white)),
      body: SafeArea(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: EdgeInsets.fromLTRB(24, 24, 24, 0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Investments', style: SPTheme.display(context, 26)),
                Text('Educational guide — learn before you invest', style: SPTheme.body(context, 13)),
                const SizedBox(height: 16),
                // Risk filter chips
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: [
                      // Bookmarked filter
                      GestureDetector(
                        onTap: () => setState(() => _showBookmarked = !_showBookmarked),
                        child: Container(
                          margin: EdgeInsets.only(right: 8),
                          padding: EdgeInsets.symmetric(horizontal: 14, vertical: 7),
                          decoration: BoxDecoration(
                            color: _showBookmarked ? SPTheme.accent.withOpacity(0.15) : SPTheme.surface(context),
                            borderRadius: BorderRadius.circular(20),
                            border: Border.all(
                              color: _showBookmarked ? SPTheme.accent.withOpacity(0.4) : Colors.white12),
                          ),
                          child: Row(children: [
                            Icon(Icons.bookmark_outlined, size: 12,
                              color: _showBookmarked ? SPTheme.accent : SPTheme.textSecondary(context)),
                            const SizedBox(width: 4),
                            Text('Saved', style: TextStyle(
                              fontSize: 12, fontWeight: FontWeight.w600,
                              color: _showBookmarked ? SPTheme.accent : SPTheme.textSecondary(context))),
                          ]),
                        ),
                      ),
                      ..._riskFilters.map((f) {
                        final selected = _selectedRisk == f['value'] && !_showBookmarked;
                        return GestureDetector(
                          onTap: () {
                            setState(() {
                              _selectedRisk = f['value'] as String?;
                              _showBookmarked = false;
                            });
                          },
                          child: Container(
                            margin: EdgeInsets.only(right: 8),
                            padding: EdgeInsets.symmetric(horizontal: 14, vertical: 7),
                            decoration: BoxDecoration(
                              color: selected ? SPTheme.accent : SPTheme.surface(context),
                              borderRadius: BorderRadius.circular(20),
                              border: Border.all(color: selected ? SPTheme.accent : Colors.white12),
                            ),
                            child: Text(f['label'] as String,
                              style: TextStyle(
                                fontSize: 12, fontWeight: FontWeight.w600,
                                color: selected ? Colors.black : SPTheme.textSecondary(context))),
                          ),
                        );
                      }).toList(),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          Expanded(
            child: investAsync.when(
              loading: () => Center(child: CircularProgressIndicator(color: SPTheme.accent, strokeWidth: 2)),
              error: (_, __) => Center(child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                Icon(Icons.wifi_off_rounded, size: 40, color: SPTheme.textTertiary(context)),
                const SizedBox(height: 12),
                Text('Could not load investments', style: SPTheme.body(context, 14)),
                TextButton(onPressed: () => ref.refresh(investmentsProvider),
                  child: Text('Retry', style: TextStyle(color: SPTheme.accent))),
              ])),
              data: (items) {
                return bookmarksAsync.when(
                  loading: () => Center(child: CircularProgressIndicator(color: SPTheme.accent, strokeWidth: 2)),
                  error: (_, __) => const SizedBox.shrink(),
                  data: (bookmarks) {
                    final bookmarkedIds = (bookmarks as List).map((b) => b['id'] as int? ?? b['option']?['id']).whereType<int>().toSet();

                    var filtered = _showBookmarked
                        ? items.where((i) => bookmarkedIds.contains(i['id'] as int?)).toList()
                        : (_selectedRisk == null
                            ? items
                            : items.where((i) => i['risk_level'] == _selectedRisk).toList());

                    if (filtered.isEmpty) return Center(
                      child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                        Icon(_showBookmarked ? Icons.bookmark_border_rounded : Icons.search_off_rounded,
                          size: 40, color: SPTheme.textTertiary(context)),
                        const SizedBox(height: 12),
                        Text(_showBookmarked ? 'No saved investments yet' : 'No investments for this filter',
                          style: SPTheme.body(context, 14)),
                      ]));

                    return RefreshIndicator(
                      color: SPTheme.accent,
                      backgroundColor: SPTheme.surface(context),
                      onRefresh: () async {
                        ref.refresh(investmentsProvider);
                        ref.refresh(bookmarksProvider);
                      },
                      child: ListView.builder(
                        padding: EdgeInsets.fromLTRB(24, 0, 24, 24),
                        itemCount: filtered.length,
                        itemBuilder: (_, i) {
                          final inv = filtered[i] as Map<String, dynamic>;
                          final riskColor = _riskColors[inv['risk_level']] ?? SPTheme.accent;
                          final isBookmarked = bookmarkedIds.contains(inv['id'] as int?);
                          return GestureDetector(
                            onTap: () => _showDetail(inv, isBookmarked),
                            child: Container(
                              margin: EdgeInsets.only(bottom: 10),
                              padding: EdgeInsets.all(18),
                              decoration: BoxDecoration(
                                color: SPTheme.surface(context),
                                borderRadius: BorderRadius.circular(16),
                                border: Border.all(color: SPTheme.divider(context)),
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(children: [
                                    Expanded(child: Text(inv['title'] ?? '', style: SPTheme.label(context, 15))),
                                    const SizedBox(width: 8),
                                    if (isBookmarked)
                                      Icon(Icons.bookmark_rounded, size: 16, color: SPTheme.accent),
                                    const SizedBox(width: 8),
                                    Container(
                                      padding: EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                                      decoration: BoxDecoration(
                                        color: riskColor.withOpacity(0.12),
                                        borderRadius: BorderRadius.circular(20),
                                        border: Border.all(color: riskColor.withOpacity(0.3)),
                                      ),
                                      child: Text(_riskLabel(inv['risk_level']),
                                        style: TextStyle(fontSize: 10, fontWeight: FontWeight.w700, color: riskColor)),
                                    ),
                                  ]),
                                  const SizedBox(height: 6),
                                  Text(inv['category'] ?? '', style: SPTheme.body(context, 12)),
                                  const SizedBox(height: 10),
                                  Row(children: [
                                    _MetaChip(Icons.trending_up_rounded, inv['expected_return'] ?? ''),
                                    const SizedBox(width: 10),
                                    _MetaChip(Icons.attach_money_rounded, 'From \$${inv['min_amount_usd']}'),
                                  ]),
                                  const SizedBox(height: 10),
                                  Text(
                                    (inv['description'] as String? ?? '').length > 100
                                      ? '${(inv['description'] as String).substring(0, 100)}...'
                                      : (inv['description'] as String? ?? ''),
                                    style: SPTheme.body(context, 13)),
                                ],
                              ),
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
        ],
      ),
    ),
    );
  }

  String _riskLabel(String? risk) {
    const map = {'very_low':'Very Low','low':'Low','medium':'Medium','high':'High','very_high':'Very High'};
    return map[risk] ?? risk ?? '';
  }

  void _showDetail(Map<String, dynamic> inv, [bool isBookmarked = false]) {
    showModalBottomSheet(
      context: context,
      backgroundColor: SPTheme.surface(context),
      isScrollControlled: true,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (_) => _InvestDetailSheet(inv: inv, ref: ref, initialBookmarked: isBookmarked),
    );
  }
}

class _MetaChip extends StatelessWidget {
  final IconData icon;
  final String label;
  const _MetaChip(this.icon, this.label);
  @override
  Widget build(BuildContext context) => Row(children: [
    Icon(icon, size: 13, color: SPTheme.textSecondary(context)),
    const SizedBox(width: 4),
    Text(label, style: SPTheme.body(context, 12)),
  ]);
}

class _InvestDetailSheet extends ConsumerStatefulWidget {
  final Map<String, dynamic> inv;
  final WidgetRef ref;
  final bool initialBookmarked;
  const _InvestDetailSheet({required this.inv, required this.ref, this.initialBookmarked = false});
  @override
  ConsumerState<_InvestDetailSheet> createState() => _InvestDetailSheetState();
}

class _InvestDetailSheetState extends ConsumerState<_InvestDetailSheet> {
  late bool _bookmarked;

  @override
  void initState() {
    super.initState();
    _bookmarked = widget.initialBookmarked || widget.inv['is_bookmarked'] == true;
  }

  Future<void> _toggleBookmark() async {
    final api = ref.read(apiServiceProvider);
    final id = widget.inv['id'] as int;
    try {
      if (_bookmarked) {
        await api.unbookmarkInvestment(id);
      } else {
        await api.bookmarkInvestment(id);
      }
      setState(() => _bookmarked = !_bookmarked);
      ref.refresh(bookmarksProvider);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Row(children: [
            Icon(_bookmarked ? Icons.bookmark : Icons.bookmark_border,
              size: 16, color: SPTheme.accent),
            const SizedBox(width: 8),
            Text(_bookmarked ? 'Saved to bookmarks' : 'Removed from bookmarks'),
          ]),
        ));
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text('Failed to update bookmark'),
          backgroundColor: SPTheme.danger));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final inv = widget.inv;
    final pros = (inv['pros'] as List? ?? []).cast<String>();
    final cons = (inv['cons'] as List? ?? []).cast<String>();
    final platforms = (inv['platforms'] as List? ?? []).cast<Map<String, dynamic>>();

    return DraggableScrollableSheet(
      initialChildSize: 0.85, maxChildSize: 0.95, minChildSize: 0.5,
      expand: false,
      builder: (_, ctrl) => SingleChildScrollView(
        controller: ctrl,
        padding: EdgeInsets.fromLTRB(24, 0, 24, 32),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const SizedBox(height: 12),
          Center(child: Container(width: 36, height: 4, decoration: BoxDecoration(
            color: Colors.white12, borderRadius: BorderRadius.circular(2)))),
          const SizedBox(height: 20),
          Row(children: [
            Expanded(child: Text(inv['title'] ?? '', style: SPTheme.headline(context, 18))),
            IconButton(
              onPressed: _toggleBookmark,
              icon: Icon(_bookmarked ? Icons.bookmark_rounded : Icons.bookmark_border_rounded,
                color: _bookmarked ? SPTheme.accent : SPTheme.textSecondary(context), size: 22),
            ),
          ]),
          const SizedBox(height: 4),
          Text(inv['category'] ?? '', style: SPTheme.body(context, 13)),
          const SizedBox(height: 16),
          Row(children: [
            _DetailBadge('Return', inv['expected_return'] ?? ''),
            const SizedBox(width: 10),
            _DetailBadge('Min', '\$${inv['min_amount_usd']}'),
          ]),
          const SizedBox(height: 20),
          Text('About', style: SPTheme.label(context, 14, color: SPTheme.textSecondary(context))),
          const SizedBox(height: 8),
          Text(inv['description'] ?? '', style: SPTheme.body(context, 14)),
          const SizedBox(height: 20),
          Text('How to Start', style: SPTheme.label(context, 14, color: SPTheme.textSecondary(context))),
          const SizedBox(height: 8),
          Text(inv['how_to_start'] ?? '', style: SPTheme.body(context, 14)),
          const SizedBox(height: 20),
          if (pros.isNotEmpty) ...[
            Text('Advantages', style: SPTheme.label(context, 14, color: SPTheme.textSecondary(context))),
            const SizedBox(height: 8),
            ...pros.map((p) => _BulletRow(p, true)),
            const SizedBox(height: 16),
          ],
          if (cons.isNotEmpty) ...[
            Text('Risks & Disadvantages', style: SPTheme.label(context, 14, color: SPTheme.textSecondary(context))),
            const SizedBox(height: 8),
            ...cons.map((c) => _BulletRow(c, false)),
            const SizedBox(height: 16),
          ],
          if (platforms.isNotEmpty) ...[
            Text('Platforms to Explore', style: SPTheme.label(context, 14, color: SPTheme.textSecondary(context))),
            const SizedBox(height: 8),
            ...platforms.map((p) => Container(
              margin: EdgeInsets.only(bottom: 8),
              padding: EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              decoration: BoxDecoration(
                color: SPTheme.surfaceMid(context),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Row(children: [
                Icon(Icons.open_in_new_rounded, size: 14, color: SPTheme.accent),
                const SizedBox(width: 10),
                Text(p['name'] ?? '', style: SPTheme.label(context, 13)),
              ]),
            )),
          ],
        ]),
      ),
    );
  }
}

class _DetailBadge extends StatelessWidget {
  final String label, value;
  const _DetailBadge(this.label, this.value);
  @override
  Widget build(BuildContext context) => Container(
    padding: EdgeInsets.symmetric(horizontal: 12, vertical: 8),
    decoration: BoxDecoration(color: SPTheme.surfaceMid(context), borderRadius: BorderRadius.circular(10)),
    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text(label, style: SPTheme.body(context, 11)),
      const SizedBox(height: 2),
      Text(value, style: SPTheme.label(context, 13, color: SPTheme.accent)),
    ]),
  );
}

class _BulletRow extends StatelessWidget {
  final String text;
  final bool positive;
  const _BulletRow(this.text, this.positive);
  @override
  Widget build(BuildContext context) => Padding(
    padding: EdgeInsets.only(bottom: 6),
    child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Icon(positive ? Icons.check_rounded : Icons.remove_rounded,
        size: 14, color: positive ? SPTheme.accent : Colors.white38),
      const SizedBox(width: 8),
      Expanded(child: Text(text, style: SPTheme.body(context, 13))),
    ]),
  );
}
