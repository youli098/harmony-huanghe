# -*- coding: utf-8 -*-
"""修正：论语引文不得标成今人题咏"""
import json
from pathlib import Path

SRC = Path(r"C:\Users\A\Desktop\harmony_huanghe\entry\src\main\resources\rawfile\sites.json")
d = json.loads(SRC.read_text(encoding="utf-8"))

for s in d["sites"]:
    if s["id"] != "zilu_tomb":
        continue
    for po in s.get("poems") or []:
        if "三省吾身" in po.get("content", ""):
            po["title"] = "学而（节句）"
            po["author"] = "《论语》"
            po["content"] = "曾子曰：吾日三省吾身——\n为人谋而不忠乎？与朋友交而不信乎？传不习乎？"
            po["note"] = "儒家忠信之教，与子路人格相呼应。"
        elif "愿车马" in po.get("content", ""):
            po["title"] = "公冶长（节句）"
            po["author"] = "《论语》"
            po["content"] = "子路曰：愿车马衣轻裘与朋友共，敝之而无憾。"
            po["note"] = "《论语》中子路言论，体现其慷慨重诺的性格。"
    print("zilu poems:", [(p["title"], p["author"]) for p in s["poems"]])

SRC.write_text(json.dumps(d, ensure_ascii=False, indent=2), encoding="utf-8")
print("fixed")
