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
    Field(() => tr('Medicine name', 'Medicine ka naam', 'دوا کا نام'), () => tr('As printed on the pack.', 'Jaise pack par likha hai.', 'جیسا پیک پر چھاپا ہوا ہے۔'), notEmpty, hint: () => tr('e.g. Paracetamol 500mg', 'Misal: Paracetamol 500mg', 'مثلاً: Paracetamol 500mg')),
    Field(() => 'Batch', () => tr('Batch number on the pack.', 'Pack wala batch number.', 'پیک والہ بیچ نمبر۔'), notEmpty, hint: () => tr('e.g. AB1234', 'Misal: AB1234', 'مثلاً: AB1234')),
    Field(() => tr('Expiry date', 'Expiry date', 'میعاد ختم ہونے کی تاریخ'), () => tr('Tap to choose.', 'Chunne ke liye dabayein.', 'چننے کے لیے ٹیپ کریں۔'), notEmpty),
    Field(() => tr('Sale price (Rs)', 'Bechne ki qeemat (Rs)', 'فروختی قیمت (رپے)'), () => tr('Per unit', 'Fi unit', 'ایک یونٹ کی قیمت'),
        (v) => RegExp(r'^\d{1,9}(\.\d{1,2})?$').hasMatch(v.trim()) ? null : tr('Enter a price, up to 2 decimals.', 'Qeemat likhein, 2 decimal tak.', 'قیمت لکھیں، 2 اعشاریہ تک۔'), number: true, hint: () => tr('e.g. 25.50', 'Misal: 25.50', 'مثلاً: 25.50')),
    Field(() => tr('Quantity', 'Tadaad', 'مقدار'), () => tr('Units received', 'Kitne units aaye', 'یونٹس موصول ہوئے'), (v) => whole(v, 0, 1000000), number: true, hint: () => tr('e.g. 100', 'Misal: 100', 'مثلاً: 100')),
  ];
  bool busy = false;
  int saved = 0; // resets field errors after a successful add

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
        f.reset();
      }
      saved++;
      message = tr('Stock added.', 'Stock add ho gaya.', 'اسٹاک شامل ہو گیا۔');
      await widget.changed();
    } catch (e) {
      message = '${tr('Stock not saved', 'Stock save nahi hua', 'اسٹاک محفوظ نہیں ہوا')}: $e';
    }
    if (!mounted) return;
    setState(() => busy = false);
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) => ListView(children: [
        card(Column(key: ValueKey(saved), crossAxisAlignment: CrossAxisAlignment.start, children: [
          for (var i = 0; i < fields.length; i++) fields[i].view(() => setState(() {}), onTap: i == 2 ? pick : null),
          if (!fields.every((f) => f.ok))
            Padding(padding: const EdgeInsets.only(bottom: 8), child: Text(tr('Fields left to complete: ${fields.where((f) => !f.ok).length}', 'Baaki fields: ${fields.where((f) => !f.ok).length}', 'باقی فیلڈ: ${fields.where((f) => !f.ok).length}'), style: TextStyle(color: muted))),
          FilledButton(onPressed: !busy && fields.every((f) => f.ok) ? add : null, child: Text(tr('Add stock', 'Stock add karein', 'اسٹاک شامل کریں'))),
        ])),
        const SizedBox(height: 16),
        card(Column(children: [
          for (final x in widget.items)
            ListTile(title: Text(x['name']), subtitle: Text('Batch ${x['batch']} · Exp ${x['expiry']} · Rs ${x['price']}'), trailing: Text('${x['qty']}')),
        ])),
      ]);
}
