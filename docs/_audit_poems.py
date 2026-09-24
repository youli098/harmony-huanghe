# -*- coding: utf-8 -*-
"""提取全部诗词，标记可疑作者/篇名"""
import json
from pathlib import Path

KNOWN_REAL = {
    # 确认传世名篇
    "和子由渑池怀旧": "苏轼",
    "秋思": "张籍",
    "秋兴八首": "杜甫",
    "题西林壁": "苏轼",
    "题临安邸": "林升",
    "赤壁": "杜牧",
    "清明上河": None,  # 图意非诗
    "满江红": "岳飞（作者有争议，传统归岳飞）",
    "击鼓": "诗经",
    "淇奥": "诗经",
    "黍离": "诗经",
    "子衿": "诗经",
    "大叔于田": "诗经",
    "七月": "诗经",
    "商颂·玄鸟": "诗经",
    "殷武": "诗经",
    "论语·学而": "论语",
    "论语·子路": "论语",
    "题大庾岭北驿": "宋之问",
    "汴河怀古": "皮日休",
    "汴路水驿": "白居易",
    "春夜洛城闻笛": "李白",
    "铁塔行云": None,  # 八景诗，需核实
}

SUSPICIOUS_PATTERNS = ["后人", "辑录", "后人辑", "化用", "图意"]

p = Path(r"C:\Users\A\Desktop\harmony_huanghe\entry\src\main\resources\rawfile\sites.json")
data = json.loads(p.read_text(encoding="utf-8"))
print("=== ALL POEMS ===")
for s in data["sites"]:
    for poem in s.get("poems") or []:
        title = poem.get("title", "")
        author = poem.get("author", "")
        content = poem.get("content", "").replace("\n", " ")
        flag = ""
        if any(x in author for x in SUSPICIOUS_PATTERNS):
            flag = "!!可疑作者"
        if "后人" in title or "化用" in (poem.get("note") or ""):
            flag += "!!可疑篇名/note"
        # 短内容且作者像真人
        if author and not author.startswith(("诗经", "论语", "后人", "唐·", "宋·", "先秦", "《")) and len(author) < 8:
            if "唐" not in author and "宋" not in author:
                pass
        print(f"{s['id']:20} 《{title}》 {author} {flag}")
        print(f"  {content[:100]}")
