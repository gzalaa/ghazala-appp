import 'dart:typed_data';

import 'package:flutter/services.dart';

/// Android MediaProjection playback-capture bridge.
///
/// PCM is delivered to Dart for the next native WebRTC publishing stage.
/// This class deliberately does not create a LiveKit publication by itself.
class GhazalaRoomMusicCaptureBridge {
  static const MethodChannel _methods =
      MethodChannel('com.ghazala.app/room_music_capture');
  static const EventChannel _events =
      EventChannel('com.ghazala.app/room_music_capture_events');

  Stream<RoomMusicCaptureEvent>? _eventStream;

  Stream<RoomMusicCaptureEvent> get events {
    return _eventStream ??= _events.receiveBroadcastStream().map((event) {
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
    });
  }

  /// Must only be called after the current room token grants canPlayMusic.
  /// Android then displays its own audio permission and MediaProjection consent.
  Future<void> start({required bool canPlayMusic}) async {
    if (!canPlayMusic) {
      throw StateError('room_music_permission_required');
    }
    await _methods.invokeMethod<bool>('start');
  }

  Future<void> stop() async {
    await _methods.invokeMethod<void>('stop');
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
