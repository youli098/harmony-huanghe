# -*- coding: utf-8 -*-
import json
from pathlib import Path
d=json.loads(Path(r"C:\Users\A\Desktop\harmony_huanghe\entry\src\main\resources\rawfile\sites.json").read_text(encoding="utf-8"))
for k in ["zhengzhou_shangcheng","yanshi_shangcheng","shuanghuaishu","qingtai","dongjing"]:
    s=next(x for x in d["sites"] if x["id"]==k)
    print(k, ":", s["summary"])
    print("  ", s["description"][:120])
