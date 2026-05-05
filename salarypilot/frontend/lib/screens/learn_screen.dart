import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../theme.dart';
import '../providers/app_providers.dart';

class LearnScreen extends ConsumerStatefulWidget {
  const LearnScreen({super.key});
  @override
  ConsumerState<LearnScreen> createState() => _LearnScreenState();
}

class _LearnScreenState extends ConsumerState<LearnScreen> {
  String? _selectedCategory;
  final _searchCtrl = TextEditingController();
  bool _showSearch = false;

  static const _categories = [
    {'label': 'All',       'value': null,        'icon': Icons.apps_rounded},
    {'label': 'Budgeting', 'value': 'budgeting', 'icon': Icons.calculate_outlined},
    {'label': 'Saving',    'value': 'saving',    'icon': Icons.savings_outlined},
    {'label': 'Investing', 'value': 'investing', 'icon': Icons.trending_up_rounded},
    {'label': 'Business',  'value': 'business',  'icon': Icons.storefront_outlined},
    {'label': 'Debt',      'value': 'debt',      'icon': Icons.credit_card_outlined},
    {'label': 'Mindset',   'value': 'mindset',   'icon': Icons.lightbulb_outlined},
  ];

  static const _catColors = {
    'budgeting': Color(0xFF6366F1),
    'saving':    Color(0xFF00D46A),
    'investing': Color(0xFFF59E0B),
    'business':  Color(0xFFEC4899),
    'debt':      Color(0xFFFF6B6B),
    'mindset':   Color(0xFF60A5FA),
  };

  @override
  Widget build(BuildContext context) {
    final lessonsAsync  = ref.watch(lessonsProvider);
    final progressAsync = ref.watch(lessonProgressProvider);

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
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text('Learn', style: SPTheme.display(context, 26)),
                    GestureDetector(
                      onTap: () => setState(() => _showSearch = !_showSearch),
                      child: Container(
                        width: 36, height: 36,
                        decoration: BoxDecoration(
                          color: _showSearch ? SPTheme.accent.withOpacity(0.15) : SPTheme.surface(context),
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(
                            color: _showSearch ? SPTheme.accent.withOpacity(0.4) : Colors.white12),
                        ),
                        child: Icon(Icons.search_rounded, size: 18,
                          color: _showSearch ? SPTheme.accent : SPTheme.textSecondary(context)),
                      ),
                    ),
                  ],
                ),
                Text('Build your financial knowledge', style: SPTheme.body(context, 13)),
                const SizedBox(height: 12),
                // Search bar
                if (_showSearch)
                  Container(
                    margin: EdgeInsets.only(bottom: 12),
                    child: TextField(
                      controller: _searchCtrl,
                      onChanged: (_) => setState(() {}),
                      autofocus: true,
                      style: SPTheme.label(context, 14),
                      decoration: InputDecoration(
                        hintText: 'Search lessons...',
                        hintStyle: SPTheme.body(context, 14),
                        prefixIcon: Icon(Icons.search_rounded, size: 18, color: SPTheme.textSecondary(context)),
                        suffixIcon: _searchCtrl.text.isNotEmpty
                          ? IconButton(
                              onPressed: () { _searchCtrl.clear(); setState(() {}); },
                              icon: Icon(Icons.clear_rounded, size: 16, color: SPTheme.textSecondary(context)))
                          : null,
                        filled: true, fillColor: SPTheme.surfaceMid(context),
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
                        focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12),
                          borderSide: BorderSide(color: SPTheme.accent, width: 1.5)),
                        contentPadding: EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                      ),
                    ),
                  ),
                // Progress bar
                progressAsync.when(
                  loading: () => const SizedBox.shrink(),
                  error: (_, __) => const SizedBox.shrink(),
                  data: (p) {
                    final done  = p['completed'] ?? 0;
                    final total = p['total'] ?? 1;
                    final pct   = (p['pct'] ?? 0.0).toDouble();
                    return Container(
                      padding: EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: SPTheme.surface(context),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: SPTheme.divider(context)),
                      ),
                      child: Column(children: [
                        Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                          Text('Your progress', style: SPTheme.label(context, 13)),
                          Text('$done / $total lessons', style: SPTheme.body(context, 12)),
                        ]),
                        const SizedBox(height: 8),
                        ClipRRect(
                          borderRadius: BorderRadius.circular(4),
                          child: LinearProgressIndicator(
                            value: pct / 100,
                            minHeight: 5,
                            backgroundColor: Colors.white10,
                            valueColor: AlwaysStoppedAnimation<Color>(SPTheme.accent),
                          ),
                        ),
                      ]),
                    );
                  },
                ),
                const SizedBox(height: 14),
                // Category filter
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: _categories.map((c) {
                      final selected = _selectedCategory == c['value'];
                      final color = _catColors[c['value']] ?? SPTheme.accent;
                      return GestureDetector(
                        onTap: () => setState(() => _selectedCategory = c['value'] as String?),
                        child: Container(
                          margin: EdgeInsets.only(right: 8),
                          padding: EdgeInsets.symmetric(horizontal: 12, vertical: 7),
                          decoration: BoxDecoration(
                            color: selected ? color.withOpacity(0.15) : SPTheme.surface(context),
                            borderRadius: BorderRadius.circular(20),
                            border: Border.all(
                              color: selected ? color.withOpacity(0.4) : Colors.white12),
                          ),
                          child: Row(children: [
                            Icon(c['icon'] as IconData, size: 13,
                              color: selected ? color : SPTheme.textSecondary(context)),
                            const SizedBox(width: 5),
                            Text(c['label'] as String, style: TextStyle(
                              fontSize: 12, fontWeight: FontWeight.w600,
                              color: selected ? color : SPTheme.textSecondary(context))),
                          ]),
                        ),
                      );
                    }).toList(),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          Expanded(
            child: lessonsAsync.when(
              loading: () => Center(child: CircularProgressIndicator(color: SPTheme.accent, strokeWidth: 2)),
              error: (_, __) => Center(child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                Icon(Icons.wifi_off_rounded, size: 40, color: SPTheme.textTertiary(context)),
                const SizedBox(height: 12),
                Text('Could not load lessons', style: SPTheme.body(context, 14)),
                TextButton(onPressed: () => ref.refresh(lessonsProvider),
                  child: Text('Retry', style: TextStyle(color: SPTheme.accent))),
              ])),
              data: (lessons) {
                var filtered = _selectedCategory == null
                  ? lessons
                  : lessons.where((l) => l['category'] == _selectedCategory).toList();

                // Apply search filter
                if (_searchCtrl.text.isNotEmpty) {
                  final query = _searchCtrl.text.toLowerCase();
                  filtered = filtered.where((l) =>
                    (l['title'] as String? ?? '').toLowerCase().contains(query) ||
                    (l['summary'] as String? ?? '').toLowerCase().contains(query)
                  ).toList();
                }

                if (filtered.isEmpty) return Center(
                  child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                    Icon(_searchCtrl.text.isNotEmpty ? Icons.search_off_rounded : Icons.menu_book_outlined,
                      size: 40, color: SPTheme.textTertiary(context)),
                    const SizedBox(height: 12),
                    Text(
                      _searchCtrl.text.isNotEmpty
                        ? 'No lessons match "${_searchCtrl.text}"'
                        : 'No lessons in this category yet',
                      style: SPTheme.body(context, 14)),
                  ]));

                return RefreshIndicator(
                  color: SPTheme.accent,
                  backgroundColor: SPTheme.surface(context),
                  onRefresh: () async {
                    ref.refresh(lessonsProvider);
                    ref.refresh(lessonProgressProvider);
                  },
                  child: ListView.builder(
                    padding: EdgeInsets.fromLTRB(24, 0, 24, 24),
                    itemCount: filtered.length,
                    itemBuilder: (_, i) {
                      final lesson = filtered[i] as Map<String, dynamic>;
                      final catColor = _catColors[lesson['category']] ?? SPTheme.accent;
                      final done    = lesson['is_completed'] == true;
                      return GestureDetector(
                        onTap: () => _openLesson(lesson),
                        child: Container(
                          margin: EdgeInsets.only(bottom: 10),
                          padding: EdgeInsets.all(18),
                          decoration: BoxDecoration(
                            color: SPTheme.surface(context),
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(
                              color: done
                                ? SPTheme.accent.withOpacity(0.25)
                                : Colors.white.withOpacity(0.04)),
                          ),
                          child: Row(children: [
                            Container(
                              width: 40, height: 40,
                              decoration: BoxDecoration(
                                color: done
                                  ? SPTheme.accent.withOpacity(0.12)
                                  : catColor.withOpacity(0.1),
                                borderRadius: BorderRadius.circular(11),
                              ),
                              child: Icon(
                                done ? Icons.check_rounded : Icons.menu_book_outlined,
                                size: 18,
                                color: done ? SPTheme.accent : catColor),
                            ),
                            const SizedBox(width: 14),
                            Expanded(child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(lesson['title'] ?? '', style: SPTheme.label(context, 14)),
                                const SizedBox(height: 3),
                                Text(lesson['summary'] ?? '',
                                  style: SPTheme.body(context, 12),
                                  maxLines: 2, overflow: TextOverflow.ellipsis),
                              ],
                            )),
                            const SizedBox(width: 10),
                            Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
                              if (done)
                                Icon(Icons.check_circle_rounded, size: 16, color: SPTheme.accent)
                              else
                                Text('${lesson['read_time']} min', style: SPTheme.body(context, 11)),
                              const SizedBox(height: 4),
                              Icon(Icons.chevron_right_rounded,
                                size: 16, color: SPTheme.textTertiary(context)),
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

  void _openLesson(Map<String, dynamic> lesson) {
    Navigator.of(context).push(MaterialPageRoute(
      builder: (_) => _LessonDetailScreen(lesson: lesson, ref: ref)));
  }
}

class _LessonDetailScreen extends ConsumerStatefulWidget {
  final Map<String, dynamic> lesson;
  final WidgetRef ref;
  const _LessonDetailScreen({required this.lesson, required this.ref});
  @override
  ConsumerState<_LessonDetailScreen> createState() => _LessonDetailScreenState();
}

class _LessonDetailScreenState extends ConsumerState<_LessonDetailScreen> {
  bool _completed = false;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _completed = widget.lesson['is_completed'] == true;
  }

  Future<void> _markComplete() async {
    setState(() => _saving = true);
    try {
      await ref.read(apiServiceProvider).completeLesson(widget.lesson['id'] as int);
      ref.refresh(lessonsProvider);
      ref.refresh(lessonProgressProvider);
      setState(() { _completed = true; });
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Row(children: [
            Icon(Icons.check_circle_rounded, size: 16, color: SPTheme.accent),
            const SizedBox(width: 8),
            Text('Lesson completed! 🎉'),
          ]),
        ));
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text('Failed to mark complete'),
          backgroundColor: SPTheme.danger));
      }
    }
    finally { if (mounted) setState(() => _saving = false); }
  }

  @override
  Widget build(BuildContext context) {
    final lesson = widget.lesson;
    return Scaffold(
      backgroundColor: SPTheme.bg(context),
      appBar: AppBar(
        backgroundColor: SPTheme.bg(context),
        title: Text(lesson['category'] ?? '', style: SPTheme.body(context, 13)),
        actions: [
          if (!_completed)
            TextButton(
              onPressed: _saving ? null : _markComplete,
              child: _saving
                ? const SizedBox(width: 16, height: 16,
                    child: CircularProgressIndicator(strokeWidth: 2, color: SPTheme.accent))
                : Text('Mark done', style: TextStyle(color: SPTheme.accent, fontSize: 13)),
            ),
          if (_completed)
            Padding(
              padding: EdgeInsets.only(right: 16),
              child: Icon(Icons.check_circle_rounded, color: SPTheme.accent, size: 20)),
        ],
      ),
      body: SingleChildScrollView(
        padding: EdgeInsets.fromLTRB(24, 8, 24, 40),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(lesson['title'] ?? '', style: SPTheme.display(context, 24)),
          const SizedBox(height: 6),
          Row(children: [
            Icon(Icons.access_time_rounded, size: 13, color: SPTheme.textSecondary(context)),
            const SizedBox(width: 5),
            Text('${lesson['read_time']} minute read', style: SPTheme.body(context, 12)),
          ]),
          const SizedBox(height: 24),
          Text(lesson['content'] ?? '',
            style: TextStyle(fontSize: 15, color: SPTheme.textPrimary(context), height: 1.7)),
          const SizedBox(height: 28),
          Container(
            padding: EdgeInsets.all(18),
            decoration: BoxDecoration(
              color: SPTheme.accent.withOpacity(0.08),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: SPTheme.accent.withOpacity(0.25)),
            ),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [
                Icon(Icons.bolt_rounded, size: 16, color: SPTheme.accent),
                const SizedBox(width: 8),
                Text('Action Step', style: SPTheme.label(context, 13, color: SPTheme.accent)),
              ]),
              const SizedBox(height: 8),
              Text(lesson['action_step'] ?? '',
                style: TextStyle(fontSize: 14, color: SPTheme.textPrimary(context), height: 1.5)),
            ]),
          ),
          const SizedBox(height: 24),
          if (!_completed)
            SPButton(label: 'Mark as Complete', onPressed: _markComplete, loading: _saving),
          if (_completed)
            Container(
              width: double.infinity,
              padding: EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: SPTheme.accent.withOpacity(0.1),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: SPTheme.accent.withOpacity(0.3)),
              ),
              child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                Icon(Icons.check_circle_rounded, color: SPTheme.accent, size: 18),
                const SizedBox(width: 8),
                Text('Lesson completed', style: SPTheme.label(context, 14, color: SPTheme.accent)),
              ]),
            ),
        ]),
      ),
    );
  }
}
