// 실행: node --test scripts/geocode_vendors.test.ts   (Node 22.6+, 키·네트워크 불필요)
// 샘플은 네이버 검색 > 지역 API items[] 형태(<b> 태그, mapx/mapy 정수 = 도 × 10^7)를 흉내 낸다.

import { test } from 'node:test'
import assert from 'node:assert/strict'
import {
  classify,
  normalizeName,
  stripHtml,
  toDegrees,
  type NaverLocalItem,
} from '../supabase/functions/geocode-vendors/classify.ts'
import { assertVendors, buildReport, buildSql, type VendorResult } from './geocode_output.ts'

const ESCAPE = '게임,멀티미디어>방탈출카페'

function item(title: string, opts: Partial<NaverLocalItem> = {}): NaverLocalItem {
  return {
    title,
    link: '',
    category: ESCAPE,
    description: '',
    telephone: '',
    address: '서울특별시 강남구 역삼동 823',
    roadAddress: '서울특별시 강남구 테헤란로 1',
    mapx: '1270276390',
    mapy: '374979502',
    ...opts,
  }
}

const cases: Array<[string, NaverLocalItem[], string, string?]> = [
  ['키이스케이프 강남점', [item('<b>키이스케이프</b> <b>강남점</b>'), item('<b>키이스케이프</b> 강남 더오름')], 'ok', '키이스케이프 강남점'],
  ['키이스케이프 후즈데어', [item('<b>키이스케이프</b> <b>후즈데어</b>점')], 'ok'],
  ['비트포비아 던전루나', [item('비트포비아 <b>던전 루나</b>'), item('비트포비아 홍대던전')], 'ok'],
  ['룸즈에이', [item('<b>룸즈에이</b> 강남점'), item('<b>룸즈에이</b> 홍대점')], 'needs_review'],
  ['넥스트에디션 강남점', [item('<b>넥스트에디션</b> 강남2호점'), item('넥스트에디션 건대점')], 'needs_review'],
  ['셜록홈즈 잠실점', [item('셜록홈즈 카페', { category: '음식점>카페,디저트' })], 'needs_review'],
  ['없는지점', [], 'not_found'],
  ['제로월드 강남', [item('<b>제로월드</b> 강남점 2호')], 'needs_review'],
  ['단편선 &amp; 성수', [item('단편선 &amp; 성수')], 'ok'],
  // 이름은 맞지만 좌표가 옛 KATECH 값 → 확정하지 않는다
  ['키이스케이프 홍대점', [item('<b>키이스케이프</b> 홍대점', { mapx: '311277', mapy: '552097' })], 'needs_review'],
]

for (const [name, items, want, pickName] of cases) {
  test(`${name} → ${want}`, () => {
    const r = classify(name, items)
    assert.equal(r.status, want, `reason: ${'reason' in r ? r.reason : ''}`)
    if (r.status === 'ok' && pickName) assert.equal(r.pick.place_name, pickName)
    if (r.status === 'needs_review') {
      assert.ok(r.candidates.length >= 1 && r.candidates.length <= 3)
      for (const c of r.candidates) assert.ok(!c.place_name.includes('<b>'))
    }
  })
}

test('ok 결과의 좌표·주소·링크', () => {
  const r = classify('키이스케이프 강남점', [item('<b>키이스케이프</b> 강남점', { link: 'https://www.keyescape.com' })])
  assert.equal(r.status, 'ok')
  if (r.status !== 'ok') return
  assert.equal(r.pick.lng, 127.027639)
  assert.equal(r.pick.lat, 37.4979502)
  assert.equal(r.pick.road_address, '서울특별시 강남구 테헤란로 1')
  assert.equal(r.pick.place_id, null)
  assert.equal(r.pick.place_url, 'https://www.keyescape.com')
})

test('link 가 없으면 네이버 지도 검색 링크', () => {
  const r = classify('키이스케이프 강남점', [item('키이스케이프 강남점')])
  assert.equal(r.status, 'ok')
  if (r.status === 'ok') assert.match(r.pick.place_url, /^https:\/\/map\.naver\.com\/p\/search\//)
})

test('정규화·태그 제거·좌표 단위', () => {
  assert.equal(stripHtml('<b>키이</b>스케이프 &amp; 1'), '키이스케이프 & 1')
  assert.equal(normalizeName('키이스케이프 (Key) 강남점!'), '키이스케이프강남')
  assert.equal(toDegrees('1270276390'), 127.027639)
  assert.equal(toDegrees('127.027639'), 127.027639)
  assert.equal(toDegrees(''), null)
})

const V1 = { id: '11111111-1111-4111-8111-111111111111', name: "O'Neil 방탈출", region: '강남' }
const V2 = { id: '22222222-2222-4222-8222-222222222222', name: '룸즈에이', region: null }
const V3 = { id: '33333333-3333-4333-8333-333333333333', name: '없는지점', region: '홍대' }

test('입력 JSON 형식', () => {
  assert.equal(assertVendors([V1]).length, 1)
  assert.equal(assertVendors({ vendors: [V1, V2] }).length, 2)
  assert.throws(() => assertVendors([{ id: "x'; drop table vendors; --", name: 'a' }]))
  assert.throws(() => assertVendors({}))
})

test('UPDATE SQL — 멱등 조건과 이스케이프', () => {
  const results: VendorResult[] = [
    { vendor: V1, result: classify("O'Neil 방탈출", [item("O'Neil 방탈출")]) },
    { vendor: V2, result: classify('룸즈에이', [item('룸즈에이 강남점'), item("룸즈에이 홍대'점")]) },
    { vendor: V3, result: classify('없는지점', []) },
    { vendor: { ...V3, name: '실패지점' }, error: 'naver 429: rate limit' },
  ]
  const sql = buildSql(results, '2026-12-20T00:00:00Z')
  assert.match(sql, /^-- geocode_vendors/)
  assert.match(sql, /begin;[\s\S]*commit;/)
  assert.match(sql, new RegExp(`where id = '${V1.id}' and geo_status <> 'ok';`))
  assert.match(sql, /lat = 37\.4979502, lng = 127\.0276390/)
  assert.match(sql, new RegExp(`where id = '${V2.id}' and geo_status in \\('pending', 'needs_review', 'not_found'\\);`))
  assert.match(sql, /'\[.*홍대''점.*\]'::jsonb/) // jsonb 안의 작은따옴표도 이중으로
  assert.match(sql, new RegExp(`where id = '${V3.id}' and geo_status = 'pending';`))
  assert.match(sql, /-- 실패\(건너뜀\): 실패지점/)
  assert.ok(!sql.includes('<b>'))

  const md = buildReport(results, '2026-12-20T00:00:00Z')
  assert.match(md, /확실 1 · 애매 1 · 없음 1 · 실패 1/)
  assert.match(md, /\| 룸즈에이 \| - \| 비슷한 이름 여러 곳 \| 1 \|/)
})
