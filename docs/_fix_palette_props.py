# -*- coding: utf-8 -*-
from pathlib import Path

p = Path(r'C:\Users\A\Desktop\harmony_huanghe\entry\src\main\ets\theme\Theme.ets')
t = p.read_text(encoding='utf-8')

# Palette interface: add blurRadius + saturation
t = t.replace(
    "  navLine: string;\n  ring: string;\n}",
    "  navLine: string;\n  ring: string;\n  blurRadius: number;\n  saturation: number;\n}",
    1
)

# LIGHT: add before closing of LIGHT object - find ring in LIGHT
t = t.replace(
    "  navLine: 'rgba(255, 255, 255, 0.95)',\n  ring: 'rgba(255, 255, 255, 0.8)',\n};",
    "  navLine: 'rgba(255, 255, 255, 0.95)',\n  ring: 'rgba(255, 255, 255, 0.8)',\n  blurRadius: 20,\n  saturation: 1.8,\n};",
    1
)

# DARK: ring line
t = t.replace(
    "  navLine: 'rgba(253, 230, 138, 0.55)',\n  ring: 'rgba(245, 239, 230, 0.14)',\n};",
    "  navLine: 'rgba(253, 230, 138, 0.55)',\n  ring: 'rgba(245, 239, 230, 0.14)',\n  blurRadius: 24,\n  saturation: 1.8,\n};",
    1
)

p.write_text(t, encoding='utf-8')
print('iface', 'blurRadius: number' in t)
print('light', t.count('blurRadius: 20'))
print('dark', t.count('blurRadius: 24'))
print('brace', t.count('{') - t.count('}'))
