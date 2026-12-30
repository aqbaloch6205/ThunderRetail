import 'dart:io';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:window_manager/window_manager.dart';
import 'core/api.dart';
import 'core/ui.dart';
import 'features/billing.dart';
import 'features/home.dart';
import 'features/intro.dart';
import 'features/setup.dart';
import 'features/stock.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Api.load();
  urdu.value = (await SharedPreferences.getInstance()).getBool('urdu') ?? false;
  if (Platform.isWindows) {
    await windowManager.ensureInitialized();
    windowManager.waitUntilReadyToShow(const WindowOptions(size: Size(1280, 800), minimumSize: Size(1000, 680), center: true), () async {
      await windowManager.setAsFrameless();
      await windowManager.show();
    });
  }
  final theme = ThemeData(brightness: Brightness.dark, colorScheme: ColorScheme.fromSeed(seedColor: green, brightness: Brightness.dark).copyWith(primary: green, onPrimary: ink));
  runApp(ValueListenableBuilder(
      valueListenable: urdu,
      builder: (_, __, ___) => MaterialApp(
          debugShowCheckedModeBanner: false,
          theme: theme.copyWith(
              textTheme: GoogleFonts.interTextTheme(theme.textTheme),
              filledButtonTheme: FilledButtonThemeData(style: FilledButton.styleFrom(minimumSize: const Size(64, 48), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)))),
              outlinedButtonTheme: OutlinedButtonThemeData(style: OutlinedButton.styleFrom(minimumSize: const Size(64, 48), side: const BorderSide(color: line), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)))),
              snackBarTheme: const SnackBarThemeData(behavior: SnackBarBehavior.floating)),
          builder: (_, child) => Platform.isWindows ? DragToResizeArea(child: child!) : child!,
          home: Shell())));
}

class Shell extends StatefulWidget {
  Shell({super.key});
  @override
  State<Shell> createState() => _ShellState();
}

class _ShellState extends State<Shell> {
  bool intro = true, loaded = false, fromIntro = true;
  bool needSetup = !Platform.isWindows && Api.code.isEmpty;
  int tab = 0;
  List items = [];
  Map today = {}, pair = {};
  String error = '';

  @override
  void initState() {
    super.initState();
    if (needSetup) {
      loaded = true;
    } else {
      load();
    }
  }

  Future<void> load() async {
    try {
      final a = await Api.call('items'), b = await Api.call('today'), c = await Api.call('pair');
      if (mounted) setState(() { items = a; today = b; pair = c; error = ''; needSetup = false; loaded = true; fromIntro = false; });
    } catch (e) {
      if (mounted) setState(() { error = '$e'; needSetup = needSetup || e is ApiError && (e.status == 401 || e.status == 409); loaded = true; });
    }
  }

  Widget light(Color color, String tip, VoidCallback tap) => Semantics(
      button: true,
      label: tip,
      child: InkResponse(onTap: tap, radius: 14, child: Padding(padding: const EdgeInsets.all(5), child: CircleAvatar(radius: 7, backgroundColor: color))));

  /// Drag strip and window buttons, on every screen after the intro.
  Widget frame(Widget child) => Scaffold(
      body: Container(
          decoration: backdrop,
          child: Stack(children: [
            Positioned.fill(child: child),
            if (Platform.isWindows) ...[
              const Positioned(left: 0, right: 100, top: 0, height: 40, child: DragToMoveArea(child: SizedBox.expand())),
              Positioned(right: 16, top: 10, child: Row(children: [
                light(const Color(0xFF28C840), tr('Maximize', 'Bara karein'), () async => await windowManager.isMaximized() ? windowManager.unmaximize() : windowManager.maximize()),
                light(amber, tr('Minimize', 'Chhota karein'), windowManager.minimize),
                light(const Color(0xFFFF5F57), tr('Close', 'Band karein'), windowManager.close),
              ])),
            ],
          ])));

  @override
  Widget build(BuildContext context) {
    if (intro) return Intro(done: () => setState(() => intro = false));
    if (!loaded) {
      return frame(LayoutBuilder(builder: (_, box) => ColoredBox(color: const Color(0xFF050506), child: Stack(children: [
        Positioned(left: box.maxWidth / 2 - 100, top: box.maxHeight * .4 - 100, child: const Mark(200)),
        Positioned(left: box.maxWidth / 2 - 18, top: box.maxHeight * .4 + 130, child: const SizedBox.square(dimension: 36, child: CircularProgressIndicator(strokeWidth: 3))),
      ]))));
    }
    if (needSetup) return frame(Setup(done: load, animate: fromIntro));
    final names = [tr('Home', 'Home'), tr('Billing', 'Billing'), tr('Stock', 'Stock'), tr('Reports', 'Reports'), tr('Settings', 'Settings')];
    const icons = [Icons.home_outlined, Icons.receipt_long_outlined, Icons.inventory_2_outlined, Icons.bar_chart, Icons.settings_outlined];
    final pages = IndexedStack(index: tab, children: [
      Home(items: items, today: today, pair: pair, go: (i) => setState(() => tab = i)),
      Billing(items: items, changed: load),
      Stock(items: items, changed: load),
      card(Center(child: Text(tr('Reports are coming in a later version.', 'Reports agle version me aayengi.')))),
      card(Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(tr('Language', 'Zaban')), const SizedBox(height: 8), languageSwitch(), const SizedBox(height: 16),
        OutlinedButton(onPressed: () => setState(() { fromIntro = false; needSetup = true; }), child: Text(tr('Connection setup', 'Connection setup'))),
      ])),
    ]);
    final content = Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Row(children: [const Mark(40), const SizedBox(width: 8), const Text('RT THUNDER RETAIL', style: TextStyle(fontWeight: FontWeight.bold))]),
      Row(children: [Text(names[tab], style: GoogleFonts.spaceGrotesk(fontSize: 30, fontWeight: FontWeight.bold)), IconButton(tooltip: tr('Refresh', 'Taza karein'), onPressed: load, icon: const Icon(Icons.refresh))]),
      if (error.isNotEmpty) Text('${tr('Cannot reach the server', 'Server se rabta nahi')}: $error', style: const TextStyle(color: red)),
      Expanded(child: pages),
    ]);
    if (!Platform.isWindows) {
      return frame(SafeArea(child: Column(children: [
        Expanded(child: Padding(padding: const EdgeInsets.all(12), child: content)),
        NavigationBar(selectedIndex: tab, onDestinationSelected: (i) => setState(() => tab = i), destinations: [for (var i = 0; i < 5; i++) NavigationDestination(icon: Icon(icons[i]), label: names[i])]),
      ])));
    }
    return frame(Stack(children: [
      Positioned.fill(child: Padding(padding: const EdgeInsets.fromLTRB(32, 12, 112, 24), child: content)),
      Positioned(right: 16, top: 0, bottom: 0, child: Center(child: card(Column(mainAxisSize: MainAxisSize.min, children: [
        for (var i = 0; i < 5; i++)
          Padding(padding: const EdgeInsets.all(3), child: IconButton.filled(
              tooltip: names[i],
              style: IconButton.styleFrom(fixedSize: const Size(48, 48), backgroundColor: tab == i ? green : const Color(0xFF1F2A27), foregroundColor: tab == i ? ink : Colors.white, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14))),
              onPressed: () => setState(() => tab = i),
              icon: Icon(icons[i]))),
      ])))),
    ]));
  }
}
