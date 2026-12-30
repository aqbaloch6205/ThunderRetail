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
          Field(() => 'Host', () => tr('Use localhost if the database is on this PC.', 'Database isi PC par ho to localhost likhein.'), notEmpty, text: 'localhost'),
          Field(() => 'Port', () => tr('Default: 5432', 'Default: 5432'), (v) => whole(v, 1, 65535), text: '5432', number: true),
          Field(() => tr('Database name', 'Database ka naam'), () => tr('Created if it does not exist.', 'Na ho to khud ban jayega.'),
              (v) => RegExp(r'^[A-Za-z_]\w*$').hasMatch(v.trim()) ? null : tr('Use letters, numbers and _ only.', 'Sirf letters, numbers aur _ likhein.'), text: 'rt_thunder'),
          Field(() => tr('Username', 'Username'), () => tr('PostgreSQL user', 'PostgreSQL ka user'), notEmpty, text: 'postgres'),
          Field(() => tr('Password', 'Password'), () => tr('Set during PostgreSQL install.', 'Jo install ke waqt rakha tha.'), notEmpty, secret: true),
        ]
      : [
          Field(() => tr('PC IP address', 'PC ka IP'), () => tr('Shown on the PC home screen.', 'PC ki home screen par likha hai.'), notEmpty, hint: () => tr('e.g. 192.168.1.10', 'Misal: 192.168.1.10')),
          Field(() => 'Port', () => tr('Default: 8080', 'Default: 8080'), (v) => whole(v, 1, 65535), text: '8080', number: true),
          Field(() => tr('Pairing code', 'Pairing code'), () => tr('6 digits shown on the PC.', 'PC par dikhne wale 6 hindse.'),
              (v) => RegExp(r'^\d{6}$').hasMatch(v.trim()) ? null : tr('Enter all 6 digits.', 'Poore 6 hindse likhein.'), number: true, hint: () => tr('e.g. 123456', 'Misal: 123456')),
        ];

  bool get ready => !busy && fields.every((f) => f.ok);

  Future<void> run(bool save) async {
    if (!ready) return;
    FocusScope.of(context).unfocus();
    setState(() { busy = true; failed = false; linked = false; status = () => tr('Connecting…', 'Connect ho raha hai…'); });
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
      setState(() { linked = true; status = () => tr('Connection successful.', 'Connection kamyab hai.'); });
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
      status = () => '${tr('Connection failed. Check the details and that the server is running.', 'Connection nahi hua. Details aur server check karein.')}\n$e';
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
    final a = CurvedAnimation(parent: move, curve: Interval(.45 + n * .1, min(1.0, .75 + n * .1), curve: Curves.easeOutCubic));
    return FadeTransition(opacity: a, child: SlideTransition(position: Tween(begin: const Offset(0, .12), end: Offset.zero).animate(a), child: child));
  }

  Widget section(String title, List<Widget> children) => Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: card(Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Text(title, style: GoogleFonts.spaceGrotesk(fontSize: 17, fontWeight: FontWeight.bold)),
        const SizedBox(height: 14),
        ...children,
      ])));

  Widget language() => Container(
      width: 240,
      height: 40,
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(color: panel, borderRadius: BorderRadius.circular(12), border: Border.all(color: line)),
      child: Stack(children: [
        AnimatedAlign(
            duration: const Duration(milliseconds: 280),
            curve: Curves.easeOutCubic,
            alignment: urdu.value ? Alignment.centerRight : Alignment.centerLeft,
            child: FractionallySizedBox(widthFactor: .5, heightFactor: 1, child: DecoratedBox(decoration: BoxDecoration(color: green, borderRadius: BorderRadius.circular(9))))),
        Row(children: [
          for (final v in [false, true])
            Expanded(child: Semantics(selected: urdu.value == v, button: true, child: Material(type: MaterialType.transparency, child: InkWell(
                borderRadius: BorderRadius.circular(9),
                onTap: () => setUrdu(v),
                child: Center(child: Text(v ? 'Roman Urdu' : 'English', style: TextStyle(fontWeight: FontWeight.w600, color: urdu.value == v ? ink : muted))))))),
        ]),
      ]));

  /// Live picture of the connection being set up.
  Widget link() {
    final color = failed ? red : linked ? mint : green;
    Widget node(IconData icon, String name, bool on) => Column(mainAxisSize: MainAxisSize.min, children: [
          AnimatedContainer(
              duration: const Duration(milliseconds: 300),
              width: 46,
              height: 46,
              decoration: BoxDecoration(color: panel, shape: BoxShape.circle, border: Border.all(color: on ? color : line, width: 2)),
              child: Icon(icon, size: 22, color: on ? color : muted)),
          const SizedBox(height: 6),
          Text(name, style: const TextStyle(fontSize: 12, color: muted)),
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
    final good = fields.where((f) => f.ok).length;
    final message = status?.call() ?? tr('$good of ${fields.length} fields ready', '${fields.length} me se $good fields tayyar');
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
              child: Text(message, key: ValueKey(message), maxLines: 3, overflow: TextOverflow.ellipsis, textAlign: TextAlign.center, style: TextStyle(color: failed ? red : linked ? mint : muted))))),
      const SizedBox(height: 10),
      Row(children: [
        Expanded(flex: 2, child: OutlinedButton(onPressed: ready ? () => run(false) : null, child: Text(tr('Test connection', 'Connection test karein'), textAlign: TextAlign.center))),
        const SizedBox(width: 12),
        Expanded(flex: 3, child: FilledButton(
            onPressed: ready ? () => run(true) : null,
            child: busy
                ? linked
                    ? const Icon(Icons.check_circle, color: green)
                    : const SizedBox.square(dimension: 20, child: CircularProgressIndicator(strokeWidth: 2.5))
                : Text(tr('Save and start', 'Save karke shuru karein'), textAlign: TextAlign.center))),
      ]),
    ]);
  }

  @override
  Widget build(BuildContext context) {
    final sections = pc
        ? [
            section('Server', [pair(field(0, Icons.dns_outlined), field(1, Icons.numbers))]),
            section('Database', [field(2, Icons.storage)]),
            section(tr('Sign in', 'Login'), [pair(field(3, Icons.person_outline), field(4, Icons.lock_outline))]),
          ]
        : [
            section('Shop PC', [field(0, Icons.lan_outlined), field(1, Icons.numbers)]),
            section('Pairing', [field(2, Icons.key_outlined)]),
          ];
    final form = AbsorbPointer(
        absorbing: busy,
        child: Column(children: [
          Expanded(child: SingleChildScrollView(
              padding: EdgeInsets.fromLTRB(20, pc ? 52 : 4, 20, 8),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                enter(0, language()),
                const SizedBox(height: 18),
                enter(0, Text(pc ? tr('Database setup', 'Database setup') : tr('Connect to shop PC', 'Shop PC se jorein'), style: GoogleFonts.spaceGrotesk(fontSize: 28, fontWeight: FontWeight.bold))),
                enter(0, Text(pc ? tr('First time only. Enter your PostgreSQL details. All fields are required (*).', 'Sirf pehli dafa. PostgreSQL ki details likhein. Tamam fields zaroori hain (*).') : tr('Keep the phone and PC on the same Wi-Fi. All fields are required (*).', 'Phone aur PC ek hi Wi-Fi par rakhein. Tamam fields zaroori hain (*).'), style: const TextStyle(color: muted))),
                const SizedBox(height: 18),
                for (var i = 0; i < sections.length; i++) enter(i + 1, sections[i]),
              ]))),
          enter(3, Padding(padding: const EdgeInsets.fromLTRB(20, 4, 20, 16), child: footer())),
        ]));

    final safe = MediaQuery.of(context).padding.top;
    return LayoutBuilder(builder: (context, box) {
      final from = stageCentre(box.biggest);
      final to = pc ? Offset(190, box.maxHeight * .34) : Offset(box.maxWidth / 2, safe + 44);
      return AnimatedBuilder(animation: move, builder: (_, __) {
        final t = const Interval(0, .7, curve: Curves.easeInOutCubic).transform(move.value);
        final at = Offset.lerp(from, to, t)!;
        final size = 200 + ((pc ? 168 : 64) - 200) * t;
        final scale = 1 - .2 * t;
        return Stack(children: [
          Positioned.fill(child: ColoredBox(color: night.withOpacity(1 - t))),
          if (pc) Positioned(left: 0, width: 380, top: 0, bottom: 0, child: ColoredBox(color: night.withOpacity(.55 * t))),
          glow(at, 260 - (pc ? 60 : 150) * t, .45 - .15 * t),
          Positioned(left: pc ? 380 : 0, right: 0, top: pc ? 0 : safe + 84, bottom: 0, child: IgnorePointer(
              ignoring: move.value < .8,
              child: SafeArea(top: false, child: Align(alignment: Alignment.topCenter, child: ConstrainedBox(constraints: const BoxConstraints(maxWidth: 600), child: form))))),
          Positioned(left: at.dx - size / 2, top: at.dy - size / 2, child: Mark(size)),
          // The name travels with the logo on PC and fades out on the phone.
          Positioned(
              left: at.dx - Wordmark.width / 2,
              top: at.dy + size / 2 + 20 - 4 * t,
              child: Opacity(opacity: pc ? 1 : (1 - t * 2).clamp(0.0, 1.0), child: Transform.scale(scale: scale, alignment: Alignment.topCenter, child: const Wordmark()))),
          if (pc) Positioned(left: 40, width: 300, bottom: 48, child: enter(2, link())),
        ]);
      });
    });
  }
}