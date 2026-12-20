// 카카오 키워드 장소 검색 결과를 "확실 / 애매 / 못 찾음"으로 가른다. 순수 함수 — 네트워크·DB 없음.
//
// 규칙 (owner 결정 D2: 확실한 것만 자동, 애매한 것은 owner 확인)
//   1. 방탈출 분류(category_name 에 "방탈출")인 결과만 본다. 하나도 없으면 전체 결과를 후보로만 쓴다(자동 확정 안 함).
//   2. 이름을 정규화(소문자, 공백·문장부호 제거, 끝의 "점" 제거)해서
//      - 정확히 같은 결과가 1개 → ok
//      - 그 밖 → needs_review, 후보 최대 3개(이름이 서로 포함되는 결과를 앞에)
//      부분 일치는 자동 확정하지 않는다. "넥스트에디션 강남점" ⊂ "넥스트에디션 강남2호점"처럼
//      지점 번호만 다른 곳이 잘못 붙는다.
//   3. 검색 결과가 아예 없으면 not_found.

export type KakaoPlace = {
  id: string
  place_name: string
  category_name: string
  address_name: string
  road_address_name: string
  x: string // 경도
  y: string // 위도
  place_url: string
}

export type Candidate = {
  place_id: string
  place_name: string
  category_name: string
  address: string | null
  road_address: string | null
  lat: number
  lng: number
  place_url: string
}

export type Classified =
  | { status: 'ok'; pick: Candidate; reason: string }
  | { status: 'needs_review'; candidates: Candidate[]; reason: string }
  | { status: 'not_found'; reason: string }

const MAX_CANDIDATES = 3

export function normalizeName(s: string): string {
  return s
    .toLowerCase()
    .replace(/\(.*?\)/g, '') // 괄호 안 병기
    .replace(/[\s\p{P}\p{S}]/gu, '') // 공백·문장부호·기호
    .replace(/점$/u, '')
}

export function toCandidate(p: KakaoPlace): Candidate {
  return {
    place_id: p.id,
    place_name: p.place_name,
    category_name: p.category_name,
    address: p.address_name || null,
    road_address: p.road_address_name || null,
    lat: Number(p.y),
    lng: Number(p.x),
    place_url: p.place_url,
  }
}

export function classify(vendorName: string, places: KakaoPlace[]): Classified {
  if (places.length === 0) return { status: 'not_found', reason: '검색 결과 없음' }

  const escape = places.filter((p) => p.category_name.includes('방탈출'))
  if (escape.length === 0) {
    return {
      status: 'needs_review',
      candidates: places.slice(0, MAX_CANDIDATES).map(toCandidate),
      reason: '방탈출 분류 결과 없음',
    }
  }

  const target = normalizeName(vendorName)
  const exact = escape.filter((p) => normalizeName(p.place_name) === target)
  if (exact.length === 1) return { status: 'ok', pick: toCandidate(exact[0]), reason: '이름 일치' }

  const partial = escape.filter((p) => {
    const n = normalizeName(p.place_name)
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
