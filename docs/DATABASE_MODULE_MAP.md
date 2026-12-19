# Ghazala database module map

Inventory captured from the connected Supabase project's `public` base tables on 2026-12-19. This is a table-name inventory, not a complete schema or RLS audit.

| Domain | Existing tables |
|---|---|
| Identity and profiles | `profiles`, `follows`, `friendships`, `user_blocks`, `profile_visits`, `achievements`, `user_achievements` |
| Rooms and chat | `rooms`, `room_seats`, `room_moderators`, `room_messages`, `room_chat_mutes`, `room_capacity_requests` |
| LIVE | `ghazala_live_sessions`, `ghazala_live_viewers`, `ghazala_live_messages` |
| Gifts and creator revenue | `gifts`, `gift_events`, `gift_revenue_allocations`, `gift_design_templates` |
| Wallet and payments | `wallets`, `wallet_ledger`, `coin_topup_packages`, `payment_orders`, `payment_webhook_events`, `withdrawal_requests`, `platform_financial_settings` |
| Host earnings and targets | `host_target_tiers`, `host_activity_sessions`, `host_activation_days` |
| Agencies | `agencies`, `agency_members`, `agency_activation_requests`, `agency_transfer_audit` |
| Families | `families`, `family_members`, `family_requests`, `family_join_requests` |
| PK and regulated games | `pk_battles`, `regulated_game_catalog`, `country_game_licenses` |
| Notifications and reports | `notifications`, `reports`, `user_push_devices` |
| Admin and permissions | `staff_assignments`, `permission_catalog`, `role_permissions`, `admin_audit_events`, `platform_feature_flags` |
| Inventory and VIP (deferred final phase) | `store_items`, `user_inventory`, `vip_levels`, `vip_entitlements`, `vip_catalog_drafts`, `user_vip_state`, `user_vip_cosmetics`, `vip_xp_ledger` |
| Support moderation | `cs_moderation_actions`, `cs_permanent_ban_requests`, `cs_blocked_avatar_urls` |
| Platform content | `ghazala_banners` |
| Messaging | `conversations`, `conversation_members`, `messages` |

## Immediate audit priorities
1. Capture columns, constraints, indexes, foreign keys and function signatures per domain.
2. Audit RLS enabled state and policies for every exposed table.
3. Verify SECURITY DEFINER functions, search_path, grants and caller identity checks.
4. Check Realtime publication membership against actual product requirements.
5. Map each Flutter/web query to a table or RPC and remove duplicate business logic.
6. Keep VIP and recharge business-rule changes deferred until the final phase.

No database schema or user data was changed while generating this inventory.

## Initial RLS posture check

A live catalog query on 2026-12-19 found that all 64 public base tables currently have RLS enabled. Ten tables have no row policies and are granted only to `postgres` and `service_role` in the inspected table grants:

- `country_game_licenses`
- `cs_blocked_avatar_urls`
- `cs_moderation_actions`
- `cs_permanent_ban_requests`
- `gift_design_templates`
- `payment_webhook_events`
- `permission_catalog`
- `platform_financial_settings`
- `role_permissions`
- `vip_catalog_drafts`

This is consistent with service-only access, not proof of a vulnerability. Preserve this restricted posture unless a documented product requirement needs user access. The remaining 54 tables have at least one policy; policy correctness and function-level authorization still require per-domain review.

