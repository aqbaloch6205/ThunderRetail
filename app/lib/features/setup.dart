import 'dart:io';
import 'package:flutter/material.dart';
import '../core/api.dart';

/// Windows: database setup. Android: pairing with the shop PC.
class Setup extends StatefulWidget {
  const Setup({super.key, required this.done});
  final VoidCallback done;
  @override
  State<Setup> createState() => _SetupState();
}

class _SetupState extends State<Setup> {
  final labels = Platform.isWindows ? ['Host', 'Port', 'Database', 'Username', 'Password'] : ['PC ka IP', 'Port', 'Pairing code'];
  late final fields = [for (final v in Platform.isWindows ? ['localhost', '5432', 'rt_thunder', 'postgres', ''] : ['', '8080', '']) TextEditingController(text: v)];
  String error = '';

  Future<void> save() async {
    final v = [for (final f in fields) f.text.trim()];
    try {
      if (Platform.isWindows) {
        await Api.call('setup', {'host': v[0], 'port': int.parse(v[1]), 'database': v[2], 'user': v[3], 'password': fields[4].text});
      } else {
        await Api.pair('${v[0]}:${v[1]}', v[2]);
        await Api.call('today');
      }
      widget.done();
    } catch (e) {
      if (mounted) setState(() => error = '$e');
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
      appBar: AppBar(title: Text(Platform.isWindows ? 'Database setup' : 'Shop PC se jodein')),
      body: Center(child: SizedBox(width: 420, child: ListView(padding: const EdgeInsets.all(20), children: [
        for (var i = 0; i < labels.length; i++) TextField(controller: fields[i], obscureText: labels[i] == 'Password', decoration: InputDecoration(labelText: labels[i])),
        const SizedBox(height: 20),
        FilledButton(onPressed: save, child: const Text('Save aur start')),
        Text(error, style: const TextStyle(color: Colors.redAccent)),
      ]))));
}
