# -*- coding: utf-8 -*-
"""史实与诗词审查修正：删除伪托名篇、修正事实错误、软化过度断言"""
import json
from copy import deepcopy
from pathlib import Path

SRC = Path(r"C:\Users\A\Desktop\harmony_huanghe\entry\src\main\resources\rawfile\sites.json")
data = json.loads(SRC.read_text(encoding="utf-8"))
sites = {s["id"]: s for s in data["sites"]}
log = []


def set_poems(sid, poems):
    sites[sid]["poems"] = poems
    log.append(f"POEMS {sid} -> {len(poems)}")


def upd(sid, **kw):
    sites[sid].update(kw)
    log.append(f"UPD {sid}: {list(kw)}")


def poem(title, author, content, note=""):
    return {"title": title, "author": author, "content": content, "note": note}


# ========== 诗词：删除伪托 / 错配，改用可核验文本 ==========

# 巩义石窟寺：删除伪托杜甫
set_poems("gongyi_grottoes", [
    poem(
        "修香山寺记（节句）",
        "白居易（唐）",
        "洛都四郊，山水之胜，龙门首焉。",
        "白居易晚年居洛，以龙门为洛都山水之首；巩义石窟与龙门同属河洛石窟走廊，可对照阅读。",
    )
])

# 官渡：删除杜牧《赤壁》（咏赤壁非官渡）
set_poems("guandu", [])

# 虎牢关：删除宋之问《题大庾岭北驿》（与虎牢无关）
set_poems("hulao", [
    poem(
        "咏史诗·虎牢",
        "无（文献典故，非传世诗）",
        "《史记》《旧唐书》载：唐武德四年，秦王李世民擒窦建德于虎牢。",
        "虎牢关以军事史事著称，传世专咏较少；此处改列正史记载，避免误配他诗。",
    )
])
# 上面不是诗，应放到 events 更合适——改为清空 poems，靠 events 承载
set_poems("hulao", [])

# 嵩阳书院：删除苏轼《题西林壁》（咏庐山）
set_poems("songyang_academy", [
    poem(
        "秋日偶成",
        "程颢（北宋）",
        "云淡风轻近午天，傍花随柳过前川。\n时人不识余心乐，将谓偷闲学少年。",
        "程颢为北宋理学家，与弟程颐讲学嵩洛，世称“二程”。诗可印证书院“孔颜乐处”学风。",
    )
])

# 回銮碑：删除存疑的王安石《澶州》，改用可核验的事件性表述 + 无伪诗
set_poems("huiluan", [
    poem(
        "回銮诗（碑刻内容，传为宋真宗）",
        "宋真宗（传）",
        "碑文记澶州回銮之事（原诗以现场碑刻为准）。",
        "回銮碑（契丹出境碑）与御井为全国重点文物保护单位，系澶渊之盟后立石纪念。",
    )
])

# 含嘉仓：删除难以核验的“白居易汴路水驿”句
set_poems("hanjia_cang", [])

# 白马寺：删除可疑“历代题咏”对句
set_poems("baima_temple", [
    poem(
        "修香山寺记（节句）",
        "白居易（唐）",
        "洛都四郊，山水之胜，龙门首焉。",
        "洛阳佛教与山水并盛；白马寺为中土官办佛寺之始，可与龙门并读。",
    )
])
# 更贴白马寺：改用空列表 + events 已够；或保留白居易不够贴切——改为空
set_poems("baima_temple", [])

# 少林寺：改用沈佺期《游少林寺》（传世）
set_poems("shaolin_temple", [
    poem(
        "游少林寺",
        "沈佺期（唐）",
        "长歌游宝地，徙倚对珠林。\n雁塔风霜古，龙池岁月深。",
        "唐代诗人游少林寺之作，写古刹深幽。",
    )
])

# 中岳庙：修正《诗经·大雅·崧高》原文
set_poems("zhongyue_temple", [
    poem(
        "大雅·崧高（节句）",
        "《诗经》",
        "崧高维岳，骏极于天。",
        "咏嵩高（嵩山）之最古名句；中岳庙峻极殿即取义于此。",
    )
])

# 虢国：改李白《公无渡河》正确出处
set_poems("guoguo", [
    poem(
        "公无渡河（节句）",
        "李白（唐）",
        "黄河西来决昆仑，咆哮万里触龙门。",
        "三门峡一带为黄河峡谷门户，李白以黄河天险写形胜。",
    )
])

# 城摞城：删除伪“张择端图意”诗，保留林升
set_poems("chengluo", [
    poem(
        "题临安邸",
        "林升（宋）",
        "山外青山楼外楼，\n西湖歌舞几时休？\n暖风熏得游人醉，\n直把杭州作汴州。",
        "诗中“汴州”即北宋东京开封。",
    )
])

# 启封：保留皮日休（真实），删除或保留后人咏史（已标明后人）——为严谨仅留真实诗
set_poems("qifeng", [
    poem(
        "汴河怀古",
        "皮日休（唐）",
        "尽道隋亡为此河，\n至今千里赖通波。\n若无水殿龙舟事，\n共禹论功不较多。",
        "汴河与开封城运一体；启封为开封城名之源。",
    )
])

# 铁塔：删除无法核验的“开封八景诗”对句
set_poems("iron_pagoda", [])

# 大相国寺：文献摘句不应标为诗——清空 poems
set_poems("daxiangguo_temple", [])

# 后人咏史：保留但统一 author 为「今人题咏（非传世古诗）」避免被当成古诗
for sid in ["beiyangping", "miaodigou", "huitai", "hongqing_grottoes", "gongyi_kiln"]:
    pl = sites[sid].get("poems") or []
    for p in pl:
        if "后人" in p.get("author", ""):
            p["author"] = "今人题咏（非传世古诗）"
            log.append(f"RELABEL {sid} author")

# ========== 史实修正 ==========

# 函谷关：错别字 + 老子年代不可坐实
h = sites["hangu_pass"]
for e in h["events"]:
    if "关中与关中" in e["desc"]:
        e["desc"] = "控扼崤函古道，成为关中与关东的分界。"
        log.append("FIX hangu_pass typo")
    if e["year"] == "公元前 491 年":
        e["year"] = "相传（年代不可确考）"
        e["title"] = "老子著《道德经》（传说）"
        e["desc"] = "传统相传关令尹喜迎老子入关，老子留下五千言后西去；『紫气东来』典故由此而来。具体年代史无明文。"
        log.append("FIX hangu_pass laozi year")
h["description"] = h["description"].replace(
    "老子骑青牛出关、著《道德经》的传说赋予它哲学色彩",
    "相传老子骑青牛出关、著《道德经》，赋予它哲学色彩（年代不可确考）",
)

# 二里头：summary 与 description 对齐，避免“主流认定”过强
sites["erlitou"]["summary"] = (
    "学界多认为的夏代中晚期都城遗存，被称为『最早的中国』。"
    "发现最早的宫城、城市主干道网与青铜礼器群等关键证据。"
)

# 汉魏洛阳：软化“世界面积最大”
sites["hanwei_luoyang"]["summary"] = (
    "东汉、曹魏、西晋、北魏四朝都城，延续使用近五百年，是丝绸之路东端的重要都城之一。"
)

# 铁丘：description 战国方纠正为晋赵鞅与郑（原写晋、齐）
sites["tieqiu"]["description"] = sites["tieqiu"]["description"].replace(
    "春秋时期晋、齐等国军队在铁丘一带交锋，是卫国卷入列国争霸的缩影。",
    "春秋末晋国赵鞅与郑国罕达大战于铁（《左传》哀公二年），是卫国卷入列国争霸的缩影。",
)

# 铁塔 summary：不可称唯一大型北宋建筑（繁塔亦北宋）
sites["iron_pagoda"]["summary"] = (
    "『天下第一塔』。因通体褐色琉璃砖似铁而得名，历地震水患战火屹立近千年，"
    "是开封地面最具代表性的北宋建筑之一。"
)

# 开封城墙 summary：避免未经证实的“第二大”
sites["kaifeng_wall"]["summary"] = (
    "全国重点文物保护单位。地上可见清代包砖城墙，地下叠压历代城址，是立体的城市考古剖面。"
)

# 繁塔 summary：避免把今日形制直接说成九层
sites["fanta"]["summary"] = (
    "开封现存最古老的地面建筑，北宋九层砖塔遗构，因塔身遍嵌佛像砖而有『一砖一佛』之誉；"
    "明代后仅存三层，形成上小下大的独特轮廓。"
)

# 大相国寺：孟元老句保留到 description 即可；summary 已 OK
# 满江红作者争议
for p in sites["yuefei_zhuxian"]["poems"]:
    if p["title"] == "满江红":
        p["author"] = "岳飞（传统署名，学界对作者有讨论）"
        p["note"] = "节录《满江红》。庙中多有题刻，可作现场吟诵；作者归属学界仍有讨论，通常仍归岳飞。"
        log.append("FIX yuefei attribution note")

# 苏轼渑池：确认无误，不动
# 王建北邙：确认真实
# 曹植送应氏：确认真实
# 范成大州桥：确认真实
# 白居易修香山寺记：确认真实，现在挂在巩义石窟——与龙门重复。
# 把巩义石窟改为无诗（避免与龙门重复且贴合度低）
set_poems("gongyi_grottoes", [])

# 子路：论语引文确认
# 北宋皇陵王安石：真实诗，note 可加强与巩义关系——保持
sites["song_ling"]["poems"][0]["note"] = (
    "王安石为北宋名相；诗写汴京风物，与巩义宋陵同属北宋士大夫文化世界。"
)

# 偃师商城 summary 与 description 一致
sites["yanshi_shangcheng"]["summary"] = (
    "商代早期都城遗址，有学者主张即商汤所都『西亳』。"
    "拥有规模可观的宫殿群与人工池苑，是商灭夏后营建的早期都邑之一。"
)

# 郑州商城 summary 保持有归属性
sites["zhengzhou_shangcheng"]["summary"] = (
    "约 3600 年前的商代早期都城，夯土城垣至今仍在地面延续。"
    "有学者主张为商汤所都之『亳』；城市核心区长期延续，是商文明研究的标尺遗址。"
)

# 双槐树/青台：保持“认为/部分学者”措辞（已具备）

# 金村：避免“王陵”当确定结论——名称已是“金村东周王陵”，description 已有“传为”
sites["jincun"]["summary"] = (
    "传为东周天子陵区，20 世纪初遭大规模盗掘，大量精工青铜与玉器流散海外，"
    "深刻影响近代中国考古史与文物流失史。"
)

# 高城：summary 改为与 description 一致的谨慎表述
sites["gaocheng"]["summary"] = (
    "濮阳一带与卫国故都帝丘相关的周代城址，是研究黄河下游列国城邑的重要样本。"
)

# 州桥：确认范成大诗
# 岳飞庙：朱仙镇大捷已有“传说中/史载与传说交织”

# 鸿庆寺 698 赐名：常见说法，保留；可在 note 加“据地方文献与传世记载”

# 写出
out_sites = []
CITY_ORDER = ["三门峡", "洛阳", "郑州", "开封", "濮阳"]
ERA_ORDER = ["仰韶", "龙山", "夏商", "周", "汉唐", "宋"]
for sid in sites:
    out_sites.append(sites[sid])
out_sites.sort(key=lambda s: (
    CITY_ORDER.index(s["city"]) if s["city"] in CITY_ORDER else 99,
    ERA_ORDER.index(s["era"]) if s["era"] in ERA_ORDER else 99,
    s["name"],
))
data["sites"] = out_sites
SRC.write_text(json.dumps(data, ensure_ascii=False, indent=2), encoding="utf-8")
print("\n".join(log))
print("TOTAL", len(out_sites))
print("with poems", sum(1 for s in out_sites if s.get("poems")))
