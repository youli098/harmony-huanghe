# -*- coding: utf-8 -*-
"""
Make Theme color reads depend on this.isDark so ArkUI re-renders on toggle.
Replace Theme.<color> -> palette(this.isDark).<color> in page components.
"""
from pathlib import Path
import re

root = Path(r'C:\Users\A\Desktop\harmony_huanghe\entry\src\main\ets')

# 1) Add palette() to Theme.ets
theme = root / 'theme' / 'Theme.ets'
t = theme.read_text(encoding='utf-8')
if 'export function palette' not in t:
    t = t.replace(
        'export function isDark(): boolean {',
        '''/** 组件内请用 palette(this.isDark)，保证 ArkUI 追踪 isDark 依赖并在切换时重算颜色 */
export function palette(dark: boolean): Palette {
  return dark ? DARK : LIGHT;
}

export function isDark(): boolean {''',
        1
    )
    theme.write_text(t, encoding='utf-8')
print('palette export', 'export function palette' in theme.read_text(encoding='utf-8'))

PROPS = [
    'bg', 'bg2', 'bg3', 'text', 'text2', 'text3', 'primary', 'primaryDeep',
    'primarySoft', 'divider', 'muted', 'iconPlate', 'iconInk', 'glassColor',
    'navGlass', 'glassBorder', 'glassHighlight', 'cardFill', 'sheetBg',
    'shadowColor', 'inputBg', 'scrim', 'navLine', 'ring', 'blurRadius',
    'saturation'
]

# 2) Replace in pages + Theme AppBackground
files = list((root / 'pages').glob('*.ets')) + [theme]
for f in files:
    s = f.read_text(encoding='utf-8')
    orig = s
    # AppBackground uses this.dark
    if f.name == 'Theme.ets':
        for p in PROPS:
            s = s.replace(f'Theme.{p}', f'palette(this.dark).{p}')
        # avoid replacing palette(this.dark) twice
        s = s.replace('palette(palette(this.dark)', 'palette(this.dark)')
    else:
        if "isDark" not in s:
            continue
        for p in PROPS:
            s = s.replace(f'Theme.{p}', f'palette(this.isDark).{p}')
    if s != orig:
        # import palette
        if "from '../theme/Theme'" in s and 'palette' not in orig.split('from')[0]:
            s = re.sub(
                r"import \{([^}]*)\} from '\.\./theme/Theme';",
                lambda m: "import {" + m.group(1).rstrip() + ", palette } from '../theme/Theme';" if 'palette' not in m.group(1) else m.group(0),
                s,
                count=1
            )
        f.write_text(s, encoding='utf-8')
        print('updated', f.name)

# 3) syntax brace check
for f in files:
    s = f.read_text(encoding='utf-8')
    b = s.count('{') - s.count('}')
    if b != 0:
        print('BRACE', f.name, b)
print('done')
