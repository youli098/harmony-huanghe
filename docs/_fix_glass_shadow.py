# -*- coding: utf-8 -*-
from pathlib import Path
import re

root = Path(r'C:\Users\A\Desktop\harmony_huanghe\entry\src\main\ets')

# 1) Fix glassShadow function in Theme.ets
theme = root / 'theme' / 'Theme.ets'
t = theme.read_text(encoding='utf-8')
t = t.replace(
    '''export function glassShadow(dark: boolean): ShadowOptions {
  return dark ? DARK_SHADOW : LIGHT_SHADOW;
}''',
    '''export function glassShadow(dark: boolean): ShadowOptions {
  return {
    radius: 32,
    color: palette(dark).shadow,
    offsetX: 0,
    offsetY: 8
  };
}'''
)
theme.write_text(t, encoding='utf-8')

# 2) Replace Theme.glassShadow -> glassShadow(this.isDark) / this.dark in Theme AppBackground already uses palette
for f in (root / 'pages').glob('*.ets'):
    s = f.read_text(encoding='utf-8')
    if 'Theme.glassShadow' not in s:
        continue
    s = s.replace('Theme.glassShadow', 'glassShadow(this.isDark)')
    # ensure import
    if 'glassShadow' not in s.split('from')[0]:
        s = re.sub(
            r"import \{([^}]*)\} from '\.\./theme/Theme';",
            lambda m: ("import {" + m.group(1).rstrip() + ", glassShadow } from '../theme/Theme';"
                       if 'glassShadow' not in m.group(1) else m.group(0)),
            s,
            count=1
        )
    f.write_text(s, encoding='utf-8')
    print('updated', f.name)

print('Theme glassShadow fn', 'export function glassShadow' in theme.read_text(encoding='utf-8'))
for f in list((root / 'pages').glob('*.ets')) + [theme]:
    s = f.read_text(encoding='utf-8')
    b = s.count('{') - s.count('}')
    if b != 0:
        print('BRACE', f.name, b)
    if 'DARK_SHADOW' in s:
        print('DARK_SHADOW leftover', f.name)
print('done')
