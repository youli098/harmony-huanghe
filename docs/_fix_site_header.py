# -*- coding: utf-8 -*-
from pathlib import Path

p = Path(r'C:\Users\A\Desktop\harmony_huanghe\entry\src\main\ets\model\Site.ets')
t = p.read_text(encoding='utf-8')
imp = "import { stableHash, discoveryItemKey, eventItemKey, poemItemKey } from '../utils/ContentKey';"
t = t.replace(imp + '\n', '')
t = t.replace(imp, '')
idx = t.find('*/')
if idx < 0:
    raise SystemExit('no comment end')
t = t[:idx + 2] + '\n' + imp + '\n' + t[idx + 2:]
p.write_text(t, encoding='utf-8')
print(t[:500])
print('brace', t.count('{') - t.count('}'))
print('function stableHash count', t.count('function stableHash'))
print('export { stableHash', 'export { stableHash' in t)
