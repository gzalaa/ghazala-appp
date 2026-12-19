import 'package:flutter/material.dart';
import '../data/room_repository.dart';
import 'room_screens.dart';

class RoomCreateScreen extends StatefulWidget {
  const RoomCreateScreen({super.key});

  @override
  State<RoomCreateScreen> createState() => _RoomCreateScreenState();
}

class _RoomCreateScreenState extends State<RoomCreateScreen> {
  final _formKey = GlobalKey<FormState>();
  final _title = TextEditingController();
  final _description = TextEditingController();
  final _repository = RoomRepository();
  int _maxSeats = 10;
  bool _saving = false;
  String? _error;

  @override
  void dispose() {
    _title.dispose();
    _description.dispose();
    super.dispose();
  }

  Future<void> _create() async {
    if (_saving || !_formKey.currentState!.validate()) return;
    setState(() { _saving = true; _error = null; });
    try {
      final room = await _repository.createVoiceRoom(
        title: _title.text,
        description: _description.text,
        maxSeats: _maxSeats,
      );
      if (!mounted) return;
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(builder: (_) => RoomInfoScreen(room: room)),
      );
    } catch (error) {
      if (!mounted) return;
      final detail = error.toString();
      setState(() {
        _error = detail.contains('owner_already_has_live_room')
            ? 'لديك غرفة مباشرة بالفعل. أنهِ الغرفة الحالية أولًا.'
            : detail.contains('authentication_required')
                ? 'سجّل الدخول أولًا لإنشاء غرفة.'
                : 'تعذر إنشاء الغرفة. ${detail.split('\\n').first}';
      });
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('إنشاء غرفة صوتية')),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [Color(0xFF49315F), Color(0xFF231D2D)],
              ),
              borderRadius: BorderRadius.circular(20),
            ),
            child: const Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(Icons.graphic_eq_rounded, size: 34, color: Color(0xFFE4C7FF)),
                SizedBox(height: 10),
                Text('أنشئ مساحتك الصوتية',
                    style: TextStyle(fontSize: 21, fontWeight: FontWeight.bold)),
                Text('اختر اسم الغرفة ووصفها وسعة المقاعد.',
                    style: TextStyle(color: Colors.white70)),
              ],
            ),
          ),
          const SizedBox(height: 20),
          Form(
            key: _formKey,
            child: Column(
              children: [
                TextFormField(
                  controller: _title,
                  maxLength: 80,
                  textInputAction: TextInputAction.next,
                  decoration: const InputDecoration(
                    labelText: 'اسم الغرفة',
                    border: OutlineInputBorder(),
                  ),
                  validator: (value) {
                    final text = value?.trim() ?? '';
                    if (text.isEmpty) return 'اكتب اسم الغرفة.';
                    if (text.length > 80) return 'الاسم أطول من المسموح.';
                    return null;
                  },
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _description,
                  maxLength: 300,
                  minLines: 3,
                  maxLines: 5,
                  decoration: const InputDecoration(
                    labelText: 'وصف الغرفة',
                    alignLabelWithHint: true,
                    border: OutlineInputBorder(),
                  ),
                  validator: (value) {
                    final text = value?.trim() ?? '';
                    if (text.isEmpty) return 'اكتب وصفًا مختصرًا للغرفة.';
                    if (text.length > 300) return 'الوصف أطول من المسموح.';
                    return null;
                  },
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<int>(
                  value: _maxSeats,
                  decoration: const InputDecoration(
                    labelText: 'عدد المقاعد',
                    border: OutlineInputBorder(),
                  ),
                  items: const [2, 4, 6, 10, 20]
                      .map((count) => DropdownMenuItem(
                            value: count,
                            child: Text('$count مقعد'),
                          ))
                      .toList(),
                  onChanged: _saving
                      ? null
                      : (value) {
                          if (value != null) setState(() => _maxSeats = value);
                        },
                ),
              ],
            ),
          ),
          if (_error != null) ...[
            const SizedBox(height: 14),
            Text(_error!, style: const TextStyle(color: Colors.redAccent)),
          ],
          const SizedBox(height: 20),
          SizedBox(
            width: double.infinity,
            child: FilledButton.icon(
              onPressed: _saving ? null : _create,
              icon: _saving
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.add_circle_outline),
              label: Text(_saving ? 'جارٍ إنشاء الغرفة...' : 'إنشاء الغرفة'),
            ),
          ),
        ],
      ),
    );
  }
}
