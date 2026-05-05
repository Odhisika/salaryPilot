import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../theme.dart';
import '../providers/app_providers.dart';

class AdvisorScreen extends ConsumerStatefulWidget {
  const AdvisorScreen({super.key});
  @override
  ConsumerState<AdvisorScreen> createState() => _AdvisorScreenState();
}

class _AdvisorScreenState extends ConsumerState<AdvisorScreen> {
  final _ctrl       = TextEditingController();
  final _scrollCtrl = ScrollController();
  List<Map<String, String>> _messages = [];
  bool _loading = false;
  bool _historyLoaded = false;

  static const _suggestions = [
    'How should I invest my savings?',
    'How do I build an emergency fund?',
    'What business can I start with \$200?',
    'How do I get out of debt faster?',
    'Should I invest in T-bills or mutual funds?',
    'How do I save when my income is irregular?',
  ];

  @override
  void initState() {
    super.initState();
    _loadHistory();
  }

  Future<void> _loadHistory() async {
    try {
      final history = await ref.read(apiServiceProvider).getChatHistory();
      setState(() {
        _messages = history.map<Map<String, String>>((m) => {
          'role': m['role'] as String,
          'content': m['content'] as String,
        }).toList();
        _historyLoaded = true;
      });
      _scrollToBottom();
    } catch (_) {
      setState(() => _historyLoaded = true);
    }
  }

  Future<void> _send([String? preset]) async {
    final text = (preset ?? _ctrl.text).trim();
    if (text.isEmpty || _loading) return;

    setState(() {
      _messages.add({'role': 'user', 'content': text});
      _loading = true;
    });
    _ctrl.clear();
    _scrollToBottom();

    try {
      final reply = await ref.read(apiServiceProvider).sendChatMessage(text);
      setState(() => _messages.add({'role': 'assistant', 'content': reply}));
    } catch (_) {
      setState(() => _messages.add({
        'role': 'assistant',
        'content': 'I could not connect. Please check your internet and try again.',
      }));
    } finally {
      if (mounted) setState(() => _loading = false);
      _scrollToBottom();
    }
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollCtrl.hasClients) {
        _scrollCtrl.animateTo(
          _scrollCtrl.position.maxScrollExtent,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOut,
        );
      }
    });
  }

  Future<void> _clearChat() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        backgroundColor: SPTheme.surface(context),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Text('Clear conversation', style: SPTheme.headline(context, 16)),
        content: Text('This will delete your entire chat history.', style: SPTheme.body(context, 14)),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false),
            child: Text('Cancel', style: TextStyle(color: SPTheme.textSecondary(context)))),
          TextButton(onPressed: () => Navigator.pop(context, true),
            child: Text('Clear', style: TextStyle(color: SPTheme.danger))),
        ],
      ),
    );
    if (confirmed == true) {
      await ref.read(apiServiceProvider).clearChat();
      setState(() => _messages.clear());
    }
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Column(
        children: [
          // Header
          Padding(
            padding: EdgeInsets.fromLTRB(24, 20, 16, 0),
            child: Row(children: [
              Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text('AI Advisor', style: SPTheme.display(context, 24)),
                Text('Your personal finance guide', style: SPTheme.body(context, 13)),
              ])),
              if (_messages.isNotEmpty)
                IconButton(
                  onPressed: _clearChat,
                  icon: Icon(Icons.delete_outline_rounded,
                    size: 20, color: SPTheme.textSecondary(context)),
                ),
            ]),
          ),

          // Chat area
          Expanded(
            child: !_historyLoaded
              ? Center(child: CircularProgressIndicator(color: SPTheme.accent, strokeWidth: 2))
              : _messages.isEmpty
                ? _EmptyState(onSuggestion: _send, suggestions: _suggestions)
                : ListView.builder(
                    controller: _scrollCtrl,
                    padding: EdgeInsets.fromLTRB(16, 16, 16, 16),
                    itemCount: _messages.length + (_loading ? 1 : 0),
                    itemBuilder: (_, i) {
                      if (i == _messages.length) return const _TypingIndicator();
                      final msg = _messages[i];
                      return _ChatBubble(
                        role: msg['role']!,
                        content: msg['content']!,
                      );
                    },
                  ),
          ),

          // Input bar
          Container(
            padding: EdgeInsets.fromLTRB(16, 8, 16, 16),
            decoration: BoxDecoration(
              border: Border(top: BorderSide(color: SPTheme.divider(context))),
            ),
            child: Row(children: [
              Expanded(
                child: TextField(
                  controller: _ctrl,
                  style: SPTheme.label(context, 14),
                  maxLines: 3,
                  minLines: 1,
                  textInputAction: TextInputAction.send,
                  onSubmitted: (_) => _send(),
                  decoration: InputDecoration(
                    hintText: 'Ask anything about money...',
                    hintStyle: SPTheme.body(context, 14),
                    filled: true,
                    fillColor: SPTheme.surface(context),
                    contentPadding: EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                      borderSide: BorderSide.none),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                      borderSide: BorderSide(color: SPTheme.accent, width: 1.5)),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              GestureDetector(
                onTap: _loading ? null : () => _send(),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  width: 44, height: 44,
                  decoration: BoxDecoration(
                    color: _loading ? SPTheme.surfaceMid(context) : SPTheme.accent,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: _loading
                    ? const Center(child: SizedBox(width: 18, height: 18,
                        child: CircularProgressIndicator(strokeWidth: 2, color: Colors.black)))
                    : Icon(Icons.send_rounded, color: Colors.black, size: 18),
                ),
              ),
            ]),
          ),
        ],
      ),
    );
  }

  @override
  void dispose() {
    _ctrl.dispose();
    _scrollCtrl.dispose();
    super.dispose();
  }
}

class _ChatBubble extends StatelessWidget {
  final String role, content;
  const _ChatBubble({required this.role, required this.content});

  @override
  Widget build(BuildContext context) {
    final isUser = role == 'user';
    return Align(
      alignment: isUser ? Alignment.centerRight : Alignment.centerLeft,
      child: GestureDetector(
        onLongPress: () => Clipboard.setData(ClipboardData(text: content)),
        child: Container(
          margin: EdgeInsets.only(bottom: 12),
          padding: EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          constraints: BoxConstraints(
            maxWidth: MediaQuery.of(context).size.width * 0.78),
          decoration: BoxDecoration(
            color: isUser ? SPTheme.accent : SPTheme.surface(context),
            borderRadius: BorderRadius.only(
              topLeft:     const Radius.circular(16),
              topRight:    const Radius.circular(16),
              bottomLeft:  Radius.circular(isUser ? 16 : 4),
              bottomRight: Radius.circular(isUser ? 4 : 16),
            ),
            border: isUser ? null : Border.all(color: SPTheme.divider(context)),
          ),
          child: Text(content,
            style: TextStyle(
              fontSize: 14, height: 1.5,
              color: isUser ? Colors.black : SPTheme.textPrimary(context),
            )),
        ),
      ),
    );
  }
}

class _TypingIndicator extends StatefulWidget {
  const _TypingIndicator();
  @override
  State<_TypingIndicator> createState() => _TypingIndicatorState();
}

class _TypingIndicatorState extends State<_TypingIndicator> with SingleTickerProviderStateMixin {
  late AnimationController _ctrl;
  late Animation<double> _anim;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(vsync: this, duration: const Duration(milliseconds: 800))
      ..repeat(reverse: true);
    _anim = Tween<double>(begin: 0.3, end: 1.0).animate(_ctrl);
  }

  @override
  void dispose() { _ctrl.dispose(); super.dispose(); }

  @override
  Widget build(BuildContext context) => Align(
    alignment: Alignment.centerLeft,
    child: Container(
      margin: EdgeInsets.only(bottom: 12),
      padding: EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      decoration: BoxDecoration(
        color: SPTheme.surface(context),
        borderRadius: BorderRadius.only(
          topLeft: Radius.circular(16), topRight: Radius.circular(16),
          bottomRight: Radius.circular(16), bottomLeft: Radius.circular(4)),
        border: Border.all(color: SPTheme.divider(context)),
      ),
      child: FadeTransition(
        opacity: _anim,
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          _dot(), const SizedBox(width: 4), _dot(), const SizedBox(width: 4), _dot(),
        ]),
      ),
    ),
  );

  Widget _dot() => Container(width: 6, height: 6,
    decoration: BoxDecoration(color: SPTheme.textSecondary(context), shape: BoxShape.circle));
}

class _EmptyState extends StatelessWidget {
  final Function(String) onSuggestion;
  final List<String> suggestions;
  const _EmptyState({required this.onSuggestion, required this.suggestions});

  @override
  Widget build(BuildContext context) => SingleChildScrollView(
    padding: EdgeInsets.fromLTRB(24, 24, 24, 24),
    child: Column(children: [
      Container(
        width: 64, height: 64,
        decoration: BoxDecoration(
          color: SPTheme.accent.withOpacity(0.1),
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: SPTheme.accent.withOpacity(0.25)),
        ),
        child: Icon(Icons.auto_awesome_rounded, size: 28, color: SPTheme.accent),
      ),
      const SizedBox(height: 16),
      Text('Your AI Financial Advisor', style: SPTheme.headline(context, 17)),
      const SizedBox(height: 6),
      Text(
        'Ask me anything about saving, investing, starting a business, or managing money in Africa.',
        textAlign: TextAlign.center, style: SPTheme.body(context, 14)),
      const SizedBox(height: 28),
      Text('SUGGESTED QUESTIONS', style: SPTheme.caps(context, 10)),
      const SizedBox(height: 12),
      ...suggestions.map((s) => GestureDetector(
        onTap: () => onSuggestion(s),
        child: Container(
          width: double.infinity,
          margin: EdgeInsets.only(bottom: 8),
          padding: EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          decoration: BoxDecoration(
            color: SPTheme.surface(context),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: SPTheme.divider(context)),
          ),
          child: Row(children: [
            Expanded(child: Text(s, style: SPTheme.label(context, 14))),
            Icon(Icons.arrow_forward_rounded, size: 15, color: SPTheme.textSecondary(context)),
          ]),
        ),
      )),
    ]),
  );
}
