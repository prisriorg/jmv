import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../core/effects.dart';
import '../core/theme.dart';
import '../data/store.dart';
import 'login_screen.dart';
import 'onboarding_screen.dart';
import 'shell_screen.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with TickerProviderStateMixin {
  late final _loop = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 12),
  )..repeat();
  late final _intro = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 4200),
  );

  late final _arc = _curve(0.08, 0.58, Curves.easeInOutCubic);
  late final _lines = _curve(0.0, 0.65, Curves.easeOutCubic);
  late final _logo = _curve(0.16, 0.56, Curves.easeOutBack);
  late final _fade = _curve(0.12, 0.38, Curves.easeIn);
  late final _lotus = _curve(0.42, 0.70, Curves.easeOutCubic);

  Animation<double> _curve(double a, double b, Curve c) => CurvedAnimation(
    parent: _intro,
    curve: Interval(a, b, curve: c),
  );

  @override
  void initState() {
    super.initState();
    _intro.forward().whenComplete(_openHome);
  }

  void _openHome() {
    if (!mounted) return;
    HapticFeedback.lightImpact();
    final Widget next = store.isLoggedIn
        ? const Shell()
        : (store.hasSeenOnboarding
              ? const LoginScreen()
              : const OnboardingScreen());
    Navigator.of(context).pushReplacement(
      PageRouteBuilder<void>(
        transitionDuration: const Duration(milliseconds: 950),
        pageBuilder: (_, _, _) => next,
        transitionsBuilder: (_, a, _, child) {
          final c = CurvedAnimation(parent: a, curve: Curves.easeInOutCubic);
          return FadeTransition(opacity: c, child: child);
        },
      ),
    );
  }

  @override
  void dispose() {
    _loop.dispose();
    _intro.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final screen = MediaQuery.sizeOf(context);
    final logoWidth = min(screen.width * 0.84, 380.0);

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Scaffold(
        backgroundColor: deepWine,
        body: Stack(
          fit: StackFit.expand,
          children: [
            AnimatedBuilder(
              animation: _loop,
              builder: (_, child) => Transform.scale(
                scale: 1.0 + 0.035 * sin(_loop.value * 2 * pi),
                child: child,
              ),
              child: Image.asset(
                'assets/images/splash_bg.jpg',
                fit: BoxFit.cover,
              ),
            ),
            Positioned.fill(
              child: AnimatedBuilder(
                animation: Listenable.merge([_intro, _loop]),
                builder: (_, _) => CustomPaint(
                  painter: _SplashGlowPainter(
                    lineProgress: _lines.value,
                    loopValue: _loop.value,
                  ),
                ),
              ),
            ),
            Positioned.fill(
              child: AnimatedBuilder(
                animation: _loop,
                builder: (_, _) => CustomPaint(
                  painter: _FallingPetalsPainter(loopValue: _loop.value),
                ),
              ),
            ),
            AnimatedBuilder(
              animation: Listenable.merge([_intro, _loop]),
              builder: (_, _) => Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Spacer(flex: 24),
                  SizedBox(
                    width: logoWidth,
                    child: Stack(
                      alignment: Alignment.center,
                      clipBehavior: Clip.none,
                      children: [
                        Positioned(
                          top: -logoWidth * 0.24,
                          child: SizedBox(
                            width: logoWidth * 1.08,
                            height: logoWidth * 0.82,
                            child: CustomPaint(
                              painter: _UpperArcPainter(
                                progress: _arc.value,
                                twinkle: _loop.value,
                              ),
                            ),
                          ),
                        ),
                        Opacity(
                          opacity: _fade.value,
                          child: Transform.translate(
                            offset: Offset(
                              0,
                              sin(_loop.value * 2 * pi * 3) * 4,
                            ),
                            child: Transform.scale(
                              scale: 0.55 + 0.45 * _logo.value,
                              child: Hero(
                                tag: 'jmv-logo',
                                createRectTween: (begin, end) =>
                                    MaterialRectArcTween(
                                      begin: begin,
                                      end: end,
                                    ),
                                flightShuttleBuilder:
                                    (
                                      _,
                                      animation,
                                      _,
                                      fromHeroContext,
                                      toHeroContext,
                                    ) => Image.asset(
                                      'assets/images/jmv_logo.png',
                                      fit: BoxFit.contain,
                                    ),
                                child: Shine(
                                  child: Image.asset(
                                    'assets/images/jmv_logo.png',
                                    width: logoWidth,
                                    fit: BoxFit.contain,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 22),
                  Opacity(
                    opacity: _lotus.value,
                    child: Transform.translate(
                      offset: Offset(0, 14 * (1 - _lotus.value)),
                      child: const SizedBox(
                        width: 68,
                        height: 44,
                        child: CustomPaint(painter: _LotusPainter()),
                      ),
                    ),
                  ),
                  const Spacer(flex: 26),
                ],
              ),
            ),
            Positioned(
              left: 0,
              right: 0,
              bottom: 52,
              child: Center(
                child: AnimatedBuilder(
                  animation: _intro,
                  builder: (_, _) => _GoldProgressLine(
                    progress: _intro.value,
                    width: min(screen.width * 0.36, 150),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Animated golden comet lines sweeping in from both sides with stardust trails.
class _SplashGlowPainter extends CustomPainter {
  _SplashGlowPainter({required this.lineProgress, required this.loopValue});

  final double lineProgress;
  final double loopValue;

  void _drawCometPath(
    Canvas canvas,
    Size size,
    Path fullPath,
    double progress,
    double phase, {
    double glowWidth = 11,
    double coreWidth = 2.0,
    int dustCount = 26,
    int seed = 11,
  }) {
    if (progress <= 0.001) return;
    final metric = fullPath.computeMetrics().first;
    final drawnLen = metric.length * progress.clamp(0.0, 1.0);
    final segment = metric.extractPath(0, drawnLen);

    // Wide warm amber outer glow
    canvas.drawPath(
      segment,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = glowWidth
        ..strokeCap = StrokeCap.round
        ..color = gold.withValues(alpha: 0.34)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 12),
    );

    // Crisp bright golden core fading in from the edge
    canvas.drawPath(
      segment,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = coreWidth
        ..strokeCap = StrokeCap.round
        ..shader = LinearGradient(
          colors: [
            Colors.transparent,
            gold.withValues(alpha: 0.78),
            lightGold,
            Colors.white,
          ],
          stops: const [0.0, 0.32, 0.80, 1.0],
        ).createShader(Offset.zero & size),
    );

    // Glowing stardust particles scattered along the drawn portion
    final rnd = Random(seed);
    for (var i = 0; i < dustCount; i++) {
      final frac = rnd.nextDouble();
      if (frac > progress) continue;
      final tPos = metric.getTangentForOffset(metric.length * frac);
      if (tPos == null) continue;
      final spread = (rnd.nextDouble() - 0.5) * 34;
      final normal = Offset(-tPos.vector.dy, tPos.vector.dx);
      final pt = tPos.position + normal * spread;
      final twinkle = (sin(phase * 4 + i * 1.9) + 1) / 2;
      canvas.drawCircle(
        pt,
        0.7 + rnd.nextDouble() * 1.8,
        Paint()..color = lightGold.withValues(alpha: 0.18 + twinkle * 0.72),
      );
    }

    // Bright moving comet spark head while sweeping in
    if (progress < 0.995) {
      final head = metric.getTangentForOffset(drawnLen);
      if (head != null) {
        canvas.drawCircle(
          head.position,
          12,
          Paint()
            ..color = gold.withValues(alpha: 0.85)
            ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 10),
        );
        canvas.drawCircle(
          head.position,
          3.4,
          Paint()..color = Colors.white,
        );
      }
    }
  }

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final phase = loopValue * 2 * pi;

    // 1. Primary golden stardust ribbon sweeping in from the LEFT side
    final leftToRight = Path()
      ..moveTo(-w * 0.08, h * 0.50)
      ..cubicTo(w * 0.24, h * 0.67, w * 0.62, h * 0.68, w * 1.08, h * 0.85);
    _drawCometPath(
      canvas,
      size,
      leftToRight,
      lineProgress,
      phase,
      glowWidth: 13,
      coreWidth: 2.3,
      dustCount: 44,
      seed: 17,
    );

    // 2. Graceful secondary golden line sweeping in from the RIGHT side
    final rightToLeft = Path()
      ..moveTo(w * 1.08, h * 0.28)
      ..cubicTo(w * 0.78, h * 0.19, w * 0.34, h * 0.21, -w * 0.08, h * 0.33);
    _drawCometPath(
      canvas,
      size,
      rightToLeft,
      ((lineProgress - 0.10) / 0.90).clamp(0.0, 1.0),
      phase,
      glowWidth: 8,
      coreWidth: 1.4,
      dustCount: 22,
      seed: 31,
    );

    // Ambient twinkling golden dust drifting gently upward
    final rnd = Random(7);
    for (var i = 0; i < 46; i++) {
      final x = rnd.nextDouble() * w;
      final y = (rnd.nextDouble() - loopValue * 0.8) % 1.0 * h;
      final twinkle = (sin(phase * 3 + i * 1.7) + 1) / 2;
      canvas.drawCircle(
        Offset(x, y),
        0.65 + rnd.nextDouble() * 1.5,
        Paint()..color = lightGold.withValues(alpha: 0.14 + twinkle * 0.62),
      );
    }
  }

  @override
  bool shouldRepaint(_SplashGlowPainter old) =>
      old.lineProgress != lineProgress || old.loopValue != loopValue;
}

/// Continuously falling, swaying, and tumbling crimson rose petals.
class _FallingPetalsPainter extends CustomPainter {
  _FallingPetalsPainter({required this.loopValue});

  final double loopValue;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final rnd = Random(23);

    for (var i = 0; i < 18; i++) {
      final baseX = rnd.nextDouble() * w;
      final startOffset = rnd.nextDouble();
      final speed = 1 + rnd.nextInt(2); // integer loops for seamless wrap
      final progress = (startOffset + loopValue * speed) % 1.0;

      final y = -40 + progress * (h + 90);
      final swayAmp = 18 + rnd.nextDouble() * 28;
      final swayFreq = 1 + rnd.nextInt(2);
      final x = baseX + sin(progress * 2 * pi * swayFreq + i) * swayAmp;

      final r = 8 + rnd.nextDouble() * 10;
      final rot = progress * 2 * pi * (i.isEven ? 1 : -1) + i * 0.8;
      final flip = 0.42 + 0.58 * cos(loopValue * 2 * pi * 2 + i * 1.3).abs();

      canvas.save();
      canvas.translate(x, y);
      canvas.rotate(rot);
      canvas.scale(1.0, flip);

      final petal = Path()
        ..moveTo(-r, 0)
        ..cubicTo(-r * 0.6, -r * 0.95, r * 0.55, -r * 0.85, r * 1.08, -r * 0.08)
        ..cubicTo(r * 0.6, r * 0.78, -r * 0.55, r * 0.85, -r, 0)
        ..close();

      canvas.drawPath(
        petal,
        Paint()
          ..shader = LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              const Color(0xFFFF3A6E).withValues(alpha: 0.92),
              const Color(0xFFC40E42).withValues(alpha: 0.90),
              const Color(0xFF6B0420).withValues(alpha: 0.86),
            ],
          ).createShader(Rect.fromCircle(center: Offset.zero, radius: r)),
      );

      // Soft highlight along the petal rim
      canvas.drawPath(
        petal,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 0.8
          ..color = const Color(0x66FF99B8),
      );
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(_FallingPetalsPainter old) => old.loopValue != loopValue;
}

/// Delicate glowing golden halo arc curving over the upper right of the JMV logo.
class _UpperArcPainter extends CustomPainter {
  _UpperArcPainter({required this.progress, required this.twinkle});

  final double progress;
  final double twinkle;

  @override
  void paint(Canvas canvas, Size size) {
    if (progress <= 0) return;
    final rect = Rect.fromCenter(
      center: Offset(size.width * 0.5, size.height * 0.68),
      width: size.width * 0.88,
      height: size.width * 0.88,
    );
    const startAngle = -pi * 0.88;
    final sweepAngle = pi * 0.86 * progress;

    canvas.drawArc(
      rect,
      startAngle,
      sweepAngle,
      false,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 9
        ..strokeCap = StrokeCap.round
        ..color = const Color(0x99FFA726)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 12),
    );
    canvas.drawArc(
      rect,
      startAngle,
      sweepAngle,
      false,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.0
        ..strokeCap = StrokeCap.round
        ..shader = const LinearGradient(
          colors: [Colors.transparent, gold, lightGold, Color(0x33F2B85B)],
          stops: [0.0, 0.35, 0.72, 1.0],
        ).createShader(rect),
    );

    final glowAlpha = 0.55 + 0.4 * sin(twinkle * 2 * pi * 2).abs();
    final sparklePos =
        rect.center +
        Offset(cos(-pi * 0.42), sin(-pi * 0.42)) * (rect.width / 2);
    canvas.drawCircle(
      sparklePos,
      7 * progress,
      Paint()
        ..color = lightGold.withValues(alpha: glowAlpha)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 7),
    );
    canvas.drawCircle(
      sparklePos,
      2.2 * progress,
      Paint()..color = Colors.white.withValues(alpha: glowAlpha),
    );
  }

  @override
  bool shouldRepaint(_UpperArcPainter old) =>
      old.progress != progress || old.twinkle != twinkle;
}

/// Golden lotus emblem displayed below the JMV logo.
class _LotusPainter extends CustomPainter {
  const _LotusPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final shader = const LinearGradient(
      begin: Alignment.topCenter,
      end: Alignment.bottomCenter,
      colors: [lightGold, gold, Color(0xFFC98026)],
    ).createShader(Offset.zero & size);

    final fill = Paint()..shader = shader;
    final stroke = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.0
      ..color = deepWine.withValues(alpha: 0.55);

    void petal(double angle, double len, double wid, double dy) {
      canvas.save();
      canvas.translate(w / 2, h * 0.88 + dy);
      canvas.rotate(angle);
      final p = Path()
        ..moveTo(0, 0)
        ..quadraticBezierTo(-wid, -len * 0.45, 0, -len)
        ..quadraticBezierTo(wid, -len * 0.45, 0, 0)
        ..close();
      canvas.drawPath(p, fill);
      canvas.drawPath(p, stroke);
      canvas.restore();
    }

    petal(-1.05, h * 0.62, w * 0.11, -1);
    petal(1.05, h * 0.62, w * 0.11, -1);
    petal(-0.66, h * 0.78, w * 0.125, -2);
    petal(0.66, h * 0.78, w * 0.125, -2);
    petal(-0.32, h * 0.90, w * 0.13, -2);
    petal(0.32, h * 0.90, w * 0.13, -2);
    petal(0, h * 0.98, w * 0.135, -3);
  }

  @override
  bool shouldRepaint(_LotusPainter old) => false;
}

/// Minimalist thin golden progress line with glowing leading dots.
class _GoldProgressLine extends StatelessWidget {
  const _GoldProgressLine({required this.progress, required this.width});

  final double progress;
  final double width;

  @override
  Widget build(BuildContext context) {
    final fillW = max(14.0, width * progress);
    return SizedBox(
      width: width,
      height: 16,
      child: Stack(
        alignment: Alignment.centerLeft,
        clipBehavior: Clip.none,
        children: [
          Container(
            width: width,
            height: 2,
            decoration: BoxDecoration(
              color: gold.withValues(alpha: 0.35),
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          Container(
            width: fillW,
            height: 2.2,
            decoration: BoxDecoration(
              gradient: const LinearGradient(colors: [gold, lightGold]),
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          Positioned(
            left: (fillW - 14).clamp(0.0, width - 14),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 5,
                  height: 5,
                  decoration: const BoxDecoration(
                    shape: BoxShape.circle,
                    color: lightGold,
                    boxShadow: [
                      BoxShadow(color: gold, blurRadius: 6, spreadRadius: 1),
                    ],
                  ),
                ),
                const SizedBox(width: 4),
                Container(
                  width: 4,
                  height: 4,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: gold.withValues(alpha: 0.85),
                    boxShadow: const [
                      BoxShadow(color: gold, blurRadius: 5),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
