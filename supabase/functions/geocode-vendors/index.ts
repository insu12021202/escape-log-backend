// 지점(vendors)에 네이버 지역 검색으로 좌표를 채운다. — sql/008_vendor_location.sql 이후
//
// ※ 이번 1단계는 이 함수를 배포하지 않는다. 일괄 변환은 로컬 스크립트(scripts/geocode_vendors.ts)로 돌려
//   UPDATE SQL 을 만들고, 그 SQL 을 Supabase MCP 로 적용한다. 이 함수는 2단계(새 지점 보충)용으로 같은 규칙을 둔다.
//
// 동작
//   - geo_status 가 대상 상태(기본 pending)인 지점마다 "{name}" 으로 검색, 결과가 없으면 "{name} {region}" 으로 한 번 더.
//   - classify.ts 규칙으로 ok / needs_review(후보 최대 3개) / not_found 를 정한다.
//   - 기본은 미리보기(쓰지 않음). ?apply=1 일 때만 vendors 를 갱신한다.
//   - ?status=pending,not_found  대상 상태(쉼표 구분, 기본 pending). ok 는 대상으로 받지 않는다(확정값을 덮지 않는다).
//   - ?limit=N  처리 개수 제한.
//
// 호출 권한: Authorization: Bearer <SUPABASE_SERVICE_ROLE_KEY> 만 받는다.
// 환경 변수: SUPABASE_URL, SUPABASE_SERVICE_ROLE_KEY (기본값), NAVER_SEARCH_CLIENT_ID, NAVER_SEARCH_CLIENT_SECRET (secret)

import { createClient } from 'npm:@supabase/supabase-js@2'
import { classify } from './classify.ts'
import { searchVendor } from './naver.ts'

const DELAY_MS = 200
const ALLOWED_STATUS = new Set(['pending', 'needs_review', 'not_found'])

type Vendor = { id: string; name: string; region: string; geo_status: string }

const sleep = (ms: number) => new Promise((r) => setTimeout(r, ms))

function json(status: number, body: unknown) {
  return new Response(JSON.stringify(body, null, 2), {
    status,
    headers: { 'content-type': 'application/json; charset=utf-8' },
  })
}

Deno.serve(async (req) => {
  const serviceKey = Deno.env.get('SUPABASE_SERVICE_ROLE_KEY') ?? ''
  if (!serviceKey || req.headers.get('authorization') !== `Bearer ${serviceKey}`) {
    return json(401, { error: 'service_role 키로만 호출할 수 있어요' })
  }
  const clientId = Deno.env.get('NAVER_SEARCH_CLIENT_ID')
  const clientSecret = Deno.env.get('NAVER_SEARCH_CLIENT_SECRET')
  if (!clientId || !clientSecret) return json(500, { error: 'NAVER_SEARCH_CLIENT_ID / NAVER_SEARCH_CLIENT_SECRET secret 이 없어요' })

  const params = new URL(req.url).searchParams
  const apply = params.get('apply') === '1'
  const statuses = (params.get('status') ?? 'pending').split(',').map((s) => s.trim()).filter((s) => ALLOWED_STATUS.has(s))
  const limit = Number(params.get('limit') ?? '0')
  if (statuses.length === 0) return json(400, { error: 'status 는 pending, needs_review, not_found 중에서' })

  const db = createClient(Deno.env.get('SUPABASE_URL')!, serviceKey, { auth: { persistSession: false } })
  let q = db.from('vendors').select('id, name, region, geo_status').in('geo_status', statuses).order('name')
  if (limit > 0) q = q.limit(limit)
  const { data: vendors, error } = await q
  if (error) return json(500, { error: error.message })

  const summary = { apply, total: vendors.length, ok: 0, needs_review: 0, not_found: 0, failed: 0, rows: [] as unknown[] }

  for (const v of vendors as Vendor[]) {
    try {
      const items = await searchVendor({ clientId, clientSecret }, v.name, v.region, DELAY_MS)
      const r = classify(v.name, items)
      summary[r.status]++
      const now = new Date().toISOString()
      const patch =
        r.status === 'ok'
          ? {
              geo_status: 'ok',
              place_id: r.pick.place_id,
              address: r.pick.address,
              road_address: r.pick.road_address,
              lat: r.pick.lat,
              lng: r.pick.lng,
              place_url: r.pick.place_url,
              geo_candidates: null,
              geocoded_at: now,
            }
          : { geo_status: r.status, geo_candidates: r.status === 'needs_review' ? r.candidates : null, geocoded_at: now }

      if (apply) {
        // 확정값(ok)은 덮지 않는다
        const { error: upErr } = await db.from('vendors').update(patch).eq('id', v.id).neq('geo_status', 'ok')
        if (upErr) throw new Error(upErr.message)
      }
      summary.rows.push({ vendor: v.name, region: v.region, ...r })
    } catch (e) {
      summary.failed++
      summary.rows.push({ vendor: v.name, region: v.region, status: 'failed', reason: (e as Error).message })
    }
    await sleep(DELAY_MS)
  }

  return json(200, summary)
})
