import 'dart:math';
import 'package:flutter/material.dart';
import '../core/api.dart';

class Billing extends StatefulWidget {
  const Billing({super.key, required this.items, required this.changed});
  final List items;
  final Future<void> Function() changed;
  @override
  State<Billing> createState() => _BillingState();
}

class _BillingState extends State<Billing> {
  final cart = <int, int>{};
  String query = '', pay = 'Cash';
  String? ref; // kept until the bill is confirmed, so a retry cannot bill twice
  bool busy = false;

  void change(int id, int by, int max) => setState(() {
        cart[id] = ((cart[id] ?? 0) + by).clamp(0, max);
        if (cart[id] == 0) cart.remove(id);
        ref = null;
      });

  Future<void> sell() async {
    setState(() => busy = true);
    ref ??= '${DateTime.now().microsecondsSinceEpoch}-${Random.secure().nextInt(1 << 32)}';
    String message;
    try {
      final r = await Api.call('sales', {'ref': ref, 'pay': pay, 'lines': [for (final e in cart.entries) {'id': e.key, 'qty': e.value}]});
      message = 'Bill #${r['bill']}: Rs ${r['total']}';
      cart.clear();
      ref = null;
      await widget.changed();
    } catch (e) {
      message = '$e';
    }
    if (!mounted) return;
    setState(() => busy = false);
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    final shown = widget.items.where((x) => cart.containsKey(x['id']) || x['qty'] > 0 && x['days'] >= 0 && x['name'].toLowerCase().contains(query));
    final total = widget.items.fold<double>(0, (s, x) => s + (cart[x['id']] ?? 0) * x['price']);
    return Column(children: [
      Padding(padding: const EdgeInsets.all(12), child: TextField(decoration: const InputDecoration(labelText: 'Medicine ka naam'), onChanged: (v) => setState(() => query = v.toLowerCase()))),
      Expanded(child: ListView(children: [
        for (final x in shown)
          ListTile(title: Text(x['name']), subtitle: Text('Batch ${x['batch']} · Rs ${x['price']}'), trailing: Row(mainAxisSize: MainAxisSize.min, children: [
            IconButton(onPressed: busy ? null : () => change(x['id'], -1, x['qty']), icon: const Icon(Icons.remove)),
            Text('${cart[x['id']] ?? 0}'),
            IconButton(onPressed: busy ? null : () => change(x['id'], 1, x['qty']), icon: const Icon(Icons.add)),
          ])),
      ])),
      DropdownButton<String>(value: pay, items: [for (final p in ['Cash', 'UPI', 'Card']) DropdownMenuItem(value: p, child: Text(p))], onChanged: (v) => setState(() { pay = v!; ref = null; })),
      Padding(padding: const EdgeInsets.all(12), child: FilledButton(onPressed: busy || cart.isEmpty ? null : sell, child: Text('Bill banao · Rs ${total.toStringAsFixed(2)}'))),
    ]);
  }
}
