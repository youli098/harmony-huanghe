# -*- coding: utf-8 -*-
from pathlib import Path
import re

for name in ['SiteDetail.ets', 'NotesTab.ets', 'MineTab.ets', 'HomeTab.ets',
             'ExploreTab.ets', 'CityPage.ets', 'MapWidget.ets', 'Index.ets']:
    p = Path(r'C:\Users\A\Desktop\harmony_huanghe\entry\src\main\ets\pages') / name
    t = p.read_text(encoding='utf-8')
    if 'palette(isDark())' in t and 'isDark' not in re.findall(r"import \{([^}]*)\} from '\.\./theme/Theme'", t)[0] if re.findall(r"import \{([^}]*)\} from '\.\./theme/Theme'", t) else True:
        pass
    m = re.search(r"import \{([^}]*)\} from '\.\./theme/Theme';", t)
    if not m:
        print(name, 'no theme import')
        continue
    body = m.group(1)
    if 'isDark' not in body:
        body2 = body.rstrip() + ', isDark'
        t = t[:m.start(1)] + body2 + t[m.end(1):]
        p.write_text(t, encoding='utf-8')
        print(name, 'import +isDark')
    else:
        print(name, 'import ok')
    s = p.read_text(encoding='utf-8')
    print(' ', 'brace', s.count('{') - s.count('}'), 'this in extend', 'palette(this.isDark)' in s[s.find('@Extend'):] if '@Extend' in s else 'n/a')
