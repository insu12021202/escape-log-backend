-- ===============================================================
-- 005 검증 — rooms / vendors 소유자 전용 수정·삭제
-- ===============================================================
-- 이 파일은 마이그레이션이 아니다. 005 적용 뒤 손으로 한 번 돌려서
-- "남의 테마·지점은 수정·삭제 못 하고 본인 것은 된다"를 확인하는 스크립트다.
--
-- 전체가 begin … rollback 안에 있으므로 데이터는 바뀌지 않는다.
-- 반드시 마지막 rollback 까지 같이 실행할 것.
--
-- 읽는 법: 각 문장 위 주석의 "기대:" 와 실제 결과를 비교한다.
--   기대: 0 rows   → RLS 가 막았다 (통과)
--   기대: 1 row    → 소유자는 된다 (통과)
--   기대: 에러 42501 → WITH CHECK 가 막았다 (통과)
--
-- 실행 조건
--   * postgres / service_role 처럼 auth.users 를 읽고 SET ROLE 을 할 수 있는 권한으로 돌린다.
--   * 42501 을 기대하는 문장이 두 개 있다. savepoint 로 감싸 놨지만, 클라이언트에 따라
--     첫 에러에서 배치 전체를 중단한다. 그럴 때는 A / C / D 를 나눠서 실행하되,
--     각 조각을 begin … rollback 으로 감싸고 앞에 B 섹션을 같이 붙인다
--     (verify.* 값은 set_config(..., true) 라서 트랜잭션 한정이다).
-- ===============================================================

begin;

-- ---------------------------------------------------------------
-- A. 적용 상태 확인 (postgres 권한)
-- ---------------------------------------------------------------

-- 기대: rooms/vendors 의 INSERT·UPDATE·DELETE 정책이 전부
--       qual / with_check = (created_by = auth.uid()), SELECT 만 true
select
  tablename,
  cmd,
  policyname,
  qual,
  with_check
from pg_policies
where schemaname = 'public'
  and tablename in ('rooms', 'vendors')
order by tablename, cmd, policyname;

-- 기대: rowsecurity = true (두 테이블 모두)
select relname, relrowsecurity as rls_enabled
from pg_class
where oid in ('public.rooms'::regclass, 'public.vendors'::regclass);

-- 기대: vendors_without_created_by = 0
select
  count(*) as vendors_total,
  count(*) filter (where created_by is null) as vendors_without_created_by
from public.vendors;

-- 기대: 지점의 created_by 가 "그 지점의 가장 오래된 테마의 created_by" 와 전부 일치 (mismatch = 0)
select count(*) as backfill_mismatch
from public.vendors v
join lateral (
  select r.created_by
  from public.rooms r
  where r.vendor_id = v.id
    and r.created_by is not null
  order by r.created_at asc, r.id asc
  limit 1
) first_room on true
where v.created_by is distinct from first_room.created_by;


-- ---------------------------------------------------------------
-- B. 테스트 대상 고르기 (postgres 권한으로 미리 담아둔다)
-- ---------------------------------------------------------------
-- user_a  = 테마를 만든 사람 (소유자)
-- user_b  = user_a 가 아닌 다른 가입자 (타인)
-- room_a / vendor_a = user_a 가 만든 테마 / 지점

select set_config(
  'verify.user_a',
  (select created_by::text from public.rooms where created_by is not null order by created_at, id limit 1),
  true
);

select set_config(
  'verify.user_b',
  (select u.id::text from auth.users u
    where u.id::text <> current_setting('verify.user_a')
    order by u.created_at, u.id limit 1),
  true
);

select set_config(
  'verify.room_a',
  (select id::text from public.rooms
    where created_by::text = current_setting('verify.user_a')
    order by created_at, id limit 1),
  true
);

select set_config(
  'verify.vendor_a',
  (select id::text from public.vendors
    where created_by::text = current_setting('verify.user_a')
    order by created_at, id limit 1),
  true
);

-- 기대: 네 값이 모두 채워져 있어야 한다. 하나라도 비면 아래 테스트는 의미가 없다.
select
  current_setting('verify.user_a')  as user_a,
  current_setting('verify.user_b')  as user_b,
  current_setting('verify.room_a')  as room_a,
  current_setting('verify.vendor_a') as vendor_a;


-- ===============================================================
-- C. 타인(user_b) — 남의 테마·지점을 건드릴 수 없어야 한다
-- ===============================================================
-- set local request.jwt.claims = '{"sub":"<user_b>","role":"authenticated"}' 와 같다.
-- (리터럴 대신 set_config 를 쓰는 이유: 위에서 고른 uuid 를 손으로 붙여 넣지 않아도 되게)
select set_config(
  'request.jwt.claims',
  json_build_object('sub', current_setting('verify.user_b'), 'role', 'authenticated')::text,
  true
);
set local role authenticated;

-- 기대: user_b 가 맞게 잡혔는지
select auth.uid() as acting_as;

-- 기대: 조회는 열려 있다 — rooms / vendors 둘 다 1 이상
select
  (select count(*) from public.rooms)   as rooms_visible,
  (select count(*) from public.vendors) as vendors_visible;

-- 기대: 0 rows — 남의 테마 수정 불가
update public.rooms
set theme_name = theme_name || ' (hijacked)'
where id = current_setting('verify.room_a')::uuid
returning 'FAIL: 타인이 남의 테마를 수정했다' as result, id;

-- 기대: 0 rows — 남의 테마 삭제 불가
delete from public.rooms
where id = current_setting('verify.room_a')::uuid
returning 'FAIL: 타인이 남의 테마를 삭제했다' as result, id;

-- 기대: 0 rows — 남의 지점 수정 불가
update public.vendors
set name = name || ' (hijacked)'
where id = current_setting('verify.vendor_a')::uuid
returning 'FAIL: 타인이 남의 지점을 수정했다' as result, id;

-- 기대: 0 rows — 남의 지점 삭제 불가 (이게 뚫리면 FK cascade 로 테마까지 날아간다)
delete from public.vendors
where id = current_setting('verify.vendor_a')::uuid
returning 'FAIL: 타인이 남의 지점을 삭제했다' as result, id;

-- 기대: 에러 42501 (new row violates row-level security policy)
--       — created_by 를 남의 것으로 넣는 INSERT 는 막혀야 한다
savepoint s_insert_spoof;
insert into public.vendors (name, region, created_by)
values ('검증용 지점 ' || gen_random_uuid(), '검증', current_setting('verify.user_a')::uuid);
rollback to savepoint s_insert_spoof;

-- 기대: 1 row, created_by = user_b
--       — created_by 를 안 넣어도 기본값 auth.uid() 로 채워져 INSERT 정책을 통과한다
--         (앱의 findOrCreateVendor 가 created_by 없이 insert 한다)
savepoint s_insert_default;
insert into public.vendors (name, region)
values ('검증용 지점 ' || gen_random_uuid(), '검증')
returning id, name, created_by;
rollback to savepoint s_insert_default;


-- ===============================================================
-- D. 소유자(user_a) — 본인 것은 수정·삭제가 돼야 한다
-- ===============================================================
reset role;
select set_config(
  'request.jwt.claims',
  json_build_object('sub', current_setting('verify.user_a'), 'role', 'authenticated')::text,
  true
);
set local role authenticated;

-- 기대: user_a
select auth.uid() as acting_as;

-- 기대: 1 row — 본인 테마 수정 가능
savepoint s_owner_room_update;
update public.rooms
set theme_name = theme_name || ' (verify)'
where id = current_setting('verify.room_a')::uuid
returning 'OK: 소유자가 본인 테마를 수정했다' as result, id, theme_name;
rollback to savepoint s_owner_room_update;

-- 기대: 1 row — 본인 지점 수정 가능
savepoint s_owner_vendor_update;
update public.vendors
set name = name || ' (verify)'
where id = current_setting('verify.vendor_a')::uuid
returning 'OK: 소유자가 본인 지점을 수정했다' as result, id, name;
rollback to savepoint s_owner_vendor_update;

-- 기대: 에러 42501 — 본인 행이라도 created_by 를 남에게 넘기는 수정은 막힌다
savepoint s_owner_handover;
update public.rooms
set created_by = current_setting('verify.user_b')::uuid
where id = current_setting('verify.room_a')::uuid;
rollback to savepoint s_owner_handover;

-- 기대: 1 row — 본인 테마 삭제 가능 (리뷰가 달려 있으면 cascade 로 같이 지워졌다가 롤백된다)
savepoint s_owner_room_delete;
delete from public.rooms
where id = current_setting('verify.room_a')::uuid
returning 'OK: 소유자가 본인 테마를 삭제했다' as result, id;
rollback to savepoint s_owner_room_delete;

-- 기대: 1 row — 본인 지점 삭제 가능
savepoint s_owner_vendor_delete;
delete from public.vendors
where id = current_setting('verify.vendor_a')::uuid
returning 'OK: 소유자가 본인 지점을 삭제했다' as result, id;
rollback to savepoint s_owner_vendor_delete;


-- ---------------------------------------------------------------
-- 정리: 아무것도 남기지 않는다
-- ---------------------------------------------------------------
reset role;
rollback;
