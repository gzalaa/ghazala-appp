import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// Realtime room chat. All writes pass through the server-side membership checks.
class RoomChatPanel extends StatefulWidget {
  final String roomId;
  const RoomChatPanel({super.key, required this.roomId});
  @override
  State<RoomChatPanel> createState() => _RoomChatPanelState();
}

class _RoomChatPanelState extends State<RoomChatPanel> {
  final _controller = TextEditingController();
  bool _sending = false;
  late Stream<List<Map<String, dynamic>>> _messages;

  @override
  void initState() { super.initState(); _messages = _buildStream(); }

  @override
  void didUpdateWidget(covariant RoomChatPanel oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.roomId != widget.roomId) _messages = _buildStream();
  }

  Stream<List<Map<String, dynamic>>> _buildStream() =>
      Supabase.instance.client.from('room_messages')
          .stream(primaryKey: ['id']).eq('room_id', widget.roomId)
          .order('created_at');

  Future<Map<String, String>> _loadNames(List<Map<String, dynamic>> messages) async {
    final ids = messages.map((m) => m['sender_id']?.toString() ?? '')
        .where((id) => id.isNotEmpty).toSet().toList();
    if (ids.isEmpty) return {};
    final rows = await Supabase.instance.client.from('profiles')
        .select('id,display_name').inFilter('id', ids);
    return {for (final row in rows) row['id'].toString():
      (row['display_name'] ?? 'عضو').toString()};
  }

  Future<void> _send() async {
    final body = _controller.text.trim();
    if (body.isEmpty || _sending) return;
    setState(() => _sending = true);
    try {
      await Supabase.instance.client.rpc('ghazala_send_room_message', params: {
        'p_room_id': widget.roomId, 'p_body': body,
      });
      _controller.clear();
    } catch (error) {
      final raw = error.toString();
      final message = raw.contains('room_chat_muted')
          ? 'تم إيقاف الكتابة لك في هذه الغرفة.'
          : raw.contains('room_membership_required')
              ? 'الكتابة متاحة لأعضاء الغرفة فقط.'
              : 'تعذر إرسال الرسالة. حاول مرة أخرى.';
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(message)));
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  @override
  void dispose() { _controller.dispose(); super.dispose(); }

  @override
  Widget build(BuildContext context) => Card(
    color: const Color(0xFF231D2D), margin: const EdgeInsets.only(top: 18),
    child: Padding(
      padding: const EdgeInsets.all(12),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        const Row(children: [
          Icon(Icons.chat_bubble_outline, color: Color(0xFFE4C7FF)),
          SizedBox(width: 8),
          Text('دردشة الغرفة', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
        ]),
        const SizedBox(height: 10),
        SizedBox(height: 230, child: StreamBuilder<List<Map<String, dynamic>>>(
          stream: _messages,
          builder: (context, snapshot) {
            if (snapshot.hasError) {
              debugPrint('GHAZALA room chat stream error: ${snapshot.error}');
              return Center(
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Text('تعذر تحميل رسائل الغرفة.',
                          style: TextStyle(color: Colors.white70)),
                      const SizedBox(height: 8),
                      SelectableText(
                        snapshot.error.toString(),
                        textAlign: TextAlign.center,
                        style: const TextStyle(color: Colors.white38, fontSize: 10),
                      ),
                    ],
                  ),
                ),
              );
            }
            if (!snapshot.hasData) return const Center(child: CircularProgressIndicator());
            final messages = snapshot.data!;
            if (messages.isEmpty) return const Center(
              child: Text('ابدأ المحادثة برسالة لطيفة.', style: TextStyle(color: Colors.white60)));
            return FutureBuilder<Map<String, String>>(
              future: _loadNames(messages),
              builder: (context, namesSnapshot) {
                final names = namesSnapshot.data ?? {};
                return ListView.builder(
                  reverse: true, itemCount: messages.length,
                  itemBuilder: (context, index) {
                    final message = messages[messages.length - 1 - index];
                    final senderId = message['sender_id']?.toString() ?? '';
                    final fallback = senderId.length > 7 ? senderId.substring(0, 6) : '';
                    final name = names[senderId] ?? (fallback.isEmpty ? 'عضو' : 'عضو $fallback');
                    return Padding(
                      padding: const EdgeInsets.symmetric(vertical: 5),
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Text(name, style: const TextStyle(color: Color(0xFFE4C7FF),
                          fontSize: 11, fontWeight: FontWeight.bold)),
                        const SizedBox(height: 2),
                        Text((message['body'] ?? '').toString(),
                          style: const TextStyle(height: 1.35)),
                      ]),
                    );
                  },
                );
              },
            );
          },
        )),
        const Divider(color: Colors.white12),
        Row(children: [
          Expanded(child: TextField(
            controller: _controller, minLines: 1, maxLines: 3,
            textDirection: TextDirection.rtl, maxLength: 1000, onSubmitted: (_) => _send(),
            decoration: InputDecoration(hintText: 'اكتب رسالة لأعضاء الغرفة',
              counterText: '', filled: true, fillColor: const Color(0xFF17121F),
              contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(14),
                borderSide: BorderSide.none)),
          )),
          const SizedBox(width: 8),
          IconButton.filled(onPressed: _sending ? null : _send,
            icon: _sending ? const SizedBox(width: 18, height: 18,
              child: CircularProgressIndicator(strokeWidth: 2))
              : const Icon(Icons.send_rounded)),
        ]),
      ]),
    ),
  );
}
