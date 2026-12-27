import 'package:livekit_client/livekit_client.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// Owns one LiveKit connection for the currently opened Ghazala room.
class GhazalaLiveAudioService {
  GhazalaLiveAudioService._();

  static final GhazalaLiveAudioService instance = GhazalaLiveAudioService._();

  Room? _room;
  String? _roomId;
  bool _connecting = false;
  int _generation = 0;

  bool get isConnected => _room?.connectionState == ConnectionState.connected;
  bool get isConnecting => _connecting;
  String? get connectedRoomId => _roomId;

  Future<void> connect({
    required String roomId,
    required bool publishMicrophone,
  }) async {
    final client = Supabase.instance.client;
    if (client.auth.currentSession == null) {
      throw StateError('authentication_required');
    }
    for (var attempt = 0; _connecting && attempt < 120; attempt++) {
      await Future.delayed(const Duration(milliseconds: 100));
    }
    if (_connecting) throw StateError('audio_connection_timeout');

    _connecting = true;
    final generation = ++_generation;
    try {
      await _closeCurrent();

      final response = await client.functions.invoke(
        'ghazala-media-token',
        body: {'roomId': roomId, 'mode': 'audio'},
      );
      if (response.status < 200 || response.status >= 300) {
        throw StateError('livekit_token_request_failed');
      }

      final payload = Map<String, dynamic>.from(response.data as Map);
      final serverUrl = payload['serverUrl']?.toString() ?? '';
      final token = payload['token']?.toString() ?? '';
      if (serverUrl.isEmpty || token.isEmpty) {
        throw StateError('livekit_token_response_invalid');
      }

      final nextRoom = Room(
        roomOptions: const RoomOptions(
          adaptiveStream: true,
          dynacast: true,
        ),
      );
      try {
        await nextRoom.connect(serverUrl, token);
        final participant = nextRoom.localParticipant;
        if (participant == null) {
          throw StateError('livekit_local_participant_missing');
        }
        if (generation != _generation) {
          await nextRoom.disconnect();
          await nextRoom.dispose();
          return;
        }
        if (publishMicrophone) {
          await participant.setMicrophoneEnabled(true);
        }
        if (generation != _generation) {
          await participant.setMicrophoneEnabled(false);
          await nextRoom.disconnect();
          await nextRoom.dispose();
          return;
        }
        _room = nextRoom;
        _roomId = roomId;
      } catch (_) {
        await nextRoom.disconnect();
        await nextRoom.dispose();
        rethrow;
      }
    } finally {
      _connecting = false;
    }
  }

  Future<void> setMicrophoneEnabled(bool enabled) async {
    final current = _room;
    if (current == null || !isConnected) {
      throw StateError('audio_room_not_connected');
    }
    final participant = current.localParticipant;
    if (participant == null) {
      throw StateError('livekit_local_participant_missing');
    }
    await participant.setMicrophoneEnabled(enabled);
  }

  Future<void> disconnect() async {
    _generation++;
    await _closeCurrent();
  }

  Future<void> _closeCurrent() async {
    final current = _room;
    _room = null;
    _roomId = null;
    if (current == null) return;
    try {
      await current.localParticipant?.setMicrophoneEnabled(false);
    } catch (_) {
      // The participant may already be disconnected.
    }
    try {
      await current.disconnect();
    } finally {
      await current.dispose();
    }
  }
}
