# -*- coding: utf-8 -*-
"""为 sites.json 事件/诗词写入稳定 id（FNV-1a，与 ArkTS stableHash 一致）"""
import json
from pathlib import Path


def stable_hash(s: str) -> str:
    h = 2166136261
    for ch in s:
        h = (h ^ ord(ch)) & 0xFFFFFFFF
        h = (h * 16777619) & 0xFFFFFFFF
    return format(h, 'x')


path = Path(r'C:\Users\A\Desktop\harmony_huanghe\entry\src\main\resources\rawfile\sites.json')
data = json.loads(path.read_text(encoding='utf-8'))
n_ev = n_poem = 0
for s in data['sites']:
    sid = s['id']
    for ev in s.get('events') or []:
        if not ev.get('id'):
            ev['id'] = stable_hash(f"{sid}|{ev.get('year','')}|{ev.get('title','')}")
            n_ev += 1
    for p in s.get('poems') or []:
        if not p.get('id'):
            p['id'] = stable_hash(f"{sid}|{p.get('title','')}|{p.get('author','')}")
            n_poem += 1

path.write_text(json.dumps(data, ensure_ascii=False, indent=2) + '\n', encoding='utf-8')
print('events id added', n_ev, 'poems id added', n_poem)
# uniqueness check
ev_ids = [e['id'] for s in data['sites'] for e in (s.get('events') or [])]
poem_ids = [p['id'] for s in data['sites'] for p in (s.get('poems') or [])]
print('event ids unique', len(ev_ids) == len(set(ev_ids)), len(ev_ids))
print('poem ids unique', len(poem_ids) == len(set(poem_ids)), len(poem_ids))
