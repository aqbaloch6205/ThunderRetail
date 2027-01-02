import 'dart:io';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:screen_retriever/screen_retriever.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:window_manager/window_manager.dart';
import 'core/api.dart';
import 'core/brand.dart';
import 'core/ui.dart';
import 'features/billing.dart';
import 'features/home.dart';
import 'features/intro.dart';
import 'features/setup.dart';
import 'features/stock.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Api.load();
  language.value = (await SharedPreferences.getInstance()).getInt('language') ?? 0;
  lightMode.value = (await SharedPreferences.getInstance()).getBool('light') ?? false;
  if (Platform.isWindows) {
    await windowManager.ensureInitialized();
    // Fit the usable screen (taskbar and Windows scaling included).
    final display = await screenRetriever.getPrimaryDisplay();
    final screen = display.visibleSize ?? display.size;
    final size = Size(min(1100, screen.width - 24), min(660, screen.height - 24));
    final smallest = Size(min(960, size.width), min(600, size.height));
    // A hidden title bar keeps the Windows 11 rounded corners and shadow; frameless is square.
    windowManager.waitUntilReadyToShow(WindowOptions(size: size, minimumSize: smallest, center: true, titleBarStyle: TitleBarStyle.hidden, windowButtonVisibility: false), () async {
      await windowManager.show();
    });
  }
  runApp(ListenableBuilder(
      listenable: Listenable.merge([language, lightMode]),
      builder: (_, __) {
        final mode = lightMode.value ? Brightness.light : Brightness.dark;
        final theme = ThemeData(brightness: mode, colorScheme: ColorScheme.fromSeed(seedColor: green, brightness: mode).copyWith(primary: lightMode.value ? forest : green, onPrimary: lightMode.value ? Colors.white : ink));
        return MaterialApp(
          debugShowCheckedModeBanner: false,
          theme: theme.copyWith(
              textTheme: GoogleFonts.interTextTheme(theme.textTheme),
              filledButtonTheme: FilledButtonThemeData(style: FilledButton.styleFrom(minimumSize: const Size(64, 48), shape: const StadiumBorder())),
              outlinedButtonTheme: OutlinedButtonThemeData(style: OutlinedButton.styleFrom(minimumSize: const Size(64, 48), side: BorderSide(color: line), shape: const StadiumBorder())),
              inputDecorationTheme: InputDecorationTheme(border: OutlineInputBorder(borderRadius: BorderRadius.circular(16))),
              navigationBarTheme: NavigationBarThemeData(backgroundColor: panel, indicatorColor: green.withOpacity(.22)),
              snackBarTheme: const SnackBarThemeData(behavior: SnackBarBehavior.floating)),
          builder: (_, child) => Platform.isWindows ? DragToResizeArea(child: child!) : child!,
          home: Shell());
      }));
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
  bool scrolled = false;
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
  Widget frame(Widget child) => AnnotatedRegion<SystemUiOverlayStyle>(
      value: lightMode.value && loaded ? SystemUiOverlayStyle.dark : SystemUiOverlayStyle.light,
      child: Scaffold(
      body: Container(
          decoration: backdrop,
          child: Stack(children: [
            Positioned.fill(child: child),
            // Top bar: language and theme switches, next to the window buttons on PC.
            if (loaded) Positioned(right: Platform.isWindows ? 108 : 12, top: Platform.isWindows ? 10 : MediaQuery.paddingOf(context).top + 10, child: Row(mainAxisSize: MainAxisSize.min, children: [languageSwitch(short: !Platform.isWindows), const SizedBox(width: 10), themeToggle()])),
            if (Platform.isWindows) ...[
              const Positioned(left: 0, right: 360, top: 0, height: 40, child: DragToMoveArea(child: SizedBox.expand())),
              Positioned(right: 16, top: 10, child: Row(children: [
                light(const Color(0xFF28C840), tr('Maximize', 'Bara karein', 'بڑا کریں'), () async => await windowManager.isMaximized() ? windowManager.unmaximize() : windowManager.maximize()),
                light(const Color(0xFFFEBC2E), tr('Minimize', 'Chhota karein', 'چھوٹا کریں'), windowManager.minimize),
                light(const Color(0xFFFF5F57), tr('Close', 'Band karein', 'بند کریں'), windowManager.close),
              ])),
            ],
          ]))));

  @override
  Widget build(BuildContext context) {
    if (intro) return Intro(done: () => setState(() => intro = false));
    if (!loaded) {
      return frame(const BrandStill());
    }
    if (needSetup) return frame(Setup(done: load, animate: fromIntro));
    final names = [tr('Home', 'Home', 'ہوم'), tr('Billing', 'Billing', 'بلنگ'), tr('Stock', 'Stock', 'اسٹاک'), tr('Reports', 'Reports', 'رپورٹ'), tr('Settings', 'Settings', 'سیٹنگز')];
    const icons = [Icons.home_outlined, Icons.receipt_long_outlined, Icons.inventory_2_outlined, Icons.bar_chart, Icons.settings_outlined];
    final pages = IndexedStack(index: tab, children: [
      Home(items: items, today: today, pair: pair, go: (i) => setState(() => tab = i)),
      Billing(items: items, changed: load),
      Stock(items: items, changed: load),
      card(Center(child: Text(tr('Reports are coming in a later version.', 'Reports agle version me aayengi.', 'رپورٹیں بعد کے ورژن میں آئیں گی۔')))),
      card(Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        OutlinedButton(onPressed: () => setState(() { fromIntro = false; needSetup = true; }), child: Text(tr('Connection setup', 'Connection setup', 'کنکشن سیٹ اپ'))),
      ])),
    ]);
    final content = Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Row(children: [AnimatedContainer(duration: const Duration(milliseconds:200), width: scrolled?24:40, height: scrolled?24:40, child: Mark(scrolled?24:40, onLight: lightMode.value ? 1 : 0)), const SizedBox(width: 8), const Flexible(child: Text('RT THUNDER RETAIL', maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontWeight: FontWeight.bold))), SizedBox(width: Platform.isWindows ? 0 : 146)]),
      Row(children: [Text(names[tab], style: GoogleFonts.spaceGrotesk(fontSize: 30, fontWeight: FontWeight.bold)), IconButton(tooltip: tr('Refresh', 'Taza karein', 'تازہ کریں'), onPressed: load, icon: const Icon(Icons.refresh))]),
      if (error.isNotEmpty) Text('${tr('Cannot reach the server', 'Server se rabta nahi', 'سرور سے رابطہ نہیں ہو سکا')}: $error', style: TextStyle(color: red)),
      Expanded(child: NotificationListener<ScrollNotification>(onNotification: (n){ if (n.metrics.pixels > 40 && !scrolled) setState(()=>scrolled=true); if (n.metrics.pixels <= 40 && scrolled) setState(()=>scrolled=false); return false; }, child: pages)),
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
              style: IconButton.styleFrom(fixedSize: const Size(48, 48), backgroundColor: tab == i ? green : chip, foregroundColor: tab == i ? ink : strong, shape: const CircleBorder()),
              onPressed: () => setState(() => tab = i),
              icon: Icon(icons[i]))),
      ])))),
    ]));
  }
}
