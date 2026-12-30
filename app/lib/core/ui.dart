import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

const green = Color(0xFF10B981), mint = Color(0xFF5EF2C8), ink = Color(0xFF04241A), panel = Color(0xFF111816),
    line = Color(0xFF22302B), muted = Color(0xFFA9B8B3), red = Color(0xFFFF8A80), amber = Color(0xFFFEBC2E);

final urdu = ValueNotifier(false);
String tr(String en, String ur) => urdu.value ? ur : en;
Future<void> setUrdu(bool v) async {
  urdu.value = v;
  (await SharedPreferences.getInstance()).setBool('urdu', v);
}

/// One gradient behind the whole window, so no panel edge shows.
const backdrop = BoxDecoration(gradient: RadialGradient(center: Alignment(-.7, -.7), radius: 1.3, colors: [Color(0xFF0B3D2E), Color(0xFF050506)]));

Widget card(Widget child) => Container(
    padding: const EdgeInsets.all(20),
    decoration: BoxDecoration(color: panel, borderRadius: BorderRadius.circular(18), border: Border.all(color: line)),
    child: Material(type: MaterialType.transparency, child: child));

Widget languageSwitch() => SegmentedButton<bool>(
    showSelectedIcon: false,
    segments: const [ButtonSegment(value: false, label: Text('English')), ButtonSegment(value: true, label: Text('Roman Urdu'))],
    selected: {urdu.value},
    onSelectionChanged: (s) => setUrdu(s.first));

class Field {
  Field(this.label, this.help, this.check, {String text = '', this.secret = false}) : c = TextEditingController(text: text);
  final String Function() label, help;
  final String? Function(String) check;
  final bool secret;
  final TextEditingController c;
  String get value => c.text.trim();
  bool get ok => check(c.text) == null;

  Widget view(VoidCallback changed, {VoidCallback? onTap}) => Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: TextFormField(
          controller: c,
          obscureText: secret,
          readOnly: onTap != null,
          onTap: onTap,
          onChanged: (_) => changed(),
          autovalidateMode: AutovalidateMode.always,
          validator: (v) => check(v ?? ''),
          decoration: InputDecoration(labelText: '${label()} *', helperText: help(), filled: true, fillColor: panel, border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)))));
}

String? required(String v) => v.trim().isEmpty ? tr('This field is required.', 'Ye field zaroori hai.') : null;
String? whole(String v, int min, int max) {
  final n = int.tryParse(v.trim());
  return n == null || n < min || n > max ? tr('Enter a whole number from $min to $max.', '$min se $max tak poora number likhein.') : null;
}

class Mark extends StatelessWidget {
  const Mark(this.size, {super.key});
  final double size;
  @override
  Widget build(BuildContext context) => CustomPaint(size: Size.square(size), painter: _Mark());
}

class _Mark extends CustomPainter {
  @override
  void paint(Canvas c, Size s) {
    c.scale(s.width / 200);
    Path shape(List<double> p) => Path()..addPolygon([for (var i = 0; i < p.length; i += 2) Offset(p[i], p[i + 1])], true);
    c.drawPath(shape([100, 28, 176, 160, 138, 148, 100, 80, 62, 148, 24, 160]), Paint()..color = green);
    final white = Paint()..color = Colors.white;
    c.drawPath(shape([112, 68, 76, 122, 98, 122, 86, 174, 128, 108, 104, 108]), white);
    c.drawPath(shape([150, 34, 166, 34, 166, 50, 182, 50, 182, 66, 166, 66, 166, 82, 150, 82, 150, 66, 134, 66, 134, 50, 150, 50]), white);
  }

  @override
  bool shouldRepaint(_Mark old) => false;
}
