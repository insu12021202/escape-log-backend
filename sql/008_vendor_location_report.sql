-- ===============================================================
-- 008 결과 표 — "확실 / 애매(owner 확인 필요)"
-- ===============================================================
-- scripts/geocode_vendors.ts 가 만든 update.sql 을 적용한 뒤 읽기 전용으로 실행한다. 데이터를 바꾸지 않는다.
-- (적용 전에는 스크립트가 같이 만드는 report.md 가 같은 표다)

-- 1) 확실: 좌표 확정
select v.name as 지점, v.region as 지역, v.road_address as 도로명, v.address as 지번,
       round(v.lat::numeric, 6) as lat, round(v.lng::numeric, 6) as lng, v.place_url
from public.vendors v
where v.geo_status = 'ok'
order by v.region, v.name;

-- 2) 애매: owner 확인 필요 (후보 1~3개)
select v.name as 지점, v.region as 지역, c.ord as 후보,
       c.value ->> 'place_name'   as 장소명,
       c.value ->> 'category_name' as 분류,
       coalesce(c.value ->> 'road_address', c.value ->> 'address') as 주소,
       c.value ->> 'place_id'     as place_id,
       c.value ->> 'place_url'    as place_url
from public.vendors v
cross join lateral jsonb_array_elements(coalesce(v.geo_candidates, '[]'::jsonb)) with ordinality as c(value, ord)
where v.geo_status = 'needs_review'
order by v.region, v.name, c.ord;

-- 3) 못 찾음
select v.name as 지점, v.region as 지역 from public.vendors v where v.geo_status = 'not_found' order by v.region, v.name;

-- ---------------------------------------------------------------
-- owner 가 애매한 지점의 후보를 고른 뒤: 아래 한 문장을 후보 번호만 바꿔 실행한다 (예: 지점 이름, 후보 2)
-- ---------------------------------------------------------------
-- 후보 번호 n 은 1부터. jsonb 배열 인덱스는 0부터라 (n - 1).
-- update public.vendors set
--   place_id     = geo_candidates -> (2 - 1) ->> 'place_id',
--   address      = geo_candidates -> (2 - 1) ->> 'address',
--   road_address = geo_candidates -> (2 - 1) ->> 'road_address',
--   lat          = (geo_candidates -> (2 - 1) ->> 'lat')::double precision,
--   lng          = (geo_candidates -> (2 - 1) ->> 'lng')::double precision,
--   place_url    = geo_candidates -> (2 - 1) ->> 'place_url',
--   geo_status   = 'ok',
--   geocoded_at  = now()
-- where name = '<지점 이름>' and geo_status = 'needs_review'
--   and jsonb_array_length(geo_candidates) >= 2;
