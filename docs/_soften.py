# -*- coding: utf-8 -*-
import json
from pathlib import Path
p = Path(r"C:\Users\A\Desktop\harmony_huanghe\entry\src\main\resources\rawfile\sites.json")
d = json.loads(p.read_text(encoding="utf-8"))
for s in d["sites"]:
    if s["id"] == "shuanghuaishu":
        s["summary"] = (
            "约 5300 年前的超大型仰韶聚落，有学者称之为『河洛古国』。"
            "三重环壕与牙雕家蚕等发现，为认识黄河流域文明化进程提供了关键材料。"
        )
    if s["id"] == "dongjing":
        s["summary"] = (
            "《清明上河图》所绘的汴梁，10–12 世纪世界最大都会之一。"
            "州桥遗址考古重现御街与汴河交汇的石构景观；地下叠压多层城址，即『城摞城』。"
        )
    if s["id"] == "qingtai":
        s["summary"] = (
            "仰韶文化重要聚落。有研究者认为祭祀遗迹呈现『北斗九星』布局，"
            "是讨论史前天文与祭祀观念的热点遗址之一。"
        )
p.write_text(json.dumps(d, ensure_ascii=False, indent=2), encoding="utf-8")
print("softened 3 summaries")
