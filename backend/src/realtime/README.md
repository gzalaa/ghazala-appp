# Realtime boundary

Supabase Realtime remains the event transport for persisted room seats, room messages and gift events where publication and RLS permit it.

Before adding a subscription:
- verify the table is in the Realtime publication;
- verify SELECT RLS permits only the intended audience;
- define a stable event payload with UUID identifiers;
- handle reconnect, duplicate delivery and stale state;
- never treat a client event as proof that an action was authorized.

Do not add a parallel Socket.IO server until a documented requirement cannot be met with the current Supabase/LiveKit architecture.
