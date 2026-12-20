// 네이버 개발자센터 검색 > 지역 API 호출. Deno(Edge Function)와 Node(로컬 스크립트) 둘 다에서 돈다.
//   GET https://openapi.naver.com/v1/search/local.json?query=&display=5&start=1&sort=random
//   헤더 X-Naver-Client-Id / X-Naver-Client-Secret
//   display 는 최대 5, start 는 1 만 된다. 하루 호출 한도는 검색 API 합산 25,000회.

import type { NaverLocalItem } from './classify.ts'

const NAVER_LOCAL_URL = 'https://openapi.naver.com/v1/search/local.json'

export type NaverKeys = { clientId: string; clientSecret: string }

export async function searchLocal(keys: NaverKeys, query: string): Promise<NaverLocalItem[]> {
  const url = `${NAVER_LOCAL_URL}?${new URLSearchParams({ query, display: '5', start: '1', sort: 'random' })}`
  const res = await fetch(url, {
    headers: { 'X-Naver-Client-Id': keys.clientId, 'X-Naver-Client-Secret': keys.clientSecret },
  })
  if (!res.ok) throw new Error(`naver ${res.status}: ${(await res.text()).slice(0, 200)}`)
  const body = (await res.json()) as { items?: NaverLocalItem[] }
  return body.items ?? []
}

/** 이름으로 찾고, 없으면 "이름 지역"으로 한 번 더 */
export async function searchVendor(
  keys: NaverKeys,
  name: string,
  region: string | null | undefined,
  delayMs = 200,
): Promise<NaverLocalItem[]> {
  const first = await searchLocal(keys, name)
  if (first.length > 0 || !region) return first
  await new Promise((r) => setTimeout(r, delayMs))
  return searchLocal(keys, `${name} ${region}`)
}
