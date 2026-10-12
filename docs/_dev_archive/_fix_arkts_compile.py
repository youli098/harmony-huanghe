# -*- coding: utf-8 -*-
from pathlib import Path

root = Path(r'C:\Users\A\Desktop\harmony_huanghe')

# 1) Site.ets: move import to top
p = root / 'entry/src/main/ets/model/Site.ets'
t = p.read_text(encoding='utf-8')
imp = "import { stableHash, discoveryItemKey, eventItemKey, poemItemKey } from '../utils/ContentKey';"
t = t.replace(imp + '\n\n', '')
t = t.replace(imp + '\n', '')
t = t.replace(imp, '')
# insert after first block comment
idx = t.find('*/')
t = t[:idx + 2] + '\n' + imp + '\n' + t[idx + 2:]
p.write_text(t, encoding='utf-8')
print('Site import at top', t.find(imp) < 200)

# 2) TrailReport: named result interface + typed return
p2 = root / 'entry/src/main/ets/data/TrailReport.ets'
t2 = p2.read_text(encoding='utf-8')
if 'export interface TrailReportResult' not in t2:
    t2 = t2.replace(
        'export interface TrailSiteInfo {',
        'export interface TrailReportResult {\n  content: string;\n  cityCount: number;\n  noteCount: number;\n}\n\nexport interface TrailSiteInfo {',
        1
    )
t2 = t2.replace(
    '): { content: string; cityCount: number; noteCount: number } {',
    '): TrailReportResult {',
    1
)
t2 = t2.replace(
    'return { content: content, cityCount: cityCount, noteCount: notes.length };',
    'const result: TrailReportResult = {\n    content: content,\n    cityCount: cityCount,\n    noteCount: notes.length\n  };\n  return result;',
    1
)
# trailResolver literal: declare typed const
t2 = t2.replace(
    '  return { id: site.id, name: site.name, era: site.era, city: site.city };',
    '  const info: TrailSiteInfo = {\n    id: site.id,\n    name: site.name,\n    era: site.era,\n    city: site.city\n  };\n  return info;',
    1
)
p2.write_text(t2, encoding='utf-8')
print('TrailReportResult', 'TrailReportResult' in t2)

# 3) NotesTab: remove Select.placeholderColor
p3 = root / 'entry/src/main/ets/pages/NotesTab.ets'
t3 = p3.read_text(encoding='utf-8')
t3 = t3.replace('              .placeholderColor(Theme.text2)\n', '')
p3.write_text(t3, encoding='utf-8')
print('placeholderColor gone', 'placeholderColor' not in t3)

for f in [p, p2, p3]:
    s = f.read_text(encoding='utf-8')
    print(f.name, 'brace', s.count('{') - s.count('}'))
