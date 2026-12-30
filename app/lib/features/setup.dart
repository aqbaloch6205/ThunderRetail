import 'dart:io';
import 'package:flutter/material.dart';
import '../core/api.dart';
import '../core/ui.dart';

/// Windows: database setup. Android: pairing with the shop PC.
class Setup extends StatefulWidget {
  const Setup({super.key, required this.done});
  final VoidCallback done;
  @override
  State<Setup> createState() => _SetupState();
}

class _SetupState extends State<Setup> {
  final pc = Platform.isWindows;
  String Function()? status;
  bool failed = false, busy = false;

  late final fields = pc
      ? [
          Field(() => 'Host', () => tr('Use localhost if the database is on this PC.', 'Database isi PC par ho to localhost likhein.'), required, text: 'localhost'),
          Field(() => 'Port', () => tr('PostgreSQL default: 5432', 'PostgreSQL ka default: 5432'), (v) => whole(v, 1, 65535), text: '5432'),
          Field(() => tr('Database name', 'Database ka naam'), () => tr('Created if it does not exist.', 'Na ho to khud ban jayega.'),
              (v) => RegExp(r'^[A-Za-z_]\w*$').hasMatch(v.trim()) ? null : tr('Use letters, numbers and _ only.', 'Sirf letters, numbers aur _ likhein.'), text: 'rt_thunder'),
          Field(() => tr('Username', 'Username'), () => tr('PostgreSQL user', 'PostgreSQL ka user'), required, text: 'postgres'),
          Field(() => tr('Password', 'Password'), () => tr('Set during PostgreSQL install.', 'Jo install ke waqt rakha tha.'), required, secret: true),
        ]
      : [
          Field(() => tr('PC IP address', 'PC ka IP'), () => tr('Shown on the PC home screen.', 'PC ki home screen par likha hai.'), required),
          Field(() => 'Port', () => tr('Default: 8080', 'Default: 8080'), (v) => whole(v, 1, 65535), text: '8080'),
          Field(() => tr('Pairing code', 'Pairing code'), () => tr('6 digits shown on the PC.', 'PC par dikhne wale 6 hindse.'),
              (v) => RegExp(r'^\d{6}$').hasMatch(v.trim()) ? null : tr('Enter all 6 digits.', 'Poore 6 hindse likhein.')),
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
    final form = ListView(padding: const EdgeInsets.fromLTRB(24, 56, 40, 24), children: [
      Align(alignment: Alignment.centerLeft, child: languageSwitch()),
      const SizedBox(height: 16),
      Text(pc ? tr('Database setup', 'Database setup') : tr('Connect to shop PC', 'Shop PC se jorein'), style: Theme.of(context).textTheme.headlineMedium),
      Text(pc ? tr('First time only. Enter your PostgreSQL details.', 'Sirf pehli dafa. PostgreSQL ki details likhein.') : tr('Keep the phone and PC on the same Wi-Fi.', 'Phone aur PC ek hi Wi-Fi par rakhein.'), style: const TextStyle(color: muted)),
      const SizedBox(height: 16),
      for (final f in fields) f.view(() => setState(() => status = null)),
      Text(status?.call() ?? (bad > 0 ? tr('Fix the fields marked in red ($bad).', 'Laal nishan wali fields theek karein ($bad).') : tr('All fields look valid.', 'Tamam fields theek hain.')),
          style: TextStyle(color: failed || bad > 0 ? red : mint)),
      const SizedBox(height: 12),
      Wrap(spacing: 12, runSpacing: 12, children: [
        OutlinedButton(onPressed: ready ? () => run(false) : null, child: Text(tr('Test connection', 'Connection test karein'))),
        FilledButton(onPressed: ready ? () => run(true) : null, child: Text(tr('Save and start', 'Save karke shuru karein'))),
      ]),
    ]);
    if (!pc) return SafeArea(child: form);
    return Row(children: [
      const SizedBox(width: 320, child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [Mark(160), Text('RT Thunder Retail', style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold))])),
      Expanded(child: form),
    ]);
  }
}
