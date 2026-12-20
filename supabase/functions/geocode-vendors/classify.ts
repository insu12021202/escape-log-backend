// 네이버 검색 > 지역 API 결과를 "확실 / 애매 / 못 찾음"으로 가른다. 순수 함수 — 네트워크·DB 없음.
// Edge Function(index.ts)과 로컬 스크립트(scripts/geocode_vendors.ts)가 같이 쓴다.
//
// 규칙 (owner 결정 D2: 확실한 것만 자동, 애매한 것은 owner 확인)
//   1. 방탈출 분류(category 에 "방탈출")인 결과만 본다. 하나도 없으면 전체 결과를 후보로만 쓴다(자동 확정 안 함).
//   2. 이름을 정규화(<b> 태그·HTML 엔티티 제거, 소문자, 공백·문장부호 제거, 끝의 "점" 제거)해서
//      - 정확히 같은 결과가 1개 → ok
//      - 그 밖 → needs_review, 후보 최대 3개(이름이 서로 포함되는 결과를 앞에)
//      부분 일치는 자동 확정하지 않는다. "넥스트에디션 강남점" ⊂ "넥스트에디션 강남2호점"처럼
//      지점 번호만 다른 곳이 잘못 붙는다.
//   3. 검색 결과가 아예 없으면 not_found.
//   4. 좌표를 읽을 수 없거나 한국 범위 밖이면 그 결과는 ok 로 쓰지 않는다(후보로만 남김, 좌표 null).

/** 네이버 지역 검색 items[] 한 개. 모든 값이 문자열이다 */
export type NaverLocalItem = {
  title: string // 업체명, 검색어 부분이 <b>…</b> 로 감싸여 온다
  link: string // 업체 홈페이지 등 (없으면 빈 문자열)
  category: string // 예: "게임,멀티미디어>방탈출카페"
  description: string
  telephone: string // 항상 빈 값(하위 호환용)
  address: string // 지번 주소
  roadAddress: string // 도로명 주소
  mapx: string // 경도 (WGS84)
  mapy: string // 위도 (WGS84)
}

export type Candidate = {
  place_id: string | null // 네이버 지역 검색은 장소 id 를 주지 않는다 → null
  place_name: string
  category_name: string
  address: string | null
  road_address: string | null
  lat: number | null
  lng: number | null
  place_url: string
}

export type Classified =
  | { status: 'ok'; pick: Candidate; reason: string }
  | { status: 'needs_review'; candidates: Candidate[]; reason: string }
  | { status: 'not_found'; reason: string }

const MAX_CANDIDATES = 3

const ENTITIES: Record<string, string> = { '&amp;': '&', '&lt;': '<', '&gt;': '>', '&quot;': '"', '&#39;': "'", '&apos;': "'" }

/** <b> 같은 태그와 흔한 HTML 엔티티를 걷어 낸다 */
export function stripHtml(s: string): string {
  return s
    .replace(/<[^>]*>/g, '')
    .replace(/&(amp|lt|gt|quot|#39|apos);/g, (m) => ENTITIES[m] ?? m)
    .trim()
}

export function normalizeName(s: string): string {
  return stripHtml(s)
    .toLowerCase()
    .replace(/\(.*?\)/g, '') // 괄호 안 병기
    .replace(/[\s\p{P}\p{S}]/gu, '') // 공백·문장부호·기호
    .replace(/점$/u, '')
}

/**
 * mapx/mapy → 도(degree). 공식 문서는 "WGS84 좌표계 기준"이라고만 적고 단위를 밝히지 않는다.
 * 실제 응답은 정수(도 × 10^7, 예 "1270276390")로 온다고 알려져 있어 둘 다 받는다:
 *   - 절댓값이 1000 이상이면 10^7 로 나눈다
 *   - 아니면 이미 도 단위로 본다
 * 옛 KATECH(TM128) 값(예 311277)은 나눠도 한국 범위에 들지 않아 아래 범위 검사에서 걸러진다.
 */
export function toDegrees(v: string): number | null {
  const n = Number(v)
  if (!Number.isFinite(n) || n === 0) return null
  return Math.abs(n) >= 1000 ? n / 1e7 : n
}

/** 008 의 vendors_latlng_check 와 같은 범위 */
export function inKorea(lat: number | null, lng: number | null): boolean {
  return lat != null && lng != null && lat >= 33 && lat <= 39 && lng >= 124 && lng <= 132
}

export function naverMapSearchUrl(name: string): string {
  return `https://map.naver.com/p/search/${encodeURIComponent(name)}`
}

export function toCandidate(it: NaverLocalItem): Candidate {
  const name = stripHtml(it.title)
  const lng = toDegrees(it.mapx)
  const lat = toDegrees(it.mapy)
  const ok = inKorea(lat, lng)
  return {
    place_id: null,
    place_name: name,
    category_name: it.category,
    address: it.address || null,
    road_address: it.roadAddress || null,
    lat: ok ? lat : null,
    lng: ok ? lng : null,
    // link 가 있으면 그것(업체 홈페이지 등), 없으면 네이버 지도 검색 링크
    place_url: it.link || naverMapSearchUrl(name),
  }
}

export function classify(vendorName: string, items: NaverLocalItem[]): Classified {
  if (items.length === 0) return { status: 'not_found', reason: '검색 결과 없음' }

  const escape = items.filter((it) => it.category.includes('방탈출'))
  if (escape.length === 0) {
    return {
      status: 'needs_review',
      candidates: items.slice(0, MAX_CANDIDATES).map(toCandidate),
      reason: '방탈출 분류 결과 없음',
    }
  }

  const target = normalizeName(vendorName)
  const exact = escape.filter((it) => normalizeName(it.title) === target)
  if (exact.length === 1) {
    const pick = toCandidate(exact[0])
    if (pick.lat != null) return { status: 'ok', pick, reason: '이름 일치' }
    return { status: 'needs_review', candidates: [pick], reason: '이름 일치, 좌표를 읽지 못함' }
  }

  const partial = escape.filter((it) => {
    const n = normalizeName(it.title)
    return n.includes(target) || target.includes(n)
  })

  const pool = exact.length > 1 ? exact : partial.length > 0 ? partial : escape
  return {
    status: 'needs_review',
    candidates: pool.slice(0, MAX_CANDIDATES).map(toCandidate),
    reason:
      exact.length > 1
        ? '같은 이름 여러 곳'
        : partial.length > 1
          ? '비슷한 이름 여러 곳'
          : partial.length === 1
            ? '이름 부분 일치 1곳(확인 필요)'
            : '이름이 맞는 결과 없음',
  }
}
