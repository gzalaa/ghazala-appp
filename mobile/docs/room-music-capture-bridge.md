# GHAZALA live room music capture bridge

Status: Android playback capture and PCM-to-Dart bridge are source-controlled on the development branch. LiveKit publishing and iOS capture are **not implemented**.

## Product contract

- Only the room owner and approved room moderators may start, pause, resume, or stop shared music.
- Other room members subscribe and listen; they never receive a music-publish control.
- Music is captured live from the moderator's phone. There is no song/document upload, file browser, or media library workflow.
- Music is a separate audio publication from the microphone. It must never publish a screen-video track.
- The existing authenticated `ghazala-media-token` Edge Function is the source of publish grants. Do not put LiveKit API credentials in the app.

## Verified SDK boundary

The app pins `livekit_client: 2.15.0`. In that SDK, `LocalAudioTrack.create()` obtains a track from `LocalTrack.createStream(AudioCaptureOptions)`, i.e. the normal capture-device path. The public Flutter documentation describes microphone publishing and screen sharing, but does not document a public custom-PCM `AudioSource`/track constructor. The SDK's native audio-frame capture API is for reading/rendering an existing track, not creating a new publishable track.

Consequently, sending captured PCM through a Dart `MethodChannel` alone is insufficient. The publishing bridge must reach the native WebRTC/LiveKit track layer (or a maintained SDK fork that exposes a supported custom audio source). Do not substitute `setScreenShareEnabled`: that can publish screen video and does not satisfy the music-only requirement.

## Android capture pipeline

1. Show capture only after the server-issued `canPlayMusic` grant is true and the owner/moderator explicitly taps Start.
2. Request the system MediaProjection consent flow; do not reuse or persist a projection grant.
3. Start a foreground service declared with `foregroundServiceType="mediaProjection"` and the corresponding foreground-service permissions for supported Android versions.
4. The Android source now requests `RECORD_AUDIO` and MediaProjection consent, starts a foreground service, builds `AudioPlaybackCaptureConfiguration` for `USAGE_MEDIA`/`USAGE_GAME`, and reads 48 kHz mono PCM16 from `AudioRecord`.
5. Stop and release `AudioRecord`, `MediaProjection`, and the foreground service on Stop, room disconnect, permission revocation, or loss of authorization.
6. The current Android service forwards PCM chunks over an EventChannel to Dart. This is a capture bridge only. The next step is to feed PCM into a native custom WebRTC audio source and publish only the audio track with the music/screen-share-audio source classification accepted by the server token grant.

Playback capture is limited by the source app's usage, capture policy, manifest opt-in/target SDK, and user profile. Protected or non-capturable streams must fail gracefully; never promise universal app-audio capture.

## iOS capture pipeline

1. Require the same server-issued music capability and an explicit user action.
2. Add a real Broadcast Upload Extension target to the generated Xcode project and configure ReplayKit broadcast initiation.
3. Receive ReplayKit audio sample buffers in the extension. The extension must not forward screen-video samples.
4. Feed audio samples to a native WebRTC custom audio source using a supported LiveKit iOS publishing integration; share only the minimum session metadata needed between the app and extension.
5. Stop the broadcast and release buffers/session state when the user stops, the broadcast ends, the room disconnects, or authorization is lost.

The current repository does not yet contain a complete Xcode project, so the extension target cannot be safely wired into a real app target until Flutter generates the complete iOS runner.

## Required authorization and lifecycle checks

- Client UI visibility is not authorization. The server token's `canPlayMusic` and allowed publish source remain authoritative.
- Re-check capability when obtaining the room token; if a moderator is removed, disconnect/stop music publishing rather than trusting stale UI state.
- Never let a music-only owner/moderator enable the microphone implicitly.
- On all error/disconnect paths, stop capture first and unpublish/stop the music track.
- The Dart bridge refuses to start unless the caller passes the server-issued `canPlayMusic` capability. This is a client-side guard, not a replacement for the server's LiveKit publish grant.
- Keep music controls separate from the microphone mute state and seat RPC.

## Build and verification gates

- The current mobile Android/iOS directories are partial scaffolds; Gradle wrapper/build files and the Xcode project are missing.
- Android source files now exist for the MediaProjection service, permission/consent flow, EventChannel PCM bridge, and Dart wrapper. They have not been compiled or device-tested.
- Flutter/Dart toolchains are not available in the current execution environment, so no `pub get`, analyzer, Android build, or iOS build can be claimed.
- No device capture test is performed during this development phase. As requested, full practical audio tests remain deferred until after domain deployment.
- Before claiming completion: generate runners with the approved Flutter stable toolchain; implement and compile the native capture modules; prove music is published as audio-only under the correct LiveKit source; verify owner/moderator-only authorization; then run the final practical room tests after domain deployment.
