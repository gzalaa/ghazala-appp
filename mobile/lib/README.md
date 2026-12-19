# Flutter application structure

`main.dart` is now a small Supabase initialization entrypoint. The MaterialApp root, auth gate/setup notice, and signed-in home shell are separated under `app/`. Theme and feature screens are also extracted. Continue refactoring incrementally while preserving behavior:

```text
lib/
  app/
    ghazala_app.dart
    app_gate.dart
    home_shell.dart
    app_theme.dart
  core/            # Supabase client/config, result/error types, shared utilities
  shared/
    widgets/       # reusable visual components
    models/        # cross-feature immutable models only
  features/
    auth/presentation/sign_in_screen.dart
    discovery/presentation/discover_screen.dart
    profile/presentation/account_screen.dart
    profile/presentation/profile_header_card.dart
    inventory/presentation/bag_screen.dart
    wallet/presentation/wallet_screen.dart
    rooms/data/room_repository.dart  # read queries, realtime streams, audited RPC wrappers
    rooms/presentation/room_screens.dart
    live/
    notifications/
```

Each feature may contain `data/`, `domain/`, `presentation/` as its complexity warrants. Do not create empty layers solely for appearance.

Rules:
- Keep Supabase UUIDs as strings in Dart models.
- Use authenticated Supabase client/RLS and existing RPCs; never ship service-role credentials.
- Do not duplicate database business rules in UI.
- Keep VIP and recharge UI/business logic deferred to the final phase.
- Extract one coherent feature at a time and update imports in the same commit.
- Flutter/Dart build verification must be reported only when a real toolchain is available.


### Room chat data flow
- `RoomRepository.watchRoomMessages(roomId)` streams `room_messages` by its `id` primary key and room ID; the existing RLS policy limits visible rows to eligible room-chat participants.
- `RoomChatPanel` displays the stream and sends through `ghazala_send_room_message`; it does not write directly to the table.
- Keep chat authorization, mute checks, and message validation in the database RPC/RLS. Do not bypass them with direct client inserts.


### Room owner and moderator controls
- `RoomManagementPanel` loads the caller's room ownership and own moderator permissions, then shows only permitted actions.
- Owners can manage seat mute/lock and capacity. Thirty seats are exposed only to Super Admin.
- Moderators see kick, password, and clear-chat actions only when their corresponding `can_kick_users`, `can_lock_room`, or `can_clear_chat` flag is enabled.
- Every mutation calls its existing Supabase RPC; UI visibility is convenience only and server-side authorization remains authoritative.
- Live audio transport is implemented in `rooms/data/livekit_room_service.dart` using the existing authenticated `ghazala-media-token` Edge Function and `livekit_client`. The room-seat mic RPC is synchronized before publishing or unmuting; the server-issued `canPublish` grant is authoritative.
- `RoomAudioPanel` provides join/listen, speaker microphone mute/unmute, reconnect status, and leave-audio controls. Remote audio subscription/playback is handled by the LiveKit Flutter SDK.


### Room moderator management
- Owners can appoint, update, and remove up to 10 moderators from current room participants using the existing database RPCs.
- The panel exposes only the supported permissions for kick, room password, and chat clearing. Do not expose mute-chat or background permissions until their corresponding user-facing actions are implemented and verified.
- There is no room-specific kick audit log in the current schema/function behavior; do not present `admin_audit_events` as one.


### Live audio integration
- Flutter uses `livekit_client: ^2.15.0` and initializes `LiveKitClient` before `runApp`.
- `GhazalaLiveKitRoomService` calls the existing `ghazala-media-token` Edge Function with `{roomId, mode: audio}` and consumes only its short-lived token and server URL.
- The Edge Function remains the authority for room status, account suspension, room mode, seat eligibility, moderation mute, and publish/subscribe grants. Never add LiveKit API secrets to Flutter.
- Before publishing/unmuting, the client synchronizes `ghazala_set_my_room_mic_state`; disconnect best-effort mutes the room-seat state before tearing down LiveKit.
- `RoomAudioPanel` is mounted in `RoomInfoScreen`. Listeners can subscribe without publishing; only the server-granted speaker/owner sees microphone controls.
- Android/iOS runner directories are absent from this repository. Native platform scaffolding and microphone declarations must be added before native builds. The final multi-device audio test remains deferred until after domain deployment.


### Room gift flow
- Gift cards load active catalog entries and their coin prices. Tap a gift to choose a recipient (room owner or seated member) and quantity, then submit through `ghazala_send_gift` with an idempotency key.
- Wallet deductions, gift event insertion, recipient notifications, revenue allocation, sender EXP, and PK support are handled by existing database functions/triggers. The client does not directly mutate wallet or gift-event tables.
- The realtime room history is read through existing `gift_events` RLS and publication. It is limited to the latest 30 entries in the UI.
- Animation playback is not wired; only the catalog name and price are shown until a supported asset source is confirmed.


### PK battle flow
- The room PK panel reads the room's existing pk_battles stream (the table is already in supabase_realtime) and displays the two hosts, gift-support totals, and the five-minute countdown.
- The room owner can start a PK only against another active, seated, unlocked member; the existing ghazala_create_pk_battle RPC revalidates room ownership, both active accounts, block relationships, opponent seat, and the exact five-minute duration.
- Gift support is accumulated by the existing private.apply_pk_gift_support() trigger only when a gift is sent to one of the two hosts inside the active battle window. The winner is determined by the higher gift support total; equal totals produce no winner.
- Expired battles are finalized by the existing minute-scheduled private.finalize_expired_pk_battles() job. Participants can also request finalization through ghazala_finalize_pk_battle; both paths award the winner an inventory frame and the active pk_champion_monthly achievement for one month.
- The profile summary already filters expired achievements. The Flutter profile now prioritizes the active “بطل PK” title over the VIP title label while that PK achievement is valid.
- No new tables, RPCs, triggers, cron jobs, RLS policies, grants, or Realtime publication changes were made. This integration only uses the existing secured database paths.
- Source-level read-back checks are required. Flutter/Dart compilation and practical account-pair testing remain deferred until after domain deployment.
