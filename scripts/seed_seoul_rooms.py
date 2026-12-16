#!/usr/bin/env python3
"""
서울 방탈출 지점·테마·포스터 일괄 등록 (멱등)

데이터: seed/seoul_rooms_2026-12.json (공식 사이트에서 모은 지점·테마·포스터 URL)

하는 일
  1. vendors / rooms 를 전부 읽어 이미 있는 지점·테마를 건너뛴다.
     비교는 대소문자·로마 숫자(Ⅲ→3)·괄호 안 병기·공백·문장부호·끝의 "점"을 무시한다.
  2. 없는 지점을 넣는다 (created_by = 소유자 계정).
  3. 없는 테마마다 포스터를 받아 room-posters 버킷의 <room_id>/<epoch_ms>.<png|jpg> 에 올리고
     poster_path 를 채워 rooms 에 넣는다.
  4. 이 스크립트가 만든 테마(id 가 결정적 UUID 와 같은 행) 중 포스터가 빠진 것만 포스터를 채운다.
     (fallback SQL 로 행만 먼저 넣은 경우 이어서 포스터를 붙이기 위함)
     이 스크립트가 만들지 않은 기존 행은 절대 수정·삭제하지 않는다.

id 는 uuid5(지점/테마 정규화 이름) 로 고정이라 몇 번을 돌려도 같은 행을 가리킨다.

환경 변수 (값은 출력하지 않는다)
  SUPABASE_URL               https://<ref>.supabase.co
  SUPABASE_SERVICE_ROLE_KEY  service_role 또는 sb_secret_ 키. RLS 를 우회하므로 created_by 를 직접 넣는다.
  SEED_OWNER_ID              (선택) 기본 f8875a0a-3911-431b-a8bf-6b92077be264

사용
  python scripts/seed_seoul_rooms.py --dry-run        # 포스터 URL 확인 + 넣을 목록만 출력 (DB 키 없으면 중복 비교 생략)
  python scripts/seed_seoul_rooms.py                  # 실제 등록
  python scripts/seed_seoul_rooms.py --verify         # 등록 결과·포스터 파일 대조
  python scripts/seed_seoul_rooms.py --sql-out sql/007_seed_seoul_rooms.sql   # 포스터 없이 행만 넣는 SQL 생성
"""
from __future__ import annotations

import argparse
import io
import json
import os
import re
import sys
import time
import urllib.error
import urllib.parse
import urllib.request
import uuid
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
DEFAULT_DATA = ROOT / 'seed' / 'seoul_rooms_2026-12.json'
DEFAULT_OWNER = 'f8875a0a-3911-431b-a8bf-6b92077be264'
BUCKET = 'room-posters'
# 결정적 id 용 네임스페이스 (바꾸면 멱등성이 깨진다)
NS = uuid.UUID('6f1d3c1e-6b0e-4c55-9a43-5e7c0b9d2a11')
UA = 'Mozilla/5.0 (escape-log seed script)'
REQUEST_GAP_SEC = 0.5  # 브랜드 사이트 요청 간격

ROMAN = str.maketrans({'Ⅰ': '1', 'Ⅱ': '2', 'Ⅲ': '3', 'Ⅳ': '4', 'Ⅴ': '5',
                       'Ⅵ': '6', 'Ⅶ': '7', 'Ⅷ': '8', 'Ⅸ': '9', 'Ⅹ': '10'})


def norm(s: str) -> str:
    """표기 차이 무시: 로마 숫자(Ⅲ→3), 대소문자, 괄호 안 병기, 공백·문장부호, 끝의 '점'"""
    s = (s or '').translate(ROMAN).lower()
    s = re.sub(r'\([^)]*\)', '', s)
    s = re.sub(r'[^0-9a-z가-힣\u4e00-\u9fff]', '', s)
    return re.sub(r'점$', '', s)


def vendor_uuid(name: str) -> str:
    return str(uuid.uuid5(NS, 'vendor:' + norm(name)))


def room_uuid(vendor_name: str, theme: str) -> str:
    return str(uuid.uuid5(NS, 'room:' + norm(vendor_name) + '/' + norm(theme)))


def sql_quote(s: str) -> str:
    return "'" + s.replace("'", "''") + "'"


# ---------------------------------------------------------------- HTTP

class Supabase:
    def __init__(self, url: str, key: str):
        self.url = url.rstrip('/')
        self.key = key

    def _headers(self, extra=None):
        h = {'apikey': self.key}
        if self.key.startswith('eyJ'):  # 레거시 JWT 키만 Bearer 로 보낸다
            h['Authorization'] = 'Bearer ' + self.key
        if extra:
            h.update(extra)
        return h

    def _req(self, method, path, body=None, headers=None):
        req = urllib.request.Request(self.url + path, data=body, method=method,
                                     headers=self._headers(headers))
        try:
            with urllib.request.urlopen(req, timeout=60) as r:
                data = r.read()
                return r.status, data
        except urllib.error.HTTPError as e:
            return e.code, e.read()

    def select_all(self, table, cols):
        out, start, size = [], 0, 1000
        while True:
            st, data = self._req('GET', f'/rest/v1/{table}?select={cols}&order=id',
                                 headers={'Range': f'{start}-{start + size - 1}'})
            if st not in (200, 206):
                raise RuntimeError(f'{table} 조회 실패 {st}: {data[:300]!r}')
            rows = json.loads(data)
            out += rows
            if len(rows) < size:
                return out
            start += size

    def insert(self, table, row):
        st, data = self._req('POST', f'/rest/v1/{table}', json.dumps(row).encode(),
                             {'Content-Type': 'application/json', 'Prefer': 'return=representation'})
        if st not in (200, 201):
            raise RuntimeError(f'{table} insert 실패 {st}: {data[:300]!r}')
        return json.loads(data)[0]

    def update(self, table, row_id, patch):
        st, data = self._req('PATCH', f'/rest/v1/{table}?id=eq.{row_id}', json.dumps(patch).encode(),
                             {'Content-Type': 'application/json', 'Prefer': 'return=representation'})
        if st not in (200, 204):
            raise RuntimeError(f'{table} update 실패 {st}: {data[:300]!r}')

    def upload(self, path, content, ctype):
        st, data = self._req('POST', f'/storage/v1/object/{BUCKET}/{path}', content,
                             {'Content-Type': ctype, 'x-upsert': 'false', 'cache-control': '3600'})
        if st not in (200, 201):
            raise RuntimeError(f'업로드 실패 {st}: {data[:300]!r}')

    def remove(self, path):
        self._req('DELETE', f'/storage/v1/object/{BUCKET}/{path}')

    def public_url(self, path):
        return f'{self.url}/storage/v1/object/public/{BUCKET}/{urllib.parse.quote(path)}'


def http_get(url: str) -> bytes:
    req = urllib.request.Request(url, headers={'User-Agent': UA})
    with urllib.request.urlopen(req, timeout=60) as r:
        return r.read()


def head_ok(url: str) -> bool:
    try:
        req = urllib.request.Request(url, method='HEAD', headers={'User-Agent': UA})
        with urllib.request.urlopen(req, timeout=30) as r:
            return r.status == 200
    except Exception:
        return False


def to_png_or_jpg(raw: bytes) -> tuple[bytes, str, str]:
    """(bytes, ext, content-type). png/jpg 는 그대로, 그 외(webp 등)는 png 로 바꾼다."""
    if raw[:8] == b'\x89PNG\r\n\x1a\n':
        return raw, 'png', 'image/png'
    if raw[:3] == b'\xff\xd8\xff':
        return raw, 'jpg', 'image/jpeg'
    try:
        from PIL import Image  # webp 변환에만 필요
    except ImportError as e:
        raise RuntimeError('png/jpg 가 아닌 포스터는 Pillow 가 있어야 변환할 수 있다') from e
    im = Image.open(io.BytesIO(raw))
    buf = io.BytesIO()
    im.save(buf, 'PNG', optimize=True)
    return buf.getvalue(), 'png', 'image/png'


# ---------------------------------------------------------------- main

def load(path):
    data = json.loads(Path(path).read_text(encoding='utf-8'))
    return data['vendors']


def write_sql(vendors, owner, out):
    lines = [
        '-- 서울 방탈출 지점·테마 일괄 등록 (포스터 없이 행만). 생성: scripts/seed_seoul_rooms.py --sql-out',
        '-- 멱등: 같은 이름(대소문자·로마 숫자·괄호 병기·공백·문장부호·끝의 "점" 무시)의 지점/테마가 있으면 건너뛴다.',
        '-- 포스터는 이 SQL 뒤에 scripts/seed_seoul_rooms.py 를 돌리면 이 SQL 로 만든 행에만 붙는다.',
        '',
        'create or replace function pg_temp.seed_norm(s text) returns text language sql immutable as $$',
        "  select regexp_replace(regexp_replace(regexp_replace(lower(translate(coalesce(s, ''), 'ⅠⅡⅢⅣⅤⅥⅦⅧⅨ', '123456789')),",
        "    '\\([^)]*\\)', '', 'g'), '[^0-9a-z가-힣一-鿿]', '', 'g'), '점$', '')",
        '$$;',
        '',
        'begin;',
        '',
    ]
    for v in vendors:
        vid = vendor_uuid(v['name'])
        lines.append(f"-- {v['name']} ({v['region']})")
        lines.append(
            'insert into public.vendors (id, name, region, created_by)\n'
            f"select {sql_quote(vid)}::uuid, {sql_quote(v['name'])}, {sql_quote(v['region'])}, {sql_quote(owner)}::uuid\n"
            f"where not exists (select 1 from public.vendors where pg_temp.seed_norm(name) = pg_temp.seed_norm({sql_quote(v['name'])}));")
        for t in v['themes']:
            rid = room_uuid(v['name'], t['name'])
            lines.append(
                'insert into public.rooms (id, vendor_id, theme_name, created_by)\n'
                f"select {sql_quote(rid)}::uuid, vv.id, {sql_quote(t['name'])}, {sql_quote(owner)}::uuid\n"
                'from (select id from public.vendors\n'
                f"      where pg_temp.seed_norm(name) = pg_temp.seed_norm({sql_quote(v['name'])})\n"
                f"      order by (id = {sql_quote(vid)}::uuid) desc, created_at limit 1) vv\n"
                'where not exists (select 1 from public.rooms r where r.vendor_id = vv.id\n'
                f"                  and pg_temp.seed_norm(r.theme_name) = pg_temp.seed_norm({sql_quote(t['name'])}));")
        lines.append('')
    lines += ['commit;', '']
    Path(out).write_text('\n'.join(lines), encoding='utf-8')
    print(f'SQL 생성: {out}')


def sniff_ext(url: str) -> str:
    """앞 16바이트로 이미지 형식 판별 (Edge Function 은 변환하지 않으므로 원본 형식 그대로 저장)"""
    req = urllib.request.Request(url, headers={'User-Agent': UA, 'Range': 'bytes=0-15'})
    with urllib.request.urlopen(req, timeout=60) as r:
        b = r.read(16)
    if b[:8] == b'\x89PNG\r\n\x1a\n':
        return 'png'
    if b[:3] == b'\xff\xd8\xff':
        return 'jpg'
    if b[:4] == b'RIFF' and b[8:12] == b'WEBP':
        return 'webp'
    raise RuntimeError(f'알 수 없는 이미지 형식: {url}')


def write_edge(vendors, out):
    tpl = Path(__file__).resolve().parent / 'seed_room_posters.template.ts'
    base = int(time.time() * 1000)
    items = []
    for v in vendors:
        for t in v['themes']:
            if not t.get('poster_url'):
                continue
            rid = room_uuid(v['name'], t['name'])
            ext = sniff_ext(t['poster_url'])
            time.sleep(REQUEST_GAP_SEC)
            items.append(dict(room_id=rid, theme=f"{v['name']} / {t['name']}", poster_url=t['poster_url'],
                              path=f'{rid}/{base + len(items)}.{ext}'))
    body = tpl.read_text(encoding='utf-8').replace(
        '/*__MANIFEST__*/[]', json.dumps(items, ensure_ascii=False, indent=2))
    Path(out).parent.mkdir(parents=True, exist_ok=True)
    Path(out).write_text(body, encoding='utf-8')
    print(f'Edge Function 생성: {out} (포스터 {len(items)}개)')


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument('--data', default=str(DEFAULT_DATA))
    ap.add_argument('--dry-run', action='store_true')
    ap.add_argument('--verify', action='store_true')
    ap.add_argument('--sql-out')
    ap.add_argument('--edge-out', help='포스터 업로드용 Edge Function(index.ts) 생성 경로')
    a = ap.parse_args()
    sys.stdout.reconfigure(encoding='utf-8')

    vendors = load(a.data)
    owner = os.environ.get('SEED_OWNER_ID', DEFAULT_OWNER)

    if a.sql_out:
        write_sql(vendors, owner, a.sql_out)
        return
    if a.edge_out:
        write_edge(vendors, a.edge_out)
        return

    url, key = os.environ.get('SUPABASE_URL'), os.environ.get('SUPABASE_SERVICE_ROLE_KEY')
    sb = Supabase(url, key) if url and key else None
    if not sb and not a.dry_run:
        sys.exit('SUPABASE_URL / SUPABASE_SERVICE_ROLE_KEY 가 필요하다 (--dry-run 은 없이도 된다)')

    if a.verify:
        return verify(sb, vendors)

    ex_vendors = sb.select_all('vendors', 'id,name,region,created_by,created_at') if sb else []
    ex_rooms = sb.select_all('rooms', 'id,vendor_id,theme_name,poster_path') if sb else []
    # 같은 이름이 여럿이면 이 시드의 결정적 id → 가장 먼저 만든 행 순으로 고른다 (fallback SQL 과 같은 규칙)
    vendor_by_norm = {}
    for r in sorted(ex_vendors, key=lambda r: (r['id'] != vendor_uuid(r['name']), r['created_at'])):
        vendor_by_norm.setdefault(norm(r['name']), r)
    room_by_key = {(r['vendor_id'], norm(r['theme_name'])): r for r in ex_rooms}

    stat = dict(vendor_new=0, vendor_dup=0, room_new=0, room_dup=0, poster_new=0,
                poster_fail=0, poster_none=0, poster_resumed=0)
    fails = []

    for v in vendors:
        vid_det = vendor_uuid(v['name'])
        hit = vendor_by_norm.get(norm(v['name']))
        if hit:
            vid = hit['id']
            if vid != vid_det:
                stat['vendor_dup'] += 1
                print(f"[지점 중복] {v['name']} → 기존 '{hit['name']}' 사용")
        else:
            vid = vid_det
            stat['vendor_new'] += 1
            print(f"[지점 추가] {v['name']} ({v['region']})")
            if not a.dry_run:
                row = sb.insert('vendors', dict(id=vid, name=v['name'], region=v['region'], created_by=owner))
                vendor_by_norm[norm(v['name'])] = row

        for t in v['themes']:
            rid_det = room_uuid(v['name'], t['name'])
            ex = room_by_key.get((vid, norm(t['name'])))
            if ex and not (ex['id'] == rid_det and not ex.get('poster_path') and t.get('poster_url')):
                if ex['id'] != rid_det:
                    stat['room_dup'] += 1
                    print(f"  [테마 중복] {t['name']}")
                continue
            resume = ex is not None
            rid = rid_det
            if not resume:
                stat['room_new'] += 1
            label = '포스터 보충' if resume else '테마 추가'

            poster_path, content = None, None
            if t.get('poster_url'):
                try:
                    raw = http_get(t['poster_url'])
                    time.sleep(REQUEST_GAP_SEC)
                    content, ext, ctype = to_png_or_jpg(raw)
                    poster_path = f'{rid}/{int(time.time() * 1000)}.{ext}'
                except Exception as e:  # noqa: BLE001
                    stat['poster_fail'] += 1
                    fails.append((v['name'], t['name'], str(e)[:120]))
                    print(f"  [포스터 실패] {t['name']}: {str(e)[:120]}")
            else:
                stat['poster_none'] += 1

            print(f"  [{label}] {t['name']}" + (f'  poster={len(content)//1024}KB' if content else ''))
            if a.dry_run:
                if content:
                    stat['poster_new'] += 1
                continue

            if content:
                sb.upload(poster_path, content, ctype)
            try:
                if resume:
                    if poster_path:
                        sb.update('rooms', rid, dict(poster_path=poster_path))
                        stat['poster_resumed'] += 1
                else:
                    row = sb.insert('rooms', dict(id=rid, vendor_id=vid, theme_name=t['name'],
                                                  poster_path=poster_path, created_by=owner))
                    room_by_key[(vid, norm(t['name']))] = row
            except Exception:
                if poster_path:
                    sb.remove(poster_path)
                raise
            if poster_path:
                stat['poster_new'] += 1

    print('\n== 결과', '(dry-run)' if a.dry_run else '')
    for k, val in stat.items():
        print(f'  {k}: {val}')
    for f in fails:
        print('  포스터 실패:', *f)


def verify(sb, vendors):
    ex_vendors = sb.select_all('vendors', 'id,name,region,created_by')
    ex_rooms = sb.select_all('rooms', 'id,vendor_id,theme_name,poster_path,created_by')
    vids = {vendor_uuid(v['name']) for v in vendors}
    rids = {room_uuid(v['name'], t['name']) for v in vendors for t in v['themes']}
    seeded_v = [r for r in ex_vendors if r['id'] in vids]
    seeded_r = [r for r in ex_rooms if r['id'] in rids]
    print(f'전체 vendors {len(ex_vendors)} / rooms {len(ex_rooms)}')
    print(f'이 시드가 만든 vendors {len(seeded_v)} / rooms {len(seeded_r)}')
    with_poster = [r for r in seeded_r if r.get('poster_path')]
    bad_fmt = [r for r in with_poster
               if not re.fullmatch(re.escape(r['id']) + r'/\d{13}\.(png|jpg)', r['poster_path'])]
    missing = [r for r in with_poster if not head_ok(sb.public_url(r['poster_path']))]
    print(f'포스터 경로 있음 {len(with_poster)} / 형식 불일치 {len(bad_fmt)} / 파일 없음 {len(missing)}')
    for r in bad_fmt + missing:
        print('  문제:', r['theme_name'], r['poster_path'])
    # 앱 검색(searchRooms)과 같은 방식: 지점명·테마명·지역 부분일치
    vmap = {v['id']: v for v in ex_vendors}
    for q in ['키이스케이프', '던전', '넥스트에디션', '제로월드', '룸즈에이', '단편선', '판타스트릭', '건대', '대학로']:
        n = sum(1 for r in ex_rooms
                if q.lower() in (vmap.get(r['vendor_id'], {}).get('name', '') or '').lower()
                or q.lower() in r['theme_name'].lower()
                or q.lower() in (vmap.get(r['vendor_id'], {}).get('region', '') or '').lower())
        print(f'  검색 "{q}": {n}건')
    owner_bad = [r for r in seeded_v + seeded_r if r.get('created_by') != os.environ.get('SEED_OWNER_ID', DEFAULT_OWNER)]
    print(f'created_by 불일치 {len(owner_bad)}')


if __name__ == '__main__':
    main()
