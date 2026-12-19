# Flutter application structure

The current app bootstrap and screens are still in `main.dart`. The shared dark theme has been extracted to `app/app_theme.dart`. Continue refactoring incrementally into this feature-first layout while preserving behavior:

```text
lib/
  app/             # GhazalaApp, AppGate, routing, theme, localization
  core/            # Supabase bootstrap, result/error types, shared utilities
  shared/
    widgets/       # reusable visual components
    models/        # cross-feature immutable models only
  features/
    auth/
    discovery/
    profile/
    inventory/
    wallet/
    rooms/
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
