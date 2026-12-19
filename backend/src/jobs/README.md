# Background jobs

Use Supabase Cron/Edge Functions or a durable queue only when a workflow requires scheduled or retryable execution. Every job must be idempotent, observable, bounded and safe to retry.

VIP renewal and recharge settlement remain deferred to the final phase. Do not add a second VIP cron or payment scheduler during the current refactor.
