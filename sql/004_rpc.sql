-- 링크 공유 전용 RPC
-- - 로그인 필요 (auth.uid() 체크)
-- - visibility='link' 인 경우만
-- - RLS 우회(SECURITY DEFINER)지만 조건을 엄격히
create or replace function public.get_shared_review(p_share_token text)
returns table (
  review_id uuid,
  room_id uuid,
  vendor_name text,
  theme_name text,
  region text,

  overall_rating int,
  one_liner varchar,
  puzzle_quality int,
  story_direction int,
  set_device_quality int,
  fear int,
  puzzle_difficulty int,
  clear_difficulty int,

  visited_at date,
  success boolean,
  time_left_min int,
  party_size int,
  revisit_intent boolean,
  custom_genre varchar,
  content varchar,

  photo_paths text[],
  tags text[]
)
language plpgsql
security definer
set search_path = public
as $$
begin
  -- 로그인 필요
  if auth.uid() is null then
    raise exception 'Authentication required';
  end if;

  return query
  with r as (
    select *
    from public.reviews
    where visibility = 'link'
      and share_token = p_share_token
    limit 1
  )
  select
    r.id as review_id,
    rm.id as room_id,
    rm.vendor_name,
    rm.theme_name,
    rm.region,

    r.overall_rating,
    r.one_liner,
    r.puzzle_quality,
    r.story_direction,
    r.set_device_quality,
    r.fear,
    r.puzzle_difficulty,
    r.clear_difficulty,

    r.visited_at,
    r.success,
    r.time_left_min,
    r.party_size,
    r.revisit_intent,
    r.custom_genre,
    r.content,

    (
      select coalesce(array_agg(p.path order by p.sort_order), array[]::text[])
      from public.review_photos p
      where p.review_id = r.id
    ) as photo_paths,

    (
      select coalesce(array_agg(t.name order by t.name), array[]::text[])
      from public.review_tags rt
      join public.tags t on t.id = rt.tag_id
      where rt.review_id = r.id
    ) as tags
  from r
  join public.rooms rm on rm.id = r.room_id;
end;
$$;

-- 실행 권한: authenticated만
revoke all on function public.get_shared_review(text) from public;
grant execute on function public.get_shared_review(text) to authenticated;