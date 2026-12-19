import 'dart:async';

import 'package:livekit_client/livekit_client.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// Native Flutter audio transport for GHAZALA rooms.
/// The signed-in user's short-lived LiveKit token is issued by the existing
/// ghazala-media-token Edge Function. No LiveKit API secret is shipped here.
class GhazalaLiveKitRoomService {
  GhazalaLiveKitRoomService({SupabaseClient? client})
      : _client = client ?? Supabase.instance.client;

  final SupabaseClient _client;
  Room? _room;
  EventsListener<RoomEvent>? _listener;
  bool _canPublishMic = false;
  bool _canPlayMusic = false;
  bool _microphoneEnabled = false;
  bool _connected = false;
  String? _activeRoomId;
  bool _hadPublishPermission = false;

  bool get isConnected => _connected;
  bool get canPublish => _canPublishMic;
  bool get canPlayMusic => _canPlayMusic;
  bool get microphoneEnabled => _microphoneEnabled;

  Future<bool> connect({
    required String roomId,
    void Function(String status)? onStatus,
    void Function()? onDisconnected,
  }) async {
    if (_connected) return _canPublishMic;
    if (_room != null || _listener != null) await _disposeRoom();
    if (_client.auth.currentSession == null) {
      throw StateError('authentication_required');
    }

    final response = await _client.functions.invoke(
      'ghazala-media-token',
      body: {'roomId': roomId, 'mode': 'audio'},
    );
    final payload = response.data;
    if (response.status < 200 ||
        response.status >= 300 ||
        payload is! Map) {
      final message = payload is Map
          ? (payload['message'] ?? payload['error'])
          : null;
      throw StateError(message?.toString() ?? 'media_token_request_failed');
    }

    final token = payload['token']?.toString() ?? '';
    final serverUrl = payload['serverUrl']?.toString() ?? '';
    if (token.isEmpty || serverUrl.isEmpty) {
      throw StateError('livekit_token_response_incomplete');
    }

    // Keep microphone and music grants separate: an owner/moderator may
    // publish music without having a speaker seat for microphone access.
    _canPublishMic = payload['canPublishMic'] == true;
    _canPlayMusic = payload['canPlayMusic'] == true;
    _hadPublishPermission = _canPublishMic || _canPlayMusic;
    _activeRoomId = roomId;
    final room = Room(
      roomOptions: const RoomOptions(adaptiveStream: true, dynacast: true),
    );
    _room = room;
    _listener = room.createListener()
      ..on<RoomReconnectingEvent>((_) => onStatus?.call('reconnecting'))
      ..on<RoomReconnectedEvent>((_) => onStatus?.call('connected'))
      ..on<RoomDisconnectedEvent>((_) {
        _connected = false;
        _canPublishMic = false;
        _canPlayMusic = false;
        _microphoneEnabled = false;
        final disconnectedRoomId = _activeRoomId;
        if (_hadPublishPermission && disconnectedRoomId != null) {
          unawaited(_syncMutedAfterUnexpectedDisconnect(disconnectedRoomId));
        }
        onDisconnected?.call();
      });

    try {
      await room.connect(serverUrl, token);
      _connected = true;

      // Join muted. Having publish permission (owner or seated speaker) does
      // not mean the user has explicitly chosen to open their microphone.
      if (_canPublishMic) {
        await _client.rpc(
          'ghazala_set_my_room_mic_state',
          params: {'p_room_id': roomId, 'p_muted': true},
        );
      }
      _microphoneEnabled = false;
      onStatus?.call('connected');
      return _canPublishMic;
    } catch (_) {
      await disconnect(roomId: roomId);
      rethrow;
    }
  }

  Future<void> setMicrophoneEnabled({
    required String roomId,
    required bool enabled,
  }) async {
    final room = _room;
    if (!_connected || room == null) {
      throw StateError('audio_not_connected');
    }
    if (!_canPublishMic) throw StateError('room_seat_required');

    await _client.rpc(
      'ghazala_set_my_room_mic_state',
      params: {'p_room_id': roomId, 'p_muted': !enabled},
    );
    try {
      final participant = room.localParticipant;
      if (participant == null) throw StateError('local_participant_unavailable');
      await participant.setMicrophoneEnabled(enabled);
      _microphoneEnabled = enabled;
    } catch (_) {
      if (enabled) {
        await _client.rpc(
          'ghazala_set_my_room_mic_state',
          params: {'p_room_id': roomId, 'p_muted': true},
        );
      }
      rethrow;
    }
  }

  Future<void> _syncMutedAfterUnexpectedDisconnect(String roomId) async {
    try {
      await _client.rpc(
        'ghazala_set_my_room_mic_state',
        params: {'p_room_id': roomId, 'p_muted': true},
      );
    } catch (_) {
      // Best-effort only: transport is already disconnected.
    }
  }

  Future<void> disconnect({String? roomId}) async {
    final activeRoomId = roomId ?? _activeRoomId;
    if (_hadPublishPermission && activeRoomId != null) {
      try {
        await _client.rpc(
          'ghazala_set_my_room_mic_state',
          params: {'p_room_id': activeRoomId, 'p_muted': true},
        );
      } catch (_) {
        // Always tear down the media connection even if state sync fails.
      }
    }
    await _disposeRoom();
  }

  Future<void> _disposeRoom() async {
    final room = _room;
    final listener = _listener;
    _room = null;
    _listener = null;
    _connected = false;
    _canPublishMic = false;
    _canPlayMusic = false;
    _microphoneEnabled = false;
    _hadPublishPermission = false;
    _activeRoomId = null;

    if (listener != null) {
      try {
        listener.dispose();
      } catch (_) {}
    }
    if (room != null) {
      try {
        final participant = room.localParticipant;
        if (participant != null) await participant.setMicrophoneEnabled(false);
      } catch (_) {}
      try {
        await room.disconnect();
      } catch (_) {}
      try {
        await room.dispose();
      } catch (_) {}
    }
  }
}
