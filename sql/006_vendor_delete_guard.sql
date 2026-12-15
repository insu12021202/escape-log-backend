-- ===============================================================
-- 006: 남이 등록한 테마가 달린 지점은 삭제할 수 없게 한다
-- ===============================================================
-- 배경
--   005 로 테마·지점의 수정·삭제는 만든 사람만 가능해졌다. 그런데
--   rooms.vendor_id 가 on delete cascade 라서, 지점을 만든 사람이 지점을 지우면
--   거기 달린 "남의 테마"와 그 후기까지 같이 지워진다.
--   cascade 는 rooms 의 RLS 를 타지 않으므로, 막을 수 있는 자리는 vendors 의
--   DELETE 정책뿐이다.
--
-- 목표
--   vendors DELETE 를 "내가 만든 지점이면서, 그 지점에 다른 사람이 만든 테마가
--   하나도 없을 때"만 통과하게 조인다.
--     * 테마가 아예 없는 지점 → 지금처럼 삭제 가능
--     * 내가 만든 테마만 달린 지점 → 지금처럼 삭제 가능 (cascade 로 내 테마도 같이 삭제)
--     * 남의 테마가 하나라도 있는 지점 → 삭제 불가
--     * created_by 가 NULL 인 테마(크롤러가 service_role 로 넣은 행)는 "남의 것"으로 본다
--
-- 범위 밖 (의도적)
--   * FK 정의는 건드리지 않는다. 테마를 지울 때 후기가 따라 지워지는 동작은 그대로다.
--   * UPDATE/INSERT/SELECT 정책은 005 그대로 둔다.
--
-- 제약 (005 와 같은 이유)
--   * DROP POLICY 를 쓰지 않는다. 적용이 Supabase MCP 봇 세션으로 이뤄지는데
--     파괴적 문장은 확인 창 없이 자동 거절된다. ALTER POLICY 로 조건만 바꾼다.
--   * 멱등하다. 여러 번 돌려도 결과가 같다.
--
-- 순서 주의
--   005 의 "레거시 정책 조이기" 루프는 vendors 의 DELETE 정책을
--   using (created_by = auth.uid()) 로 되돌린다. 005 를 다시 돌릴 일이 생기면
--   반드시 005 → 006 순서로 둘 다 돌릴 것. 006 만 다시 돌리는 건 언제나 안전하다.
--
-- 적용 후 검증: sql/006_vendor_delete_guard_verify.sql
-- ===============================================================


-- ---------------------------------------------------------------
-- 1. vendors 의 DELETE 정책 전부를 같은 조건으로 맞춘다
-- ---------------------------------------------------------------
-- permissive 정책은 OR 로 합쳐진다. 현재 DELETE 정책이
-- "Authenticated users can delete vendors" 와 "vendors_delete_owner" 두 개이고
-- 둘 다 using (created_by = auth.uid()) 이므로, 하나만 조이면 다른 하나로 그냥 통과한다.
-- 이름을 하드코딩하지 않고 pg_policies 에서 훑어 전부 바꾼다.
--
-- 조건 안의 서브쿼리(public.rooms 조회)는 실행하는 사용자의 RLS 를 탄다.
-- 005 기준 rooms SELECT 는 to authenticated using (true) 라 모든 테마가 보이고,
-- 따라서 "남의 테마"도 제대로 걸린다. rooms SELECT 를 좁히면 이 가드가
-- 조용히 느슨해지므로(보이지 않는 테마 = 없는 테마), rooms 의 공개 조회를 유지할 것.
-- 아래 2번에서 그 전제를 확인한다.
do $$
declare
  pol record;
  v_found int := 0;
begin
  -- FOR ALL 정책이 있으면 조건을 바꾸는 순간 SELECT 까지 막힌다. DROP 없이 쪼갤 수
  -- 없으므로 중단한다. (005 와 같은 방어)
  for pol in
    select policyname
    from pg_policies
    where schemaname = 'public' and tablename = 'vendors' and cmd = 'ALL'
  loop
    raise exception
      '[006] public.vendors 에 FOR ALL 정책 "%" 가 있습니다. 조건을 바꾸면 SELECT 까지 막히므로 수동 처리가 필요합니다. 마이그레이션을 중단합니다.',
      pol.policyname;
  end loop;

  for pol in
    select policyname, qual
    from pg_policies
    where schemaname = 'public' and tablename = 'vendors' and cmd = 'DELETE'
    order by policyname
  loop
    v_found := v_found + 1;

    execute format($q$
      alter policy %I on public.vendors
      using (
        created_by = auth.uid()
        and not exists (
          select 1
          from public.rooms r
          where r.vendor_id = vendors.id
            and r.created_by is distinct from auth.uid()
        )
      )
    $q$, pol.policyname);

    raise notice '[006] tightened DELETE policy vendors.% (was using: %)',
      pol.policyname, coalesce(pol.qual, 'null');
  end loop;

  -- DELETE 정책이 하나도 없으면 "아무도 못 지운다"가 되는데, 그건 이 작업의 의도가
  -- 아니다(내 테마만 달린 지점은 지워져야 한다). 005 가 만드는 vendors_delete_owner 가
  -- 없다는 뜻이므로 알린다.
  if v_found = 0 then
    raise exception
      '[006] public.vendors 에 DELETE 정책이 없습니다. 005 가 적용되지 않은 것 같습니다. 005 를 먼저 적용하세요.';
  end if;

  raise notice '[006] vendors DELETE 정책 %건을 조였습니다.', v_found;
end $$;


-- ---------------------------------------------------------------
-- 2. 전제 확인 — rooms SELECT 가 로그인 사용자에게 열려 있어야 한다
-- ---------------------------------------------------------------
-- 1번 조건의 서브쿼리가 남의 테마를 볼 수 있어야 가드가 동작한다.
do $$
declare
  v_open int;
begin
  select count(*) into v_open
  from pg_policies
  where schemaname = 'public'
    and tablename = 'rooms'
    and cmd in ('SELECT', 'ALL')
    and permissive = 'PERMISSIVE'
    and qual = 'true'
    and ('authenticated' = any (roles) or 'public' = any (roles));

  if v_open = 0 then
    raise warning
      '[006] rooms 의 공개 SELECT 정책(using (true))을 찾지 못했습니다. 지점 삭제 가드의 서브쿼리가 남의 테마를 못 볼 수 있습니다. 확인하세요.';
  end if;
end $$;


-- ---------------------------------------------------------------
-- 3. 적용 결과
-- ---------------------------------------------------------------

-- 바뀐 정책
select
  tablename,
  cmd,
  policyname,
  qual
from pg_policies
where schemaname = 'public'
  and tablename = 'vendors'
  and cmd = 'DELETE'
order by policyname;

-- 이 변경으로 소유자가 더 이상 지울 수 없게 된 지점 목록
select
  v.id,
  v.name,
  v.region,
  count(*) filter (where r.created_by is distinct from v.created_by) as rooms_by_others,
  count(*) filter (where r.created_by is null)                      as rooms_without_owner,
  count(r.id)                                                       as rooms_total
from public.vendors v
join public.rooms r on r.vendor_id = v.id
where v.created_by is not null
group by v.id, v.name, v.region, v.created_by
having count(*) filter (where r.created_by is distinct from v.created_by) > 0
order by v.name, v.region;
