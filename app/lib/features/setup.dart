import 'dart:io';
import 'package:flutter/material.dart';
import '../core/api.dart';
import '../core/ui.dart';

/// Windows: database setup. Android: pairing with the shop PC.
class Setup extends StatefulWidget {
  const Setup({super.key, required this.done, this.animate = false});
  final VoidCallback done;
  final bool animate;
  @override
  State<Setup> createState() => _SetupState();
}

class _SetupState extends State<Setup> with SingleTickerProviderStateMixin {
  late final move = AnimationController(vsync: this, duration: const Duration(milliseconds: 900), value: widget.animate ? 0 : 1);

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
    super.dispose();
  }
  final pc = Platform.isWindows;
  String Function()? status;
  bool failed = false, busy = false;

  late final fields = pc
      ? [
          Field(() => 'Host', () => tr('Use localhost if the database is on this PC.', 'Database isi PC par ho to localhost likhein.'), required, text: 'localhost'),
          Field(() => 'Port', () => tr('PostgreSQL default: 5432', 'PostgreSQL ka default: 5432'), (v) => whole(v, 1, 65535), text: '5432', number: true, hint: () => tr('e.g. 5432', 'Misal: 5432')),
          Field(() => tr('Database name', 'Database ka naam'), () => tr('Created if it does not exist.', 'Na ho to khud ban jayega.'),
              (v) => RegExp(r'^[A-Za-z_]\w*$').hasMatch(v.trim()) ? null : tr('Use letters, numbers and _ only.', 'Sirf letters, numbers aur _ likhein.'), text: 'rt_thunder'),
          Field(() => tr('Username', 'Username'), () => tr('PostgreSQL user', 'PostgreSQL ka user'), required, text: 'postgres'),
          Field(() => tr('Password', 'Password'), () => tr('Set during PostgreSQL install.', 'Jo install ke waqt rakha tha.'), required, secret: true),
        ]
      : [
          Field(() => tr('PC IP address', 'PC ka IP'), () => tr('Shown on the PC home screen.', 'PC ki home screen par likha hai.'), required, hint: () => tr('e.g. 192.168.1.10', 'Misal: 192.168.1.10')),
          Field(() => 'Port', () => tr('Default: 8080', 'Default: 8080'), (v) => whole(v, 1, 65535), text: '8080', number: true, hint: () => tr('e.g. 8080', 'Misal: 8080')),
          Field(() => tr('Pairing code', 'Pairing code'), () => tr('6 digits shown on the PC.', 'PC par dikhne wale 6 hindse.'),
              (v) => RegExp(r'^\d{6}$').hasMatch(v.trim()) ? null : tr('Enter all 6 digits.', 'Poore 6 hindse likhein.'), number: true, hint: () => tr('e.g. 123456', 'Misal: 123456')),
        ];

  Future<void> run(bool save) async {
    setState(() { busy = true; failed = false; status = () => tr('Connecting…', 'Connect ho raha hai…'); });
    final v = [for (final f in fields) f.value];
    try {
      if (pc) {
        await Api.call(save ? 'setup' : 'setup/test', {'host': v[0], 'port': int.parse(v[1]), 'database': v[2], 'user': v[3], 'password': fields[4].c.text});
      } else {
        await Api.pair('${v[0]}:${v[1]}', v[2]);
        await Api.call('today');
      }
      status = () => tr('Connection successful.', 'Connection kamyab hai.');
      if (save) widget.done();
    } catch (e) {
      failed = true;
      status = () => '${tr('Connection failed. Check the details and that the server is running.', 'Connection nahi hua. Details aur server check karein.')}\n$e';
    }
    if (mounted) setState(() => busy = false);
  }

  @override
  Widget build(BuildContext context) {
    final bad = fields.where((f) => !f.ok).length;
    final ready = bad == 0 && !busy;
    final form = ListView(padding: EdgeInsets.fromLTRB(24, pc ? 56 : 8, 24, 24), children: [
      Align(alignment: Alignment.centerLeft, child: languageSwitch()),
      const SizedBox(height: 16),
      Text(pc ? tr('Database setup', 'Database setup') : tr('Connect to shop PC', 'Shop PC se jorein'), style: Theme.of(context).textTheme.headlineMedium),
      Text(pc ? tr('First time only. Enter your PostgreSQL details.', 'Sirf pehli dafa. PostgreSQL ki details likhein.') : tr('Keep the phone and PC on the same Wi-Fi.', 'Phone aur PC ek hi Wi-Fi par rakhein.'), style: const TextStyle(color: muted)),
      const SizedBox(height: 16),
      Text(tr('* Required', '* Zaroori'), style: const TextStyle(color: muted)),
      const SizedBox(height: 8),
      for (final f in fields) f.view(() => setState(() => status = null)),
      Text(status?.call() ?? (bad > 0 ? tr('Fields left to complete: $bad', 'Baaki fields: $bad') : tr('All fields look valid.', 'Tamam fields theek hain.')),
          style: TextStyle(color: failed ? red : bad > 0 ? muted : mint)),
      const SizedBox(height: 12),
      Wrap(spacing: 12, runSpacing: 12, children: [
        if (busy) const SizedBox.square(dimension: 24, child: CircularProgressIndicator(strokeWidth: 3)),
        OutlinedButton(onPressed: ready ? () => run(false) : null, child: Text(tr('Test connection', 'Connection test karein'))),
        FilledButton(onPressed: ready ? () => run(true) : null, child: Text(tr('Save and start', 'Save karke shuru karein'))),
      ]),
    ]);
    // The logo starts where the intro left it, then glides to its place.
    final safe = MediaQuery.of(context).padding.top;
    return LayoutBuilder(builder: (context, box) {
      final from = Rect.fromCenter(center: Offset(box.maxWidth / 2, box.maxHeight * .4), width: 200, height: 200);
      final to = pc
          ? Rect.fromCenter(center: Offset(160, box.maxHeight / 2 - 24), width: 160, height: 160)
          : Rect.fromCenter(center: Offset(box.maxWidth / 2, safe + 56), width: 72, height: 72);
      final fade = CurvedAnimation(parent: move, curve: const Interval(.45, 1, curve: Curves.easeOut));
      return AnimatedBuilder(animation: move, builder: (_, __) {
        final r = Rect.lerp(from, to, Curves.easeInOutCubic.transform(move.value))!;
        return Stack(children: [
          Positioned.fill(child: ColoredBox(color: const Color(0xFF050506).withOpacity(1 - move.value))),
          Positioned(left: pc ? 320 : 0, right: 0, top: pc ? 0 : safe + 104, bottom: 0, child: IgnorePointer(
              ignoring: !move.isCompleted,
              child: FadeTransition(opacity: fade, child: SafeArea(top: false, child: Align(alignment: Alignment.topCenter, child: ConstrainedBox(constraints: const BoxConstraints(maxWidth: 560), child: form)))))),
          if (pc) Positioned(left: 0, width: 320, top: to.bottom + 12, child: FadeTransition(opacity: fade, child: const Text('RT Thunder Retail', textAlign: TextAlign.center, style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold)))),
          Positioned.fromRect(rect: r, child: Mark(r.width)),
        ]);
      });
    });
  }
}
