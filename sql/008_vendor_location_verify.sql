-- ===============================================================
-- 008 검증 — vendors 위치 컬럼
-- ===============================================================
-- 이 파일은 마이그레이션이 아니다. 008 적용 뒤 손으로 한 번 돌린다.
-- 전체가 begin … rollback 안에 있으므로 데이터는 바뀌지 않는다.
-- 읽는 법: 각 문장 위 주석의 "기대:" 와 실제 결과를 비교한다.
-- ===============================================================

begin;

-- 기대: 9 rows (address, road_address, lat, lng, place_id, place_url, geo_status, geo_candidates, geocoded_at)
select column_name, data_type, is_nullable, column_default
from information_schema.columns
where table_schema = 'public' and table_name = 'vendors'
  and column_name in ('address','road_address','lat','lng','place_id','place_url','geo_status','geo_candidates','geocoded_at')
order by column_name;

-- 기대: 3 rows (vendors_geo_status_check, vendors_latlng_check, vendors_geo_ok_has_point_check)
select conname from pg_constraint
where conrelid = 'public.vendors'::regclass
  and conname in ('vendors_geo_status_check','vendors_latlng_check','vendors_geo_ok_has_point_check');

-- 기대: 적용 직후에는 모든 행이 pending (변환 함수를 돌린 뒤라면 ok/needs_review/not_found 로 나뉜다)
select geo_status, count(*) from public.vendors group by geo_status order by geo_status;

-- 기대: RLS 정책 개수·이름이 적용 전과 같다 (008 은 정책을 바꾸지 않는다)
select policyname, cmd from pg_policies where schemaname = 'public' and tablename = 'vendors' order by cmd, policyname;

-- 기대: 에러 (vendors_geo_status_check) — 아래 세 문장은 하나씩 실행해 에러를 확인한다
-- update public.vendors set geo_status = 'oops' where id = (select id from public.vendors limit 1);
-- 기대: 에러 (vendors_latlng_check — 한쪽만 있음)
-- update public.vendors set lat = 37.5 where id = (select id from public.vendors limit 1);
-- 기대: 에러 (vendors_geo_ok_has_point_check — ok 인데 좌표 없음)
-- update public.vendors set geo_status = 'ok', lat = null, lng = null where id = (select id from public.vendors limit 1);

rollback;
