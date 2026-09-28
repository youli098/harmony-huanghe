# -*- coding: utf-8 -*-
from pathlib import Path

p = Path(r'C:\Users\A\Desktop\harmony_huanghe\entry\src\main\ets\pages\Index.ets')
t = p.read_text(encoding='utf-8')
bt = chr(96)  # backtick
t = t.replace('.id(\x07pp_loading__)', '.id(' + bt + 'app_loading_${this.themeRev}_${this.isDark ? 1 : 0}' + bt + ')')
t = t.replace('.id(\x07pp_theme__)', '.id(' + bt + 'app_theme_${this.themeRev}_${this.isDark ? 1 : 0}' + bt + ')')
p.write_text(t, encoding='utf-8')
for i, line in enumerate(t.splitlines()):
    if '.id(' in line:
        print(i + 1, repr(line))
print('brace', t.count('{') - t.count('}'))
