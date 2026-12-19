import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'profile_header_card.dart';

class AccountScreen extends StatefulWidget {
  const AccountScreen({super.key});
  @override
  State<AccountScreen> createState() => _AccountScreenState();
}

class _AccountScreenState extends State<AccountScreen> {
  ProfileCosmeticsPayload? payload;
  bool loading = true;
  String? error;

  @override
  void initState() {
    super.initState();
    loadProfile();
  }

  Future<Map<String, dynamic>> _optionalMap(Future<dynamic> Function() request) async {
    try {
      final value = await request();
      if (value is Map) return Map<String, dynamic>.from(value);
    } catch (_) {
      // Optional profile decorations must not prevent the core profile from loading.
    }
    return <String, dynamic>{};
  }

  Future<List<Map<String, dynamic>>> _optionalRows(
    Future<dynamic> Function() request,
  ) async {
    try {
      final value = await request();
      if (value is List) {
        return value.whereType<Map>()
            .map((row) => Map<String, dynamic>.from(row)).toList();
      }
    } catch (_) {
      // Missing optional data is displayed as an empty section.
    }
    return <Map<String, dynamic>>[];
  }

  Future<void> loadProfile() async {
    if (mounted) setState(() { loading = true; error = null; });
    try {
      final client = Supabase.instance.client;
      final user = client.auth.currentUser;
      if (user == null) throw Exception('سجّل الدخول لعرض حسابك.');

      // The account record is the only required request. Other profile sections
      // are loaded independently so one optional table/RPC cannot blank the page.
      final profileRaw = await client.from('profiles')
          .select('id,display_name,account_code,country_code,bio,avatar_url,role,exp,level,is_verified')
          .eq('id', user.id).maybeSingle();
      if (profileRaw == null) throw Exception('لم يتم العثور على بيانات الحساب.');
      final profile = Map<String, dynamic>.from(profileRaw);

      final summary = await _optionalMap(() => client.rpc(
        'ghazala_public_profile_summary',
        params: {'p_target_user_id': user.id},
      ));
      final vip = await _optionalMap(() => client.from('user_vip_state')
          .select('current_level,vip_xp,cycle_expires_at')
          .eq('user_id', user.id).maybeSingle());
      final wallet = await _optionalMap(() => client.from('wallets')
          .select('coin_balance,earnings_balance_egp')
          .eq('user_id', user.id).maybeSingle());
      final equipped = await _optionalRows(() => client.rpc('ghazala_get_my_equipped_cosmetics'));
      final gifts = await _optionalRows(() => client.from('gift_events')
          .select('gift_id,quantity,total_coins,created_at')
          .eq('recipient_id', user.id)
          .order('created_at', ascending: false).limit(6));

      final frameRows = equipped.where((e) => e['item_type'] == 'frame').toList();
      final frame = frameRows.isEmpty ? null : frameRows.first;
      final levelValue = summary['vip_level'] ?? vip['current_level'] ?? 0;
      final level = levelValue is num ? levelValue : num.tryParse('$levelValue') ?? 0;
      final badges = <String>[
        if (level > 0) 'VIP ${level.toInt()}',
        if (profile['is_verified'] == true) 'موثّق',
        if (summary['is_host'] == true) 'HOST',
      ];
      final achievementRows = (summary['achievements'] as List? ?? [])
          .whereType<Map>().where((e) => e['title_ar'] != null).toList();
      final achievement = achievementRows.isEmpty
          ? null : Map<String, dynamic>.from(achievementRows.first);
      final pkRows = achievementRows.where(
        (e) => e['title_ar']?.toString() == 'بطل PK',
      ).toList();
      final pkAchievement = pkRows.isEmpty ? null : Map<String, dynamic>.from(pkRows.first);
      final titleCode = summary['vip_title_code']?.toString();
      final vipXpValue = vip['vip_xp'];
      final expiresAt = vip['cycle_expires_at'];

      final nextPayload = ProfileCosmeticsPayload(
        userId: user.id,
        displayName: (profile['display_name'] ?? 'عضو غزالة').toString(),
        userCodeId: (profile['account_code'] ?? user.id.substring(0, 8)).toString(),
        country: profile['country_code']?.toString(),
        followersCount: (summary['followers_count'] as num?)?.toInt() ?? 0,
        bio: (profile['bio'] ?? '').toString(),
        gender: null,
        age: null,
        vipLevel: level.toInt(),
        nobleLevel: null,
        isHost: summary['is_host'] == true,
        frameUrl: frame?['asset_url']?.toString(),
        profileBgUrl: null,
        activeTitleLabel: pkAchievement == null
            ? (achievement == null
                ? (titleCode == null ? null : 'لقب VIP ${level.toInt()}')
                : achievement['title_ar']?.toString())
            : pkAchievement['title_ar']?.toString(),
        badgesShowcase: badges,
        giftWall: gifts,
        relationship: null,
        avatarUrl: profile['avatar_url']?.toString(),
        coinBalance: (wallet['coin_balance'] as num?)?.toInt() ?? 0,
        hostEarningsEgp: (wallet['earnings_balance_egp'] as num?) ?? 0,
        vipXp: vipXpValue is num ? vipXpValue.toInt() : int.tryParse('$vipXpValue') ?? 0,
        vipExpiresAt: DateTime.tryParse(expiresAt?.toString() ?? ''),
      );
      if (mounted) setState(() { payload = nextPayload; error = null; });
    } catch (e) {
      if (mounted) setState(() => error = e.toString().replaceFirst('Exception: ', ''));
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = payload;
    return RefreshIndicator(
      onRefresh: loadProfile,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(16),
        children: [
          if (loading && p == null)
            const Padding(
              padding: EdgeInsets.all(30),
              child: Center(child: CircularProgressIndicator()),
            ),
          if (error != null && p == null)
            Center(child: Column(children: [
              Text(error!, textAlign: TextAlign.center),
              TextButton(onPressed: loadProfile, child: const Text('إعادة المحاولة')),
            ])),
          if (p != null) ...[
            if (loading) const LinearProgressIndicator(),
            ProfileHeaderCard(
              name: p.displayName,
              idText: p.userCodeId,
              country: p.country ?? 'الدولة غير محددة',
              followers: p.followersCount,
              bio: p.bio,
              avatarUrl: p.avatarUrl,
              frameUrl: p.frameUrl,
              vipLevel: p.vipLevel,
              titleLabel: p.activeTitleLabel,
              badges: p.badgesShowcase,
            ),
            const SizedBox(height: 12),
            _AccountInfoCard(title: 'إحصائيات الحساب', rows: [
              'المتابعون: ${p.followersCount}',
              'الدولة: ${p.country ?? 'غير محددة'}',
              'مستوى VIP: ${p.vipLevel}',
              'رصيد VIP XP: ${p.vipXp}',
              'موعد انتهاء VIP: ${p.vipExpiresAt?.toLocal().toString().split('.').first ?? 'غير مفعّل'}',
            ]),
            _AccountInfoCard(title: 'المحفظة', rows: [
              'الكوينز: ${p.coinBalance}',
              'أرباح المضيف: ${p.hostEarningsEgp} ج.م',
            ]),
            _AccountInfoCard(
              title: 'حائط الهدايا',
              rows: p.giftWall.isEmpty
                  ? ['لا توجد هدايا مستلمة بعد.']
                  : p.giftWall.map((g) =>
                      'هدية × ${g['quantity']} · ${g['total_coins']} كوينز').toList(),
            ),
          ],
        ],
      ),
    );
  }
}

class _AccountInfoCard extends StatelessWidget {
  final String title;
  final List<String> rows;
  const _AccountInfoCard({required this.title, required this.rows});

  @override
  Widget build(BuildContext context) => Card(
    color: const Color(0xFF30251C),
    margin: const EdgeInsets.only(top: 12),
    child: Padding(
      padding: const EdgeInsets.all(16),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(title, style: const TextStyle(
          fontSize: 17, fontWeight: FontWeight.bold, color: Color(0xFFE7C58C))),
        const SizedBox(height: 8),
        ...rows.map((row) => Padding(
          padding: const EdgeInsets.symmetric(vertical: 5),
          child: Text(row, style: const TextStyle(color: Color(0xFFF1E6D7))),
        )),
      ]),
    ),
  );
}
