// 일회성: 서울 방탈출 시드 테마(sql/007_seed_seoul_rooms.sql)에 포스터를 붙인다.
// 생성: python scripts/seed_seoul_rooms.py --edge-out supabase/functions/seed-room-posters/index.ts
// (이 파일을 직접 고치지 말고 scripts/seed_room_posters.template.ts 를 고친 뒤 다시 생성한다)
//
// 동작
//   - 매니페스트의 각 항목에 대해 rooms 행이 있고 poster_path 가 null 일 때만 처리한다.
//     (행이 없거나 = 기존 테마와 겹쳐 SQL 이 건너뜀, 이미 포스터가 있으면 skipped)
//   - 이미지를 받아 room-posters 버킷의 <room_id>/<epoch_ms>.<ext> 에 upsert 하고 poster_path 를 채운다.
//   - 요청 본문은 받지 않는다. ?offset=&limit= 로 나눠 돌릴 수 있다 (기본 offset=0, limit=전체).
//   - 결과: { total, offset, limit, processed, succeeded, skipped, failed, failures: [...] }
//
// 환경 변수: SUPABASE_URL, SUPABASE_SERVICE_ROLE_KEY (Edge Function 기본값)
// 다 쓴 뒤에는 같은 이름으로 410 만 돌려주는 함수를 다시 배포해 무력화한다.

import { createClient } from 'npm:@supabase/supabase-js@2'

type Item = { room_id: string; theme: string; poster_url: string; path: string }

const BUCKET = 'room-posters'
const MANIFEST: Item[] = [
  {
    "room_id": "d66d6fe0-a9e9-5887-8cea-96094a45ab2f",
    "theme": "키이스케이프 후즈데어 / AYAKO",
    "poster_url": "https://d1kqa23lh2nxjx.cloudfront.net/file/theme_info/%EC%95%84%EC%95%BC%EC%BD%94_size%20down.png",
    "path": "d66d6fe0-a9e9-5887-8cea-96094a45ab2f/1797402361229.png"
  },
  {
    "room_id": "d1c94f89-f902-55d2-9553-7afad1ee7c70",
    "theme": "키이스케이프 후즈데어 / 투투 어드벤쳐",
    "poster_url": "https://d1kqa23lh2nxjx.cloudfront.net/file/theme_info/%ED%88%AC%ED%88%AC%20%EC%96%B4%EB%93%9C%EB%B2%A4%EC%B3%90_size%20down.png",
    "path": "d1c94f89-f902-55d2-9553-7afad1ee7c70/1797402361230.png"
  },
  {
    "room_id": "0e201044-55f6-5920-9802-d67ac0c4db23",
    "theme": "키이스케이프 후즈데어 / 괴록",
    "poster_url": "https://d1kqa23lh2nxjx.cloudfront.net/file/theme_info/%EA%B4%B4%EB%A1%9D_size%20down.png",
    "path": "0e201044-55f6-5920-9802-d67ac0c4db23/1797402361231.png"
  },
  {
    "room_id": "ba02139b-0d96-5cd5-9882-bc1e3e9311d1",
    "theme": "키이스케이프 STATION / 머니머니부동산",
    "poster_url": "https://d1kqa23lh2nxjx.cloudfront.net/file/theme_info/KakaoTalk_Photo_2025-02-19-11-49-01.png",
    "path": "ba02139b-0d96-5cd5-9882-bc1e3e9311d1/1797402361232.png"
  },
  {
    "room_id": "d021c7a1-bbcb-563b-9cf9-e3af6c487dc2",
    "theme": "키이스케이프 STATION / 내 방",
    "poster_url": "https://d1kqa23lh2nxjx.cloudfront.net/file/theme_info/%EB%82%B4%EB%B0%A9_down%20size.png",
    "path": "d021c7a1-bbcb-563b-9cf9-e3af6c487dc2/1797402361233.png"
  },
  {
    "room_id": "c9f0171b-e1d6-5e1a-a8aa-bba86ccefacf",
    "theme": "키이스케이프 STATION / NOSTALGIA VISTA",
    "poster_url": "https://d1kqa23lh2nxjx.cloudfront.net/file/theme_info/nostalgia_sizedown.png",
    "path": "c9f0171b-e1d6-5e1a-a8aa-bba86ccefacf/1797402361234.png"
  },
  {
    "room_id": "34f541b2-5a65-5d84-adc3-72acbdf1746f",
    "theme": "키이스케이프 LOG_IN 1 / FOR FREE",
    "poster_url": "https://d1kqa23lh2nxjx.cloudfront.net/file/theme_info/FORFREE__sizedown.png",
    "path": "34f541b2-5a65-5d84-adc3-72acbdf1746f/1797402361235.png"
  },
  {
    "room_id": "b4935fe1-54e7-5e53-a5c4-94711020e046",
    "theme": "키이스케이프 LOG_IN 1 / 머니머니패키지",
    "poster_url": "https://d1kqa23lh2nxjx.cloudfront.net/file/theme_info/%EB%A8%B8%EB%8B%88%EB%A8%B8%EB%8B%88%ED%8C%A8%ED%82%A4%EC%A7%80_sizedown.png",
    "path": "b4935fe1-54e7-5e53-a5c4-94711020e046/1797402361236.png"
  },
  {
    "room_id": "7e27c80f-2778-5cd2-b3b2-be27fe4a69ef",
    "theme": "키이스케이프 LOG_IN 2 / NOT MONKEY PROJECT",
    "poster_url": "https://d1kqa23lh2nxjx.cloudfront.net/file/theme_info/KakaoTalk_20260714_151715221.png",
    "path": "7e27c80f-2778-5cd2-b3b2-be27fe4a69ef/1797402361237.png"
  },
  {
    "room_id": "01b57ec1-3094-52c9-8954-2bce651a1e93",
    "theme": "키이스케이프 LOG_IN 2 / A GENTLE MONDAY",
    "poster_url": "https://d1kqa23lh2nxjx.cloudfront.net/file/theme_info/AGENTLE__sizedown.png",
    "path": "01b57ec1-3094-52c9-8954-2bce651a1e93/1797402361238.png"
  },
  {
    "room_id": "8eb08c8f-96da-5656-ab1a-5296d38f9a0c",
    "theme": "키이스케이프 LOG_IN 2 / BACK TO THE SCENE+",
    "poster_url": "https://d1kqa23lh2nxjx.cloudfront.net/file/theme_info/BACKTO__sizedown.png",
    "path": "8eb08c8f-96da-5656-ab1a-5296d38f9a0c/1797402361239.png"
  },
  {
    "room_id": "c1909ffa-e346-5c30-b44b-40c1c1402ccb",
    "theme": "키이스케이프 메모리컴퍼니 / FILM BY EDDY",
    "poster_url": "https://d1kqa23lh2nxjx.cloudfront.net/file/theme_info/EDDY__sizedown.png",
    "path": "c1909ffa-e346-5c30-b44b-40c1c1402ccb/1797402361240.png"
  },
  {
    "room_id": "ee3029dd-500a-50aa-9007-1f1a74dd0bf6",
    "theme": "키이스케이프 메모리컴퍼니 / FILM BY STEVE",
    "poster_url": "https://d1kqa23lh2nxjx.cloudfront.net/file/theme_info/STEVE__sizedown.png",
    "path": "ee3029dd-500a-50aa-9007-1f1a74dd0bf6/1797402361241.png"
  },
  {
    "room_id": "121b93a4-2d90-5665-9fa9-f009db61e581",
    "theme": "키이스케이프 메모리컴퍼니 / FILM BY BOB",
    "poster_url": "https://d1kqa23lh2nxjx.cloudfront.net/file/theme_info/BOB__sizedown.png",
    "path": "121b93a4-2d90-5665-9fa9-f009db61e581/1797402361242.png"
  },
  {
    "room_id": "e14f21bb-2f97-56ce-aee8-896104365d25",
    "theme": "키이스케이프 우주라이크 / WANNA GO HOME",
    "poster_url": "https://d1kqa23lh2nxjx.cloudfront.net/file/theme_info/WANNA__sizedown.png",
    "path": "e14f21bb-2f97-56ce-aee8-896104365d25/1797402361243.png"
  },
  {
    "room_id": "2d2b4880-d6d5-59dd-80c9-0f107940553f",
    "theme": "키이스케이프 우주라이크 / US",
    "poster_url": "https://d1kqa23lh2nxjx.cloudfront.net/file/theme_info/US__sizedown.png",
    "path": "2d2b4880-d6d5-59dd-80c9-0f107940553f/1797402361244.png"
  },
  {
    "room_id": "15a27b96-1839-5f8b-8c38-fe4e0d02305b",
    "theme": "키이스케이프 강남점 / 그카지말라캤자나",
    "poster_url": "https://d1kqa23lh2nxjx.cloudfront.net/file/theme_info/%EA%B7%B8%EC%B9%B4%EC%A7%80__sizedown.png",
    "path": "15a27b96-1839-5f8b-8c38-fe4e0d02305b/1797402361245.png"
  },
  {
    "room_id": "0dc1d6bd-c441-52d3-b41e-6fea959a3af7",
    "theme": "키이스케이프 강남점 / 살랑살랑연구소",
    "poster_url": "https://d1kqa23lh2nxjx.cloudfront.net/file/theme_info/%EC%82%B4%EB%9E%91__sizedown.png",
    "path": "0dc1d6bd-c441-52d3-b41e-6fea959a3af7/1797402361246.png"
  },
  {
    "room_id": "40d07422-eb07-5954-b9b1-4d33603c268e",
    "theme": "키이스케이프 강남점 / 월야애담",
    "poster_url": "https://d1kqa23lh2nxjx.cloudfront.net/file/theme_info/%EC%9B%94%EC%95%BC__sizedown.png",
    "path": "40d07422-eb07-5954-b9b1-4d33603c268e/1797402361247.png"
  },
  {
    "room_id": "94993a25-1513-58de-b37e-3ad74ba74e66",
    "theme": "키이스케이프 홍대점 / 삐릿-뽀",
    "poster_url": "https://d1kqa23lh2nxjx.cloudfront.net/file/theme_info/%EC%82%90%EB%A6%BF%EB%BD%80__sizedown.png",
    "path": "94993a25-1513-58de-b37e-3ad74ba74e66/1797402361248.png"
  },
  {
    "room_id": "0d8e8cae-262a-5408-a099-7db57de1fa71",
    "theme": "키이스케이프 홍대점 / 홀리데이",
    "poster_url": "https://d1kqa23lh2nxjx.cloudfront.net/file/theme_info/%ED%99%80%EB%A6%AC%EB%8D%B0%EC%9D%B4_sizedown.png",
    "path": "0d8e8cae-262a-5408-a099-7db57de1fa71/1797402361249.png"
  },
  {
    "room_id": "0126020b-0692-5da1-a4d2-f34c4da69089",
    "theme": "키이스케이프 홍대점 / 고백",
    "poster_url": "https://d1kqa23lh2nxjx.cloudfront.net/file/theme_info/%EA%B3%A0%EB%B0%B1__sizedown.png",
    "path": "0126020b-0692-5da1-a4d2-f34c4da69089/1797402361250.png"
  },
  {
    "room_id": "dfa68829-f5e4-50cd-bb94-230efaa72873",
    "theme": "비트포비아 홍대던전 / 오늘 나는",
    "poster_url": "https://xdungeon.net/file/theme/3/3_8186075995.png",
    "path": "dfa68829-f5e4-50cd-bb94-230efaa72873/1797402361251.png"
  },
  {
    "room_id": "7d20961a-cc57-5187-a7e0-8522922960fb",
    "theme": "비트포비아 홍대던전 / 사라진 보물 : 대저택의 비밀",
    "poster_url": "https://xdungeon.net/file/theme/15/15_3539534119.jpg",
    "path": "7d20961a-cc57-5187-a7e0-8522922960fb/1797402361252.jpg"
  },
  {
    "room_id": "c8c4a170-4303-5d10-bf62-0efd98f9a4e8",
    "theme": "비트포비아 홍대던전 / 날씨의 신",
    "poster_url": "https://xdungeon.net/file/theme/14/14_1175778262.jpg",
    "path": "c8c4a170-4303-5d10-bf62-0efd98f9a4e8/1797402361253.jpg"
  },
  {
    "room_id": "8c186ad7-88ff-5c8a-a9b1-83ebf03e4279",
    "theme": "비트포비아 홍대던전 / 꿈의 공장",
    "poster_url": "https://xdungeon.net/file/theme/13/13_7475838983.jpg",
    "path": "8c186ad7-88ff-5c8a-a9b1-83ebf03e4279/1797402361254.jpg"
  },
  {
    "room_id": "8c6fe0d0-b640-5dfd-b592-1777622880d9",
    "theme": "비트포비아 던전101 / 화생설화 : Blooming",
    "poster_url": "https://xdungeon.net/file/theme/1/1_4586195611.png",
    "path": "8c6fe0d0-b640-5dfd-b592-1777622880d9/1797402361255.png"
  },
  {
    "room_id": "bb129aa3-a81f-5e7f-b0a5-e20f86dab01f",
    "theme": "비트포비아 던전101 / LET’S PLAY TOGETHER",
    "poster_url": "https://xdungeon.net/file/theme/9/9_6351157047.jpg",
    "path": "bb129aa3-a81f-5e7f-b0a5-e20f86dab01f/1797402361256.jpg"
  },
  {
    "room_id": "2aebbbae-9868-5906-aa27-8d73fd5c7ecf",
    "theme": "비트포비아 던전101 / 전래동 자살사건",
    "poster_url": "https://xdungeon.net/file/theme/6/6_7919106628.png",
    "path": "2aebbbae-9868-5906-aa27-8d73fd5c7ecf/1797402361257.png"
  },
  {
    "room_id": "9720237d-b50f-5f57-ae7c-1f56abead659",
    "theme": "비트포비아 던전101 / MST 엔터테인먼트",
    "poster_url": "https://xdungeon.net/file/theme/7/7_1718289672.jpg",
    "path": "9720237d-b50f-5f57-ae7c-1f56abead659/1797402361258.jpg"
  },
  {
    "room_id": "5506d22c-1ce7-5c06-ba4f-47616bc86c56",
    "theme": "비트포비아 홍대던전3 / 이미지 세탁소",
    "poster_url": "https://xdungeon.net/file/theme/17/17_9845052463.png",
    "path": "5506d22c-1ce7-5c06-ba4f-47616bc86c56/1797402361259.png"
  },
  {
    "room_id": "a2726637-ea91-53d6-86ff-f6c2f4dc98d3",
    "theme": "비트포비아 홍대던전3 / 그달동네",
    "poster_url": "https://xdungeon.net/file/theme/5/5_8093401843.png",
    "path": "a2726637-ea91-53d6-86ff-f6c2f4dc98d3/1797402361260.png"
  },
  {
    "room_id": "9054db65-cf7d-5ea6-aa47-5600a64cc85f",
    "theme": "비트포비아 홍대던전3 / And I met E",
    "poster_url": "https://xdungeon.net/file/theme/18/18_5563125084.png",
    "path": "9054db65-cf7d-5ea6-aa47-5600a64cc85f/1797402361261.png"
  },
  {
    "room_id": "da58baae-7d3c-51c3-8101-40cb484ca606",
    "theme": "비트포비아 홍대던전3 / 경성 연쇄실종사건",
    "poster_url": "https://xdungeon.net/file/theme/19/19_8537382733.png",
    "path": "da58baae-7d3c-51c3-8101-40cb484ca606/1797402361262.png"
  },
  {
    "room_id": "0ee10109-32d1-5eba-b73d-9ce99aecd20d",
    "theme": "비트포비아 강남던전 / 대호시장 살인사건",
    "poster_url": "https://xdungeon.net/file/theme/10/10_1395908201.jpg",
    "path": "0ee10109-32d1-5eba-b73d-9ce99aecd20d/1797402361263.jpg"
  },
  {
    "room_id": "3744c93a-b8d8-5d4c-84e0-3b5afc294a3d",
    "theme": "비트포비아 강남던전 / LOST KINGDOM : 잊혀진 전설",
    "poster_url": "https://xdungeon.net/file/theme/12/12_3322874120.jpg",
    "path": "3744c93a-b8d8-5d4c-84e0-3b5afc294a3d/1797402361264.jpg"
  },
  {
    "room_id": "d26e9c2b-6006-59a9-90c7-4558bc9911fa",
    "theme": "비트포비아 강남던전 / 마음을 그려드립니다",
    "poster_url": "https://xdungeon.net/file/theme/11/11_6145641280.jpg",
    "path": "d26e9c2b-6006-59a9-90c7-4558bc9911fa/1797402361265.jpg"
  },
  {
    "room_id": "0cc0a646-005a-5585-9499-10ed5f026863",
    "theme": "비트포비아 강남던전 / 강남목욕탕",
    "poster_url": "https://xdungeon.net/file/theme/2/2_1141758698.jpg",
    "path": "0cc0a646-005a-5585-9499-10ed5f026863/1797402361266.jpg"
  },
  {
    "room_id": "70d4a90d-3bb2-5daf-a700-e2f57c5a4cfb",
    "theme": "비트포비아 강남던전2 / MAYDAY",
    "poster_url": "https://xdungeon.net/file/theme/16/16_3845207710.png",
    "path": "70d4a90d-3bb2-5daf-a700-e2f57c5a4cfb/1797402361267.png"
  },
  {
    "room_id": "c396df6f-7569-5bb8-81d6-258fd78bf40c",
    "theme": "비트포비아 강남던전2 / LOST KINGDOM2 : 대탐험의 시작",
    "poster_url": "https://xdungeon.net/file/theme/4/4_7736547019.png",
    "path": "c396df6f-7569-5bb8-81d6-258fd78bf40c/1797402361268.png"
  },
  {
    "room_id": "9f554863-7d42-5375-8c15-3f094d1d3b53",
    "theme": "비트포비아 던전루나 / 3일",
    "poster_url": "https://xdungeon.net/file/theme/49/49_8635451017.jpg",
    "path": "9f554863-7d42-5375-8c15-3f094d1d3b53/1797402361269.jpg"
  },
  {
    "room_id": "b6ea8c19-795c-50e8-8297-d61083c20cc5",
    "theme": "비트포비아 던전루나 / 검은 운명의 밤",
    "poster_url": "https://xdungeon.net/file/theme/8/8_1961246779.png",
    "path": "b6ea8c19-795c-50e8-8297-d61083c20cc5/1797402361270.png"
  },
  {
    "room_id": "d8d6bd59-6fda-5174-9c14-aeb20dca73f1",
    "theme": "비트포비아 던전스텔라 / 데스티니 앤드 타로",
    "poster_url": "https://xdungeon.net/file/theme/50/50_7745391062.jpg",
    "path": "d8d6bd59-6fda-5174-9c14-aeb20dca73f1/1797402361271.jpg"
  },
  {
    "room_id": "20fc50b1-c9f1-55ea-8530-2925f5be855c",
    "theme": "비트포비아 던전스텔라 / 響 : 향",
    "poster_url": "https://xdungeon.net/file/theme/51/51_9344952071.png",
    "path": "20fc50b1-c9f1-55ea-8530-2925f5be855c/1797402361272.png"
  },
  {
    "room_id": "df23d2fd-719c-5c78-9251-996d9885840b",
    "theme": "비트포비아 던전스텔라 / TIENTANG CITY",
    "poster_url": "https://xdungeon.net/file/theme/59/59_4338951469.png",
    "path": "df23d2fd-719c-5c78-9251-996d9885840b/1797402361273.png"
  },
  {
    "room_id": "427b9ed1-b6c0-5e06-9ba8-a76d61b7f4bd",
    "theme": "넥스트에디션 건대1호점 / B아파트 13동 1313호",
    "poster_url": "https://img.reserv.company/nextedition/konkuk-1/b-apartment-building-13-unit-1313.jpg",
    "path": "427b9ed1-b6c0-5e06-9ba8-a76d61b7f4bd/1797402361274.jpg"
  },
  {
    "room_id": "1c4c9dea-b0f8-5a66-9b08-96f7bbe3bd22",
    "theme": "넥스트에디션 건대1호점 / 이불 밖은 위험해",
    "poster_url": "https://img.reserv.company/nextedition/konkuk-1/outside-the-blanket-is-dangerous.jpg",
    "path": "1c4c9dea-b0f8-5a66-9b08-96f7bbe3bd22/1797402361275.jpg"
  },
  {
    "room_id": "ea199f34-d94b-5428-919c-567dd67639c1",
    "theme": "넥스트에디션 건대1호점 / 썸",
    "poster_url": "https://img.reserv.company/nextedition/konkuk-1/fling.jpg",
    "path": "ea199f34-d94b-5428-919c-567dd67639c1/1797402361276.jpg"
  },
  {
    "room_id": "e25fa237-0a71-5266-a06c-3925bafc5640",
    "theme": "넥스트에디션 건대1호점 / MONSTER:10800",
    "poster_url": "https://img.reserv.company/nextedition/konkuk-1/monster-10800.jpg",
    "path": "e25fa237-0a71-5266-a06c-3925bafc5640/1797402361277.jpg"
  },
  {
    "room_id": "935284b9-cba5-5d11-a713-d5136542f849",
    "theme": "넥스트에디션 건대1호점 / 다시봄",
    "poster_url": "https://img.reserv.company/nextedition/konkuk-1/spring-again.jpg",
    "path": "935284b9-cba5-5d11-a713-d5136542f849/1797402361278.jpg"
  },
  {
    "room_id": "2f2262b4-dc8e-596c-945b-6747b8ad1d9c",
    "theme": "넥스트에디션 건대2호점 / 생존자",
    "poster_url": "https://img.reserv.company/nextedition/konkuk-2/survivor.jpg",
    "path": "2f2262b4-dc8e-596c-945b-6747b8ad1d9c/1797402361279.jpg"
  },
  {
    "room_id": "c27dd761-9ae8-50c7-872d-997fdb4f5206",
    "theme": "넥스트에디션 건대2호점 / 동화나라 수비대",
    "poster_url": "https://img.reserv.company/nextedition/konkuk-2/fairy-tale-land-guardians.png",
    "path": "c27dd761-9ae8-50c7-872d-997fdb4f5206/1797402361280.png"
  },
  {
    "room_id": "e30eac22-929c-5509-adf0-ce1afe8fd7eb",
    "theme": "넥스트에디션 건대2호점 / 빛을 구해줘",
    "poster_url": "https://img.reserv.company/nextedition/konkuk-2/save-the-light.jpg",
    "path": "e30eac22-929c-5509-adf0-ce1afe8fd7eb/1797402361281.jpg"
  },
  {
    "room_id": "5d30ec38-1588-5b4f-bb40-e57d673590a4",
    "theme": "넥스트에디션 건대2호점 / Make-up",
    "poster_url": "https://img.reserv.company/nextedition/konkuk-2/make-up.png",
    "path": "5d30ec38-1588-5b4f-bb40-e57d673590a4/1797402361282.png"
  },
  {
    "room_id": "5f3b49a1-4a7b-5a9f-8354-cdf772634798",
    "theme": "넥스트에디션 건대2호점 / 커튼콜",
    "poster_url": "https://img.reserv.company/nextedition/konkuk-2/curtain-call.jpg",
    "path": "5f3b49a1-4a7b-5a9f-8354-cdf772634798/1797402361283.jpg"
  },
  {
    "room_id": "818cb098-15a8-52a9-9fdb-59843796ac17",
    "theme": "넥스트에디션 건대2호점 / 방탈출 아카데미",
    "poster_url": "https://img.reserv.company/nextedition/konkuk-2/escape-room-academy.jpg",
    "path": "818cb098-15a8-52a9-9fdb-59843796ac17/1797402361284.jpg"
  },
  {
    "room_id": "0e507fbf-2fa0-5ec7-8117-f2434e8d0e3e",
    "theme": "넥스트에디션 건대2호점 / 어제, 그리고 오늘",
    "poster_url": "https://img.reserv.company/nextedition/konkuk-2/yesterday-and-today.png",
    "path": "0e507fbf-2fa0-5ec7-8117-f2434e8d0e3e/1797402361285.png"
  },
  {
    "room_id": "1efea9e5-9072-590a-8b4e-0305808f1a28",
    "theme": "넥스트에디션 건대 보네르관 / 세렌디피티(SERENDIPITY)",
    "poster_url": "https://img.reserv.company/nextedition/konkuk-bonheur/serendipity.png",
    "path": "1efea9e5-9072-590a-8b4e-0305808f1a28/1797402361286.png"
  },
  {
    "room_id": "c5f4545e-c846-51ac-9227-0b468942368e",
    "theme": "넥스트에디션 신림점 / 극",
    "poster_url": "https://img.reserv.company/nextedition/sillim/the-play.jpg",
    "path": "c5f4545e-c846-51ac-9227-0b468942368e/1797402361287.jpg"
  },
  {
    "room_id": "71650b40-1bf4-5b49-9a93-fdaf6479922f",
    "theme": "넥스트에디션 신림점 / 옛날옛날에",
    "poster_url": "https://img.reserv.company/nextedition/sillim/once-upon-a-time.png",
    "path": "71650b40-1bf4-5b49-9a93-fdaf6479922f/1797402361288.png"
  },
  {
    "room_id": "f9db25ea-18ae-5d2f-a7d7-1be5a6611e4a",
    "theme": "넥스트에디션 신림점 / LOVER",
    "poster_url": "https://img.reserv.company/nextedition/sillim/lover.png",
    "path": "f9db25ea-18ae-5d2f-a7d7-1be5a6611e4a/1797402361289.png"
  },
  {
    "room_id": "f6872ef9-fc5e-5c42-a984-67b589291111",
    "theme": "넥스트에디션 신림점 / 씨프?? XX!!",
    "poster_url": "https://img.reserv.company/nextedition/sillim/thief-xx.png",
    "path": "f6872ef9-fc5e-5c42-a984-67b589291111/1797402361290.png"
  },
  {
    "room_id": "9999fad6-7481-5043-b061-0821f97039d7",
    "theme": "넥스트에디션 신림점 / Tester",
    "poster_url": "https://img.reserv.company/nextedition/sillim/tester.jpg",
    "path": "9999fad6-7481-5043-b061-0821f97039d7/1797402361291.jpg"
  },
  {
    "room_id": "9db51c07-7756-550c-b846-de7e9dad3782",
    "theme": "넥스트에디션 잠실점 / 카페라떼",
    "poster_url": "https://img.reserv.company/nextedition/jamsil/cafe-latte.jpg",
    "path": "9db51c07-7756-550c-b846-de7e9dad3782/1797402361292.jpg"
  },
  {
    "room_id": "b87ed454-b7b3-592c-8753-00f087b36afe",
    "theme": "넥스트에디션 잠실점 / 작은 악마들",
    "poster_url": "https://img.reserv.company/nextedition/jamsil/little-devils.jpg",
    "path": "b87ed454-b7b3-592c-8753-00f087b36afe/1797402361293.jpg"
  },
  {
    "room_id": "c34aae97-2176-58c1-abbf-7ab0b461dfa4",
    "theme": "넥스트에디션 잠실점 / 락 페스티벌",
    "poster_url": "https://img.reserv.company/nextedition/jamsil/rock-festival.jpg",
    "path": "c34aae97-2176-58c1-abbf-7ab0b461dfa4/1797402361294.jpg"
  },
  {
    "room_id": "177cdf8f-9663-54f6-8262-8bdf69a77e8e",
    "theme": "넥스트에디션 잠실점 / 데.코.연 (데이트 코스 연구회)",
    "poster_url": "https://img.reserv.company/nextedition/jamsil/date-course-research-society.jpg",
    "path": "177cdf8f-9663-54f6-8262-8bdf69a77e8e/1797402361295.jpg"
  },
  {
    "room_id": "bfbab8a2-9bc3-5a6e-b591-8c9549c47c76",
    "theme": "제로월드 강남점 / 아이엠",
    "poster_url": "https://zeroworldkorea.com/file/theme/28_6019351846.png",
    "path": "bfbab8a2-9bc3-5a6e-b591-8c9549c47c76/1797402361296.png"
  },
  {
    "room_id": "845add0d-abf5-5bd7-98d2-c44f525a6d7b",
    "theme": "제로월드 강남점 / 어느겨울밤2",
    "poster_url": "https://zeroworldkorea.com/file/theme/29_9011501549.png",
    "path": "845add0d-abf5-5bd7-98d2-c44f525a6d7b/1797402361297.png"
  },
  {
    "room_id": "1307acb9-50f5-5165-bb22-d6882a967724",
    "theme": "제로월드 강남점 / 콜러",
    "poster_url": "https://zeroworldkorea.com/file/theme/30_4361012266.png",
    "path": "1307acb9-50f5-5165-bb22-d6882a967724/1797402361298.png"
  },
  {
    "room_id": "be31e0c3-b743-5475-afb5-c5b706299fe0",
    "theme": "제로월드 강남점 / 나비효과",
    "poster_url": "https://zeroworldkorea.com/file/theme/31_1413439783.png",
    "path": "be31e0c3-b743-5475-afb5-c5b706299fe0/1797402361299.png"
  },
  {
    "room_id": "e4a391f5-3e25-510f-982f-51eb2c4bc113",
    "theme": "제로월드 강남점 / 링",
    "poster_url": "https://zeroworldkorea.com/file/theme/32_8119401658.png",
    "path": "e4a391f5-3e25-510f-982f-51eb2c4bc113/1797402361300.png"
  },
  {
    "room_id": "43454acf-435c-5d86-8e5a-54c811c9f18c",
    "theme": "제로월드 강남점 / 제로호텔L",
    "poster_url": "https://zeroworldkorea.com/file/theme/27_5174624165.png",
    "path": "43454acf-435c-5d86-8e5a-54c811c9f18c/1797402361301.png"
  },
  {
    "room_id": "c0e6980b-1717-59a2-9c85-87ce71d953c4",
    "theme": "제로월드 강남점 / DONE",
    "poster_url": "https://zeroworldkorea.com/file/theme/26_6862357033.png",
    "path": "c0e6980b-1717-59a2-9c85-87ce71d953c4/1797402361302.png"
  },
  {
    "room_id": "e3dfb9f9-1d3a-56cc-b0c4-3c3653e02196",
    "theme": "제로월드 강남점 / 포레스트 (FORREST)",
    "poster_url": "https://zeroworldkorea.com/file/theme/25_5764603364.png",
    "path": "e3dfb9f9-1d3a-56cc-b0c4-3c3653e02196/1797402361303.png"
  },
  {
    "room_id": "3a796602-6c79-57d8-97f3-600a0f71bdb7",
    "theme": "제로월드 강남점 / 헐!",
    "poster_url": "https://zeroworldkorea.com/file/theme/24_6795775423.png",
    "path": "3a796602-6c79-57d8-97f3-600a0f71bdb7/1797402361304.png"
  },
  {
    "room_id": "2aee41ae-9a69-5297-af7d-98be3f3f7792",
    "theme": "제로월드 홍대점 / 사랑...하는...감?",
    "poster_url": "https://zeroworldkorea.com/file/theme/36_9683914137.png",
    "path": "2aee41ae-9a69-5297-af7d-98be3f3f7792/1797402361305.png"
  },
  {
    "room_id": "bcca7452-74d3-5a35-8887-fecb586aa02f",
    "theme": "제로월드 홍대점 / 깜방탈출",
    "poster_url": "https://zeroworldkorea.com/file/theme/35_6138739909.png",
    "path": "bcca7452-74d3-5a35-8887-fecb586aa02f/1797402361306.png"
  },
  {
    "room_id": "086e0725-7f43-5383-b04c-0d30b89d786d",
    "theme": "제로월드 홍대점 / ALIVE",
    "poster_url": "https://zeroworldkorea.com/file/theme/34_3417622171.png",
    "path": "086e0725-7f43-5383-b04c-0d30b89d786d/1797402361307.png"
  },
  {
    "room_id": "144cadcb-ea57-5011-8a50-7b468d839568",
    "theme": "제로월드 홍대점 / NOX",
    "poster_url": "https://zeroworldkorea.com/file/theme/33_5401205142.png",
    "path": "144cadcb-ea57-5011-8a50-7b468d839568/1797402361308.png"
  },
  {
    "room_id": "2376f3a3-a500-5921-b19c-5b249c0bef76",
    "theme": "제로월드 홍대점 / 층간소음",
    "poster_url": "https://zeroworldkorea.com/file/theme/9_8294038556.png",
    "path": "2376f3a3-a500-5921-b19c-5b249c0bef76/1797402361309.png"
  },
  {
    "room_id": "f82535ab-eed5-59ff-a325-dfc6296ffd0c",
    "theme": "제로월드 다이브 건대점 / 인터뷰 (INTERVIEW)",
    "poster_url": "https://zeroworldkorea.com/file/theme/39_3983305796.png",
    "path": "f82535ab-eed5-59ff-a325-dfc6296ffd0c/1797402361310.png"
  },
  {
    "room_id": "0f8d95e7-4910-517b-a952-8f3d8bbee156",
    "theme": "제로월드 다이브 건대점 / 오르골 (ORGEL)",
    "poster_url": "https://zeroworldkorea.com/file/theme/38_9168570557.png",
    "path": "0f8d95e7-4910-517b-a952-8f3d8bbee156/1797402361311.png"
  },
  {
    "room_id": "a615bd59-d7af-50e0-b284-de9c115c7839",
    "theme": "제로월드 다이브 건대점 / 타쿠의 심야괴담",
    "poster_url": "https://zeroworldkorea.com/file/theme/40_1870793488.png",
    "path": "a615bd59-d7af-50e0-b284-de9c115c7839/1797402361312.png"
  },
  {
    "room_id": "8331537b-30b1-5dcd-8d13-a28b3ab6fe49",
    "theme": "룸즈에이 / 메가 게임 (MEGA GAME)",
    "poster_url": "https://i.postimg.cc/52zQP5Vw/megagame.jpg",
    "path": "8331537b-30b1-5dcd-8d13-a28b3ab6fe49/1797402361313.jpg"
  },
  {
    "room_id": "55528321-c265-58f5-959e-9ec1d960ebad",
    "theme": "룸즈에이 / 비틀배틀-퍼플 (BEETLE BATTLE)",
    "poster_url": "https://i.postimg.cc/pX4nYGgW/beetle.jpg",
    "path": "55528321-c265-58f5-959e-9ec1d960ebad/1797402361314.jpg"
  },
  {
    "room_id": "c4053471-a01c-5602-95d6-d15a8ddd435a",
    "theme": "룸즈에이 / GALAXY HYPRESS (갤럭시 하이프리스)",
    "poster_url": "https://i.postimg.cc/rpzTxw23/gaelleogsi-haipeulaeseu.jpg",
    "path": "c4053471-a01c-5602-95d6-d15a8ddd435a/1797402361315.jpg"
  },
  {
    "room_id": "075476ca-0d68-5b30-be8c-80dad6a0dd42",
    "theme": "룸즈에이 / 33: DOOR RUN (도어런)",
    "poster_url": "https://i.postimg.cc/7L0n0gwS/33door.jpg",
    "path": "075476ca-0d68-5b30-be8c-80dad6a0dd42/1797402361316.jpg"
  },
  {
    "room_id": "44a1bbd0-12b6-5edb-957a-f135f0ede973",
    "theme": "룸즈에이 대학로점 / Secret Agent",
    "poster_url": "https://playtheworld-opengame.s3.ap-northeast-2.amazonaws.com/reservation/roomsa/%E1%84%89%E1%85%B5%E1%84%8F%E1%85%B3%E1%84%85%E1%85%B5%E1%86%BA%E1%84%8B%E1%85%A6%E1%84%8B%E1%85%B5%E1%84%8C%E1%85%A7%E1%86%AB%E1%84%90%E1%85%B3.jpg",
    "path": "44a1bbd0-12b6-5edb-957a-f135f0ede973/1797402361317.jpg"
  },
  {
    "room_id": "ca4a2cff-0c02-5d44-ad2b-df18d907bfae",
    "theme": "룸즈에이 대학로점 / 안개꽃",
    "poster_url": "https://playtheworld-opengame.s3.ap-northeast-2.amazonaws.com/reservation/roomsa/%E1%84%8B%E1%85%A1%E1%86%AB%E1%84%80%E1%85%A2%E1%84%81%E1%85%A9%E1%86%BE.jpg",
    "path": "ca4a2cff-0c02-5d44-ad2b-df18d907bfae/1797402361318.jpg"
  },
  {
    "room_id": "42cf719a-1c87-59dd-a674-f00dae41b223",
    "theme": "룸즈에이 대학로점 / 낭랑카페",
    "poster_url": "https://playtheworld-opengame.s3.ap-northeast-2.amazonaws.com/reservation/roomsa/%E1%84%82%E1%85%A1%E1%86%BC%E1%84%85%E1%85%A1%E1%86%BC%E1%84%8F%E1%85%A1%E1%84%91%E1%85%A6.jpg",
    "path": "42cf719a-1c87-59dd-a674-f00dae41b223/1797402361319.jpg"
  },
  {
    "room_id": "3f3cc2a9-20ac-5954-85b9-e6838f327c3b",
    "theme": "룸즈에이 대학로점 / 행방불냥",
    "poster_url": "https://playtheworld-opengame.s3.ap-northeast-2.amazonaws.com/reservation/roomsa/%E1%84%92%E1%85%A2%E1%86%BC%E1%84%87%E1%85%A1%E1%86%BC%E1%84%87%E1%85%AE%E1%86%AF%E1%84%82%E1%85%A3%E1%86%BC.jpg",
    "path": "3f3cc2a9-20ac-5954-85b9-e6838f327c3b/1797402361320.jpg"
  },
  {
    "room_id": "f557b2bb-6ea7-5f3f-8e8e-e83e9f5f482a",
    "theme": "룸즈에이 대학로점 / Gain Time",
    "poster_url": "https://playtheworld-opengame.s3.ap-northeast-2.amazonaws.com/reservation/roomsa/%E1%84%80%E1%85%A6%E1%84%8B%E1%85%B5%E1%86%AB%E1%84%90%E1%85%A1%E1%84%8B%E1%85%B5%E1%86%B7.jpg",
    "path": "f557b2bb-6ea7-5f3f-8e8e-e83e9f5f482a/1797402361321.jpg"
  },
  {
    "room_id": "4698016d-1988-579d-8efc-d07628c64168",
    "theme": "단편선 강남 / 그림자 없는 상자",
    "poster_url": "https://cdn.imweb.me/thumbnail/20211116/0ee5f8df51546.jpeg",
    "path": "4698016d-1988-579d-8efc-d07628c64168/1797402361322.jpg"
  },
  {
    "room_id": "2fad989e-328e-55f4-99fd-c04a78e53a87",
    "theme": "단편선 강남 / 사람들은 그것을 행복이라 부르기로 했다",
    "poster_url": "https://cdn.imweb.me/thumbnail/20220117/3b1226d39ec53.jpg",
    "path": "2fad989e-328e-55f4-99fd-c04a78e53a87/1797402361323.jpg"
  },
  {
    "room_id": "d9cad55c-89ef-52b4-9a75-ede60b1fa0a9",
    "theme": "단편선 성수 / 쓰여진 문장 속에 구원이 없다면",
    "poster_url": "https://cdn.imweb.me/thumbnail/20240425/a5df26f311549.png",
    "path": "d9cad55c-89ef-52b4-9a75-ede60b1fa0a9/1797402361324.png"
  },
  {
    "room_id": "4a1ac22f-6b3d-5f0e-ab4e-9017eca2aa56",
    "theme": "단편선 성수 / 존재할 자격",
    "poster_url": "https://cdn.imweb.me/thumbnail/20240425/4b91bd6f19d9d.png",
    "path": "4a1ac22f-6b3d-5f0e-ab4e-9017eca2aa56/1797402361325.png"
  },
  {
    "room_id": "b16d0936-1f50-5a0b-b57f-c98d0b4590c6",
    "theme": "단편선 성수 / 쥐와 파시스트와 마지막 한 장",
    "poster_url": "https://cdn.imweb.me/thumbnail/20240623/0b00a78ea96e7.jpg",
    "path": "b16d0936-1f50-5a0b-b57f-c98d0b4590c6/1797402361326.jpg"
  },
  {
    "room_id": "a6779693-3ff8-5fe3-8d10-88d0f0ea31e2",
    "theme": "단편선 성수 / 뱃사람의 별",
    "poster_url": "https://cdn.imweb.me/thumbnail/20240425/8b8cf215fd5ac.jpeg",
    "path": "a6779693-3ff8-5fe3-8d10-88d0f0ea31e2/1797402361327.jpg"
  },
  {
    "room_id": "18276d95-089d-5b5e-89a4-1d46b2244222",
    "theme": "판타스트릭 1호점 / 태초의 신부",
    "poster_url": "https://fantastrick.co.kr/images/poster-bride.webp",
    "path": "18276d95-089d-5b5e-89a4-1d46b2244222/1797402361328.webp"
  },
  {
    "room_id": "af59dfff-44d3-5d02-a4e8-46726b36c7cc",
    "theme": "판타스트릭 2호점 / 사자의 서",
    "poster_url": "https://fantastrick.co.kr/images/poster-duat.webp",
    "path": "af59dfff-44d3-5d02-a4e8-46726b36c7cc/1797402361329.webp"
  },
  {
    "room_id": "ffac18d3-919f-5450-8a95-775b41939e65",
    "theme": "판타스트릭 TGC / 락다운시티",
    "poster_url": "https://fantastrick.co.kr/images/poster-ldc.webp",
    "path": "ffac18d3-919f-5450-8a95-775b41939e65/1797402361330.webp"
  },
  {
    "room_id": "a3623675-ba20-564b-8ba3-e069ed97df4f",
    "theme": "판타스트릭 TGC / 시간의 영속성",
    "poster_url": "https://fantastrick.co.kr/images/poster-time.webp",
    "path": "a3623675-ba20-564b-8ba3-e069ed97df4f/1797402361331.webp"
  }
]

const CONTENT_TYPE: Record<string, string> = {
  png: 'image/png',
  jpg: 'image/jpeg',
  webp: 'image/webp',
}

Deno.serve(async (req) => {
  const url = new URL(req.url)
  const offset = Math.max(0, Number(url.searchParams.get('offset') ?? 0) || 0)
  const limitParam = url.searchParams.get('limit')
  const limit = limitParam === null ? MANIFEST.length : Math.max(0, Number(limitParam) || 0)
  const slice = MANIFEST.slice(offset, offset + limit)

  const sb = createClient(Deno.env.get('SUPABASE_URL')!, Deno.env.get('SUPABASE_SERVICE_ROLE_KEY')!, {
    auth: { persistSession: false },
  })

  let succeeded = 0
  let skipped = 0
  const failures: { room_id: string; theme: string; error: string }[] = []

  for (const it of slice) {
    try {
      const { data: room, error: selErr } = await sb
        .from('rooms')
        .select('id, poster_path')
        .eq('id', it.room_id)
        .maybeSingle()
      if (selErr) throw new Error(`select: ${selErr.message}`)
      if (!room || room.poster_path) {
        skipped++
        continue
      }

      const res = await fetch(it.poster_url, { headers: { 'User-Agent': 'Mozilla/5.0 (escape-log seed)' } })
      if (!res.ok) throw new Error(`download ${res.status}`)
      const bytes = new Uint8Array(await res.arrayBuffer())
      if (bytes.length === 0) throw new Error('download: empty body')

      const ext = it.path.split('.').pop() ?? 'jpg'
      const { error: upErr } = await sb.storage
        .from(BUCKET)
        .upload(it.path, bytes, { contentType: CONTENT_TYPE[ext] ?? 'application/octet-stream', upsert: true })
      if (upErr) throw new Error(`upload: ${upErr.message}`)

      const { data: upd, error: updErr } = await sb
        .from('rooms')
        .update({ poster_path: it.path })
        .eq('id', it.room_id)
        .is('poster_path', null)
        .select('id')
      if (updErr) throw new Error(`update: ${updErr.message}`)
      if (!upd || upd.length === 0) {
        skipped++
        continue
      }
      succeeded++
    } catch (e) {
      failures.push({ room_id: it.room_id, theme: it.theme, error: String(e instanceof Error ? e.message : e) })
    }
  }

  return new Response(
    JSON.stringify({
      total: MANIFEST.length,
      offset,
      limit,
      processed: slice.length,
      succeeded,
      skipped,
      failed: failures.length,
      failures,
    }),
    { headers: { 'Content-Type': 'application/json' } },
  )
})
