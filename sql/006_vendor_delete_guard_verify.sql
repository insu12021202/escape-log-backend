-- ===============================================================
-- 006 검증 — 남의 테마가 달린 지점은 삭제 불가
-- ===============================================================
-- 이 파일은 마이그레이션이 아니다. 006 적용 뒤 손으로 한 번 돌려서
-- "남의 테마가 달린 내 지점은 못 지우고, 내 테마만 달렸거나 테마가 없는 내 지점은
-- 지워진다"를 확인하는 스크립트다.
--
-- 전체가 begin … rollback 안에 있으므로 데이터는 바뀌지 않는다.
-- 반드시 마지막 rollback 까지 같이 실행할 것.
--
-- 읽는 법: 각 문장 위 주석의 "기대:" 와 실제 결과를 비교한다.
--   기대: 0 rows → RLS 가 막았다 (통과)
--   기대: 1 row  → 지워져야 하는 건 지워진다 (통과)
--
-- 실행 조건
--   * postgres / service_role 처럼 auth.users 를 읽고 SET ROLE 을 할 수 있는 권한으로 돌린다.
--   * 중간에 에러가 나서 클라이언트가 배치를 끊으면, 섹션을 나눠 실행하되 각 조각을
--     begin … rollback 으로 감싸고 앞에 B 섹션을 같이 붙인다
--     (verify.* 값은 set_config(..., true) 라서 트랜잭션 한정이다).
-- ===============================================================

begin;

-- ---------------------------------------------------------------
-- A. 적용 상태 확인 (postgres 권한)
-- ---------------------------------------------------------------

-- 기대: vendors 의 DELETE 정책이 "둘 다" created_by = auth.uid() + not exists(남의 테마) 조건
select
  policyname,
  qual
from pg_policies
where schemaname = 'public' and tablename = 'vendors' and cmd = 'DELETE'
order by policyname;

-- 기대: 1 이상 — rooms 의 공개 SELECT 정책. 이게 없으면 가드 서브쿼리가 남의 테마를 못 본다.
select count(*) as rooms_open_select_policies
from pg_policies
where schemaname = 'public'
  and tablename = 'rooms'
  and cmd in ('SELECT', 'ALL')
  and permissive = 'PERMISSIVE'
  and qual = 'true'
  and ('authenticated' = any (roles) or 'public' = any (roles));

-- 기대: 1 이상 — 남의 테마가 달려서 이제 못 지우게 된 지점 (owner 확인상 현재 1곳)
select
  v.id,
  v.name,
  v.region,
  count(*) filter (where r.created_by is distinct from v.created_by) as rooms_by_others,
  count(r.id) as rooms_total
from public.vendors v
join public.rooms r on r.vendor_id = v.id
where v.created_by is not null
group by v.id, v.name, v.region, v.created_by
having count(*) filter (where r.created_by is distinct from v.created_by) > 0
order by v.name, v.region;


-- ---------------------------------------------------------------
-- B. 테스트 대상 고르기 (postgres 권한으로 미리 담아둔다)
-- ---------------------------------------------------------------
-- vendor_x = 소유자가 있고, 남의(또는 created_by 가 NULL 인) 테마가 달린 지점
-- user_x   = vendor_x 를 만든 사람
-- user_a   = 합성 테스트용 사용자 (아무 가입자나)
-- user_b   = user_a 가 아닌 다른 가입자

select set_config(
  'verify.vendor_x',
  (select v.id::text
     from public.vendors v
    where v.created_by is not null
      and exists (
        select 1 from public.rooms r
        where r.vendor_id = v.id
          and r.created_by is distinct from v.created_by
      )
    order by v.created_at, v.id
    limit 1),
  true
);

select set_config(
  'verify.user_x',
  (select v.created_by::text
     from public.vendors v
    where v.id = nullif(current_setting('verify.vendor_x'), '')::uuid),
  true
);

select set_config(
  'verify.user_a',
  (select created_by::text from public.rooms
    where created_by is not null order by created_at, id limit 1),
  true
);

select set_config(
  'verify.user_b',
  (select u.id::text from auth.users u
    where u.id::text <> current_setting('verify.user_a')
    order by u.created_at, u.id limit 1),
  true
);

-- 기대: 네 값이 모두 채워져 있어야 한다.
--       vendor_x / user_x 가 비어 있으면 C 섹션은 "대상 없음"이라 건너뛴 것이고,
--       D 섹션(합성 데이터)만으로 판정하면 된다.
select
  nullif(current_setting('verify.vendor_x'), '') as vendor_x,
  nullif(current_setting('verify.user_x'), '')   as user_x,
  nullif(current_setting('verify.user_a'), '')   as user_a,
  nullif(current_setting('verify.user_b'), '')   as user_b;

-- 기대: vendor_x 에 소유자가 아닌 사람이 만든(또는 주인 없는) 테마가 보인다
select
  r.id as room_id,
  r.theme_name,
  r.created_by as room_created_by,
  (r.created_by is distinct from nullif(current_setting('verify.user_x'), '')::uuid) as is_someone_elses
from public.rooms r
where r.vendor_id = nullif(current_setting('verify.vendor_x'), '')::uuid
order by r.created_at, r.id;


-- ===============================================================
-- C. 실제 데이터 — 남의 테마가 달린 "내" 지점은 못 지운다
-- ===============================================================
select set_config(
  'request.jwt.claims',
  json_build_object('sub', nullif(current_setting('verify.user_x'), ''), 'role', 'authenticated')::text,
  true
);
set local role authenticated;

-- 기대: user_x
select auth.uid() as acting_as;

-- 기대: 1 row — 소유자는 맞다 (005 조건은 통과한다는 뜻)
select id, name, region, created_by
from public.vendors
where id = nullif(current_setting('verify.vendor_x'), '')::uuid
  and created_by = auth.uid();

-- 기대: 0 rows — 소유자여도 남의 테마가 달려 있어 삭제 불가
delete from public.vendors
where id = nullif(current_setting('verify.vendor_x'), '')::uuid
returning 'FAIL: 남의 테마가 달린 지점이 삭제됐다' as result, id, name;


-- ===============================================================
-- D. 합성 데이터 — 다섯 가지 경우를 직접 만들어 확인한다
-- ===============================================================
-- 운영 데이터에 의존하지 않는 판정. 전부 롤백된다.
reset role;
select set_config(
  'request.jwt.claims',
  json_build_object('sub', nullif(current_setting('verify.user_a'), ''), 'role', 'authenticated')::text,
  true
);
set local role authenticated;

-- 기대: user_a
select auth.uid() as acting_as;


-- --- D-1. 테마가 없는 내 지점 → 삭제 가능 -----------------------
with ins as (
  insert into public.vendors (name, region)
  values ('검증 지점 D1 ' || gen_random_uuid(), '검증')
  returning id
)
select set_config('verify.v_empty', (select id::text from ins), true) as v_empty;

-- 기대: 1 row
delete from public.vendors
where id = nullif(current_setting('verify.v_empty'), '')::uuid
returning 'OK: 테마 없는 내 지점은 삭제된다' as result, id;


-- --- D-2. 내 테마만 달린 내 지점 → 삭제 가능 --------------------
with ins as (
  insert into public.vendors (name, region)
  values ('검증 지점 D2 ' || gen_random_uuid(), '검증')
  returning id
)
select set_config('verify.v_mine', (select id::text from ins), true) as v_mine;

insert into public.rooms (vendor_id, theme_name, created_by)
values (
  nullif(current_setting('verify.v_mine'), '')::uuid,
  '검증 테마 (내 것) ' || gen_random_uuid(),
  auth.uid()
);

-- 기대: 1 row (cascade 로 내 테마도 같이 지워진다 — 롤백됨)
delete from public.vendors
where id = nullif(current_setting('verify.v_mine'), '')::uuid
returning 'OK: 내 테마만 달린 내 지점은 삭제된다' as result, id;


-- --- D-3. 남의 테마가 달린 내 지점 → 삭제 불가 ------------------
with ins as (
  insert into public.vendors (name, region)
  values ('검증 지점 D3 ' || gen_random_uuid(), '검증')
  returning id
)
select set_config('verify.v_other', (select id::text from ins), true) as v_other;

-- user_b 가 user_a 의 지점에 테마를 등록한다 (앱에서 실제로 가능한 동작)
reset role;
select set_config(
  'request.jwt.claims',
  json_build_object('sub', nullif(current_setting('verify.user_b'), ''), 'role', 'authenticated')::text,
  true
);
set local role authenticated;

insert into public.rooms (vendor_id, theme_name, created_by)
values (
  nullif(current_setting('verify.v_other'), '')::uuid,
  '검증 테마 (남의 것) ' || gen_random_uuid(),
  auth.uid()
);

-- 다시 지점 주인(user_a)으로
reset role;
select set_config(
  'request.jwt.claims',
  json_build_object('sub', nullif(current_setting('verify.user_a'), ''), 'role', 'authenticated')::text,
  true
);
set local role authenticated;

-- 기대: 0 rows
delete from public.vendors
where id = nullif(current_setting('verify.v_other'), '')::uuid
returning 'FAIL: 남의 테마가 달린 내 지점이 삭제됐다' as result, id;


-- --- D-4. created_by 가 NULL 인 테마(크롤러)가 달린 내 지점 → 삭제 불가 ---
with ins as (
  insert into public.vendors (name, region)
  values ('검증 지점 D4 ' || gen_random_uuid(), '검증')
  returning id
)
select set_config('verify.v_null', (select id::text from ins), true) as v_null;

-- 크롤러 흉내: service_role 은 RLS 를 우회하고 auth.uid() 가 NULL 이라 created_by 가 빈다
reset role;
insert into public.rooms (vendor_id, theme_name, created_by)
values (
  nullif(current_setting('verify.v_null'), '')::uuid,
  '검증 테마 (크롤러) ' || gen_random_uuid(),
  null
);

select set_config(
  'request.jwt.claims',
  json_build_object('sub', nullif(current_setting('verify.user_a'), ''), 'role', 'authenticated')::text,
  true
);
set local role authenticated;

-- 기대: 0 rows — 주인 없는 테마도 "남의 것"으로 본다
delete from public.vendors
where id = nullif(current_setting('verify.v_null'), '')::uuid
returning 'FAIL: 주인 없는 테마가 달린 지점이 삭제됐다' as result, id;


-- --- D-5. 남의 지점은 여전히 못 지운다 (005 회귀 확인) ----------
-- 006 이 소유자 조건(created_by = auth.uid())을 날려먹지 않았는지 본다.
-- 기대: 0 rows
delete from public.vendors
where id = (
  select v.id from public.vendors v
  where v.created_by is not null
    and v.created_by <> auth.uid()
  order by v.created_at, v.id
  limit 1
)
returning 'FAIL: 남의 지점이 삭제됐다' as result, id, name;


-- ---------------------------------------------------------------
-- 정리: 아무것도 남기지 않는다
-- ---------------------------------------------------------------
reset role;
rollback;
