-- Align VIP reward catalog with the approved GHAZALA level map.
-- Keep titles in user_vip_cosmetics; inventory item_type uses entrance_effect.

UPDATE public.vip_levels AS vl
SET rewards_json = jsonb_build_object(
  'badge', 'vip_badge_' || vl.level::text,
  'nickname_effect', CASE WHEN vl.level >= 5 THEN 'vip_nick_' || vl.level::text ELSE NULL END,
  'title', CASE WHEN vl.level >= 17 THEN 'vip_title_' || vl.level::text ELSE NULL END,
  'items', (
    SELECT COALESCE(
      jsonb_agg(
        jsonb_build_object(
          'item_type', r.item_type,
          'item_code', 'vip_' || r.code_prefix || '_' || vl.level::text
        ) ORDER BY r.sort_order
      ),
      '[]'::jsonb
    )
    FROM (VALUES
      ('frame', 'frame', 1, 1),
      ('bubble', 'bubble', 2, 2),
      ('entrance_effect', 'entrance', 4, 3),
      ('vehicle', 'vehicle', 10, 4),
      ('room_bg', 'room_bg', 17, 5),
      ('profile_bg', 'profile_bg', 18, 6),
      ('throne', 'throne', 17, 7)
    ) AS r(item_type, code_prefix, min_level, sort_order)
    WHERE vl.level >= r.min_level
  )
),
updated_at = now()
WHERE vl.level BETWEEN 1 AND 20;
