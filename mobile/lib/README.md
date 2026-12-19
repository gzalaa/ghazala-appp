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
- Do not label the room seat mute flag as live microphone transport. Live audio publishing remains a separate integration.


### Room moderator management
- Owners can appoint, update, and remove up to 10 moderators from current room participants using the existing database RPCs.
- The panel exposes only the supported permissions for kick, room password, and chat clearing. Do not expose mute-chat or background permissions until their corresponding user-facing actions are implemented and verified.
- There is no room-specific kick audit log in the current schema/function behavior; do not present `admin_audit_events` as one.


### Live audio boundary
- The Flutter mobile client currently has no LiveKit dependency, token acquisition flow, or audio publishing/subscription implementation. Room seats and their mute flags are room-state data only; they do not provide live audio.
- Do not add a paid media provider or server credentials without explicit provider/setup approval. Keep the final multi-device audio test for after domain deployment.


### Room gift flow
- Gift cards load active catalog entries and their coin prices. Tap a gift to choose a recipient (room owner or seated member) and quantity, then submit through `ghazala_send_gift` with an idempotency key.
- Wallet deductions, gift event insertion, recipient notifications, revenue allocation, sender EXP, and PK support are handled by existing database functions/triggers. The client does not directly mutate wallet or gift-event tables.
- The realtime room history is read through existing `gift_events` RLS and publication. It is limited to the latest 30 entries in the UI.
- Animation playback is not wired; only the catalog name and price are shown until a supported asset source is confirmed.
