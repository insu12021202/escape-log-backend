-- ===============================================================
-- 005: rooms / vendors — 만든 사람만 수정·삭제
-- ===============================================================
-- 목표
--   1. vendors.created_by 추가 (auth.users 참조, 기본값 auth.uid())
--   2. 백필: 지점의 created_by = 그 지점에서 가장 먼저 만들어진 테마의 created_by
--   3. rooms / vendors 의 UPDATE·DELETE 는 created_by = auth.uid() 일 때만 통과
--      vendors / rooms 의 INSERT 는 created_by = auth.uid() 요구
--      SELECT 는 로그인 사용자 전체에게 계속 열어 둔다 (둘 다 공용 목록)
--
-- 제약 (의도적)
--   * DROP POLICY 를 쓰지 않는다. 적용이 Supabase MCP 봇 세션으로 이뤄지는데
--     파괴적 문장은 확인 창 없이 자동 거절된다. 느슨한 레거시 정책은
--     ALTER POLICY 로 조건만 바꿔 같은 결과를 만든다.
--   * 전체가 멱등하다. 여러 번 돌려도 결과가 같다.
--
-- 적용 후 검증: sql/005_rooms_vendors_owner_rls_verify.sql
-- ===============================================================


-- ---------------------------------------------------------------
-- 1. vendors.created_by
-- ---------------------------------------------------------------

alter table public.vendors
  add column if not exists created_by uuid;

-- FK: 사용자가 지워져도 공용 목록인 지점은 남아야 하므로 set null
-- (cascade 면 사용자 탈퇴 시 지점 → 테마 → 리뷰가 연쇄 삭제된다. rooms.created_by 와 동일 정책)
do $$
begin
  if not exists (
    select 1
    from pg_constraint
    where conrelid = 'public.vendors'::regclass
      and conname = 'vendors_created_by_fkey'
  ) then
    alter table public.vendors
      add constraint vendors_created_by_fkey
      foreign key (created_by) references auth.users(id) on delete set null;
  end if;
end $$;

-- 기본값: 앱이 created_by 를 안 넣어도 INSERT 정책을 통과하도록
-- (컬럼 기본값은 RLS WITH CHECK 보다 먼저 적용된다)
alter table public.vendors
  alter column created_by set default auth.uid();


-- ---------------------------------------------------------------
-- 2. 백필 — 지점에 속한 가장 먼저 만들어진 테마의 created_by
-- ---------------------------------------------------------------
-- created_by 가 비어 있는 행만 건드린다 → 재실행해도 안전하다.
-- created_by 가 NULL 인 테마(크롤러가 service_role 로 넣은 행 등)는 후보에서 제외하고,
-- 그 다음으로 오래된 "만든 사람이 있는" 테마를 쓴다.

update public.vendors v
set created_by = first_room.created_by
from (
  select distinct on (r.vendor_id)
    r.vendor_id,
    r.created_by
  from public.rooms r
  where r.created_by is not null
  order by r.vendor_id, r.created_at asc, r.id asc
) as first_room
where first_room.vendor_id = v.id
  and v.created_by is null;


-- ---------------------------------------------------------------
-- 2-1. 백필 결과 확인
-- ---------------------------------------------------------------
-- NOT NULL 은 일부러 걸지 않는다:
--   supabase/functions/crawl-keyescape 가 service_role 로 vendors 를 upsert 하는데
--   그 세션에서는 auth.uid() 가 NULL 이라 기본값이 채워지지 않는다.
--   NOT NULL 을 걸면 크롤러가 터진다.
-- created_by 가 NULL 인 행은 "아무도 수정·삭제할 수 없는 행"이 된다 (= 안전한 실패).
-- 그래도 이번 백필로 빈 값이 남으면 안 되므로 여기서 확인한다.
do $$
declare
  v_null_count int;
  v_orphan_count int;
begin
  select count(*) into v_null_count
  from public.vendors
  where created_by is null;

  select count(*) into v_orphan_count
  from public.vendors v
  where not exists (select 1 from public.rooms r where r.vendor_id = v.id);

  if v_null_count > 0 then
    raise warning
      '[005] vendors.created_by 가 비어 있는 행 %건 (테마 없는 지점 %건). 해당 행은 수정·삭제가 불가능해집니다.',
      v_null_count, v_orphan_count;
  else
    raise notice '[005] vendors.created_by 백필 완료 — 빈 값 0건';
  end if;
end $$;


-- ---------------------------------------------------------------
-- 3. RLS 보장
-- ---------------------------------------------------------------
-- 정책이 효력을 가지려면 RLS 가 켜져 있어야 한다. 이미 켜져 있으면 no-op.
alter table public.rooms   enable row level security;
alter table public.vendors enable row level security;


-- ---------------------------------------------------------------
-- 4. SELECT — 지금처럼 로그인 사용자 전체 공개 (없을 때만 생성)
-- ---------------------------------------------------------------
do $$
begin
  if not exists (
    select 1 from pg_policies
    where schemaname = 'public' and tablename = 'rooms'
      and cmd in ('SELECT', 'ALL')
  ) then
    create policy "rooms_select_all_auth"
      on public.rooms for select to authenticated using (true);
  end if;

  if not exists (
    select 1 from pg_policies
    where schemaname = 'public' and tablename = 'vendors'
      and cmd in ('SELECT', 'ALL')
  ) then
    create policy "vendors_select_all_auth"
      on public.vendors for select to authenticated using (true);
  end if;
end $$;


-- ---------------------------------------------------------------
-- 5. 소유자 전용 INSERT / UPDATE / DELETE 정책 (없을 때만 생성)
-- ---------------------------------------------------------------
do $$
declare
  t text;
  pol record;
begin
  foreach t in array array['rooms', 'vendors']
  loop
    for pol in
      select *
      from (values
        ('insert', format('%s_insert_auth',  t), 'with check (created_by = auth.uid())'),
        ('update', format('%s_update_owner', t), 'using (created_by = auth.uid()) with check (created_by = auth.uid())'),
        ('delete', format('%s_delete_owner', t), 'using (created_by = auth.uid())')
      ) as v(cmd, policyname, clauses)
    loop
      if not exists (
        select 1 from pg_policies
        where schemaname = 'public' and tablename = t and policyname = pol.policyname
      ) then
        execute format(
          'create policy %I on public.%I for %s to authenticated %s',
          pol.policyname, t, pol.cmd, pol.clauses
        );
        raise notice '[005] created policy %.%', t, pol.policyname;
      end if;
    end loop;
  end loop;
end $$;


-- ---------------------------------------------------------------
-- 6. 레거시 느슨한 정책 조이기 (DROP 대신 ALTER)
-- ---------------------------------------------------------------
-- RLS 의 permissive 정책은 OR 로 합쳐지므로 using (true) 가 하나라도 남으면
-- 소유자 정책이 무의미해진다. 이름을 모르는 정책까지 포함해서
-- rooms / vendors 의 INSERT·UPDATE·DELETE 정책 전부를 소유자 조건으로 맞춘다.
--
-- 참고: permissive/restrictive 와 대상 롤은 건드리지 않는다. 조건만 바꾼다.
do $$
declare
  pol record;
begin
  -- FOR ALL 정책이 있으면 조건을 바꾸는 순간 SELECT 까지 소유자 전용이 된다.
  -- 그건 이 작업의 의도가 아니고 DROP 없이 안전하게 쪼갤 수도 없으므로 중단한다.
  for pol in
    select tablename, policyname
    from pg_policies
    where schemaname = 'public'
      and tablename in ('rooms', 'vendors')
      and cmd = 'ALL'
  loop
    raise exception
      '[005] public.% 에 FOR ALL 정책 "%" 가 있습니다. 조건을 바꾸면 SELECT 까지 막히므로 수동 처리가 필요합니다. 마이그레이션을 중단합니다.',
      pol.tablename, pol.policyname;
  end loop;

  for pol in
    select tablename, policyname, cmd, qual, with_check
    from pg_policies
    where schemaname = 'public'
      and tablename in ('rooms', 'vendors')
      and cmd in ('INSERT', 'UPDATE', 'DELETE')
    order by tablename, cmd, policyname
  loop
    case pol.cmd
      when 'INSERT' then
        -- INSERT 정책은 WITH CHECK 만 가진다
        if pol.with_check is distinct from '(created_by = auth.uid())' then
          execute format(
            'alter policy %I on public.%I with check (created_by = auth.uid())',
            pol.policyname, pol.tablename
          );
          raise notice '[005] tightened INSERT policy %.% (was: %)', pol.tablename, pol.policyname, coalesce(pol.with_check, 'null');
        end if;

      when 'UPDATE' then
        if pol.qual is distinct from '(created_by = auth.uid())'
           or pol.with_check is distinct from '(created_by = auth.uid())' then
          execute format(
            'alter policy %I on public.%I using (created_by = auth.uid()) with check (created_by = auth.uid())',
            pol.policyname, pol.tablename
          );
          raise notice '[005] tightened UPDATE policy %.% (was using: %)', pol.tablename, pol.policyname, coalesce(pol.qual, 'null');
        end if;

      when 'DELETE' then
        -- DELETE 정책에는 WITH CHECK 를 붙일 수 없다
        if pol.qual is distinct from '(created_by = auth.uid())' then
          execute format(
            'alter policy %I on public.%I using (created_by = auth.uid())',
            pol.policyname, pol.tablename
          );
          raise notice '[005] tightened DELETE policy %.% (was using: %)', pol.tablename, pol.policyname, coalesce(pol.qual, 'null');
        end if;

      else
        null;
    end case;
  end loop;
end $$;


-- ---------------------------------------------------------------
-- 7. 적용 결과 (적용 직후 눈으로 확인용)
-- ---------------------------------------------------------------
select
  tablename,
  cmd,
  policyname,
  roles::text as roles,
  qual,
  with_check
from pg_policies
where schemaname = 'public'
  and tablename in ('rooms', 'vendors')
order by tablename, cmd, policyname;
