// geocode_vendors.ts 의 출력(markdown 표, UPDATE SQL)을 만드는 순수 함수. 테스트: scripts/geocode_vendors.test.ts

import type { Candidate, Classified } from '../supabase/functions/geocode-vendors/classify.ts'

export type VendorInput = { id: string; name: string; region: string | null }
export type VendorResult = { vendor: VendorInput; result: Classified } | { vendor: VendorInput; error: string }

const UUID = /^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$/i

export function assertVendors(raw: unknown): VendorInput[] {
  const list = Array.isArray(raw) ? raw : (raw as { vendors?: unknown })?.vendors
  if (!Array.isArray(list)) throw new Error('입력은 [{id, name, region}] 배열 또는 {vendors: [...]} 이어야 해요')
  return list.map((v, i) => {
    const o = v as Record<string, unknown>
    if (typeof o.id !== 'string' || !UUID.test(o.id)) throw new Error(`${i}번째 id 가 uuid 가 아니에요: ${String(o.id)}`)
    if (typeof o.name !== 'string' || !o.name.trim()) throw new Error(`${i}번째 name 이 비었어요`)
    return { id: o.id, name: o.name.trim(), region: typeof o.region === 'string' ? o.region : null }
  })
}

// ── SQL ─────────────────────────────────────────────────────────────

function lit(v: string | null): string {
  return v == null ? 'null' : `'${v.replace(/'/g, "''")}'`
}

function num(v: number | null): string {
  return v == null ? 'null' : v.toFixed(7)
}

/**
 * vendors 를 갱신하는 UPDATE SQL. 멱등:
 *   - ok        → geo_status <> 'ok' 인 행만 좌표를 채운다(이미 확정된 행·owner 가 고른 행은 덮지 않음)
 *   - needs_review → pending / needs_review / not_found 인 행만 후보를 갈아 끼운다
 *   - not_found → pending 인 행만 표시한다
 * 다시 돌려도 결과가 같고, 확정(ok)을 되돌리지 않는다.
 */
export function buildSql(results: VendorResult[], generatedAt: string): string {
  const lines: string[] = [
    '-- geocode_vendors.ts 가 만든 파일. 네이버 검색 > 지역 API 결과로 vendors 위치를 채운다 (sql/008 이후).',
    `-- 생성: ${generatedAt}`,
    '-- 멱등: 확정(ok)된 행은 덮지 않는다. 여러 번 돌려도 결과가 같다.',
    'begin;',
    '',
    '-- 008 은 카카오 기준 설명으로 적용됐다. D1 변경(네이버)에 맞춰 컬럼 설명만 고친다(멱등).',
    "comment on column public.vendors.geo_candidates is",
    "  'needs_review 일 때 네이버 지역 검색 후보 최대 3개: [{place_id(null), place_name, category_name, address, road_address, lat, lng, place_url}]';",
    "comment on column public.vendors.place_id is '장소 id. 네이버 지역 검색은 id 를 주지 않아 null';",
    "comment on column public.vendors.place_url is '업체 링크(네이버 지역 검색 link), 없으면 네이버 지도 검색 링크';",
    '',
  ]
  for (const r of results) {
    if ('error' in r) {
      lines.push(`-- 실패(건너뜀): ${r.vendor.name} — ${r.error.replace(/\n/g, ' ')}`, '')
      continue
    }
    const { vendor: v, result } = r
    lines.push(`-- ${v.name} (${v.region ?? '-'}) → ${result.status}: ${result.reason}`)
    if (result.status === 'ok') {
      const p = result.pick
      lines.push(
        'update public.vendors set',
        `  place_id = ${lit(p.place_id)}, place_url = ${lit(p.place_url)},`,
        `  address = ${lit(p.address)}, road_address = ${lit(p.road_address)},`,
        `  lat = ${num(p.lat)}, lng = ${num(p.lng)},`,
        `  geo_status = 'ok', geo_candidates = null, geocoded_at = now()`,
        `where id = '${v.id}' and geo_status <> 'ok';`,
      )
    } else if (result.status === 'needs_review') {
      lines.push(
        'update public.vendors set',
        `  geo_status = 'needs_review', geo_candidates = ${lit(JSON.stringify(result.candidates))}::jsonb, geocoded_at = now()`,
        `where id = '${v.id}' and geo_status in ('pending', 'needs_review', 'not_found');`,
      )
    } else {
      lines.push(
        `update public.vendors set geo_status = 'not_found', geo_candidates = null, geocoded_at = now()`,
        `where id = '${v.id}' and geo_status = 'pending';`,
      )
    }
    lines.push('')
  }
  lines.push('commit;', '')
  return lines.join('\n')
}

// ── markdown ────────────────────────────────────────────────────────

function cell(v: string | number | null | undefined): string {
  return v == null || v === '' ? '-' : String(v).replace(/\|/g, '\\|').replace(/\n/g, ' ')
}

function coord(c: Candidate): string {
  return c.lat == null || c.lng == null ? '좌표 없음' : `${c.lat.toFixed(6)}, ${c.lng.toFixed(6)}`
}

export function buildReport(results: VendorResult[], generatedAt: string): string {
  const ok = results.filter((r) => 'result' in r && r.result.status === 'ok')
  const review = results.filter((r) => 'result' in r && r.result.status === 'needs_review')
  const none = results.filter((r) => 'result' in r && r.result.status === 'not_found')
  const failed = results.filter((r) => 'error' in r)

  const out: string[] = [
    '# 지점 좌표 변환 결과 (네이버 검색 > 지역)',
    '',
    `생성 ${generatedAt} · 전체 ${results.length} · 확실 ${ok.length} · 애매 ${review.length} · 없음 ${none.length} · 실패 ${failed.length}`,
    '',
    `## 확실 (${ok.length})`,
    '',
    '| 지점 | 지역 | 검색된 이름 | 도로명 주소 | 좌표 | 링크 |',
    '|---|---|---|---|---|---|',
  ]
  for (const r of ok) {
    if (!('result' in r) || r.result.status !== 'ok') continue
    const p = r.result.pick
    out.push(`| ${cell(r.vendor.name)} | ${cell(r.vendor.region)} | ${cell(p.place_name)} | ${cell(p.road_address ?? p.address)} | ${coord(p)} | ${cell(p.place_url)} |`)
  }

  out.push('', `## 애매 — owner 확인 필요 (${review.length})`, '', '후보 번호를 골라 주세요. 고른 뒤 `sql/008_vendor_location_report.sql` 끝의 UPDATE 예시로 확정한다.', '')
  out.push('| 지점 | 지역 | 사유 | 후보 | 이름 | 분류 | 주소 | 좌표 |', '|---|---|---|---|---|---|---|---|')
  for (const r of review) {
    if (!('result' in r) || r.result.status !== 'needs_review') continue
    r.result.candidates.forEach((c, i) => {
      const head = i === 0 ? `${cell(r.vendor.name)} | ${cell(r.vendor.region)} | ${cell(r.result.reason)}` : ' | | '
      out.push(`| ${head} | ${i + 1} | ${cell(c.place_name)} | ${cell(c.category_name)} | ${cell(c.road_address ?? c.address)} | ${coord(c)} |`)
    })
  }

  out.push('', `## 없음 (${none.length})`, '')
  for (const r of none) out.push(`- ${r.vendor.name} (${r.vendor.region ?? '-'})`)

  if (failed.length) {
    out.push('', `## 실패 (${failed.length}) — SQL 에서 빠짐, 다시 돌리면 된다`, '')
    for (const r of failed) if ('error' in r) out.push(`- ${r.vendor.name}: ${r.error}`)
  }
  out.push('')
  return out.join('\n')
}
