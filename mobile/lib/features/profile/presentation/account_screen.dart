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

  Future<void> loadProfile() async {
    setState(() { loading = true; error = null; });
    try {
      final client = Supabase.instance.client;
      final user = client.auth.currentUser;
      if (user == null) throw Exception('سجّل الدخول لعرض حسابك.');
      final profileRaw = await client.from('profiles')
        .select('id,display_name,account_code,country_code,bio,avatar_url,role,exp,level,is_verified')
        .eq('id', user.id).single();
      final profile = Map<String, dynamic>.from(profileRaw as Map);
      final summaryRaw = await client.rpc('ghazala_public_profile_summary',
        params: {'p_target_user_id': user.id});
      final summary = Map<String, dynamic>.from(summaryRaw as Map);
      final vipRaw = await client.from('user_vip_state')
        .select('current_level,vip_xp,cycle_expires_at')
        .eq('user_id', user.id).maybeSingle();
      final vip = vipRaw == null ? <String, dynamic>{} : Map<String, dynamic>.from(vipRaw as Map);
      final walletRaw = await client.from('wallets')
        .select('coin_balance,earnings_balance_egp')
        .eq('user_id', user.id).maybeSingle();
      final wallet = walletRaw == null ? <String, dynamic>{} : Map<String, dynamic>.from(walletRaw as Map);
      final equippedRaw = await client.rpc('ghazala_get_my_equipped_cosmetics');
      final equipped = (equippedRaw as List)
        .map((e) => Map<String, dynamic>.from(e as Map)).toList();
      final frameRows = equipped.where((e) => e['item_type'] == 'frame').toList();
      final frame = frameRows.isEmpty ? null : frameRows.first;
      final giftsRaw = await client.from('gift_events')
        .select('gift_id,quantity,total_coins,created_at')
        .eq('recipient_id', user.id)
        .order('created_at', ascending: false).limit(6);
      final gifts = (giftsRaw as List)
        .map((e) => Map<String, dynamic>.from(e as Map)).toList();
      final level = (summary['vip_level'] ?? vip['current_level'] ?? 0) as num;
      final badges = <String>[
        if (level > 0) 'VIP ${level.toInt()}',
        if (profile['is_verified'] == true) 'موثّق',
        if (summary['is_host'] == true) 'HOST',
      ];
      final titleCode = summary['vip_title_code']?.toString();
      final achievementRows = (summary['achievements'] as List? ?? [])
        .whereType<Map>().where((e) => e['title_ar'] != null).toList();
      final achievement = achievementRows.isEmpty
        ? null : Map<String, dynamic>.from(achievementRows.first);
      final pkAchievement = achievementRows.where(
        (e) => e['title_ar']?.toString() == 'بطل PK',
      ).isEmpty ? null : Map<String, dynamic>.from(
        achievementRows.firstWhere((e) => e['title_ar']?.toString() == 'بطل PK'),
      );
      payload = ProfileCosmeticsPayload(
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
            ? (achievement == null ? (titleCode == null ? null : 'لقب VIP ${level.toInt()}') : achievement['title_ar']?.toString())
            : pkAchievement['title_ar']?.toString(),
        badgesShowcase: badges,
        giftWall: gifts,
        relationship: null,
        avatarUrl: profile['avatar_url']?.toString(),
        coinBalance: (wallet['coin_balance'] as num?)?.toInt() ?? 0,
        hostEarningsEgp: (wallet['earnings_balance_egp'] as num?) ?? 0,
        vipXp: (vip['vip_xp'] as num?)?.toInt() ?? 0,
        vipExpiresAt: DateTime.tryParse(vip['cycle_expires_at']?.toString() ?? ''),
      );
    } catch (e) {
      error = e.toString().replaceFirst('Exception: ', '');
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
        padding: const EdgeInsets.all(16),
        children: [
          if (loading) const Padding(
            padding: EdgeInsets.all(30), child: Center(child: CircularProgressIndicator())),
          if (!loading && error != null) Center(child: Column(children: [
            Text(error!, textAlign: TextAlign.center),
            TextButton(onPressed: loadProfile, child: const Text('إعادة المحاولة')),
          ])),
          if (!loading && p != null) ...[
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
              'أرباح المضيف: ${p.hostEarningsEgp.toString()} ج.م',
            ]),
            _AccountInfoCard(title: 'حائط الهدايا', rows: p.giftWall.isEmpty
              ? ['لا توجد هدايا مستلمة بعد.']
              : p.giftWall.map((g) => 'هدية × ${g['quantity']} · ${g['total_coins']} كوينز').toList()),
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
    color: const Color(0xFF231D2D),
    margin: const EdgeInsets.only(top: 12),
    child: Padding(
      padding: const EdgeInsets.all(16),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(title, style: const TextStyle(fontSize: 17, fontWeight: FontWeight.bold)),
        const SizedBox(height: 8),
        ...rows.map((row) => Padding(
          padding: const EdgeInsets.symmetric(vertical: 5),
          child: Text(row, style: const TextStyle(color: Colors.white70)),
        )),
      ]),
    ),
  );
}
