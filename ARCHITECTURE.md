# GHAZALA Architecture

## Goal
Organize the existing Ghazala product into maintainable modules without replacing working features or duplicating business logic.

## Current foundation
- Supabase Auth, PostgreSQL, Row Level Security, SQL functions/RPCs, Storage and Realtime remain the system of record.
- Flutter in `mobile/` is the native application target.
- Existing HTML pages remain the current web/admin surfaces until each is deliberately migrated.
- Existing asset catalog remains under `assets/`.

## Target repository layout
```text
backend/
  src/
    modules/       # domain boundaries and contracts for server-side capabilities
    realtime/      # realtime event adapters and authorization
    jobs/          # scheduled/background work
    shared/        # configuration, errors, logging, validation
supabase/
  migrations/      # versioned database changes
  functions/       # Edge Functions for trusted server operations
mobile/
  lib/
    app/           # app bootstrap, routing, theme, localization
    core/          # shared infrastructure and error handling
    features/      # feature-first UI, state and data access
    shared/        # reusable widgets and design system
admin/             # future isolated administration frontend
assets/            # approved brand and product assets
```

## Domain modules
Auth and profiles; discovery and social graph; rooms and moderation; gifts and creator earnings; wallet ledger; agencies and teams; families; PK competitions; notifications; support; store and inventory; LIVE video. VIP and recharge gateway remain scheduled for the final implementation phase as previously agreed.

## Non-negotiable architecture rules
1. UUID identifiers from Supabase are used end-to-end.
2. Supabase remains the single source of truth; do not introduce a second PostgreSQL database.
3. Financial balances are changed only by trusted database functions or server-side operations with atomic ledger writes and idempotency.
4. Authorization is derived from the authenticated session and trusted database roles, never from client-supplied actor IDs or user metadata.
5. Every exposed table has RLS; privileged functions have explicit grants and a documented threat model.
6. Realtime is for event delivery, not a substitute for authorization or durable state.
7. Do not add Redis, Dockerized Postgres, or a parallel Express API unless a measured requirement justifies it.
8. Preserve current product rules and existing migrations; no destructive schema rewrites during structural refactoring.
9. Keep unsupported UI actions visibly disabled or clearly marked as pending integration.
10. Final account-pair, audio/video, and full end-to-end testing remains deferred until the domain deployment.

## Refactoring sequence
1. Inventory existing database objects, migrations, web pages and Flutter screens.
2. Establish module boundaries and move Flutter code feature-by-feature with imports preserved.
3. Extract shared data access and typed models; keep Supabase RPCs authoritative.
4. Add backend Edge Functions only for trusted operations that cannot safely live in the client.
5. Add CI/static checks and security review.
6. Complete final VIP and recharge gateway phase, then domain deployment and full testing.

This document describes the target structure; it does not claim that all target folders or services are implemented.
