# -*- coding: utf-8 -*-
"""核查并规范「今人题咏」作者标注：不得出现唐/宋等朝代伪托"""
import json
from pathlib import Path

SRC = Path(r"C:\Users\A\Desktop\harmony_huanghe\entry\src\main\resources\rawfile\sites.json")
d = json.loads(SRC.read_text(encoding="utf-8"))

# 传世名篇白名单（作者可保留朝代）
KEEP_AS_IS = {
    ("yangshao", "和子由渑池怀旧"),
    ("hangu_pass", "秋兴八首（句）"),
    ("guoguo", "公无渡河（节句）"),
    ("han_hangu", "秋思"),
    ("hanwei_luoyang", "送应氏（其一）"),
    ("mangshan_tombs", "北邙行（句）"),
    ("suitang_luoyang", "春夜洛城闻笛"),
    ("suitang_luoyang", "菩萨蛮（其五）"),
    ("longmen", "修香山寺记（节句）"),
    ("dufu_hometown", "月夜忆舍弟（节选）"),
    ("song_ling", "题西太一宫壁"),
    ("songyang_academy", "秋日偶成"),
    ("qifeng", "汴河怀古"),
    ("dongjing", "雨霖铃（上阕）"),
    ("dongjing", "汴京纪事（其一）"),
    ("chengluo", "题临安邸"),
    ("zhouqiao", "州桥（句）"),
    ("kaifeng_wall", "汴京纪事"),
    ("yuefei_zhuxian", "满江红"),
    ("shaolin_temple", "游少林寺"),
}

# 经典文献
CLASSIC_AUTHORS = ("诗经", "论语", "《诗经》")

MODERN_LABEL = "今人题咏"

changed = []
for s in d["sites"]:
    sid = s["id"]
    for po in s.get("poems") or []:
        title = po.get("title", "")
        author = po.get("author", "")
        if (sid, title) in KEEP_AS_IS:
            continue
        if any(a in author for a in CLASSIC_AUTHORS):
            continue
        # 其余一律规范为今人题咏（保留 note 说明）
        if author != MODERN_LABEL:
            # note 里若已有说明则保留，否则补一句
            note = po.get("note") or ""
            if "非传世" not in note and "今人" not in note:
                note = (note + "；" if note else "") + "本篇为今人题咏，非传世古诗。"
            po["author"] = MODERN_LABEL
            po["note"] = note
            changed.append((sid, title, author, MODERN_LABEL))

# 再扫一遍：任何含唐/宋/元/明/清 · 的今人诗
bad = []
for s in d["sites"]:
    for po in s.get("poems") or []:
        a = po.get("author", "")
        if po.get("author") == MODERN_LABEL:
            continue
        if any(x in a for x in ("后人", "今人", "图意", "辑录", "（后人")):
            bad.append((s["id"], po["title"], a))

SRC.write_text(json.dumps(d, ensure_ascii=False, indent=2), encoding="utf-8")
print("changed", len(changed))
for c in changed:
    print(" ", c)
print("remaining suspicious", bad)
print("modern count", sum(1 for s in d["sites"] for p in s.get("poems") or [] if p.get("author") == MODERN_LABEL))
