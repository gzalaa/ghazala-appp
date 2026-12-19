-- The LIVE host is not a viewer and must not inflate viewer_count.
create or replace function public.ghazala_live_join_viewer(p_session_id uuid)
returns integer
language plpgsql
security definer
set search_path = pg_catalog, public, auth, pg_temp
as $$
declare
  v_uid uuid := auth.uid();
  v_status text;
  v_host uuid;
  v_suspended boolean;
  v_count integer;
begin
  if v_uid is null then
    raise exception 'authentication_required' using errcode='42501';
  end if;

  select is_suspended into v_suspended
  from public.profiles where id = v_uid;
  if coalesce(v_suspended, true) then
    raise exception 'account_unavailable' using errcode='42501';
  end if;

  select status, host_id into v_status, v_host
  from public.ghazala_live_sessions where id = p_session_id;
  if v_status is distinct from 'live' then
    raise exception 'live_not_available' using errcode='P0002';
  end if;

  if v_host is distinct from v_uid then
    insert into public.ghazala_live_viewers(session_id, viewer_id)
    values (p_session_id, v_uid)
    on conflict (session_id, viewer_id)
    do update set last_seen_at = now();
  end if;

  select count(*)::integer into v_count
  from public.ghazala_live_viewers
  where session_id = p_session_id
    and last_seen_at >= now() - interval '3 minutes';

  update public.ghazala_live_sessions
  set viewer_count = v_count, updated_at = now()
  where id = p_session_id and status = 'live';

  return v_count;
end;
$$;

create or replace function public.ghazala_live_leave_viewer(p_session_id uuid)
returns integer
language plpgsql
security definer
set search_path = pg_catalog, public, auth, pg_temp
as $$
declare
  v_uid uuid := auth.uid();
  v_count integer;
begin
  if v_uid is null then
    raise exception 'authentication_required' using errcode='42501';
  end if;

  delete from public.ghazala_live_viewers
  where session_id = p_session_id and viewer_id = v_uid;

  select count(*)::integer into v_count
  from public.ghazala_live_viewers
  where session_id = p_session_id
    and last_seen_at >= now() - interval '3 minutes';

  update public.ghazala_live_sessions
  set viewer_count = v_count, updated_at = now()
  where id = p_session_id and status = 'live';

  return v_count;
end;
$$;

revoke all on function public.ghazala_live_join_viewer(uuid) from public, anon;
grant execute on function public.ghazala_live_join_viewer(uuid) to authenticated;
revoke all on function public.ghazala_live_leave_viewer(uuid) from public, anon;
grant execute on function public.ghazala_live_leave_viewer(uuid) to authenticated;
