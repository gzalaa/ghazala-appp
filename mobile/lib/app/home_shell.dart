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
  static const Color _ink = Color(0xFF211A14);
  static const Color _panel = Color(0xFF30251C);
  static const Color _gold = Color(0xFFD6AD62);
  static const Color _cream = Color(0xFFFFF5E7);

  int selected = 0;

  static const List<Widget> _pages = [
    DiscoverScreen(),
    BagScreen(),
    AccountScreen(),
  ];

  Future<void> _openWallet() async {
    final destination = await Navigator.of(context).push<String>(
      MaterialPageRoute(builder: (_) => const WalletScreen()),
    );
    if (!mounted) return;
    if (destination == 'bag') setState(() => selected = 1);
  }

  void _openNotifications() {
    Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => const NotificationsScreen()),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _ink,
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(18, 10, 18, 12),
              child: Row(
                children: [
                  Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: const LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: [Color(0xFFF1D9A7), _gold, Color(0xFF8A6847)],
                      ),
                      border: Border.all(color: const Color(0x66FFF5E7)),
                      boxShadow: const [
                        BoxShadow(
                          color: Color(0x338A6847),
                          blurRadius: 16,
                          offset: Offset(0, 5),
                        ),
                      ],
                    ),
                    child: const Icon(
                      Icons.auto_awesome,
                      color: _ink,
                      size: 25,
                    ),
                  ),
                  const SizedBox(width: 11),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: const [
                        Text(
                          'GHAZALA',
                          style: TextStyle(
                            color: _cream,
                            fontSize: 17,
                            letterSpacing: 2.2,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        SizedBox(height: 2),
                        Text(
                          'غزالة · عالمك الصوتي',
                          style: TextStyle(
                            color: Color(0xFFC8AE8B),
                            fontSize: 11,
                          ),
                        ),
                      ],
                    ),
                  ),
                  _HeaderAction(
                    icon: Icons.notifications_none_rounded,
                    tooltip: 'الإشعارات',
                    onPressed: _openNotifications,
                  ),
                  const SizedBox(width: 8),
                  _HeaderAction(
                    icon: Icons.account_balance_wallet_outlined,
                    tooltip: 'المحفظة',
                    onPressed: _openWallet,
                  ),
                  const SizedBox(width: 8),
                  _HeaderAction(
                    icon: Icons.logout_rounded,
                    tooltip: 'تسجيل الخروج',
                    onPressed: () => Supabase.instance.client.auth.signOut(),
                  ),
                ],
              ),
            ),
            Expanded(
              child: IndexedStack(
                index: selected,
                children: _pages,
              ),
            ),
          ],
        ),
      ),
      bottomNavigationBar: Container(
        decoration: const BoxDecoration(
          color: _panel,
          border: Border(top: BorderSide(color: Color(0x44D6AD62))),
          boxShadow: [
            BoxShadow(
              color: Color(0x55000000),
              blurRadius: 18,
              offset: Offset(0, -5),
            ),
          ],
        ),
        child: SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(12, 9, 12, 7),
            child: Row(
              children: [
                _NavItem(
                  icon: Icons.explore_rounded,
                  label: 'اكتشف',
                  selected: selected == 0,
                  onTap: () => setState(() => selected = 0),
                ),
                _NavItem(
                  icon: Icons.inventory_2_rounded,
                  label: 'الحقيبة',
                  selected: selected == 1,
                  onTap: () => setState(() => selected = 1),
                ),
                _NavItem(
                  icon: Icons.person_rounded,
                  label: 'حسابي',
                  selected: selected == 2,
                  onTap: () => setState(() => selected = 2),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _HeaderAction extends StatelessWidget {
  final IconData icon;
  final String tooltip;
  final VoidCallback onPressed;

  const _HeaderAction({
    required this.icon,
    required this.tooltip,
    required this.onPressed,
  });

  @override
  Widget build(BuildContext context) => Tooltip(
        message: tooltip,
        child: Material(
          color: const Color(0xFF403124),
          shape: const CircleBorder(
            side: BorderSide(color: Color(0x55D6AD62)),
          ),
          child: InkWell(
            customBorder: const CircleBorder(),
            onTap: onPressed,
            child: SizedBox(
              width: 38,
              height: 38,
              child: Icon(icon, color: const Color(0xFFF1D9A7), size: 19),
            ),
          ),
        ),
      );
}

class _NavItem extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _NavItem({
    required this.icon,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    const gold = Color(0xFFD6AD62);
    return Expanded(
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 220),
          curve: Curves.easeOut,
          margin: const EdgeInsets.symmetric(horizontal: 5),
          padding: const EdgeInsets.symmetric(vertical: 8),
          decoration: BoxDecoration(
            color: selected ? const Color(0x22D6AD62) : Colors.transparent,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: selected ? const Color(0x66D6AD62) : Colors.transparent,
            ),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                icon,
                size: 21,
                color: selected ? gold : const Color(0xFFB9A58C),
              ),
              const SizedBox(height: 4),
              Text(
                label,
                style: TextStyle(
                  color: selected ? const Color(0xFFFFE7B5) : const Color(0xFFB9A58C),
                  fontSize: 11,
                  fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
