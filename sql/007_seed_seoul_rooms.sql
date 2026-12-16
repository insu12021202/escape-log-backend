-- 서울 방탈출 지점·테마 일괄 등록 (포스터 없이 행만). 생성: scripts/seed_seoul_rooms.py --sql-out
-- 멱등: 같은 이름(공백·끝의 "점"·대소문자·Ⅰ~Ⅴ 무시)의 지점/테마가 있으면 건너뛴다.
-- 포스터는 이 SQL 뒤에 scripts/seed_seoul_rooms.py 를 돌리면 이 SQL 로 만든 행에만 붙는다.

create or replace function pg_temp.seed_norm(s text) returns text language sql immutable as $$
  select regexp_replace(lower(regexp_replace(translate(coalesce(s, ''), 'ⅠⅡⅢⅣⅤ', '12345'), '\s+', '', 'g')), '점$', '')
$$;

begin;

-- 키이스케이프 후즈데어 (강남)
insert into public.vendors (id, name, region, created_by)
select 'e42bdb39-0c8f-549f-8177-46fb0df80df5'::uuid, '키이스케이프 후즈데어', '강남', 'f8875a0a-3911-431b-a8bf-6b92077be264'::uuid
where not exists (select 1 from public.vendors where pg_temp.seed_norm(name) = pg_temp.seed_norm('키이스케이프 후즈데어'));
insert into public.rooms (id, vendor_id, theme_name, created_by)
select 'd66d6fe0-a9e9-5887-8cea-96094a45ab2f'::uuid, vv.id, 'AYAKO', 'f8875a0a-3911-431b-a8bf-6b92077be264'::uuid
from (select id from public.vendors
      where pg_temp.seed_norm(name) = pg_temp.seed_norm('키이스케이프 후즈데어')
      order by (id = 'e42bdb39-0c8f-549f-8177-46fb0df80df5'::uuid) desc, created_at limit 1) vv
where not exists (select 1 from public.rooms r where r.vendor_id = vv.id
                  and pg_temp.seed_norm(r.theme_name) = pg_temp.seed_norm('AYAKO'));
insert into public.rooms (id, vendor_id, theme_name, created_by)
select 'd1c94f89-f902-55d2-9553-7afad1ee7c70'::uuid, vv.id, '투투 어드벤쳐', 'f8875a0a-3911-431b-a8bf-6b92077be264'::uuid
from (select id from public.vendors
      where pg_temp.seed_norm(name) = pg_temp.seed_norm('키이스케이프 후즈데어')
      order by (id = 'e42bdb39-0c8f-549f-8177-46fb0df80df5'::uuid) desc, created_at limit 1) vv
where not exists (select 1 from public.rooms r where r.vendor_id = vv.id
                  and pg_temp.seed_norm(r.theme_name) = pg_temp.seed_norm('투투 어드벤쳐'));
insert into public.rooms (id, vendor_id, theme_name, created_by)
select '0e201044-55f6-5920-9802-d67ac0c4db23'::uuid, vv.id, '괴록', 'f8875a0a-3911-431b-a8bf-6b92077be264'::uuid
from (select id from public.vendors
      where pg_temp.seed_norm(name) = pg_temp.seed_norm('키이스케이프 후즈데어')
      order by (id = 'e42bdb39-0c8f-549f-8177-46fb0df80df5'::uuid) desc, created_at limit 1) vv
where not exists (select 1 from public.rooms r where r.vendor_id = vv.id
                  and pg_temp.seed_norm(r.theme_name) = pg_temp.seed_norm('괴록'));

-- 키이스케이프 STATION (강남)
insert into public.vendors (id, name, region, created_by)
select '6d2203cb-a665-5040-a4a3-407a06529338'::uuid, '키이스케이프 STATION', '강남', 'f8875a0a-3911-431b-a8bf-6b92077be264'::uuid
where not exists (select 1 from public.vendors where pg_temp.seed_norm(name) = pg_temp.seed_norm('키이스케이프 STATION'));
insert into public.rooms (id, vendor_id, theme_name, created_by)
select 'ba02139b-0d96-5cd5-9882-bc1e3e9311d1'::uuid, vv.id, '머니머니부동산', 'f8875a0a-3911-431b-a8bf-6b92077be264'::uuid
from (select id from public.vendors
      where pg_temp.seed_norm(name) = pg_temp.seed_norm('키이스케이프 STATION')
      order by (id = '6d2203cb-a665-5040-a4a3-407a06529338'::uuid) desc, created_at limit 1) vv
where not exists (select 1 from public.rooms r where r.vendor_id = vv.id
                  and pg_temp.seed_norm(r.theme_name) = pg_temp.seed_norm('머니머니부동산'));
insert into public.rooms (id, vendor_id, theme_name, created_by)
select 'd021c7a1-bbcb-563b-9cf9-e3af6c487dc2'::uuid, vv.id, '내 방', 'f8875a0a-3911-431b-a8bf-6b92077be264'::uuid
from (select id from public.vendors
      where pg_temp.seed_norm(name) = pg_temp.seed_norm('키이스케이프 STATION')
      order by (id = '6d2203cb-a665-5040-a4a3-407a06529338'::uuid) desc, created_at limit 1) vv
where not exists (select 1 from public.rooms r where r.vendor_id = vv.id
                  and pg_temp.seed_norm(r.theme_name) = pg_temp.seed_norm('내 방'));
insert into public.rooms (id, vendor_id, theme_name, created_by)
select 'c9f0171b-e1d6-5e1a-a8aa-bba86ccefacf'::uuid, vv.id, 'NOSTALGIA VISTA', 'f8875a0a-3911-431b-a8bf-6b92077be264'::uuid
from (select id from public.vendors
      where pg_temp.seed_norm(name) = pg_temp.seed_norm('키이스케이프 STATION')
      order by (id = '6d2203cb-a665-5040-a4a3-407a06529338'::uuid) desc, created_at limit 1) vv
where not exists (select 1 from public.rooms r where r.vendor_id = vv.id
                  and pg_temp.seed_norm(r.theme_name) = pg_temp.seed_norm('NOSTALGIA VISTA'));

-- 키이스케이프 LOG_IN 1 (강남)
insert into public.vendors (id, name, region, created_by)
select '81e479a3-04c8-5613-b2c0-ce938872525e'::uuid, '키이스케이프 LOG_IN 1', '강남', 'f8875a0a-3911-431b-a8bf-6b92077be264'::uuid
where not exists (select 1 from public.vendors where pg_temp.seed_norm(name) = pg_temp.seed_norm('키이스케이프 LOG_IN 1'));
insert into public.rooms (id, vendor_id, theme_name, created_by)
select '774675e2-d045-5026-926d-aa723bc48271'::uuid, vv.id, 'FOR FREE', 'f8875a0a-3911-431b-a8bf-6b92077be264'::uuid
from (select id from public.vendors
      where pg_temp.seed_norm(name) = pg_temp.seed_norm('키이스케이프 LOG_IN 1')
      order by (id = '81e479a3-04c8-5613-b2c0-ce938872525e'::uuid) desc, created_at limit 1) vv
where not exists (select 1 from public.rooms r where r.vendor_id = vv.id
                  and pg_temp.seed_norm(r.theme_name) = pg_temp.seed_norm('FOR FREE'));
insert into public.rooms (id, vendor_id, theme_name, created_by)
select '3625a289-9be7-5e0c-ba38-4bca9927bac0'::uuid, vv.id, '머니머니패키지', 'f8875a0a-3911-431b-a8bf-6b92077be264'::uuid
from (select id from public.vendors
      where pg_temp.seed_norm(name) = pg_temp.seed_norm('키이스케이프 LOG_IN 1')
      order by (id = '81e479a3-04c8-5613-b2c0-ce938872525e'::uuid) desc, created_at limit 1) vv
where not exists (select 1 from public.rooms r where r.vendor_id = vv.id
                  and pg_temp.seed_norm(r.theme_name) = pg_temp.seed_norm('머니머니패키지'));

-- 키이스케이프 LOG_IN 2 (강남)
insert into public.vendors (id, name, region, created_by)
select 'dc0870f1-a18d-59d1-bc84-aff6c5bb8c7d'::uuid, '키이스케이프 LOG_IN 2', '강남', 'f8875a0a-3911-431b-a8bf-6b92077be264'::uuid
where not exists (select 1 from public.vendors where pg_temp.seed_norm(name) = pg_temp.seed_norm('키이스케이프 LOG_IN 2'));
insert into public.rooms (id, vendor_id, theme_name, created_by)
select '9ee96c24-305d-5c22-a348-33a04f04a7d8'::uuid, vv.id, 'NOT MONKEY PROJECT', 'f8875a0a-3911-431b-a8bf-6b92077be264'::uuid
from (select id from public.vendors
      where pg_temp.seed_norm(name) = pg_temp.seed_norm('키이스케이프 LOG_IN 2')
      order by (id = 'dc0870f1-a18d-59d1-bc84-aff6c5bb8c7d'::uuid) desc, created_at limit 1) vv
where not exists (select 1 from public.rooms r where r.vendor_id = vv.id
                  and pg_temp.seed_norm(r.theme_name) = pg_temp.seed_norm('NOT MONKEY PROJECT'));
insert into public.rooms (id, vendor_id, theme_name, created_by)
select '79553d0a-eb3d-558b-a9a3-ed8730e7bca0'::uuid, vv.id, 'A GENTLE MONDAY', 'f8875a0a-3911-431b-a8bf-6b92077be264'::uuid
from (select id from public.vendors
      where pg_temp.seed_norm(name) = pg_temp.seed_norm('키이스케이프 LOG_IN 2')
      order by (id = 'dc0870f1-a18d-59d1-bc84-aff6c5bb8c7d'::uuid) desc, created_at limit 1) vv
where not exists (select 1 from public.rooms r where r.vendor_id = vv.id
                  and pg_temp.seed_norm(r.theme_name) = pg_temp.seed_norm('A GENTLE MONDAY'));
insert into public.rooms (id, vendor_id, theme_name, created_by)
select '62502310-c625-5b81-81fd-f6546b74f9a5'::uuid, vv.id, 'BACK TO THE SCENE+', 'f8875a0a-3911-431b-a8bf-6b92077be264'::uuid
from (select id from public.vendors
      where pg_temp.seed_norm(name) = pg_temp.seed_norm('키이스케이프 LOG_IN 2')
      order by (id = 'dc0870f1-a18d-59d1-bc84-aff6c5bb8c7d'::uuid) desc, created_at limit 1) vv
where not exists (select 1 from public.rooms r where r.vendor_id = vv.id
                  and pg_temp.seed_norm(r.theme_name) = pg_temp.seed_norm('BACK TO THE SCENE+'));

-- 키이스케이프 메모리컴퍼니 (강남)
insert into public.vendors (id, name, region, created_by)
select 'bf2bdab5-1f49-5742-b628-f66001da7110'::uuid, '키이스케이프 메모리컴퍼니', '강남', 'f8875a0a-3911-431b-a8bf-6b92077be264'::uuid
where not exists (select 1 from public.vendors where pg_temp.seed_norm(name) = pg_temp.seed_norm('키이스케이프 메모리컴퍼니'));
insert into public.rooms (id, vendor_id, theme_name, created_by)
select 'c1909ffa-e346-5c30-b44b-40c1c1402ccb'::uuid, vv.id, 'FILM BY EDDY', 'f8875a0a-3911-431b-a8bf-6b92077be264'::uuid
from (select id from public.vendors
      where pg_temp.seed_norm(name) = pg_temp.seed_norm('키이스케이프 메모리컴퍼니')
      order by (id = 'bf2bdab5-1f49-5742-b628-f66001da7110'::uuid) desc, created_at limit 1) vv
where not exists (select 1 from public.rooms r where r.vendor_id = vv.id
                  and pg_temp.seed_norm(r.theme_name) = pg_temp.seed_norm('FILM BY EDDY'));
insert into public.rooms (id, vendor_id, theme_name, created_by)
select 'ee3029dd-500a-50aa-9007-1f1a74dd0bf6'::uuid, vv.id, 'FILM BY STEVE', 'f8875a0a-3911-431b-a8bf-6b92077be264'::uuid
from (select id from public.vendors
      where pg_temp.seed_norm(name) = pg_temp.seed_norm('키이스케이프 메모리컴퍼니')
      order by (id = 'bf2bdab5-1f49-5742-b628-f66001da7110'::uuid) desc, created_at limit 1) vv
where not exists (select 1 from public.rooms r where r.vendor_id = vv.id
                  and pg_temp.seed_norm(r.theme_name) = pg_temp.seed_norm('FILM BY STEVE'));
insert into public.rooms (id, vendor_id, theme_name, created_by)
select '121b93a4-2d90-5665-9fa9-f009db61e581'::uuid, vv.id, 'FILM BY BOB', 'f8875a0a-3911-431b-a8bf-6b92077be264'::uuid
from (select id from public.vendors
      where pg_temp.seed_norm(name) = pg_temp.seed_norm('키이스케이프 메모리컴퍼니')
      order by (id = 'bf2bdab5-1f49-5742-b628-f66001da7110'::uuid) desc, created_at limit 1) vv
where not exists (select 1 from public.rooms r where r.vendor_id = vv.id
                  and pg_temp.seed_norm(r.theme_name) = pg_temp.seed_norm('FILM BY BOB'));

-- 키이스케이프 우주라이크 (강남)
insert into public.vendors (id, name, region, created_by)
select '9b5d3e62-8182-51e0-985a-d1c842c2c7ac'::uuid, '키이스케이프 우주라이크', '강남', 'f8875a0a-3911-431b-a8bf-6b92077be264'::uuid
where not exists (select 1 from public.vendors where pg_temp.seed_norm(name) = pg_temp.seed_norm('키이스케이프 우주라이크'));
insert into public.rooms (id, vendor_id, theme_name, created_by)
select 'e14f21bb-2f97-56ce-aee8-896104365d25'::uuid, vv.id, 'WANNA GO HOME', 'f8875a0a-3911-431b-a8bf-6b92077be264'::uuid
from (select id from public.vendors
      where pg_temp.seed_norm(name) = pg_temp.seed_norm('키이스케이프 우주라이크')
      order by (id = '9b5d3e62-8182-51e0-985a-d1c842c2c7ac'::uuid) desc, created_at limit 1) vv
where not exists (select 1 from public.rooms r where r.vendor_id = vv.id
                  and pg_temp.seed_norm(r.theme_name) = pg_temp.seed_norm('WANNA GO HOME'));
insert into public.rooms (id, vendor_id, theme_name, created_by)
select '2d2b4880-d6d5-59dd-80c9-0f107940553f'::uuid, vv.id, 'US', 'f8875a0a-3911-431b-a8bf-6b92077be264'::uuid
from (select id from public.vendors
      where pg_temp.seed_norm(name) = pg_temp.seed_norm('키이스케이프 우주라이크')
      order by (id = '9b5d3e62-8182-51e0-985a-d1c842c2c7ac'::uuid) desc, created_at limit 1) vv
where not exists (select 1 from public.rooms r where r.vendor_id = vv.id
                  and pg_temp.seed_norm(r.theme_name) = pg_temp.seed_norm('US'));

-- 키이스케이프 더오름 (강남)
insert into public.vendors (id, name, region, created_by)
select '0bb09d63-70b8-5e8b-9b07-f1519927eac8'::uuid, '키이스케이프 더오름', '강남', 'f8875a0a-3911-431b-a8bf-6b92077be264'::uuid
where not exists (select 1 from public.vendors where pg_temp.seed_norm(name) = pg_temp.seed_norm('키이스케이프 더오름'));
insert into public.rooms (id, vendor_id, theme_name, created_by)
select 'bda84a20-81f1-5e30-b9d9-e434b3e34d58'::uuid, vv.id, '엔제리오', 'f8875a0a-3911-431b-a8bf-6b92077be264'::uuid
from (select id from public.vendors
      where pg_temp.seed_norm(name) = pg_temp.seed_norm('키이스케이프 더오름')
      order by (id = '0bb09d63-70b8-5e8b-9b07-f1519927eac8'::uuid) desc, created_at limit 1) vv
where not exists (select 1 from public.rooms r where r.vendor_id = vv.id
                  and pg_temp.seed_norm(r.theme_name) = pg_temp.seed_norm('엔제리오'));
insert into public.rooms (id, vendor_id, theme_name, created_by)
select '30da9523-dc3a-50ab-9a77-27e4f8920305'::uuid, vv.id, '네드', 'f8875a0a-3911-431b-a8bf-6b92077be264'::uuid
from (select id from public.vendors
      where pg_temp.seed_norm(name) = pg_temp.seed_norm('키이스케이프 더오름')
      order by (id = '0bb09d63-70b8-5e8b-9b07-f1519927eac8'::uuid) desc, created_at limit 1) vv
where not exists (select 1 from public.rooms r where r.vendor_id = vv.id
                  and pg_temp.seed_norm(r.theme_name) = pg_temp.seed_norm('네드'));

-- 키이스케이프 강남점 (강남)
insert into public.vendors (id, name, region, created_by)
select '9ca2151d-27db-520a-a400-5b419471d9b0'::uuid, '키이스케이프 강남점', '강남', 'f8875a0a-3911-431b-a8bf-6b92077be264'::uuid
where not exists (select 1 from public.vendors where pg_temp.seed_norm(name) = pg_temp.seed_norm('키이스케이프 강남점'));
insert into public.rooms (id, vendor_id, theme_name, created_by)
select '15a27b96-1839-5f8b-8c38-fe4e0d02305b'::uuid, vv.id, '그카지말라캤자나', 'f8875a0a-3911-431b-a8bf-6b92077be264'::uuid
from (select id from public.vendors
      where pg_temp.seed_norm(name) = pg_temp.seed_norm('키이스케이프 강남점')
      order by (id = '9ca2151d-27db-520a-a400-5b419471d9b0'::uuid) desc, created_at limit 1) vv
where not exists (select 1 from public.rooms r where r.vendor_id = vv.id
                  and pg_temp.seed_norm(r.theme_name) = pg_temp.seed_norm('그카지말라캤자나'));
insert into public.rooms (id, vendor_id, theme_name, created_by)
select '0dc1d6bd-c441-52d3-b41e-6fea959a3af7'::uuid, vv.id, '살랑살랑연구소', 'f8875a0a-3911-431b-a8bf-6b92077be264'::uuid
from (select id from public.vendors
      where pg_temp.seed_norm(name) = pg_temp.seed_norm('키이스케이프 강남점')
      order by (id = '9ca2151d-27db-520a-a400-5b419471d9b0'::uuid) desc, created_at limit 1) vv
where not exists (select 1 from public.rooms r where r.vendor_id = vv.id
                  and pg_temp.seed_norm(r.theme_name) = pg_temp.seed_norm('살랑살랑연구소'));
insert into public.rooms (id, vendor_id, theme_name, created_by)
select '40d07422-eb07-5954-b9b1-4d33603c268e'::uuid, vv.id, '월야애담', 'f8875a0a-3911-431b-a8bf-6b92077be264'::uuid
from (select id from public.vendors
      where pg_temp.seed_norm(name) = pg_temp.seed_norm('키이스케이프 강남점')
      order by (id = '9ca2151d-27db-520a-a400-5b419471d9b0'::uuid) desc, created_at limit 1) vv
where not exists (select 1 from public.rooms r where r.vendor_id = vv.id
                  and pg_temp.seed_norm(r.theme_name) = pg_temp.seed_norm('월야애담'));

-- 키이스케이프 홍대점 (홍대)
insert into public.vendors (id, name, region, created_by)
select 'c0520d31-75bc-5e6b-a586-d4d54f39bd3c'::uuid, '키이스케이프 홍대점', '홍대', 'f8875a0a-3911-431b-a8bf-6b92077be264'::uuid
where not exists (select 1 from public.vendors where pg_temp.seed_norm(name) = pg_temp.seed_norm('키이스케이프 홍대점'));
insert into public.rooms (id, vendor_id, theme_name, created_by)
select '9d3c13c9-3c72-5ba3-b38a-10fd714e8ef4'::uuid, vv.id, '삐릿-뽀', 'f8875a0a-3911-431b-a8bf-6b92077be264'::uuid
from (select id from public.vendors
      where pg_temp.seed_norm(name) = pg_temp.seed_norm('키이스케이프 홍대점')
      order by (id = 'c0520d31-75bc-5e6b-a586-d4d54f39bd3c'::uuid) desc, created_at limit 1) vv
where not exists (select 1 from public.rooms r where r.vendor_id = vv.id
                  and pg_temp.seed_norm(r.theme_name) = pg_temp.seed_norm('삐릿-뽀'));
insert into public.rooms (id, vendor_id, theme_name, created_by)
select '0d8e8cae-262a-5408-a099-7db57de1fa71'::uuid, vv.id, '홀리데이', 'f8875a0a-3911-431b-a8bf-6b92077be264'::uuid
from (select id from public.vendors
      where pg_temp.seed_norm(name) = pg_temp.seed_norm('키이스케이프 홍대점')
      order by (id = 'c0520d31-75bc-5e6b-a586-d4d54f39bd3c'::uuid) desc, created_at limit 1) vv
where not exists (select 1 from public.rooms r where r.vendor_id = vv.id
                  and pg_temp.seed_norm(r.theme_name) = pg_temp.seed_norm('홀리데이'));
insert into public.rooms (id, vendor_id, theme_name, created_by)
select '0126020b-0692-5da1-a4d2-f34c4da69089'::uuid, vv.id, '고백', 'f8875a0a-3911-431b-a8bf-6b92077be264'::uuid
from (select id from public.vendors
      where pg_temp.seed_norm(name) = pg_temp.seed_norm('키이스케이프 홍대점')
      order by (id = 'c0520d31-75bc-5e6b-a586-d4d54f39bd3c'::uuid) desc, created_at limit 1) vv
where not exists (select 1 from public.rooms r where r.vendor_id = vv.id
                  and pg_temp.seed_norm(r.theme_name) = pg_temp.seed_norm('고백'));

-- 비트포비아 홍대던전 (홍대)
insert into public.vendors (id, name, region, created_by)
select '3ab28650-d585-50eb-8a7b-be17a5cf4ba1'::uuid, '비트포비아 홍대던전', '홍대', 'f8875a0a-3911-431b-a8bf-6b92077be264'::uuid
where not exists (select 1 from public.vendors where pg_temp.seed_norm(name) = pg_temp.seed_norm('비트포비아 홍대던전'));
insert into public.rooms (id, vendor_id, theme_name, created_by)
select 'dfa68829-f5e4-50cd-bb94-230efaa72873'::uuid, vv.id, '오늘 나는', 'f8875a0a-3911-431b-a8bf-6b92077be264'::uuid
from (select id from public.vendors
      where pg_temp.seed_norm(name) = pg_temp.seed_norm('비트포비아 홍대던전')
      order by (id = '3ab28650-d585-50eb-8a7b-be17a5cf4ba1'::uuid) desc, created_at limit 1) vv
where not exists (select 1 from public.rooms r where r.vendor_id = vv.id
                  and pg_temp.seed_norm(r.theme_name) = pg_temp.seed_norm('오늘 나는'));
insert into public.rooms (id, vendor_id, theme_name, created_by)
select '092bbcf6-29c6-5a09-a8d9-2c576e0caa5e'::uuid, vv.id, '사라진 보물 : 대저택의 비밀', 'f8875a0a-3911-431b-a8bf-6b92077be264'::uuid
from (select id from public.vendors
      where pg_temp.seed_norm(name) = pg_temp.seed_norm('비트포비아 홍대던전')
      order by (id = '3ab28650-d585-50eb-8a7b-be17a5cf4ba1'::uuid) desc, created_at limit 1) vv
where not exists (select 1 from public.rooms r where r.vendor_id = vv.id
                  and pg_temp.seed_norm(r.theme_name) = pg_temp.seed_norm('사라진 보물 : 대저택의 비밀'));
insert into public.rooms (id, vendor_id, theme_name, created_by)
select 'c8c4a170-4303-5d10-bf62-0efd98f9a4e8'::uuid, vv.id, '날씨의 신', 'f8875a0a-3911-431b-a8bf-6b92077be264'::uuid
from (select id from public.vendors
      where pg_temp.seed_norm(name) = pg_temp.seed_norm('비트포비아 홍대던전')
      order by (id = '3ab28650-d585-50eb-8a7b-be17a5cf4ba1'::uuid) desc, created_at limit 1) vv
where not exists (select 1 from public.rooms r where r.vendor_id = vv.id
                  and pg_temp.seed_norm(r.theme_name) = pg_temp.seed_norm('날씨의 신'));
insert into public.rooms (id, vendor_id, theme_name, created_by)
select '8c186ad7-88ff-5c8a-a9b1-83ebf03e4279'::uuid, vv.id, '꿈의 공장', 'f8875a0a-3911-431b-a8bf-6b92077be264'::uuid
from (select id from public.vendors
      where pg_temp.seed_norm(name) = pg_temp.seed_norm('비트포비아 홍대던전')
      order by (id = '3ab28650-d585-50eb-8a7b-be17a5cf4ba1'::uuid) desc, created_at limit 1) vv
where not exists (select 1 from public.rooms r where r.vendor_id = vv.id
                  and pg_temp.seed_norm(r.theme_name) = pg_temp.seed_norm('꿈의 공장'));

-- 비트포비아 던전101 (홍대)
insert into public.vendors (id, name, region, created_by)
select '92037abb-e9b0-5b25-a42b-fd02d201c267'::uuid, '비트포비아 던전101', '홍대', 'f8875a0a-3911-431b-a8bf-6b92077be264'::uuid
where not exists (select 1 from public.vendors where pg_temp.seed_norm(name) = pg_temp.seed_norm('비트포비아 던전101'));
insert into public.rooms (id, vendor_id, theme_name, created_by)
select '19aad1b5-572f-506a-809e-0baaea6f44ad'::uuid, vv.id, '화생설화 : Blooming', 'f8875a0a-3911-431b-a8bf-6b92077be264'::uuid
from (select id from public.vendors
      where pg_temp.seed_norm(name) = pg_temp.seed_norm('비트포비아 던전101')
      order by (id = '92037abb-e9b0-5b25-a42b-fd02d201c267'::uuid) desc, created_at limit 1) vv
where not exists (select 1 from public.rooms r where r.vendor_id = vv.id
                  and pg_temp.seed_norm(r.theme_name) = pg_temp.seed_norm('화생설화 : Blooming'));
insert into public.rooms (id, vendor_id, theme_name, created_by)
select '12149def-7eb3-59b6-904b-a86ce51786b3'::uuid, vv.id, 'LET’S PLAY TOGETHER', 'f8875a0a-3911-431b-a8bf-6b92077be264'::uuid
from (select id from public.vendors
      where pg_temp.seed_norm(name) = pg_temp.seed_norm('비트포비아 던전101')
      order by (id = '92037abb-e9b0-5b25-a42b-fd02d201c267'::uuid) desc, created_at limit 1) vv
where not exists (select 1 from public.rooms r where r.vendor_id = vv.id
                  and pg_temp.seed_norm(r.theme_name) = pg_temp.seed_norm('LET’S PLAY TOGETHER'));
insert into public.rooms (id, vendor_id, theme_name, created_by)
select '2aebbbae-9868-5906-aa27-8d73fd5c7ecf'::uuid, vv.id, '전래동 자살사건', 'f8875a0a-3911-431b-a8bf-6b92077be264'::uuid
from (select id from public.vendors
      where pg_temp.seed_norm(name) = pg_temp.seed_norm('비트포비아 던전101')
      order by (id = '92037abb-e9b0-5b25-a42b-fd02d201c267'::uuid) desc, created_at limit 1) vv
where not exists (select 1 from public.rooms r where r.vendor_id = vv.id
                  and pg_temp.seed_norm(r.theme_name) = pg_temp.seed_norm('전래동 자살사건'));
insert into public.rooms (id, vendor_id, theme_name, created_by)
select '9720237d-b50f-5f57-ae7c-1f56abead659'::uuid, vv.id, 'MST 엔터테인먼트', 'f8875a0a-3911-431b-a8bf-6b92077be264'::uuid
from (select id from public.vendors
      where pg_temp.seed_norm(name) = pg_temp.seed_norm('비트포비아 던전101')
      order by (id = '92037abb-e9b0-5b25-a42b-fd02d201c267'::uuid) desc, created_at limit 1) vv
where not exists (select 1 from public.rooms r where r.vendor_id = vv.id
                  and pg_temp.seed_norm(r.theme_name) = pg_temp.seed_norm('MST 엔터테인먼트'));

-- 비트포비아 홍대던전3 (홍대)
insert into public.vendors (id, name, region, created_by)
select '6f5c045d-2b21-5151-88e2-609aab474931'::uuid, '비트포비아 홍대던전3', '홍대', 'f8875a0a-3911-431b-a8bf-6b92077be264'::uuid
where not exists (select 1 from public.vendors where pg_temp.seed_norm(name) = pg_temp.seed_norm('비트포비아 홍대던전3'));
insert into public.rooms (id, vendor_id, theme_name, created_by)
select '5506d22c-1ce7-5c06-ba4f-47616bc86c56'::uuid, vv.id, '이미지 세탁소', 'f8875a0a-3911-431b-a8bf-6b92077be264'::uuid
from (select id from public.vendors
      where pg_temp.seed_norm(name) = pg_temp.seed_norm('비트포비아 홍대던전3')
      order by (id = '6f5c045d-2b21-5151-88e2-609aab474931'::uuid) desc, created_at limit 1) vv
where not exists (select 1 from public.rooms r where r.vendor_id = vv.id
                  and pg_temp.seed_norm(r.theme_name) = pg_temp.seed_norm('이미지 세탁소'));
insert into public.rooms (id, vendor_id, theme_name, created_by)
select 'a2726637-ea91-53d6-86ff-f6c2f4dc98d3'::uuid, vv.id, '그달동네', 'f8875a0a-3911-431b-a8bf-6b92077be264'::uuid
from (select id from public.vendors
      where pg_temp.seed_norm(name) = pg_temp.seed_norm('비트포비아 홍대던전3')
      order by (id = '6f5c045d-2b21-5151-88e2-609aab474931'::uuid) desc, created_at limit 1) vv
where not exists (select 1 from public.rooms r where r.vendor_id = vv.id
                  and pg_temp.seed_norm(r.theme_name) = pg_temp.seed_norm('그달동네'));
insert into public.rooms (id, vendor_id, theme_name, created_by)
select '9054db65-cf7d-5ea6-aa47-5600a64cc85f'::uuid, vv.id, 'And I met E', 'f8875a0a-3911-431b-a8bf-6b92077be264'::uuid
from (select id from public.vendors
      where pg_temp.seed_norm(name) = pg_temp.seed_norm('비트포비아 홍대던전3')
      order by (id = '6f5c045d-2b21-5151-88e2-609aab474931'::uuid) desc, created_at limit 1) vv
where not exists (select 1 from public.rooms r where r.vendor_id = vv.id
                  and pg_temp.seed_norm(r.theme_name) = pg_temp.seed_norm('And I met E'));
insert into public.rooms (id, vendor_id, theme_name, created_by)
select 'da58baae-7d3c-51c3-8101-40cb484ca606'::uuid, vv.id, '경성 연쇄실종사건', 'f8875a0a-3911-431b-a8bf-6b92077be264'::uuid
from (select id from public.vendors
      where pg_temp.seed_norm(name) = pg_temp.seed_norm('비트포비아 홍대던전3')
      order by (id = '6f5c045d-2b21-5151-88e2-609aab474931'::uuid) desc, created_at limit 1) vv
where not exists (select 1 from public.rooms r where r.vendor_id = vv.id
                  and pg_temp.seed_norm(r.theme_name) = pg_temp.seed_norm('경성 연쇄실종사건'));

-- 비트포비아 강남던전 (강남)
insert into public.vendors (id, name, region, created_by)
select '43a7b7de-7025-5efe-9250-e234446a1ed2'::uuid, '비트포비아 강남던전', '강남', 'f8875a0a-3911-431b-a8bf-6b92077be264'::uuid
where not exists (select 1 from public.vendors where pg_temp.seed_norm(name) = pg_temp.seed_norm('비트포비아 강남던전'));
insert into public.rooms (id, vendor_id, theme_name, created_by)
select '0ee10109-32d1-5eba-b73d-9ce99aecd20d'::uuid, vv.id, '대호시장 살인사건', 'f8875a0a-3911-431b-a8bf-6b92077be264'::uuid
from (select id from public.vendors
      where pg_temp.seed_norm(name) = pg_temp.seed_norm('비트포비아 강남던전')
      order by (id = '43a7b7de-7025-5efe-9250-e234446a1ed2'::uuid) desc, created_at limit 1) vv
where not exists (select 1 from public.rooms r where r.vendor_id = vv.id
                  and pg_temp.seed_norm(r.theme_name) = pg_temp.seed_norm('대호시장 살인사건'));
insert into public.rooms (id, vendor_id, theme_name, created_by)
select 'b5ab90ef-87bf-55f0-8279-4e43619b12e5'::uuid, vv.id, 'LOST KINGDOM : 잊혀진 전설', 'f8875a0a-3911-431b-a8bf-6b92077be264'::uuid
from (select id from public.vendors
      where pg_temp.seed_norm(name) = pg_temp.seed_norm('비트포비아 강남던전')
      order by (id = '43a7b7de-7025-5efe-9250-e234446a1ed2'::uuid) desc, created_at limit 1) vv
where not exists (select 1 from public.rooms r where r.vendor_id = vv.id
                  and pg_temp.seed_norm(r.theme_name) = pg_temp.seed_norm('LOST KINGDOM : 잊혀진 전설'));
insert into public.rooms (id, vendor_id, theme_name, created_by)
select 'd26e9c2b-6006-59a9-90c7-4558bc9911fa'::uuid, vv.id, '마음을 그려드립니다', 'f8875a0a-3911-431b-a8bf-6b92077be264'::uuid
from (select id from public.vendors
      where pg_temp.seed_norm(name) = pg_temp.seed_norm('비트포비아 강남던전')
      order by (id = '43a7b7de-7025-5efe-9250-e234446a1ed2'::uuid) desc, created_at limit 1) vv
where not exists (select 1 from public.rooms r where r.vendor_id = vv.id
                  and pg_temp.seed_norm(r.theme_name) = pg_temp.seed_norm('마음을 그려드립니다'));
insert into public.rooms (id, vendor_id, theme_name, created_by)
select '0cc0a646-005a-5585-9499-10ed5f026863'::uuid, vv.id, '강남목욕탕', 'f8875a0a-3911-431b-a8bf-6b92077be264'::uuid
from (select id from public.vendors
      where pg_temp.seed_norm(name) = pg_temp.seed_norm('비트포비아 강남던전')
      order by (id = '43a7b7de-7025-5efe-9250-e234446a1ed2'::uuid) desc, created_at limit 1) vv
where not exists (select 1 from public.rooms r where r.vendor_id = vv.id
                  and pg_temp.seed_norm(r.theme_name) = pg_temp.seed_norm('강남목욕탕'));

-- 비트포비아 강남던전2 (강남)
insert into public.vendors (id, name, region, created_by)
select '9f391475-573f-5e39-89c5-e166018c2020'::uuid, '비트포비아 강남던전2', '강남', 'f8875a0a-3911-431b-a8bf-6b92077be264'::uuid
where not exists (select 1 from public.vendors where pg_temp.seed_norm(name) = pg_temp.seed_norm('비트포비아 강남던전2'));
insert into public.rooms (id, vendor_id, theme_name, created_by)
select '70d4a90d-3bb2-5daf-a700-e2f57c5a4cfb'::uuid, vv.id, 'MAYDAY', 'f8875a0a-3911-431b-a8bf-6b92077be264'::uuid
from (select id from public.vendors
      where pg_temp.seed_norm(name) = pg_temp.seed_norm('비트포비아 강남던전2')
      order by (id = '9f391475-573f-5e39-89c5-e166018c2020'::uuid) desc, created_at limit 1) vv
where not exists (select 1 from public.rooms r where r.vendor_id = vv.id
                  and pg_temp.seed_norm(r.theme_name) = pg_temp.seed_norm('MAYDAY'));
insert into public.rooms (id, vendor_id, theme_name, created_by)
select '11565fd2-1875-5819-a406-acf08851c9f9'::uuid, vv.id, 'LOST KINGDOM2 : 대탐험의 시작', 'f8875a0a-3911-431b-a8bf-6b92077be264'::uuid
from (select id from public.vendors
      where pg_temp.seed_norm(name) = pg_temp.seed_norm('비트포비아 강남던전2')
      order by (id = '9f391475-573f-5e39-89c5-e166018c2020'::uuid) desc, created_at limit 1) vv
where not exists (select 1 from public.rooms r where r.vendor_id = vv.id
                  and pg_temp.seed_norm(r.theme_name) = pg_temp.seed_norm('LOST KINGDOM2 : 대탐험의 시작'));

-- 비트포비아 던전루나 (강남)
insert into public.vendors (id, name, region, created_by)
select 'bc193516-76e7-5597-876d-d47bd26aba80'::uuid, '비트포비아 던전루나', '강남', 'f8875a0a-3911-431b-a8bf-6b92077be264'::uuid
where not exists (select 1 from public.vendors where pg_temp.seed_norm(name) = pg_temp.seed_norm('비트포비아 던전루나'));
insert into public.rooms (id, vendor_id, theme_name, created_by)
select '9f554863-7d42-5375-8c15-3f094d1d3b53'::uuid, vv.id, '3일', 'f8875a0a-3911-431b-a8bf-6b92077be264'::uuid
from (select id from public.vendors
      where pg_temp.seed_norm(name) = pg_temp.seed_norm('비트포비아 던전루나')
      order by (id = 'bc193516-76e7-5597-876d-d47bd26aba80'::uuid) desc, created_at limit 1) vv
where not exists (select 1 from public.rooms r where r.vendor_id = vv.id
                  and pg_temp.seed_norm(r.theme_name) = pg_temp.seed_norm('3일'));
insert into public.rooms (id, vendor_id, theme_name, created_by)
select 'b6ea8c19-795c-50e8-8297-d61083c20cc5'::uuid, vv.id, '검은 운명의 밤', 'f8875a0a-3911-431b-a8bf-6b92077be264'::uuid
from (select id from public.vendors
      where pg_temp.seed_norm(name) = pg_temp.seed_norm('비트포비아 던전루나')
      order by (id = 'bc193516-76e7-5597-876d-d47bd26aba80'::uuid) desc, created_at limit 1) vv
where not exists (select 1 from public.rooms r where r.vendor_id = vv.id
                  and pg_temp.seed_norm(r.theme_name) = pg_temp.seed_norm('검은 운명의 밤'));

-- 비트포비아 던전스텔라 (강남)
insert into public.vendors (id, name, region, created_by)
select '9cec1c7d-9816-56f5-af9f-cc0367e23dd1'::uuid, '비트포비아 던전스텔라', '강남', 'f8875a0a-3911-431b-a8bf-6b92077be264'::uuid
where not exists (select 1 from public.vendors where pg_temp.seed_norm(name) = pg_temp.seed_norm('비트포비아 던전스텔라'));
insert into public.rooms (id, vendor_id, theme_name, created_by)
select 'd8d6bd59-6fda-5174-9c14-aeb20dca73f1'::uuid, vv.id, '데스티니 앤드 타로', 'f8875a0a-3911-431b-a8bf-6b92077be264'::uuid
from (select id from public.vendors
      where pg_temp.seed_norm(name) = pg_temp.seed_norm('비트포비아 던전스텔라')
      order by (id = '9cec1c7d-9816-56f5-af9f-cc0367e23dd1'::uuid) desc, created_at limit 1) vv
where not exists (select 1 from public.rooms r where r.vendor_id = vv.id
                  and pg_temp.seed_norm(r.theme_name) = pg_temp.seed_norm('데스티니 앤드 타로'));
insert into public.rooms (id, vendor_id, theme_name, created_by)
select '03add2f8-8b0a-5818-b04a-3e69c9955235'::uuid, vv.id, '響 : 향', 'f8875a0a-3911-431b-a8bf-6b92077be264'::uuid
from (select id from public.vendors
      where pg_temp.seed_norm(name) = pg_temp.seed_norm('비트포비아 던전스텔라')
      order by (id = '9cec1c7d-9816-56f5-af9f-cc0367e23dd1'::uuid) desc, created_at limit 1) vv
where not exists (select 1 from public.rooms r where r.vendor_id = vv.id
                  and pg_temp.seed_norm(r.theme_name) = pg_temp.seed_norm('響 : 향'));
insert into public.rooms (id, vendor_id, theme_name, created_by)
select 'df23d2fd-719c-5c78-9251-996d9885840b'::uuid, vv.id, 'TIENTANG CITY', 'f8875a0a-3911-431b-a8bf-6b92077be264'::uuid
from (select id from public.vendors
      where pg_temp.seed_norm(name) = pg_temp.seed_norm('비트포비아 던전스텔라')
      order by (id = '9cec1c7d-9816-56f5-af9f-cc0367e23dd1'::uuid) desc, created_at limit 1) vv
where not exists (select 1 from public.rooms r where r.vendor_id = vv.id
                  and pg_temp.seed_norm(r.theme_name) = pg_temp.seed_norm('TIENTANG CITY'));

-- 넥스트에디션 건대1호점 (건대)
insert into public.vendors (id, name, region, created_by)
select '482a0f9a-8fed-5e2b-89a2-19e71dbe9a4d'::uuid, '넥스트에디션 건대1호점', '건대', 'f8875a0a-3911-431b-a8bf-6b92077be264'::uuid
where not exists (select 1 from public.vendors where pg_temp.seed_norm(name) = pg_temp.seed_norm('넥스트에디션 건대1호점'));
insert into public.rooms (id, vendor_id, theme_name, created_by)
select '427b9ed1-b6c0-5e06-9ba8-a76d61b7f4bd'::uuid, vv.id, 'B아파트 13동 1313호', 'f8875a0a-3911-431b-a8bf-6b92077be264'::uuid
from (select id from public.vendors
      where pg_temp.seed_norm(name) = pg_temp.seed_norm('넥스트에디션 건대1호점')
      order by (id = '482a0f9a-8fed-5e2b-89a2-19e71dbe9a4d'::uuid) desc, created_at limit 1) vv
where not exists (select 1 from public.rooms r where r.vendor_id = vv.id
                  and pg_temp.seed_norm(r.theme_name) = pg_temp.seed_norm('B아파트 13동 1313호'));
insert into public.rooms (id, vendor_id, theme_name, created_by)
select '1c4c9dea-b0f8-5a66-9b08-96f7bbe3bd22'::uuid, vv.id, '이불 밖은 위험해', 'f8875a0a-3911-431b-a8bf-6b92077be264'::uuid
from (select id from public.vendors
      where pg_temp.seed_norm(name) = pg_temp.seed_norm('넥스트에디션 건대1호점')
      order by (id = '482a0f9a-8fed-5e2b-89a2-19e71dbe9a4d'::uuid) desc, created_at limit 1) vv
where not exists (select 1 from public.rooms r where r.vendor_id = vv.id
                  and pg_temp.seed_norm(r.theme_name) = pg_temp.seed_norm('이불 밖은 위험해'));
insert into public.rooms (id, vendor_id, theme_name, created_by)
select 'ea199f34-d94b-5428-919c-567dd67639c1'::uuid, vv.id, '썸', 'f8875a0a-3911-431b-a8bf-6b92077be264'::uuid
from (select id from public.vendors
      where pg_temp.seed_norm(name) = pg_temp.seed_norm('넥스트에디션 건대1호점')
      order by (id = '482a0f9a-8fed-5e2b-89a2-19e71dbe9a4d'::uuid) desc, created_at limit 1) vv
where not exists (select 1 from public.rooms r where r.vendor_id = vv.id
                  and pg_temp.seed_norm(r.theme_name) = pg_temp.seed_norm('썸'));
insert into public.rooms (id, vendor_id, theme_name, created_by)
select '5d28471a-f44d-570a-b38d-7aa377c14d26'::uuid, vv.id, 'MONSTER:10800', 'f8875a0a-3911-431b-a8bf-6b92077be264'::uuid
from (select id from public.vendors
      where pg_temp.seed_norm(name) = pg_temp.seed_norm('넥스트에디션 건대1호점')
      order by (id = '482a0f9a-8fed-5e2b-89a2-19e71dbe9a4d'::uuid) desc, created_at limit 1) vv
where not exists (select 1 from public.rooms r where r.vendor_id = vv.id
                  and pg_temp.seed_norm(r.theme_name) = pg_temp.seed_norm('MONSTER:10800'));
insert into public.rooms (id, vendor_id, theme_name, created_by)
select '935284b9-cba5-5d11-a713-d5136542f849'::uuid, vv.id, '다시봄', 'f8875a0a-3911-431b-a8bf-6b92077be264'::uuid
from (select id from public.vendors
      where pg_temp.seed_norm(name) = pg_temp.seed_norm('넥스트에디션 건대1호점')
      order by (id = '482a0f9a-8fed-5e2b-89a2-19e71dbe9a4d'::uuid) desc, created_at limit 1) vv
where not exists (select 1 from public.rooms r where r.vendor_id = vv.id
                  and pg_temp.seed_norm(r.theme_name) = pg_temp.seed_norm('다시봄'));

-- 넥스트에디션 건대2호점 (건대)
insert into public.vendors (id, name, region, created_by)
select 'b764fa2a-94a3-54ff-af98-b4741fd5597d'::uuid, '넥스트에디션 건대2호점', '건대', 'f8875a0a-3911-431b-a8bf-6b92077be264'::uuid
where not exists (select 1 from public.vendors where pg_temp.seed_norm(name) = pg_temp.seed_norm('넥스트에디션 건대2호점'));
insert into public.rooms (id, vendor_id, theme_name, created_by)
select '2f2262b4-dc8e-596c-945b-6747b8ad1d9c'::uuid, vv.id, '생존자', 'f8875a0a-3911-431b-a8bf-6b92077be264'::uuid
from (select id from public.vendors
      where pg_temp.seed_norm(name) = pg_temp.seed_norm('넥스트에디션 건대2호점')
      order by (id = 'b764fa2a-94a3-54ff-af98-b4741fd5597d'::uuid) desc, created_at limit 1) vv
where not exists (select 1 from public.rooms r where r.vendor_id = vv.id
                  and pg_temp.seed_norm(r.theme_name) = pg_temp.seed_norm('생존자'));
insert into public.rooms (id, vendor_id, theme_name, created_by)
select 'c27dd761-9ae8-50c7-872d-997fdb4f5206'::uuid, vv.id, '동화나라 수비대', 'f8875a0a-3911-431b-a8bf-6b92077be264'::uuid
from (select id from public.vendors
      where pg_temp.seed_norm(name) = pg_temp.seed_norm('넥스트에디션 건대2호점')
      order by (id = 'b764fa2a-94a3-54ff-af98-b4741fd5597d'::uuid) desc, created_at limit 1) vv
where not exists (select 1 from public.rooms r where r.vendor_id = vv.id
                  and pg_temp.seed_norm(r.theme_name) = pg_temp.seed_norm('동화나라 수비대'));
insert into public.rooms (id, vendor_id, theme_name, created_by)
select 'e30eac22-929c-5509-adf0-ce1afe8fd7eb'::uuid, vv.id, '빛을 구해줘', 'f8875a0a-3911-431b-a8bf-6b92077be264'::uuid
from (select id from public.vendors
      where pg_temp.seed_norm(name) = pg_temp.seed_norm('넥스트에디션 건대2호점')
      order by (id = 'b764fa2a-94a3-54ff-af98-b4741fd5597d'::uuid) desc, created_at limit 1) vv
where not exists (select 1 from public.rooms r where r.vendor_id = vv.id
                  and pg_temp.seed_norm(r.theme_name) = pg_temp.seed_norm('빛을 구해줘'));
insert into public.rooms (id, vendor_id, theme_name, created_by)
select '274bdddb-46ed-50cd-98ed-3843482f4b7b'::uuid, vv.id, 'Make-up', 'f8875a0a-3911-431b-a8bf-6b92077be264'::uuid
from (select id from public.vendors
      where pg_temp.seed_norm(name) = pg_temp.seed_norm('넥스트에디션 건대2호점')
      order by (id = 'b764fa2a-94a3-54ff-af98-b4741fd5597d'::uuid) desc, created_at limit 1) vv
where not exists (select 1 from public.rooms r where r.vendor_id = vv.id
                  and pg_temp.seed_norm(r.theme_name) = pg_temp.seed_norm('Make-up'));
insert into public.rooms (id, vendor_id, theme_name, created_by)
select '5f3b49a1-4a7b-5a9f-8354-cdf772634798'::uuid, vv.id, '커튼콜', 'f8875a0a-3911-431b-a8bf-6b92077be264'::uuid
from (select id from public.vendors
      where pg_temp.seed_norm(name) = pg_temp.seed_norm('넥스트에디션 건대2호점')
      order by (id = 'b764fa2a-94a3-54ff-af98-b4741fd5597d'::uuid) desc, created_at limit 1) vv
where not exists (select 1 from public.rooms r where r.vendor_id = vv.id
                  and pg_temp.seed_norm(r.theme_name) = pg_temp.seed_norm('커튼콜'));
insert into public.rooms (id, vendor_id, theme_name, created_by)
select '818cb098-15a8-52a9-9fdb-59843796ac17'::uuid, vv.id, '방탈출 아카데미', 'f8875a0a-3911-431b-a8bf-6b92077be264'::uuid
from (select id from public.vendors
      where pg_temp.seed_norm(name) = pg_temp.seed_norm('넥스트에디션 건대2호점')
      order by (id = 'b764fa2a-94a3-54ff-af98-b4741fd5597d'::uuid) desc, created_at limit 1) vv
where not exists (select 1 from public.rooms r where r.vendor_id = vv.id
                  and pg_temp.seed_norm(r.theme_name) = pg_temp.seed_norm('방탈출 아카데미'));
insert into public.rooms (id, vendor_id, theme_name, created_by)
select 'b3c3a64f-b2fb-5fb2-9015-0c699ac42dee'::uuid, vv.id, '어제, 그리고 오늘', 'f8875a0a-3911-431b-a8bf-6b92077be264'::uuid
from (select id from public.vendors
      where pg_temp.seed_norm(name) = pg_temp.seed_norm('넥스트에디션 건대2호점')
      order by (id = 'b764fa2a-94a3-54ff-af98-b4741fd5597d'::uuid) desc, created_at limit 1) vv
where not exists (select 1 from public.rooms r where r.vendor_id = vv.id
                  and pg_temp.seed_norm(r.theme_name) = pg_temp.seed_norm('어제, 그리고 오늘'));

-- 넥스트에디션 건대 보네르관 (건대)
insert into public.vendors (id, name, region, created_by)
select 'f8caa2e5-18f3-5eb2-a520-07bdefe5019f'::uuid, '넥스트에디션 건대 보네르관', '건대', 'f8875a0a-3911-431b-a8bf-6b92077be264'::uuid
where not exists (select 1 from public.vendors where pg_temp.seed_norm(name) = pg_temp.seed_norm('넥스트에디션 건대 보네르관'));
insert into public.rooms (id, vendor_id, theme_name, created_by)
select '476043f3-3a53-59a0-a00e-3e3907da27e9'::uuid, vv.id, '세렌디피티(SERENDIPITY)', 'f8875a0a-3911-431b-a8bf-6b92077be264'::uuid
from (select id from public.vendors
      where pg_temp.seed_norm(name) = pg_temp.seed_norm('넥스트에디션 건대 보네르관')
      order by (id = 'f8caa2e5-18f3-5eb2-a520-07bdefe5019f'::uuid) desc, created_at limit 1) vv
where not exists (select 1 from public.rooms r where r.vendor_id = vv.id
                  and pg_temp.seed_norm(r.theme_name) = pg_temp.seed_norm('세렌디피티(SERENDIPITY)'));

-- 넥스트에디션 신림점 (신림)
insert into public.vendors (id, name, region, created_by)
select '93fad2e1-4bfc-5aba-b310-69d3708ebe7a'::uuid, '넥스트에디션 신림점', '신림', 'f8875a0a-3911-431b-a8bf-6b92077be264'::uuid
where not exists (select 1 from public.vendors where pg_temp.seed_norm(name) = pg_temp.seed_norm('넥스트에디션 신림점'));
insert into public.rooms (id, vendor_id, theme_name, created_by)
select 'c5f4545e-c846-51ac-9227-0b468942368e'::uuid, vv.id, '극', 'f8875a0a-3911-431b-a8bf-6b92077be264'::uuid
from (select id from public.vendors
      where pg_temp.seed_norm(name) = pg_temp.seed_norm('넥스트에디션 신림점')
      order by (id = '93fad2e1-4bfc-5aba-b310-69d3708ebe7a'::uuid) desc, created_at limit 1) vv
where not exists (select 1 from public.rooms r where r.vendor_id = vv.id
                  and pg_temp.seed_norm(r.theme_name) = pg_temp.seed_norm('극'));
insert into public.rooms (id, vendor_id, theme_name, created_by)
select '71650b40-1bf4-5b49-9a93-fdaf6479922f'::uuid, vv.id, '옛날옛날에', 'f8875a0a-3911-431b-a8bf-6b92077be264'::uuid
from (select id from public.vendors
      where pg_temp.seed_norm(name) = pg_temp.seed_norm('넥스트에디션 신림점')
      order by (id = '93fad2e1-4bfc-5aba-b310-69d3708ebe7a'::uuid) desc, created_at limit 1) vv
where not exists (select 1 from public.rooms r where r.vendor_id = vv.id
                  and pg_temp.seed_norm(r.theme_name) = pg_temp.seed_norm('옛날옛날에'));
insert into public.rooms (id, vendor_id, theme_name, created_by)
select 'f9db25ea-18ae-5d2f-a7d7-1be5a6611e4a'::uuid, vv.id, 'LOVER', 'f8875a0a-3911-431b-a8bf-6b92077be264'::uuid
from (select id from public.vendors
      where pg_temp.seed_norm(name) = pg_temp.seed_norm('넥스트에디션 신림점')
      order by (id = '93fad2e1-4bfc-5aba-b310-69d3708ebe7a'::uuid) desc, created_at limit 1) vv
where not exists (select 1 from public.rooms r where r.vendor_id = vv.id
                  and pg_temp.seed_norm(r.theme_name) = pg_temp.seed_norm('LOVER'));
insert into public.rooms (id, vendor_id, theme_name, created_by)
select '028109f4-a65c-5438-8e3d-e7d1d1235f39'::uuid, vv.id, '씨프?? XX!!', 'f8875a0a-3911-431b-a8bf-6b92077be264'::uuid
from (select id from public.vendors
      where pg_temp.seed_norm(name) = pg_temp.seed_norm('넥스트에디션 신림점')
      order by (id = '93fad2e1-4bfc-5aba-b310-69d3708ebe7a'::uuid) desc, created_at limit 1) vv
where not exists (select 1 from public.rooms r where r.vendor_id = vv.id
                  and pg_temp.seed_norm(r.theme_name) = pg_temp.seed_norm('씨프?? XX!!'));
insert into public.rooms (id, vendor_id, theme_name, created_by)
select '9999fad6-7481-5043-b061-0821f97039d7'::uuid, vv.id, 'Tester', 'f8875a0a-3911-431b-a8bf-6b92077be264'::uuid
from (select id from public.vendors
      where pg_temp.seed_norm(name) = pg_temp.seed_norm('넥스트에디션 신림점')
      order by (id = '93fad2e1-4bfc-5aba-b310-69d3708ebe7a'::uuid) desc, created_at limit 1) vv
where not exists (select 1 from public.rooms r where r.vendor_id = vv.id
                  and pg_temp.seed_norm(r.theme_name) = pg_temp.seed_norm('Tester'));

-- 넥스트에디션 잠실점 (잠실)
insert into public.vendors (id, name, region, created_by)
select '8695691a-356d-5d0c-92b0-81984ce1e95b'::uuid, '넥스트에디션 잠실점', '잠실', 'f8875a0a-3911-431b-a8bf-6b92077be264'::uuid
where not exists (select 1 from public.vendors where pg_temp.seed_norm(name) = pg_temp.seed_norm('넥스트에디션 잠실점'));
insert into public.rooms (id, vendor_id, theme_name, created_by)
select '9db51c07-7756-550c-b846-de7e9dad3782'::uuid, vv.id, '카페라떼', 'f8875a0a-3911-431b-a8bf-6b92077be264'::uuid
from (select id from public.vendors
      where pg_temp.seed_norm(name) = pg_temp.seed_norm('넥스트에디션 잠실점')
      order by (id = '8695691a-356d-5d0c-92b0-81984ce1e95b'::uuid) desc, created_at limit 1) vv
where not exists (select 1 from public.rooms r where r.vendor_id = vv.id
                  and pg_temp.seed_norm(r.theme_name) = pg_temp.seed_norm('카페라떼'));
insert into public.rooms (id, vendor_id, theme_name, created_by)
select 'b87ed454-b7b3-592c-8753-00f087b36afe'::uuid, vv.id, '작은 악마들', 'f8875a0a-3911-431b-a8bf-6b92077be264'::uuid
from (select id from public.vendors
      where pg_temp.seed_norm(name) = pg_temp.seed_norm('넥스트에디션 잠실점')
      order by (id = '8695691a-356d-5d0c-92b0-81984ce1e95b'::uuid) desc, created_at limit 1) vv
where not exists (select 1 from public.rooms r where r.vendor_id = vv.id
                  and pg_temp.seed_norm(r.theme_name) = pg_temp.seed_norm('작은 악마들'));
insert into public.rooms (id, vendor_id, theme_name, created_by)
select 'c34aae97-2176-58c1-abbf-7ab0b461dfa4'::uuid, vv.id, '락 페스티벌', 'f8875a0a-3911-431b-a8bf-6b92077be264'::uuid
from (select id from public.vendors
      where pg_temp.seed_norm(name) = pg_temp.seed_norm('넥스트에디션 잠실점')
      order by (id = '8695691a-356d-5d0c-92b0-81984ce1e95b'::uuid) desc, created_at limit 1) vv
where not exists (select 1 from public.rooms r where r.vendor_id = vv.id
                  and pg_temp.seed_norm(r.theme_name) = pg_temp.seed_norm('락 페스티벌'));
insert into public.rooms (id, vendor_id, theme_name, created_by)
select 'd768d29b-dad7-5be9-9ec7-6a5121c91c28'::uuid, vv.id, '데.코.연 (데이트 코스 연구회)', 'f8875a0a-3911-431b-a8bf-6b92077be264'::uuid
from (select id from public.vendors
      where pg_temp.seed_norm(name) = pg_temp.seed_norm('넥스트에디션 잠실점')
      order by (id = '8695691a-356d-5d0c-92b0-81984ce1e95b'::uuid) desc, created_at limit 1) vv
where not exists (select 1 from public.rooms r where r.vendor_id = vv.id
                  and pg_temp.seed_norm(r.theme_name) = pg_temp.seed_norm('데.코.연 (데이트 코스 연구회)'));

-- 제로월드 강남점 (강남)
insert into public.vendors (id, name, region, created_by)
select 'ddbe7d17-ce38-5ce2-92a0-0feca05a5f0c'::uuid, '제로월드 강남점', '강남', 'f8875a0a-3911-431b-a8bf-6b92077be264'::uuid
where not exists (select 1 from public.vendors where pg_temp.seed_norm(name) = pg_temp.seed_norm('제로월드 강남점'));
insert into public.rooms (id, vendor_id, theme_name, created_by)
select 'bfbab8a2-9bc3-5a6e-b591-8c9549c47c76'::uuid, vv.id, '아이엠', 'f8875a0a-3911-431b-a8bf-6b92077be264'::uuid
from (select id from public.vendors
      where pg_temp.seed_norm(name) = pg_temp.seed_norm('제로월드 강남점')
      order by (id = 'ddbe7d17-ce38-5ce2-92a0-0feca05a5f0c'::uuid) desc, created_at limit 1) vv
where not exists (select 1 from public.rooms r where r.vendor_id = vv.id
                  and pg_temp.seed_norm(r.theme_name) = pg_temp.seed_norm('아이엠'));
insert into public.rooms (id, vendor_id, theme_name, created_by)
select '845add0d-abf5-5bd7-98d2-c44f525a6d7b'::uuid, vv.id, '어느겨울밤2', 'f8875a0a-3911-431b-a8bf-6b92077be264'::uuid
from (select id from public.vendors
      where pg_temp.seed_norm(name) = pg_temp.seed_norm('제로월드 강남점')
      order by (id = 'ddbe7d17-ce38-5ce2-92a0-0feca05a5f0c'::uuid) desc, created_at limit 1) vv
where not exists (select 1 from public.rooms r where r.vendor_id = vv.id
                  and pg_temp.seed_norm(r.theme_name) = pg_temp.seed_norm('어느겨울밤2'));
insert into public.rooms (id, vendor_id, theme_name, created_by)
select '1307acb9-50f5-5165-bb22-d6882a967724'::uuid, vv.id, '콜러', 'f8875a0a-3911-431b-a8bf-6b92077be264'::uuid
from (select id from public.vendors
      where pg_temp.seed_norm(name) = pg_temp.seed_norm('제로월드 강남점')
      order by (id = 'ddbe7d17-ce38-5ce2-92a0-0feca05a5f0c'::uuid) desc, created_at limit 1) vv
where not exists (select 1 from public.rooms r where r.vendor_id = vv.id
                  and pg_temp.seed_norm(r.theme_name) = pg_temp.seed_norm('콜러'));
insert into public.rooms (id, vendor_id, theme_name, created_by)
select 'be31e0c3-b743-5475-afb5-c5b706299fe0'::uuid, vv.id, '나비효과', 'f8875a0a-3911-431b-a8bf-6b92077be264'::uuid
from (select id from public.vendors
      where pg_temp.seed_norm(name) = pg_temp.seed_norm('제로월드 강남점')
      order by (id = 'ddbe7d17-ce38-5ce2-92a0-0feca05a5f0c'::uuid) desc, created_at limit 1) vv
where not exists (select 1 from public.rooms r where r.vendor_id = vv.id
                  and pg_temp.seed_norm(r.theme_name) = pg_temp.seed_norm('나비효과'));
insert into public.rooms (id, vendor_id, theme_name, created_by)
select 'e4a391f5-3e25-510f-982f-51eb2c4bc113'::uuid, vv.id, '링', 'f8875a0a-3911-431b-a8bf-6b92077be264'::uuid
from (select id from public.vendors
      where pg_temp.seed_norm(name) = pg_temp.seed_norm('제로월드 강남점')
      order by (id = 'ddbe7d17-ce38-5ce2-92a0-0feca05a5f0c'::uuid) desc, created_at limit 1) vv
where not exists (select 1 from public.rooms r where r.vendor_id = vv.id
                  and pg_temp.seed_norm(r.theme_name) = pg_temp.seed_norm('링'));
insert into public.rooms (id, vendor_id, theme_name, created_by)
select '43454acf-435c-5d86-8e5a-54c811c9f18c'::uuid, vv.id, '제로호텔L', 'f8875a0a-3911-431b-a8bf-6b92077be264'::uuid
from (select id from public.vendors
      where pg_temp.seed_norm(name) = pg_temp.seed_norm('제로월드 강남점')
      order by (id = 'ddbe7d17-ce38-5ce2-92a0-0feca05a5f0c'::uuid) desc, created_at limit 1) vv
where not exists (select 1 from public.rooms r where r.vendor_id = vv.id
                  and pg_temp.seed_norm(r.theme_name) = pg_temp.seed_norm('제로호텔L'));
insert into public.rooms (id, vendor_id, theme_name, created_by)
select 'c0e6980b-1717-59a2-9c85-87ce71d953c4'::uuid, vv.id, 'DONE', 'f8875a0a-3911-431b-a8bf-6b92077be264'::uuid
from (select id from public.vendors
      where pg_temp.seed_norm(name) = pg_temp.seed_norm('제로월드 강남점')
      order by (id = 'ddbe7d17-ce38-5ce2-92a0-0feca05a5f0c'::uuid) desc, created_at limit 1) vv
where not exists (select 1 from public.rooms r where r.vendor_id = vv.id
                  and pg_temp.seed_norm(r.theme_name) = pg_temp.seed_norm('DONE'));
insert into public.rooms (id, vendor_id, theme_name, created_by)
select '72d36713-c23a-503a-ac98-e6cfc1bd3dcb'::uuid, vv.id, '포레스트 (FORREST)', 'f8875a0a-3911-431b-a8bf-6b92077be264'::uuid
from (select id from public.vendors
      where pg_temp.seed_norm(name) = pg_temp.seed_norm('제로월드 강남점')
      order by (id = 'ddbe7d17-ce38-5ce2-92a0-0feca05a5f0c'::uuid) desc, created_at limit 1) vv
where not exists (select 1 from public.rooms r where r.vendor_id = vv.id
                  and pg_temp.seed_norm(r.theme_name) = pg_temp.seed_norm('포레스트 (FORREST)'));
insert into public.rooms (id, vendor_id, theme_name, created_by)
select '60892bcf-57d2-58ae-973a-615579984dfa'::uuid, vv.id, '헐!', 'f8875a0a-3911-431b-a8bf-6b92077be264'::uuid
from (select id from public.vendors
      where pg_temp.seed_norm(name) = pg_temp.seed_norm('제로월드 강남점')
      order by (id = 'ddbe7d17-ce38-5ce2-92a0-0feca05a5f0c'::uuid) desc, created_at limit 1) vv
where not exists (select 1 from public.rooms r where r.vendor_id = vv.id
                  and pg_temp.seed_norm(r.theme_name) = pg_temp.seed_norm('헐!'));
insert into public.rooms (id, vendor_id, theme_name, created_by)
select '4407c3ba-e55f-5b71-9943-9ba7d103fe8a'::uuid, vv.id, '제로', 'f8875a0a-3911-431b-a8bf-6b92077be264'::uuid
from (select id from public.vendors
      where pg_temp.seed_norm(name) = pg_temp.seed_norm('제로월드 강남점')
      order by (id = 'ddbe7d17-ce38-5ce2-92a0-0feca05a5f0c'::uuid) desc, created_at limit 1) vv
where not exists (select 1 from public.rooms r where r.vendor_id = vv.id
                  and pg_temp.seed_norm(r.theme_name) = pg_temp.seed_norm('제로'));

-- 제로월드 홍대점 (홍대)
insert into public.vendors (id, name, region, created_by)
select '669a59d0-bf6d-56a8-8c15-f57c52153938'::uuid, '제로월드 홍대점', '홍대', 'f8875a0a-3911-431b-a8bf-6b92077be264'::uuid
where not exists (select 1 from public.vendors where pg_temp.seed_norm(name) = pg_temp.seed_norm('제로월드 홍대점'));
insert into public.rooms (id, vendor_id, theme_name, created_by)
select '51f4b596-cfe8-5876-9c35-316e4729c938'::uuid, vv.id, '사랑...하는...감?', 'f8875a0a-3911-431b-a8bf-6b92077be264'::uuid
from (select id from public.vendors
      where pg_temp.seed_norm(name) = pg_temp.seed_norm('제로월드 홍대점')
      order by (id = '669a59d0-bf6d-56a8-8c15-f57c52153938'::uuid) desc, created_at limit 1) vv
where not exists (select 1 from public.rooms r where r.vendor_id = vv.id
                  and pg_temp.seed_norm(r.theme_name) = pg_temp.seed_norm('사랑...하는...감?'));
insert into public.rooms (id, vendor_id, theme_name, created_by)
select 'bcca7452-74d3-5a35-8887-fecb586aa02f'::uuid, vv.id, '깜방탈출', 'f8875a0a-3911-431b-a8bf-6b92077be264'::uuid
from (select id from public.vendors
      where pg_temp.seed_norm(name) = pg_temp.seed_norm('제로월드 홍대점')
      order by (id = '669a59d0-bf6d-56a8-8c15-f57c52153938'::uuid) desc, created_at limit 1) vv
where not exists (select 1 from public.rooms r where r.vendor_id = vv.id
                  and pg_temp.seed_norm(r.theme_name) = pg_temp.seed_norm('깜방탈출'));
insert into public.rooms (id, vendor_id, theme_name, created_by)
select '086e0725-7f43-5383-b04c-0d30b89d786d'::uuid, vv.id, 'ALIVE', 'f8875a0a-3911-431b-a8bf-6b92077be264'::uuid
from (select id from public.vendors
      where pg_temp.seed_norm(name) = pg_temp.seed_norm('제로월드 홍대점')
      order by (id = '669a59d0-bf6d-56a8-8c15-f57c52153938'::uuid) desc, created_at limit 1) vv
where not exists (select 1 from public.rooms r where r.vendor_id = vv.id
                  and pg_temp.seed_norm(r.theme_name) = pg_temp.seed_norm('ALIVE'));
insert into public.rooms (id, vendor_id, theme_name, created_by)
select '144cadcb-ea57-5011-8a50-7b468d839568'::uuid, vv.id, 'NOX', 'f8875a0a-3911-431b-a8bf-6b92077be264'::uuid
from (select id from public.vendors
      where pg_temp.seed_norm(name) = pg_temp.seed_norm('제로월드 홍대점')
      order by (id = '669a59d0-bf6d-56a8-8c15-f57c52153938'::uuid) desc, created_at limit 1) vv
where not exists (select 1 from public.rooms r where r.vendor_id = vv.id
                  and pg_temp.seed_norm(r.theme_name) = pg_temp.seed_norm('NOX'));
insert into public.rooms (id, vendor_id, theme_name, created_by)
select '2376f3a3-a500-5921-b19c-5b249c0bef76'::uuid, vv.id, '층간소음', 'f8875a0a-3911-431b-a8bf-6b92077be264'::uuid
from (select id from public.vendors
      where pg_temp.seed_norm(name) = pg_temp.seed_norm('제로월드 홍대점')
      order by (id = '669a59d0-bf6d-56a8-8c15-f57c52153938'::uuid) desc, created_at limit 1) vv
where not exists (select 1 from public.rooms r where r.vendor_id = vv.id
                  and pg_temp.seed_norm(r.theme_name) = pg_temp.seed_norm('층간소음'));

-- 제로월드 다이브 건대점 (건대)
insert into public.vendors (id, name, region, created_by)
select '3bdd4c02-c61f-54a5-bfd7-8e3524a67e09'::uuid, '제로월드 다이브 건대점', '건대', 'f8875a0a-3911-431b-a8bf-6b92077be264'::uuid
where not exists (select 1 from public.vendors where pg_temp.seed_norm(name) = pg_temp.seed_norm('제로월드 다이브 건대점'));
insert into public.rooms (id, vendor_id, theme_name, created_by)
select '1a48ab3f-ba93-5ab7-a1c4-449a1115afc2'::uuid, vv.id, '인터뷰 (INTERVIEW)', 'f8875a0a-3911-431b-a8bf-6b92077be264'::uuid
from (select id from public.vendors
      where pg_temp.seed_norm(name) = pg_temp.seed_norm('제로월드 다이브 건대점')
      order by (id = '3bdd4c02-c61f-54a5-bfd7-8e3524a67e09'::uuid) desc, created_at limit 1) vv
where not exists (select 1 from public.rooms r where r.vendor_id = vv.id
                  and pg_temp.seed_norm(r.theme_name) = pg_temp.seed_norm('인터뷰 (INTERVIEW)'));
insert into public.rooms (id, vendor_id, theme_name, created_by)
select 'e3a4f393-ae3e-598d-9264-6f2d3125334b'::uuid, vv.id, '오르골 (ORGEL)', 'f8875a0a-3911-431b-a8bf-6b92077be264'::uuid
from (select id from public.vendors
      where pg_temp.seed_norm(name) = pg_temp.seed_norm('제로월드 다이브 건대점')
      order by (id = '3bdd4c02-c61f-54a5-bfd7-8e3524a67e09'::uuid) desc, created_at limit 1) vv
where not exists (select 1 from public.rooms r where r.vendor_id = vv.id
                  and pg_temp.seed_norm(r.theme_name) = pg_temp.seed_norm('오르골 (ORGEL)'));
insert into public.rooms (id, vendor_id, theme_name, created_by)
select 'a615bd59-d7af-50e0-b284-de9c115c7839'::uuid, vv.id, '타쿠의 심야괴담', 'f8875a0a-3911-431b-a8bf-6b92077be264'::uuid
from (select id from public.vendors
      where pg_temp.seed_norm(name) = pg_temp.seed_norm('제로월드 다이브 건대점')
      order by (id = '3bdd4c02-c61f-54a5-bfd7-8e3524a67e09'::uuid) desc, created_at limit 1) vv
where not exists (select 1 from public.rooms r where r.vendor_id = vv.id
                  and pg_temp.seed_norm(r.theme_name) = pg_temp.seed_norm('타쿠의 심야괴담'));

-- 룸즈에이 강남점 (강남)
insert into public.vendors (id, name, region, created_by)
select '63ce236b-7300-5b05-a52e-be8c91c5dbd1'::uuid, '룸즈에이 강남점', '강남', 'f8875a0a-3911-431b-a8bf-6b92077be264'::uuid
where not exists (select 1 from public.vendors where pg_temp.seed_norm(name) = pg_temp.seed_norm('룸즈에이 강남점'));
insert into public.rooms (id, vendor_id, theme_name, created_by)
select '3cf7820b-0706-58a0-9c87-fde803f2d3a9'::uuid, vv.id, '메가 게임 (MEGA GAME)', 'f8875a0a-3911-431b-a8bf-6b92077be264'::uuid
from (select id from public.vendors
      where pg_temp.seed_norm(name) = pg_temp.seed_norm('룸즈에이 강남점')
      order by (id = '63ce236b-7300-5b05-a52e-be8c91c5dbd1'::uuid) desc, created_at limit 1) vv
where not exists (select 1 from public.rooms r where r.vendor_id = vv.id
                  and pg_temp.seed_norm(r.theme_name) = pg_temp.seed_norm('메가 게임 (MEGA GAME)'));
insert into public.rooms (id, vendor_id, theme_name, created_by)
select '35ebd9f3-c4e8-50d2-ac07-154e14987ae3'::uuid, vv.id, '쎄비지 (SAVAGE)', 'f8875a0a-3911-431b-a8bf-6b92077be264'::uuid
from (select id from public.vendors
      where pg_temp.seed_norm(name) = pg_temp.seed_norm('룸즈에이 강남점')
      order by (id = '63ce236b-7300-5b05-a52e-be8c91c5dbd1'::uuid) desc, created_at limit 1) vv
where not exists (select 1 from public.rooms r where r.vendor_id = vv.id
                  and pg_temp.seed_norm(r.theme_name) = pg_temp.seed_norm('쎄비지 (SAVAGE)'));
insert into public.rooms (id, vendor_id, theme_name, created_by)
select '1d97e3d6-68a5-5d89-9e93-1ae5245a02fd'::uuid, vv.id, '비틀배틀-퍼플 (BEETLE BATTLE)', 'f8875a0a-3911-431b-a8bf-6b92077be264'::uuid
from (select id from public.vendors
      where pg_temp.seed_norm(name) = pg_temp.seed_norm('룸즈에이 강남점')
      order by (id = '63ce236b-7300-5b05-a52e-be8c91c5dbd1'::uuid) desc, created_at limit 1) vv
where not exists (select 1 from public.rooms r where r.vendor_id = vv.id
                  and pg_temp.seed_norm(r.theme_name) = pg_temp.seed_norm('비틀배틀-퍼플 (BEETLE BATTLE)'));
insert into public.rooms (id, vendor_id, theme_name, created_by)
select '1f850a91-3532-5de7-b6d2-8dadce7916a9'::uuid, vv.id, 'GALAXY HYPRESS (갤럭시 하이프리스)', 'f8875a0a-3911-431b-a8bf-6b92077be264'::uuid
from (select id from public.vendors
      where pg_temp.seed_norm(name) = pg_temp.seed_norm('룸즈에이 강남점')
      order by (id = '63ce236b-7300-5b05-a52e-be8c91c5dbd1'::uuid) desc, created_at limit 1) vv
where not exists (select 1 from public.rooms r where r.vendor_id = vv.id
                  and pg_temp.seed_norm(r.theme_name) = pg_temp.seed_norm('GALAXY HYPRESS (갤럭시 하이프리스)'));
insert into public.rooms (id, vendor_id, theme_name, created_by)
select 'e7575a54-6dae-5786-af0d-66ca9f7cb21a'::uuid, vv.id, '33: DOOR RUN (도어런)', 'f8875a0a-3911-431b-a8bf-6b92077be264'::uuid
from (select id from public.vendors
      where pg_temp.seed_norm(name) = pg_temp.seed_norm('룸즈에이 강남점')
      order by (id = '63ce236b-7300-5b05-a52e-be8c91c5dbd1'::uuid) desc, created_at limit 1) vv
where not exists (select 1 from public.rooms r where r.vendor_id = vv.id
                  and pg_temp.seed_norm(r.theme_name) = pg_temp.seed_norm('33: DOOR RUN (도어런)'));

-- 룸즈에이 대학로점 (대학로)
insert into public.vendors (id, name, region, created_by)
select '25f559be-ee72-5f4a-bc51-6074addeb316'::uuid, '룸즈에이 대학로점', '대학로', 'f8875a0a-3911-431b-a8bf-6b92077be264'::uuid
where not exists (select 1 from public.vendors where pg_temp.seed_norm(name) = pg_temp.seed_norm('룸즈에이 대학로점'));
insert into public.rooms (id, vendor_id, theme_name, created_by)
select '44a1bbd0-12b6-5edb-957a-f135f0ede973'::uuid, vv.id, 'Secret Agent', 'f8875a0a-3911-431b-a8bf-6b92077be264'::uuid
from (select id from public.vendors
      where pg_temp.seed_norm(name) = pg_temp.seed_norm('룸즈에이 대학로점')
      order by (id = '25f559be-ee72-5f4a-bc51-6074addeb316'::uuid) desc, created_at limit 1) vv
where not exists (select 1 from public.rooms r where r.vendor_id = vv.id
                  and pg_temp.seed_norm(r.theme_name) = pg_temp.seed_norm('Secret Agent'));
insert into public.rooms (id, vendor_id, theme_name, created_by)
select 'ca4a2cff-0c02-5d44-ad2b-df18d907bfae'::uuid, vv.id, '안개꽃', 'f8875a0a-3911-431b-a8bf-6b92077be264'::uuid
from (select id from public.vendors
      where pg_temp.seed_norm(name) = pg_temp.seed_norm('룸즈에이 대학로점')
      order by (id = '25f559be-ee72-5f4a-bc51-6074addeb316'::uuid) desc, created_at limit 1) vv
where not exists (select 1 from public.rooms r where r.vendor_id = vv.id
                  and pg_temp.seed_norm(r.theme_name) = pg_temp.seed_norm('안개꽃'));
insert into public.rooms (id, vendor_id, theme_name, created_by)
select '42cf719a-1c87-59dd-a674-f00dae41b223'::uuid, vv.id, '낭랑카페', 'f8875a0a-3911-431b-a8bf-6b92077be264'::uuid
from (select id from public.vendors
      where pg_temp.seed_norm(name) = pg_temp.seed_norm('룸즈에이 대학로점')
      order by (id = '25f559be-ee72-5f4a-bc51-6074addeb316'::uuid) desc, created_at limit 1) vv
where not exists (select 1 from public.rooms r where r.vendor_id = vv.id
                  and pg_temp.seed_norm(r.theme_name) = pg_temp.seed_norm('낭랑카페'));
insert into public.rooms (id, vendor_id, theme_name, created_by)
select '3f3cc2a9-20ac-5954-85b9-e6838f327c3b'::uuid, vv.id, '행방불냥', 'f8875a0a-3911-431b-a8bf-6b92077be264'::uuid
from (select id from public.vendors
      where pg_temp.seed_norm(name) = pg_temp.seed_norm('룸즈에이 대학로점')
      order by (id = '25f559be-ee72-5f4a-bc51-6074addeb316'::uuid) desc, created_at limit 1) vv
where not exists (select 1 from public.rooms r where r.vendor_id = vv.id
                  and pg_temp.seed_norm(r.theme_name) = pg_temp.seed_norm('행방불냥'));
insert into public.rooms (id, vendor_id, theme_name, created_by)
select 'f557b2bb-6ea7-5f3f-8e8e-e83e9f5f482a'::uuid, vv.id, 'Gain Time', 'f8875a0a-3911-431b-a8bf-6b92077be264'::uuid
from (select id from public.vendors
      where pg_temp.seed_norm(name) = pg_temp.seed_norm('룸즈에이 대학로점')
      order by (id = '25f559be-ee72-5f4a-bc51-6074addeb316'::uuid) desc, created_at limit 1) vv
where not exists (select 1 from public.rooms r where r.vendor_id = vv.id
                  and pg_temp.seed_norm(r.theme_name) = pg_temp.seed_norm('Gain Time'));

-- 단편선 강남 (강남)
insert into public.vendors (id, name, region, created_by)
select 'def64d72-e12b-55f8-9440-8ed00866bd25'::uuid, '단편선 강남', '강남', 'f8875a0a-3911-431b-a8bf-6b92077be264'::uuid
where not exists (select 1 from public.vendors where pg_temp.seed_norm(name) = pg_temp.seed_norm('단편선 강남'));
insert into public.rooms (id, vendor_id, theme_name, created_by)
select '4698016d-1988-579d-8efc-d07628c64168'::uuid, vv.id, '그림자 없는 상자', 'f8875a0a-3911-431b-a8bf-6b92077be264'::uuid
from (select id from public.vendors
      where pg_temp.seed_norm(name) = pg_temp.seed_norm('단편선 강남')
      order by (id = 'def64d72-e12b-55f8-9440-8ed00866bd25'::uuid) desc, created_at limit 1) vv
where not exists (select 1 from public.rooms r where r.vendor_id = vv.id
                  and pg_temp.seed_norm(r.theme_name) = pg_temp.seed_norm('그림자 없는 상자'));
insert into public.rooms (id, vendor_id, theme_name, created_by)
select '2fad989e-328e-55f4-99fd-c04a78e53a87'::uuid, vv.id, '사람들은 그것을 행복이라 부르기로 했다', 'f8875a0a-3911-431b-a8bf-6b92077be264'::uuid
from (select id from public.vendors
      where pg_temp.seed_norm(name) = pg_temp.seed_norm('단편선 강남')
      order by (id = 'def64d72-e12b-55f8-9440-8ed00866bd25'::uuid) desc, created_at limit 1) vv
where not exists (select 1 from public.rooms r where r.vendor_id = vv.id
                  and pg_temp.seed_norm(r.theme_name) = pg_temp.seed_norm('사람들은 그것을 행복이라 부르기로 했다'));

-- 단편선 성수 (성수)
insert into public.vendors (id, name, region, created_by)
select '9032114d-52b6-59cf-bb58-d81887d16fb4'::uuid, '단편선 성수', '성수', 'f8875a0a-3911-431b-a8bf-6b92077be264'::uuid
where not exists (select 1 from public.vendors where pg_temp.seed_norm(name) = pg_temp.seed_norm('단편선 성수'));
insert into public.rooms (id, vendor_id, theme_name, created_by)
select 'd9cad55c-89ef-52b4-9a75-ede60b1fa0a9'::uuid, vv.id, '쓰여진 문장 속에 구원이 없다면', 'f8875a0a-3911-431b-a8bf-6b92077be264'::uuid
from (select id from public.vendors
      where pg_temp.seed_norm(name) = pg_temp.seed_norm('단편선 성수')
      order by (id = '9032114d-52b6-59cf-bb58-d81887d16fb4'::uuid) desc, created_at limit 1) vv
where not exists (select 1 from public.rooms r where r.vendor_id = vv.id
                  and pg_temp.seed_norm(r.theme_name) = pg_temp.seed_norm('쓰여진 문장 속에 구원이 없다면'));
insert into public.rooms (id, vendor_id, theme_name, created_by)
select '4a1ac22f-6b3d-5f0e-ab4e-9017eca2aa56'::uuid, vv.id, '존재할 자격', 'f8875a0a-3911-431b-a8bf-6b92077be264'::uuid
from (select id from public.vendors
      where pg_temp.seed_norm(name) = pg_temp.seed_norm('단편선 성수')
      order by (id = '9032114d-52b6-59cf-bb58-d81887d16fb4'::uuid) desc, created_at limit 1) vv
where not exists (select 1 from public.rooms r where r.vendor_id = vv.id
                  and pg_temp.seed_norm(r.theme_name) = pg_temp.seed_norm('존재할 자격'));
insert into public.rooms (id, vendor_id, theme_name, created_by)
select 'b16d0936-1f50-5a0b-b57f-c98d0b4590c6'::uuid, vv.id, '쥐와 파시스트와 마지막 한 장', 'f8875a0a-3911-431b-a8bf-6b92077be264'::uuid
from (select id from public.vendors
      where pg_temp.seed_norm(name) = pg_temp.seed_norm('단편선 성수')
      order by (id = '9032114d-52b6-59cf-bb58-d81887d16fb4'::uuid) desc, created_at limit 1) vv
where not exists (select 1 from public.rooms r where r.vendor_id = vv.id
                  and pg_temp.seed_norm(r.theme_name) = pg_temp.seed_norm('쥐와 파시스트와 마지막 한 장'));
insert into public.rooms (id, vendor_id, theme_name, created_by)
select 'a6779693-3ff8-5fe3-8d10-88d0f0ea31e2'::uuid, vv.id, '뱃사람의 별', 'f8875a0a-3911-431b-a8bf-6b92077be264'::uuid
from (select id from public.vendors
      where pg_temp.seed_norm(name) = pg_temp.seed_norm('단편선 성수')
      order by (id = '9032114d-52b6-59cf-bb58-d81887d16fb4'::uuid) desc, created_at limit 1) vv
where not exists (select 1 from public.rooms r where r.vendor_id = vv.id
                  and pg_temp.seed_norm(r.theme_name) = pg_temp.seed_norm('뱃사람의 별'));

-- 판타스트릭 1호점 (강남)
insert into public.vendors (id, name, region, created_by)
select '43963909-229d-541f-a843-929df95b9976'::uuid, '판타스트릭 1호점', '강남', 'f8875a0a-3911-431b-a8bf-6b92077be264'::uuid
where not exists (select 1 from public.vendors where pg_temp.seed_norm(name) = pg_temp.seed_norm('판타스트릭 1호점'));
insert into public.rooms (id, vendor_id, theme_name, created_by)
select '18276d95-089d-5b5e-89a4-1d46b2244222'::uuid, vv.id, '태초의 신부', 'f8875a0a-3911-431b-a8bf-6b92077be264'::uuid
from (select id from public.vendors
      where pg_temp.seed_norm(name) = pg_temp.seed_norm('판타스트릭 1호점')
      order by (id = '43963909-229d-541f-a843-929df95b9976'::uuid) desc, created_at limit 1) vv
where not exists (select 1 from public.rooms r where r.vendor_id = vv.id
                  and pg_temp.seed_norm(r.theme_name) = pg_temp.seed_norm('태초의 신부'));

-- 판타스트릭 2호점 (강남)
insert into public.vendors (id, name, region, created_by)
select 'ef1dca9d-8702-5a36-941c-5f1df935b673'::uuid, '판타스트릭 2호점', '강남', 'f8875a0a-3911-431b-a8bf-6b92077be264'::uuid
where not exists (select 1 from public.vendors where pg_temp.seed_norm(name) = pg_temp.seed_norm('판타스트릭 2호점'));
insert into public.rooms (id, vendor_id, theme_name, created_by)
select 'af59dfff-44d3-5d02-a4e8-46726b36c7cc'::uuid, vv.id, '사자의 서', 'f8875a0a-3911-431b-a8bf-6b92077be264'::uuid
from (select id from public.vendors
      where pg_temp.seed_norm(name) = pg_temp.seed_norm('판타스트릭 2호점')
      order by (id = 'ef1dca9d-8702-5a36-941c-5f1df935b673'::uuid) desc, created_at limit 1) vv
where not exists (select 1 from public.rooms r where r.vendor_id = vv.id
                  and pg_temp.seed_norm(r.theme_name) = pg_temp.seed_norm('사자의 서'));

-- 판타스트릭 TGC (강남)
insert into public.vendors (id, name, region, created_by)
select 'afc7b735-10f8-503c-b077-f96f0dac97b5'::uuid, '판타스트릭 TGC', '강남', 'f8875a0a-3911-431b-a8bf-6b92077be264'::uuid
where not exists (select 1 from public.vendors where pg_temp.seed_norm(name) = pg_temp.seed_norm('판타스트릭 TGC'));
insert into public.rooms (id, vendor_id, theme_name, created_by)
select 'ffac18d3-919f-5450-8a95-775b41939e65'::uuid, vv.id, '락다운시티', 'f8875a0a-3911-431b-a8bf-6b92077be264'::uuid
from (select id from public.vendors
      where pg_temp.seed_norm(name) = pg_temp.seed_norm('판타스트릭 TGC')
      order by (id = 'afc7b735-10f8-503c-b077-f96f0dac97b5'::uuid) desc, created_at limit 1) vv
where not exists (select 1 from public.rooms r where r.vendor_id = vv.id
                  and pg_temp.seed_norm(r.theme_name) = pg_temp.seed_norm('락다운시티'));
insert into public.rooms (id, vendor_id, theme_name, created_by)
select 'a3623675-ba20-564b-8ba3-e069ed97df4f'::uuid, vv.id, '시간의 영속성', 'f8875a0a-3911-431b-a8bf-6b92077be264'::uuid
from (select id from public.vendors
      where pg_temp.seed_norm(name) = pg_temp.seed_norm('판타스트릭 TGC')
      order by (id = 'afc7b735-10f8-503c-b077-f96f0dac97b5'::uuid) desc, created_at limit 1) vv
where not exists (select 1 from public.rooms r where r.vendor_id = vv.id
                  and pg_temp.seed_norm(r.theme_name) = pg_temp.seed_norm('시간의 영속성'));

commit;
