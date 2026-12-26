import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import '../../room/data/room_repository.dart';
import '../../room/presentation/room_screens.dart';
import '../../room/presentation/room_create_screen.dart';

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
  String category = 'الكل';

  static const _gold = Color(0xFFD6AD62);
  static const _cream = Color(0xFFFFF5E7);
  static const _panel = Color(0xFF30251C);

  @override
  void initState() { super.initState(); loadRooms(); }
  @override
  void dispose() { search.dispose(); super.dispose(); }

  Future<void> loadRooms() async {
    setState(() { loading = true; error = null; });
    try { rooms = await _repository.fetchPublicVoiceRooms(); }
    catch (_) { error = 'تعذر تحميل الغرف الصوتية حاليًا.'; }
    finally { if (mounted) setState(() => loading = false); }
  }

  @override
  Widget build(BuildContext context) {
    final term = search.text.trim().toLowerCase();
    final categoryTerms = <String, List<String>>{
      'دردشة': ['دردشة', 'chat'],
      'تعرف على أصدقاء': ['أصدقاء', 'تعارف', 'friends'],
      'موسيقى': ['موسيقى', 'music', 'غناء'],
      'تحديات': ['تحدي', 'تحديات', 'challenge', 'pk'],
    };
    final visible = rooms.where((r) {
      final searchable =
          '${r['title'] ?? ''} ${r['description'] ?? ''} ${r['room_code'] ?? ''}'
              .toLowerCase();
      final matchesSearch = term.isEmpty || searchable.contains(term);
      final terms = categoryTerms[category];
      final matchesCategory = terms == null ||
          terms.any((word) => searchable.contains(word.toLowerCase()));
      return matchesSearch && matchesCategory;
    }).toList();
    return RefreshIndicator(
      color: _gold,
      onRefresh: loadRooms,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
        children: [
          Container(
            padding: const EdgeInsets.fromLTRB(18, 18, 18, 20),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(26),
              gradient: const LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight,
                colors: [Color(0xFF765536), Color(0xFF3B2A1D), Color(0xFF241B14)]),
              border: Border.all(color: const Color(0x88D6AD62)),
              boxShadow: const [BoxShadow(color: Color(0x553D2917), blurRadius: 22, offset: Offset(0, 9))],
            ),
            child: Stack(children: [
              Positioned(left: -12, top: -18, child: Icon(Icons.auto_awesome, size: 100, color: _gold.withValues(alpha: .12))),
              Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Row(children: [
                  Container(width: 54, height: 54, padding: const EdgeInsets.all(3),
                    decoration: BoxDecoration(shape: BoxShape.circle, border: Border.all(color: _gold, width: 1.5)),
                    child: ClipOval(child: SvgPicture.asset('assets/brand/ghazala-icon.svg', fit: BoxFit.cover))),
                  const SizedBox(width: 12),
                  const Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text('GHAZALA', style: TextStyle(color: _cream, fontSize: 18, letterSpacing: 2.5, fontWeight: FontWeight.w900)),
                    SizedBox(height: 3),
                    Text('غزالة · عالمك الصوتي', style: TextStyle(color: Color(0xFFE8D0A7), fontSize: 12)),
                  ])),
                  const Icon(Icons.graphic_eq_rounded, color: _gold, size: 30),
                ]),
                const SizedBox(height: 23),
                const Text('ليلتك أحلى وسط أصحابك', style: TextStyle(color: _cream, fontSize: 22, fontWeight: FontWeight.w800)),
                const SizedBox(height: 6),
                const Text('ادخل غرفتك المفضلة، اتعرف على ناس جديدة وشارك اللحظة.',
                  style: TextStyle(color: Color(0xFFE5D5C1), height: 1.5, fontSize: 12)),
                const SizedBox(height: 17),
                SizedBox(width: double.infinity, child: FilledButton.icon(
                  style: FilledButton.styleFrom(backgroundColor: _gold, foregroundColor: Color(0xFF281B10),
                    padding: const EdgeInsets.symmetric(vertical: 13), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15))),
                  onPressed: () async {
                    await Navigator.of(context).push(MaterialPageRoute(builder: (_) => const RoomCreateScreen()));
                    if (mounted) await loadRooms();
                  },
                  icon: const Icon(Icons.add_circle_outline), label: const Text('أنشئ غرفتك الآن', style: TextStyle(fontWeight: FontWeight.bold)),
                )),
              ]),
            ]),
          ),
          const SizedBox(height: 20),
          TextField(controller: search, onChanged: (_) => setState(() {}),
            decoration: InputDecoration(
              hintText: 'ابحث عن غرفة أو رقمها', prefixIcon: const Icon(Icons.search, color: _gold),
              suffixIcon: search.text.isEmpty ? null : IconButton(onPressed: () { search.clear(); setState(() {}); }, icon: const Icon(Icons.close)),
              filled: true, fillColor: _panel, contentPadding: const EdgeInsets.symmetric(vertical: 15),
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(17), borderSide: BorderSide.none),
            )),
          const SizedBox(height: 17),
          Row(children: [
            const Expanded(child: Text('استكشف الغرف', style: TextStyle(color: _cream, fontSize: 19, fontWeight: FontWeight.w800))),
            Text('${visible.length} غرفة', style: const TextStyle(color: Color(0xFFC8AE8B), fontSize: 12)),
          ]),
          const SizedBox(height: 12),
          SizedBox(height: 39, child: ListView(scrollDirection: Axis.horizontal, children: [
            for (final item in ['الكل', 'دردشة', 'تعرف على أصدقاء', 'موسيقى', 'تحديات'])
              Padding(padding: const EdgeInsetsDirectional.only(end: 8), child: ChoiceChip(
                label: Text(item), selected: category == item,
                onSelected: (_) => setState(() => category = item),
                selectedColor: _gold.withValues(alpha: .22), backgroundColor: _panel,
                side: BorderSide(color: category == item ? _gold : const Color(0x554F4030)),
                labelStyle: TextStyle(color: category == item ? const Color(0xFFFFE5B0) : const Color(0xFFD7C7B2), fontSize: 11, fontWeight: FontWeight.w600),
              )),
          ])),
          const SizedBox(height: 14),
          if (loading) const Center(child: Padding(padding: EdgeInsets.all(36), child: CircularProgressIndicator(color: _gold))),
          if (!loading && error != null) Center(child: Column(children: [
            Text(error!, textAlign: TextAlign.center),
            TextButton(onPressed: loadRooms, child: const Text('إعادة المحاولة')),
          ])),
          if (!loading && error == null && visible.isEmpty)
            Container(padding: const EdgeInsets.all(25), decoration: BoxDecoration(color: _panel, borderRadius: BorderRadius.circular(20)),
              child: const Column(children: [
                Icon(Icons.forum_outlined, color: _gold, size: 38),
                SizedBox(height: 10),
                Text('لسه مفيش غرف عامة مباشرة', style: TextStyle(color: _cream, fontWeight: FontWeight.bold)),
                SizedBox(height: 4),
                Text('كن أول من ينشئ غرفة وابدأ جمعتك.', style: TextStyle(color: Colors.white60, fontSize: 12)),
              ])),
          if (!loading && error == null) ...visible.map((r) => _RoomCard(
            room: r,
            onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => RoomInfoScreen(room: r))),
          )),
        ],
      ),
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
    final title = (room['title'] ?? 'غرفة صوتية').toString();
    final description = (room['description'] ?? 'غرفة صوتية مباشرة').toString();
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: const Color(0xFF30251C), borderRadius: BorderRadius.circular(21),
        border: Border.all(color: const Color(0x44D6AD62)),
        boxShadow: const [BoxShadow(color: Color(0x33000000), blurRadius: 13, offset: Offset(0, 5))],
      ),
      child: Material(color: Colors.transparent, child: InkWell(
        onTap: onTap, borderRadius: BorderRadius.circular(21),
        child: Padding(padding: const EdgeInsets.all(11), child: Row(children: [
          ClipRRect(borderRadius: BorderRadius.circular(15), child: SizedBox(width: 91, height: 96,
            child: url.isEmpty
              ? Container(decoration: const BoxDecoration(gradient: LinearGradient(colors: [Color(0xFF80603E), Color(0xFF35271B)])),
                  child: const Icon(Icons.graphic_eq_rounded, size: 35, color: Color(0xFFF1D9A7)))
              : Image.network(url, fit: BoxFit.cover, errorBuilder: (_, __, ___) => const ColoredBox(color: Color(0xFF403124), child: Icon(Icons.graphic_eq, size: 35, color: Color(0xFFF1D9A7)))))),
          const SizedBox(width: 13),
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(title, maxLines: 1, overflow: TextOverflow.ellipsis,
              style: const TextStyle(color: Color(0xFFFFF5E7), fontWeight: FontWeight.w800, fontSize: 15)),
            const SizedBox(height: 6),
            Text(description, maxLines: 2, overflow: TextOverflow.ellipsis,
              style: const TextStyle(color: Color(0xFFC9B9A5), fontSize: 11, height: 1.4)),
            const SizedBox(height: 9),
            Row(children: [
              Container(width: 7, height: 7, decoration: const BoxDecoration(color: Color(0xFF78C58B), shape: BoxShape.circle)),
              const SizedBox(width: 5),
              Text('مباشر  ·  ${room['max_seats'] ?? 0} مقعد', style: const TextStyle(color: Color(0xFFD6AD62), fontSize: 10, fontWeight: FontWeight.w600)),
              const Spacer(),
              const Icon(Icons.arrow_forward_ios_rounded, size: 12, color: Color(0xFFBDA27B)),
            ]),
          ])),
        ])),
      )),
    );
  }
}
