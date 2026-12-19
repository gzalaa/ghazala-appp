import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../features/wallet/presentation/wallet_screen.dart';
import '../features/profile/presentation/account_screen.dart';
import '../features/explore/presentation/discover_screen.dart';
import '../features/gifts/presentation/bag_screen.dart';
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

  static const List<Widget> _pages = [DiscoverScreen(), BagScreen(), AccountScreen()];

  Future<void> _openWallet() async {
    final destination = await Navigator.of(context).push<String>(MaterialPageRoute(builder: (_) => const WalletScreen()));
    if (!mounted) return;
    if (destination == 'bag') setState(() => selected = 1);
  }
  void _openNotifications() => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const NotificationsScreen()));

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: _ink,
    body: SafeArea(child: Column(children: [
      Padding(padding: const EdgeInsets.fromLTRB(17, 8, 17, 10), child: Row(children: [
        Container(width: 47, height: 47, padding: const EdgeInsets.all(2),
          decoration: BoxDecoration(shape: BoxShape.circle, border: Border.all(color: _gold, width: 1.4),
            boxShadow: const [BoxShadow(color: Color(0x446E4C29), blurRadius: 13, offset: Offset(0, 4))]),
          child: ClipOval(child: SvgPicture.asset('assets/brand/ghazala-icon.svg', fit: BoxFit.cover))),
        const SizedBox(width: 10),
        const Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('GHAZALA', style: TextStyle(color: _cream, fontSize: 17, letterSpacing: 2.4, fontWeight: FontWeight.w900)),
          SizedBox(height: 2), Text('غزالة · عالمك الصوتي', style: TextStyle(color: Color(0xFFC8AE8B), fontSize: 10)),
        ])),
        _HeaderAction(icon: Icons.notifications_none_rounded, tooltip: 'الإشعارات', onPressed: _openNotifications),
        const SizedBox(width: 7),
        _HeaderAction(icon: Icons.account_balance_wallet_outlined, tooltip: 'المحفظة', onPressed: _openWallet),
        const SizedBox(width: 7),
        _HeaderAction(icon: Icons.logout_rounded, tooltip: 'تسجيل الخروج', onPressed: () => Supabase.instance.client.auth.signOut()),
      ])),
      Expanded(child: IndexedStack(index: selected, children: _pages)),
    ])),
    bottomNavigationBar: Container(
      decoration: const BoxDecoration(color: _panel, border: Border(top: BorderSide(color: Color(0x55D6AD62))),
        boxShadow: [BoxShadow(color: Color(0x55000000), blurRadius: 18, offset: Offset(0, -5))]),
      child: SafeArea(top: false, child: Padding(padding: const EdgeInsets.fromLTRB(12, 8, 12, 6), child: Row(children: [
        _NavItem(icon: Icons.explore_rounded, label: 'اكتشف', selected: selected == 0, onTap: () => setState(() => selected = 0)),
        _NavItem(icon: Icons.inventory_2_rounded, label: 'الحقيبة', selected: selected == 1, onTap: () => setState(() => selected = 1)),
        _NavItem(icon: Icons.person_rounded, label: 'حسابي', selected: selected == 2, onTap: () => setState(() => selected = 2)),
      ]))),
    ),
  );
}

class _HeaderAction extends StatelessWidget {
  final IconData icon; final String tooltip; final VoidCallback onPressed;
  const _HeaderAction({required this.icon, required this.tooltip, required this.onPressed});
  @override
  Widget build(BuildContext context) => Tooltip(message: tooltip, child: Material(
    color: const Color(0xFF403124), shape: const CircleBorder(side: BorderSide(color: Color(0x55D6AD62))),
    child: InkWell(customBorder: const CircleBorder(), onTap: onPressed,
      child: SizedBox(width: 37, height: 37, child: Icon(icon, color: const Color(0xFFF1D9A7), size: 18))),
  ));
}

class _NavItem extends StatelessWidget {
  final IconData icon; final String label; final bool selected; final VoidCallback onTap;
  const _NavItem({required this.icon, required this.label, required this.selected, required this.onTap});
  @override
  Widget build(BuildContext context) {
    const gold = Color(0xFFD6AD62);
    return Expanded(child: InkWell(onTap: onTap, borderRadius: BorderRadius.circular(16), child: AnimatedContainer(
      duration: const Duration(milliseconds: 220), margin: const EdgeInsets.symmetric(horizontal: 5),
      padding: const EdgeInsets.symmetric(vertical: 8),
      decoration: BoxDecoration(color: selected ? const Color(0x22D6AD62) : Colors.transparent,
        borderRadius: BorderRadius.circular(16), border: Border.all(color: selected ? const Color(0x66D6AD62) : Colors.transparent)),
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        Icon(icon, size: 21, color: selected ? gold : const Color(0xFFB9A58C)),
        const SizedBox(height: 4),
        Text(label, style: TextStyle(color: selected ? const Color(0xFFFFE7B5) : const Color(0xFFB9A58C),
          fontSize: 11, fontWeight: selected ? FontWeight.w700 : FontWeight.w500)),
      ]),
    )));
  }
}