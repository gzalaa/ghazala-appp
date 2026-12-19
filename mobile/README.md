# GHAZALA Mobile (Flutter)

This folder contains the separate Flutter client. The existing HTML web client remains at the repository root and is not replaced.

## Requirements
- Flutter stable with Dart 3.3+
- Supabase project credentials supplied at build/run time

## Run
```sh
cd mobile
flutter pub get
flutter run --dart-define=SUPABASE_URL=https://febcaompqtklccrkfmrp.supabase.co --dart-define=SUPABASE_ANON_KEY=YOUR_SUPABASE_PUBLISHABLE_KEY
```

Never use a Supabase service-role or secret key in the mobile application.

## Current implementation
- Arabic RTL app shell and dark GHAZALA theme
- Supabase email/password sign-in and sign-out
- Bottom navigation shell
- Bag screen reads the signed-in user's inventory through `ghazala_get_my_inventory_v3`
- Equip/unequip actions call the existing inventory RPC contracts

Room audio uses the existing authenticated `ghazala-media-token` Edge Function and LiveKit Cloud. The mobile client never receives LiveKit API credentials. The room seat RPC remains authoritative for microphone publishing. The Android/iOS platform runner folders are not yet present in this repository; generate them with `flutter create --platforms=android,ios .` from this folder before native builds, then add the LiveKit microphone permissions documented in the LiveKit section below. Full functional audio testing remains deferred until the app is deployed to its domain, as requested.


## LiveKit audio integration
- Pinned Flutter client dependency: `livekit_client: ^2.15.0`.
- `GhazalaLiveKitRoomService` obtains short-lived room tokens from the existing `ghazala-media-token` Edge Function using the signed-in Supabase session.
- LiveKit API key/secret and the server URL remain server-side; no credentials are embedded in Flutter.
- Public listeners connect with subscribe-only grants. The Edge Function grants publishing only to the room owner or an eligible, non-moderation-muted seated member.
- Before enabling the local microphone, Flutter calls `ghazala_set_my_room_mic_state`; mute/unmute and disconnect synchronize the existing room-seat mic state.
- Remote audio is handled by the LiveKit Flutter SDK after connection/subscription.
- Native platform folders are not yet generated. Before Android/iOS builds, run `flutter create --platforms=android,ios .` inside `mobile/`. Ensure AndroidManifest.xml declares RECORD_AUDIO, ACCESS_NETWORK_STATE, CHANGE_NETWORK_STATE, MODIFY_AUDIO_SETTINGS and BLUETOOTH_CONNECT (plus the legacy Bluetooth permissions with maxSdkVersion 30). Add NSMicrophoneUsageDescription to iOS Info.plist. Background audio mode is not enabled yet.
- Do not run a practical multi-device audio test before domain deployment.
