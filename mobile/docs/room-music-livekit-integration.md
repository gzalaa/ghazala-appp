# GHAZALA room music — LiveKit publishing integration

## Goal and invariants

Publish live playback audio from the room owner's or an approved moderator's device to every room subscriber as a dedicated audio-only LiveKit publication.

- The music publication must use LiveKit source `screen_share_audio`.
- It must not publish a screen-video track.
- It must not carry the publisher's microphone audio.
- The regular microphone publication remains independent and follows the existing seat/mute RPC.
- Only the owner and approved `room_moderators` may obtain the server-side music publish grant.
- Members without that permission remain subscribe-only.
- No music-file upload, document manager, or local song library is part of this feature.

## Verified SDK findings (LiveKit Flutter 2.15.0 / Android SDK 2.15.0)

1. Flutter's `LocalAudioTrack.create()` calls `LocalTrack.createStream()`, which calls `getUserMedia({audio: ...})`. It creates a microphone-backed track. The constructor accepting a pre-existing `MediaStream` and `MediaStreamTrack` is internal to the SDK library.
2. Flutter's `LocalParticipant.publishAudioTrack()` publishes the supplied audio track and serializes its `TrackSource`. The Flutter enum includes `TrackSource.screenShareAudio`, so the publication protocol can represent a dedicated screen-share-audio publication once a genuine audio-only media track exists.
3. Android LiveKit SDK 2.15.0 contains `ScreenAudioCapturer`. It requires a `LocalVideoTrack` backed by `ScreenCapturerAndroid`, then reads MediaProjection playback audio. Its documented example attaches it to a `LocalAudioTrack` through `setAudioBufferCallback`.
4. `MixerAudioBufferCallback` explicitly mixes captured playback PCM into the original audio buffer. The documented ScreenAudioCapturer route therefore mixes into the microphone track; it is not a separate music track and must not be used for GHAZALA's requirement.
5. Flutter's LiveKit Android plugin wraps flutter_webrtc local audio tracks and exposes audio rendering/recording controls. It does not expose a public API to create a local audio track from arbitrary PCM frames. The existing Dart PCM EventChannel is only a capture bridge and does not create a WebRTC source.

## Required implementation boundary

A proper implementation needs a native WebRTC audio source whose outgoing frames are supplied by the playback-capture pipeline, rather than the microphone AudioDeviceModule. That source must be registered as a normal local audio MediaStreamTrack in the same PeerConnection used by LiveKit. Flutter LiveKit then needs a narrow supported adapter to wrap that existing track as a `LocalAudioTrack` with `TrackSource.screenShareAudio` and publish it through `LocalParticipant.publishAudioTrack()`.

The native adapter must:
- accept PCM from Android MediaProjection / AudioRecord;
- resample and frame data to the WebRTC audio source's expected format and clock;
- preserve timestamps and handle underruns/backpressure without blocking the capture service;
- expose start/stop/dispose and failure events;
- create no video source or screen-video publication;
- never inject PCM into the microphone's existing source;
- require the server-granted `canPlayMusic` capability before starting, while treating the LiveKit publish grant as authoritative.

The iOS counterpart needs a ReplayKit Broadcast Upload Extension that feeds the same conceptual audio-only native source. It is not implemented yet.


## Follow-up source inspection — Flutter/WebRTC boundary

The exact `livekit_client: 2.15.0` package metadata pins `flutter_webrtc: 1.7.0` and requires Dart `>=3.10.0` and Flutter `>=3.38.0`. The app's previous declared floor (`>=3.3.0`) was inconsistent with that dependency. `mobile/pubspec.yaml` now declares the actual minimum SDK versions.

The LiveKit Flutter `LocalAudioTrack` constructor that wraps an existing `MediaStream` and `MediaStreamTrack` is marked `@internal`. Its public `create()` factory obtains audio using `getUserMedia`, i.e. the default input device. The publication API itself accepts a `LocalAudioTrack` and sends its `TrackSource` in the LiveKit add-track request; it does not provide a public PCM-fed constructor.

The pinned `flutter_webrtc 1.7.0` Android plugin builds a shared `PeerConnectionFactory` with a `JavaAudioDeviceModule`. Its record-samples callback is an observer of microphone samples, not an injection API for a second independent track. Its `LocalAudioTrack` wrapper also wraps a WebRTC `AudioTrack` already created by that factory. Therefore, forwarding MediaProjection PCM to the existing samples callback would only observe or process the microphone capture path, not create a distinct outgoing publication.

No source-level supported public path was found to inject arbitrary PCM as a second outgoing audio track into the existing LiveKit peer connection. A valid implementation must either:
- add and maintain a small upstreamable extension to the pinned flutter_webrtc/LiveKit bridge that creates a WebRTC audio source from PCM within the same PeerConnectionFactory and returns a real MediaStreamTrack; or
- use a LiveKit-supported external audio-source API if/when one is exposed by the exact pinned SDK.

Do not call the `@internal` Dart constructor with a fake or null track, and do not create a second unrelated PeerConnectionFactory and pass its track into LiveKit's publisher. Neither path has been validated as safe or supported.

## Do not use these shortcuts

- Do not call `setScreenShareEnabled` merely to gain a MediaProjection handle; it creates/publishes a screen-video track.
- Do not attach `ScreenAudioCapturer` to the microphone track; it mixes music and microphone together.
- Do not create a second microphone track and label it music; that still captures microphone audio.
- Do not send PCM over Flutter MethodChannel/EventChannel and claim that it is a LiveKit publication.
- Do not add a music button until the native source, audio-only publication, authorization, and cleanup path are complete.

## Current project state

- Android MediaProjection playback capture and PCM-to-Dart bridge are source-controlled in the development branch.
- The bridge is capture-only and is not connected to LiveKit publishing.
- The source-controlled `ghazala-media-token` Edge Function grants `screen_share_audio` only to the room owner and approved moderators, but that source change has not been deployed.
- Android/iOS project scaffolds are incomplete; no Flutter/Dart SDK is available in the current execution environment, so compilation and device verification cannot be claimed.
- Final functional testing remains deferred until the application is deployed to its domain, as requested.

## Next engineering step

Implement and review the native WebRTC audio-source adapter and its Flutter wrapper as a dedicated, isolated change. Before implementation, pin and inspect the exact `flutter_webrtc 1.7.0` native dependency and confirm whether its bundled WebRTC binary exposes a supported external-audio-source injection interface. If it does not, the project needs a maintained native WebRTC fork/build with that interface; do not add speculative Kotlin calls to hidden or unavailable APIs.
