
-- GHAZALA VIP XP, reward reconciliation, and 30-day renewal engine.
-- Recharge XP is awarded only when a Paymob coin_topup order transitions to paid.

CREATE TABLE IF NOT EXISTS public.user_vip_cosmetics (
  user_id uuid PRIMARY KEY REFERENCES public.profiles(id) ON DELETE CASCADE,
  vip_level smallint NOT NULL CHECK (vip_level BETWEEN 1 AND 20),
  badge_code text,
  nickname_effect_code text,
  title_code text,
  expires_at timestamptz NOT NULL,
  updated_at timestamptz NOT NULL DEFAULT now()
);

ALTER TABLE public.user_vip_cosmetics ENABLE ROW LEVEL SECURITY;
DROP POLICY IF EXISTS user_vip_cosmetics_read_own ON public.user_vip_cosmetics;
CREATE POLICY user_vip_cosmetics_read_own
  ON public.user_vip_cosmetics
  FOR SELECT TO authenticated
  USING ((SELECT auth.uid()) = user_id);
REVOKE ALL ON public.user_vip_cosmetics FROM anon, authenticated;
GRANT SELECT ON public.user_vip_cosmetics TO authenticated;

CREATE UNIQUE INDEX IF NOT EXISTS user_inventory_vip_item_unique
  ON public.user_inventory (user_id, item_type, item_code, source)
  WHERE source = 'vip';

CREATE OR REPLACE FUNCTION public.ghazala_sync_vip_rewards(
  p_user_id uuid,
  p_level smallint,
  p_expires_at timestamptz
)
RETURNS void
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = pg_catalog, public, pg_temp
AS $function$
DECLARE
  v_rewards jsonb;
  v_items jsonb;
  v_item jsonb;
  v_badge text;
  v_nickname text;
  v_title text;
BEGIN
  IF p_user_id IS NULL THEN
    RAISE EXCEPTION 'vip_user_required';
  END IF;

  IF p_level IS NULL OR p_level < 0 OR p_level > 20 THEN
    RAISE EXCEPTION 'invalid_vip_level';
  END IF;

  IF p_level = 0 THEN
    UPDATE public.user_inventory
       SET status = 'revoked', is_equipped = false
     WHERE user_id = p_user_id
       AND source = 'vip'
       AND status <> 'revoked';

    DELETE FROM public.user_vip_cosmetics WHERE user_id = p_user_id;

    UPDATE public.vip_entitlements
       SET expires_at = LEAST(expires_at, now())
     WHERE user_id = p_user_id
       AND expires_at > now();
    RETURN;
  END IF;

  IF p_expires_at IS NULL OR p_expires_at <= now() THEN
    RAISE EXCEPTION 'vip_expiry_must_be_future';
  END IF;

  SELECT rewards_json
    INTO v_rewards
    FROM public.vip_levels
   WHERE level = p_level
     AND is_configured = true;

  IF NOT FOUND THEN
    RAISE EXCEPTION 'vip_level_not_configured';
  END IF;

  v_items := COALESCE(v_rewards -> 'items', '[]'::jsonb);
  IF jsonb_typeof(v_items) <> 'array' THEN
    RAISE EXCEPTION 'vip_rewards_items_must_be_array';
  END IF;

  v_badge := NULLIF(v_rewards ->> 'badge', '');
  v_nickname := NULLIF(v_rewards ->> 'nickname_effect', '');
  v_title := NULLIF(v_rewards ->> 'title', '');

  -- Revoke VIP items no longer included in the user's entitled level.
  -- Store/event inventory is never touched.
  UPDATE public.user_inventory i
     SET status = 'revoked',
         is_equipped = false
   WHERE i.user_id = p_user_id
     AND i.source = 'vip'
     AND i.status <> 'revoked'
     AND NOT EXISTS (
       SELECT 1
         FROM jsonb_array_elements(v_items) AS reward(item)
        WHERE reward.item ->> 'item_type' = i.item_type
          AND reward.item ->> 'item_code' = i.item_code
     );

  -- Grant/renew exactly the rewards belonging to the resulting VIP level.
  FOR v_item IN SELECT value FROM jsonb_array_elements(v_items)
  LOOP
    IF NULLIF(v_item ->> 'item_type', '') IS NULL
       OR NULLIF(v_item ->> 'item_code', '') IS NULL THEN
      RAISE EXCEPTION 'invalid_vip_reward_item';
    END IF;

    INSERT INTO public.user_inventory
      (user_id, item_type, item_code, source, is_equipped, expires_at, status)
    VALUES
      (p_user_id, v_item ->> 'item_type', v_item ->> 'item_code',
       'vip', false, p_expires_at, 'active')
    ON CONFLICT (user_id, item_type, item_code, source) WHERE source = 'vip'
    DO UPDATE SET
      expires_at = EXCLUDED.expires_at,
      status = 'active',
      is_equipped = CASE
        WHEN public.user_inventory.status = 'active'
          THEN public.user_inventory.is_equipped
        ELSE false
      END;
  END LOOP;

  INSERT INTO public.user_vip_cosmetics
    (user_id, vip_level, badge_code, nickname_effect_code, title_code, expires_at, updated_at)
  VALUES
    (p_user_id, p_level, v_badge, v_nickname, v_title, p_expires_at, now())
  ON CONFLICT (user_id) DO UPDATE SET
    vip_level = EXCLUDED.vip_level,
    badge_code = EXCLUDED.badge_code,
    nickname_effect_code = EXCLUDED.nickname_effect_code,
    title_code = EXCLUDED.title_code,
    expires_at = EXCLUDED.expires_at,
    updated_at = now();

  -- Keep the legacy entitlement table aligned with the XP state.
  UPDATE public.vip_entitlements
     SET expires_at = LEAST(expires_at, now())
   WHERE user_id = p_user_id
     AND vip_level <> p_level
     AND expires_at > now();

  UPDATE public.vip_entitlements
     SET expires_at = p_expires_at
   WHERE user_id = p_user_id
     AND vip_level = p_level
     AND expires_at > now();

  IF NOT FOUND THEN
    INSERT INTO public.vip_entitlements
      (user_id, vip_level, starts_at, expires_at, source)
    VALUES
      (p_user_id, p_level, now(), p_expires_at, 'vip_xp_cycle');
  END IF;
END;
$function$;

REVOKE ALL ON FUNCTION public.ghazala_sync_vip_rewards(uuid, smallint, timestamptz)
  FROM PUBLIC, anon, authenticated;

CREATE OR REPLACE FUNCTION public.ghazala_apply_vip_xp_from_paid_topup()
RETURNS trigger
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = pg_catalog, public, pg_temp
AS $function$
DECLARE
  v_level smallint;
  v_xp bigint;
  v_req bigint;
  v_started timestamptz;
  v_expires timestamptz;
  v_state public.user_vip_state%ROWTYPE;
  v_rows integer;
  v_reference text;
BEGIN
  IF NEW.order_type <> 'coin_topup'
     OR NEW.status <> 'paid'
     OR NEW.coin_amount IS NULL
     OR NEW.coin_amount <= 0 THEN
    RETURN NEW;
  END IF;

  INSERT INTO public.user_vip_state (user_id)
  VALUES (NEW.user_id)
  ON CONFLICT (user_id) DO NOTHING;

  SELECT *
    INTO v_state
    FROM public.user_vip_state
   WHERE user_id = NEW.user_id
   FOR UPDATE;

  v_reference := 'payment-order:' || NEW.id::text;

  INSERT INTO public.vip_xp_ledger
    (user_id, delta_xp, balance_after, reason, reference_id)
  VALUES
    (NEW.user_id, NEW.coin_amount, v_state.vip_xp + NEW.coin_amount,
     'recharge', v_reference)
  ON CONFLICT (user_id, reason, reference_id) DO NOTHING;

  GET DIAGNOSTICS v_rows = ROW_COUNT;
  IF v_rows = 0 THEN
    RETURN NEW;
  END IF;

  v_xp := v_state.vip_xp + NEW.coin_amount;
  v_level := v_state.current_level;

  -- Process all levels reached by this confirmed top-up. The final level
  -- starts one fresh 30-day cycle; intermediate levels do not start timers.
  LOOP
    EXIT WHEN v_level >= 20;

    SELECT upgrade_xp_req
      INTO v_req
      FROM public.vip_levels
     WHERE level = v_level + 1
       AND is_configured = true;

    EXIT WHEN NOT FOUND OR v_req IS NULL OR v_xp < v_req;

    v_xp := v_xp - v_req;
    v_level := v_level + 1;

    INSERT INTO public.vip_xp_ledger
      (user_id, delta_xp, balance_after, reason, reference_id)
    VALUES
      (NEW.user_id, -v_req, v_xp, 'upgrade_burn',
       v_reference || ':upgrade:' || v_level::text)
    ON CONFLICT (user_id, reason, reference_id) DO NOTHING;
  END LOOP;

  IF v_level > v_state.current_level THEN
    v_started := now();
    v_expires := v_started + interval '30 days';
    PERFORM public.ghazala_sync_vip_rewards(NEW.user_id, v_level, v_expires);

    UPDATE public.user_vip_state
       SET current_level = v_level,
           vip_xp = v_xp,
           cycle_started_at = v_started,
           cycle_expires_at = v_expires,
           status = 'active',
           updated_at = now()
     WHERE user_id = NEW.user_id;
  ELSE
    UPDATE public.user_vip_state
       SET vip_xp = v_xp,
           updated_at = now()
     WHERE user_id = NEW.user_id;
  END IF;

  RETURN NEW;
END;
$function$;

REVOKE ALL ON FUNCTION public.ghazala_apply_vip_xp_from_paid_topup()
  FROM PUBLIC, anon, authenticated;

DROP TRIGGER IF EXISTS payment_orders_vip_xp_after_paid_topup ON public.payment_orders;
CREATE TRIGGER payment_orders_vip_xp_after_paid_topup
AFTER UPDATE OF status ON public.payment_orders
FOR EACH ROW
WHEN (
  OLD.status IS DISTINCT FROM NEW.status
  AND NEW.status = 'paid'
  AND NEW.order_type = 'coin_topup'
)
EXECUTE FUNCTION public.ghazala_apply_vip_xp_from_paid_topup();

CREATE OR REPLACE FUNCTION public.ghazala_process_vip_renewals(p_batch_size integer DEFAULT 100)
RETURNS integer
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = pg_catalog, public, pg_temp
AS $function$
DECLARE
  v_row record;
  v_count integer := 0;
  v_batch_size integer := LEAST(GREATEST(COALESCE(p_batch_size, 100), 1), 500);
  v_keep_req bigint;
  v_xp bigint;
  v_new_level smallint;
  v_new_started timestamptz;
  v_new_expires timestamptz;
  v_cycle_reference text;
BEGIN
  FOR v_row IN
    SELECT s.user_id, s.current_level, s.vip_xp, s.cycle_expires_at,
           l.keep_xp_req, l.validity_days
      FROM public.user_vip_state s
      JOIN public.vip_levels l ON l.level = s.current_level
     WHERE s.current_level > 0
       AND s.cycle_expires_at IS NOT NULL
       AND s.cycle_expires_at <= now()
       AND l.is_configured = true
     ORDER BY s.cycle_expires_at
     LIMIT v_batch_size
     FOR UPDATE OF s SKIP LOCKED
  LOOP
    v_keep_req := COALESCE(v_row.keep_xp_req, 0);
    v_xp := v_row.vip_xp;
    v_new_started := now();
    v_new_expires := v_new_started + make_interval(days => COALESCE(v_row.validity_days, 30));
    v_cycle_reference := 'cycle-expiry:' || v_row.user_id::text || ':' ||
      to_char(v_row.cycle_expires_at AT TIME ZONE 'UTC', 'YYYYMMDDHH24MISSMS');

    IF v_xp >= v_keep_req THEN
      IF v_keep_req > 0 THEN
        INSERT INTO public.vip_xp_ledger
          (user_id, delta_xp, balance_after, reason, reference_id)
        VALUES
          (v_row.user_id, -v_keep_req, v_xp - v_keep_req,
           'cycle_keep_burn', v_cycle_reference)
        ON CONFLICT (user_id, reason, reference_id) DO NOTHING;
      END IF;

      UPDATE public.user_vip_state
         SET vip_xp = v_xp - v_keep_req,
             cycle_started_at = v_new_started,
             cycle_expires_at = v_new_expires,
             status = 'active',
             updated_at = now()
       WHERE user_id = v_row.user_id;

      PERFORM public.ghazala_sync_vip_rewards(
        v_row.user_id, v_row.current_level, v_new_expires
      );
    ELSE
      v_new_level := GREATEST(v_row.current_level - 1, 0);

      IF v_xp > 0 THEN
        INSERT INTO public.vip_xp_ledger
          (user_id, delta_xp, balance_after, reason, reference_id)
        VALUES
          (v_row.user_id, -v_xp, 0, 'cycle_reset_wipe', v_cycle_reference)
        ON CONFLICT (user_id, reason, reference_id) DO NOTHING;
      END IF;

      IF v_new_level > 0 THEN
        UPDATE public.user_vip_state
           SET current_level = v_new_level,
               vip_xp = 0,
               cycle_started_at = v_new_started,
               cycle_expires_at = v_new_expires,
               status = 'active',
               updated_at = now()
         WHERE user_id = v_row.user_id;
      ELSE
        UPDATE public.user_vip_state
           SET current_level = 0,
               vip_xp = 0,
               cycle_started_at = NULL,
               cycle_expires_at = NULL,
               status = 'active',
               updated_at = now()
         WHERE user_id = v_row.user_id;
      END IF;

      PERFORM public.ghazala_sync_vip_rewards(
        v_row.user_id, v_new_level, CASE WHEN v_new_level > 0 THEN v_new_expires ELSE NULL END
      );
    END IF;

    v_count := v_count + 1;
  END LOOP;

  RETURN v_count;
END;
$function$;

REVOKE ALL ON FUNCTION public.ghazala_process_vip_renewals(integer)
  FROM PUBLIC, anon, authenticated;
GRANT EXECUTE ON FUNCTION public.ghazala_process_vip_renewals(integer)
  TO service_role;

-- Run due VIP renewals every five minutes. Each batch is row-locked and safe
-- against concurrent workers; the expiry timestamp is the cycle idempotency key.
DO $schedule$
DECLARE
  v_job_id bigint;
BEGIN
  SELECT jobid INTO v_job_id
    FROM cron.job
   WHERE jobname = 'ghazala-vip-renewal-batch'
   LIMIT 1;

  IF v_job_id IS NOT NULL THEN
    PERFORM cron.unschedule(v_job_id);
  END IF;

  PERFORM cron.schedule(
    'ghazala-vip-renewal-batch',
    '*/5 * * * *',
    'SELECT public.ghazala_process_vip_renewals(100);'
  );
END;
$schedule$;
