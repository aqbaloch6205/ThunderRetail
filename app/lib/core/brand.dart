import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'ui.dart';

/// Shared by intro, loading and setup so the logo and name never jump between them.
const night = Color(0xFF050506);
Offset stageCentre(Size s) => Offset(s.width / 2, s.height * .4);

Widget glow(Offset at, double radius, double alpha) => Positioned.fromRect(
    rect: Rect.fromCircle(center: at, radius: radius),
    child: IgnorePointer(child: DecoratedBox(decoration: BoxDecoration(shape: BoxShape.circle, gradient: RadialGradient(colors: [green.withOpacity(alpha), green.withOpacity(0)])))));

class Wordmark extends StatelessWidget {
  const Wordmark({super.key, this.name = 1, this.sub = 1, this.shine = 1, this.onLight = 0});
  final double name, sub, shine;

  /// 0 = white text for dark backgrounds, 1 = dark text for light ones.
  final double onLight;
  static const width = 340.0, height = 80.0;

  @override
  Widget build(BuildContext context) {
    final x = -2 + 4 * shine;
    final base = Color.lerp(Colors.white, ink, onLight)!, tint = Color.lerp(mint, forest, onLight)!;
    return SizedBox(width: width, height: height, child: FittedBox(fit: BoxFit.scaleDown, alignment: Alignment.topCenter, child: Column(children: [
      Opacity(opacity: name, child: ShaderMask(
          shaderCallback: (r) => LinearGradient(begin: Alignment(x - .5, 0), end: Alignment(x + .5, 0), colors: [base, tint, base]).createShader(r),
          child: Text('RT THUNDER', style: GoogleFonts.spaceGrotesk(fontSize: 34, height: 1.2, fontWeight: FontWeight.bold, letterSpacing: 10 - 8 * name, color: Colors.white)))),
      const SizedBox(height: 6),
      Opacity(opacity: sub, child: Text('RETAIL', style: GoogleFonts.spaceGrotesk(fontSize: 16, height: 1.2, letterSpacing: 10, color: tint))),
    ])));
  }
}

/// The last intro frame, shown while the app loads.
class BrandStill extends StatelessWidget {
  const BrandStill({super.key});
  @override
  Widget build(BuildContext context) => LayoutBuilder(builder: (_, box) {
        final mid = stageCentre(box.biggest);
        return ColoredBox(color: night, child: Stack(children: [
          glow(mid, 260, .45),
          Positioned(left: mid.dx - 100, top: mid.dy - 100, child: const Mark(200)),
          Positioned(left: mid.dx - Wordmark.width / 2, top: mid.dy + 120, child: const Wordmark()),
          Positioned(left: mid.dx - 14, top: mid.dy + 224, child: const SizedBox.square(dimension: 28, child: CircularProgressIndicator(strokeWidth: 2.5))),
        ]));
      });
}
