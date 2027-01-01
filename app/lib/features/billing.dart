import 'dart:math';
import 'package:flutter/material.dart';
import '../core/api.dart';
import '../core/ui.dart';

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
      message = '${tr('Bill saved', 'Bill save ho gaya', 'بل محفوظ ہوا')} #${r['bill']}: Rs ${r['total']}';
      cart.clear();
      ref = null;
      await widget.changed();
    } catch (e) {
      message = '${tr('Bill not confirmed. Press again, it will not be charged twice.', 'Bill confirm nahi hua. Dobara dabayein, double nahi banega.', 'بل تصدیق نہیں ہوئی۔ دوبارہ دبائیں، دو بار نہیں کی جائے گا۔')} $e';
    }
    if (!mounted) return;
    setState(() => busy = false);
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    final shown = widget.items.where((x) => cart.containsKey(x['id']) || x['qty'] > 0 && x['days'] >= 0 && x['name'].toLowerCase().contains(query));
    final total = widget.items.fold<double>(0, (s, x) => s + (cart[x['id']] ?? 0) * x['price']);
    final list = card(Column(children: [
      TextField(decoration: InputDecoration(prefixIcon: const Icon(Icons.search), labelText: tr('Search medicine', 'Medicine talash karein', 'دوا تلاش کریں'), helperText: tr('Press + to add to the bill.', 'Bill me daalne ke liye + dabayein.', 'بل میں شامل کرنے کے لیے + دبائیں۔')), onChanged: (v) => setState(() => query = v.toLowerCase())),
      Expanded(child: ListView(children: [
        for (final x in shown)
          ListTile(title: Text(x['name']), subtitle: Text('Batch ${x['batch']} · Rs ${x['price']} · Stock ${x['qty']}'), trailing: Row(mainAxisSize: MainAxisSize.min, children: [
            IconButton(onPressed: busy ? null : () => change(x['id'], -1, x['qty']), icon: const Icon(Icons.remove)),
            Text('${cart[x['id']] ?? 0}'),
            IconButton(onPressed: busy ? null : () => change(x['id'], 1, x['qty']), icon: const Icon(Icons.add)),
          ])),
      ])),
    ]));
    final bill = card(Column(crossAxisAlignment: CrossAxisAlignment.stretch, mainAxisSize: MainAxisSize.min, children: [
      Text('Total  Rs ${total.toStringAsFixed(2)}', style: TextStyle(fontSize: 30, fontWeight: FontWeight.bold, color: accent)),
      if (cart.isEmpty) Text(tr('Add at least one medicine.', 'Kam az kam ek medicine daalein.', 'کم از کم ایک دووا شامل کریں۔'), style: TextStyle(color: muted)),
      const SizedBox(height: 12),
      segmented<String>(const {'Cash': 'Cash', 'UPI': 'UPI', 'Card': 'Card'}, pay, (p) => setState(() { pay = p; ref = null; })),
      const SizedBox(height: 12),
      FilledButton(onPressed: busy || cart.isEmpty ? null : sell, child: Text(busy ? tr('Saving…', 'Save ho raha hai…', 'محفوظ ہو رہا ہے…') : tr('Make bill', 'Bill banayein', 'بل بنائیں'))),
    ]));
    return LayoutBuilder(builder: (context, box) => box.maxWidth > 700
        ? Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [Expanded(flex: 2, child: list), const SizedBox(width: 16), Expanded(child: SingleChildScrollView(child: bill))])
        : Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [Expanded(child: list), const SizedBox(height: 8), bill]));
  }
}
