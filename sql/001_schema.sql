-- UUID 생성
create extension if not exists "pgcrypto";

-- ===============================
-- groups
-- ===============================
create table if not exists public.groups (
  id uuid primary key default gen_random_uuid(),
  name text not null,
  created_by uuid not null references auth.users(id) on delete cascade,
  created_at timestamptz not null default now()
);

-- ===============================
-- group_members
-- ===============================
create table if not exists public.group_members (
  group_id uuid not null references public.groups(id) on delete cascade,
  user_id uuid not null references auth.users(id) on delete cascade,
  role text not null default 'member' check (role in ('owner','member')),
  created_at timestamptz not null default now(),
  primary key (group_id, user_id)
);

create index if not exists idx_group_members_user
  on public.group_members(user_id);

-- ===============================
-- rooms
-- ===============================
create table if not exists public.rooms (
  id uuid primary key default gen_random_uuid(),
  vendor_name text not null,
  theme_name text not null,
  region text not null,
  created_by uuid references auth.users(id) on delete set null,
  created_at timestamptz not null default now(),
  constraint uq_rooms_vendor_theme_region
    unique (vendor_name, theme_name, region)
);

create index if not exists idx_rooms_region on public.rooms(region);
create index if not exists idx_rooms_vendor on public.rooms(vendor_name);
create index if not exists idx_rooms_theme on public.rooms(theme_name);

-- ===============================
-- reviews
-- ===============================
create table if not exists public.reviews (
  id uuid primary key default gen_random_uuid(),

  user_id uuid not null references auth.users(id) on delete cascade,
  group_id uuid not null references public.groups(id) on delete cascade,
  room_id uuid not null references public.rooms(id) on delete cascade,

  visibility text not null default 'group'
    check (visibility in ('group','private','link')),
  share_token text unique,

  -- 요약
  overall_rating int not null check (overall_rating between 1 and 5),
  one_liner varchar(100) not null,

  -- 보조 지표 (1~5)
  puzzle_quality int not null check (puzzle_quality between 1 and 5),
  story_direction int not null check (story_direction between 1 and 5),
  set_device_quality int not null check (set_device_quality between 1 and 5),
  fear int not null check (fear between 1 and 5),
  puzzle_difficulty int not null check (puzzle_difficulty between 1 and 5),
  clear_difficulty int not null check (clear_difficulty between 1 and 5),

  -- 방문 메타
  visited_at date not null,
  success boolean not null,
  time_left_min int check (time_left_min is null or time_left_min >= 0),
  party_size int not null check (party_size > 0),
  revisit_intent boolean not null,

  -- 장르 기타 입력 1개
  custom_genre varchar(30),

  -- 본문
  content varchar(3000),

  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),

  -- v1 핵심 제약: 방(테마)당 사용자 1개 리뷰
  constraint uq_reviews_user_room unique (user_id, room_id)
);

create index if not exists idx_reviews_group on public.reviews(group_id);
create index if not exists idx_reviews_room on public.reviews(room_id);
create index if not exists idx_reviews_user on public.reviews(user_id);
create index if not exists idx_reviews_visibility on public.reviews(visibility);
create index if not exists idx_reviews_rating on public.reviews(overall_rating);

-- updated_at 자동 갱신
create or replace function public.set_updated_at()
returns trigger language plpgsql as $$
begin
  new.updated_at = now();
  return new;
end;
$$;

drop trigger if exists trg_reviews_updated_at on public.reviews;
create trigger trg_reviews_updated_at
before update on public.reviews
for each row execute function public.set_updated_at();

-- ===============================
-- tags (장르/테마)
-- ===============================
create table if not exists public.tags (
  id uuid primary key default gen_random_uuid(),
  name text not null,
  type text not null default 'genre' check (type in ('genre')),
  is_system boolean not null default true,
  created_at timestamptz not null default now(),
  constraint uq_tags_type_name unique (type, name)
);

-- ===============================
-- review_tags (M:N)
-- ===============================
create table if not exists public.review_tags (
  review_id uuid not null references public.reviews(id) on delete cascade,
  tag_id uuid not null references public.tags(id) on delete restrict,
  created_at timestamptz not null default now(),
  primary key (review_id, tag_id)
);

create index if not exists idx_review_tags_tag
  on public.review_tags(tag_id);

-- ===============================
-- review_photos
-- ===============================
create table if not exists public.review_photos (
  id uuid primary key default gen_random_uuid(),
  review_id uuid not null references public.reviews(id) on delete cascade,
  path text not null,
  sort_order int not null default 0 check (sort_order between 0 and 2),
  created_at timestamptz not null default now()
);

create index if not exists idx_review_photos_review
  on public.review_photos(review_id);