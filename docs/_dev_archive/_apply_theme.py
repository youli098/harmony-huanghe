# -*- coding: utf-8 -*-
from pathlib import Path
import re

files = [
    Path(r'C:\Users\A\Desktop\harmony_huanghe\entry\src\main\ets\pages\ExploreTab.ets'),
    Path(r'C:\Users\A\Desktop\harmony_huanghe\entry\src\main\ets\pages\NotesTab.ets'),
    Path(r'C:\Users\A\Desktop\harmony_huanghe\entry\src\main\ets\pages\CityPage.ets'),
    Path(r'C:\Users\A\Desktop\harmony_huanghe\entry\src\main\ets\pages\SiteDetail.ets'),
]
repls = [
    ('COLOR_TEXT_SECOND', 'Theme.text2'),
    ('COLOR_TEXT_THIRD', 'Theme.text3'),
    ('COLOR_PRIMARY_DEEP', 'Theme.primaryDeep'),
    ('COLOR_PRIMARY_SOFT', 'Theme.primarySoft'),
    ('COLOR_PRIMARY', 'Theme.primary'),
    ('COLOR_TEXT', 'Theme.text'),
    ('COLOR_DIVIDER', 'Theme.divider'),
    ('COLOR_MUTED_BG', 'Theme.muted'),
    ('GLASS_BORDER_COLOR', 'Theme.glassBorder'),
    ('GLASS_SHADOW', 'Theme.glassShadow'),
    ('GLASS_BG_STRONG', 'Theme.glassColor'),
    ('GLASS_BG', 'Theme.glassColor'),
]
for p in files:
    t = p.read_text(encoding='utf-8')
    for a, b in repls:
        t = t.replace(a, b)
    m = re.search(r"import \{([^}]+)\} from '\.\./theme/Theme';", t)
    if m:
        names = [x.strip() for x in m.group(1).split(',') if x.strip()]
        keep = []
        for n in names:
            if n.startswith('COLOR_') or n.startswith('GLASS_'):
                continue
            if n not in keep:
                keep.append(n)
        if 'Theme' not in keep:
            keep.insert(0, 'Theme')
        t = t[:m.start()] + "import {\n  " + ', '.join(keep) + "\n} from '../theme/Theme';" + t[m.end():]
    if "@StorageLink('isDark')" not in t and '@Component' in t:
        t = re.sub(r'(struct \w+ \{\n)', r"\1  @StorageLink('isDark') isDark: boolean = false;\n", t, count=1)
    p.write_text(t, encoding='utf-8')
    print('ok', p.name)
