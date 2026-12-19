import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../features/wallet/presentation/wallet_screen.dart';
import '../features/profile/presentation/account_screen.dart';
import '../features/discovery/presentation/discover_screen.dart';
import '../features/inventory/presentation/bag_screen.dart';
import '../features/notifications/presentation/notifications_screen.dart';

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
            tooltip: 'الإشعارات',
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute(builder: (_) => const NotificationsScreen()),
            ),
            icon: const Icon(Icons.notifications_none),
          ),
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
