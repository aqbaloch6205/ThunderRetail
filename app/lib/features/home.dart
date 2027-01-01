import 'package:flutter/material.dart';
import '../core/ui.dart';

class Home extends StatelessWidget {
  const Home({super.key, required this.items, required this.today, required this.pair, required this.go});
  final List items;
  final Map today, pair;
  final void Function(int) go;

  @override
  Widget build(BuildContext context) {
    final low = items.where((x) => x['qty'] < 10).toList();
    final expiring = items.where((x) => x['qty'] > 0 && x['days'] < 60).toList();
    final screen = MediaQuery.sizeOf(context).width;
    final wide = screen < 600 ? (screen - 40) / 2 : 210.0;
    Widget stat(String name, Object value, Color color) => SizedBox(width: wide, child: card(Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(name, style: TextStyle(color: muted)),
          FittedBox(fit: BoxFit.scaleDown, child: Text('$value', style: TextStyle(fontSize: 32, fontWeight: FontWeight.bold, color: color))),
        ])));
    return ListView(children: [
      Wrap(spacing: 16, runSpacing: 16, children: [
        stat(tr('Sales today', 'Aaj ki sale', 'آج کی فروخت'), 'Rs ${today['total'] ?? 0}', accent),
        stat(tr('Bills', 'Bills', 'بل'), today['bills'] ?? 0, strong),
        stat(tr('Low stock', 'Kam stock', 'کم اسٹاک'), low.length, low.isEmpty ? strong : amber),
        stat(tr('Expired or within 60 days', 'Expired ya 60 din me', 'میعاد ختم یا 60 دن میں'), expiring.length, expiring.isEmpty ? strong : red),
      ]),
      const SizedBox(height: 16),
      Wrap(spacing: 12, children: [
        FilledButton(onPressed: () => go(1), child: Text(tr('+ New bill', '+ Naya bill', '+ نیا بل'))),
        OutlinedButton(onPressed: () => go(2), child: Text(tr('+ Add stock', '+ Stock add karein', '+ اسٹاک شامل کریں'))),
      ]),
      const SizedBox(height: 16),
      card(Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(tr('Needs attention', 'Tawajjo dein', 'توجہ کی ضرورت ہے'), style: Theme.of(context).textTheme.titleLarge),
        if (low.isEmpty && expiring.isEmpty) Text(tr('No alerts.', 'Koi alert nahi.', 'کوئی اطلاعات نہیں۔')),
        for (final x in {...expiring, ...low})
          ListTile(title: Text(x['name']), subtitle: Text('Batch ${x['batch']} · Exp ${x['expiry']}', style: TextStyle(color: x['days'] < 60 ? red : amber)), trailing: Text('${x['qty']}')),
      ])),
      if (pair['code'] != null) Padding(padding: const EdgeInsets.only(top: 12), child: SelectableText('${tr('To connect a phone', 'Phone jorne ke liye', 'فون کو جڑنے کے لیے')}: IP ${pair['ip']} · Port ${pair['port']} · Code ${pair['code']}')),
    ]);
  }
}
