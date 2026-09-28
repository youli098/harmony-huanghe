# -*- coding: utf-8 -*-
from pathlib import Path

p = Path(r'C:\Users\A\Desktop\harmony_huanghe\entry\src\main\ets\pages\SiteDetail.ets')
t = p.read_text(encoding='utf-8')
t = t.replace('palette(this.isDark).primarySoft)', 'palette(isDark()).primarySoft)')
t = t.replace(".fontColor('#B45309')", '.fontColor(palette(isDark()).primaryDeep)')
t = t.replace(".fontColor('#3E3832')", '.fontColor(palette(isDark()).text)')
if 'isDark }' not in t and 'isDark,' not in t:
    t = t.replace("palette, glassShadow } from '../theme/Theme';",
                  "palette, glassShadow, isDark } from '../theme/Theme';")
    t = t.replace("palette } from '../theme/Theme';",
                  "palette, isDark } from '../theme/Theme';")
p.write_text(t, encoding='utf-8')
tail = t[t.find('@Extend'):]
print('this.isDark in tail', 'palette(this.isDark)' in tail)
print('brace', t.count('{') - t.count('}'))
print('import ok', 'isDark' in t[:400])
