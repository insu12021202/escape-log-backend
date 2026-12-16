# seed

## seoul_rooms_2026-12.json

서울 주요 방탈출 브랜드 공식 사이트(예약·테마 페이지)에서 2026-12-16 에 모은 지점·테마·포스터 URL.

- 7개 브랜드, 지점 30곳(이 중 기존 지점과 같은 곳은 기존 지점에 붙는다), 테마 104개 (포스터 103개)
- `skipped` 에 수집하지 않은 브랜드·지점과 이유를 적어 두었다.

## 넣는 법

```sh
# 1) 확인만: 포스터를 실제로 받아 보고 넣을 목록을 출력 (DB 키가 있으면 중복 비교도 함)
python scripts/seed_seoul_rooms.py --dry-run

# 2) 등록: 지점·테마 행 + 포스터 업로드 (room-posters/<room_id>/<epoch_ms>.<png|jpg>)
SUPABASE_URL=https://<ref>.supabase.co SUPABASE_SERVICE_ROLE_KEY=... python scripts/seed_seoul_rooms.py

# 3) 검증: 개수, 포스터 경로 형식, 실제 파일 존재, 앱 검색과 같은 방식의 부분일치 검색
python scripts/seed_seoul_rooms.py --verify
```

- 멱등: 지점은 이름, 테마는 (지점, 테마 이름) 으로 비교하고 대소문자·로마 숫자·괄호 안 병기·공백·문장부호·끝의 "점"을 무시한다. 있으면 건너뛴다.
- 새 행 id 는 uuid5 로 고정이라 다시 돌려도 같은 행이다. 기존 행(이 시드가 만들지 않은 행)은 수정·삭제하지 않는다.
- 새 행 `created_by` 는 소유자 계정(`SEED_OWNER_ID`, 기본 f8875a0a-…). service_role 키라 RLS 를 우회하므로 직접 넣는다.
- 키가 없을 때: `sql/007_seed_seoul_rooms.sql` 을 SQL 편집기에서 돌리면 포스터 없이 행만 들어간다.
  나중에 스크립트를 돌리면 그 행들에만 포스터를 채운다.
- webp 포스터는 Pillow 로 png 로 바꿔 올린다.

## Edge Function 으로 포스터 붙이기 (서비스 키 없이 MCP 로 적용할 때)

1. `sql/007_seed_seoul_rooms.sql` 적용 (행만, poster_path = null)
2. `supabase/functions/seed-room-posters` 배포 후 호출. `?offset=&limit=` 로 나눠 돌릴 수 있다.
   매니페스트(room id, 포스터 URL, 저장 경로)는 코드에 들어 있고, 행이 있고 poster_path 가 null 인 것만 처리한다.
   webp 포스터(판타스트릭 4개)는 변환하지 않고 `.webp` 로 저장한다.
3. 다 쓴 뒤 같은 이름으로 410 만 돌려주는 함수를 배포해 무력화한다.

함수 코드는 `python scripts/seed_seoul_rooms.py --edge-out supabase/functions/seed-room-posters/index.ts` 로 다시 만든다
(템플릿: `scripts/seed_room_posters.template.ts`).

## 적용 기록

2026-12-16, 운영 DB (Supabase MCP 로 적용)

- SQL: `sql/007_seed_seoul_rooms.sql` 과 같은 로직을 VALUES 형태로 줄여 실행
  - 지점 15 → 36 (+21). 나머지 9곳은 기존 지점과 같아서 기존 지점에 테마를 붙임
  - 테마 19 → 111 (+92). 기존 테마와 겹친 12개는 건너뜀
- 포스터: `seed-room-posters` 함수가 커밋 e75b00b 의 매니페스트 103개를 처리
  - 성공 90, 건너뜀 12(테마 행 없음 = 위에서 건너뛴 테마), 실패 1
  - 실패: 단편선 성수 / 존재할 자격. 원본이 약 5MB 라 버킷 5MB 제한에 걸림. 포스터 없이 남아 있음
  - 제로월드 강남점 / 제로: 원래 포스터 URL 이 없어 포스터 없음
- `seed-room-posters` 함수는 같은 이름의 410 스텁으로 다시 배포해 무력화함
