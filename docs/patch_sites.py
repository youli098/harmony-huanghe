# -*- coding: utf-8 -*-
"""按 PDF 要求调整档案数据：删除安阳（殷墟），补入窑址类型（巩义窑址）"""
import json
import io
import os

PATH = r"C:\Users\A\Desktop\harmony_huanghe\entry\src\main\resources\rawfile\sites.json"

with io.open(PATH, encoding="utf-8") as f:
    data = json.load(f)

before = len(data["sites"])

# 1) 删除安阳（PDF 城市维度仅列 三门峡/洛阳/郑州/开封/濮阳）
data["sites"] = [s for s in data["sites"] if s.get("city") != "安阳"]
removed = before - len(data["sites"])

gongyi = {
    "id": "gongyi_kiln",
    "name": "巩义窑址",
    "era": "汉唐",
    "type": "窑址",
    "city": "郑州",
    "location": "郑州市巩义市站街镇黄冶村（黄冶河两岸）· 北山口镇白河村",
    "period": "隋代始烧，盛唐鼎盛，沿用至宋元",
    "summary": "目前发现的唯一一处烧造唐三彩的窑址。白河窑出土的唐青花把青花瓷的起源上推至唐代，改写了中国陶瓷史。",
    "description": "巩义窑址由黄冶窑与白河窑等窑场组成，位于伊洛河汇入黄河处附近的黄土丘陵地带，是隋唐时期北方最重要的陶瓷产区之一。黄冶窑是目前考古发现的唯一一处烧造唐三彩的窑址，一举破解了困扰学界数十年的唐三彩产地之谜；白河窑则在 2002 至 2004 年的发掘中出土唐青花花卉纹碗等器物，为青花瓷起源于唐代提供了关键实物证据。窑址内保存有窑炉、作坊、澄泥池、釉料缸等完整遗迹，系统还原了从练泥、拉坯、施釉到入窑烧成的唐代制瓷流程。巩义窑的白瓷胎质细腻、釉色莹润，与邢窑、定窑同属北方白瓷体系，其产品经洛阳、扬州远销海外，在埃及福斯塔特、日本等地均有出土，是丝绸之路贸易与陶瓷技术交流的重要见证。",
    "discovery": [
        "黄冶窑：目前发现的唯一一处烧造唐三彩的窑址，出土三彩俑、三彩炉、三彩钵等各类器物",
        "白河窑：出土唐青花花卉纹碗与白釉蓝彩器物，为青花瓷起源研究提供关键实物",
        "窑炉与作坊：保存窑炉、澄泥池、釉料缸、作坊基址，完整还原唐代制瓷流程",
        "外销实证：同类三彩与白瓷在扬州、埃及福斯塔特、日本等地出土，见证丝路贸易"
    ],
    "events": [
        {
            "year": "隋至初唐",
            "title": "白河窑创烧白瓷",
            "desc": "胎质细腻、釉色莹润，使巩义成为北方白瓷体系的重要一环。"
        },
        {
            "year": "盛唐（8 世纪）",
            "title": "黄冶窑唐三彩烧造鼎盛",
            "desc": "三彩俑、三彩器皿大量烧造，经洛阳、扬州外销，成为盛唐气象的物质符号。"
        },
        {
            "year": "1972 年",
            "title": "唐三彩产地之谜破解",
            "desc": "黄冶窑采集到唐三彩标本，长期悬而未决的三彩烧造地问题就此确认。"
        },
        {
            "year": "2002—2004 年",
            "title": "白河窑出土唐青花",
            "desc": "青花瓷起源研究由此上推至唐代，中国陶瓷史相关章节被重写。"
        }
    ],
    "poems": [
        {
            "title": "月夜忆舍弟（节选）",
            "author": "杜甫",
            "content": "戍鼓断人行，边秋一雁声。露从今夜白，月是故乡明。",
            "note": "杜甫生于巩县（今河南巩义），与窑址同处一地。诗中『月是故乡明』的故乡，正在伊洛入黄的这片河洛沃野。"
        }
    ],
    "tourism": {
        "address": "郑州市巩义市站街镇黄冶村（黄冶唐三彩窑址）· 北山口镇白河村（白河窑址）",
        "openTime": "窑址以文物保护为主，参观需提前咨询巩义市文物部门",
        "ticket": "以官方公告为准",
        "level": "全国重点文物保护单位（2001 年第五批）",
        "tips": "窑址本体多不对外开放，建议先到巩义博物馆看唐三彩与唐青花展陈，再到窑址所在地看标识碑；附近可串联杜甫故里。"
    },
    "tags": ["唐三彩", "青花瓷起源", "白瓷", "丝绸之路", "窑址"],
    "image": ""
}

# 2) 补入窑址（PDF 类型维度明列：都城遗址 / 墓葬群 / 窑址 / 古建筑）
data["sites"].append(gongyi)

with io.open(PATH, "w", encoding="utf-8") as f:
    json.dump(data, f, ensure_ascii=False, indent=2)

print("removed anyang sites:", removed)
print("total sites:", len(data["sites"]))
cities = {}
types = {}
eras = {}
for s in data["sites"]:
    cities[s["city"]] = cities.get(s["city"], 0) + 1
    types[s["type"]] = types.get(s["type"], 0) + 1
    eras[s["era"]] = eras.get(s["era"], 0) + 1
print("cities:", cities)
print("types:", types)
print("eras:", eras)
