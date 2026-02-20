-- 장르/테마 고정 태그 시드 (중복 방지 upsert)
insert into public.tags (name, type, is_system)
values
  ('공포', 'genre', true),
  ('감성', 'genre', true),
  ('추리', 'genre', true),
  ('스릴러', 'genre', true),
  ('코믹', 'genre', true),
  ('액션', 'genre', true),
  ('잠입/미션', 'genre', true),
  ('판타지', 'genre', true),
  ('어드벤처', 'genre', true),
  ('미스터리', 'genre', true),
  ('드라마', 'genre', true),
  ('SF', 'genre', true)
on conflict (type, name) do nothing;