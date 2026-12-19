import 'package:flutter/material.dart';

class ProfileCosmeticsPayload {
  final String userId;
  final String displayName;
  final String userCodeId;
  final String? country;
  final int followersCount;
  final String bio;
  final String? gender;
  final int? age;
  final int vipLevel;
  final int? nobleLevel;
  final bool isHost;
  final String? frameUrl;
  final String? profileBgUrl;
  final String? activeTitleLabel;
  final List<String> badgesShowcase;
  final List<Map<String, dynamic>> giftWall;
  final String? relationship;
  final String? avatarUrl;
  final int coinBalance;
  final num hostEarningsEgp;
  final int vipXp;
  final DateTime? vipExpiresAt;

  const ProfileCosmeticsPayload({
    required this.userId,
    required this.displayName,
    required this.userCodeId,
    required this.country,
    required this.followersCount,
    required this.bio,
    required this.gender,
    required this.age,
    required this.vipLevel,
    required this.nobleLevel,
    required this.isHost,
    required this.frameUrl,
    required this.profileBgUrl,
    required this.activeTitleLabel,
    required this.badgesShowcase,
    required this.giftWall,
    required this.relationship,
    required this.avatarUrl,
    required this.coinBalance,
    required this.hostEarningsEgp,
    required this.vipXp,
    required this.vipExpiresAt,
  });
}

class ProfileHeaderCard extends StatelessWidget {
  final String name;
  final String idText;
  final String country;
  final int followers;
  final String bio;
  final String? avatarUrl;
  final String? frameUrl;
  final int vipLevel;
  final String? titleLabel;
  final List<String> badges;

  const ProfileHeaderCard({
    super.key,
    required this.name,
    required this.idText,
    required this.country,
    required this.followers,
    required this.bio,
    required this.avatarUrl,
    required this.frameUrl,
    required this.vipLevel,
    required this.titleLabel,
    required this.badges,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF8A6847), Color(0xFF30251C)],
        ),
        borderRadius: BorderRadius.circular(22),
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.center, children: [
        Stack(alignment: Alignment.center, children: [
          CircleAvatar(
            radius: 42,
            backgroundImage: avatarUrl == null || avatarUrl!.isEmpty
                ? null : NetworkImage(avatarUrl!),
            child: avatarUrl == null || avatarUrl!.isEmpty
                ? const Icon(Icons.person, size: 42) : null,
          ),
          if (frameUrl != null && frameUrl!.isNotEmpty)
            SizedBox(
              width: 104,
              height: 104,
              child: Image.network(frameUrl!, fit: BoxFit.contain,
                errorBuilder: (_, __, ___) => const SizedBox.shrink()),
            ),
        ]),
        const SizedBox(height: 12),
        Text(name, textAlign: TextAlign.center,
          style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold)),
        Text('ID: $idText', style: const TextStyle(color: Colors.white70)),
        const SizedBox(height: 5),
        Text('$country  •  $followers متابع',
          style: const TextStyle(color: Colors.white70, fontSize: 12)),
        if (vipLevel > 0) ...[
          const SizedBox(height: 8),
          Chip(
            avatar: const Icon(Icons.workspace_premium, size: 17),
            label: Text('VIP $vipLevel'),
          ),
        ],
        if (badges.isNotEmpty) ...[
          const SizedBox(height: 6),
          Wrap(
            alignment: WrapAlignment.center,
            spacing: 7,
            runSpacing: 5,
            children: badges.map((badge) => Chip(label: Text(badge))).toList(),
          ),
        ],
        if ((titleLabel ?? '').isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(top: 5),
            child: Text(titleLabel!,
              style: const TextStyle(color: Color(0xFFE7C58C))),
          ),
        if (bio.isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(top: 10),
            child: Text(bio, textAlign: TextAlign.center,
              style: const TextStyle(color: Colors.white70, height: 1.6)),
          ),
      ]),
    );
  }
}
