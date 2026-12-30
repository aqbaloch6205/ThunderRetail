import 'package:flutter/material.dart';
import '../core/api.dart';
import '../core/ui.dart';

class Stock extends StatefulWidget {
  const Stock({super.key, required this.items, required this.changed});
  final List items;
  final Future<void> Function() changed;
  @override
  State<Stock> createState() => _StockState();
}

class _StockState extends State<Stock> {
  static const keys = ['name', 'batch', 'expiry', 'price', 'qty'];
  late final fields = [
    Field(() => tr('Medicine name', 'Medicine ka naam'), () => tr('As printed on the pack.', 'Jaise pack par likha hai.'), required),
    Field(() => 'Batch', () => tr('Batch number on the pack.', 'Pack wala batch number.'), required),
    Field(() => tr('Expiry date', 'Expiry date'), () => tr('Tap to choose.', 'Chunne ke liye dabayein.'), required),
    Field(() => tr('Sale price (Rs)', 'Bechne ki qeemat (Rs)'), () => tr('Per unit', 'Fi unit'),
        (v) => RegExp(r'^\d{1,9}(\.\d{1,2})?$').hasMatch(v.trim()) ? null : tr('Enter a price, up to 2 decimals.', 'Qeemat likhein, 2 decimal tak.')),
    Field(() => tr('Quantity', 'Tadaad'), () => tr('Units received', 'Kitne units aaye'), (v) => whole(v, 0, 1000000)),
  ];
  bool busy = false;

  Future<void> pick() async {
    final now = DateTime.now();
    final d = await showDatePicker(context: context, initialDate: now, firstDate: now, lastDate: DateTime(now.year + 15));
    if (d != null && mounted) setState(() => fields[2].c.text = d.toIso8601String().substring(0, 10));
  }

  Future<void> add() async {
    setState(() => busy = true);
    String message;
    try {
      await Api.call('items', {for (var i = 0; i < keys.length; i++) keys[i]: fields[i].value});
      for (final f in fields) {
        f.c.clear();
      }
      message = tr('Stock added.', 'Stock add ho gaya.');
      await widget.changed();
    } catch (e) {
      message = '${tr('Stock not saved', 'Stock save nahi hua')}: $e';
    }
    if (!mounted) return;
    setState(() => busy = false);
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) => ListView(children: [
        card(Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          for (var i = 0; i < fields.length; i++) fields[i].view(() => setState(() {}), onTap: i == 2 ? pick : null),
          FilledButton(onPressed: !busy && fields.every((f) => f.ok) ? add : null, child: Text(tr('Add stock', 'Stock add karein'))),
        ])),
        const SizedBox(height: 16),
        card(Column(children: [
          for (final x in widget.items)
            ListTile(title: Text(x['name']), subtitle: Text('Batch ${x['batch']} · Exp ${x['expiry']} · Rs ${x['price']}'), trailing: Text('${x['qty']}')),
        ])),
      ]);
}
