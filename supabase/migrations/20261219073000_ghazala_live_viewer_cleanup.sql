-- Remove stale LIVE viewer presence and keep cached viewer counts accurate.
-- Viewer heartbeats are refreshed every 45 seconds by live.html.
create or replace function private.cleanup_stale_live_viewers()
returns integer
language plpgsql
security definer
set search_path = pg_catalog, public, private
as $$
declare
  v_deleted integer := 0;
begin
  delete from public.ghazala_live_viewers v
  using public.ghazala_live_sessions s
  where s.id = v.session_id
    and s.status = 'live'
    and v.last_seen_at < now() - interval '3 minutes';

  get diagnostics v_deleted = row_count;

  update public.ghazala_live_sessions s
  set viewer_count = (
    select count(*)::integer
    from public.ghazala_live_viewers v
    where v.session_id = s.id
      and v.last_seen_at >= now() - interval '3 minutes'
  ),
  updated_at = now()
  where s.status = 'live'
    and s.viewer_count is distinct from (
      select count(*)::integer
      from public.ghazala_live_viewers v
      where v.session_id = s.id
        and v.last_seen_at >= now() - interval '3 minutes'
    );

  return v_deleted;
end;
$$;

revoke all on function private.cleanup_stale_live_viewers() from public, anon, authenticated;

select cron.unschedule(jobid)
from cron.job
where jobname = 'ghazala-live-cleanup-stale-viewers';

select cron.schedule(
  'ghazala-live-cleanup-stale-viewers',
  '* * * * *',
  'select private.cleanup_stale_live_viewers();'
);
