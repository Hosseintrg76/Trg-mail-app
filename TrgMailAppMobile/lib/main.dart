import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:google_fonts/google_fonts.dart';
import 'i18n.dart';
import 'screens/accounts_screen.dart';
import 'screens/live_feed_screen.dart';
import 'screens/settings_screen.dart';
import 'services/mail_engine.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const TrgMailApp());
}

class TrgMailApp extends StatefulWidget {
  const TrgMailApp({super.key});

  @override
  State<TrgMailApp> createState() => _TrgMailAppState();
}

class _TrgMailAppState extends State<TrgMailApp> {
  final MailEngine _engine = MailEngine();

  @override
  void initState() {
    super.initState();
    _engine.init();
  }

  @override
  void dispose() {
    _engine.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _engine,
      builder: (context, _) {
        final isFa = _engine.settings.language == 'fa';
        final isDark = _engine.settings.theme == 'dark';
        final s = AppStrings(isFa);

        final darkTheme = ThemeData(
          useMaterial3: true,
          brightness: Brightness.dark,
          scaffoldBackgroundColor: const Color(0xFF080A0F),
          colorScheme: ColorScheme.fromSeed(
            seedColor: const Color(0xFF7C3AED),
            brightness: Brightness.dark,
            surface: const Color(0xFF0D1017),
          ),
          textTheme: GoogleFonts.vazirmatnTextTheme(ThemeData.dark().textTheme),
        );

        final lightTheme = ThemeData(
          useMaterial3: true,
          brightness: Brightness.light,
          scaffoldBackgroundColor: const Color(0xFFF4F6FB),
          colorScheme: ColorScheme.fromSeed(
            seedColor: const Color(0xFF6366F1),
            brightness: Brightness.light,
          ),
          textTheme: GoogleFonts.vazirmatnTextTheme(ThemeData.light().textTheme),
        );

        return MaterialApp(
          title: 'Trg Mail App',
          debugShowCheckedModeBanner: false,
          theme: lightTheme,
          darkTheme: darkTheme,
          themeMode: isDark ? ThemeMode.dark : ThemeMode.light,
          locale: Locale(isFa ? 'fa' : 'en'),
          supportedLocales: const [Locale('fa'), Locale('en')],
          localizationsDelegates: const [
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          home: _MainShell(engine: _engine, s: s),
        );
      },
    );
  }
}

class _MainShell extends StatefulWidget {
  final MailEngine engine;
  final AppStrings s;

  const _MainShell({required this.engine, required this.s});

  @override
  State<_MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<_MainShell> {
  int _tab = 0;

  @override
  Widget build(BuildContext context) {
    final s = widget.s;
    final engine = widget.engine;

    final pages = [
      LiveFeedScreen(engine: engine, s: s, otpOnly: false),
      LiveFeedScreen(engine: engine, s: s, otpOnly: true),
      AccountsScreen(engine: engine, s: s),
      SettingsScreen(engine: engine, s: s),
    ];

    return Scaffold(
      appBar: AppBar(
        titleSpacing: 14,
        title: Row(
          children: [
            Container(
              width: 30,
              height: 30,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(9),
                gradient: const LinearGradient(
                  colors: [Color(0xFF7C3AED), Color(0xFF06B6D4), Color(0xFF10B981)],
                ),
              ),
              alignment: Alignment.center,
              child: const Text(
                'TRG',
                style: TextStyle(color: Colors.white, fontWeight: FontWeight.w900, fontSize: 10.5),
              ),
            ),
            const SizedBox(width: 10),
            Text(s.appName, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
            const SizedBox(width: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
              decoration: BoxDecoration(
                color: const Color(0x2210B981),
                borderRadius: BorderRadius.circular(99),
                border: Border.all(color: const Color(0x4410B981)),
              ),
              child: Text(
                '${engine.onlineCount}/${engine.accounts.length}',
                style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: Color(0xFF10B981)),
              ),
            ),
          ],
        ),
        actions: [
          IconButton(
            tooltip: s.syncAll,
            onPressed: engine.isSyncingAll ? null : () => engine.connectAll(),
            icon: engine.isSyncingAll
                ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2))
                : const Icon(Icons.refresh_rounded),
          ),
        ],
      ),
      body: IndexedStack(index: _tab, children: pages),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _tab,
        onDestinationSelected: (i) => setState(() => _tab = i),
        destinations: [
          NavigationDestination(
            icon: Badge(
              isLabelVisible: engine.unreadCount > 0,
              label: Text('${engine.unreadCount}'),
              child: const Icon(Icons.bolt_rounded),
            ),
            label: s.navFeed,
          ),
          NavigationDestination(
            icon: Badge(
              isLabelVisible: engine.otpCount > 0,
              backgroundColor: const Color(0xFF10B981),
              label: Text('${engine.otpCount}'),
              child: const Icon(Icons.vpn_key_rounded),
            ),
            label: s.navOtp,
          ),
          NavigationDestination(
            icon: Badge(
              isLabelVisible: engine.accounts.isNotEmpty,
              label: Text('${engine.accounts.length}'),
              child: const Icon(Icons.alternate_email_rounded),
            ),
            label: s.navAccounts,
          ),
          NavigationDestination(
            icon: const Icon(Icons.settings_rounded),
            label: s.navSettings,
          ),
        ],
      ),
    );
  }
}
