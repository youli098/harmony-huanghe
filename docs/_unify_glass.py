# -*- coding: utf-8 -*-
"""把列表/内容卡片统一成主题毛玻璃（浅色白玻璃 / 深夜烟熏玻璃）。"""
from pathlib import Path
import re

pages = Path(r'C:\Users\A\Desktop\harmony_huanghe\entry\src\main\ets\pages')

# 卡片纯色底 -> 主题玻璃
SOLID_TO_GLASS = [
    (r"\.backgroundColor\('#FFFFFF'\)", True),
    (r"\.backgroundColor\('rgba\(255, 255, 255, 0\.72\)'\)", True),
    (r"\.backgroundColor\('rgba\(255, 255, 255, 0\.78\)'\)", True),
    (r"\.backgroundColor\('rgba\(255, 255, 255, 0\.85\)'\)", True),
    (r"\.backgroundColor\('rgba\(255, 255, 255, 0\.55\)'\)", True),
    (r"\.backgroundColor\('rgba\(255, 255, 255, 0\.5\)'\)", True),
]

GLASS_BLOCK = """.backgroundColor(Theme.glassColor)
              .backgroundEffect({
                radius: Theme.blurRadius,
                color: Theme.glassColor,
                saturation: Theme.saturation
              })"""

for p in pages.glob('*.ets'):
    t = p.read_text(encoding='utf-8')
    orig = t
    # fix CityPage solid white card
    t = t.replace(".backgroundColor('#FFFFFF')\n              .border({ width: 1, color: '#EDE4D5' })",
                  """.backgroundColor(Theme.glassColor)
              .backgroundEffect({
                radius: Theme.blurRadius,
                color: Theme.glassColor,
                saturation: Theme.saturation
              })
              .border({ width: 1, color: Theme.glassBorder })
              .shadow(Theme.glassShadow)""")
    # Explore result cards
    t = t.replace(".backgroundColor('rgba(255, 255, 255, 0.72)')\n              .border({ width: 1, color: Theme.glassBorder })\n              .shadow(Theme.glassShadow)",
                  """.backgroundColor(Theme.glassColor)
              .backgroundEffect({
                radius: Theme.blurRadius,
                color: Theme.glassColor,
                saturation: Theme.saturation
              })
              .border({ width: 1, color: Theme.glassBorder })
              .shadow(Theme.glassShadow)""")
    # SiteDetail / Notes generic white cards that already have border/shadow nearby
    t = re.sub(
        r"\.backgroundColor\('rgba\(255, 255, 255, 0\.72\)'\)",
        """.backgroundColor(Theme.glassColor)
              .backgroundEffect({
                radius: Theme.blurRadius,
                color: Theme.glassColor,
                saturation: Theme.saturation
              })""",
        t)
    if t != orig:
        p.write_text(t, encoding='utf-8')
        print('updated', p.name)
    else:
        print('skip', p.name)
