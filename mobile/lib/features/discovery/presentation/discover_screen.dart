import 'package:flutter/material.dart';
import '../../rooms/data/room_repository.dart';
import '../../rooms/presentation/room_screens.dart';
import '../../rooms/presentation/room_create_screen.dart';

class DiscoverScreen extends StatefulWidget {
  const DiscoverScreen({super.key});
  @override
  State<DiscoverScreen> createState() => _DiscoverScreenState();
}

class _DiscoverScreenState extends State<DiscoverScreen> {
  final search = TextEditingController();
  final RoomRepository _repository = RoomRepository();
  List<Map<String, dynamic>> rooms = [];
  bool loading = true;
  String? error;

  @override
  void initState() { super.initState(); loadRooms(); }
  @override
  void dispose() { search.dispose(); super.dispose(); }

  Future<void> loadRooms() async {
    setState(() { loading = true; error = null; });
    try {
      rooms = await _repository.fetchPublicVoiceRooms();
    } catch (_) { error = 'تعذر تحميل الغرف الصوتية حاليًا.'; }
    finally { if (mounted) setState(() => loading = false); }
  }

  @override
  Widget build(BuildContext context) {
    final term = search.text.trim().toLowerCase();
    final visible = rooms.where((r) =>
      term.isEmpty || '${r['title'] ?? ''} ${r['description'] ?? ''} ${r['room_code'] ?? ''}'.toLowerCase().contains(term)
    ).toList();
    return RefreshIndicator(
      onRefresh: loadRooms,
      child: ListView(padding: const EdgeInsets.all(16), children: [
        Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            gradient: const LinearGradient(colors: [Color(0xFF49315F), Color(0xFF231D2D)]),
            borderRadius: BorderRadius.circular(22)),
          child: const Row(children: [
            Icon(Icons.graphic_eq_rounded, size: 38, color: Color(0xFFE4C7FF)),
            SizedBox(width: 14),
            Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('الغرف الصوتية', style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold)),
              Text('اكتشف الغرف العامة المباشرة', style: TextStyle(color: Colors.white70)),
            ])),
          ]),
        ),
        const SizedBox(height: 16),
        TextField(controller: search, onChanged: (_) => setState(() {}),
          decoration: InputDecoration(
            hintText: 'ابحث باسم الغرفة أو رقمها',
            prefixIcon: const Icon(Icons.search),
            suffixIcon: search.text.isEmpty ? null : IconButton(
              onPressed: () { search.clear(); setState(() {}); }, icon: const Icon(Icons.close)),
            filled: true, fillColor: const Color(0xFF231D2D),
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide.none))),
        const SizedBox(height: 14),
        SizedBox(
          width: double.infinity,
          child: FilledButton.icon(
            onPressed: () async {
              await Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => const RoomCreateScreen()),
              );
              if (mounted) await loadRooms();
            },
            icon: const Icon(Icons.add),
            label: const Text('إنشاء غرفة صوتية'),
          ),
        ),
        const SizedBox(height: 12),
        Text('${visible.length} غرفة مباشرة', style: const TextStyle(color: Colors.white70)),
        if (loading) const Center(child: Padding(padding: EdgeInsets.all(36), child: CircularProgressIndicator())),
        if (!loading && error != null) Center(child: Column(children: [
          Text(error!, textAlign: TextAlign.center),
          TextButton(onPressed: loadRooms, child: const Text('إعادة المحاولة')),
        ])),
        if (!loading && error == null && visible.isEmpty)
          const Padding(padding: EdgeInsets.all(36), child: Text('لا توجد غرف صوتية عامة مباشرة الآن.', textAlign: TextAlign.center)),
        if (!loading && error == null) ...visible.map((r) => _RoomCard(
          room: r,
          onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => RoomInfoScreen(room: r))),
        )),
      ]),
    );
  }
}

class _RoomCard extends StatelessWidget {
  final Map<String, dynamic> room;
  final VoidCallback onTap;
  const _RoomCard({required this.room, required this.onTap});
  @override
  Widget build(BuildContext context) {
    final url = room['room_image_url']?.toString() ?? '';
    return Card(
      color: const Color(0xFF231D2D), margin: const EdgeInsets.only(bottom: 12), clipBehavior: Clip.antiAlias,
      child: InkWell(onTap: onTap, child: Row(children: [
        SizedBox(width: 104, height: 112, child: url.isEmpty
          ? const ColoredBox(color: Color(0xFF352A42), child: Icon(Icons.graphic_eq, size: 38, color: Color(0xFFE4C7FF)))
          : Image.network(url, fit: BoxFit.cover, errorBuilder: (_, __, ___) =>
              const ColoredBox(color: Color(0xFF352A42), child: Icon(Icons.graphic_eq, size: 38, color: Color(0xFFE4C7FF))))),
        Expanded(child: Padding(padding: const EdgeInsets.all(12), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text((room['title'] ?? 'غرفة صوتية').toString(), maxLines: 1, overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
          const SizedBox(height: 5),
          Text((room['description'] ?? 'غرفة صوتية مباشرة').toString(), maxLines: 2, overflow: TextOverflow.ellipsis,
            style: const TextStyle(color: Colors.white70, fontSize: 12)),
          const SizedBox(height: 8),
          Text('● مباشر • ${room['max_seats'] ?? 0} مقعد', style: const TextStyle(color: Color(0xFFD7B5FF), fontSize: 11)),
        ]))),
        const Padding(padding: EdgeInsets.all(12), child: Icon(Icons.arrow_forward_ios, size: 13, color: Colors.white60)),
      ])),
    );
  }
}
