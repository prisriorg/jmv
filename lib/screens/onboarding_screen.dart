import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../core/theme.dart';
import '../data/store.dart';
import 'login_screen.dart';

class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key});

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  static const _slides = [
    (
      'assets/images/cat_saree.jpg',
      'Trendy Fashion\nFor Every You',
      'Sarees • Kurtis • Suits • Lehengas',
    ),
    (
      'assets/images/p7_emerald_lehenga.jpg',
      'Royal Bridal\n& Festive Edit',
      'Handpicked Silk • Zari • Velvet',
    ),
    (
      'assets/images/p6_navy_sherwani.jpg',
      'Effortless Style\nDelivered Fast',
      'Easy Returns • COD Available',
    ),
  ];

  final _page = PageController();
  int _index = 0;

  @override
  void dispose() {
    _page.dispose();
    super.dispose();
  }

  void _finish() {
    HapticFeedback.lightImpact();
    store.markOnboardingSeen();
    Navigator.of(context).pushReplacement(
      PageRouteBuilder<void>(
        transitionDuration: const Duration(milliseconds: 800),
        pageBuilder: (_, _, _) => const LoginScreen(),
        transitionsBuilder: (_, a, _, child) => FadeTransition(
          opacity: CurvedAnimation(parent: a, curve: Curves.easeInOutCubic),
          child: child,
        ),
      ),
    );
  }

  void _next() {
    if (_index < _slides.length - 1) {
      _page.nextPage(
        duration: const Duration(milliseconds: 450),
        curve: Curves.easeInOutCubic,
      );
    } else {
      _finish();
    }
  }

  @override
  Widget build(BuildContext context) {
    final topPad = MediaQuery.paddingOf(context).top;
    final bottomPad = MediaQuery.paddingOf(context).bottom;
    final isLast = _index == _slides.length - 1;

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Scaffold(
        backgroundColor: const Color(0xFF1A0105),
        body: Stack(
          fit: StackFit.expand,
          children: [
            // Full-bleed swipeable editorial fashion slides
            PageView.builder(
              controller: _page,
              itemCount: _slides.length,
              onPageChanged: (i) => setState(() => _index = i),
              itemBuilder: (_, i) {
                final slide = _slides[i];
                return Stack(
                  fit: StackFit.expand,
                  children: [
                    Image.asset(
                      slide.$1,
                      fit: BoxFit.cover,
                      alignment: Alignment.topCenter,
                    ),
                    // Top subtle vignette for status bar & Skip legibility
                    const DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          stops: [0.0, 0.22, 0.48, 0.74, 1.0],
                          colors: [
                            Color(0x99200106),
                            Colors.transparent,
                            Color(0x22200106),
                            Color(0xEE240208),
                            Color(0xFF1A0105),
                          ],
                        ),
                      ),
                    ),
                  ],
                );
              },
            ),

            // Top bar: JMV Hero logo + Skip button
            Positioned(
              top: topPad + 8,
              left: 16,
              right: 12,
              child: Row(
                children: [
                  Hero(
                    tag: 'jmv-logo',
                    createRectTween: (begin, end) =>
                        MaterialRectArcTween(begin: begin, end: end),
                    child: Image.asset(
                      'assets/images/jmv_logo.png',
                      height: 44,
                      fit: BoxFit.contain,
                    ),
                  ),
                  const Spacer(),
                  TextButton(
                    onPressed: _finish,
                    child: const Text(
                      'Skip',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
            ),

            // Bottom title, subtitle, dots, and golden CTA pill
            Positioned(
              left: 24,
              right: 24,
              bottom: bottomPad + 28,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  AnimatedSwitcher(
                    duration: const Duration(milliseconds: 350),
                    child: Column(
                      key: ValueKey(_index),
                      children: [
                        Text(
                          _slides[_index].$2,
                          textAlign: TextAlign.center,
                          style: serif(
                            31,
                            color: cream,
                            weight: 600,
                          ).copyWith(height: 1.18),
                        ),
                        const SizedBox(height: 10),
                        Text(
                          _slides[_index].$3,
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            color: lightGold,
                            fontSize: 14,
                            letterSpacing: 0.3,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 22),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      for (var i = 0; i < _slides.length; i++)
                        AnimatedContainer(
                          duration: const Duration(milliseconds: 280),
                          margin: const EdgeInsets.symmetric(horizontal: 4),
                          width: i == _index ? 22 : 7,
                          height: 7,
                          decoration: BoxDecoration(
                            color: i == _index
                                ? lightGold
                                : gold.withValues(alpha: 0.4),
                            borderRadius: BorderRadius.circular(4),
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 24),
                  SizedBox(
                    width: double.infinity,
                    height: 54,
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(
                          colors: [Color(0xFFF3B758), lightGold],
                        ),
                        borderRadius: BorderRadius.circular(28),
                        boxShadow: [
                          BoxShadow(
                            color: gold.withValues(alpha: 0.35),
                            blurRadius: 14,
                            offset: const Offset(0, 4),
                          ),
                        ],
                      ),
                      child: Material(
                        color: Colors.transparent,
                        child: InkWell(
                          borderRadius: BorderRadius.circular(28),
                          onTap: _next,
                          child: Center(
                            child: Text(
                              isLast ? 'Get Started →' : 'Next →',
                              style: const TextStyle(
                                color: deepWine,
                                fontSize: 16,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
