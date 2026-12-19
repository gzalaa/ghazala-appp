import 'dart:async';
import 'dart:typed_data';

import 'package:flutter/services.dart';

/// Android MediaProjection playback-capture bridge.
///
/// Native event listening is established before requesting MediaProjection so
/// the initial started/error events cannot race ahead of the Dart subscription.
/// PCM is still capture-only: this class does not create or publish a LiveKit
/// track.
class GhazalaRoomMusicCaptureBridge {
  static const MethodChannel _methods =
      MethodChannel('com.ghazala.app/room_music_capture');
  static const EventChannel _events =
      EventChannel('com.ghazala.app/room_music_capture_events');

  final StreamController<RoomMusicCaptureEvent> _controller =
      StreamController<RoomMusicCaptureEvent>.broadcast();
  StreamSubscription<dynamic>? _nativeSubscription;
  bool _startRequested = false;
  bool _disposed = false;

  /// Subscribe before calling [start] to receive every status and PCM chunk.
  Stream<RoomMusicCaptureEvent> get events => _controller.stream;

  void _ensureNativeListener() {
    if (_nativeSubscription != null) return;
    _nativeSubscription = _events.receiveBroadcastStream().listen(
      (event) {
        if (!_disposed) _controller.add(_decodeEvent(event));
      },
      onError: (Object error, StackTrace stack) {
        if (!_disposed) {
          _controller.add(
            RoomMusicCaptureStatus(
              type: 'error',
              message: 'native_event_channel_error: $error',
            ),
          );
        }
      },
    );
  }

  RoomMusicCaptureEvent _decodeEvent(dynamic event) {
    if (event is Uint8List) {
      return RoomMusicPcmChunk(event);
    }
    if (event is Map) {
      final type = event['type']?.toString() ?? 'status';
      final message = event['message']?.toString();
      if (type == 'started') {
        return const RoomMusicCaptureStatus(
          type: 'started',
          sampleRate: 48000,
          channels: 1,
          encoding: 'pcm_s16le',
        );
      }
      return RoomMusicCaptureStatus(type: type, message: message);
    }
    return const RoomMusicCaptureStatus(type: 'unknown');
  }

  /// Must only be called after the current room token grants canPlayMusic.
  /// Android then displays its own microphone permission and MediaProjection
  /// consent prompts. Subscribe to [events] before calling this method.
  Future<void> start({required bool canPlayMusic}) async {
    if (_disposed) throw StateError('room_music_bridge_disposed');
    if (!canPlayMusic) {
      throw StateError('room_music_permission_required');
    }
    if (_startRequested) return;

    // Start receiving native events before Android starts the foreground
    // service; otherwise the one-time "started" event can be lost.
    _ensureNativeListener();
    _startRequested = true;
    try {
      await _methods.invokeMethod<bool>('start');
    } catch (_) {
      _startRequested = false;
      rethrow;
    }
  }

  Future<void> stop() async {
    if (_disposed) return;
    try {
      await _methods.invokeMethod<void>('stop');
    } finally {
      _startRequested = false;
    }
  }

  /// Call when the room audio service is permanently disposed.
  Future<void> dispose() async {
    if (_disposed) return;
    await stop();
    _disposed = true;
    await _nativeSubscription?.cancel();
    _nativeSubscription = null;
    await _controller.close();
  }
}

sealed class RoomMusicCaptureEvent {
  const RoomMusicCaptureEvent();
}

class RoomMusicPcmChunk extends RoomMusicCaptureEvent {
  const RoomMusicPcmChunk(this.bytes);
  final Uint8List bytes;
}

class RoomMusicCaptureStatus extends RoomMusicCaptureEvent {
  const RoomMusicCaptureStatus({
    required this.type,
    this.message,
    this.sampleRate,
    this.channels,
    this.encoding,
  });

  final String type;
  final String? message;
  final int? sampleRate;
  final int? channels;
  final String? encoding;
}
