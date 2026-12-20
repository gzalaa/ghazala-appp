# GHAZALA App (Flutter)

Migration copy from the previous `mobile/` source. The old folder is intentionally retained until validation is complete.

The app's brand mark is kept as SVG and rendered with `flutter_svg`.

This folder contains the separate Flutter client. The existing HTML web client remains at the repository root and is not replaced.

## Requirements
- Flutter stable 3.38 or newer, with Dart 3.10 or newer (required by `livekit_client: 2.15.0`).
- Supabase project credentials supplied at build/run time

## Run
```sh
cd ghazala_app
flutter pub get
flutter run --dart-define=SUPABASE_URL=https://febcaompqtklccrkfmrp.supabase.co --dart-define=SUPABASE_ANON_KEY=YOUR_SUPABASE_PUBLISHABLE_KEY
```

Never use a Supabase service-role or secret key in the ghazala_app application.

## Current implementation
- Arabic RTL app shell and dark GHAZALA theme
- Passwordless Supabase OTP sign-in/registration by email or phone; the optional display name and Arabic language are passed as Auth user metadata for the existing profile bootstrap trigger.
- Bottom navigation shell
- Bag screen reads the signed-in user's inventory through `ghazala_get_my_inventory_v3`
- Equip/unequip actions call the existing inventory RPC contracts

Room audio uses the existing authenticated `ghazala-media-token` Edge Function and LiveKit Cloud. The ghazala_app client never receives LiveKit API credentials. The room seat RPC remains authoritative for microphone publishing. Android and iOS platform folders are present as partial scaffolds, but the generated Gradle wrapper/build files and Xcode project are not yet present. Do not treat either platform as build-ready until a Flutter toolchain generates and validates the complete runners. Full functional audio, camera and media-upload testing remains deferred until the app is deployed to its domain, as requested.

## Native permissions: microphone, camera, photos, videos and audio files

The app should request sensitive permissions only when the user opens the feature that needs them. Use the system Photo Picker for selecting photos and videos. Do not add a document manager, document upload, or song-file upload feature. Room music is intended to be shared live from the room owner's or an authorized moderator's phone, not uploaded into GHAZALA.

### Android

The current `ghazala_app/android/app/src/main/AndroidManifest.xml` includes internet, microphone, camera, network/audio routing and Bluetooth permissions. No broad storage or audio-library permission is added.

For images/videos, use Android Photo Picker. Do not add Storage Access Framework, document upload, `READ_MEDIA_AUDIO`, or `MANAGE_EXTERNAL_STORAGE` for a file-upload workflow. Live room music capture on Android requires a separate, explicit system playback-capture consent flow (MediaProjection) and is subject to Android's playback-capture policy; some apps/audio streams cannot be captured. Do not start capture without the user's explicit OS consent.

### iOS

The current `ghazala_app/ios/Runner/Info.plist` includes microphone, camera and photo-library usage descriptions.

The add-to-library key is needed only for a feature that saves media into Photos; remove it if the app will never save media there. Do not add a document picker, song-file upload, or Apple Music library integration. Live room music capture on iOS requires a ReplayKit broadcast extension and explicit user action; capture availability and other-app audio restrictions must be verified before implementation.

### Permission behavior
- Ask for camera and microphone permission only when starting capture or joining a publish-enabled audio/video experience.
- Ask for photo access only when the user chooses to select media; prefer the operating system's limited-selection picker.
- Do not provide a document or song-file picker.
- Live room music sharing is partially implemented on Android at the capture layer: MediaProjection consent and live playback PCM capture are present in source, but publishing into LiveKit is not yet connected. iOS still requires a ReplayKit Broadcast Upload Extension.
- Handle denied/restricted permissions gracefully and let the user continue using unrelated app features.
- Do not request camera, microphone or media permissions at first app launch.

## LiveKit audio integration
- Flutter client dependency: `livekit_client: 2.15.0`.
- `GhazalaLiveKitRoomService` obtains short-lived room tokens from the existing `ghazala-media-token` Edge Function using the signed-in Supabase session.
- LiveKit API key/secret and the server URL remain server-side; no credentials are embedded in Flutter.
- Public listeners connect with subscribe-only grants. The Edge Function grants publishing only to the room owner or an eligible, non-moderation-muted seated member.
- Before enabling the local microphone, Flutter calls `ghazala_set_my_room_mic_state`; mute/unmute and disconnect synchronize the existing room-seat mic state.
- Remote audio is handled by the LiveKit Flutter SDK after connection/subscription.
- The source-controlled `supabase/functions/ghazala-media-token/index.ts` returns separate `canPublishMic` and `canPlayMusic` capabilities. This prevents an owner/moderator with music-only permission from being shown microphone publishing controls. The owner and users present in `room_moderators` receive the LiveKit `screen_share_audio` source grant; seated, non-moderation-muted members receive microphone publishing only. Public listeners remain subscribe-only. This Edge Function source change is committed to the development branch only and has not been deployed to Supabase.
- The Flutter service now keeps microphone and music permissions separate; music-only permission never enables the microphone UI. Android now has source-controlled MediaProjection consent, an AudioRecord playback-capture foreground service, and an EventChannel/Dart bridge that emits 48 kHz mono PCM16 chunks. This is capture-only: the PCM is not yet published to LiveKit. iOS still needs a ReplayKit Broadcast Upload Extension and Xcode extension target. Captured audio must be published as a separate LiveKit `screen_share_audio` track without exposing a screen-video track. Do not promise capture of protected or non-capturable third-party audio. Other room members are listeners only.
- Native platform folders are partial scaffolds. Android capture source is present, but Gradle wrapper/build files are still missing. The iOS Xcode project and ReplayKit extension target are also missing. Do not treat either platform as build-ready. Background audio mode is not enabled yet.
- Do not run a practical multi-device audio, camera or media-upload test before domain deployment.

Detailed native music-capture integration boundary and implementation gates: [Room music capture bridge](docs/room-music-capture-bridge.md).


## Additional ghazala_app integrations — 2026-12-19
- Auth screen uses Supabase OTP for both first-time registration and later sign-in. The optional display name and preferred language are sent as user metadata so the existing Auth profile/wallet bootstrap trigger can populate the profile. Delivery still depends on the project's existing email/SMS provider settings; those settings are not changed by this app code.
- Home navigation opens an in-app notifications inbox backed by `public.notifications`. It reads only the signed-in user's rows under existing RLS and updates only `read_at` when an item is opened.
- Notification delivery/push-device registration is not included in this inbox integration; native push setup remains separate work.
- These screens are source-controlled only and have not been compiled or runtime-tested in this environment.
