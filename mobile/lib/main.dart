import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'app/app_theme.dart';
import 'features/auth/presentation/sign_in_screen.dart';
import 'features/wallet/presentation/wallet_screen.dart';
import 'features/profile/presentation/profile_header_card.dart';
import 'features/profile/presentation/account_screen.dart';
import 'features/rooms/presentation/room_screens.dart';
import 'features/discovery/presentation/discover_screen.dart';
import 'features/inventory/presentation/bag_screen.dart';

const supabaseUrl = String.fromEnvironment('SUPABASE_URL');
const supabaseAnonKey = String.fromEnvironment('SUPABASE_ANON_KEY');

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  if (supabaseUrl.isNotEmpty && supabaseAnonKey.isNotEmpty) {
    await Supabase.initialize(url: supabaseUrl, anonKey: supabaseAnonKey);
  }
  runApp(const GhazalaApp());
}

class GhazalaApp extends StatelessWidget {
  const GhazalaApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'غزالة',
      debugShowCheckedModeBanner: false,
      locale: const Locale('ar'),
      supportedLocales: const [Locale('ar'), Locale('en')],
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      theme: GhazalaAppTheme.dark,
      home: const AppGate(),
    );
  }
}

class AppGate extends StatelessWidget {
  const AppGate({super.key});

  @override
  Widget build(BuildContext context) {
    final configured = supabaseUrl.isNotEmpty && supabaseAnonKey.isNotEmpty;
    if (!configured) return const SetupNotice();
    return StreamBuilder<AuthState>(
      stream: Supabase.instance.client.auth.onAuthStateChange,
      builder: (context, snapshot) {
        final session = Supabase.instance.client.auth.currentSession;
        if (session == null) return const SignInScreen();
        return const HomeShell();
      },
    );
  }
}

class SetupNotice extends StatelessWidget {
  const SetupNotice({super.key});
  @override
  Widget build(BuildContext context) => const Scaffold(
    body: Center(
      child: Padding(
        padding: EdgeInsets.all(28),
        child: Text(
          'غزالة\nنسخة Flutter قيد التجهيز. يلزم تمرير إعدادات Supabase الآمنة وقت البناء.',
          textAlign: TextAlign.center,
          style: TextStyle(fontSize: 20, height: 1.8),
        ),
      ),
    ),
  );
}

class HomeShell extends StatefulWidget {
  const HomeShell({super.key});
  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  int selected = 0;
  @override
  Widget build(BuildContext context) {
    final pages = const [DiscoverScreen(), BagScreen(), AccountScreen()];
    return Scaffold(
      appBar: AppBar(
        title: const Text('غزالة'),
        actions: [
          IconButton(
            tooltip: 'المحفظة والقائمة',
            onPressed: () async {
              final destination = await Navigator.of(context).push<String>(
                MaterialPageRoute(builder: (_) => const WalletScreen()),
              );
              if (destination == 'bag' && mounted) setState(() => selected = 1);
            },
            icon: const Icon(Icons.account_balance_wallet_outlined),
          ),
          IconButton(
            tooltip: 'تسجيل الخروج',
            onPressed: () => Supabase.instance.client.auth.signOut(),
            icon: const Icon(Icons.logout),
          ),
        ],
      ),
      body: pages[selected],
      bottomNavigationBar: NavigationBar(
        selectedIndex: selected,
        onDestinationSelected: (value) => setState(() => selected = value),
        destinations: const [
          NavigationDestination(icon: Icon(Icons.explore_outlined), label: 'اكتشف'),
          NavigationDestination(icon: Icon(Icons.inventory_2_outlined), label: 'الحقيبة'),
          NavigationDestination(icon: Icon(Icons.person_outline), label: 'حسابي'),
        ],
      ),
    );
  }
}

