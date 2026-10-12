# -*- coding: utf-8 -*-
from pathlib import Path

pages = Path(r'C:\Users\A\Desktop\harmony_huanghe\entry\src\main\ets\pages')

# 按出现频率从高到低替换；保留 #FFFFFF 作为「按钮反白字」——这类在深色下仍应是白字
REPL = [
    # 输入/面板白底
    ("'rgba(255, 255, 255, 0.78)'", 'Theme.inputBg'),
    ("'rgba(255, 255, 255, 0.85)'", 'Theme.inputBg'),
    ("'rgba(255, 255, 255, 0.55)'", 'Theme.inputBg'),
    ("'rgba(255, 255, 255, 0.5)'", 'Theme.glassColor'),
    ("'rgba(255,255,255,0.8)'", 'Theme.inputBg'),
    ("'rgba(255,255,255,0.4)'", 'Theme.glassColor'),
    ("'rgba(255, 255, 255, 0.7)'", 'Theme.ring'),
    ("'rgba(255, 255, 255, 0.8)'", 'Theme.ring'),
    # amber soft chips 统一走 primarySoft 会太宽，保留数字但把 0.12 系列换成 Theme.primarySoft 更一致
    ("'rgba(217, 119, 6, 0.12)'", 'Theme.primarySoft'),
    ("'rgba(217, 119, 6, 0.10)'", 'Theme.primarySoft'),
    ("'rgba(217, 119, 6, 0.14)'", 'Theme.primarySoft'),
    ("'rgba(217, 119, 6, 0.08)'", 'Theme.primarySoft'),
    ("'rgba(217, 119, 6, 0.06)'", 'Theme.primarySoft'),
    ("'rgba(217,119,6,0.08)'", 'Theme.primarySoft'),
    ("'rgba(217, 119, 6, 0.85)'", 'Theme.primary'),
    # 遮罩
    ('`rgba(60, 40, 10, ${0.35 * this.sheetIn})`', 'Theme.scrim'),
    ("'rgba(60, 40, 10, 0.35)'", 'Theme.scrim'),
    ("'rgba(60, 40, 10, 0.05)'", "isDark() ? 'rgba(0,0,0,0.25)' : 'rgba(60,40,10,0.05)'"),
    # 探索下拉触发器
    ("'rgba(255, 250, 240, 0.72)'", 'Theme.glassColor'),
    ("'rgba(255, 255, 255, 0.72)'", 'Theme.glassColor'),
    ("'rgba(255, 252, 246, 0.55)'", 'Theme.glassColor'),
    ("'rgba(255, 255, 255, 0.72)'", 'Theme.glassColor'),
]

for p in pages.glob('*.ets'):
    t = p.read_text(encoding='utf-8')
    orig = t
    for a, b in REPL:
        t = t.replace(a, b)
    # 导航条白线
    t = t.replace("['rgba(255, 255, 255, 0.95)', 0.5]", "[Theme.navLine, 0.5]")
    t = t.replace("['rgba(255, 255, 255, 0.55)', 0.5]", "[Theme.navLine, 0.5]")
    # ensure isDark import if used
    if 'isDark()' in t and 'isDark,' not in t and 'isDark }' not in t:
        t = t.replace('Theme,', 'Theme, isDark,', 1)
    if t != orig:
        p.write_text(t, encoding='utf-8')
        print('updated', p.name)
    else:
        print('skip', p.name)
