# -*- coding: utf-8 -*-
"""content-item-model 契约静态检查"""
import json
import re
from pathlib import Path

root = Path('.')
errors = []
oks = []

# 1 package name
app = (root / 'AppScope/app.json5').read_text(encoding='utf-8')
us = (root / 'entry/src/main/ets/data/UserStore.ets').read_text(encoding='utf-8')
if 'cn.huanghe.memory' not in app:
    errors.append('app.json5 bundleName != cn.huanghe.memory')
else:
    oks.append('bundleName cn.huanghe.memory')
if 'com.example.huanghememory' in app or 'com.example.huanghememory' in us:
    errors.append('legacy com.example.huanghememory still present')
if "const BUNDLE_NAME: string = 'cn.huanghe.memory'" not in us:
    errors.append('UserStore BUNDLE_NAME not cn.huanghe.memory')
else:
    oks.append('UserStore BUNDLE_NAME ok')

# 2 ContentRef + relics in model
site_model = (root / 'entry/src/main/ets/model/Site.ets').read_text(encoding='utf-8')
for needle in ['ContentKind', 'ContentRef', 'SiteRelic', 'contentKey', 'siteRef', 'relicRef']:
    if needle not in site_model:
        errors.append(f'Site.ets missing {needle}')
    else:
        oks.append(f'Site.ets has {needle}')

# 3 BackupPackage fields
for needle in ['progresses: ProgressEntry[]', 'graph: KnowledgeGraphSnapshot', 'buildGraphSnapshot']:
    if needle not in us:
        errors.append(f'UserStore missing {needle}')
    else:
        oks.append(f'UserStore has {needle}')

# 4 sites.json relics
data = json.loads((root / 'entry/src/main/resources/rawfile/sites.json').read_text(encoding='utf-8'))
sites = data['sites']
ids = []
missing = 0
for s in sites:
    rel = s.get('relics') or []
    if len(rel) < 2:
        missing += 1
    for r in rel:
        ids.append(r.get('id', ''))
        if not r.get('name'):
            errors.append(f"empty relic name in {s['id']}")
        if r.get('siteId') != s.get('id'):
            errors.append(f"relic {r.get('id')} siteId mismatch")
if missing:
    errors.append(f'{missing} sites with <2 relics')
else:
    oks.append(f'all {len(sites)} sites have >=2 relics')
if len(ids) != len(set(ids)):
    errors.append('duplicate relic ids')
else:
    oks.append(f'{len(ids)} unique relic ids')

# 5 API signatures used by pages
for needle in ['async addFav(ref: ContentRef', 'async saveNote(ref: ContentRef',
               'async getFav(ref: ContentRef', 'async removeFav(ref: ContentRef']:
    if needle not in us:
        errors.append(f'UserStore API missing: {needle}')
    else:
        oks.append(f'API {needle.split("(")[0]} ok')

print('OK:')
for o in oks:
    print(' ', o)
if errors:
    print('FAIL:')
    for e in errors:
        print(' ', e)
    raise SystemExit(1)
print('ALL CONTRACT CHECKS PASSED')
