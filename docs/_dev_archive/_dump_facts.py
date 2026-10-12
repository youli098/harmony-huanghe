# -*- coding: utf-8 -*-
"""导出全部遗址关键史实字段，供人工/脚本核验"""
import json
from pathlib import Path

p = Path(r"C:\Users\A\Desktop\harmony_huanghe\entry\src\main\resources\rawfile\sites.json")
data = json.loads(p.read_text(encoding="utf-8"))
for s in data["sites"]:
    print("=" * 60)
    print(f"{s['id']} | {s['name']} | {s['era']} | {s['type']} | {s['city']}")
    print("SUMMARY:", s["summary"])
    print("DESC:", s["description"][:180], "...")
    print("EVENTS:")
    for e in s.get("events", []):
        print(f"  [{e['year']}] {e['title']}: {e['desc']}")
    print("POEMS:")
    for poem in s.get("poems", []):
        print(f"  《{poem['title']}》 {poem['author']}")
        print(f"    {poem.get('content','')[:80]}")
        print(f"    note={poem.get('note','')}")
    print("TOURISM.level:", s.get("tourism", {}).get("level"))
