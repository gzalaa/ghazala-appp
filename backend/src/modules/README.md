# Backend domain modules

Planned module boundaries (implemented incrementally, not empty duplicate services):

- `auth`: session verification and account lifecycle integration.
- `profiles`: profile reads, edits, privacy, blocks and follows.
- `rooms`: room lifecycle, seats, moderators, messages and controls.
- `gifts`: catalog, gift events, creator split and PK support events.
- `wallet`: read models and trusted ledger-backed operations.
- `agencies`: agency, agent, BD and partner workflows.
- `families`: family requests, membership and permissions.
- `pk`: match lifecycle, scoring from eligible gifts and time windows.
- `notifications`: durable notifications and delivery adapters.
- `support`: complaint and support workflows.
- `inventory`: owned items and equip/unequip policies.
- `live`: separate LIVE sessions and media-token integration.

VIP and recharge are deliberately deferred to the final phase. Do not create duplicate Express routes for existing Supabase RPCs. Each module must document its source tables/RPCs, authorization rules, side effects and verification query before implementation.
