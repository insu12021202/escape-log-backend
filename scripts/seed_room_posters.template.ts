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
const MANIFEST: Item[] = /*__MANIFEST__*/[]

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
