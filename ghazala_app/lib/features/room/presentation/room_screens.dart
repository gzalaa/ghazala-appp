import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import '../data/room_repository.dart';
import 'room_audio_panel.dart';

class RoomInfoScreen extends StatelessWidget {
  final Map<String, dynamic> room;
  const RoomInfoScreen({super.key, required this.room});

  @override
  Widget build(BuildContext context) {
    final roomId = room['id']?.toString() ?? '';
    final title = room['title']?.toString() ?? 'غرفة غزالة';
    final image = room['room_image_url']?.toString() ?? '';
    final seats = (room['max_seats'] as num?)?.toInt() ?? 10;
    // Preserve the dedicated photo themes from the original GHAZALA room design.
    final roomTheme = roomId == '81af6aae-6532-478c-9ad1-695d2a00ad0c'
        ? 'music'
        : roomId == '917120c9-f49a-44ac-ac49-8903a8a02d9b'
            ? 'quran'
            : '';
    final themeImage = roomTheme == 'music'
        ? 'https://musick.com.au/assets/images/artists/ben-lee.webp'
        : roomTheme == 'quran'
            ? 'https://luqmanacademy.net/wp-content/uploads/2024/07/WhatsApp-Image-2024-10-18-at-01.45.05_3b75ddba-e1729206780882.jpg'
            : '';
    final themeOverlay = roomTheme == 'quran'
        ? const Color(0xCC0A160F)
        : const Color(0xCC10081D);
    return Scaffold(
      backgroundColor: const Color(0xFF1D1711),
      body: Stack(
        children: [
          Positioned.fill(
            child: (themeImage.isNotEmpty || image.isNotEmpty)
                ? Image.network(
                    themeImage.isNotEmpty ? themeImage : image,
                    fit: BoxFit.cover,
                    errorBuilder: (_, __, ___) => image.isNotEmpty && themeImage.isNotEmpty
                        ? Image.network(
                            image,
                            fit: BoxFit.cover,
                            errorBuilder: (_, ___, ____) => SvgPicture.asset(
                              'assets/rooms/arabian_night.svg',
                              fit: BoxFit.cover,
                            ),
                          )
                        : SvgPicture.asset(
                            'assets/rooms/arabian_night.svg',
                            fit: BoxFit.cover,
                          ),
                  )
                : SvgPicture.asset(
                    'assets/rooms/arabian_night.svg',
                    fit: BoxFit.cover,
                  ),
          ),
          Positioned.fill(
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    themeOverlay,
                    roomTheme == 'quran'
                        ? const Color(0x88304738)
                        : const Color(0x88302448),
                    const Color(0xF21D1711),
                  ],
                  stops: const [0, .38, 1],
                ),
              ),
            ),
          ),
          SafeArea(
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(14, 8, 14, 12),
                  child: Row(
                    children: [
                      IconButton(
                        onPressed: () => Navigator.maybePop(context),
                        icon: const Icon(Icons.arrow_back_ios_new_rounded, color: Color(0xFFFFF5E7)),
                      ),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(title, maxLines: 1, overflow: TextOverflow.ellipsis,
                              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: Color(0xFFFFF5E7))),
                            Text('غرفة صوتية • ${room['room_code'] ?? 'GHAZALA'}',
                              style: const TextStyle(fontSize: 11, color: Color(0xFFE7C58C))),
                          ],
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 7),
                        decoration: BoxDecoration(
                          color: const Color(0xAA241B12),
                          borderRadius: BorderRadius.circular(22),
                          border: Border.all(color: const Color(0x88D6AD62)),
                        ),
                        child: Row(mainAxisSize: MainAxisSize.min, children: [
                          ClipOval(
                            child: SvgPicture.asset(
                              'assets/brand/ghazala-icon.svg',
                              width: 27,
                              height: 27,
                              fit: BoxFit.cover,
                              errorBuilder: (_, __, ___) => const Icon(
                                Icons.workspace_premium_rounded,
                                color: Color(0xFFE7C58C),
                                size: 22,
                              ),
                            ),
                          ),
                          const SizedBox(width: 6),
                          const Text('GHAZALA', style: TextStyle(letterSpacing: 1.1, fontWeight: FontWeight.w900, color: Color(0xFFFFE6B4), fontSize: 11)),
                        ]),
                      ),
                    ],
                  ),
                ),
                Container(
                  margin: const EdgeInsets.symmetric(horizontal: 14),
                  padding: const EdgeInsets.all(13),
                  decoration: BoxDecoration(
                    color: const Color(0xAA251B11),
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(color: const Color(0x99D6AD62)),
                    boxShadow: const [BoxShadow(color: Color(0x55000000), blurRadius: 18, offset: Offset(0, 8))],
                  ),
                  child: Row(children: [
                    const Icon(Icons.campaign_rounded, color: Color(0xFFE7C58C), size: 23),
                    const SizedBox(width: 9),
                    Expanded(child: Text(
                      room['announcement']?.toString().isNotEmpty == true
                          ? room['announcement'].toString()
                          : (room['description']?.toString() ?? 'أهلاً بيكم في غرفة غزالة • شاركوا أجمل اللحظات'),
                      maxLines: 2, overflow: TextOverflow.ellipsis,
                      style: const TextStyle(color: Color(0xFFFFF5E7), height: 1.35, fontSize: 12),
                    )),
                  ]),
                ),
                const SizedBox(height: 12),
                Expanded(
                  child: roomId.isEmpty
                      ? const Center(child: Text('معرّف الغرفة غير متاح.', style: TextStyle(color: Colors.white)))
                      : ListView(
                          padding: const EdgeInsets.fromLTRB(14, 0, 14, 18),
                          children: [
                            Row(
                              children: [
                                const Icon(Icons.mic_rounded, color: Color(0xFFE7C58C), size: 18),
                                const SizedBox(width: 7),
                                const Text('المتحدثون والمقاعد', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Color(0xFFFFF5E7))),
                                const Spacer(),
                                Text('$seats مقعد', style: const TextStyle(color: Color(0xFFE7C58C), fontSize: 12)),
                              ],
                            ),
                            const SizedBox(height: 8),
                            RoomSeatBoard(roomId: roomId, seatCapacity: seats),
                            const SizedBox(height: 14),
                            Row(
                              children: [
                                Expanded(
                                  child: OutlinedButton.icon(
                                    onPressed: () => showModalBottomSheet<void>(
                                      context: context,
                                      isScrollControlled: true,
                                      backgroundColor: Colors.transparent,
                                      builder: (sheetContext) => SafeArea(
                                        child: Container(
                                          constraints: BoxConstraints(
                                            maxHeight: MediaQuery.of(sheetContext).size.height * .9,
                                          ),
                                          decoration: const BoxDecoration(
                                            color: Color(0xFF241B12),
                                            borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
                                          ),
                                          child: SingleChildScrollView(
                                            padding: const EdgeInsets.all(16),
                                            child: Column(
                                              crossAxisAlignment: CrossAxisAlignment.stretch,
                                              children: [
                                                Center(
                                                  child: Container(
                                                    width: 42,
                                                    height: 4,
                                                    decoration: BoxDecoration(
                                                      color: Colors.white30,
                                                      borderRadius: BorderRadius.circular(8),
                                                    ),
                                                  ),
                                                ),
                                                const SizedBox(height: 14),
                                                const Text(
                                                  'إعدادات الغرفة',
                                                  style: TextStyle(
                                                    color: Color(0xFFFFE6B4),
                                                    fontSize: 19,
                                                    fontWeight: FontWeight.bold,
                                                  ),
                                                ),
                                                const SizedBox(height: 12),
                                                _glassPanel(child: RoomAudioPanel(roomId: roomId)),
                                                const SizedBox(height: 10),
                                                _glassPanel(child: RoomPkPanel(roomId: roomId)),
                                                const SizedBox(height: 10),
                                                _glassPanel(child: RoomManagementPanel(roomId: roomId)),
                                                const SizedBox(height: 10),
                                                _glassPanel(child: RoomModeratorsPanel(roomId: roomId)),
                                              ],
                                            ),
                                          ),
                                        ),
                                      ),
                                    ),
                                    icon: const Icon(Icons.settings_rounded),
                                    label: const Text('إعدادات الغرفة'),
                                  ),
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: FilledButton.icon(
                                    onPressed: () => showModalBottomSheet<void>(
                                      context: context,
                                      isScrollControlled: true,
                                      backgroundColor: Colors.transparent,
                                      builder: (sheetContext) => SafeArea(
                                        child: Container(
                                          constraints: BoxConstraints(
                                            maxHeight: MediaQuery.of(sheetContext).size.height * .9,
                                          ),
                                          decoration: const BoxDecoration(
                                            color: Color(0xFF241B12),
                                            borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
                                          ),
                                          child: SingleChildScrollView(
                                            padding: const EdgeInsets.all(16),
                                            child: RoomGiftPanel(roomId: roomId),
                                          ),
                                        ),
                                      ),
                                    ),
                                    icon: const Icon(Icons.card_giftcard_rounded),
                                    label: const Text('الهدايا'),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 14),
                            _glassPanel(child: RoomChatPanel(roomId: roomId)),
                          ],
                        ),
                ),
              ],
            ),
          ),
          if (roomId.isNotEmpty)
            Positioned(
              top: 150,
              left: 8,
              right: 8,
              child: RoomGiftCelebrationOverlay(roomId: roomId),
            ),
        ],
      ),
    );
  }

  Widget _glassPanel({required Widget child}) => Container(
    padding: const EdgeInsets.all(12),
    decoration: BoxDecoration(
      color: const Color(0x99271E15),
      borderRadius: BorderRadius.circular(18),
      border: Border.all(color: const Color(0x44E7C58C)),
    ),
    child: child,
  );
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
  final RoomRepository _repository = RoomRepository();
  late final Stream<List<Map<String, dynamic>>> _seatStream;

  @override
  void initState() {
    super.initState();
    _seatStream = _repository.watchRoomSeats(widget.roomId);
  }


  int? _busySeatNo;

  Future<void> _handleSeatTap(int seatNo, Map<String, dynamic>? seat) async {
    if (_busySeatNo != null) return;
    final userId = seat?['user_id']?.toString();
    final currentUserId = _repository.currentUserId;
    if (currentUserId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('سجّل الدخول أولًا للانضمام إلى مقعد.')),
      );
      return;
    }
    if (userId != null && userId != currentUserId) return;
    if (userId == null && seat?['is_locked'] == true) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('هذا المقعد مقفول حاليًا.')),
      );
      return;
    }

    setState(() => _busySeatNo = seatNo);
    try {
      if (userId == currentUserId) {
        await _repository.leaveRoomSeat(widget.roomId);
      } else {
        try {
          await _repository.claimRoomSeatWithPassword(
            widget.roomId,
            seatNo,
            null,
          );
        } catch (error) {
          final message = error.toString();
          if (!message.contains('room_password_incorrect') &&
              !message.contains('private_room_requires_password')) {
            rethrow;
          }
          final passwordController = TextEditingController();
          final password = await showDialog<String>(
            context: context,
            builder: (dialogContext) => AlertDialog(
              title: const Text('كلمة مرور الغرفة'),
              content: TextField(
                controller: passwordController,
                obscureText: true,
                autofocus: true,
                decoration: const InputDecoration(
                  hintText: 'أدخل كلمة المرور',
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(dialogContext),
                  child: const Text('إلغاء'),
                ),
                FilledButton(
                  onPressed: () => Navigator.pop(
                    dialogContext,
                    passwordController.text,
                  ),
                  child: const Text('متابعة'),
                ),
              ],
            ),
          );
          passwordController.dispose();
          if (password == null || password.isEmpty) return;
          await _repository.claimRoomSeatWithPassword(
            widget.roomId,
            seatNo,
            password,
          );
        }
      }
    } catch (error) {
      if (mounted) {
        final message = error.toString();
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              message.contains('seat_occupied_or_locked')
                  ? 'المقعد لم يعد متاحًا.'
                  : 'تعذر تنفيذ طلب المقعد. ${message.split('\n').first}',
            ),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _busySeatNo = null);
    }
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
        final profilesFuture = _repository.fetchSeatProfiles(seats);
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
                    return InkWell(
                      borderRadius: BorderRadius.circular(14),
                      onTap: _busySeatNo == index + 1
                          ? null
                          : () => _handleSeatTap(index + 1, seat),
                      child: Container(
                      padding: const EdgeInsets.all(7),
                      decoration: BoxDecoration(
                        color: const Color(0x99271E15),
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(
                          color: occupied
                              ? const Color(0xFFD6AD62)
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
                                color: Color(0xFFE7C58C),
                              ),
                            ),
                          if (_busySeatNo == index + 1)
                            const SizedBox(
                              width: 12,
                              height: 12,
                              child: CircularProgressIndicator(strokeWidth: 1.5),
                            )
                          else if (occupied && muted)
                            const Icon(Icons.mic_off, size: 13),
                        ],
                      ),
                    ));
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


class RoomGiftPanel extends StatefulWidget {
  final String roomId;

  const RoomGiftPanel({super.key, required this.roomId});

  @override
  State<RoomGiftPanel> createState() => _RoomGiftPanelState();
}

class _RoomGiftPanelState extends State<RoomGiftPanel> {
  final RoomRepository _repository = RoomRepository();
  late Future<List<Map<String, dynamic>>> _catalogFuture;
  bool _sending = false;

  @override
  void initState() {
    super.initState();
    _catalogFuture = _repository.fetchActiveGifts();
  }


  Future<void> _sendGift(Map<String, dynamic> gift) async {
    if (_sending) return;
    final userId = _repository.currentUserId;
    if (userId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('سجّل الدخول لإرسال هدية.')),
      );
      return;
    }

    try {
      final recipients =
          await _repository.fetchRoomGiftRecipients(widget.roomId);
      if (!mounted) return;
      if (recipients.isEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('لا يوجد مستلم متاح داخل الغرفة.')),
        );
        return;
      }
      String? selectedRecipient = recipients.first['id']?.toString();
      var quantity = 1;
      final selection = await showDialog<Map<String, dynamic>>(
        context: context,
        builder: (dialogContext) => StatefulBuilder(
          builder: (context, setDialogState) => AlertDialog(
            title: Text(
              'إرسال ${gift['name_ar']?.toString() ?? 'هدية'}',
            ),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                DropdownButtonFormField<String>(
                  value: selectedRecipient,
                  isExpanded: true,
                  decoration: const InputDecoration(labelText: 'المستلم'),
                  items: recipients.map((recipient) {
                    final id = recipient['id'].toString();
                    return DropdownMenuItem(
                      value: id,
                      child: Text(
                        recipient['display_name']?.toString() ?? 'عضو',
                        overflow: TextOverflow.ellipsis,
                      ),
                    );
                  }).toList(),
                  onChanged: (value) =>
                      setDialogState(() => selectedRecipient = value),
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<int>(
                  value: quantity,
                  decoration: const InputDecoration(labelText: 'الكمية'),
                  items: const [1, 5, 10, 50, 100]
                      .map((value) => DropdownMenuItem(
                            value: value,
                            child: Text(value.toString()),
                          ))
                      .toList(),
                  onChanged: (value) {
                    if (value != null) {
                      setDialogState(() => quantity = value);
                    }
                  },
                ),
              ],
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(dialogContext),
                child: const Text('إلغاء'),
              ),
              FilledButton(
                onPressed: selectedRecipient == null
                    ? null
                    : () => Navigator.pop(dialogContext, {
                          'recipient_id': selectedRecipient,
                          'quantity': quantity,
                        }),
                child: const Text('إرسال الهدية'),
              ),
            ],
          ),
        ),
      );
      if (selection == null || !mounted) return;

      setState(() => _sending = true);
      final idempotencyKey =
          'room-gift-${DateTime.now().microsecondsSinceEpoch}-${math.Random.secure().nextInt(1 << 32)}';
      await _repository.sendRoomGift(
        roomId: widget.roomId,
        recipientId: selection['recipient_id'] as String,
        giftId: gift['id'].toString(),
        quantity: selection['quantity'] as int,
        idempotencyKey: idempotencyKey,
      );
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('تم إرسال الهدية بنجاح.')),
        );
      }
    } catch (error) {
      if (mounted) {
        final detail = error.toString();
        final message = detail.contains('insufficient_coin_balance')
            ? 'رصيد الكوينز غير كافٍ.'
            : detail.contains('recipient_not_in_live_room')
                ? 'المستلم لم يعد داخل الغرفة.'
                : detail.contains('gift_blocked_by_user_relationship')
                    ? 'لا يمكن إرسال هدية بسبب إعدادات الحظر بين الحسابين.'
                    : 'تعذر إرسال الهدية. ${detail.split('\n').first}';
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(message)),
        );
      }
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0x99271E15),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'الهدايا',
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 10),
          FutureBuilder<List<Map<String, dynamic>>>(
            future: _catalogFuture,
            builder: (context, snapshot) {
              if (snapshot.hasError) {
                return const Text('تعذر تحميل قائمة الهدايا.');
              }
              if (!snapshot.hasData) {
                return const Center(child: CircularProgressIndicator());
              }
              final gifts = snapshot.data!;
              if (gifts.isEmpty) {
                return const Text(
                  'لا توجد هدايا متاحة حاليًا.',
                  style: TextStyle(color: Colors.white60),
                );
              }
              return Wrap(
                spacing: 8,
                runSpacing: 8,
                children: gifts.map((gift) {
                  final name = gift['name_ar']?.toString().isNotEmpty == true
                      ? gift['name_ar'].toString()
                      : gift['name_en']?.toString() ?? 'هدية';
                  final price = gift['coin_price'] as num? ?? 0;
                  return InkWell(
                    onTap: _sending ? null : () => _sendGift(gift),
                    borderRadius: BorderRadius.circular(12),
                    child: Container(
                    width: 112,
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: const Color(0xAA3A2B1D),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Column(
                      children: [
                        (gift['image_url']?.toString().isNotEmpty == true ||
                                gift['icon_url']?.toString().isNotEmpty == true)
                            ? Image.network(
                                (gift['image_url'] ?? gift['icon_url']).toString(),
                                width: 42,
                                height: 42,
                                fit: BoxFit.contain,
                                errorBuilder: (_, __, ___) => const Icon(
                                  Icons.card_giftcard,
                                  color: Color(0xFFF1D9A7),
                                  size: 30,
                                ),
                              )
                            : const Icon(
                                Icons.card_giftcard,
                                color: Color(0xFFF1D9A7),
                                size: 30,
                              ),
                        const SizedBox(height: 6),
                        Text(
                          name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(fontWeight: FontWeight.w600),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          '${price.toStringAsFixed(0)} كوينز',
                          style: const TextStyle(
                            color: Colors.amber,
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
                  ),
                  );
                }).toList(),
              );
            },
          ),
          const SizedBox(height: 16),
          const Text(
            'آخر الهدايا في الغرفة',
            style: TextStyle(fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 6),
          StreamBuilder<List<Map<String, dynamic>>>(
            stream: _repository.watchRoomGiftEvents(widget.roomId),
            builder: (context, streamSnapshot) {
              if (streamSnapshot.hasError) {
                return const Text(
                  'تعذر تحميل سجل الهدايا.',
                  style: TextStyle(color: Colors.white60),
                );
              }
              if (!streamSnapshot.hasData) {
                return const Center(child: CircularProgressIndicator());
              }
              final events = streamSnapshot.data!;
              if (events.isEmpty) {
                return const Text(
                  'لم يتم إرسال هدايا في هذه الغرفة بعد.',
                  style: TextStyle(color: Colors.white60),
                );
              }
              return FutureBuilder<List<Map<String, dynamic>>>(
                future: _repository.fetchRoomGiftEventDetails(events),
                builder: (context, detailsSnapshot) {
                  if (detailsSnapshot.hasError) {
                    return const Text('تعذر تحميل تفاصيل الهدايا.');
                  }
                  if (!detailsSnapshot.hasData) {
                    return const LinearProgressIndicator();
                  }
                  return Column(
                    children: detailsSnapshot.data!.map((event) {
                      final sender =
                          (event['sender'] as Map)['display_name']?.toString() ??
                              'عضو';
                      final recipient =
                          (event['recipient'] as Map)['display_name']?.toString() ??
                              'المضيف';
                      final gift = event['gift'] as Map;
                      final giftName =
                          gift['name_ar']?.toString().isNotEmpty == true
                              ? gift['name_ar'].toString()
                              : gift['name_en']?.toString() ?? 'هدية';
                      final quantity = (event['quantity'] as num?)?.toInt() ?? 1;
                      final total = (event['total_coins'] as num?)?.toInt() ?? 0;
                      return ListTile(
                        dense: true,
                        contentPadding: EdgeInsets.zero,
                        leading: const CircleAvatar(
                          radius: 17,
                          child: Icon(Icons.card_giftcard, size: 17),
                        ),
                        title: Text(
                          '$sender أرسل $giftName إلى $recipient',
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                        subtitle: Text(
                          'العدد: $quantity • $total كوينز',
                          style: const TextStyle(color: Colors.white60),
                        ),
                      );
                    }).toList(),
                  );
                },
              );
            },
          ),
        ],
      ),
    );
  }
}



class RoomPkPanel extends StatefulWidget {
  final String roomId;
  const RoomPkPanel({super.key, required this.roomId});
  @override
  State<RoomPkPanel> createState() => _RoomPkPanelState();
}

class _RoomPkPanelState extends State<RoomPkPanel> {
  final RoomRepository _repository = RoomRepository();
  late final Stream<List<Map<String, dynamic>>> _battleStream;
  late final Future<Map<String, dynamic>> _managementFuture;
  late final Future<List<Map<String, dynamic>>> _candidatesFuture;
  Timer? _clock;
  DateTime _now = DateTime.now();
  bool _starting = false;
  bool _finalizing = false;
  final Map<String, Future<Map<String, Map<String, dynamic>>>> _profileFutures = {};

  @override
  void initState() {
    super.initState();
    _battleStream = _repository.watchRoomPkBattles(widget.roomId);
    _managementFuture = _repository.fetchRoomManagementContext(widget.roomId);
    _candidatesFuture = _repository.fetchRoomPkCandidates(widget.roomId);
    _clock = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) setState(() => _now = DateTime.now());
    });
  }

  @override
  void dispose() { _clock?.cancel(); super.dispose(); }

  Future<void> _startBattle(List<Map<String, dynamic>> candidates) async {
    if (_starting || candidates.isEmpty) return;
    final selected = await showDialog<String>(
      context: context,
      builder: (dialogContext) => SimpleDialog(
        title: const Text('اختيار المنافس'),
        children: candidates.map((candidate) => SimpleDialogOption(
          onPressed: () => Navigator.pop(dialogContext, candidate['user_id']?.toString()),
          child: Text('${candidate['display_name'] ?? 'عضو'} · مقعد ${candidate['seat_no']}'),
        )).toList(),
      ),
    );
    if (selected == null || !mounted) return;
    setState(() => _starting = true);
    try {
      await _repository.createPkBattle(roomId: widget.roomId, hostB: selected);
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('بدأت جولة PK لمدة 5 دقائق.')));
    } catch (error) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('تعذر بدء PK: ${error.toString().split('\n').first}')));
    } finally { if (mounted) setState(() => _starting = false); }
  }

  Future<void> _finalize(String battleId) async {
    if (_finalizing) return;
    setState(() => _finalizing = true);
    try {
      await _repository.finalizePkBattle(battleId);
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('تم إرسال طلب حسم الجولة.')));
    } catch (error) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('الحسم التلقائي قائم؛ تعذر الحسم اليدوي: ${error.toString().split('\n').first}')));
    } finally { if (mounted) setState(() => _finalizing = false); }
  }

  String _remaining(dynamic endsAt) {
    final end = DateTime.tryParse(endsAt?.toString() ?? '')?.toLocal();
    if (end == null) return '—';
    final seconds = end.difference(_now).inSeconds;
    if (seconds <= 0) return 'انتهى الوقت · بانتظار الحسم';
    return '${(seconds ~/ 60).toString().padLeft(2, '0')}:${(seconds % 60).toString().padLeft(2, '0')}';
  }

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      const Text('منافسات PK', style: TextStyle(fontSize: 19, fontWeight: FontWeight.bold)),
      const SizedBox(height: 10),
      StreamBuilder<List<Map<String, dynamic>>>(
        stream: _battleStream,
        builder: (context, snapshot) {
          if (snapshot.hasError) return const Text('تعذر تحميل منافسات PK حاليًا.');
          final battles = [...?snapshot.data]..sort((a, b) =>
            (DateTime.tryParse(b['starts_at']?.toString() ?? '') ?? DateTime(1970))
              .compareTo(DateTime.tryParse(a['starts_at']?.toString() ?? '') ?? DateTime(1970)));
          Map<String, dynamic>? latest;
          for (final battle in battles) {
            if (battle['status'] == 'live') { latest = battle; break; }
          }
          latest ??= battles.isEmpty ? null : battles.first;
          if (latest == null) {
            return FutureBuilder<Map<String, dynamic>>(
              future: _managementFuture,
              builder: (context, management) => FutureBuilder<List<Map<String, dynamic>>>(
                future: _candidatesFuture,
                builder: (context, candidates) {
                  final isOwner = management.data?['is_owner'] == true;
                  return Card(
                    color: const Color(0x99271E15),
                    child: Padding(
                      padding: const EdgeInsets.all(14),
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        const Text('لا توجد جولة PK نشطة حاليًا.', style: TextStyle(color: Colors.white70)),
                        if (isOwner) ...[
                          const SizedBox(height: 10),
                          SizedBox(width: double.infinity, child: FilledButton.icon(
                            onPressed: _starting || !candidates.hasData || candidates.data!.isEmpty
                              ? null : () => _startBattle(candidates.data!),
                            icon: _starting
                              ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2))
                              : const Icon(Icons.sports_kabaddi),
                            label: const Text('بدء PK · 5 دقائق'),
                          )),
                          if (candidates.hasData && candidates.data!.isEmpty)
                            const Text('يجب وجود منافس على مقعد مفتوح.', style: TextStyle(color: Colors.white54, fontSize: 12)),
                        ],
                      ]),
                    ),
                  );
                },
              ),
            );
          }
          final battle = latest;
          final profileFuture = _profileFutures.putIfAbsent(
            battle['id'].toString(),
            () => _repository.fetchSeatProfiles([
              {'user_id': battle['host_a']}, {'user_id': battle['host_b']},
            ]),
          );
          return FutureBuilder<Map<String, Map<String, dynamic>>>(
            future: profileFuture,
            builder: (context, profiles) {
              final hostA = profiles.data?[battle['host_a']?.toString()] ?? {};
              final hostB = profiles.data?[battle['host_b']?.toString()] ?? {};
              final supportA = (battle['support_a'] as num?)?.toInt() ?? 0;
              final supportB = (battle['support_b'] as num?)?.toInt() ?? 0;
              final supportTotal = supportA + supportB;
              final supportRatio = supportTotal == 0 ? 0.5 : supportA / supportTotal;
              final isLive = battle['status'] == 'live';
              final winner = battle['winner_id']?.toString();
              final uid = _repository.currentUserId;
              final canFinalize = isLive && (uid == battle['host_a']?.toString() || uid == battle['host_b']?.toString());
              final remaining = _remaining(battle['ends_at']);
              return Card(
                color: const Color(0x99271E15),
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Column(children: [
                    Row(children: [
                      Expanded(child: _pkHost(hostA['display_name']?.toString() ?? 'المضيف الأول', supportA)),
                      const Padding(padding: EdgeInsets.symmetric(horizontal: 10),
                        child: Text('VS', style: TextStyle(color: Color(0xFFE7C58C), fontWeight: FontWeight.bold))),
                      Expanded(child: _pkHost(hostB['display_name']?.toString() ?? 'المضيف الثاني', supportB)),
                    ]),
                    const SizedBox(height: 13),
                    TweenAnimationBuilder<double>(
                      tween: Tween(begin: .5, end: supportRatio),
                      duration: const Duration(milliseconds: 700),
                      curve: Curves.easeOutCubic,
                      builder: (context, ratio, _) => ClipRRect(
                        borderRadius: BorderRadius.circular(20),
                        child: SizedBox(
                          height: 12,
                          child: Stack(
                            children: [
                              Positioned.fill(
                                child: Container(
                                  decoration: const BoxDecoration(
                                    gradient: LinearGradient(
                                      colors: [Color(0xFF4B286D), Color(0xFF9A5CC8)],
                                    ),
                                  ),
                                ),
                              ),
                              Align(
                                alignment: Alignment.centerLeft,
                                child: FractionallySizedBox(
                                  widthFactor: ratio.clamp(.02, .98).toDouble(),
                                  child: Container(
                                    decoration: const BoxDecoration(
                                      gradient: LinearGradient(
                                        colors: [Color(0xFFFFE5A6), Color(0xFFC18432)],
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    Text(isLive ? 'متبقي $remaining'
                      : winner == null ? 'انتهت الجولة بالتعادل'
                      : winner == battle['host_a']?.toString()
                        ? 'الفائز: ${hostA['display_name'] ?? 'المضيف الأول'}'
                        : 'الفائز: ${hostB['display_name'] ?? 'المضيف الثاني'}',
                      style: const TextStyle(color: Color(0xFFE7C58C))),
                    if (canFinalize && remaining.startsWith('انتهى'))
                      TextButton(onPressed: _finalizing ? null : () => _finalize(battle['id'].toString()),
                        child: Text(_finalizing ? 'جارٍ الحسم...' : 'حسم الجولة')),
                    if (!isLive && winner != null)
                      const Text('جائزة الفوز: إطار ولقب لمدة شهر.', style: TextStyle(color: Colors.white60, fontSize: 12)),
                    if (!isLive)
                      FutureBuilder<Map<String, dynamic>>(
                        future: _managementFuture,
                        builder: (context, management) {
                          if (management.data?['is_owner'] != true) return const SizedBox.shrink();
                          return FutureBuilder<List<Map<String, dynamic>>>(
                            future: _candidatesFuture,
                            builder: (context, candidates) => Padding(
                              padding: const EdgeInsets.only(top: 8),
                              child: OutlinedButton.icon(
                                onPressed: _starting || !candidates.hasData || candidates.data!.isEmpty
                                  ? null : () => _startBattle(candidates.data!),
                                icon: const Icon(Icons.sports_kabaddi),
                                label: Text(_starting ? 'جارٍ البدء...' : 'بدء جولة جديدة'),
                              ),
                            ),
                          );
                        },
                      ),
                  ]),
                ),
              );
            },
          );
        },
      ),
    ],
  );

  Widget _pkHost(String name, int support) => Column(children: [
    Text(name, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.bold)),
    const SizedBox(height: 5),
    Text('$support', style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: Color(0xFFE7C58C))),
    const Text('دعم بالكوينز', style: TextStyle(fontSize: 10, color: Colors.white54)),
  ]);
}

class RoomChatPanel extends StatefulWidget {
  final String roomId;

  const RoomChatPanel({super.key, required this.roomId});

  @override
  State<RoomChatPanel> createState() => _RoomChatPanelState();
}

class _RoomChatPanelState extends State<RoomChatPanel> {
  final RoomRepository _repository = RoomRepository();
  final TextEditingController _messageController = TextEditingController();
  late final Stream<List<Map<String, dynamic>>> _messageStream;
  bool _sending = false;

  @override
  void initState() {
    super.initState();
    _messageStream = _repository.watchRoomMessages(widget.roomId);
  }

  @override
  void dispose() {
    _messageController.dispose();
    super.dispose();
  }

  Future<void> _sendMessage() async {
    final body = _messageController.text.trim();
    if (body.isEmpty || _sending) return;
    if (_repository.currentUserId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('سجّل الدخول لإرسال رسالة.')),
      );
      return;
    }

    setState(() => _sending = true);
    try {
      await _repository.sendRoomMessage(widget.roomId, body);
      _messageController.clear();
    } catch (error) {
      if (mounted) {
        final detail = error.toString();
        final message = detail.contains('room_chat_muted')
            ? 'تم منعك من الكتابة في هذه الغرفة.'
            : detail.contains('room_membership_required')
                ? 'يجب أن تكون مشاركًا في الغرفة لإرسال رسالة.'
                : 'تعذر إرسال الرسالة. ${detail.split('\n').first}';
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(message)),
        );
      }
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  String _timeLabel(dynamic value) {
    final parsed = DateTime.tryParse(value?.toString() ?? '');
    if (parsed == null) return '';
    final local = parsed.toLocal();
    final hour = local.hour.toString().padLeft(2, '0');
    final minute = local.minute.toString().padLeft(2, '0');
    return '$hour:$minute';
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          constraints: const BoxConstraints(maxHeight: 300),
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            color: const Color(0x99271E15),
            borderRadius: BorderRadius.circular(16),
          ),
          child: StreamBuilder<List<Map<String, dynamic>>>(
            stream: _messageStream,
            builder: (context, snapshot) {
              if (snapshot.hasError) {
                return const Text(
                  'تعذر تحميل رسائل الغرفة.',
                  style: TextStyle(color: Colors.white70),
                );
              }
              if (!snapshot.hasData) {
                return const Center(
                  child: Padding(
                    padding: EdgeInsets.all(14),
                    child: CircularProgressIndicator(),
                  ),
                );
              }
              final messages = snapshot.data!
                  .where((message) => message['deleted_at'] == null)
                  .toList()
                ..sort((a, b) => DateTime.tryParse(
                      a['created_at']?.toString() ?? '',
                    )?.compareTo(
                      DateTime.tryParse(
                            b['created_at']?.toString() ?? '',
                          ) ??
                          DateTime.fromMillisecondsSinceEpoch(0),
                    ) ??
                    0);
              if (messages.isEmpty) {
                return const Center(
                  child: Text(
                    'لا توجد رسائل بعد. ابدأ المحادثة.',
                    style: TextStyle(color: Colors.white60),
                  ),
                );
              }
              final visible = messages.length > 40
                  ? messages.sublist(messages.length - 40)
                  : messages;
              return ListView.builder(
                shrinkWrap: true,
                reverse: true,
                itemCount: visible.length,
                itemBuilder: (context, index) {
                  final message = visible[visible.length - 1 - index];
                  final senderId = message['sender_id']?.toString() ?? '';
                  final mine = senderId.isNotEmpty &&
                      senderId == _repository.currentUserId;
                  final body = message['body']?.toString() ?? '';
                  return Padding(
                    padding: const EdgeInsets.symmetric(vertical: 5),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: mine
                                ? CrossAxisAlignment.end
                                : CrossAxisAlignment.start,
                            children: [
                              Text(
                                mine ? 'أنت' : 'عضو',
                                style: const TextStyle(
                                  color: Color(0xFFF1D9A7),
                                  fontSize: 10,
                                ),
                              ),
                              Container(
                                margin: const EdgeInsets.only(top: 3),
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 11,
                                  vertical: 8,
                                ),
                                decoration: BoxDecoration(
                                  color: mine
                                      ? const Color(0xFF705536)
                                      : const Color(0x99271E15),
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: Text(body),
                              ),
                              Text(
                                _timeLabel(message['created_at']),
                                style: const TextStyle(
                                  color: Colors.white38,
                                  fontSize: 9,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  );
                },
              );
            },
          ),
        ),
        const SizedBox(height: 9),
        Row(
          children: [
            Expanded(
              child: TextField(
                controller: _messageController,
                minLines: 1,
                maxLines: 3,
                maxLength: 1000,
                textInputAction: TextInputAction.send,
                onSubmitted: (_) => _sendMessage(),
                decoration: InputDecoration(
                  hintText: 'اكتب رسالة...',
                  counterText: '',
                  filled: true,
                  fillColor: const Color(0x88271E15),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide: BorderSide.none,
                  ),
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 12,
                  ),
                ),
              ),
            ),
            const SizedBox(width: 8),
            IconButton.filled(
              onPressed: _sending ? null : _sendMessage,
              icon: _sending
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.send_rounded),
              tooltip: 'إرسال',
            ),
          ],
        ),
      ],
    );
  }
}


class RoomManagementPanel extends StatefulWidget {
  final String roomId;

  const RoomManagementPanel({super.key, required this.roomId});

  @override
  State<RoomManagementPanel> createState() => _RoomManagementPanelState();
}

class _RoomManagementPanelState extends State<RoomManagementPanel> {
  final RoomRepository _repository = RoomRepository();
  late Future<Map<String, dynamic>> _contextFuture;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    _contextFuture = _repository.fetchRoomManagementContext(widget.roomId);
  }

  void _refresh() {
    setState(() {
      _contextFuture = _repository.fetchRoomManagementContext(widget.roomId);
    });
  }

  void _notice(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }

  Future<void> _run(Future<void> Function() action) async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      await action();
      if (mounted) _refresh();
    } catch (error) {
      _notice('تعذر تنفيذ الإجراء: ${error.toString().split('\n').first}');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }


  Future<void> _changeCapacity(int current, {required bool allowThirty}) async {
    var selected = current;
    final result = await showDialog<int>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('تغيير عدد المقاعد'),
        content: StatefulBuilder(
          builder: (context, setDialogState) => DropdownButtonFormField<int>(
            value: selected,
            items: [2, 4, 6, 10, 20, if (allowThirty) 30]
                .map((value) => DropdownMenuItem(
                      value: value,
                      child: Text('$value مقعد'),
                    ))
                .toList(),
            onChanged: (value) {
              if (value != null) setDialogState(() => selected = value);
            },
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('إلغاء'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, selected),
            child: const Text('حفظ'),
          ),
        ],
      ),
    );
    if (result == null || result == current) return;
    await _run(() async {
      await _repository.setRoomSeatCapacity(widget.roomId, result);
      _notice('تم تحديث سعة الغرفة إلى $result مقعد.');
    });
  }

  Future<void> _changePassword() async {
    final controller = TextEditingController();
    final result = await showDialog<String?>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('كلمة مرور الغرفة'),
        content: TextField(
          controller: controller,
          obscureText: true,
          maxLength: 64,
          decoration: const InputDecoration(
            hintText: '4 إلى 64 حرفًا، أو اتركها فارغة لإزالة القفل',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('إلغاء'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, controller.text),
            child: const Text('حفظ'),
          ),
        ],
      ),
    );
    controller.dispose();
    if (result == null) return;
    await _run(() async {
      await _repository.setRoomPassword(
        widget.roomId,
        result.trim().isEmpty ? null : result,
      );
      _notice(result.trim().isEmpty
          ? 'تمت إزالة كلمة مرور الغرفة.'
          : 'تم تحديث كلمة مرور الغرفة.');
    });
  }

  Future<void> _clearChat() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('مسح دردشة الغرفة؟'),
        content: const Text('سيتم إخفاء الرسائل الحالية من الدردشة.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('إلغاء'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('مسح'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    await _run(() async {
      final count = await _repository.clearRoomChat(widget.roomId);
      _notice('تم إخفاء $count رسالة.');
    });
  }

  Future<void> _kickMember() async {
    await _run(() async {
      final currentUserId = _repository.currentUserId;
      final seats = (await _repository.fetchOccupiedRoomSeats(widget.roomId))
          .where((seat) => seat['user_id']?.toString() != currentUserId)
          .toList();
      if (seats.isEmpty) {
        _notice('لا يوجد أعضاء على المقاعد حاليًا.');
        return;
      }
      final target = await showDialog<Map<String, dynamic>>(
        context: context,
        builder: (dialogContext) => AlertDialog(
          title: const Text('إخراج عضو من الغرفة'),
          content: SizedBox(
            width: double.maxFinite,
            child: ListView(
              shrinkWrap: true,
              children: seats.map((seat) {
                final userId = seat['user_id'].toString();
                return ListTile(
                  title: Text('المقعد ${seat['seat_no']}'),
                  subtitle: Text('عضو ${userId.substring(0, userId.length < 6 ? userId.length : 6)}'),
                  onTap: () => Navigator.pop(dialogContext, seat),
                );
              }).toList(),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text('إلغاء'),
            ),
          ],
        ),
      );
      if (target == null) return;
      await _repository.kickRoomMember(
        widget.roomId,
        target['user_id'].toString(),
      );
      _notice('تم إخراج العضو من الغرفة.');
    });
  }

  Future<void> _controlSeat() async {
    await _run(() async {
      final allSeats = await _repository.fetchRoomSeatStates(widget.roomId);
      if (allSeats.isEmpty) throw StateError('room_seats_not_found');
      var selectedSeat = (allSeats.first['seat_no'] as num).toInt();
      var muted = allSeats.first['is_muted'] == true;
      var locked = allSeats.first['is_locked'] == true;
      final result = await showDialog<Map<String, dynamic>>(
        context: context,
        builder: (dialogContext) => StatefulBuilder(
          builder: (context, setDialogState) => AlertDialog(
            title: const Text('إدارة المقاعد'),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                DropdownButtonFormField<int>(
                  value: selectedSeat,
                  items: allSeats.map((seat) {
                    final number = (seat['seat_no'] as num).toInt();
                    final occupied = seat['user_id'] != null;
                    return DropdownMenuItem(
                      value: number,
                      child: Text('المقعد $number${occupied ? ' (مشغول)' : ''}'),
                    );
                  }).toList(),
                  onChanged: (value) {
                    if (value == null) return;
                    final seat = allSeats.firstWhere(
                      (item) => (item['seat_no'] as num).toInt() == value,
                    );
                    setDialogState(() {
                      selectedSeat = value;
                      muted = seat['is_muted'] == true;
                      locked = seat['is_locked'] == true;
                    });
                  },
                ),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('كتم المقعد'),
                  value: muted,
                  onChanged: (value) => setDialogState(() => muted = value),
                ),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('قفل المقعد'),
                  value: locked,
                  onChanged: (value) => setDialogState(() => locked = value),
                ),
              ],
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(dialogContext),
                child: const Text('إلغاء'),
              ),
              FilledButton(
                onPressed: () => Navigator.pop(dialogContext, {
                  'seat_no': selectedSeat,
                  'muted': muted,
                  'locked': locked,
                }),
                child: const Text('حفظ'),
              ),
            ],
          ),
        ),
      );
      if (result == null) return;
      await _repository.setRoomSeatControls(
        widget.roomId,
        result['seat_no'] as int,
        muted: result['muted'] as bool,
        locked: result['locked'] as bool,
      );
      _notice('تم تحديث إعدادات المقعد.');
    });
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<Map<String, dynamic>>(
      future: _contextFuture,
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return const Text(
            'تعذر تحميل صلاحيات إدارة الغرفة.',
            style: TextStyle(color: Colors.white60),
          );
        }
        if (!snapshot.hasData) {
          return const Center(child: CircularProgressIndicator());
        }
        final data = snapshot.data!;
        final isOwner = data['is_owner'] == true;
        final canKick = data['can_kick_users'] == true;
        final canLock = data['can_lock_room'] == true;
        final canClear = data['can_clear_chat'] == true;
        if (!isOwner && !canKick && !canLock && !canClear) {
          return const SizedBox.shrink();
        }
        return Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: const Color(0x99271E15),
            borderRadius: BorderRadius.circular(16),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'أدوات المضيف والمشرف',
                style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 10),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  if (isOwner)
                    _actionButton('إدارة المقاعد', Icons.event_seat, _controlSeat),
                  if (isOwner)
                    _actionButton(
                      'سعة الغرفة',
                      Icons.grid_view,
                      () => _changeCapacity(
                        data['max_seats'] as int,
                        allowThirty: data['is_super_admin'] == true,
                      ),
                    ),
                  if (canLock)
                    _actionButton('كلمة المرور', Icons.lock, _changePassword),
                  if (canClear)
                    _actionButton('مسح الدردشة', Icons.cleaning_services, _clearChat),
                  if (canKick)
                    _actionButton('إخراج عضو', Icons.person_remove, _kickMember),
                ],
              ),
              if (isOwner)
                const Padding(
                  padding: EdgeInsets.only(top: 8),
                  child: Text(
                    'إدارة المقاعد وتغيير السعة للمضيف فقط. المشرف تظهر له الأدوات حسب صلاحياته المحددة.',
                    style: TextStyle(color: Colors.white54, fontSize: 11),
                  ),
                ),
              if (_busy)
                const Padding(
                  padding: EdgeInsets.only(top: 8),
                  child: LinearProgressIndicator(),
                ),
            ],
          ),
        );
      },
    );
  }

  Widget _actionButton(String label, IconData icon, VoidCallback action) {
    return OutlinedButton.icon(
      onPressed: _busy ? null : action,
      icon: Icon(icon, size: 17),
      label: Text(label),
    );
  }
}


class RoomModeratorsPanel extends StatefulWidget {
  final String roomId;

  const RoomModeratorsPanel({super.key, required this.roomId});

  @override
  State<RoomModeratorsPanel> createState() => _RoomModeratorsPanelState();
}

class _RoomModeratorsPanelState extends State<RoomModeratorsPanel> {
  final RoomRepository _repository = RoomRepository();
  late Future<Map<String, dynamic>> _accessFuture;
  late Future<List<Map<String, dynamic>>> _moderatorsFuture;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  void _load() {
    _accessFuture = _repository.fetchRoomManagementContext(widget.roomId);
    _moderatorsFuture = _repository.fetchRoomModerators(widget.roomId);
  }

  void _refresh() {
    if (!mounted) return;
    setState(_load);
  }

  void _notice(String value) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(value)));
  }

  Future<Map<String, bool>?> _permissionsDialog({
    Map<String, dynamic>? initial,
  }) async {
    var canKick = initial?['can_kick_users'] == true;
    var canLock = initial?['can_lock_room'] == true;
    var canClear = initial?['can_clear_chat'] == true;
    return showDialog<Map<String, bool>>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: Text(initial == null ? 'صلاحيات المشرف' : 'تعديل صلاحيات المشرف'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('إخراج الأعضاء'),
                value: canKick,
                onChanged: (value) => setDialogState(() => canKick = value),
              ),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('تغيير كلمة مرور الغرفة'),
                value: canLock,
                onChanged: (value) => setDialogState(() => canLock = value),
              ),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('مسح الدردشة'),
                value: canClear,
                onChanged: (value) => setDialogState(() => canClear = value),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text('إلغاء'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(dialogContext, {
                'can_kick_users': canKick,
                'can_lock_room': canLock,
                'can_clear_chat': canClear,
              }),
              child: const Text('حفظ'),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _appoint() async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      final candidates =
          await _repository.fetchRoomModeratorCandidates(widget.roomId);
      if (!mounted) return;
      if (candidates.isEmpty) {
        _notice('لا يوجد أعضاء على المقاعد متاحون للتعيين كمشرف.');
        return;
      }
      final selected = await showDialog<Map<String, dynamic>>(
        context: context,
        builder: (dialogContext) {
          String? selectedId = candidates.first['user_id']?.toString();
          return StatefulBuilder(
            builder: (context, setDialogState) => AlertDialog(
              title: const Text('تعيين مشرف جديد'),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  DropdownButtonFormField<String>(
                    value: selectedId,
                    isExpanded: true,
                    items: candidates.map((candidate) {
                      final id = candidate['user_id'].toString();
                      return DropdownMenuItem(
                        value: id,
                        child: Text(
                          candidate['display_name']?.toString() ?? 'عضو',
                          overflow: TextOverflow.ellipsis,
                        ),
                      );
                    }).toList(),
                    onChanged: (value) =>
                        setDialogState(() => selectedId = value),
                  ),
                  const SizedBox(height: 12),
                  const Text(
                    'سيتم تعيينه بعد حفظ الصلاحيات. يجب أن يكون العضو موجودًا داخل الغرفة.',
                    style: TextStyle(color: Colors.white60, fontSize: 12),
                  ),
                ],
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(dialogContext),
                  child: const Text('إلغاء'),
                ),
                FilledButton(
                  onPressed: selectedId == null
                      ? null
                      : () => Navigator.pop(
                            dialogContext,
                            candidates.firstWhere(
                              (item) => item['user_id'].toString() == selectedId,
                            ),
                          ),
                  child: const Text('التالي'),
                ),
              ],
            ),
          );
        },
      );
      if (selected == null || !mounted) return;
      final permissions = await _permissionsDialog();
      if (permissions == null) return;
      await _repository.assignRoomModerator(
        widget.roomId,
        selected['user_id'].toString(),
        canMuteChat: false,
        canKickUsers: permissions['can_kick_users']!,
        canLockRoom: permissions['can_lock_room']!,
        canChangeBackground: false,
        canClearChat: permissions['can_clear_chat']!,
      );
      _notice('تم تعيين المشرف وتحديث صلاحياته.');
      _refresh();
    } catch (error) {
      _notice('تعذر تعيين المشرف: ${error.toString().split('\n').first}');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _edit(Map<String, dynamic> moderator) async {
    if (_busy) return;
    final permissions = await _permissionsDialog(initial: moderator);
    if (permissions == null) return;
    setState(() => _busy = true);
    try {
      await _repository.assignRoomModerator(
        widget.roomId,
        moderator['user_id'].toString(),
        canMuteChat: moderator['can_mute_chat'] == true,
        canKickUsers: permissions['can_kick_users']!,
        canLockRoom: permissions['can_lock_room']!,
        canChangeBackground: moderator['can_change_background'] == true,
        canClearChat: permissions['can_clear_chat']!,
      );
      _notice('تم تحديث صلاحيات المشرف.');
      _refresh();
    } catch (error) {
      _notice('تعذر تحديث الصلاحيات: ${error.toString().split('\n').first}');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _remove(Map<String, dynamic> moderator) async {
    if (_busy) return;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('إزالة المشرف؟'),
        content: const Text('سيتم إلغاء صلاحياته كمشرف في هذه الغرفة.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('إلغاء'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('إزالة'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    setState(() => _busy = true);
    try {
      await _repository.removeRoomModerator(
        widget.roomId,
        moderator['user_id'].toString(),
      );
      _notice('تمت إزالة المشرف.');
      _refresh();
    } catch (error) {
      _notice('تعذر إزالة المشرف: ${error.toString().split('\n').first}');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<Map<String, dynamic>>(
      future: _accessFuture,
      builder: (context, accessSnapshot) {
        if (accessSnapshot.hasError || !accessSnapshot.hasData) {
          return const SizedBox.shrink();
        }
        if (accessSnapshot.data!['is_owner'] != true) {
          return const SizedBox.shrink();
        }
        return Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: const Color(0x99271E15),
            borderRadius: BorderRadius.circular(16),
          ),
          child: FutureBuilder<List<Map<String, dynamic>>>(
            future: _moderatorsFuture,
            builder: (context, snapshot) {
              if (snapshot.hasError) {
                return const Text('تعذر تحميل قائمة المشرفين.');
              }
              if (!snapshot.hasData) {
                return const Center(child: CircularProgressIndicator());
              }
              final moderators = snapshot.data!;
              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Expanded(
                        child: Text(
                          'إدارة المشرفين',
                          style: TextStyle(
                            fontSize: 17,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                      Text('${moderators.length}/10'),
                    ],
                  ),
                  const SizedBox(height: 8),
                  if (moderators.isEmpty)
                    const Text(
                      'لم يتم تعيين مشرفين لهذه الغرفة بعد.',
                      style: TextStyle(color: Colors.white60),
                    ),
                  ...moderators.map((moderator) {
                    final avatar = moderator['avatar_url']?.toString() ?? '';
                    return ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: CircleAvatar(
                        backgroundImage: avatar.isEmpty ? null : NetworkImage(avatar),
                        child: avatar.isEmpty
                            ? const Icon(Icons.shield_outlined)
                            : null,
                      ),
                      title: Text(moderator['display_name']?.toString() ?? 'مشرف'),
                      subtitle: Text([
                        if (moderator['can_kick_users'] == true) 'إخراج',
                        if (moderator['can_lock_room'] == true) 'كلمة المرور',
                        if (moderator['can_clear_chat'] == true) 'مسح الدردشة',
                      ].join(' • ').isEmpty
                          ? 'بدون صلاحيات إدارية'
                          : [
                              if (moderator['can_kick_users'] == true) 'إخراج',
                              if (moderator['can_lock_room'] == true) 'كلمة المرور',
                              if (moderator['can_clear_chat'] == true) 'مسح الدردشة',
                            ].join(' • ')),
                      trailing: PopupMenuButton<String>(
                        enabled: !_busy,
                        onSelected: (value) {
                          if (value == 'edit') _edit(moderator);
                          if (value == 'remove') _remove(moderator);
                        },
                        itemBuilder: (context) => const [
                          PopupMenuItem(value: 'edit', child: Text('تعديل الصلاحيات')),
                          PopupMenuItem(value: 'remove', child: Text('إزالة المشرف')),
                        ],
                      ),
                    );
                  }),
                  if (moderators.length < 10)
                    OutlinedButton.icon(
                      onPressed: _busy ? null : _appoint,
                      icon: const Icon(Icons.person_add_alt_1),
                      label: const Text('تعيين مشرف من أعضاء الغرفة'),
                    ),
                  if (_busy) const LinearProgressIndicator(),
                ],
              );
            },
          ),
        );
      },
    );
  }
}


class RoomGiftCelebrationOverlay extends StatefulWidget {
  const RoomGiftCelebrationOverlay({super.key, required this.roomId});

  final String roomId;

  @override
  State<RoomGiftCelebrationOverlay> createState() =>
      _RoomGiftCelebrationOverlayState();
}

class _RoomGiftCelebrationOverlayState
    extends State<RoomGiftCelebrationOverlay> {
  final RoomRepository _repository = RoomRepository();
  StreamSubscription<List<Map<String, dynamic>>>? _subscription;
  Timer? _hideTimer;
  String? _lastEventId;
  bool _receivedInitialSnapshot = false;
  Map<String, dynamic>? _activeEvent;

  @override
  void initState() {
    super.initState();
    _subscription = _repository.watchRoomGiftEvents(widget.roomId).listen(
      _handleGiftEvents,
      onError: (_) {},
    );
  }

  Future<void> _handleGiftEvents(List<Map<String, dynamic>> events) async {
    final sorted = [...events]
      ..sort((a, b) => DateTime.tryParse(b['created_at']?.toString() ?? '') 
          ?.compareTo(DateTime.tryParse(a['created_at']?.toString() ?? '') ?? DateTime(1970)) ?? 0);
    if (!_receivedInitialSnapshot) {
      _receivedInitialSnapshot = true;
      if (sorted.isNotEmpty) _lastEventId = sorted.first['id']?.toString();
      return;
    }
    if (sorted.isEmpty) return;
    final newest = sorted.first;
    final eventId = newest['id']?.toString();
    if (eventId == null || eventId == _lastEventId) return;
    _lastEventId = eventId;

    try {
      final details = await _repository.fetchRoomGiftEventDetails([newest]);
      if (!mounted || details.isEmpty) return;
      _hideTimer?.cancel();
      setState(() => _activeEvent = details.first);
      _hideTimer = Timer(const Duration(seconds: 6), () {
        if (mounted) setState(() => _activeEvent = null);
      });
    } catch (_) {
      // A failed celebration lookup must not interrupt the room experience.
    }
  }

  @override
  void dispose() {
    _hideTimer?.cancel();
    _subscription?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final event = _activeEvent;
    if (event == null) return const SizedBox.shrink();
    final sender = event['sender'] as Map? ?? const {};
    final recipient = event['recipient'] as Map? ?? const {};
    final gift = event['gift'] as Map? ?? const {};
    final giftName = gift['name_ar']?.toString().isNotEmpty == true
        ? gift['name_ar'].toString()
        : gift['name_en']?.toString() ?? 'هدية';
    final quantity = (event['quantity'] as num?)?.toInt() ?? 1;

    return IgnorePointer(
      child: AnimatedSwitcher(
        duration: const Duration(milliseconds: 420),
        switchInCurve: Curves.easeOutBack,
        switchOutCurve: Curves.easeIn,
        child: GiftCelebrationCard(
          key: ValueKey(event['id'] ?? event['created_at']),
          senderName: sender['display_name']?.toString() ?? 'عضو',
          receiverName: recipient['display_name']?.toString() ?? 'المضيف',
          giftText: quantity > 1 ? '$giftName × $quantity' : giftName,
          animationKey: gift['animation_key']?.toString() ?? '',
          avatarUrl: sender['avatar_url']?.toString() ?? '',
        ),
      ),
    );
  }
}

class GiftCelebrationCard extends StatefulWidget {
  final String senderName;
  final String receiverName;
  final String giftText;
  final String animationKey;
  final String avatarUrl;

  const GiftCelebrationCard({
    super.key,
    required this.senderName,
    required this.receiverName,
    required this.giftText,
    required this.animationKey,
    required this.avatarUrl,
  });

  @override
  State<GiftCelebrationCard> createState() => _GiftCelebrationCardState();
}

class _GiftCelebrationCardState extends State<GiftCelebrationCard>
    with SingleTickerProviderStateMixin {
  late final AnimationController _pulse;

  @override
  void initState() {
    super.initState();
    _pulse = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 820),
      lowerBound: .88,
      upperBound: 1.12,
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    _pulse.dispose();
    super.dispose();
  }

  IconData get _icon {
    final key = widget.animationKey;
    if (key.contains('rose')) return Icons.local_florist_rounded;
    if (key.contains('heart')) return Icons.favorite_rounded;
    if (key.contains('crown')) return Icons.workspace_premium_rounded;
    if (key.contains('diamond')) return Icons.diamond_rounded;
    if (key.contains('car')) return Icons.directions_car_filled_rounded;
    if (key.contains('rocket')) return Icons.rocket_launch_rounded;
    if (key.contains('castle')) return Icons.castle_rounded;
    if (key.contains('lion')) return Icons.pets_rounded;
    if (key.contains('yacht')) return Icons.directions_boat_filled_rounded;
    if (key.contains('galaxy')) return Icons.auto_awesome_rounded;
    if (key.contains('ghazala')) return Icons.stars_rounded;
    return Icons.card_giftcard_rounded;
  }

  List<Color> get _colors {
    final key = widget.animationKey;
    if (key.contains('heart')) return const [Color(0xFF8D244E), Color(0xFFE45D83)];
    if (key.contains('diamond')) return const [Color(0xFF176A83), Color(0xFF72D9E8)];
    if (key.contains('rocket') || key.contains('galaxy')) {
      return const [Color(0xFF38236F), Color(0xFF9A6BE8)];
    }
    if (key.contains('ghazala')) return const [Color(0xFF8C5A19), Color(0xFFFFE2A0)];
    return const [Color(0xFF684323), Color(0xFFD6AD62)];
  }

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: .72, end: 1),
      duration: const Duration(milliseconds: 720),
      curve: Curves.easeOutBack,
      builder: (context, scale, child) => Transform.scale(
        scale: scale,
        child: child,
      ),
      child: Container(
        margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        decoration: BoxDecoration(
          gradient: LinearGradient(colors: _colors),
          borderRadius: BorderRadius.circular(24),
          border: Border.all(color: const Color(0xFFFFE6B4), width: 1.4),
          boxShadow: const [
            BoxShadow(color: Color(0x887A4B22), blurRadius: 22, spreadRadius: 2),
          ],
        ),
        child: Row(
          children: [
            CircleAvatar(
              radius: 19,
              backgroundColor: const Color(0xAA25172B),
              backgroundImage: widget.avatarUrl.isEmpty
                  ? null
                  : NetworkImage(widget.avatarUrl),
              child: widget.avatarUrl.isEmpty
                  ? const Icon(Icons.person_rounded, color: Colors.white, size: 19)
                  : null,
            ),
            const SizedBox(width: 9),
            Container(
              width: 46,
              height: 46,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: Colors.white.withValues(alpha: .16),
                border: Border.all(color: const Color(0xFFFFE6B4), width: 1),
              ),
              child: AnimatedBuilder(
                animation: _pulse,
                builder: (context, child) => Transform.scale(
                  scale: _pulse.value,
                  child: Transform.rotate(
                    angle: (_pulse.value - 1) * 1.8,
                    child: child,
                  ),
                ),
                child: Icon(_icon, color: const Color(0xFFFFF0C8), size: 29),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    '${widget.senderName}  ←  ${widget.receiverName}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w900,
                      fontSize: 12,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    widget.giftText,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: Color(0xFFFFE6B4),
                      fontWeight: FontWeight.w700,
                      fontSize: 12,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 5),
            const Icon(Icons.auto_awesome, color: Color(0xFFFFE6B4), size: 19),
          ],
        ),
      ),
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
          colors: [Color(0xFF8A6847), Color(0xFFD6AD62), Color(0xFFF1D9A7)],
        ),
        borderRadius: BorderRadius.circular(32),
        border: Border.all(color: const Color(0xFFE7C58C), width: 1.5),
      ),
      child: Row(children: [
        CircleAvatar(
          radius: 18,
          backgroundColor: const Color(0xAA3A2B1D),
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
              style: const TextStyle(color: Color(0xFFF1D9A7), fontSize: 11)),
          ],
        )),
        const SizedBox(width: 8),
        if (giftUrl.isEmpty)
          const Icon(Icons.card_giftcard, size: 34, color: Color(0xFFF1D9A7))
        else
          Image.network(giftUrl, width: 34, height: 34, fit: BoxFit.contain,
            errorBuilder: (_, __, ___) => const Icon(Icons.card_giftcard, size: 30, color: Color(0xFFF1D9A7))),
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
          color: Color(0x99271E15),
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
            _grid(context, [
              ('red_envelope', 'ظرف أحمر', Icons.card_giftcard, false),
              ('salute', 'تحية', Icons.celebration, false),
              ('pk', 'PK', Icons.sports_kabaddi, false),
              ('counter', 'عداد', Icons.shield, false),
              ('lottery', 'Lottery', Icons.grid_view, false),
              ('game_center', 'مركز الألعاب', Icons.sports_esports, false),
            ]),
            _sectionTitle('أدوات الإدارة'),
            _grid(context, [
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
            _grid(context, [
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

  Widget _grid(BuildContext context, List<(String, String, IconData, bool)> items) => Wrap(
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
                decoration: BoxDecoration(color: const Color(0xFF60482F), borderRadius: BorderRadius.circular(16)),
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
        color: Color(0xAA3A2B1D),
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
          decoration: BoxDecoration(color: const Color(0xFF705536), borderRadius: BorderRadius.circular(16)),
          child: Icon(icon, color: Colors.white),
        ),
        const SizedBox(height: 6),
        Text(label, style: const TextStyle(color: Colors.white70, fontSize: 10)),
      ]),
    ),
  );
}
