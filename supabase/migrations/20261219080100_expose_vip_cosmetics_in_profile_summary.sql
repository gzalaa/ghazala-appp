-- Expose only active VIP presentation metadata to authenticated profile viewers.
-- The RPC remains subject to the existing block and suspension checks.

CREATE OR REPLACE FUNCTION public.ghazala_public_profile_summary(p_target_user_id uuid)
RETURNS jsonb
LANGUAGE plpgsql
STABLE
SECURITY DEFINER
SET search_path TO 'pg_catalog', 'public', 'auth', 'pg_temp'
AS $function$
DECLARE
  v_uid uuid := (SELECT auth.uid());
  v_result jsonb;
BEGIN
  IF v_uid IS NULL THEN
    RAISE EXCEPTION 'authentication_required';
  END IF;
  IF p_target_user_id IS NULL THEN
    RAISE EXCEPTION 'profile_id_required';
  END IF;
  IF NOT EXISTS (
    SELECT 1 FROM public.profiles
    WHERE id = p_target_user_id AND is_suspended = false
  ) THEN
    RAISE EXCEPTION 'profile_unavailable';
  END IF;
  IF EXISTS (
    SELECT 1 FROM public.user_blocks
    WHERE (blocker_id = v_uid AND blocked_id = p_target_user_id)
       OR (blocker_id = p_target_user_id AND blocked_id = v_uid)
  ) THEN
    RAISE EXCEPTION 'interaction_blocked';
  END IF;

  SELECT jsonb_build_object(
    'followers_count', (SELECT count(*) FROM public.follows WHERE followed_id = p_target_user_id),
    'following_count', (SELECT count(*) FROM public.follows WHERE follower_id = p_target_user_id),
    'gifts_received_count', (SELECT count(*) FROM public.gift_events WHERE recipient_id = p_target_user_id),
    'is_following', EXISTS (
      SELECT 1 FROM public.follows
      WHERE follower_id = v_uid AND followed_id = p_target_user_id
    ),
    'vip_level', COALESCE(
      (SELECT s.current_level FROM public.user_vip_state s WHERE s.user_id = p_target_user_id),
      p.vip_level,
      0
    ),
    'vip_badge_code', (
      SELECT c.badge_code FROM public.user_vip_cosmetics c
      WHERE c.user_id = p_target_user_id AND c.expires_at > now()
    ),
    'vip_nickname_effect_code', (
      SELECT c.nickname_effect_code FROM public.user_vip_cosmetics c
      WHERE c.user_id = p_target_user_id AND c.expires_at > now()
    ),
    'vip_title_code', (
      SELECT c.title_code FROM public.user_vip_cosmetics c
      WHERE c.user_id = p_target_user_id AND c.expires_at > now()
    ),
    'vip_expires_at', (
      SELECT c.expires_at FROM public.user_vip_cosmetics c
      WHERE c.user_id = p_target_user_id AND c.expires_at > now()
    ),
    'is_host', (p.role::text = 'host'),
    'achievements', COALESCE((
      SELECT jsonb_agg(jsonb_build_object(
        'title_ar', a.title_ar,
        'description_ar', a.description_ar,
        'awarded_at', ua.awarded_at,
        'expires_at', ua.expires_at
      ) ORDER BY ua.awarded_at DESC)
      FROM public.user_achievements ua
      JOIN public.achievements a ON a.id = ua.achievement_id
      WHERE ua.user_id = p_target_user_id
        AND a.is_active = true
        AND (ua.expires_at IS NULL OR ua.expires_at > now())
    ), '[]'::jsonb)
  )
  INTO v_result
  FROM public.profiles p
  WHERE p.id = p_target_user_id;

  RETURN v_result;
END;
$function$;

REVOKE ALL ON FUNCTION public.ghazala_public_profile_summary(uuid) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.ghazala_public_profile_summary(uuid) TO authenticated;
