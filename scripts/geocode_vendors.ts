// 지점 목록(JSON)을 네이버 검색 > 지역 API 로 좌표 변환하고, 결과 표(markdown)와 UPDATE SQL 을 만든다.
// DB 에는 직접 쓰지 않는다. 만든 SQL 은 Supabase MCP(또는 SQL 편집기)로 적용한다.
//
// 실행 (Node 22.6+ — .ts 를 그대로 돈다. Node 24 는 플래그 없이 된다)
//   NAVER_SEARCH_CLIENT_ID=<id> NAVER_SEARCH_CLIENT_SECRET=<secret> \
//     node scripts/geocode_vendors.ts <vendors.json> [--out out/geocode] [--limit N]
//
//   PowerShell:
//     $env:NAVER_SEARCH_CLIENT_ID='<id>'; $env:NAVER_SEARCH_CLIENT_SECRET='<secret>'; node scripts/geocode_vendors.ts <vendors.json>
//
// 입력: [{ "id": "<uuid>", "name": "키이스케이프 강남점", "region": "강남" }, ...]  (또는 { "vendors": [...] })
// 출력(--out 폴더, 기본 out/geocode — .gitignore 됨):
//   report.md   확실 / 애매(후보 최대 3개·주소) / 없음 / 실패 표
//   update.sql  vendors 갱신 SQL (멱등, 확정된 행은 덮지 않음)
//   raw.json    지점별 네이버 응답 원본(다시 판정할 때 --fixture 로 넣을 수 있다)
//
// 키 없이 확인: --fixture <raw.json>  네이버를 부르지 않고 저장된 응답으로 판정만 다시 한다.
// 키는 환경 변수에서만 읽는다. 파일·인자로 받지 않는다.

import { readFileSync, writeFileSync, mkdirSync } from 'node:fs'
import { join } from 'node:path'
import { classify, type NaverLocalItem } from '../supabase/functions/geocode-vendors/classify.ts'
import { searchVendor } from '../supabase/functions/geocode-vendors/naver.ts'
import { assertVendors, buildReport, buildSql, type VendorResult } from './geocode_output.ts'

const DELAY_MS = 200 // 초당 5건 정도. 하루 한도(25,000)에 비해 지점 수십 개는 여유

function parseArgs(argv: string[]) {
  const pos: string[] = []
  const opt: Record<string, string> = {}
  for (let i = 0; i < argv.length; i++) {
    const a = argv[i]
    if (a.startsWith('--')) opt[a.slice(2)] = argv[++i] ?? ''
    else pos.push(a)
  }
  return { pos, opt }
}

const { pos, opt } = parseArgs(process.argv.slice(2))
if (!pos[0]) {
  console.error('사용법: node scripts/geocode_vendors.ts <vendors.json> [--out out/geocode] [--limit N] [--fixture raw.json]')
  process.exit(2)
}

let vendors = assertVendors(JSON.parse(readFileSync(pos[0], 'utf8').replace(/^﻿/, '')))
const limit = Number(opt.limit ?? 0)
if (limit > 0) vendors = vendors.slice(0, limit)
const outDir = opt.out ?? join('out', 'geocode')

const fixture: Record<string, NaverLocalItem[]> | null = opt.fixture
  ? JSON.parse(readFileSync(opt.fixture, 'utf8'))
  : null

const clientId = process.env.NAVER_SEARCH_CLIENT_ID
const clientSecret = process.env.NAVER_SEARCH_CLIENT_SECRET
if (!fixture && (!clientId || !clientSecret)) {
  console.error('NAVER_SEARCH_CLIENT_ID / NAVER_SEARCH_CLIENT_SECRET 환경 변수가 필요해요 (네이버 개발자센터 > 내 애플리케이션 > 검색 API)')
  process.exit(2)
}

const raw: Record<string, NaverLocalItem[]> = {}
const results: VendorResult[] = []

for (const [i, v] of vendors.entries()) {
  try {
    const items = fixture
      ? (fixture[v.id] ?? fixture[v.name] ?? [])
      : await searchVendor({ clientId: clientId!, clientSecret: clientSecret! }, v.name, v.region, DELAY_MS)
    raw[v.id] = items
    const result = classify(v.name, items)
    results.push({ vendor: v, result })
    console.log(`[${i + 1}/${vendors.length}] ${v.name} → ${result.status} (${result.reason})`)
  } catch (e) {
    results.push({ vendor: v, error: (e as Error).message })
    console.log(`[${i + 1}/${vendors.length}] ${v.name} → 실패: ${(e as Error).message}`)
  }
  if (!fixture) await new Promise((r) => setTimeout(r, DELAY_MS))
}

const at = new Date().toISOString()
mkdirSync(outDir, { recursive: true })
writeFileSync(join(outDir, 'report.md'), buildReport(results, at))
writeFileSync(join(outDir, 'update.sql'), buildSql(results, at))
if (!fixture) writeFileSync(join(outDir, 'raw.json'), JSON.stringify(raw, null, 2))

const count = (s: string) => results.filter((r) => 'result' in r && r.result.status === s).length
console.log(
  `\n확실 ${count('ok')} · 애매 ${count('needs_review')} · 없음 ${count('not_found')} · 실패 ${results.filter((r) => 'error' in r).length}`,
)
console.log(`→ ${join(outDir, 'report.md')}\n→ ${join(outDir, 'update.sql')}`)
