import 'dart:math';
import 'package:flutter/material.dart';
import '../core/brand.dart';
import '../core/ui.dart';

class Intro extends StatefulWidget {
  const Intro({super.key, required this.done});
  final VoidCallback done;
  @override
  State<Intro> createState() => _IntroState();
}

class _IntroState extends State<Intro> with SingleTickerProviderStateMixin {
  late final c = AnimationController(vsync: this, duration: const Duration(milliseconds: 3600))
    ..addStatusListener((s) {
      if (s == AnimationStatus.completed) widget.done();
    });
  bool started = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (started) return;
    started = true;
    // Reduced motion: hold the finished logo briefly instead of flying it in.
    c.forward(from: MediaQuery.of(context).disableAnimations ? .85 : 0);
  }

  @override
  void dispose() {
    c.dispose();
    super.dispose();
  }

  double part(double a, double b, [Curve curve = Curves.easeOutCubic]) => curve.transform(((c.value - a) / (b - a)).clamp(0.0, 1.0));

  @override
  Widget build(BuildContext context) => Material(
      color: night,
      child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: () {
            if (c.value < .85) c.forward(from: .85); // tap to skip
          },
          child: LayoutBuilder(builder: (_, box) => AnimatedBuilder(animation: c, builder: (_, __) {
                final mid = stageCentre(box.biggest);
                final bar = 1 - part(.9, .98);
                return Stack(children: [
                  glow(mid, 260, .45 * part(.28, .5)),
                  Positioned.fill(child: CustomPaint(painter: _Paint(c.value, part))),
                  Positioned(left: mid.dx - Wordmark.width / 2, top: mid.dy + 120 + 16 * (1 - part(.44, .66)), child: Wordmark(name: part(.44, .66), sub: part(.56, .74), shine: part(.64, .9, Curves.easeInOut))),
                  Positioned(left: mid.dx - 90, bottom: 56, child: Opacity(opacity: bar, child: SizedBox(width: 180, child: LinearProgressIndicator(minHeight: 3, value: part(.4, .9, Curves.easeInOut), backgroundColor: const Color(0xFF22302B), borderRadius: BorderRadius.circular(2))))),
                ]);
              }))));
}

class _Paint extends CustomPainter {
  _Paint(this.t, this.part);
  final double t;
  final double Function(double, double, [Curve]) part;

  @override
  void paint(Canvas cv, Size s) {
    final mid = stageCentre(s);
    // Streaks
    for (var i = 0; i < 18; i++) {
      final k = part(i % 6 * .025, .4 + i % 6 * .025);
      if (k <= 0 || k >= 1) continue;
      final head = Offset(-200 + k * (s.width + 400), s.height * ((i * 37) % 97) / 100);
      final tail = head - Offset(80 + i % 4 * 50, 0);
      cv.drawLine(tail, head, Paint()
        ..strokeWidth = 1.0 + i % 3
        ..strokeCap = StrokeCap.round
        ..shader = LinearGradient(colors: [mint.withOpacity(0), mint.withOpacity(.7 * (1 - k))]).createShader(Rect.fromPoints(tail, head + const Offset(0, 1))));
    }
    // Impact rings
    for (final d in [0.0, .05, .1]) {
      final k = part(.36 + d, .7 + d);
      if (k > 0 && k < 1) cv.drawCircle(mid, 60 + k * 300, Paint()..style = PaintingStyle.stroke..strokeWidth = 4 * (1 - k)..color = mint.withOpacity(.8 * (1 - k)));
    }
    Path shape(List<double> p) => Path()..addPolygon([for (var i = 0; i < p.length; i += 2) Offset(p[i], p[i + 1])], true);

    cv.save();
    final punch = 1 + .09 * sin(pi * part(.36, .52, Curves.linear));
    cv.translate(mid.dx, mid.dy);
    cv.scale(punch);
    cv.translate(-100, -100);
    // Wing from above, bolt from below
    cv.save();
    cv.translate(0, -(1 - part(.04, .36, Curves.easeOutQuart)) * s.height);
    cv.drawPath(shape([100, 28, 176, 160, 138, 148, 100, 80, 62, 148, 24, 160]), Paint()..color = green);
    cv.restore();
    cv.save();
    cv.translate(0, (1 - part(.1, .38, Curves.easeOutQuart)) * s.height);
    final bolt = shape([112, 68, 76, 122, 98, 122, 86, 174, 128, 108, 104, 108]);
    final halo = 1 - part(.82, .98); // gone by the last frame, so setup matches
    if (halo > 0) cv.drawPath(bolt, Paint()..color = mint.withOpacity(halo)..maskFilter = const MaskFilter.blur(BlurStyle.normal, 10));
    cv.drawPath(bolt, Paint()..color = Colors.white);
    cv.restore();
    // Cross spins into place
    final k = part(.42, .64, Curves.easeOutBack);
    if (k > 0) {
      cv.translate(158, 58);
      cv.rotate((1 - k) * -pi / 2);
      cv.scale(k);
      cv.translate(-158, -58);
      cv.drawPath(shape([150, 34, 166, 34, 166, 50, 182, 50, 182, 66, 166, 66, 166, 82, 150, 82, 150, 66, 134, 66, 134, 50, 150, 50]), Paint()..color = Colors.white);
    }
    cv.restore();
    if (t > .36 && t < .5) cv.drawRect(Offset.zero & s, Paint()..color = mint.withOpacity(.22 * (1 - (t - .36) / .14)));
  }

  @override
  bool shouldRepaint(_Paint old) => old.t != t;
}
