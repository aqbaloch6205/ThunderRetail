import 'package:flutter/material.dart';
import '../core/api.dart';

class Stock extends StatefulWidget {
  const Stock({super.key, required this.items, required this.changed});
  final List items;
  final Future<void> Function() changed;
  @override
  State<Stock> createState() => _StockState();
}

class _StockState extends State<Stock> {
  static const keys = ['name', 'batch', 'expiry', 'price', 'qty'];
  final fields = [for (final _ in keys) TextEditingController()];

  Future<void> add() async {
    try {
      await Api.call('items', {for (var i = 0; i < keys.length; i++) keys[i]: fields[i].text.trim()});
      for (final f in fields) {
        f.clear();
      }
      await widget.changed();
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('$e')));
    }
  }

  @override
  Widget build(BuildContext context) => ListView(padding: const EdgeInsets.all(16), children: [
        for (var i = 0; i < keys.length; i++)
          TextField(controller: fields[i], decoration: InputDecoration(labelText: ['Medicine', 'Batch', 'Expiry (YYYY-MM-DD)', 'Price', 'Quantity'][i])),
        FilledButton(onPressed: add, child: const Text('Add stock')),
        for (final x in widget.items)
          ListTile(title: Text(x['name']), subtitle: Text('Batch ${x['batch']} · Exp ${x['expiry']} · Rs ${x['price']}'), trailing: Text('${x['qty']}')),
      ]);
}
