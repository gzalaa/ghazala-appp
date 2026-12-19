# Android room music: native WebRTC source decision

Status: implementation boundary verified; native PCM-to-WebRTC source not yet implemented.

## Existing integration points verified against pinned dependencies

- `livekit_client 2.15.0` publishes a `LocalAudioTrack` by passing its underlying `flutter_webrtc` media track into the room's existing publisher PeerConnection.
- `flutter_webrtc 1.7.0` Android plugin creates and owns the `PeerConnectionFactory` used by its PeerConnections.
- The plugin exposes that exact factory through `FlutterWebRTCPlugin.sharedSingleton.getPeerConnectionFactory()`.
- The plugin also exposes `putLocalTrack` / `getLocalTrack` internally and wraps local audio tracks in its `LocalAudioTrack` adapter. LiveKit's Android bridge wraps that adapter in `LKLocalAudioTrack`.
- The pinned Flutter WebRTC Android artifact is `io.github.webrtc-sdk:android:150.7871.09`.

These points mean an Android implementation can be integrated into the same Flutter WebRTC factory and surfaced to LiveKit's existing track wrapper. A second PeerConnection or a second LiveKit room is not needed.

## Why PCM cannot be published by simply creating an AudioSource

The public Java `PeerConnectionFactory.createAudioSource(MediaConstraints)` path creates a normal WebRTC audio source backed by the factory's configured audio device module. In this application that module is the microphone capture path. It does not provide a public API to submit arbitrary PCM frames to an independent source.

The existing `ExternalAudioProcessingFactory` and JavaAudioDeviceModule sample callbacks are processing/observation hooks on the audio-device path. Reusing them would inject or mix music into microphone audio, which is explicitly not the product behavior.

The Android screen-audio capturer path in the current WebRTC SDK similarly routes captured samples through its audio buffer integration; it is not evidence of a second independent, arbitrary-PCM audio source.

## Required implementation

A supported implementation must add a native WebRTC audio source whose samples are fed by the existing MediaProjection capture service:

1. Keep the current Android MediaProjection permission flow and 48 kHz mono PCM16 capture.
2. Feed fixed 10 ms frames (960 bytes) into a bounded, timestamped native queue. Define overflow/backpressure behavior; never allow unbounded buffering.
3. Create an independent WebRTC audio track from a custom native audio source inside the same `PeerConnectionFactory` used by LiveKit.
4. Register the resulting native-backed `MediaStreamTrack` with flutter_webrtc's local-track registry so the LiveKit Android bridge can resolve and wrap it.
5. Publish it with LiveKit `TrackSource.screenShareAudio` (audio-only). Do not create a video track, invoke screen-share video APIs, or mix it into the microphone.
6. Enforce the server-issued `canPlayMusic` capability and LiveKit publish-source grant. Client checks are supplementary only.
7. On stop, permission revocation, room disconnect, or publication failure, stop capture, unpublish the music track, drain and release the native queue/source, and leave the microphone state unchanged.

## Build strategy and current blocker

The current app does not vendor the pinned libwebrtc source or a custom native audio-source JNI API. The WebRTC SDK dependency is a prebuilt AAR. A Kotlin-only wrapper around `createAudioSource` cannot supply arbitrary PCM without falling back to the microphone device module.

Therefore the next implementation unit is a controlled WebRTC SDK fork/native build that exposes a custom PCM-fed `AudioSourceInterface` and a Java/JNI factory method, followed by a small flutter_webrtc plugin bridge. This must be built against the exact pinned WebRTC revision and validated with Android compile/device tests before connecting it to LiveKit publication.

Do not:
- create a second PeerConnectionFactory and assume its tracks can safely be attached to LiveKit's factory;
- use internal Flutter constructors with fabricated or null tracks;
- mix PCM through `ExternalAudioProcessingFactory` or microphone callbacks;
- use screen-share video as a workaround;
- claim that PCM capture is a published room track.

## Current status

- Android capture and 10 ms PCM framing are source-controlled.
- Dart EventChannel subscription is established before native capture starts.
- Same-factory LiveKit/flutter_webrtc track ownership boundary is identified.
- Custom PCM-fed native WebRTC source and JNI are not implemented.
- Android/iOS scaffolds are partial; Flutter/Dart SDK is not installed in the current build environment.
- No build, device test, Supabase deployment, domain deployment, or branch merge has been performed.

## Pinned native dependency for the fork work

The current Flutter WebRTC Android plugin resolves `io.github.webrtc-sdk:android:150.7871.09`. The release metadata for this exact artifact identifies the upstream WebRTC source revision as:

- WebRTC SDK release: `150.7871.09`
- WebRTC source repository: `webrtc-sdk/webrtc`
- WebRTC source commit: `bcc1cac333ec91dde4fbc7ae5bc92008ed76c85e`
- WebRTC Android wrapper release commit: `030d6cb35cd9a90ed4309cd5da339922adcb6c4c`
- Android SDK release commit: `ceabf1aaee9a83bb571fb4e27dc591cc30123832`

The native implementation must be based on this exact source revision, not on a newer WebRTC API or a different prebuilt AAR. The release is a prebuilt binary, so adding Java/Kotlin code in the app alone cannot implement a custom native source. The fork must rebuild the Android WebRTC artifact and expose a JNI entry point that creates the custom source and track inside the existing factory.

No AAR override or native source fork has been committed yet: the upstream source checkout and build toolchain are not present in this Flutter app repository, and a source-compatible native patch must be prepared against the pinned revision before changing the app dependency. The app must continue using the current pinned artifact until that replacement is built and verified.

## Native source API shape confirmed from upstream WebRTC

The upstream Android JNI factory code confirms the supported ownership path: obtain the native `PeerConnectionFactory` behind the existing Java factory, create a native `AudioTrackInterface` with `CreateAudioTrack(id, AudioSourceInterface*)`, and wrap that returned native track through the Android `AudioTrack` Java object. The `AudioSourceInterface` is the fan-out source consumed by the track; its registered `AudioTrackSinkInterface` sinks receive PCM through `OnData(...)`.

This gives the implementation a concrete design boundary:

1. Implement a ref-counted custom `AudioSourceInterface` that owns a thread-safe, bounded PCM queue and dispatches timestamped frames to registered sinks on the WebRTC worker/audio delivery thread.
2. Add a JNI factory method that creates that source and calls the existing factory's `CreateAudioTrack` using the same native factory pointer used by flutter_webrtc.
3. Return the actual native audio track through the plugin's existing local-track registration/wrapping path. Do not create another factory or peer connection.
4. Publish the resulting Flutter `LocalAudioTrack` through LiveKit with `TrackSource.screenShareAudio`, while retaining the independent microphone track and server-side `canPlayMusic` grant.

Important distinction: `AudioSourceInterface` is a source-to-track fan-out contract, not itself a PCM input method. The custom implementation must provide the PCM-to-sink delivery mechanism, obey WebRTC thread/lifetime rules, and use the exact pinned source revision above. The upstream JNI file on the current WebRTC main branch is reference material only; it is not a substitute for verifying the same symbols and generated JNI bindings in pinned commit `bcc1cac333ec91dde4fbc7ae5bc92008ed76c85e`.

Reference implementation entry points:
- `sdk/android/src/jni/pc/peer_connection_factory.cc`: `JNI_PeerConnectionFactory_CreateAudioTrack` and `PeerConnectionFactoryFromJava`.
- `api/media_stream_interface.h`: `AudioSourceInterface` and `AudioTrackSinkInterface::OnData`.

The source patch itself is still not committed. This repository does not contain the upstream WebRTC checkout or a native Android build environment; generating a speculative C++ implementation without compiling it against the pinned revision would risk breaking the room audio stack.

## Flutter WebRTC plugin integration point (v1.7.0)

Inspection of the pinned `flutter_webrtc` v1.7.0 Android source confirms the Java-side integration boundary:

- `FlutterWebRTCPlugin.sharedSingleton` exposes `getPeerConnectionFactory()` and `getLocalTrack(trackId)`.
- `MethodCallHandlerImpl` owns the same `mFactory` used for PeerConnections and the synchronized `localTracks` registry.
- `putLocalTrack(trackId, LocalTrack)` registers a track so Flutter's `getLocalTrack` lookup can resolve it.
- The stock `audio/LocalAudioTrack` wrapper is specifically wired as a `JavaAudioDeviceModule.SamplesReadyCallback`; it mirrors microphone capture samples and must not be reused for the music source.

Therefore the plugin fork must add a dedicated music-track wrapper/registration method, not route playback PCM through `JavaAudioDeviceModule` sample callbacks. The new wrapper must hold the native `org.webrtc.AudioTrack` created by the custom native source and be registered with `putLocalTrack`; LiveKit then resolves it through the existing Flutter WebRTC track lookup.

The exact plugin files to patch in the fork are:
- `FlutterWebRTCPlugin.java`: expose a narrow public method to create/register/dispose the dedicated music track.
- `MethodCallHandlerImpl.java`: create the source/track using its existing `mFactory`; register and remove the wrapper under the existing `localTracks` lock.
- A dedicated `audio/RoomMusicLocalTrack.java`: wrap the native track without implementing microphone sample callbacks.
- Native JNI/C++ implementation in the rebuilt WebRTC Android artifact: accept 48 kHz mono PCM16 frames and feed the custom source.

Do not modify the existing microphone `LocalAudioTrack`, its ADM callback, or LiveKit's microphone track. The room music track is independent and is only published after the server token grants `screenShareAudio`.
