import 'dart:math';

import 'package:flutter/material.dart';

import '../widgets/product_image.dart';
import 'theme.dart';

/// Flowing silk ribbons, gold dust and falling petals. [t] loops from 0 to 1.
class SilkPainter extends CustomPainter {
  SilkPainter(this.t) : super(repaint: t);

  final Animation<double> t;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width, h = size.height;
    final phase = t.value * 2 * pi;

    canvas.drawRect(
      Offset.zero & size,
      Paint()
        ..shader = const RadialGradient(
          colors: [Color(0xFF5C0718), deepWine, Color(0xFF140104)],
          stops: [0, .6, 1],
          radius: 1.1,
        ).createShader(Offset.zero & size),
    );

    void ribbon(double y, double amp, double thick, double shift) {
      final a = sin(phase + shift) * amp;
      final b = cos(phase + shift) * amp;
      final path = Path()
        ..moveTo(-20, h * y + a)
        ..cubicTo(
          w * .3,
          h * y - amp * 3 + b,
          w * .65,
          h * y + amp * 3 - a,
          w + 20,
          h * y - b,
        )
        ..lineTo(w + 20, h * y - b + thick)
        ..cubicTo(
          w * .65,
          h * y + amp * 2 + thick * 1.8,
          w * .3,
          h * y - amp * 2 + thick * .3,
          -20,
          h * y + a + thick * .7,
        )
        ..close();
      canvas.drawPath(
        path,
        Paint()
          ..shader = const LinearGradient(
            colors: [
              Color(0x22B30D36),
              Color(0xCCB30D36),
              Color(0x667A0524),
              Color(0xAAC5123F),
            ],
          ).createShader(path.getBounds()),
      );
    }

    ribbon(.10, 24, h * .07, 0);
    ribbon(.72, 30, h * .09, 2);
    ribbon(.86, 22, h * .11, 4);

    final rnd = Random(7);
    for (var i = 0; i < 70; i++) {
      final x = rnd.nextDouble() * w;
      final y = (rnd.nextDouble() - t.value) % 1.0 * h;
      final twinkle = (sin(phase * 3 + i) + 1) / 2;
      canvas.drawCircle(
        Offset(x, y),
        .6 + rnd.nextDouble() * 1.8,
        Paint()..color = gold.withValues(alpha: .15 + twinkle * .7),
      );
    }

    for (var i = 0; i < 12; i++) {
      final startX = rnd.nextDouble() * w;
      final y = ((rnd.nextDouble() + t.value) % 1.0) * (h + 60) - 30;
      final r = 7 + rnd.nextDouble() * 9;
      canvas.save();
      canvas.translate(startX + sin(phase * 2 + i) * 26, y);
      canvas.rotate(phase + i);
      canvas.scale(1, .35 + .65 * cos(phase * 2 + i).abs());
      final petal = Path()
        ..moveTo(-r, 0)
        ..quadraticBezierTo(0, -r, r, 0)
        ..quadraticBezierTo(0, r * .8, -r, 0);
      canvas.drawPath(
        petal,
        Paint()..color = const Color(0xFFD4184A).withValues(alpha: .85),
      );
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(SilkPainter old) => false;
}

/// Glowing gold ring that draws itself as [progress] goes from 0 to 1.
class RingPainter extends CustomPainter {
  RingPainter(this.progress, this.spin);

  final double progress, spin;

  @override
  void paint(Canvas canvas, Size size) {
    if (progress <= 0) return;
    final rect = (Offset.zero & size).deflate(8);
    final start = -pi / 2 + spin * 2 * pi;
    final sweep = 2 * pi * progress;
    for (final (width, blur, color) in [
      (9.0, 10.0, const Color(0x88FFA726)),
      (2.2, 0.0, lightGold),
    ]) {
      final paint = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = width
        ..strokeCap = StrokeCap.round
        ..color = color;
      if (blur > 0) paint.maskFilter = MaskFilter.blur(BlurStyle.normal, blur);
      canvas.drawArc(rect, start, sweep, false, paint);
    }
    final head =
        rect.center +
        Offset(cos(start + sweep), sin(start + sweep)) * (rect.width / 2);
    canvas.drawCircle(
      head,
      6,
      Paint()
        ..color = Colors.white
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 5),
    );
  }

  @override
  bool shouldRepaint(RingPainter old) =>
      old.progress != progress || old.spin != spin;
}

/// A light streak that sweeps across its child again and again.
class Shine extends StatefulWidget {
  const Shine({super.key, required this.child});

  final Widget child;

  @override
  State<Shine> createState() => _ShineState();
}

class _ShineState extends State<Shine> with SingleTickerProviderStateMixin {
  late final _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 2600),
  )..repeat();

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _c,
      child: widget.child,
      builder: (_, child) {
        final x = -2.5 + _c.value * 5;
        return ShaderMask(
          blendMode: BlendMode.srcATop,
          shaderCallback: (r) => LinearGradient(
            begin: Alignment(x - .5, -.4),
            end: Alignment(x + .5, .4),
            colors: const [
              Colors.transparent,
              Color(0x77FFFFFF),
              Colors.transparent,
            ],
          ).createShader(r),
          child: child,
        );
      },
    );
  }
}

/// Slides and fades its child in after [delay] milliseconds.
class Reveal extends StatelessWidget {
  const Reveal({super.key, required this.child, this.delay = 0});

  final Widget child;
  final int delay;

  @override
  Widget build(BuildContext context) {
    final total = 600 + delay;
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: Duration(milliseconds: total),
      curve: Interval(delay / total, 1, curve: Curves.easeOutCubic),
      child: child,
      builder: (_, v, child) => Opacity(
        opacity: v,
        child: Transform.translate(
          offset: Offset(0, 36 * (1 - v)),
          child: child,
        ),
      ),
    );
  }
}

/// Animates a product image along a curved arc from [fromKey] into [toKey].
void flyToCart({
  required BuildContext context,
  required GlobalKey fromKey,
  required GlobalKey toKey,
  required String imageAsset,
  VoidCallback? onArrive,
}) {
  final overlay = Overlay.of(context, rootOverlay: true);
  final screen = MediaQuery.sizeOf(context);
  final topPad = MediaQuery.paddingOf(context).top;

  final fromBox = fromKey.currentContext?.findRenderObject() as RenderBox?;
  final toBox = toKey.currentContext?.findRenderObject() as RenderBox?;

  final Offset startCenter;
  if (fromBox != null && fromBox.hasSize) {
    final pos = fromBox.localToGlobal(Offset.zero);
    startCenter = pos + Offset(fromBox.size.width / 2, fromBox.size.height / 2);
  } else {
    startCenter = Offset(screen.width / 2, screen.height * 0.34);
  }

  final Offset endCenter;
  if (toBox != null && toBox.hasSize) {
    final pos = toBox.localToGlobal(Offset.zero);
    endCenter = pos + Offset(toBox.size.width / 2, toBox.size.height / 2);
  } else {
    endCenter = Offset(screen.width - 30, topPad + 28);
  }

  final startSize = fromBox != null && fromBox.hasSize
      ? min(fromBox.size.width * 0.50, 150.0)
      : 130.0;

  // Keep arc clearly visible inside the viewport (never behind the status bar)
  final control = Offset(
    (startCenter.dx + endCenter.dx) / 2 + 55,
    max(topPad + 60, (startCenter.dy + endCenter.dy) / 2 - 40),
  );

  late final OverlayEntry entry;
  entry = OverlayEntry(
    builder: (_) => _FlyToCartOverlay(
      imageAsset: imageAsset,
      start: startCenter,
      control: control,
      end: endCenter,
      startSize: startSize,
      onDone: () {
        entry.remove();
        onArrive?.call();
      },
    ),
  );
  overlay.insert(entry);
}

class _FlyToCartOverlay extends StatefulWidget {
  const _FlyToCartOverlay({
    required this.imageAsset,
    required this.start,
    required this.control,
    required this.end,
    required this.startSize,
    required this.onDone,
  });

  final String imageAsset;
  final Offset start;
  final Offset control;
  final Offset end;
  final double startSize;
  final VoidCallback onDone;

  @override
  State<_FlyToCartOverlay> createState() => _FlyToCartOverlayState();
}

class _FlyToCartOverlayState extends State<_FlyToCartOverlay>
    with SingleTickerProviderStateMixin {
  late final _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 850),
  );

  @override
  void initState() {
    super.initState();
    _c.forward().whenComplete(widget.onDone);
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: AnimatedBuilder(
        animation: _c,
        builder: (_, child) {
          final raw = _c.value;
          // Slight pop scale at start, then smooth swoop into the cart icon
          final t = Curves.easeInOutCubic.transform(raw);
          final inv = 1 - t;
          final x =
              inv * inv * widget.start.dx +
              2 * inv * t * widget.control.dx +
              t * t * widget.end.dx;
          final y =
              inv * inv * widget.start.dy +
              2 * inv * t * widget.control.dy +
              t * t * widget.end.dy;
          final pop = raw < 0.14 ? 1.0 + (raw / 0.14) * 0.12 : 1.0;
          final size = (widget.startSize + (30 - widget.startSize) * t) * pop;
          final opacity = raw < 0.86 ? 1.0 : (1.0 - (raw - 0.86) / 0.14);

          return Stack(
            children: [
              Positioned(
                left: x - size / 2,
                top: y - size / 2,
                width: size,
                height: size,
                child: Opacity(
                  opacity: opacity.clamp(0.0, 1.0),
                  child: Transform.rotate(
                    angle: sin(raw * pi) * 0.25,
                    child: Container(
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(16 + 18 * t),
                        border: Border.all(color: gold, width: 2.5),
                        boxShadow: [
                          BoxShadow(
                            color: gold.withValues(alpha: 0.45),
                            blurRadius: 16,
                            spreadRadius: 1,
                          ),
                          const BoxShadow(
                            color: Color(0x662A0208),
                            blurRadius: 14,
                            offset: Offset(0, 6),
                          ),
                        ],
                      ),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(13 + 18 * t),
                        child: child,
                      ),
                    ),
                  ),
                ),
              ),
            ],
          );
        },
        child: productImage(
          widget.imageAsset,
          fit: BoxFit.cover,
          gaplessPlayback: true,
        ),
      ),
    );
  }
}

/// Shrinks a little while pressed.
class Bouncy extends StatefulWidget {
  const Bouncy({super.key, required this.child, required this.onTap});

  final Widget child;
  final VoidCallback onTap;

  @override
  State<Bouncy> createState() => _BouncyState();
}

class _BouncyState extends State<Bouncy> {
  bool _down = false;

  void _set(bool v) => setState(() => _down = v);

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTapDown: (_) => _set(true),
      onTapUp: (_) => _set(false),
      onTapCancel: () => _set(false),
      onTap: widget.onTap,
      child: AnimatedScale(
        scale: _down ? .93 : 1,
        duration: const Duration(milliseconds: 120),
        child: widget.child,
      ),
    );
  }
}
