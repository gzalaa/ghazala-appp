-- LIVE gifts use the existing immutable gift event, wallet ledger and revenue split pipeline.
begin;
alter table public.gift_events
  add column if not exists live_session_id uuid references public.ghazala_live_sessions(id) on delete restrict;
create index if not exists gift_events_live_session_created_idx
  on public.gift_events(live_session_id,created_at desc) where live_session_id is not null;

create or replace function public.ghazala_notify_gift()
returns trigger language plpgsql security definer
set search_path to 'pg_catalog','public','auth','pg_temp'
as $function$
declare v_ar text; v_en text;
begin
 select name_ar,name_en into v_ar,v_en from public.gifts where id=new.gift_id;
 insert into public.notifications(user_id,actor_id,kind,title_ar,title_en,body_ar,body_en,payload)
 values(new.recipient_id,new.sender_id,'gift','وصلتك هدية','You received a gift',
        coalesce(v_ar,'هدية جديدة'),coalesce(v_en,'A new gift'),
        jsonb_build_object('gift_event_id',new.id,'room_id',new.room_id,
          'live_session_id',new.live_session_id,'gift_id',new.gift_id,'quantity',new.quantity));
 return new;
end
$function$;

create or replace function public.ghazala_live_send_gift(
 p_session_id uuid,p_gift_id uuid,p_quantity integer,p_idempotency_key text
) returns uuid
language plpgsql security definer
set search_path to 'pg_catalog','public','auth','pg_temp'
as $function$
declare
 v_uid uuid:=auth.uid(); v_host uuid; v_price bigint; v_total bigint;
 v_balance bigint; v_event_id uuid:=gen_random_uuid(); v_existing uuid; v_key text;
begin
 if v_uid is null then raise exception 'authentication_required' using errcode='28000'; end if;
 if p_session_id is null or p_gift_id is null then raise exception 'gift_parameters_required'; end if;
 if p_quantity is null or p_quantity<1 or p_quantity>100 then raise exception 'gift_quantity_out_of_range'; end if;
 if p_idempotency_key is null or length(trim(p_idempotency_key))<12 or length(p_idempotency_key)>120 then raise exception 'valid_idempotency_key_required'; end if;
 if not exists(select 1 from public.profiles where id=v_uid and is_suspended=false) then raise exception 'active_sender_required' using errcode='42501'; end if;
 select host_id into v_host from public.ghazala_live_sessions where id=p_session_id and status='live' and host_id<>v_uid for share;
 if v_host is null then raise exception 'live_session_unavailable'; end if;
 if not exists(select 1 from public.profiles where id=v_host and is_suspended=false) then raise exception 'active_host_required' using errcode='42501'; end if;
 if not exists(select 1 from public.ghazala_live_viewers where session_id=p_session_id and viewer_id=v_uid and last_seen_at>now()-interval '3 minutes') then raise exception 'active_live_viewer_required' using errcode='42501'; end if;
 if exists(select 1 from public.user_blocks where (blocker_id=v_uid and blocked_id=v_host) or (blocker_id=v_host and blocked_id=v_uid)) then raise exception 'gift_blocked_by_user_relationship'; end if;
 select coin_price into v_price from public.gifts where id=p_gift_id and is_active=true;
 if v_price is null or v_price<=0 then raise exception 'gift_unavailable'; end if;
 v_total:=v_price*p_quantity;
 if v_total<=0 then raise exception 'invalid_gift_total'; end if;
 v_key:='live-gift:'||v_uid::text||':'||p_idempotency_key;
 select coin_balance into v_balance from public.wallets where user_id=v_uid for update;
 if v_balance is null then raise exception 'wallet_not_found'; end if;
 select reference_id into v_existing from public.wallet_ledger where idempotency_key=v_key and user_id=v_uid and kind='gift_sent';
 if v_existing is not null then return v_existing; end if;
 if v_balance<v_total then raise exception 'insufficient_coin_balance'; end if;
 update public.wallets set coin_balance=coin_balance-v_total,updated_at=now() where user_id=v_uid and coin_balance>=v_total;
 if not found then raise exception 'insufficient_coin_balance'; end if;
 insert into public.gift_events(id,sender_id,recipient_id,room_id,live_session_id,gift_id,quantity,total_coins)
 values(v_event_id,v_uid,v_host,null,p_session_id,p_gift_id,p_quantity,v_total);
 insert into public.wallet_ledger(user_id,kind,coin_delta,egp_delta,reference_type,reference_id,idempotency_key,metadata)
 values(v_uid,'gift_sent',-v_total,0,'gift_event',v_event_id,v_key,
   jsonb_build_object('live_session_id',p_session_id,'recipient_id',v_host,'gift_id',p_gift_id,'quantity',p_quantity));
 return v_event_id;
end
$function$;
revoke all on function public.ghazala_live_send_gift(uuid,uuid,integer,text) from public,anon;
grant execute on function public.ghazala_live_send_gift(uuid,uuid,integer,text) to authenticated;

drop policy if exists gift_events_read_live_audience on public.gift_events;
create policy gift_events_read_live_audience on public.gift_events
for select to authenticated
using (
 live_session_id is not null and (
   sender_id=(select auth.uid()) or recipient_id=(select auth.uid()) or exists(
     select 1 from public.ghazala_live_viewers v
     where v.session_id=gift_events.live_session_id and v.viewer_id=(select auth.uid())
   )
 )
);
do $
begin
 if not exists(select 1 from pg_publication_tables where pubname='supabase_realtime' and schemaname='public' and tablename='gift_events') then
  alter publication supabase_realtime add table public.gift_events;
 end if;
end $;
commit;
