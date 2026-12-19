import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class RoomInfoScreen extends StatelessWidget {
  final Map<String, dynamic> room;
  const RoomInfoScreen({super.key, required this.room});

  @override
  Widget build(BuildContext context) {
    final url = room['room_image_url']?.toString() ?? '';
    final roomId = room['id']?.toString() ?? '';
    final maxSeats = (room['max_seats'] as num?)?.toInt() ?? 0;
    return Scaffold(
      appBar: AppBar(title: const Text('الغرفة الصوتية')),
      body: ListView(
        padding: const EdgeInsets.all(18),
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(20),
            child: SizedBox(
              height: 210,
              child: url.isEmpty
                  ? const ColoredBox(
                      color: Color(0xFF352A42),
                      child: Icon(Icons.graphic_eq, size: 70),
                    )
                  : Image.network(
                      url,
                      fit: BoxFit.cover,
                      errorBuilder: (_, __, ___) => const ColoredBox(
                        color: Color(0xFF352A42),
                        child: Icon(Icons.graphic_eq, size: 70),
                      ),
                    ),
            ),
          ),
          const SizedBox(height: 18),
          Text(
            (room['title'] ?? 'غرفة صوتية').toString(),
            style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 8),
          Text(
            (room['description'] ?? 'لا يوجد وصف للغرفة.').toString(),
            style: const TextStyle(color: Colors.white70, height: 1.6),
          ),
          ListTile(
            leading: const Icon(Icons.confirmation_number_outlined),
            title: const Text('رقم الغرفة'),
            subtitle: Text((room['room_code'] ?? '—').toString()),
          ),
          ListTile(
            leading: const Icon(Icons.event_seat_outlined),
            title: const Text('سعة المقاعد'),
            subtitle: Text('$maxSeats مقعد'),
          ),
          const SizedBox(height: 8),
          const Text(
            'المقاعد والحضور',
            style: TextStyle(fontSize: 19, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 10),
          if (roomId.isNotEmpty)
            RoomSeatBoard(roomId: roomId, seatCapacity: maxSeats)
          else
            const Text('معرّف الغرفة غير متاح لعرض المقاعد.'),
          const Padding(
            padding: EdgeInsets.only(top: 16),
            child: Text(
              'تحديث المقاعد مباشر من قاعدة البيانات. الانضمام الصوتي وأدوات الغرفة ستُربط بمسارات الصلاحيات المعتمدة قبل تفعيلها.',
              style: TextStyle(color: Colors.white60, height: 1.6),
            ),
          ),
        ],
      ),
    );
  }
}

class RoomSeatBoard extends StatefulWidget {
  final String roomId;
  final int seatCapacity;

  const RoomSeatBoard({
    super.key,
    required this.roomId,
    required this.seatCapacity,
  });

  @override
  State<RoomSeatBoard> createState() => _RoomSeatBoardState();
}

class _RoomSeatBoardState extends State<RoomSeatBoard> {
  late final Stream<List<Map<String, dynamic>>> _seatStream;

  @override
  void initState() {
    super.initState();
    _seatStream = Supabase.instance.client
        .from('room_seats')
        .stream(primaryKey: ['room_id', 'seat_no'])
        .eq('room_id', widget.roomId);
  }

  Future<Map<String, Map<String, dynamic>>> _loadSeatProfiles(
    List<Map<String, dynamic>> seats,
  ) async {
    final ids = seats
        .map((seat) => seat['user_id']?.toString() ?? '')
        .where((id) => id.isNotEmpty)
        .toSet()
        .toList();
    if (ids.isEmpty) return {};
    final rows = await Supabase.instance.client
        .from('profiles')
        .select('id,display_name,avatar_url,vip_level')
        .inFilter('id', ids);
    return {
      for (final row in rows)
        (row['id'] ?? '').toString(): Map<String, dynamic>.from(row as Map),
    };
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<List<Map<String, dynamic>>>(
      stream: _seatStream,
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return const Text(
            'تعذر تحميل المقاعد حاليًا.',
            style: TextStyle(color: Colors.white70),
          );
        }
        if (!snapshot.hasData) {
          return const Center(
            child: Padding(
              padding: EdgeInsets.all(18),
              child: CircularProgressIndicator(),
            ),
          );
        }
        final seats = snapshot.data!;
        final profilesFuture = _loadSeatProfiles(seats);
        return FutureBuilder<Map<String, Map<String, dynamic>>>(
          future: profilesFuture,
          builder: (context, profilesSnapshot) {
            if (profilesSnapshot.hasError) {
              return const Text(
                'تعذر تحميل بيانات أصحاب المقاعد.',
                style: TextStyle(color: Colors.white70),
              );
            }
            if (!profilesSnapshot.hasData) {
              return const Center(child: CircularProgressIndicator());
            }
            final profiles = profilesSnapshot.data!;
            final byNumber = <int, Map<String, dynamic>>{
              for (final seat in seats)
                (seat['seat_no'] as num).toInt(): seat,
            };
            final count = widget.seatCapacity.clamp(0, 30);
            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '${seats.where((seat) => seat['user_id'] != null).length} / $count مشغول',
                  style: const TextStyle(color: Colors.white70),
                ),
                const SizedBox(height: 10),
                GridView.builder(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  itemCount: count,
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 4,
                    mainAxisSpacing: 9,
                    crossAxisSpacing: 9,
                    childAspectRatio: 0.92,
                  ),
                  itemBuilder: (context, index) {
                    final seat = byNumber[index + 1];
                    final userId = seat?['user_id']?.toString();
                    final profile = userId == null ? null : profiles[userId];
                    final name = profile?['display_name']?.toString() ?? 'مقعد فارغ';
                    final avatar = profile?['avatar_url']?.toString() ?? '';
                    final vip = (profile?['vip_level'] as num?)?.toInt() ?? 0;
                    final occupied = userId != null;
                    final muted = seat?['is_muted'] == true;
                    final locked = seat?['is_locked'] == true;
                    return Container(
                      padding: const EdgeInsets.all(7),
                      decoration: BoxDecoration(
                        color: const Color(0xFF231D2D),
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(
                          color: occupied
                              ? const Color(0xFFB78BFF)
                              : Colors.white12,
                        ),
                      ),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          CircleAvatar(
                            radius: 22,
                            backgroundImage: avatar.isEmpty
                                ? null
                                : NetworkImage(avatar),
                            child: avatar.isEmpty
                                ? Icon(
                                    locked
                                        ? Icons.lock_outline
                                        : Icons.person_outline,
                                  )
                                : null,
                          ),
                          const SizedBox(height: 5),
                          Text(
                            name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(fontSize: 10),
                          ),
                          if (vip > 0)
                            Text(
                              'VIP $vip',
                              style: const TextStyle(
                                fontSize: 9,
                                color: Color(0xFFE4C7FF),
                              ),
                            ),
                          if (occupied && muted)
                            const Icon(Icons.mic_off, size: 13),
                        ],
                      ),
                    );
                  },
                ),
              ],
            );
          },
        );
      },
    );
  }
}


class GiftBannerOverlay extends StatelessWidget {
  final String senderName;
  final String receiverName;
  final String giftText;
  final String vipLabel;
  final String avatarUrl;
  final String giftUrl;

  const GiftBannerOverlay({
    super.key,
    required this.senderName,
    required this.receiverName,
    required this.giftText,
    required this.vipLabel,
    required this.avatarUrl,
    required this.giftUrl,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF6D28D9), Color(0xFFEC4899), Color(0xFFF59E0B)],
        ),
        borderRadius: BorderRadius.circular(32),
        border: Border.all(color: const Color(0xFFFDE68A), width: 1.5),
      ),
      child: Row(children: [
        CircleAvatar(
          radius: 18,
          backgroundColor: const Color(0xFF352A42),
          backgroundImage: avatarUrl.isEmpty ? null : NetworkImage(avatarUrl),
          child: avatarUrl.isEmpty ? const Icon(Icons.person, size: 18) : null,
        ),
        const SizedBox(width: 8),
        Expanded(child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              '${vipLabel.isEmpty ? '' : '$vipLabel  '}$senderName  ←  $receiverName',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 12),
            ),
            Text(giftText, maxLines: 1, overflow: TextOverflow.ellipsis,
              style: const TextStyle(color: Color(0xFFFEF08A), fontSize: 11)),
          ],
        )),
        const SizedBox(width: 8),
        if (giftUrl.isEmpty)
          const Icon(Icons.card_giftcard, size: 34, color: Color(0xFFFEF08A))
        else
          Image.network(giftUrl, width: 34, height: 34, fit: BoxFit.contain,
            errorBuilder: (_, __, ___) => const Icon(Icons.card_giftcard, size: 30, color: Color(0xFFFEF08A))),
      ]),
    );
  }
}

class RoomToolsBottomSheet extends StatelessWidget {
  final void Function(String action) onAction;

  const RoomToolsBottomSheet({super.key, required this.onAction});

  static Future<void> show(
    BuildContext context, {
    required void Function(String action) onAction,
  }) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => RoomToolsBottomSheet(onAction: onAction),
    );
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Container(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.of(context).size.height * 0.78,
        ),
        decoration: const BoxDecoration(
          color: Color(0xFF1F1633),
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        ),
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Center(child: Container(
              width: 42, height: 4,
              decoration: BoxDecoration(color: Colors.white24, borderRadius: BorderRadius.circular(8)),
            )),
            _sectionTitle('الترفيهية'),
            _grid([
              ('red_envelope', 'ظرف أحمر', Icons.card_giftcard, false),
              ('salute', 'تحية', Icons.celebration, false),
              ('pk', 'PK', Icons.sports_kabaddi, false),
              ('counter', 'عداد', Icons.shield, false),
              ('lottery', 'Lottery', Icons.grid_view, false),
              ('game_center', 'مركز الألعاب', Icons.sports_esports, false),
            ]),
            _sectionTitle('أدوات الإدارة'),
            _grid([
              ('sound_effect', 'مؤثر صوتي', Icons.graphic_eq, false),
              ('music', 'موسيقى', Icons.music_note, false),
              ('room_settings', 'إعدادات', Icons.tune, false),
              ('clear_chat', 'مسح الكتابة', Icons.cleaning_services, false),
              ('kick_logs', 'سجل الطرد', Icons.person_off, false),
              ('room_bg', 'خلفية', Icons.wallpaper, false),
              ('seat_count', 'عدد المقاعد', Icons.event_seat, true),
              ('lock_room', 'قفل الغرفة', Icons.lock, false),
            ]),
            _sectionTitle('أدوات أخرى'),
            _grid([
              ('mic_toggle', 'المايك', Icons.volume_up, false),
              ('share_room', 'مشاركة', Icons.share, false),
              ('visual_effect', 'مؤثر بصري', Icons.auto_awesome, false),
              ('more_tools', 'المزيد', Icons.more_horiz, false),
            ]),
          ],
        ),
      ),
    );
  }

  Widget _sectionTitle(String text) => Padding(
    padding: const EdgeInsets.only(top: 10, bottom: 10),
    child: Text(text, style: const TextStyle(color: Colors.white70, fontWeight: FontWeight.bold)),
  );

  Widget _grid(List<(String, String, IconData, bool)> items) => Wrap(
    spacing: 14,
    runSpacing: 14,
    children: items.map((item) {
      final (action, label, icon, isNew) = item;
      return SizedBox(
        width: 72,
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: () {
            Navigator.of(context).pop();
            onAction(action);
          },
          child: Column(children: [
            Stack(clipBehavior: Clip.none, children: [
              Container(
                width: 52, height: 52,
                decoration: BoxDecoration(color: const Color(0xFF2E224A), borderRadius: BorderRadius.circular(16)),
                child: Icon(icon, color: Colors.white),
              ),
              if (isNew) Positioned(
                top: -6, right: -6,
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                  decoration: BoxDecoration(color: const Color(0xFFE11D48), borderRadius: BorderRadius.circular(10)),
                  child: const Text('جديد', style: TextStyle(color: Colors.white, fontSize: 10)),
                ),
              ),
            ]),
            const SizedBox(height: 6),
            Text(label, textAlign: TextAlign.center, style: const TextStyle(color: Colors.white, fontSize: 11)),
          ]),
        ),
      );
    }).toList(),
  );
}

class RoomMicControlBar extends StatelessWidget {
  final bool isMuted;
  final bool isSeatLocked;
  final VoidCallback onLockSeat;
  final VoidCallback onMuteToggle;
  final VoidCallback onInvite;
  final VoidCallback onLeaveSeat;

  const RoomMicControlBar({
    super.key,
    required this.isMuted,
    required this.isSeatLocked,
    required this.onLockSeat,
    required this.onMuteToggle,
    required this.onInvite,
    required this.onLeaveSeat,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 8),
      decoration: const BoxDecoration(
        color: Color(0xFF241A3B),
        borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceAround,
        children: [
          _button(isSeatLocked ? 'فتح المقعد' : 'قفل المقعد',
            isSeatLocked ? Icons.lock_open : Icons.lock, onLockSeat),
          _button(isMuted ? 'إلغاء الميوت' : 'ميوت',
            isMuted ? Icons.mic : Icons.mic_off, onMuteToggle),
          _button('دعوة', Icons.mail_outline, onInvite),
          _button('مغادرة المقعد', Icons.chair_alt, onLeaveSeat),
        ],
      ),
    );
  }

  Widget _button(String label, IconData icon, VoidCallback onTap) => InkWell(
    borderRadius: BorderRadius.circular(14),
    onTap: onTap,
    child: Padding(
      padding: const EdgeInsets.symmetric(horizontal: 3),
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        Container(
          width: 48, height: 48,
          decoration: BoxDecoration(color: const Color(0xFF362857), borderRadius: BorderRadius.circular(16)),
          child: Icon(icon, color: Colors.white),
        ),
        const SizedBox(height: 6),
        Text(label, style: const TextStyle(color: Colors.white70, fontSize: 10)),
      ]),
    ),
  );
}
