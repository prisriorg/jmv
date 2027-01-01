import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../core/effects.dart';
import '../core/theme.dart';
import '../data/store.dart';
import 'order_details_screen.dart';

class OrderSuccessScreen extends StatefulWidget {
  const OrderSuccessScreen({super.key, required this.order});

  final OrderRecord order;

  @override
  State<OrderSuccessScreen> createState() => _OrderSuccessScreenState();
}

class _OrderSuccessScreenState extends State<OrderSuccessScreen>
    with TickerProviderStateMixin {
  late final _boom = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1800),
  );
  late final _loop = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 6),
  )..repeat();

  late final _badgeScale = CurvedAnimation(
    parent: _boom,
    curve: const Interval(0.0, 0.50, curve: Curves.elasticOut),
  );

  @override
  void initState() {
    super.initState();
    HapticFeedback.mediumImpact();
    _boom.forward();
  }

  @override
  void dispose() {
    _boom.dispose();
    _loop.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final order = widget.order;
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Scaffold(
        backgroundColor: deepWine,
        body: Stack(
          fit: StackFit.expand,
          children: [
            // Royal radial wine backdrop
            const DecoratedBox(
              decoration: BoxDecoration(
                gradient: RadialGradient(
                  center: Alignment(0, -0.25),
                  radius: 1.1,
                  colors: [Color(0xFF7D0D26), wine, deepWine],
                ),
              ),
            ),
            // Gold shockwave ring, burst rays, rose petals & gold confetti
            Positioned.fill(
              child: AnimatedBuilder(
                animation: Listenable.merge([_boom, _loop]),
                builder: (_, _) => CustomPaint(
                  painter: _BoomCelebrationPainter(
                    burst: _boom.value,
                    loop: _loop.value,
                  ),
                ),
              ),
            ),
            SafeArea(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    // Elastic-pop golden checkmark medallion
                    AnimatedBuilder(
                      animation: _badgeScale,
                      builder: (_, child) => Transform.scale(
                        scale: _badgeScale.value.clamp(0.0, 1.3),
                        child: child,
                      ),
                      child: Shine(
                        child: Container(
                          width: 108,
                          height: 108,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            gradient: const RadialGradient(
                              colors: [Color(0xFF8C0E2A), wine, deepWine],
                            ),
                            border: Border.all(color: gold, width: 3),
                            boxShadow: [
                              BoxShadow(
                                color: gold.withValues(alpha: 0.45),
                                blurRadius: 28,
                                spreadRadius: 4,
                              ),
                            ],
                          ),
                          child: const Icon(
                            Icons.check_rounded,
                            color: lightGold,
                            size: 58,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 24),
                    Reveal(
                      delay: 180,
                      child: Text(
                        'Order Confirmed!',
                        style: serif(30, color: lightGold, weight: 700),
                      ),
                    ),
                    const SizedBox(height: 6),
                    Reveal(
                      delay: 260,
                      child: Text(
                        'Thank you for shopping with JMV',
                        style: script(22, color: gold),
                      ),
                    ),
                    const SizedBox(height: 22),
                    Reveal(
                      delay: 360,
                      child: Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(18),
                        decoration: BoxDecoration(
                          color: cream,
                          borderRadius: BorderRadius.circular(18),
                          border: Border.all(color: gold, width: 1.4),
                          boxShadow: const [
                            BoxShadow(
                              color: Color(0x44000000),
                              blurRadius: 18,
                              offset: Offset(0, 8),
                            ),
                          ],
                        ),
                        child: Column(
                          children: [
                            Text(
                              'Order ID: ${order.id}',
                              style: serif(20, color: wine, weight: 700),
                            ),
                            const Divider(height: 20),
                            _summaryRow('Items', '${order.itemCount} item(s)'),
                            _summaryRow('Total Paid', '₹${order.total}'),
                            _summaryRow('Payment', order.paymentMethod),
                            _summaryRow('Est. Delivery', '3–5 Business Days'),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 26),
                    Reveal(
                      delay: 460,
                      child: Shine(
                        child: FilledButton(
                          style: FilledButton.styleFrom(
                            backgroundColor: gold,
                            foregroundColor: deepWine,
                            minimumSize: const Size.fromHeight(52),
                          ),
                          onPressed: () =>
                              Navigator.of(context).pushReplacement(
                                MaterialPageRoute<void>(
                                  builder: (_) =>
                                      OrderDetailsScreen(orderId: order.id),
                                ),
                              ),
                          child: const Text(
                            'Track Order',
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 10),
                    Reveal(
                      delay: 540,
                      child: OutlinedButton(
                        style: OutlinedButton.styleFrom(
                          foregroundColor: lightGold,
                          side: BorderSide(color: gold.withValues(alpha: 0.7)),
                          minimumSize: const Size.fromHeight(50),
                        ),
                        onPressed: () => Navigator.of(
                          context,
                        ).popUntil((route) => route.isFirst),
                        child: const Text('Continue Shopping'),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _summaryRow(String label, String value) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 4),
    child: Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          label,
          style: TextStyle(color: Colors.grey.shade700, fontSize: 14),
        ),
        Text(
          value,
          style: const TextStyle(
            color: wine,
            fontWeight: FontWeight.w700,
            fontSize: 14,
          ),
        ),
      ],
    ),
  );
}

/// Explosive golden shockwave rings, rays, rose petals, and shimmering confetti.
class _BoomCelebrationPainter extends CustomPainter {
  _BoomCelebrationPainter({required this.burst, required this.loop});

  final double burst;
  final double loop;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height * 0.28);

    // 1. Expanding golden shockwave rings
    for (final delay in const [0.0, 0.14]) {
      final t = ((burst - delay) / (1.0 - delay)).clamp(0.0, 1.0);
      if (t <= 0 || t >= 1) continue;
      final radius = 40 + Curves.easeOutCubic.transform(t) * size.width * 0.78;
      canvas.drawCircle(
        center,
        radius,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = (1 - t) * 7
          ..color = lightGold.withValues(alpha: (1 - t) * 0.65)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 8),
      );
    }

    // 2. Bursting golden rays
    final rayT = Curves.easeOutCubic.transform(burst.clamp(0.0, 1.0));
    if (rayT > 0 && rayT < 0.98) {
      final alpha = (1 - rayT) * 0.75;
      for (var i = 0; i < 16; i++) {
        final angle = (i / 16) * 2 * pi;
        final r1 = 56 + rayT * 50;
        final r2 = 76 + rayT * 135;
        canvas.drawLine(
          center + Offset(cos(angle), sin(angle)) * r1,
          center + Offset(cos(angle), sin(angle)) * r2,
          Paint()
            ..strokeWidth = (1 - rayT) * 3.0 + 0.6
            ..strokeCap = StrokeCap.round
            ..color = gold.withValues(alpha: alpha),
        );
      }
    }

    // 3. Exploding rose petals & gold confetti with gentle gravity drift
    final rnd = Random(42);
    final e = Curves.easeOutQuart.transform(burst.clamp(0.0, 1.0));
    for (var i = 0; i < 42; i++) {
      final angle = rnd.nextDouble() * 2 * pi;
      final speed = 90 + rnd.nextDouble() * size.width * 0.62;
      final dx = cos(angle) * speed * e;
      final dy =
          sin(angle) * speed * e +
          burst * burst * (110 + rnd.nextDouble() * 140);
      final pos = center + Offset(dx, dy);

      final isPetal = i % 3 == 0;
      final rot = burst * (3 + rnd.nextDouble() * 4) * (i.isEven ? 1 : -1);
      final fade = burst < 0.72
          ? 1.0
          : (1.0 - (burst - 0.72) / 0.28).clamp(0.0, 1.0);

      canvas.save();
      canvas.translate(pos.dx, pos.dy);
      canvas.rotate(rot);
      if (isPetal) {
        final r = 6 + rnd.nextDouble() * 6;
        final petal = Path()
          ..moveTo(-r, 0)
          ..quadraticBezierTo(0, -r * 0.9, r, 0)
          ..quadraticBezierTo(0, r * 0.85, -r, 0);
        canvas.drawPath(
          petal,
          Paint()..color = const Color(0xFFFF2F68).withValues(alpha: 0.9 * fade),
        );
      } else {
        final w = 4 + rnd.nextDouble() * 5;
        final h = 6 + rnd.nextDouble() * 6;
        final color = i.isEven ? gold : lightGold;
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromCenter(center: Offset.zero, width: w, height: h),
            const Radius.circular(2),
          ),
          Paint()..color = color.withValues(alpha: 0.92 * fade),
        );
      }
      canvas.restore();
    }

    // 4. Ambient twinkling golden stars floating softly
    final phase = loop * 2 * pi;
    final starRnd = Random(9);
    for (var i = 0; i < 28; i++) {
      final x = starRnd.nextDouble() * size.width;
      final y = (starRnd.nextDouble() - loop * 0.4) % 1.0 * size.height;
      final twinkle = (sin(phase * 3 + i * 1.5) + 1) / 2;
      canvas.drawCircle(
        Offset(x, y),
        0.9 + starRnd.nextDouble() * 1.6,
        Paint()..color = lightGold.withValues(alpha: 0.16 + twinkle * 0.58),
      );
    }
  }

  @override
  bool shouldRepaint(_BoomCelebrationPainter old) =>
      old.burst != burst || old.loop != loop;
}
