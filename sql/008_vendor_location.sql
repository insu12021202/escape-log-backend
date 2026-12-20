-- ===============================================================
-- 008: 지점(vendors)에 위치 컬럼을 더한다 — 「내가 다닌 방탈출 지도」 1단계
-- ===============================================================
-- 배경
--   앱 기획(escape-log docs/visited-map-plan.md, owner 결정 2026-12-20)
--     D1 카카오맵 / D2 상호 키워드 검색 일괄 변환 + 애매한 것만 owner 확인
--   지금 vendors 에는 name·region(동네 이름)뿐이라 지도에 찍을 좌표가 없다.
--
-- 목표
--   지점 하나에 위치 하나. rooms 가 아니라 vendors 에 둔다.
--     address        지번 주소        (카카오 address_name)
--     road_address   도로명 주소      (카카오 road_address_name, 없을 수 있음)
--     lat, lng       WGS84 위도·경도  (카카오 y, x)
--     place_id       카카오 장소 id   (재검증·중복 판별)
--     place_url      카카오맵 장소 링크
--     geo_status     pending | ok | needs_review | not_found
--     geo_candidates 애매할 때 owner 가 고를 후보(최대 3개) jsonb 배열
--     geocoded_at    마지막 변환 시각
--
-- 영향 범위
--   * vendors 에 nullable 컬럼 8개 + 기본값 있는 geo_status 1개를 더한다. 기존 행 값은 바뀌지 않는다
--     (geo_status 는 전부 'pending' 으로 채워진다). 상수 기본값이라 테이블 재작성 없음.
--   * RLS 는 건드리지 않는다. SELECT(로그인 사용자 전체)·UPDATE(등록한 사람만, 005)가 새 컬럼에도 그대로 적용된다.
--     일괄 변환은 service_role 로 도는 Edge Function(geocode-vendors)이 쓰므로 RLS 를 타지 않는다.
--   * 앱은 vendors 를 컬럼을 골라 select 하므로 컬럼 추가로 바뀌는 화면이 없다.
--
-- 제약 (005·006 과 같은 이유)
--   * DROP 을 쓰지 않는다(Supabase MCP 봇 세션은 파괴적 문장을 자동 거절한다).
--   * 멱등하다. 여러 번 돌려도 결과가 같다.
--
-- 적용 후 검증: sql/008_vendor_location_verify.sql
-- 변환 결과 표: sql/008_vendor_location_report.sql
-- ===============================================================

alter table public.vendors
  add column if not exists address        text,
  add column if not exists road_address   text,
  add column if not exists lat            double precision,
  add column if not exists lng            double precision,
  add column if not exists place_id       text,
  add column if not exists place_url      text,
  add column if not exists geo_status     text not null default 'pending',
  add column if not exists geo_candidates jsonb,
  add column if not exists geocoded_at    timestamptz;

-- 제약은 ADD CONSTRAINT IF NOT EXISTS 가 없어서 이름으로 있는지 보고 더한다
do $$
begin
  if not exists (select 1 from pg_constraint where conname = 'vendors_geo_status_check') then
    alter table public.vendors
      add constraint vendors_geo_status_check
      check (geo_status in ('pending', 'ok', 'needs_review', 'not_found'));
  end if;

  -- 좌표는 둘 다 있거나 둘 다 없다. 한국 밖 값(오타·x/y 뒤바뀜)도 막는다
  if not exists (select 1 from pg_constraint where conname = 'vendors_latlng_check') then
    alter table public.vendors
      add constraint vendors_latlng_check
      check (
        (lat is null and lng is null)
        or (lat between 33 and 39 and lng between 124 and 132)
      );
  end if;

  -- ok 면 좌표가 반드시 있다
  if not exists (select 1 from pg_constraint where conname = 'vendors_geo_ok_has_point_check') then
    alter table public.vendors
      add constraint vendors_geo_ok_has_point_check
      check (geo_status <> 'ok' or (lat is not null and lng is not null));
  end if;
end $$;

-- 변환 대상(pending)·확인 대상(needs_review)을 고를 때 쓴다. 행이 수십 개라 필수는 아니지만 싸다
create index if not exists idx_vendors_geo_status on public.vendors (geo_status);

comment on column public.vendors.geo_status is
  'pending: 아직 변환 전 / ok: 좌표 확정 / needs_review: 후보가 애매해 owner 확인 필요(geo_candidates) / not_found: 검색 결과 없음';
comment on column public.vendors.geo_candidates is
  'needs_review 일 때 카카오 키워드 검색 후보 최대 3개: [{place_id, place_name, category_name, address, road_address, lat, lng, place_url}]';
