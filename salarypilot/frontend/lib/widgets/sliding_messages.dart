import 'dart:async';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';
import '../theme.dart';

class SlidingMessages extends StatefulWidget {
  final List<String> messages;
  final String fallbackAdvice;
  final String inviteLink;

  const SlidingMessages({
    super.key,
    required this.messages,
    required this.fallbackAdvice,
    this.inviteLink = 'https://salarypilot.app/download',
  });

  @override
  State<SlidingMessages> createState() => _SlidingMessagesState();
}

class _SlidingMessagesState extends State<SlidingMessages> with SingleTickerProviderStateMixin {
  late PageController _pageController;
  late Timer _timer;
  int _currentIndex = 0;
  late AnimationController _bgController;

  @override
  void initState() {
    super.initState();
    _pageController = PageController();
    
    // Auto-slide every 30 seconds
    _timer = Timer.periodic(const Duration(seconds: 30), (timer) {
      if (!mounted) return;
      if (widget.messages.length <= 1 && widget.messages.isEmpty) return;
      
      final displayCount = widget.messages.isEmpty ? 1 : widget.messages.length;
      final nextIndex = (_currentIndex + 1) % displayCount;
      
      _pageController.animateToPage(
        nextIndex,
        duration: const Duration(milliseconds: 800),
        curve: Curves.easeInOutCubic,
      );
    });

    // Background animation controller
    _bgController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 15),
    )..repeat();
  }

  @override
  void dispose() {
    _timer.cancel();
    _pageController.dispose();
    _bgController.dispose();
    super.dispose();
  }

  Future<void> _shareToWhatsApp(String message, String inviteLink) async {
    final shareText = '$message\n\n'
        '💰 Track your salary and build wealth with SalaryPilot!\n'
        'Download free: $inviteLink';
    
    final encodedText = Uri.encodeComponent(shareText);
    final whatsappUrl = 'whatsapp://send?text=$encodedText';
    
    try {
      final uri = Uri.parse(whatsappUrl);
      if (await canLaunchUrl(uri)) {
        await launchUrl(uri, mode: LaunchMode.externalApplication);
      } else {
        final webUrl = 'https://wa.me/?text=$encodedText';
        await launchUrl(Uri.parse(webUrl), mode: LaunchMode.externalApplication);
      }
    } catch (e) {
      // Fallback: copy to clipboard
      await Clipboard.setData(ClipboardData(text: shareText));
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Quote copied to clipboard!')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final displayMessages = widget.messages.isEmpty ? [widget.fallbackAdvice] : widget.messages;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Container(
      height: 100,
      margin: const EdgeInsets.fromLTRB(24, 12, 24, 0),
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: SPTheme.surface(context),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: SPTheme.divider(context)),
      ),
      child: Stack(
        children: [
          // Animated Background (Liquid/Wave effect)
          AnimatedBuilder(
            animation: _bgController,
            builder: (context, child) {
              return CustomPaint(
                painter: _BGPainter(
                  progress: _bgController.value,
                  color: SPTheme.accent.withOpacity(isDark ? 0.08 : 0.04),
                ),
                size: Size.infinite,
              );
            },
          ),

          // Content
          PageView.builder(
            controller: _pageController,
            onPageChanged: (i) => setState(() => _currentIndex = i),
            itemCount: displayMessages.length,
            itemBuilder: (context, index) {
              final message = displayMessages[index];
              return Center(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  child: Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: SPTheme.accent.withOpacity(0.12),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: const Icon(
                          Icons.tips_and_updates_outlined,
                          size: 18,
                          color: SPTheme.accent,
                        ),
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              message,
                              style: SPTheme.label(context, 14, height: 1.3),
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 8),
                      GestureDetector(
                        onTap: () => _shareToWhatsApp(message, widget.inviteLink),
                        child: Container(
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            color: const Color(0xFF25D366).withOpacity(0.15),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: const Icon(
                            Icons.chat_bubble_outline,
                            size: 16,
                            color: Color(0xFF25D366),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),

          // Indicators
          if (displayMessages.length > 1)
            Positioned(
              bottom: 10,
              left: 0,
              right: 0,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: List.generate(
                  displayMessages.length,
                  (index) => AnimatedContainer(
                    duration: const Duration(milliseconds: 300),
                    margin: const EdgeInsets.symmetric(horizontal: 2),
                    width: _currentIndex == index ? 12 : 4,
                    height: 4,
                    decoration: BoxDecoration(
                      color: _currentIndex == index 
                        ? SPTheme.accent 
                        : SPTheme.textTertiary(context).withOpacity(0.3),
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _BGPainter extends CustomPainter {
  final double progress;
  final Color color;

  _BGPainter({required this.progress, required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.fill;

    final path = Path();
    final yOffset = size.height * 0.7;
    path.moveTo(0, yOffset);
    
    for (double i = 0; i <= size.width; i++) {
      path.lineTo(
        i,
        yOffset + (math.sin((i / size.width * 2 * math.pi) + (progress * 2 * math.pi)) * 10),
      );
    }
    
    path.lineTo(size.width, size.height);
    path.lineTo(0, size.height);
    path.close();

    canvas.drawPath(path, paint);

    final paint2 = Paint()
      ..color = color.withOpacity(color.opacity * 0.5)
      ..style = PaintingStyle.fill;
    
    final path2 = Path();
    final yOffset2 = size.height * 0.8;
    path2.moveTo(0, yOffset2);
    for (double i = 0; i <= size.width; i++) {
      path2.lineTo(
        i,
        yOffset2 + (math.cos((i / size.width * 1.5 * math.pi) - (progress * 2 * math.pi)) * 12),
      );
    }
    path2.lineTo(size.width, size.height);
    path2.lineTo(0, size.height);
    path2.close();
    
    canvas.drawPath(path2, paint2);
  }

  @override
  bool shouldRepaint(_BGPainter oldDelegate) => true;
}
