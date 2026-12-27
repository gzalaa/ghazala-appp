import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class RoomGiftPanel extends StatefulWidget {
  final String roomId;
  final String ownerId;
  const RoomGiftPanel({super.key, required this.roomId, required this.ownerId});

  @override
  State<RoomGiftPanel> createState() => _RoomGiftPanelState();
}

class _RoomGiftPanelState extends State<RoomGiftPanel> {
  final _client = Supabase.instance.client;
  List<Map<String, dynamic>> _gifts = [];
  List<Map<String, dynamic>> _recipients = [];
  bool _loading = true;
  bool _sending = false;
  String? _selectedRecipient;
  int _balance = 0;
  late final Stream<List<Map<String, dynamic>>> _giftEvents;

  @override
  void initState() {
    super.initState();
    _giftEvents = _client.from('gift_events').stream(primaryKey: ['id'])
        .eq('room_id', widget.roomId).order('created_at');
    _load();
  }

  Future<void> _load() async {
    try {
      final currentUser = _client.auth.currentUser;
      if (currentUser == null) throw StateError('authentication_required');
      final giftResponse = await _client.from('gifts')
          .select('id,code,name_ar,coin_price,animation_key')
          .eq('is_active', true).order('coin_price');
      final seatResponse = await _client.rpc('ghazala_room_seat_profiles',
          params: {'p_room_id': widget.roomId});
      final ownerResponse = await _client.from('profiles')
          .select('id,display_name,avatar_url')
          .eq('id', widget.ownerId).maybeSingle();
      final walletResponse = await _client.from('wallets')
          .select('coin_balance').eq('user_id', currentUser.id).maybeSingle();
      final giftRows = (giftResponse as List)
          .map((row) => Map<String, dynamic>.from(row as Map)).toList();
      final seatRows = (seatResponse as List)
          .map((row) => Map<String, dynamic>.from(row as Map)).toList();
      final recipients = <String, Map<String, dynamic>>{};
      final owner = ownerResponse as Map<String, dynamic>?;
      if (owner != null && owner['id']?.toString() != _client.auth.currentUser?.id) {
        recipients[owner['id'].toString()] = owner;
      }
      for (final row in seatRows) {
        final id = row['user_id']?.toString();
        if (id != null && id != _client.auth.currentUser?.id) {
          recipients[id] = {
            'id': id,
            'display_name': row['display_name'] ?? 'عضو',
            'avatar_url': row['avatar_url'],
          };
        }
      }
      final wallet = walletResponse as Map<String, dynamic>?;
      if (!mounted) return;
      setState(() {
        _gifts = giftRows;
        _recipients = recipients.values.toList();
        _selectedRecipient = _recipients.isEmpty ? null : _recipients.first['id'].toString();
        _balance = (wallet?['coin_balance'] as num?)?.toInt() ?? 0;
        _loading = false;
      });
    } catch (_) {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _sendGift(Map<String, dynamic> gift) async {
    final recipientId = _selectedRecipient;
    final user = _client.auth.currentUser;
    if (user == null || recipientId == null || _sending) return;
    final price = (gift['coin_price'] as num?)?.toInt() ?? 0;
    final name = gift['name_ar']?.toString() ?? 'هدية';
    if (price <= 0) return;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('تأكيد إرسال الهدية'),
        content: Text('إرسال $name مقابل $price عملة؟ سيتم خصم العملات من محفظتك.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(dialogContext, false),
              child: const Text('إلغاء')),
          FilledButton(onPressed: () => Navigator.pop(dialogContext, true),
              child: const Text('تأكيد')),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    setState(() => _sending = true);
    try {
      final key = 'room-${DateTime.now().microsecondsSinceEpoch}-${user.id.substring(0, 8)}';
      await _client.rpc('ghazala_send_gift', params: {
        'p_room_id': widget.roomId,
        'p_recipient_id': recipientId,
        'p_gift_id': gift['id'].toString(),
        'p_quantity': 1,
        'p_idempotency_key': key,
      });
      final wallet = await _client.from('wallets').select('coin_balance')
          .eq('user_id', user.id).maybeSingle();
      if (!mounted) return;
      setState(() => _balance = (wallet?['coin_balance'] as num?)?.toInt() ?? _balance - price);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('تم إرسال $name بنجاح.')),
      );
    } catch (error) {
      final raw = error.toString();
      final message = raw.contains('insufficient_coin_balance')
          ? 'رصيد العملات غير كافٍ.'
          : raw.contains('recipient_not_in_live_room')
              ? 'العضو غادر الغرفة، حدّث القائمة واختر عضوًا آخر.'
              : raw.contains('gift_unavailable')
                  ? 'الهدية لم تعد متاحة.'
                  : 'تعذر إرسال الهدية. تأكد من الرصيد وحاول مرة أخرى.';
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(message)),
      );
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) return const Padding(
      padding: EdgeInsets.all(20), child: Center(child: CircularProgressIndicator()));
    return Card(
      color: const Color(0xFF231D2D),
      margin: const EdgeInsets.only(top: 18),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            const Icon(Icons.card_giftcard, color: Color(0xFFFFD76A)),
            const SizedBox(width: 8),
            const Expanded(child: Text('هدايا الغرفة',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold))),
            Text('رصيدك: $_balance', style: const TextStyle(color: Color(0xFFFFD76A))),
          ]),
          const SizedBox(height: 12),
          if (_recipients.isEmpty)
            const Text('لا يوجد أعضاء آخرون متاحون لاستقبال هدية الآن.',
                style: TextStyle(color: Colors.white60))
          else ...[
            DropdownButtonFormField<String>(
              initialValue: _selectedRecipient,
              isExpanded: true,
              decoration: const InputDecoration(
                labelText: 'إرسال إلى',
                filled: true,
                fillColor: Color(0xFF17121F),
                border: OutlineInputBorder(),
              ),
              items: _recipients.map((person) => DropdownMenuItem<String>(
                value: person['id'].toString(),
                child: Text(person['display_name']?.toString() ?? 'عضو',
                    overflow: TextOverflow.ellipsis),
              )).toList(),
              onChanged: _sending ? null : (value) => setState(() => _selectedRecipient = value),
            ),
            const SizedBox(height: 12),
            if (_gifts.isEmpty)
              const Text('لا توجد هدايا مفعّلة حاليًا.')
            else
              GridView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: _gifts.length,
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 3, mainAxisSpacing: 8, crossAxisSpacing: 8,
                  childAspectRatio: 1.25,
                ),
                itemBuilder: (context, index) {
                  final gift = _gifts[index];
                  final price = (gift['coin_price'] as num?)?.toInt() ?? 0;
                  final isAffordable = _balance >= price;
                  return InkWell(
                    borderRadius: BorderRadius.circular(14),
                    onTap: _sending || !isAffordable ? null : () => _sendGift(gift),
                    child: Container(
                      decoration: BoxDecoration(
                        color: const Color(0xFF17121F),
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: isAffordable ? Colors.white12 : Colors.white10),
                      ),
                      padding: const EdgeInsets.all(8),
                      child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                        const Icon(Icons.card_giftcard, color: Color(0xFFFFD76A), size: 25),
                        const SizedBox(height: 4),
                        Text(gift['name_ar']?.toString() ?? 'هدية',
                            maxLines: 1, overflow: TextOverflow.ellipsis,
                            style: const TextStyle(fontSize: 12)),
                        Text('$price عملة',
                            style: TextStyle(fontSize: 10,
                                color: isAffordable ? const Color(0xFFFFD76A) : Colors.white38)),
                      ]),
                    ),
                  );
                },
              ),
          ],
          if (_sending) const Padding(
            padding: EdgeInsets.only(top: 10), child: LinearProgressIndicator()),
          const Divider(color: Colors.white12, height: 24),
          const Text('آخر الهدايا', style: TextStyle(fontWeight: FontWeight.bold)),
          SizedBox(height: 76, child: StreamBuilder<List<Map<String, dynamic>>>(
            stream: _giftEvents,
            builder: (context, snapshot) {
              if (!snapshot.hasData || snapshot.data!.isEmpty) {
                return const Center(child: Text('لم تُرسل هدايا في هذه الغرفة بعد.',
                    style: TextStyle(color: Colors.white54, fontSize: 12)));
              }
              final events = snapshot.data!;
              return ListView.builder(
                reverse: true, itemCount: events.length > 5 ? 5 : events.length,
                itemBuilder: (context, index) {
                  final event = events[events.length - 1 - index];
                  final giftId = event['gift_id']?.toString();
                  final gift = _gifts.where((g) => g['id'].toString() == giftId);
                  final giftName = gift.isEmpty ? 'هدية' : gift.first['name_ar'].toString();
                  return Padding(
                    padding: const EdgeInsets.symmetric(vertical: 3),
                    child: Text('$giftName × ${event['quantity'] ?? 1}',
                        style: const TextStyle(color: Color(0xFFE4C7FF), fontSize: 12)),
                  );
                },
              );
            },
          )),
        ]),
      ),
    );
  }
}
