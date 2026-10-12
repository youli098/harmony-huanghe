# -*- coding: utf-8 -*-
from pathlib import Path

root = Path(r'C:\Users\A\Desktop\harmony_huanghe\entry\src\main\ets\pages')

p = root / 'SiteDetail.ets'
t = p.read_text(encoding='utf-8')
t = t.replace(".backgroundColor('rgba(255,255,255,0.7)')", '.backgroundColor(Theme.cardFill)')
t = t.replace(".fontColor('rgba(255,255,255,0.85)')", '.fontColor(Theme.glassHighlight)')
t = t.replace(".border({ width: 1, color: 'rgba(255, 255, 255, 0.65)' })", '.border({ width: 1, color: Theme.glassBorder })')
p.write_text(t, encoding='utf-8')

p = root / 'NotesTab.ets'
t = p.read_text(encoding='utf-8')
t = t.replace(".border({ width: 1, color: 'rgba(255, 255, 255, 0.75)' })", '.border({ width: 1, color: Theme.glassBorder })')
p.write_text(t, encoding='utf-8')

p = root / 'CityPage.ets'
t = p.read_text(encoding='utf-8')
t = t.replace(".backgroundColor('#FFE3B3')", '.backgroundColor(Theme.iconPlate)')
p.write_text(t, encoding='utf-8')

p = root / 'Index.ets'
t = p.read_text(encoding='utf-8')
old = "@StorageLink('isDark') isDark: boolean = false;"
new = "@StorageLink('isDark') @Watch('onThemeTick') isDark: boolean = false;"
if old in t:
    t = t.replace(old, new, 1)
p.write_text(t, encoding='utf-8')

for name in ['SiteDetail.ets', 'NotesTab.ets', 'CityPage.ets', 'Index.ets']:
    s = (root / name).read_text(encoding='utf-8')
    print(name, 'brace', s.count('{') - s.count('}'))
print('light glass left', "rgba(255,255,255,0.7)" in (root / 'SiteDetail.ets').read_text(encoding='utf-8'))
print('index watch', "@Watch('onThemeTick') isDark" in (root / 'Index.ets').read_text(encoding='utf-8'))
