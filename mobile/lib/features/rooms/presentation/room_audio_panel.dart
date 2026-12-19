import 'dart:async';

import 'package:flutter/material.dart';
import '../data/livekit_room_service.dart';

class RoomAudioPanel extends StatefulWidget {
  const RoomAudioPanel({super.key, required this.roomId});

  final String roomId;

  @override
  State<RoomAudioPanel> createState() => _RoomAudioPanelState();
}

class _RoomAudioPanelState extends State<RoomAudioPanel> {
  late final GhazalaLiveKitRoomService _audio;
  bool _connecting = false;
  bool _connected = false;
  bool _canPublish = false;
  bool _microphoneEnabled = false;
  String _status = 'الصوت غير متصل';

  @override
  void initState() {
    super.initState();
    _audio = GhazalaLiveKitRoomService();
  }

  @override
  void dispose() {
    unawaited(_audio.disconnect(roomId: widget.roomId));
    super.dispose();
  }

  String _friendlyError(Object error) {
    final message = error.toString();
    if (message.contains('authentication_required') ||
        message.contains('invalid_session')) {
      return 'انتهت جلسة الدخول. سجّل الدخول مرة أخرى.';
    }
    if (message.contains('room_seat_required') ||
        message.contains('room_membership_required')) {
      return 'احجز مقعدًا في الغرفة قبل تشغيل الميكروفون.';
    }
    if (message.contains('microphone_moderated_muted')) {
      return 'المضيف منع تشغيل الميكروفون لهذا الحساب.';
    }
    if (message.contains('livekit_not_configured')) {
      return 'إعدادات LiveKit غير مكتملة على الخادم.';
    }
    if (message.contains('live_room_not_found')) {
      return 'الغرفة لم تعد مباشرة.';
    }
    if (message.contains('permission') || message.contains('Permission')) {
      return 'اسمح لتطبيق غزالة باستخدام الميكروفون من إعدادات الجهاز.';
    }
    return 'تعذر الاتصال بالصوت. حاول مرة أخرى.';
  }

  Future<void> _connect() async {
    if (_connecting || _connected) return;
    setState(() {
      _connecting = true;
      _status = 'جارٍ الاتصال بـ LiveKit...';
    });
    try {
      final canPublish = await _audio.connect(
        roomId: widget.roomId,
        onStatus: (status) {
          if (!mounted) return;
          setState(() {
            _status = status == 'reconnecting'
                ? 'انقطع الاتصال مؤقتًا، جارٍ إعادة الاتصال...'
                : 'متصل بالغرفة الصوتية';
          });
        },
        onDisconnected: () {
          if (!mounted) return;
          setState(() {
            _connected = false;
            _canPublish = false;
            _microphoneEnabled = false;
            _status = 'انقطع الاتصال الصوتي';
          });
        },
      );
      if (!mounted) return;
      setState(() {
        _connected = true;
        _canPublish = canPublish;
        _microphoneEnabled = _audio.microphoneEnabled;
        _status = canPublish
            ? 'متصل — الميكروفون مكتوم حتى تختار تشغيله'
            : 'متصل للاستماع — احجز مقعدًا للتحدث';
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _connected = false;
        _canPublish = false;
        _microphoneEnabled = false;
        _status = _friendlyError(error);
      });
    } finally {
      if (mounted) setState(() => _connecting = false);
    }
  }

  Future<void> _toggleMicrophone() async {
    if (!_connected || !_canPublish) return;
    final next = !_microphoneEnabled;
    try {
      await _audio.setMicrophoneEnabled(
        roomId: widget.roomId,
        enabled: next,
      );
      if (!mounted) return;
      setState(() {
        _microphoneEnabled = next;
        _status = next ? 'متصل — الميكروفون يعمل' : 'متصل — الميكروفون مكتوم';
      });
    } catch (error) {
      if (!mounted) return;
      setState(() => _status = _friendlyError(error));
    }
  }

  Future<void> _disconnect() async {
    if (!_connected && !_connecting) return;
    setState(() {
      _connecting = true;
      _status = 'جارٍ مغادرة الصوت...';
    });
    await _audio.disconnect(roomId: widget.roomId);
    if (!mounted) return;
    setState(() {
      _connected = false;
      _canPublish = false;
      _microphoneEnabled = false;
      _connecting = false;
      _status = 'الصوت غير متصل';
    });
  }

  @override
  Widget build(BuildContext context) {
    return Card(
      color: const Color(0xFF231D2D),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Row(
              children: [
                Icon(Icons.graphic_eq, color: Color(0xFFE4C7FF)),
                SizedBox(width: 9),
                Text(
                  'الاتصال الصوتي',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Text(_status, style: const TextStyle(color: Colors.white70)),
            const SizedBox(height: 14),
            Wrap(
              spacing: 10,
              runSpacing: 8,
              children: [
                if (!_connected)
                  FilledButton.icon(
                    onPressed: _connecting ? null : _connect,
                    icon: _connecting
                        ? const SizedBox(
                            width: 16,
                            height: 16,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Icon(Icons.headphones),
                    label: Text(_connecting ? 'جارٍ الاتصال' : 'دخول الصوت'),
                  ),
                if (_connected && _canPublish)
                  OutlinedButton.icon(
                    onPressed: _connecting ? null : _toggleMicrophone,
                    icon: Icon(
                      _microphoneEnabled ? Icons.mic_off : Icons.mic,
                    ),
                    label: Text(
                      _microphoneEnabled ? 'كتم الميكروفون' : 'تشغيل الميكروفون',
                    ),
                  ),
                if (_connected)
                  OutlinedButton.icon(
                    onPressed: _connecting ? null : _disconnect,
                    icon: const Icon(Icons.call_end),
                    label: const Text('مغادرة الصوت'),
                  ),
              ],
            ),
            if (_connected && !_canPublish)
              const Padding(
                padding: EdgeInsets.only(top: 8),
                child: Text(
                  'يمكنك الاستماع الآن. احجز مقعدًا فارغًا لتطلب صلاحية التحدث.',
                  style: TextStyle(color: Colors.white60, height: 1.5),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
