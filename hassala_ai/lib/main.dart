import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:provider/provider.dart';

import 'l10n/app_localizations.dart';
import 'theme/app_theme.dart';
import 'providers/app_provider.dart';
import 'providers/language_provider.dart';
import 'providers/theme_provider.dart';
import 'screens/chat_screen.dart';
import 'screens/dashboard_screen.dart';
import 'screens/goals_screen.dart';
import 'screens/scan_screen.dart';
import 'screens/shop_screen.dart';
import 'services/api_service.dart';
import 'services/sms_listener_service.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await initializeDateFormatting('ar_EG');
  await initializeDateFormatting('en');
  final lang = LanguageProvider();
  await lang.load();
  final theme = ThemeProvider();
  await theme.load();
  runApp(HassalaApp(languageProvider: lang, themeProvider: theme));
}

class HassalaApp extends StatelessWidget {
  const HassalaApp(
      {super.key, required this.languageProvider, required this.themeProvider});
  final LanguageProvider languageProvider;
  final ThemeProvider themeProvider;

  @override
  Widget build(BuildContext context) {
    final api = ApiService();
    return MultiProvider(
      providers: [
        ChangeNotifierProvider.value(value: languageProvider),
        ChangeNotifierProvider.value(value: themeProvider),
        ChangeNotifierProvider(create: (_) => AppProvider(api)..refresh()),
      ],
      child: Consumer2<LanguageProvider, ThemeProvider>(
        builder: (context, lang, theme, _) => MaterialApp(
          title: 'Money Radar',
          debugShowCheckedModeBanner: false,
          theme: AppTheme.light,
          darkTheme: AppTheme.dark,
          themeMode: theme.mode,
          locale: lang.locale,
          builder: (context, child) => Directionality(
            textDirection:
                lang.isArabic ? TextDirection.rtl : TextDirection.ltr,
            child: child ?? const SizedBox.shrink(),
          ),
          home: HomeShell(api: api),
        ),
      ),
    );
  }
}

class HomeShell extends StatefulWidget {
  const HomeShell({super.key, required this.api});
  final ApiService api;
  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  int _index = 0;
  // استعلام التسوّق اللي جاي من هدف تحويش مكتمل — بيتغيّر مع كل ضغطة
  // على «دوّر على أحسن سعر»، وشاشة اشتري بتفتحه وتبحث عنه أوتوماتيك.
  String _shopQuery = '';
  int _shopNonce = 0;

  void _openShopFor(String query) {
    setState(() {
      _shopQuery = query;
      _shopNonce++;
      _index = 2; // تبويب «اشتري»
    });
  }

  @override
  void initState() {
    super.initState();
    // استماع SMS على Android فقط — على الويب (كروم) مفيش قراءة رسائل،
    // فبنتخطى الخطوة دي خالص. واللصق اليدوي في شاشة المسح شغّال دايمًا.
    if (kIsWeb) return;
    SmsListenerService(widget.api).start(
      onSaved: () {
        if (mounted) context.read<AppProvider>().refresh();
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final screens = [
      DashboardScreen(api: widget.api),
      ScanScreen(api: widget.api),
      ShopScreen(
        key: ValueKey(_shopNonce),
        api: widget.api,
        initialQuery: _shopQuery,
      ),
      GoalsScreen(api: widget.api, onFindBestDeal: _openShopFor),
      ChatScreen(api: widget.api),
    ];
    return Scaffold(
      body: IndexedStack(index: _index, children: screens),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _index,
        onDestinationSelected: (i) => setState(() => _index = i),
        destinations: [
          NavigationDestination(
              icon: const Icon(Icons.dashboard_outlined),
              label: context.tr('nav_home')),
          NavigationDestination(
              icon: const Icon(Icons.document_scanner_outlined),
              label: context.tr('nav_scan')),
          NavigationDestination(
              icon: const Icon(Icons.shopping_bag_outlined),
              label: context.tr('nav_shop')),
          NavigationDestination(
              icon: const Icon(Icons.savings_outlined),
              label: context.tr('nav_goals')),
          NavigationDestination(
              icon: const Icon(Icons.chat_bubble_outline),
              label: context.tr('nav_coach')),
        ],
      ),
    );
  }
}
