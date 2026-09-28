# -*- coding: utf-8 -*-
from pathlib import Path

p = Path(r'C:\Users\A\Desktop\harmony_huanghe\entry\src\main\ets\model\Site.ets')
t = p.read_text(encoding='utf-8')
start = t.find('/** FNV-1a 32-bit，内容稳定 id，与数组顺序无关 */')
end = t.find('/** 从站点构建各类 ContentRef */')
if start < 0 or end < 0:
    raise SystemExit(f'markers not found {start} {end}')
repl = 'export { stableHash, discoveryItemKey, eventItemKey, poemItemKey };\n\n'
t2 = t[:start] + repl + t[end:]
lines = t2.splitlines()
last_imp = 0
for i, l in enumerate(lines[:40]):
    if l.startswith('import '):
        last_imp = i
imp = "import { stableHash, discoveryItemKey, eventItemKey, poemItemKey } from '../utils/ContentKey';"
if imp not in t2:
    lines.insert(last_imp + 1, imp)
t2 = '\n'.join(lines) + '\n'
p.write_text(t2, encoding='utf-8')
print('brace', t2.count('{') - t2.count('}'))
print(t2[:650])
