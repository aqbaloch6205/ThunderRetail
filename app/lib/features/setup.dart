import 'dart:io';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../core/api.dart';
import '../core/brand.dart';
import '../core/ui.dart';

/// Windows: database setup. Android: pairing with the shop PC.
class Setup extends StatefulWidget {
  const Setup({super.key, required this.done, this.animate = false});
  final VoidCallback done;
  final bool animate;
  @override
  State<Setup> createState() => _SetupState();
}

class _SetupState extends State<Setup> with TickerProviderStateMixin {
  late final move = AnimationController(vsync: this, duration: const Duration(milliseconds: 1300), value: widget.animate ? 0 : 1);
  late final pulse = AnimationController(vsync: this, duration: const Duration(milliseconds: 900));
  final pc = Platform.isWindows;
  String Function()? status;
  bool failed = false, busy = false, linked = false;
  int fails = 0;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.of(context).disableAnimations) {
      move.value = 1;
    } else if (!move.isCompleted && !move.isAnimating) {
      move.forward();
    }
  }

  @override
  void dispose() {
    move.dispose();
    pulse.dispose();
    super.dispose();
  }

  late final fields = pc
      ? [
          Field(() => tr('Server', 'Server', 'سرور'), () => tr('Use localhost if the database is on this PC.', 'Database isi PC par ho to localhost likhein.', 'اگر ڈیٹا بیس اسی پی سی پر ہو تو localhost لکھیں۔'), notEmpty, text: 'localhost'),
          Field(() => 'Port', () => tr('Default: 5432', 'Default: 5432', 'ڈیفالٹ: 5432'), (v) => whole(v, 1, 65535), text: '5432', number: true),
          Field(() => tr('Database name', 'Database ka naam', 'ڈیٹا بیس کا نام'), () => tr('Created if it does not exist.', 'Na ho to khud ban jayega.', 'اگر موجود نہ ہو تو خود بن جائے گا۔'),
              (v) => RegExp(r'^[A-Za-z_]\w*$').hasMatch(v.trim()) ? null : tr('Use letters, numbers and _ only.', 'Sirf letters, numbers aur _ likhein.', 'صرف حروف، نمبر اور _ استعمال کریں۔'), text: 'rt_thunder'),
          Field(() => tr('Username', 'Username', 'صارف نام'), () => tr('PostgreSQL user', 'PostgreSQL ka user', 'PostgreSQL صارف'), notEmpty, text: 'postgres'),
          Field(() => tr('Password', 'Password', 'پاس ورڈ'), () => tr('Set during PostgreSQL install.', 'Jo install ke waqt rakha tha.', 'جو PostgreSQL انسٹال کے وقت رکھا گیا تھا۔'), notEmpty, secret: true),
        ]
      : [
          Field(() => tr('PC IP address', 'PC ka IP', 'پی سی کا IP پتہ'), () => tr('Shown on the PC home screen.', 'PC ki home screen par likha hai.', 'پی سی کی ہوم اسکرین پر دکھایا گیا ہے۔'), notEmpty, hint: () => tr('e.g. 192.168.1.10', 'Misal: 192.168.1.10', 'مثال: 192.168.1.10')),
          Field(() => 'Port', () => tr('Default: 8080', 'Default: 8080', 'ڈیفالٹ: 8080'), (v) => whole(v, 1, 65535), text: '8080', number: true),
          Field(() => tr('Pairing code', 'Pairing code', 'پیرنگ کوڈ'), () => tr('6 digits shown on the PC.', 'PC par dikhne wale 6 hindse.', '6 ہندسے جو پی سی پر دکھائے گئے ہیں۔'),
              (v) => RegExp(r'^\d{6}$').hasMatch(v.trim()) ? null : tr('Enter all 6 digits.', 'Poore 6 hindse likhein.', 'تمام 6 ہندسے درج کریں۔'), number: true, hint: () => tr('e.g. 123456', 'Misal: 123456', 'مثال: 123456')),
        ];

  bool get ready => !busy && fields.every((f) => f.ok);

  /// Says what is still missing, not just how many fields are done.
  String get hintLine {
    final missing = [for (final f in fields) if (!f.ok) f.label()];
    return missing.isEmpty
        ? tr('All set. Test the connection or save.', 'Sab tayyar. Connection test karein ya save karein.', 'سب تیار ہے۔ کنکشن ٹیسٹ کریں یا محفوظ کریں۔')
        : tr('Still needed: ${missing.join(', ')}', 'Abhi baaki: ${missing.join(', ')}', 'ابھی باقی: ${missing.join(', ')}');
  }

  /// Turns a technical error into the next step to take.
  String why(Object e) {
    final m = '$e'.toLowerCase();
    if (e is ApiError) {
      if (e.status == 429) return tr('Too many tries. Wait 1 minute.', 'Bohat koshishen ho gayin. 1 minute rukein.', 'بہت زیادہ کوششیں کر لیں۔ ایک منٹ انتظار کریں۔');
      if (e.status == 401) return tr('Wrong pairing code. Check it on the PC.', 'Pairing code galat hai. PC par dekhein.', 'پیرنگ کوڈ غلط ہے۔ پی سی پر دیکھیں۔');
      if (m.contains('password authentication')) return tr('Wrong password or username. Use the one set during PostgreSQL install.', 'Password ya username galat hai. PostgreSQL install wala likhein.', 'پاس ورڈ یا صارف نام غلط ہے۔ PostgreSQL انسٹال کے وقت والا لکھیں۔');
      if (m.contains('refused') || m.contains('timeout')) return tr('PostgreSQL is not answering. Check that it is running, and check the port.', 'PostgreSQL jawab nahi de raha. Check karein ke chal raha hai, aur port bhi.', 'PostgreSQL جواب نہیں دے رہا۔ چیک کریں کہ یہ چل رہا ہے اور پورٹ بھی دیکھیں۔');
      return '${tr('Connection failed.', 'Connection nahi hua.', 'کنکشن ناکام۔')} $e';
    }
    return pc
        ? tr('Server is not running. Open start_server.bat, then try again.', 'Server band hai. start_server.bat chalayein, phir dobara koshish karein.', 'سرور چل نہیں رہا۔ start_server.bat کھولیں، پھر دوبارہ کوشش کریں۔')
        : tr('Shop PC not found. Check Wi-Fi, IP and that the server is running.', 'Shop PC nahi mila. Wi-Fi, IP aur server check karein.', 'شاپ پی سی نہیں ملا۔ Wi-Fi، IP اور سرور چیک کریں کہ چل رہا ہے۔');
  }

  Future<void> run(bool save) async {
    if (!ready) return;
    FocusScope.of(context).unfocus();
    setState(() { busy = true; failed = false; linked = false; status = () => tr('Connecting…', 'Connect ho raha hai…', 'کنکشن ہو رہا ہے…'); });
    if (!MediaQuery.of(context).disableAnimations) pulse.repeat();
    final v = [for (final f in fields) f.value];
    try {
      if (pc) {
        await Api.call(save ? 'setup' : 'setup/test', {'host': v[0], 'port': int.parse(v[1]), 'database': v[2], 'user': v[3], 'password': fields[4].c.text});
      } else {
        await Api.pair('${v[0]}:${v[1]}', v[2]);
        await Api.call('today');
      }
      if (!mounted) return;
      setState(() { linked = true; status = () => tr('Connection successful.', 'Connection kamyab hai.', 'کنکشن کامیاب۔'); });
      pulse.reset();
      if (save) {
        await Future.delayed(const Duration(milliseconds: 900)); // let the success state be seen
        if (!mounted) return;
        widget.done();
      }
    } catch (e) {
      if (!mounted) return;
      failed = true;
      fails++;
      status = () => why(e);
    }
    if (!mounted) return;
    pulse.reset();
    setState(() => busy = false);
  }

  Widget field(int i, IconData icon) => fields[i].view(() => setState(() { status = null; failed = false; linked = false; }),
      icon: icon, onSubmit: i == fields.length - 1 ? () => run(true) : null);

  Widget pair(Widget a, Widget b) => Row(crossAxisAlignment: CrossAxisAlignment.start, children: [Expanded(flex: 3, child: a), const SizedBox(width: 12), Expanded(flex: 2, child: b)]);

  /// Entrance for the n-th block, after the logo has mostly arrived.
  Widget enter(int n, Widget child) {
    final a = CurvedAnimation(parent: move, curve: Interval(.5 + n * .09, min(1, .88 + n * .09), curve: Curves.easeOutCubic));
    return FadeTransition(
        opacity: a,
        child: SlideTransition(
            position: Tween(begin: const Offset(0, .1), end: Offset.zero).animate(CurvedAnimation(parent: a, curve: Curves.easeOutCubic)),
            child: child));
  }

  Widget section(String title, List<Widget> children) => Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: card(Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Text(title, style: GoogleFonts.spaceGrotesk(fontSize: 17, fontWeight: FontWeight.bold)),
        const SizedBox(height: 14),
        ...children,
      ])));

  /// Live picture of the connection being set up.
  Widget link() {
    final color = failed ? red : linked ? accent : green;
    Widget node(IconData icon, String name, bool on) => Column(mainAxisSize: MainAxisSize.min, children: [
          AnimatedScale(
              scale: on ? 1.06 : 1,
              duration: const Duration(milliseconds: 320),
              curve: Curves.easeOutBack,
              child: AnimatedContainer(
                  duration: const Duration(milliseconds: 300),
                  width: 46,
                  height: 46,
                  decoration: BoxDecoration(color: panel, shape: BoxShape.circle, border: Border.all(color: on ? color : line, width: 2), boxShadow: on ? [BoxShadow(color: color.withOpacity(.25), blurRadius: 12)] : null),
                  child: Icon(icon, size: 22, color: on ? color : muted))),
          const SizedBox(height: 6),
          AnimatedDefaultTextStyle(
              duration: const Duration(milliseconds: 220),
              style: TextStyle(fontSize: 12, color: on ? color : muted, fontWeight: on ? FontWeight.w600 : FontWeight.normal),
              child: Text(name)),
        ]);
    Widget wire() => Expanded(child: Padding(
        padding: const EdgeInsets.fromLTRB(6, 0, 6, 22),
        child: AnimatedBuilder(animation: pulse, builder: (_, __) => LinearProgressIndicator(minHeight: 2, value: busy && !linked && pulse.isAnimating ? pulse.value : linked ? 1 : 0, color: color, backgroundColor: failed ? red.withOpacity(.4) : line))));
    return Row(children: [
      node(pc ? Icons.desktop_windows_outlined : Icons.smartphone, pc ? 'App' : 'Phone', true),
      wire(),
      node(pc ? Icons.dns_outlined : Icons.wifi, pc ? 'Server' : 'Wi-Fi', busy || linked),
      wire(),
      node(pc ? Icons.storage : Icons.desktop_windows_outlined, pc ? 'Database' : 'Shop PC', linked),
    ]);
  }

  Widget footer() {
    final message = status?.call() ?? hintLine;
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, mainAxisSize: MainAxisSize.min, children: [
      Row(children: [
        for (final f in fields)
          Expanded(child: AnimatedContainer(duration: const Duration(milliseconds: 300), height: 4, margin: const EdgeInsets.symmetric(horizontal: 2), decoration: BoxDecoration(color: f.ok ? green : line, borderRadius: BorderRadius.circular(2)))),
      ]),
      const SizedBox(height: 8),
      TweenAnimationBuilder<double>(
          key: ValueKey(fails),
          tween: Tween(begin: fails == 0 ? 1 : 0, end: 1),
          duration: const Duration(milliseconds: 450),
          builder: (_, v, child) => Transform.translate(offset: Offset(sin(v * pi * 6) * 8 * (1 - v), 0), child: child),
          child: Semantics(liveRegion: true, child: AnimatedSwitcher(
              duration: const Duration(milliseconds: 220),
              child: Text(message, key: ValueKey(message), maxLines: 3, overflow: TextOverflow.ellipsis, textAlign: TextAlign.center, style: TextStyle(color: failed ? red : linked ? accent : muted))))),
      const SizedBox(height: 10),
      Row(children: [
        Expanded(flex: 2, child: OutlinedButton(onPressed: ready ? () => run(false) : null, child: Text(tr('Test connection', 'Connection test karein', 'کنکشن ٹیسٹ کریں'), textAlign: TextAlign.center))),
        const SizedBox(width: 12),
        Expanded(flex: 3, child: FilledButton(
            onPressed: ready ? () => run(true) : null,
            child: busy
                ? linked
                    ? const Icon(Icons.check_circle, color: green)
                    : const SizedBox.square(dimension: 20, child: CircularProgressIndicator(strokeWidth: 2.5))
                : Text(tr('Save and start', 'Save karke shuru karein', 'محفوظ اور شروع'), textAlign: TextAlign.center))),
      ]),
    ]);
  }

  @override
  Widget build(BuildContext context) {
    final sections = pc
        ? <Widget>[]
        : [
            section('Shop PC', [field(0, Icons.lan_outlined), field(1, Icons.numbers)]),
            section('Pairing', [field(2, Icons.key_outlined)]),
          ];
    final title = pc ? tr('Database setup', 'Database setup', 'ڈیٹا بیس کی سیٹ اپ') : tr('Connect to shop PC', 'Shop PC se jorein', 'شاپ پی سی سے جڑیں');
    Widget input(int i) => Semantics(label: fields[i].label(), child: fields[i].view(() => setState(() { status = null; failed = false; linked = false; }),
        inside: true, autofocus: i == 4, onSubmit: i == 4 ? () => run(true) : null));
    final tone = failed ? red : linked || ready ? accent : muted;
    final pcForm = AbsorbPointer(
        absorbing: busy,
        child: Center(child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 680),
            child: Padding(
                padding: const EdgeInsets.fromLTRB(32, 44, 48, 44),
                child: ScrollConfiguration(
                    behavior: ScrollConfiguration.of(context).copyWith(scrollbars: false),
                    child: SingleChildScrollView(child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                      enter(0, Row(children: [
                        Expanded(child: Text(title, style: GoogleFonts.spaceGrotesk(fontSize: 30, fontWeight: FontWeight.bold))),
                      ])),
                      const SizedBox(height: 4),
                      enter(0, Text(tr('First time only. Enter your PostgreSQL details.', 'Sirf pehli dafa. PostgreSQL ki details likhein.', 'صرف پہلی بار۔ اپنی PostgreSQL تفصیلات درج کریں۔'), style: TextStyle(color: muted))),
                      const SizedBox(height: 20),
                      if (pc) enter(1, card(Padding(padding: const EdgeInsets.only(top: 6), child: Column(children: [
                        Row(crossAxisAlignment: CrossAxisAlignment.start, children: [Expanded(child: input(0)), const SizedBox(width: 8), SizedBox(width: 130, child: input(1))]),
                        const SizedBox(height: 6),
                        input(2),
                        const SizedBox(height: 6),
                        Row(crossAxisAlignment: CrossAxisAlignment.start, children: [Expanded(child: input(3)), const SizedBox(width: 8), Expanded(child: input(4))]),
                        Divider(color: line, height: 12),
                        const SizedBox(height: 8),
                        Semantics(liveRegion: true, child: Row(children: [
                          Icon(failed ? Icons.error_outline : linked || ready ? Icons.check_circle_outline : Icons.info_outline, size: 18, color: tone),
                          const SizedBox(width: 8),
                          Expanded(child: Text(status?.call() ?? hintLine, maxLines: 3, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 13, color: tone))),
                        ])),
                        const SizedBox(height: 14),
                        Row(children: [
                          Expanded(flex: 2, child: OutlinedButton.icon(
                              style: OutlinedButton.styleFrom(minimumSize: const Size(64, 50), foregroundColor: accent, side: BorderSide(color: green.withOpacity(.45)), shape: const StadiumBorder()),
                              onPressed: ready ? () => run(false) : null,
                              icon: const Icon(Icons.bolt, size: 18),
                              label: Text(tr('Test connection', 'Connection test karein', 'کنکشن ٹیسٹ کریں'), textAlign: TextAlign.center))),
                          const SizedBox(width: 8),
                          Expanded(flex: 3, child: FilledButton.icon(
                              style: FilledButton.styleFrom(minimumSize: const Size(64, 50), disabledBackgroundColor: green.withOpacity(.22), disabledForegroundColor: accent.withOpacity(.55), shape: const StadiumBorder()),
                              onPressed: ready ? () => run(true) : null,
                              iconAlignment: IconAlignment.end,
                              icon: busy
                                  ? const SizedBox.square(dimension: 18, child: CircularProgressIndicator(strokeWidth: 2.5))
                                  : const Icon(Icons.arrow_forward, size: 18),
                              label: Text(tr('Save and start', 'Save karke shuru karein', 'محفوظ اور شروع'), textAlign: TextAlign.center))),
                        ]),
                      ])))),
                    ])))))));
    final form = AbsorbPointer(
        absorbing: busy,
        child: Column(children: [
          Expanded(child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(20, 4, 20, 8),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                enter(0, Text(title, style: GoogleFonts.spaceGrotesk(fontSize: 28, fontWeight: FontWeight.bold))),
                enter(0, Text(tr('Keep the phone and PC on the same Wi-Fi. All fields are required (*).', 'Phone aur PC ek hi Wi-Fi par rakhein. Tamam fields zaroori hain (*).', 'فون اور پی سی ایک ہی Wi-Fi پر رکھیں۔ تمام خانے ضروری ہیں (*)۔'), style: TextStyle(color: muted))),
                const SizedBox(height: 18),
                for (var i = 0; i < sections.length; i++) enter(i + 1, sections[i]),
              ]))),
          enter(3, Padding(padding: const EdgeInsets.fromLTRB(20, 4, 20, 16), child: footer())),
        ]));

    final safe = MediaQuery.of(context).padding.top;
    return LayoutBuilder(builder: (context, box) {
      final from = stageCentre(box.biggest);
      final to = pc ? Offset(180, box.maxHeight / 2 - 71) : Offset(box.maxWidth / 2, safe + 80);
      return AnimatedBuilder(animation: move, builder: (_, __) {
        final t = const Interval(0, .7, curve: Curves.easeInOutCubic).transform(move.value);
        final at = Offset.lerp(from, to, t)!;
        final size = 200 + ((pc ? 176 : 64) - 200) * t;
        final scale = 1 - .2 * t;
        return Stack(children: [
          Positioned.fill(child: ColoredBox(color: night.withOpacity(1 - t))),
          glow(at, 260 - (pc ? 60 : 150) * t, (.45 - .15 * t) * (lightMode.value ? 1 - t : 1)),
          Positioned(left: pc ? 360 : 0, right: 0, top: pc ? 0 : safe + 120, bottom: 0, child: IgnorePointer(
              ignoring: move.value < .8,
              child: SafeArea(top: false, child: pc ? pcForm : Align(alignment: Alignment.topCenter, child: ConstrainedBox(constraints: const BoxConstraints(maxWidth: 600), child: form))))),
          Positioned(left: at.dx - size / 2, top: at.dy - size / 2, child: Mark(size, onLight: lightMode.value ? t : 0)),
          // The name travels with the logo on PC and fades out on the phone.
          Positioned(
              left: at.dx - Wordmark.width / 2,
              top: at.dy + size / 2 + 20 - 4 * t,
              child: Opacity(opacity: pc ? 1 : (1 - t * 2).clamp(0.0, 1.0), child: Transform.scale(scale: scale, alignment: Alignment.topCenter, child: Wordmark(onLight: lightMode.value ? t : 0)))),
          if (pc) Positioned(left: 36, width: 288, top: box.maxHeight / 2 + 147, child: enter(2, link())),
        ]);
      });
    });
  }
}
