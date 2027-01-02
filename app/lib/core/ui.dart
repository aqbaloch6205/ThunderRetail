import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Same in both modes (brand colours).
const green = Color(0xFF10B981), mint = Color(0xFF5EF2C8), ink = Color(0xFF04241A), forest = Color(0xFF047857);

/// Light / dark mode, saved like the language.
final lightMode = ValueNotifier(false);
Future<void> setLight(bool v) async {
  lightMode.value = v;
  (await SharedPreferences.getInstance()).setBool('light', v);
}

Color _pick(int light, int dark) => Color(lightMode.value ? light : dark);
Color get panel => _pick(0xFFFFFFFF, 0xFF111816);
Color get fieldFill => _pick(0xFFF7F8FA, 0xFF111816);
Color get chip => _pick(0xFFE4E7EB, 0xFF1F2A27);
Color get line => _pick(0xFFE1E4E8, 0xFF22302B);
Color get strong => _pick(0xFF111418, 0xFFFFFFFF);
Color get muted => _pick(0xFF5C6670, 0xFFA9B8B3);
Color get accent => _pick(0xFF047857, 0xFF5EF2C8);
Color get red => _pick(0xFFC62828, 0xFFFF8A80);
Color get amber => _pick(0xFF9A5B00, 0xFFFEBC2E);

/// 0 = English, 1 = Roman Urdu, 2 = Urdu script (Pakistan).
final language = ValueNotifier(0);
String tr(String en, String roman, [String? script]) => switch (language.value) {
      1 => roman,
      2 => script ?? roman,
      _ => en,
    };
Future<void> setLanguage(int v) async {
  language.value = v;
  (await SharedPreferences.getInstance()).setInt('language', v);
}

/// One background behind the whole window: flat grey in light, gradient in dark.
BoxDecoration get backdrop => lightMode.value
    ? const BoxDecoration(color: Color(0xFFF1F2F5))
    : const BoxDecoration(gradient: RadialGradient(center: Alignment(-.7, -.7), radius: 1.3, colors: [Color(0xFF0B3D2E), Color(0xFF050506)]));

Widget card(Widget child) => Container(
    padding: const EdgeInsets.all(20),
    decoration: BoxDecoration(color: panel, borderRadius: BorderRadius.circular(24), border: lightMode.value ? null : Border.all(color: line)),
    child: Material(type: MaterialType.transparency, child: child));

/// One segmented control for the whole app: sliding green pill, same colours in both modes.
Widget segmented<T>(Map<T, String> items, T selected, ValueChanged<T> pick, {double? width, double height = 40}) {
  final keys = items.keys.toList();
  return Container(
      width: width,
      height: height,
      padding: EdgeInsets.all(height < 40 ? 3 : 4),
      decoration: BoxDecoration(color: chip, borderRadius: BorderRadius.circular(20)),
      child: Stack(children: [
        AnimatedAlign(
            duration: const Duration(milliseconds: 280),
            curve: Curves.easeOutCubic,
            alignment: Alignment(-1 + 2 * keys.indexOf(selected) / (keys.length - 1), 0),
            child: FractionallySizedBox(widthFactor: 1 / keys.length, heightFactor: 1, child: DecoratedBox(decoration: BoxDecoration(color: green, borderRadius: BorderRadius.circular(16))))),
        Row(children: [
          for (final k in keys)
            Expanded(child: Semantics(selected: k == selected, button: true, child: Material(type: MaterialType.transparency, child: InkWell(
                borderRadius: BorderRadius.circular(16),
                onTap: () => pick(k),
                child: Center(child: Text(items[k]!, style: TextStyle(fontSize: height < 40 ? 12 : 14, fontWeight: FontWeight.w600, color: k == selected ? ink : muted))))))),
        ]),
      ]));
}

/// For the top bar. Short labels on the phone.
Widget languageSwitch({bool short = false}) => segmented<int>(
    {0: short ? 'EN' : 'English', 1: short ? 'RO' : 'Roman Urdu', 2: short ? 'UR' : 'Urdu'},
    language.value,
    setLanguage,
    width: short ? 110 : 240,
    height: 28);

/// Sun / moon switch for the top bar.
Widget themeToggle() {
  final on = lightMode.value;
  return Semantics(
      button: true,
      label: on ? tr('Dark mode', 'Dark mode', 'ڈارک موڈ') : tr('Light mode', 'Light mode', 'لائٹ موڈ'),
      child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: () => setLight(!on),
          child: AnimatedContainer(
              duration: const Duration(milliseconds: 250),
              width: 56,
              height: 28,
              padding: const EdgeInsets.all(3),
              alignment: on ? Alignment.centerLeft : Alignment.centerRight,
              decoration: BoxDecoration(color: chip, borderRadius: BorderRadius.circular(14)),
              child: CircleAvatar(radius: 11, backgroundColor: green, child: Icon(on ? Icons.light_mode : Icons.dark_mode, size: 14, color: ink)))));
}

class Field {
  Field(this.label, this.help, this.check, {String text = '', this.secret = false, this.number = false, this.hint}) : hidden = secret, c = TextEditingController(text: text);
  final String Function() label, help;
  final String Function()? hint;
  final String? Function(String) check;
  final bool secret, number;
  bool hidden, touched = false;
  final TextEditingController c;
  String get value => c.text.trim();
  bool get ok => check(c.text) == null;

  void reset() {
    c.clear();
    touched = false;
  }

  /// No error until the user has typed in the field or left it.
  Widget view(VoidCallback changed, {VoidCallback? onTap, IconData? icon, VoidCallback? onSubmit, bool bare = false, bool autofocus = false, bool inside = false}) => Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: StatefulBuilder(builder: (_, redraw) {
        final error = touched ? check(c.text) : null;
        final good = ok && c.text.isNotEmpty;
        OutlineInputBorder edge(Color color, [double width = 1]) => OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide(color: color, width: width));
        return Focus(
            canRequestFocus: false,
            skipTraversal: true,
            onFocusChange: (focused) {
              if (!focused && onTap == null) redraw(() => touched = true);
            },
            child: TextField(
                controller: c,
                autofocus: autofocus,
                obscureText: hidden,
                readOnly: onTap != null,
                onTap: onTap,
                textInputAction: onSubmit != null ? TextInputAction.done : icon != null ? TextInputAction.next : null,
                onSubmitted: onSubmit == null ? null : (_) => onSubmit(),
                keyboardType: number ? const TextInputType.numberWithOptions(decimal: true) : null,
                onChanged: (_) {
                  touched = true;
                  changed();
                },
                decoration: InputDecoration(
                    prefixIcon: icon == null ? null : Icon(icon, size: 20),
                    labelText: bare ? null : '${label()} *',
                    floatingLabelBehavior: inside ? FloatingLabelBehavior.always : null,
                    hintText: inside ? help() : hint?.call(),
                    helperText: bare || inside ? null : help(),
                    helperMaxLines: 2,
                    errorText: error,
                    errorMaxLines: 2,
                    filled: true,
                    fillColor: fieldFill,
                    enabledBorder: edge(good && !bare && !inside ? green : line),
                    focusedBorder: edge(accent, 2),
                    errorBorder: edge(red),
                    focusedErrorBorder: edge(red, 2),
                    suffixIcon: secret
                        ? IconButton(
                            tooltip: hidden ? tr('Show password', 'Password dikhayein', 'پاس ورڈ دکھائیں') : tr('Hide password', 'Password chhupayein', 'پاس ورڈ چھپائیں'),
                            icon: Icon(hidden ? Icons.visibility_outlined : Icons.visibility_off_outlined),
                            onPressed: () => redraw(() => hidden = !hidden))
                        : good
                            ? const Icon(Icons.check_circle, color: green)
                            : null)));
      }));
}

String? notEmpty(String v) => v.trim().isEmpty ? tr('This field is required.', 'Ye field zaroori hai.', 'یہ خانہ ضروری ہے۔') : null;
String? whole(String v, int min, int max) {
  final n = int.tryParse(v.trim());
  return n == null || n < min || n > max ? tr('Enter a whole number from $min to $max.', '$min se $max tak poora number likhein.', '$min سے $max تک پورا نمبر لکھیں۔') : null;
}

class Mark extends StatelessWidget {
  const Mark(this.size, {super.key, this.onLight = 0});
  final double size;

  /// 0 = white bolt and cross (dark backgrounds), 1 = deep green ones (light backgrounds).
  final double onLight;
  @override
  Widget build(BuildContext context) => CustomPaint(size: Size.square(size), painter: _Mark(onLight));
}

class _Mark extends CustomPainter {
  _Mark(this.onLight);
  final double onLight;

  @override
  void paint(Canvas c, Size s) {
    c.scale(s.width / 200);
    Path shape(List<double> p) => Path()..addPolygon([for (var i = 0; i < p.length; i += 2) Offset(p[i], p[i + 1])], true);
    c.drawPath(shape([100, 28, 176, 160, 138, 148, 100, 80, 62, 148, 24, 160]), Paint()..color = green);
    final white = Paint()..color = Color.lerp(Colors.white, ink, onLight)!;
    final bolt = shape([112, 68, 76, 122, 98, 122, 86, 174, 128, 108, 104, 108]);
    // A thin gap in the page colour keeps the bolt crisp where it crosses the wing.
    if (onLight > 0) c.drawPath(bolt, Paint()..style = PaintingStyle.stroke..strokeWidth = 10..color = const Color(0xFFF1F2F5).withOpacity(onLight));
    c.drawPath(bolt, white);
    c.drawPath(shape([150, 34, 166, 34, 166, 50, 182, 50, 182, 66, 166, 66, 166, 82, 150, 82, 150, 66, 134, 66, 134, 50, 150, 50]), white);
  }

  @override
  bool shouldRepaint(_Mark old) => old.onLight != onLight;
}
