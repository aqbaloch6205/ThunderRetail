import 'dart:math';
import 'package:flutter/material.dart';

class Intro extends StatefulWidget {
  const Intro({super.key, required this.done});
  final VoidCallback done;
  @override
  State<Intro> createState() => _IntroState();
}

class _IntroState extends State<Intro> with SingleTickerProviderStateMixin {
  late final c = AnimationController(vsync: this, duration: const Duration(milliseconds: 3200))
    ..forward().whenComplete(widget.done);
  @override
  void dispose() {
    c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Material(
      color: const Color(0xFF050506),
      child: AnimatedBuilder(animation: c, builder: (_, __) => CustomPaint(size: Size.infinite, painter: _Paint(c.value))));
}

class _Paint extends CustomPainter {
  _Paint(this.t);
  final double t;
  static const green = Color(0xFF10B981), mint = Color(0xFF5EF2C8);

  double part(double a, double b) => Curves.easeOutCubic.transform(((t - a) / (b - a)).clamp(0.0, 1.0));

  @override
  void paint(Canvas cv, Size s) {
    final mid = Offset(s.width / 2, s.height * .4);
    final glow = part(.25, .5);
    cv.drawCircle(mid, 260, Paint()..shader = RadialGradient(colors: [green.withOpacity(.45 * glow), Colors.transparent]).createShader(Rect.fromCircle(center: mid, radius: 260)));
    for (var i = 0; i < 14; i++) {
      final k = part(i % 5 * .03, .45 + i % 5 * .03);
      final x = -200 + k * (s.width + 300), y = s.height * ((i * 37) % 95) / 100;
      if (k < 1) cv.drawLine(Offset(x, y), Offset(x + 60 + i % 4 * 40, y), Paint()..color = mint.withOpacity(.6 * (1 - k))..strokeWidth = 2);
    }
    for (final d in [0.0, .07]) {
      final k = part(.34 + d, .68 + d);
      if (k > 0 && k < 1) cv.drawCircle(mid, 40 + k * 260, Paint()..style = PaintingStyle.stroke..strokeWidth = 3..color = mint.withOpacity(1 - k));
    }
    void shape(List<double> p, Color color, double dy, [double scale = 1, bool glows = false]) {
      final path = Path()..moveTo(p[0], p[1]);
      for (var i = 2; i < p.length; i += 2) {
        path.lineTo(p[i], p[i + 1]);
      }
      cv.save();
      cv.translate(mid.dx - 100, mid.dy - 100 + dy);
      if (scale != 1) {
        cv.translate(158, 58);
        cv.rotate((1 - scale) * -pi / 2);
        cv.scale(scale);
        cv.translate(-158, -58);
      }
      path.close();
      if (glows) cv.drawPath(path, Paint()..color = mint..maskFilter = const MaskFilter.blur(BlurStyle.normal, 9));
      cv.drawPath(path, Paint()..color = color);
      cv.restore();
    }

    shape([100, 28, 176, 160, 138, 148, 100, 80, 62, 148, 24, 160], green, -(1 - part(0, .34)) * s.height);
    shape([112, 68, 76, 122, 98, 122, 86, 174, 128, 108, 104, 108], Colors.white, (1 - part(.08, .38)) * s.height, 1, true);
    shape([150, 34, 166, 34, 166, 50, 182, 50, 182, 66, 166, 66, 166, 82, 150, 82, 150, 66, 134, 66, 134, 50, 150, 50], Colors.white, 0, part(.4, .6));

    void word(String text, double y, double size, double space, double opacity, {bool shine = false}) {
      final x = -1 + 3 * part(.6, .85);
      final paint = Paint();
      if (shine) {
        paint.shader = LinearGradient(begin: Alignment(x - .4, 0), end: Alignment(x + .4, 0), colors: [Colors.white.withOpacity(opacity), mint.withOpacity(opacity), Colors.white.withOpacity(opacity)])
            .createShader(Rect.fromLTWH(0, y, s.width, size * 1.4));
      } else {
        paint.color = mint.withOpacity(opacity);
      }
      final tp = TextPainter(text: TextSpan(text: text, style: TextStyle(fontSize: size, fontWeight: FontWeight.bold, letterSpacing: space, foreground: paint)), textDirection: TextDirection.ltr)..layout();
      tp.paint(cv, Offset((s.width - tp.width) / 2, y));
    }

    final n = part(.36, .62);
    word('RT THUNDER', mid.dy + 120, 34, 14 - 12 * n, n, shine: true);
    word('RETAIL', mid.dy + 168 + 14 * (1 - part(.5, .7)), 16, 10, part(.5, .7));
    cv.drawRect(Rect.fromLTWH(s.width / 2 - 90, s.height - 56, 180, 3), Paint()..color = const Color(0xFF1C2623));
    final bar = Rect.fromLTWH(s.width / 2 - 90, s.height - 56, 180 * part(.4, 1), 3);
    cv.drawRect(bar, Paint()..color = green);
    final flash = t > .34 && t < .48 ? .3 * (1 - (t - .34) / .14) : 0.0;
    cv.drawRect(Offset.zero & s, Paint()..color = mint.withOpacity(flash));
  }

  @override
  bool shouldRepaint(_Paint old) => old.t != t;
}
