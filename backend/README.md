# Ghazala backend

This directory is the boundary for trusted server-side application code. It does not introduce a second database or replace Supabase.

## Runtime decision
Supabase PostgreSQL + Auth + RLS + SQL RPCs + Edge Functions remain authoritative. Use Edge Functions for privileged workflows, external provider webhooks, and operations requiring server-held secrets. Keep transactional invariants close to the database in atomic SQL functions.

A standalone Express service, Dockerized PostgreSQL, or Redis is not part of the initial foundation. Add one only after a concrete scaling or integration requirement is documented.

## Planned structure
- `src/modules/<domain>/`: domain contracts, validation and service adapters.
- `src/realtime/`: authorized event subscriptions and event payload contracts.
- `src/jobs/`: scheduled maintenance and retryable background tasks.
- `src/shared/`: environment validation, structured errors, logging and common types.
- `../supabase/functions/`: deployable trusted Edge Functions.
- `../supabase/migrations/`: database schema and RPC history.

## Security
- Never place service-role keys in Flutter, browser JavaScript, or committed environment files.
- Derive user identity from the verified Supabase JWT.
- Validate ownership and staff permissions on every privileged operation.
- Use idempotency keys and append-only ledger records for money/coin mutations.
- Keep webhook secrets server-side and verify provider signatures.
- Do not trust user-editable profile metadata for authorization.

## Local configuration
See the repository root `.env.example` when added. Use placeholders only; real credentials belong in the deployment secret store.
