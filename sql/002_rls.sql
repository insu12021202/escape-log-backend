-- ===============================
-- RLS enable
-- ===============================
alter table public.groups enable row level security;
alter table public.group_members enable row level security;
alter table public.rooms enable row level security;
alter table public.reviews enable row level security;
alter table public.tags enable row level security;
alter table public.review_tags enable row level security;
alter table public.review_photos enable row level security;

-- ===============================
-- groups policies
-- ===============================

-- 그룹 멤버만 그룹 조회 가능
drop policy if exists "groups_select_member" on public.groups;
create policy "groups_select_member"
on public.groups
for select
to authenticated
using (
  exists (
    select 1
    from public.group_members gm
    where gm.group_id = groups.id
      and gm.user_id = auth.uid()
  )
);

-- 그룹 생성은 본인만
drop policy if exists "groups_insert_owner" on public.groups;
create policy "groups_insert_owner"
on public.groups
for insert
to authenticated
with check (created_by = auth.uid());

-- (선택) 그룹 업데이트/삭제는 owner만 (v1에서 사실상 그룹 1개 고정이지만 안전장치)
drop policy if exists "groups_update_owner" on public.groups;
create policy "groups_update_owner"
on public.groups
for update
to authenticated
using (
  exists (
    select 1 from public.group_members gm
    where gm.group_id = groups.id
      and gm.user_id = auth.uid()
      and gm.role = 'owner'
  )
)
with check (
  exists (
    select 1 from public.group_members gm
    where gm.group_id = groups.id
      and gm.user_id = auth.uid()
      and gm.role = 'owner'
  )
);

drop policy if exists "groups_delete_owner" on public.groups;
create policy "groups_delete_owner"
on public.groups
for delete
to authenticated
using (
  exists (
    select 1 from public.group_members gm
    where gm.group_id = groups.id
      and gm.user_id = auth.uid()
      and gm.role = 'owner'
  )
);

-- ===============================
-- group_members policies
-- ===============================

-- 본인 멤버십은 조회 가능
drop policy if exists "group_members_select_self" on public.group_members;
create policy "group_members_select_self"
on public.group_members
for select
to authenticated
using (user_id = auth.uid());

-- 같은 그룹의 멤버 목록 조회 허용(친구들 그룹 공유 리스트가 필요하면 유용)
drop policy if exists "group_members_select_same_group" on public.group_members;
create policy "group_members_select_same_group"
on public.group_members
for select
to authenticated
using (
  exists (
    select 1 from public.group_members my
    where my.group_id = group_members.group_id
      and my.user_id = auth.uid()
  )
);

-- 멤버 추가/삭제는 owner만 (초대코드 플로우에서는 서버/RPC로 처리해도 됨)
drop policy if exists "group_members_insert_owner" on public.group_members;
create policy "group_members_insert_owner"
on public.group_members
for insert
to authenticated
with check (
  exists (
    select 1 from public.group_members gm
    where gm.group_id = group_members.group_id
      and gm.user_id = auth.uid()
      and gm.role = 'owner'
  )
);

drop policy if exists "group_members_delete_owner" on public.group_members;
create policy "group_members_delete_owner"
on public.group_members
for delete
to authenticated
using (
  exists (
    select 1 from public.group_members gm
    where gm.group_id = group_members.group_id
      and gm.user_id = auth.uid()
      and gm.role = 'owner'
  )
);

-- ===============================
-- rooms policies
-- ===============================

-- 로그인 유저는 rooms 조회 가능
drop policy if exists "rooms_select_all_auth" on public.rooms;
create policy "rooms_select_all_auth"
on public.rooms
for select
to authenticated
using (true);

-- 로그인 유저는 rooms 등록 가능(검색 후 없으면 추가)
drop policy if exists "rooms_insert_auth" on public.rooms;
create policy "rooms_insert_auth"
on public.rooms
for insert
to authenticated
with check (created_by = auth.uid());

-- (선택) rooms 수정/삭제는 created_by만
drop policy if exists "rooms_update_owner" on public.rooms;
create policy "rooms_update_owner"
on public.rooms
for update
to authenticated
using (created_by = auth.uid())
with check (created_by = auth.uid());

drop policy if exists "rooms_delete_owner" on public.rooms;
create policy "rooms_delete_owner"
on public.rooms
for delete
to authenticated
using (created_by = auth.uid());

-- ===============================
-- reviews policies
-- ===============================

-- 작성자: 조회
drop policy if exists "reviews_owner_select" on public.reviews;
create policy "reviews_owner_select"
on public.reviews
for select
to authenticated
using (user_id = auth.uid());

-- 작성자: 생성
drop policy if exists "reviews_owner_insert" on public.reviews;
create policy "reviews_owner_insert"
on public.reviews
for insert
to authenticated
with check (user_id = auth.uid());

-- 작성자: 수정
drop policy if exists "reviews_owner_update" on public.reviews;
create policy "reviews_owner_update"
on public.reviews
for update
to authenticated
using (user_id = auth.uid())
with check (user_id = auth.uid());

-- 작성자: 삭제
drop policy if exists "reviews_owner_delete" on public.reviews;
create policy "reviews_owner_delete"
on public.reviews
for delete
to authenticated
using (user_id = auth.uid());

-- 그룹 멤버: visibility='group'인 리뷰 조회 가능
drop policy if exists "reviews_group_select" on public.reviews;
create policy "reviews_group_select"
on public.reviews
for select
to authenticated
using (
  visibility = 'group'
  and exists (
    select 1
    from public.group_members gm
    where gm.group_id = reviews.group_id
      and gm.user_id = auth.uid()
  )
);

-- private/link는 기본적으로 작성자만 조회(링크 공유는 RPC로 별도 제공)
-- (중요) 여기서 link 토큰 기반 select 정책을 추가하지 않는다.

-- ===============================
-- tags policies
-- ===============================

-- 로그인 유저는 태그 조회 가능
drop policy if exists "tags_select_all_auth" on public.tags;
create policy "tags_select_all_auth"
on public.tags
for select
to authenticated
using (true);

-- (선택) 태그는 서버/관리자만 추가한다고 가정하면 insert/update/delete 정책 미설정
-- 필요 시 owner/admin 모델 도입 후 정책 추가

-- ===============================
-- review_tags policies
-- ===============================

-- 리뷰를 볼 수 있는 사람은 태그 연결도 볼 수 있음
drop policy if exists "review_tags_select_if_review_selectable" on public.review_tags;
create policy "review_tags_select_if_review_selectable"
on public.review_tags
for select
to authenticated
using (
  exists (
    select 1
    from public.reviews r
    where r.id = review_tags.review_id
      and (
        r.user_id = auth.uid()
        or (
          r.visibility = 'group'
          and exists (
            select 1 from public.group_members gm
            where gm.group_id = r.group_id
              and gm.user_id = auth.uid()
          )
        )
      )
  )
);

-- 작성자만 태그 연결을 변경 가능
drop policy if exists "review_tags_write_owner" on public.review_tags;
create policy "review_tags_write_owner"
on public.review_tags
for all
to authenticated
using (
  exists (
    select 1 from public.reviews r
    where r.id = review_tags.review_id
      and r.user_id = auth.uid()
  )
)
with check (
  exists (
    select 1 from public.reviews r
    where r.id = review_tags.review_id
      and r.user_id = auth.uid()
  )
);

-- ===============================
-- review_photos policies
-- ===============================

-- 리뷰를 볼 수 있는 사람은 사진도 조회 가능
drop policy if exists "review_photos_select_if_review_selectable" on public.review_photos;
create policy "review_photos_select_if_review_selectable"
on public.review_photos
for select
to authenticated
using (
  exists (
    select 1
    from public.reviews r
    where r.id = review_photos.review_id
      and (
        r.user_id = auth.uid()
        or (
          r.visibility = 'group'
          and exists (
            select 1 from public.group_members gm
            where gm.group_id = r.group_id
              and gm.user_id = auth.uid()
          )
        )
      )
  )
);

-- 작성자만 사진 메타(row) 변경 가능
drop policy if exists "review_photos_write_owner" on public.review_photos;
create policy "review_photos_write_owner"
on public.review_photos
for all
to authenticated
using (
  exists (
    select 1 from public.reviews r
    where r.id = review_photos.review_id
      and r.user_id = auth.uid()
  )
)
with check (
  exists (
    select 1 from public.reviews r
    where r.id = review_photos.review_id
      and r.user_id = auth.uid()
  )
);