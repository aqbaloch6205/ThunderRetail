import 'package:flutter/material.dart';
import 'core/api.dart';
import 'features/billing.dart';
import 'features/intro.dart';
import 'features/setup.dart';
import 'features/stock.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Api.load();
  runApp(MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: ThemeData(brightness: Brightness.dark, colorSchemeSeed: const Color(0xFF10B981)),
      home: const Shell()));
}

class Shell extends StatefulWidget {
  const Shell({super.key});
  @override
  State<Shell> createState() => _ShellState();
}

class _ShellState extends State<Shell> {
  bool intro = true, needSetup = false;
  int tab = 0;
  List items = [];
  Map today = {}, pair = {};
  String error = '';

  @override
  void initState() {
    super.initState();
    load();
  }

  Future<void> load() async {
    try {
      final a = await Api.call('items'), b = await Api.call('today'), c = await Api.call('pair');
      if (mounted) setState(() { items = a; today = b; pair = c; error = ''; needSetup = false; });
    } catch (e) {
      if (mounted) setState(() { error = '$e'; needSetup = e is ApiError && (e.status == 401 || e.status == 409); });
    }
  }

  @override
  Widget build(BuildContext context) {
    if (intro) return Intro(done: () => setState(() => intro = false));
    if (needSetup) return Setup(done: load);
    final alerts = items.where((x) => x['qty'] < 10 || x['qty'] > 0 && x['days'] < 60);
    final home = ListView(padding: const EdgeInsets.all(16), children: [
      Text('Aaj: Rs ${today['total'] ?? 0} · ${today['bills'] ?? 0} bills', style: Theme.of(context).textTheme.headlineSmall),
      if (pair['code'] != null) Text('Phone: IP ${pair['ip']} · Port ${pair['port']} · Code ${pair['code']}'),
      if (error.isNotEmpty) ...[
        Text('Server se connection nahi: $error'),
        TextButton(onPressed: () => setState(() => needSetup = true), child: const Text('Connection setup')),
      ],
      for (final x in alerts) ListTile(title: Text(x['name']), subtitle: Text('Exp ${x['expiry']} · Stock ${x['qty']}'), leading: const Icon(Icons.warning_amber)),
    ]);
    return Scaffold(
      appBar: AppBar(title: const Text('RT Thunder Retail'), actions: [IconButton(onPressed: load, icon: const Icon(Icons.refresh))]),
      body: IndexedStack(index: tab, children: [home, Billing(items: items, changed: load), Stock(items: items, changed: load)]),
      bottomNavigationBar: NavigationBar(selectedIndex: tab, onDestinationSelected: (i) => setState(() => tab = i), destinations: const [
        NavigationDestination(icon: Icon(Icons.home), label: 'Home'),
        NavigationDestination(icon: Icon(Icons.receipt_long), label: 'Billing'),
        NavigationDestination(icon: Icon(Icons.inventory_2), label: 'Stock'),
      ]),
    );
  }
}
