# -*- coding: utf-8 -*-
"""Strip unused graph UI types/methods from SiteDetail.ets"""
from pathlib import Path

path = Path(r'C:\Users\A\Desktop\harmony_huanghe\entry\src\main\ets\pages\SiteDetail.ets')
lines = path.read_text(encoding='utf-8').splitlines(keepends=True)

def find_startswith(prefix, start=0):
    for i in range(start, len(lines)):
        if lines[i].lstrip().startswith(prefix):
            return i
    return -1

# remove interfaces GraphNode / GraphGroup at top
i = 0
out = []
skip_until = -1
while i < len(lines):
    if i < skip_until:
        i += 1
        continue
    s = lines[i].lstrip()
    if s.startswith('/** 知识节点网络的节点') or s.startswith('interface GraphNode') or s.startswith('interface GraphGroup'):
        # skip until closing brace of interface (naive: line with only } at same level)
        j = i
        while j < len(lines) and not lines[j].rstrip().endswith('}'):
            j += 1
        i = j + 1
        continue
    # skip methods graphNodes / relGroups / relFill / relLabel / shortName
    for name in ('private graphNodes', 'private relGroups', 'private relFill', 'private relLabel', 'private shortName'):
        if s.startswith(name):
            j = i
            # find method end: line that is exactly spaces + }
            while j < len(lines):
                if lines[j].rstrip() == '  }' or lines[j].rstrip() == '    }':
                    # heuristic: method at class level is '  }'
                    if lines[j].rstrip() == '  }':
                        break
                j += 1
            i = j + 1
            break
    else:
        out.append(lines[i])
        i += 1

path.write_text(''.join(out), encoding='utf-8')
print('lines', len(lines), '->', len(out))
text = path.read_text(encoding='utf-8')
for n in ['graphNodes', 'relGroups', 'GraphNode', 'GraphGroup', 'relFill', 'relLabel', 'shortName']:
    print(n, text.count(n))
print('brace', text.count('{') - text.count('}'))
