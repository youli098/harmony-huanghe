# -*- coding: utf-8 -*-
import json
from pathlib import Path

d = json.loads(Path(r"C:\Users\A\Desktop\harmony_huanghe\entry\src\main\resources\rawfile\sites.json").read_text(encoding="utf-8"))
print("=== FINAL POEM AUDIT ===")
for s in d["sites"]:
    for po in s.get("poems") or []:
        print(f"{s['id']:20}《{po['title']}》 {po['author']}")
print("---")
print("sites", len(d["sites"]), "with poems", sum(1 for s in d["sites"] if s.get("poems")))
keys = ["erlitou", "iron_pagoda", "hangu_pass", "tieqiu", "gongyi_grottoes", "songyang_academy", "guoguo", "zhongyue_temple", "shaolin_temple", "huiluan", "fanta", "kaifeng_wall", "hanwei_luoyang", "jincun", "gaocheng"]
for k in keys:
    s = next(x for x in d["sites"] if x["id"] == k)
    print(k)
    print("  SUMMARY:", s["summary"][:100])
    print("  poems:", [(p["title"], p["author"]) for p in s.get("poems") or []])
    e0 = (s.get("events") or [{}])[0]
    print("  event0:", e0.get("year"), e0.get("title"))
