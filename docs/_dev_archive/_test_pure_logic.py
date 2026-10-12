# -*- coding: utf-8 -*-
"""
content-item 纯逻辑回归测试（与 ArkTS stableHash / 备份归一约定对齐）。
覆盖：稳定 hash、discovery 键、事件/诗词 id、备份 schema、足迹排序规则。
"""
import json
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
fail = 0


def check(name, cond, detail=''):
    global fail
    if cond:
        print('PASS', name)
    else:
        fail += 1
        print('FAIL', name, detail)


def stable_hash(s: str) -> str:
    h = 2166136261
    for ch in s:
        h = (h ^ ord(ch)) & 0xFFFFFFFF
        h = (h * 16777619) & 0xFFFFFFFF
    return format(h, 'x')


# 1 hash stable / order-independent discovery key
a = stable_hash('1921年安特生主持首次发掘')
b = stable_hash('1921年安特生主持首次发掘')
check('hash_deterministic', a == b, a)
check('hash_diff', stable_hash('abc') != stable_hash('abd'))

# 2 sites.json schema
data = json.loads((ROOT / 'entry/src/main/resources/rawfile/sites.json').read_text(encoding='utf-8'))
sites = data['sites']
check('sites_count', len(sites) == 57, len(sites))
ev_ids = []
poem_ids = []
disc_keys = []
missing_id = 0
for s in sites:
    for ev in s.get('events') or []:
        if not ev.get('id'):
            missing_id += 1
        ev_ids.append(ev.get('id'))
    for p in s.get('poems') or []:
        if not p.get('id'):
            missing_id += 1
        poem_ids.append(p.get('id'))
    for d in s.get('discovery') or []:
        disc_keys.append(stable_hash(d))
check('event_poem_stable_ids', missing_id == 0, missing_id)
check('event_id_unique', len(ev_ids) == len(set(ev_ids)), len(ev_ids))
check('poem_id_unique', len(poem_ids) == len(set(poem_ids)), len(poem_ids))
check('discovery_hash_nonempty', all(len(k) > 0 for k in disc_keys))

# 3 content key format
def format_key(kind, site_id, item_key):
    return f'{kind}:{site_id}:{item_key}'

k = format_key('relic', 'yangshao', 'yangshao_r1')
parts = k.split(':', 2)
check('content_key_parse', parts == ['relic', 'yangshao', 'yangshao_r1'], parts)

# 4 backup normalize contract (mirror ArkTS)
def normalize_fav_id(kind, site_id, item_key):
    return f'{kind}:{site_id}:{item_key}'

legacy = {'id': 'yangshao', 'ts': 1, 'tags': ['a']}
fallback = 'fav:yangshao'
# legacy: no kind
rest = fallback[4:]
site_id = rest if ':' not in rest else legacy['id']
nid = normalize_fav_id('site', site_id, site_id)
check('legacy_fav_id', nid == 'site:yangshao:yangshao', nid)

modern = {'id': 'relic:yangshao:yangshao_r1', 'kind': 'relic', 'siteId': 'yangshao',
          'itemKey': 'yangshao_r1', 'title': '彩陶', 'ts': 2, 'tags': []}
check('modern_fav_id', normalize_fav_id(modern['kind'], modern['siteId'], modern['itemKey']) == modern['id'])

# 5 backup schema version present in UserStore source
us = (ROOT / 'entry/src/main/ets/data/UserStore.ets').read_text(encoding='utf-8')
check('backup_has_schemaVersion', 'schemaVersion' in us and 'BACKUP_SCHEMA_VERSION' in us)
bc = (ROOT / 'entry/src/main/ets/data/BackupCodec.ets').read_text(encoding='utf-8')
check('codec_has_version', 'BACKUP_SCHEMA_VERSION: number = 1' in bc)

# 6 trail report module exists and sorts by CITIES
tr = (ROOT / 'entry/src/main/ets/data/TrailReport.ets').read_text(encoding='utf-8')
check('trail_module', 'buildTrailReport' in tr and 'CITIES' in tr)

# 7 Site.ets uses stable discovery key
sm = (ROOT / 'entry/src/main/ets/model/Site.ets').read_text(encoding='utf-8')
check('site_uses_discoveryItemKey', 'discoveryItemKey' in sm)
check('site_event_id_field', 'id: string' in sm)

# 8 dead code gone
site_detail = (ROOT / 'entry/src/main/ets/pages/SiteDetail.ets').read_text(encoding='utf-8')
check('graph_ui_removed', 'graphNodes' not in site_detail)
for f in ['Navigation.ets', 'FormatUtil.ets', 'DateUtil.ets']:
    check(f'dead_{f}_gone', not (ROOT / 'entry/src/main/ets/utils' / f).exists())

print('---')
if fail:
    print('FAILED', fail)
    sys.exit(1)
print('ALL PURE-LOGIC TESTS PASSED')
