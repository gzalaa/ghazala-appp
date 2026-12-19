-- Allow the live host to chat without creating a viewer-presence row.
-- The host remains excluded from viewer_count; viewers still require a fresh heartbeat.
create or replace function public.ghazala_live_send_message(p_session_id uuid, p_body text)
returns uuid
language plpgsql
security definer
set search_path to 'pg_catalog', 'public', 'auth', 'pg_temp'
as $function$
declare v_uid uuid:=auth.uid(); v_msg uuid; v_suspended boolean;
begin
 if v_uid is null then raise exception 'authentication_required' using errcode='42501'; end if;
 select is_suspended into v_suspended from public.profiles where id=v_uid;
 if coalesce(v_suspended,true) then raise exception 'account_unavailable' using errcode='42501'; end if;
 if char_length(btrim(coalesce(p_body,''))) not between 1 and 500 then raise exception 'invalid_message' using errcode='22023'; end if;
 if not exists(
   select 1 from public.ghazala_live_sessions s
   where s.id=p_session_id and s.status='live'
     and (
       s.host_id=v_uid
       or exists(select 1 from public.ghazala_live_viewers v
         where v.session_id=s.id and v.viewer_id=v_uid
           and v.last_seen_at>now()-interval '3 minutes')
     )
 ) then
  raise exception 'live_participation_required' using errcode='42501';
 end if;
 if exists(select 1 from public.ghazala_live_messages where session_id=p_session_id and sender_id=v_uid and deleted_at is null and created_at>now()-interval '2 seconds') then
  raise exception 'live_chat_rate_limited' using errcode='23505';
 end if;
 insert into public.ghazala_live_messages(session_id,sender_id,body)
 values(p_session_id,v_uid,btrim(p_body)) returning id into v_msg;
 return v_msg;
end
$function$;
