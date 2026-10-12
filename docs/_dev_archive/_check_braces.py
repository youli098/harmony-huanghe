# -*- coding: utf-8 -*-
from pathlib import Path
p = Path(r"C:\Users\A\Desktop\harmony_huanghe\entry\src\main\ets\pages\Index.ets")
text = p.read_text(encoding="utf-8")
# brace balance
bal = 0
for i, line in enumerate(text.splitlines(), 1):
    bal += line.count("{") - line.count("}")
    if bal < 0:
        print("neg at", i, line)
print("final bal", bal)
# show last 80 lines with numbers
lines = text.splitlines()
for i, line in enumerate(lines[168:], 169):
    print(f"{i}: {line}")
