# Shared backend infrastructure

Cross-cutting concerns only: validated environment configuration, structured error types, request correlation, logging/redaction, input validation and common API contracts.

Do not place domain business rules here. Never log access tokens, payment secrets, full payment payloads, or sensitive user data. Any server operation must verify the Supabase JWT and derive the actor UUID from the verified identity.
