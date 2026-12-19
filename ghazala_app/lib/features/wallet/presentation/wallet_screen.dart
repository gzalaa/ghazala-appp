import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class WalletMenuPayload {
  final int coinBalance;
  final num hostEarningsEgp;
  final int vipXp;
  final int vipLevel;
  final DateTime? vipExpiresAt;
  final List<Map<String, dynamic>> recentLedger;
  final Map<String, bool> shortcuts;

  const WalletMenuPayload({
    required this.coinBalance,
    required this.hostEarningsEgp,
    required this.vipXp,
    required this.vipLevel,
    required this.vipExpiresAt,
    required this.recentLedger,
    required this.shortcuts,
  });
}

class WalletScreen extends StatefulWidget {
  const WalletScreen({super.key});
  @override
  State<WalletScreen> createState() => _WalletScreenState();
}

class _WalletScreenState extends State<WalletScreen> {
  WalletMenuPayload? payload;
  bool loading = true;
  String? error;

  @override
  void initState() {
    super.initState();
    loadWallet();
  }

  Future<void> loadWallet() async {
    setState(() { loading = true; error = null; });
    try {
      final client = Supabase.instance.client;
      final user = client.auth.currentUser;
      if (user == null) throw Exception('سجّل الدخول لعرض المحفظة.');
      final walletRaw = await client.from('wallets')
        .select('coin_balance,earnings_balance_egp')
        .eq('user_id', user.id).maybeSingle();
      final wallet = walletRaw == null ? <String, dynamic>{}
        : Map<String, dynamic>.from(walletRaw as Map);
      final vipRaw = await client.from('user_vip_state')
        .select('current_level,vip_xp,cycle_expires_at')
        .eq('user_id', user.id).maybeSingle();
      final vip = vipRaw == null ? <String, dynamic>{}
        : Map<String, dynamic>.from(vipRaw as Map);
      final ledgerRaw = await client.from('wallet_ledger')
        .select('kind,coin_delta,egp_delta,created_at,reference_type')
        .eq('user_id', user.id)
        .order('created_at', ascending: false).limit(10);
      final ledger = (ledgerRaw as List)
        .map((e) => Map<String, dynamic>.from(e as Map)).toList();
      payload = WalletMenuPayload(
        coinBalance: (wallet['coin_balance'] as num?)?.toInt() ?? 0,
        hostEarningsEgp: (wallet['earnings_balance_egp'] as num?) ?? 0,
        vipXp: (vip['vip_xp'] as num?)?.toInt() ?? 0,
        vipLevel: (vip['current_level'] as num?)?.toInt() ?? 0,
        vipExpiresAt: DateTime.tryParse(vip['cycle_expires_at']?.toString() ?? ''),
        recentLedger: ledger,
        shortcuts: const {
          'vip_center': true,
          'noble': false,
          'level': false,
          'group': false,
          'relationship': false,
          'store': false,
          'bag': true,
          'games': false,
          'ludo': false,
        },
      );
    } catch (e) {
      error = e.toString().replaceFirst('Exception: ', '');
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  String _amount(num value) => value.toString();

  @override
  Widget build(BuildContext context) {
    final p = payload;
    return RefreshIndicator(
      onRefresh: loadWallet,
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          const Text('المحفظة والقائمة', style: TextStyle(fontSize: 23, fontWeight: FontWeight.bold)),
          const SizedBox(height: 14),
          if (loading) const Center(child: Padding(
            padding: EdgeInsets.all(30), child: CircularProgressIndicator())),
          if (!loading && error != null) Center(child: Column(children: [
            Text(error!, textAlign: TextAlign.center),
            TextButton(onPressed: loadWallet, child: const Text('إعادة المحاولة')),
          ])),
          if (!loading && p != null) ...[
            Container(
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                gradient: const LinearGradient(colors: [Color(0xFF49315F), Color(0xFF231D2D)]),
                borderRadius: BorderRadius.circular(22),
              ),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                const Text('رصيد الكوينز', style: TextStyle(color: Colors.white70)),
                const SizedBox(height: 4),
                Text(p.coinBalance.toString(), style: const TextStyle(fontSize: 30, fontWeight: FontWeight.bold)),
                const Divider(height: 24, color: Colors.white24),
                const Text('أرباح المضيف', style: TextStyle(color: Colors.white70)),
                Text('${_amount(p.hostEarningsEgp)} ج.م', style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold)),
              ]),
            ),
            Card(
              color: const Color(0xFF231D2D),
              margin: const EdgeInsets.only(top: 14),
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  const Text('مركز VIP', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                  Text('المستوى الحالي: ${p.vipLevel}'),
                  Text('رصيد VIP XP: ${p.vipXp}'),
                  Text('انتهاء الدورة: ${p.vipExpiresAt?.toLocal().toString().split('.').first ?? 'غير مفعّلة'}'),
                ]),
              ),
            ),
            const Padding(
              padding: EdgeInsets.only(top: 20, bottom: 8),
              child: Text('القائمة المختصرة', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
            ),
            Wrap(spacing: 8, runSpacing: 8, children: [
              ActionChip(
                avatar: const Icon(Icons.workspace_premium_outlined),
                label: const Text('VIP'),
                onPressed: () => ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('تم ربط بيانات VIP. تفاصيل الامتيازات ضمن مرحلة VIP النهائية.'))),
              ),
              ActionChip(
                avatar: const Icon(Icons.inventory_2_outlined),
                label: const Text('الحقيبة'),
                onPressed: () => Navigator.of(context).pop('bag'),
              ),
              const Chip(avatar: Icon(Icons.stars_outlined), label: Text('Noble - قيد التجهيز')),
              const Chip(avatar: Icon(Icons.sports_esports_outlined), label: Text('الألعاب غير مفعّلة')),
            ]),
            const Padding(
              padding: EdgeInsets.only(top: 20, bottom: 8),
              child: Text('آخر حركات المحفظة', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
            ),
            if (p.recentLedger.isEmpty)
              const Text('لا توجد حركات مسجلة بعد.', style: TextStyle(color: Colors.white70)),
            ...p.recentLedger.map((entry) => Card(
              color: const Color(0xFF231D2D),
              child: ListTile(
                title: Text((entry['kind'] ?? 'حركة محفظة').toString()),
                subtitle: Text((entry['created_at'] ?? '').toString()),
                trailing: Column(mainAxisAlignment: MainAxisAlignment.center, crossAxisAlignment: CrossAxisAlignment.end, children: [
                  Text('${entry['coin_delta'] ?? 0} كوينز'),
                  Text('${entry['egp_delta'] ?? 0} ج.م', style: const TextStyle(color: Colors.white70, fontSize: 12)),
                ]),
              ),
            )),
            const Padding(
              padding: EdgeInsets.only(top: 10),
              child: Text(
                'بوابة الشحن وتبادل العملات مؤجلان للمرحلة النهائية، والألعاب تظل مغلقة حتى اعتماد التراخيص.',
                style: TextStyle(color: Colors.white54, height: 1.5),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
