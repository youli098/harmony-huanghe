# -*- coding: utf-8 -*-
import json
from collections import Counter

p = r"C:\Users\A\Desktop\harmony_huanghe\entry\src\main\resources\rawfile\sites.json"
with open(p, "r", encoding="utf-8") as f:
    data = json.load(f)

sites = data["sites"]
print("count", len(sites))
print("cities", Counter(s["city"] for s in sites))
print("eras", Counter(s["era"] for s in sites))
print("types", Counter(s["type"] for s in sites))
print("---")
for s in sites:
    desc = len(s.get("description", ""))
    poems = len(s.get("poems", []))
    img = "Y" if s.get("image") else "N"
    print(f"{s['id']}|{s['name']}|{s['era']}|{s['type']}|{s['city']}|desc={desc}|poems={poems}|img={img}")
