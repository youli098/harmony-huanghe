# -*- coding: utf-8 -*-
from pathlib import Path
import re

p = Path(r'C:\Users\A\Desktop\harmony_huanghe\entry\src\main\ets\data\UserStore.ets')
t = p.read_text(encoding='utf-8')
t = t.replace(
    "import { BACKUP_SCHEMA_VERSION } from './BackupCodec';",
    "import { BACKUP_SCHEMA_VERSION, normalizeFavEntry } from './BackupCodec';",
    1
)
pat = re.compile(
    r'  /\*\* 旧数据归一[\s\S]*?\n  private normalizeFav\(raw: FavEntry, fallbackKey: string\): FavEntry \{[\s\S]*?\n  \}\n',
    re.M
)
m = pat.search(t)
if not m:
    raise SystemExit('normalizeFav block not found')
new = '''  /** 旧数据归一：委托 BackupCodec（唯一实现） */
  private normalizeFav(raw: FavEntry, fallbackKey: string): FavEntry {
    return normalizeFavEntry(raw, fallbackKey);
  }
'''
t = t[:m.start()] + new + t[m.end():]
p.write_text(t, encoding='utf-8')
print('normalizeFav delegates', 'normalizeFavEntry(raw, fallbackKey)' in t)
print('brace', t.count('{') - t.count('}'))
print('import ok', 'normalizeFavEntry' in t.split('\n')[5] or 'normalizeFavEntry' in t[:400])
