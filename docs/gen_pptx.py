# -*- coding: utf-8 -*-
"""黄河记忆 路演 PPT —— 小米发布会（雷军）风格 · 分章节明暗节奏版

风格要点：
  · 强调色唯一：小米橙 #FF6900；辅助色沙金 #D9A45B（内容/数据类章节）
  · 四种底色交替，避免全程纯黑：
        dark   #0A0A0D   常规内容页
        ink    #131318   过渡 / 密集页
        light  #F6F2EC   数字页、对照页（让数字与卡片跳出来）
        orange           海报页 / 章节分隔（满橙底，强对比）
  · 每页固定识别元素：左侧橙条（深色页）+ 右侧章节色带（页码落在色带内）
  · 关键数字放到极大（100pt+），一页只讲一件事
"""
from pathlib import Path
from lxml import etree

from pptx import Presentation
from pptx.util import Cm, Pt
from pptx.dml.color import RGBColor
from pptx.enum.text import PP_ALIGN, MSO_ANCHOR
from pptx.enum.shapes import MSO_SHAPE
from pptx.oxml.ns import qn

OUT = r"C:\Users\A\Desktop\harmony_huanghe\docs\黄河记忆-路演演示文稿.pptx"
MEDIA = Path(r"C:\Users\A\Desktop\harmony_huanghe\entry\src\main\resources\base\media")

# ===== 调色 =====
BLACK = RGBColor(0x0A, 0x0A, 0x0D)
INK = RGBColor(0x13, 0x13, 0x18)
CARD_D = RGBColor(0x1C, 0x1C, 0x23)
CARD_D2 = RGBColor(0x26, 0x26, 0x2F)

LIGHT = RGBColor(0xF6, 0xF2, 0xEC)
LIGHT_BAND = RGBColor(0xE9, 0xE0, 0xD2)
CARD_L = RGBColor(0xFF, 0xFF, 0xFF)

ORANGE = RGBColor(0xFF, 0x69, 0x00)
ORANGE_L = RGBColor(0xFF, 0x9A, 0x4D)
ORANGE_D = RGBColor(0x3A, 0x1D, 0x00)
ORANGE_BAND = RGBColor(0xE0, 0x5C, 0x00)
GOLD = RGBColor(0xD9, 0xA4, 0x5B)
GOLD_D = RGBColor(0x3A, 0x2A, 0x12)

WHITE = RGBColor(0xFF, 0xFF, 0xFF)
GRAY = RGBColor(0x9B, 0x9B, 0xA1)
GRAY2 = RGBColor(0x6C, 0x6C, 0x74)
INK_T = RGBColor(0x1B, 0x1B, 0x20)
INK_T2 = RGBColor(0x6B, 0x63, 0x57)
INK_T3 = RGBColor(0x9C, 0x93, 0x86)
CREAM = RGBColor(0xFF, 0xE2, 0xCC)
CREAM2 = RGBColor(0xFF, 0xC9, 0x9E)

FONT = "微软雅黑"
prs = Presentation()
prs.slide_width = Cm(33.867)
prs.slide_height = Cm(19.05)
BLANK = prs.slide_layouts[6]
W, H = prs.slide_width, prs.slide_height
LEFT = Cm(2.6)
CONTENT_W = Cm(28.6)
BAND_X = Cm(31.9)
BAND_W = Cm(1.967)

# 各底色文字配色表 (主 / 次 / 三级)
THEME = {
    "dark": (WHITE, GRAY, GRAY2),
    "ink": (WHITE, GRAY, GRAY2),
    "light": (INK_T, INK_T2, INK_T3),
    "orange": (WHITE, CREAM, CREAM2),
}


def _set_font(run, size, bold, color):
    run.font.size = Pt(size)
    run.font.bold = bold
    run.font.color.rgb = color
    run.font.name = FONT
    rPr = run._r.get_or_add_rPr()
    ea = rPr.find(qn("a:ea"))
    if ea is None:
        ea = rPr.makeelement(qn("a:ea"), {})
        rPr.append(ea)
    ea.set("typeface", FONT)


def tx(s, x, y, w, h, lines, align=PP_ALIGN.LEFT, anchor=MSO_ANCHOR.TOP, spacing=1.12):
    tb = s.shapes.add_textbox(x, y, w, h)
    tf = tb.text_frame
    tf.word_wrap = True
    tf.vertical_anchor = anchor
    for i, item in enumerate(lines):
        txt, size, bold, color = item[0], item[1], item[2], item[3]
        sa = item[4] if len(item) > 4 else 4
        p = tf.paragraphs[0] if i == 0 else tf.add_paragraph()
        p.alignment = align
        p.space_after = Pt(sa)
        p.line_spacing = spacing
        r = p.add_run()
        r.text = txt
        _set_font(r, size, bold, color)
    return tb


def rect(s, x, y, w, h, fill=CARD_D, rounded=False, radius=0.08, line=None):
    kind = MSO_SHAPE.ROUNDED_RECTANGLE if rounded else MSO_SHAPE.RECTANGLE
    sp = s.shapes.add_shape(kind, x, y, w, h)
    if rounded:
        try:
            sp.adjustments[0] = radius
        except Exception:
            pass
    sp.fill.solid()
    sp.fill.fore_color.rgb = fill
    if line is None:
        sp.line.fill.background()
    else:
        sp.line.color.rgb = line
        sp.line.width = Pt(0.75)
    sp.shadow.inherit = False
    return sp


def rule(s, x, y, w, color=ORANGE, t=0.09):
    return rect(s, x, y, w, Cm(t), fill=color)


def page(mode="dark", accent="gold"):
    s = prs.slides.add_slide(BLANK)
    s.background.fill.solid()
    s.background.fill.fore_color.rgb = {
        "dark": BLACK, "ink": INK, "light": LIGHT, "orange": ORANGE,
    }[mode]
    if mode in ("dark", "ink"):
        rect(s, Cm(0), Cm(0), Cm(0.14), H, fill=ORANGE)
        rect(s, BAND_X, Cm(0), BAND_W, H, fill=ORANGE_D if accent == "orange" else GOLD_D)
    elif mode == "light":
        rect(s, Cm(0), Cm(0), W, Cm(0.26), fill=ORANGE)
        rect(s, BAND_X, Cm(0.26), BAND_W, H - Cm(0.26), fill=LIGHT_BAND)
    elif mode == "orange":
        rect(s, Cm(0), Cm(0), Cm(0.14), H, fill=WHITE)
        rect(s, BAND_X, Cm(0), BAND_W, H, fill=ORANGE_BAND)
    return s


def pageno(s, n, mode="dark"):
    """页码落在右侧色带内，颜色按色带底色取，保证对比度"""
    c = {
        "dark": RGBColor(0xE8, 0xDF, 0xCF),   # 深底：色带是暗金/暗橙，页码用暖白
        "ink": RGBColor(0xE8, 0xDF, 0xCF),
        "light": INK_T2,                       # 浅底：色带是米色，页码用中灰
        "orange": CREAM2,                      # 橙底：色带是深橙，页码用浅橙
    }[mode]
    tx(s, Cm(32.15), Cm(17.2), Cm(1.5), Cm(1.1),
       [(n, 11, False, c)], align=PP_ALIGN.CENTER)


def head(s, no, title, mode="dark", accent=ORANGE, sub=None):
    P, S = THEME[mode][0], THEME[mode][1]
    tx(s, LEFT, Cm(1.35), Cm(4), Cm(1.2), [(no, 15, True, accent)])
    tx(s, Cm(6.2), Cm(1.15), Cm(23), Cm(1.8), [(title, 30, True, P)])
    if sub:
        tx(s, Cm(6.2), Cm(3.45), Cm(23), Cm(1.2), [(sub, 13, False, S)])
    rule(s, LEFT, Cm(2.95), Cm(3.2), accent)


def big(s, x, y, txt, size=120, color=ORANGE, w=None, align=PP_ALIGN.LEFT):
    ww = w if w else Cm(16)
    return tx(s, x, y, ww, Cm(size / 72 * 2.54 + 1.6), [(txt, size, True, color)], align=align, spacing=0.95)


def pic(s, path, x, y, h=None, w=None):
    p = Path(path)
    if not p.exists():
        return
    if h and w:
        s.shapes.add_picture(str(p), x, y, width=w, height=h)
    elif h:
        s.shapes.add_picture(str(p), x, y, height=h)
    else:
        s.shapes.add_picture(str(p), x, y, width=w)


# ==================== 01 封面（dark + 插画）====================
s = page("dark", "orange")
pic(s, MEDIA / "map_bg.jpg", Cm(19.8), Cm(3.8), h=Cm(11.4))
rect(s, Cm(19.4), Cm(3.2), Cm(12.2), Cm(12.2), fill=BLACK, rounded=True, radius=0.03, line=ORANGE)
tx(s, LEFT, Cm(2.0), Cm(18), Cm(1.0), [("赛题一 · OpenHarmony 应用开发", 12, False, GRAY)])
rule(s, LEFT, Cm(3.3), Cm(2.4))
big(s, LEFT, Cm(4.0), "黄河记忆", size=64, color=WHITE, w=Cm(17))
tx(s, LEFT, Cm(10.0), Cm(16), Cm(1.2), [("黄河文化分布式数字档案", 22, False, GOLD)])
rule(s, LEFT, Cm(11.9), Cm(1.6), color=ORANGE, t=0.05)
tx(s, LEFT, Cm(12.6), Cm(16), Cm(1.4),
   [("让每一台设备，都成为一座随身携带的黄河文化馆", 15, False, ORANGE_L)])
for i, (n, lab) in enumerate([("57", "处文化遗产"), ("5", "座沿线城市"), ("6", "个年代")]):
    x = Cm(2.6 + i * 5.4)
    big(s, x, Cm(15.0), n, size=30, color=ORANGE, w=Cm(4.6))
    tx(s, x, Cm(16.9), Cm(4.6), Cm(1.0), [(lab, 11, False, GRAY2)])

# ==================== 02 问题（ink）====================
s = page("ink", "gold")
tx(s, LEFT, Cm(2.0), Cm(22), Cm(2.2), [("我们面对的，是三个断层", 34, True, WHITE)])
rule(s, LEFT, Cm(4.6), Cm(2.4))
for i, (t, d) in enumerate([
    ("内容碎片化", "资料散落在百科与论文，没有统一档案结构"),
    ("检索维度单一", "只能按名称搜，无法按年代 / 类型 / 城市系统浏览"),
    ("跨设备不接续", "手机收藏的，换平板要从头再来，研学过程被打断"),
]):
    y = Cm(6.4 + i * 3.9)
    rect(s, LEFT, y, CONTENT_W, Cm(3.2), fill=CARD_D2, rounded=True)
    rect(s, LEFT, y, Cm(0.16), Cm(3.2), fill=GOLD)
    tx(s, Cm(4.0), y + Cm(0.35), Cm(3.2), Cm(1.2), [(f"0{i+1}", 20, True, GOLD)])
    tx(s, Cm(7.6), y + Cm(0.42), Cm(12), Cm(1.3), [(t, 20, True, WHITE)])
    tx(s, Cm(7.6), y + Cm(1.85), Cm(22), Cm(1.1), [(d, 13, False, GRAY)])
pageno(s, "02", "ink")

# ==================== 03 解法（orange 海报页）====================
s = page("orange")
tx(s, LEFT, Cm(4.8), Cm(24), Cm(1.2), [("解法", 15, True, WHITE)])
rule(s, LEFT, Cm(6.2), Cm(2.4), color=WHITE, t=0.06)
tx(s, LEFT, Cm(7.6), Cm(28), Cm(6.0),
   [("把黄河文化，", 46, True, WHITE, 10), ("装进一台随身的记忆库", 46, True, WHITE)])
tx(s, LEFT, Cm(14.6), Cm(28), Cm(1.4),
   [("五城 · 五十七处 · 六层档案 · 跨设备自动接续", 17, False, CREAM)])
pageno(s, "03", "orange")

# ==================== 04 数字（light）====================
s = page("light")
head(s, "04", "内容规模", "light", ORANGE, "全部经史实逐条核查")
big(s, LEFT, Cm(4.2), "57", size=132, color=ORANGE, w=Cm(14))
tx(s, LEFT, Cm(13.8), Cm(14), Cm(1.4), [("处文化遗产", 26, True, INK_T)])
tx(s, LEFT, Cm(15.6), Cm(14), Cm(1.2), [("覆盖五座沿黄城市与六个年代", 12, False, INK_T3)])
for i, (n, lab) in enumerate([("5", "座城市"), ("6", "个年代"), ("6", "层档案"), ("57", "张唯一插画")]):
    y = Cm(5.6 + i * 2.9)
    rect(s, Cm(17.6), y, Cm(12.9), Cm(2.3), fill=CARD_L, rounded=True)
    tx(s, Cm(18.6), y + Cm(0.5), Cm(4), Cm(1.4), [(n, 24, True, ORANGE)])
    tx(s, Cm(23.4), y + Cm(0.72), Cm(6.6), Cm(1.2), [(lab, 14, False, INK_T)])
pageno(s, "04", "light")

# ==================== 05 能力总览（dark）====================
s = page("dark", "gold")
head(s, "05", "能力总览", "dark", GOLD, "赛题 5 项必做全部落地，3 项加分项全部覆盖")
feats = [
    ("F1", "三维检索 + 全文"), ("F2", "六层结构化档案"), ("F3", "收藏 · 标签 · 笔记"),
    ("F4", "分布式自动同步"), ("F5", "离线全量浏览"), ("F6", "行为化智能推荐"),
    ("F7", "黄河交互地图"), ("F8", "多端协同编辑"), ("F9", "分布式备份恢复"),
    ("F10", "主题标签聚合"), ("F11", "笔记合并成档"), ("F12", "学习进度画像"),
]
for i, (fid, name) in enumerate(feats):
    col, row = i % 3, i // 3
    x = Cm(2.6 + col * 9.4)
    y = Cm(5.7 + row * 2.85)
    rect(s, x, y, Cm(8.8), Cm(2.35), fill=CARD_D, rounded=True)
    tx(s, x + Cm(0.7), y + Cm(0.58), Cm(2), Cm(1.2), [(fid, 13, True, GOLD)])
    tx(s, x + Cm(2.9), y + Cm(0.6), Cm(5.6), Cm(1.2), [(name, 13, False, WHITE)])
pageno(s, "05")

# ==================== 06 必做① 三维检索（dark）====================
s = page("dark", "gold")
head(s, "06", "必做① 资源展示与检索", "dark", GOLD, "三个维度任意组合 + 关键词全文检索")
dims = [
    ("年代", "仰韶 → 龙山 → 夏商\n→ 周 → 汉唐 → 宋", "6 类"),
    ("类型", "都城遗址 / 墓葬群\n/ 窑址 / 古建筑", "6 类"),
    ("城市", "三门峡 · 洛阳\n· 郑州 · 开封 · 濮阳", "5 城"),
]
for i, (t, d, n) in enumerate(dims):
    x = Cm(2.6 + i * 9.4)
    rect(s, x, Cm(5.9), Cm(8.8), Cm(7.4), fill=CARD_D, rounded=True)
    tx(s, x + Cm(0.9), Cm(6.6), Cm(7), Cm(1.0), [(n, 12, False, GOLD)])
    tx(s, x + Cm(0.9), Cm(7.8), Cm(7.2), Cm(1.6), [(t, 26, True, WHITE)])
    tx(s, x + Cm(0.9), Cm(10.0), Cm(7.2), Cm(3.2), [(d, 12, False, GRAY)], spacing=1.5)
rect(s, LEFT, Cm(14.5), CONTENT_W, Cm(2.9), fill=CARD_D, rounded=True)
rect(s, LEFT, Cm(14.5), Cm(0.16), Cm(2.9), fill=GOLD)
tx(s, Cm(4.0), Cm(15.15), Cm(26), Cm(1.4),
   [("关键词命中范围：名称 · 正文 · 考古发现 · 历史事件 · 诗词 · 文旅 · 标签", 14, False, WHITE)])
pageno(s, "06")

# ==================== 07 必做① 六层档案（ink）====================
s = page("ink", "gold")
head(s, "07", "必做① 六层结构化档案", "ink", GOLD, "每处遗址都是一份可考据的档案，不是百科摘抄")
six = [("01", "概览", "定位历史地位"), ("02", "图文介绍", "唯一插画 + 正文"),
       ("03", "考古发现", "发掘要点"), ("04", "历史事件", "按年份编排"),
       ("05", "相关诗词", "传世名篇"), ("06", "现代文旅", "服务线下探访")]
for i, (no, t, d) in enumerate(six):
    col, row = i % 3, i // 3
    x = Cm(2.6 + col * 9.4)
    y = Cm(5.9 + row * 5.2)
    rect(s, x, y, Cm(8.8), Cm(4.5), fill=CARD_D2, rounded=True)
    rect(s, x, y, Cm(8.8), Cm(0.16), fill=GOLD)
    tx(s, x + Cm(0.8), y + Cm(0.55), Cm(7), Cm(1.0), [(no, 12, False, GRAY2)])
    tx(s, x + Cm(0.8), y + Cm(1.7), Cm(7.2), Cm(1.4), [(t, 19, True, WHITE)])
    tx(s, x + Cm(0.8), y + Cm(3.15), Cm(7.2), Cm(1.0), [(d, 11, False, GRAY)])
pageno(s, "07", "ink")

# ==================== 08 必做② 收藏与笔记（light）====================
s = page("light")
head(s, "08", "必做② 个人收藏与笔记", "light", ORANGE, "收藏可打标签，笔记自动带毫秒时间戳")
rect(s, LEFT, Cm(5.9), Cm(13.6), Cm(10.4), fill=CARD_L, rounded=True)
tx(s, Cm(3.5), Cm(6.6), Cm(11.6), Cm(1.0), [("收藏标签分类", 15, True, ORANGE)])
for i, t in enumerate(["待实地探访", "已去过", "研究资料", "自定义主题标签"]):
    tx(s, Cm(3.6), Cm(8.3 + i * 1.75), Cm(11.6), Cm(1.3), [("·  " + t, 14, False, INK_T)])
tx(s, Cm(3.6), Cm(15.2), Cm(11.6), Cm(1.0), [("即改即写库，随同步扩散", 11, False, INK_T3)])
rect(s, Cm(17.6), Cm(5.9), Cm(12.9), Cm(10.4), fill=CARD_L, rounded=True)
tx(s, Cm(18.5), Cm(6.6), Cm(11.6), Cm(1.0), [("自定义笔记", 15, True, ORANGE)])
for i, t in enumerate(["文字 + 毫秒时间戳", "标签归类", "按遗址汇总查看", "可编辑 / 删除 / 排序"]):
    tx(s, Cm(18.6), Cm(8.3 + i * 1.75), Cm(11.6), Cm(1.3), [("·  " + t, 14, False, INK_T)])
tx(s, Cm(18.6), Cm(15.2), Cm(11.6), Cm(1.0), [("打开详情自动记学习进度", 11, False, INK_T3)])
pageno(s, "08", "light")

# ==================== 09 必做③ 分布式核心（dark + 橙框）====================
s = page("dark", "orange")
head(s, "09", "必做③ 分布式数据管理", "dark", ORANGE, "赛题里唯一被列为「必须」的鸿蒙特色能力，也是本作品的主线")
rect(s, LEFT, Cm(6.0), Cm(11.4), Cm(8.6), fill=CARD_D, rounded=True, line=ORANGE)
tx(s, LEFT, Cm(6.9), Cm(11.4), Cm(1.2), [("手机端", 17, True, WHITE)], align=PP_ALIGN.CENTER)
for i, t in enumerate(["收藏 / 笔记 / 学习进度", "写入即触发同步", "零手动操作"]):
    tx(s, LEFT, Cm(8.9 + i * 1.75), Cm(11.4), Cm(1.2), [(t, 13, False, GRAY)], align=PP_ALIGN.CENTER)
tx(s, Cm(14.4), Cm(9.2), Cm(4.4), Cm(2.2), [("→", 36, True, ORANGE)], align=PP_ALIGN.CENTER)
tx(s, Cm(14.2), Cm(11.6), Cm(4.8), Cm(1.0), [("autoSync", 11, False, GRAY2)], align=PP_ALIGN.CENTER)
rect(s, Cm(19.6), Cm(6.0), Cm(11.4), Cm(8.6), fill=CARD_D, rounded=True, line=ORANGE)
tx(s, Cm(19.6), Cm(6.9), Cm(11.4), Cm(1.2), [("平板端", 17, True, WHITE)], align=PP_ALIGN.CENTER)
for i, t in enumerate(["列表自动刷新", "标注来源设备", "冲突按最新时间戳收敛"]):
    tx(s, Cm(19.6), Cm(8.9 + i * 1.75), Cm(11.4), Cm(1.2), [(t, 13, False, GRAY)], align=PP_ALIGN.CENTER)
rect(s, LEFT, Cm(15.6), CONTENT_W, Cm(2.1), fill=CARD_D, rounded=True)
tx(s, Cm(4.0), Cm(16.1), Cm(26), Cm(1.2),
   [("写入即同步 ＋ 15 秒心跳兜底 ＋ dataChange 订阅刷新", 13, False, ORANGE_L)])
pageno(s, "09")

# ==================== 10 必做③ 同步面板（ink）====================
s = page("ink", "orange")
head(s, "10", "必做③ 同步状态可视化", "ink", ORANGE, "赛题点名的三个指标，全部实时展示")
for i, (n, lab) in enumerate([("100%", "手机 → 平板 同步进度"), ("14:32", "最后同步时间"), ("0 条", "冲突记录数")]):
    x = Cm(2.6 + i * 9.4)
    rect(s, x, Cm(5.9), Cm(8.8), Cm(4.2), fill=CARD_D2, rounded=True)
    tx(s, x + Cm(0.9), Cm(6.7), Cm(7.2), Cm(1.8), [(n, 30, True, ORANGE)])
    tx(s, x + Cm(0.9), Cm(9.0), Cm(7.4), Cm(1.0), [(lab, 11, False, GRAY)])
rect(s, LEFT, Cm(11.0), CONTENT_W, Cm(5.4), fill=CARD_D2, rounded=True)
tx(s, Cm(3.6), Cm(11.8), Cm(26), Cm(1.0), [("同步键空间", 14, True, ORANGE)])
for i, t in enumerate(["fav: 收藏与标签", "note: 笔记", "progress: 学习进度",
                       "coedit: 协同共建", "backup: 备份包"]):
    tx(s, Cm(3.6 + (i % 3) * 9.4), Cm(13.2 + (i // 3) * 1.7), Cm(9.0), Cm(1.2),
       [("·  " + t, 12, False, WHITE)])
pageno(s, "10", "ink")

# ==================== 11 必做④⑤ 离线与推荐（light）====================
s = page("light")
head(s, "11", "必做④⑤ 离线浏览 与 智能推荐", "light", ORANGE)
rect(s, LEFT, Cm(5.9), Cm(13.6), Cm(10.4), fill=CARD_L, rounded=True)
tx(s, Cm(3.5), Cm(6.6), Cm(11.6), Cm(1.0), [("离线内容浏览", 15, True, ORANGE)])
for i, t in enumerate(["全部图文随安装预置", "零网络依赖，全内存检索", "博物馆 / 弱网现场可用", "联网后自动补同步"]):
    tx(s, Cm(3.6), Cm(8.3 + i * 1.75), Cm(11.6), Cm(1.3), [("·  " + t, 13, False, INK_T)])
rect(s, Cm(17.6), Cm(5.9), Cm(12.9), Cm(10.4), fill=CARD_L, rounded=True)
tx(s, Cm(18.5), Cm(6.6), Cm(11.6), Cm(1.0), [("智能关联推荐", 15, True, ORANGE)])
for i, t in enumerate(["基于收藏 + 浏览行为", "同期 / 同城 / 同类型加权", "规则透明可解释", "越用越贴合个人脉络"]):
    tx(s, Cm(18.6), Cm(8.3 + i * 1.75), Cm(11.6), Cm(1.3), [("·  " + t, 13, False, INK_T)])
pageno(s, "11", "light")

# ==================== 12 章节页：技术实现（orange）====================
s = page("orange")
tx(s, LEFT, Cm(5.6), Cm(24), Cm(1.2), [("第 三 部 分", 15, True, WHITE)])
rule(s, LEFT, Cm(7.0), Cm(2.4), color=WHITE, t=0.06)
big(s, LEFT, Cm(8.4), "技术实现", size=54, color=WHITE, w=Cm(22))
tx(s, LEFT, Cm(14.4), Cm(28), Cm(1.4),
   [("四层架构 · 分布式同步模型 · 四个真实踩坑", 17, False, CREAM)])
pageno(s, "12", "orange")

# ==================== 13 技术架构（dark）====================
s = page("dark", "gold")
head(s, "13", "技术架构", "dark", GOLD, "ArkTS + ArkUI 声明式，四层单向依赖，纯北向应用")
layers = [
    ("表现层", "暖琥珀金 · 毛玻璃 · 四 Tab 悬浮导航"),
    ("页面层", "首页 / 探索 / 笔记 / 我的 / 详情 / 城市"),
    ("服务层", "SiteRepository 检索推荐 · UserStore 同步"),
    ("数据层", "预置 JSON 档案 ＋ distributedKVStore"),
]
for i, (t, d) in enumerate(layers):
    y = Cm(6.1 + i * 2.75)
    rect(s, LEFT, y, CONTENT_W, Cm(2.25), fill=CARD_D, rounded=True)
    rect(s, LEFT, y, Cm(0.16), Cm(2.25), fill=GOLD if i % 2 == 0 else ORANGE)
    tx(s, Cm(4.0), y + Cm(0.52), Cm(6), Cm(1.2), [(t, 15, True, WHITE)])
    tx(s, Cm(10.6), y + Cm(0.58), Cm(19), Cm(1.2), [(d, 13, False, GRAY)])
pageno(s, "13")

# ==================== 14 技术难点（ink）====================
s = page("ink", "gold")
head(s, "14", "技术难点与踩坑", "ink", GOLD, "四个真实问题与真实解法")
issues = [
    ("新 SDK 破坏性变更", "同步枚举改名、可信设备接口移除、Entry.value 变包装对象", "直接读 SDK 声明文件确认"),
    ("Canvas 性能陷阱", "60ms 全幅重绘拖垮主线程，应用卡到无法响应", "底图改静态插画 + 属性动画"),
    ("页面转场割裂", "弹簧曲线吃掉时长参数，飞层没铺满就跳转", "统一曲线 + 关掉系统默认转场"),
    ("冲突漏检", "回调到达时本地已是新值，冲突数永远为 0", "写入前快照本地时间戳再比对"),
]
for i, (t, d, fix) in enumerate(issues):
    y = Cm(5.7 + i * 2.85)
    rect(s, LEFT, y, CONTENT_W, Cm(2.35), fill=CARD_D2, rounded=True)
    rect(s, LEFT, y, Cm(0.16), Cm(2.35), fill=GOLD)
    tx(s, Cm(4.0), y + Cm(0.45), Cm(8), Cm(1.2), [(t, 14, True, WHITE)])
    tx(s, Cm(12.6), y + Cm(0.42), Cm(18), Cm(1.3), [(d, 11, False, GRAY)])
    tx(s, Cm(12.6), y + Cm(1.45), Cm(18), Cm(1.0), [("→  " + fix, 11, False, GOLD)])
pageno(s, "14", "ink")

# ==================== 15 加分项（light）====================
s = page("light")
head(s, "15", "创新拓展：3 项加分全覆盖", "light", ORANGE)
add = [
    ("01", "主题聚合与个人知识库", "自定义文化主题标签 + 知识节点网络可视化，以本遗址为中心连出同年代 / 同城 / 同类型"),
    ("02", "分布式备份与恢复", "收藏 · 笔记 · 主题标签 · 共建 · 文档一次打包，备份包随同步扩散，任一设备一键还原"),
    ("03", "多端协同编辑", "补充 · 修改 · 合并 · 排序，多条笔记合并为结构化研学文档"),
]
for i, (no, t, d) in enumerate(add):
    y = Cm(5.7 + i * 3.9)
    rect(s, LEFT, y, CONTENT_W, Cm(3.3), fill=CARD_L, rounded=True)
    tx(s, Cm(4.0), y + Cm(0.85), Cm(2), Cm(1.2), [(no, 16, True, ORANGE)])
    tx(s, Cm(7.0), y + Cm(0.4), Cm(13), Cm(1.3), [(t, 17, True, INK_T)])
    tx(s, Cm(7.0), y + Cm(1.85), Cm(22), Cm(1.3), [(d, 11, False, INK_T2)], spacing=1.35)
pageno(s, "15", "light")

# ==================== 16 现场演示（dark）====================
s = page("dark", "gold")
head(s, "16", "现场演示", "dark", GOLD, "五个镜头：地图 → 检索 → 六层档案 → 双设备同步 → 备份恢复")
demos = ["① 地图五城节点", "② 三维组合筛选", "③ 六层档案滚动", "④ 手机收藏 → 平板自动出现", "⑤ 一键备份与恢复"]
for i, t in enumerate(demos):
    y = Cm(5.9 + i * 2.35)
    rect(s, LEFT, y, Cm(13.6), Cm(1.9), fill=CARD_D, rounded=True)
    rect(s, LEFT, y, Cm(0.16), Cm(1.9), fill=GOLD)
    tx(s, Cm(4.0), y + Cm(0.35), Cm(11.8), Cm(1.2), [(t, 14, False, WHITE)])
rect(s, Cm(17.6), Cm(5.9), Cm(12.9), Cm(10.2), fill=CARD_D2, rounded=True)
tx(s, Cm(17.6), Cm(10.4), Cm(12.9), Cm(1.2),
   [("【实拍占位】双设备并排录屏", 13, False, GRAY)], align=PP_ALIGN.CENTER)
pageno(s, "16")

# ==================== 17 测试与下一步（ink）====================
s = page("ink", "gold")
head(s, "17", "测试与下一步", "ink", GOLD)
rect(s, LEFT, Cm(5.9), Cm(13.6), Cm(10.2), fill=CARD_D2, rounded=True)
tx(s, Cm(3.5), Cm(6.6), Cm(11.6), Cm(1.0), [("已验证", 15, True, GOLD)])
for i, t in enumerate(["命令行 assembleHap 构建通过", "单端检索 / 收藏 / 笔记 / 离线 通过",
                       "57 处档案六层内容零缺项", "全项目零网络依赖"]):
    tx(s, Cm(3.6), Cm(8.3 + i * 1.75), Cm(11.6), Cm(1.3), [("·  " + t, 13, False, WHITE)])
rect(s, Cm(17.6), Cm(5.9), Cm(12.9), Cm(10.2), fill=CARD_D2, rounded=True)
tx(s, Cm(18.5), Cm(6.6), Cm(11.6), Cm(1.0), [("下一步", 15, True, GOLD)])
for i, t in enumerate(["双设备实测回填测试结果", "录制 5 分钟演示视频",
                       "实景图片与语音导览", "可交互文化脉络知识图谱"]):
    tx(s, Cm(18.6), Cm(8.3 + i * 1.75), Cm(11.6), Cm(1.3), [("·  " + t, 13, False, WHITE)])
pageno(s, "17", "ink")

# ==================== 18 结尾（orange）====================
s = page("orange")
tx(s, LEFT, Cm(5.8), Cm(6), Cm(1.2), [("END", 15, True, WHITE)])
rule(s, LEFT, Cm(7.2), Cm(2.4), color=WHITE, t=0.06)
big(s, LEFT, Cm(8.6), "黄河记忆", size=54, color=WHITE, w=Cm(22))
tx(s, LEFT, Cm(14.6), Cm(28), Cm(1.6),
   [("让每一台设备，都成为一座随身携带的黄河文化馆", 18, False, CREAM)])
tx(s, LEFT, Cm(16.8), Cm(20), Cm(1.2), [("谢谢各位评委", 13, False, CREAM2)])

# ==================== 入场动画（默认关闭）====================
# 为什么要关：原实现给"每一个形状"都挂了淡入，并按 80ms 逐个叠加。
# 本 deck 平均每页 20.8 个形状（P5 多达 43 个）→ 翻页后 1.6~3.4 秒内页面是
# 残缺的；更糟的是背景色块（左侧橙条、右侧色带、顶部橙带）也被套上了动画，
# 所以点击翻页的第一眼就是一片空白 —— 就是"每次点击中间都有割裂感空白"的来源。
# 发布会风格的幻灯片本来就是静帧硬切，节奏由讲者控制，不需要逐元素入场。
WITH_ANIM = False

PNS = "http://schemas.openxmlformats.org/presentationml/2006/main"


def anim(slide):
    shapes = list(slide.shapes)
    for old in slide._element.findall(f"{{{PNS}}}timing"):
        slide._element.remove(old)
    if not shapes:
        return
    tnLst = etree.Element(f"{{{PNS}}}tnLst")
    par = etree.SubElement(tnLst, f"{{{PNS}}}par")
    root = etree.SubElement(par, f"{{{PNS}}}cTn", id="1", dur="indefinite", restart="never", nodeType="tmRoot")
    child = etree.SubElement(root, f"{{{PNS}}}childTnLst")
    seq = etree.SubElement(child, f"{{{PNS}}}seq", concurrent="1", nextAc="seek")
    main = etree.SubElement(seq, f"{{{PNS}}}cTn", id="2", dur="indefinite", nodeType="mainSeq")
    mainChild = etree.SubElement(main, f"{{{PNS}}}childTnLst")
    gpar = etree.SubElement(mainChild, f"{{{PNS}}}par")
    g = etree.SubElement(gpar, f"{{{PNS}}}cTn", id="3", fill="hold")
    gst = etree.SubElement(g, f"{{{PNS}}}stCondLst")
    cond = etree.SubElement(gst, f"{{{PNS}}}cond", evt="onBegin", delay="0")
    etree.SubElement(cond, f"{{{PNS}}}tn", val="2")
    gch = etree.SubElement(g, f"{{{PNS}}}childTnLst")
    for i, sh in enumerate(shapes):
        sid = str(sh.shape_id)
        cid = 10 + i * 8
        par2 = etree.SubElement(gch, f"{{{PNS}}}par")
        ctn = etree.SubElement(par2, f"{{{PNS}}}cTn", id=str(cid), presetID="10",
                               presetClass="entr", presetSubtype="0", fill="hold", nodeType="afterEffect")
        stc = etree.SubElement(ctn, f"{{{PNS}}}stCondLst")
        etree.SubElement(stc, f"{{{PNS}}}cond", delay=str(i * 80))
        ch2 = etree.SubElement(ctn, f"{{{PNS}}}childTnLst")
        st = etree.SubElement(ch2, f"{{{PNS}}}set")
        cb = etree.SubElement(st, f"{{{PNS}}}cBhvr")
        ctn2 = etree.SubElement(cb, f"{{{PNS}}}cTn", id=str(cid + 1), dur="1", fill="hold")
        stc2 = etree.SubElement(ctn2, f"{{{PNS}}}stCondLst")
        etree.SubElement(stc2, f"{{{PNS}}}cond", delay="0")
        tgt = etree.SubElement(cb, f"{{{PNS}}}tgtEl")
        etree.SubElement(tgt, f"{{{PNS}}}spTgt", spid=sid)
        anl = etree.SubElement(cb, f"{{{PNS}}}attrNameLst")
        an = etree.SubElement(anl, f"{{{PNS}}}attrName")
        an.text = "style.visibility"
        to = etree.SubElement(st, f"{{{PNS}}}to")
        etree.SubElement(to, f"{{{PNS}}}strVal", val="visible")
        ae = etree.SubElement(ch2, f"{{{PNS}}}animEffect", transition="in", filter="fade")
        cb2 = etree.SubElement(ae, f"{{{PNS}}}cBhvr")
        etree.SubElement(cb2, f"{{{PNS}}}cTn", id=str(cid + 2), dur="300")
        tgt2 = etree.SubElement(cb2, f"{{{PNS}}}tgtEl")
        etree.SubElement(tgt2, f"{{{PNS}}}spTgt", spid=sid)
    timing = etree.Element(f"{{{PNS}}}timing")
    timing.append(tnLst)
    slide._element.append(timing)


if WITH_ANIM:
    for sl in prs.slides:
        anim(sl)
else:
    # 兜底：清掉可能残留的 timing 节点，保证每页都是静帧
    for sl in prs.slides:
        for old in sl._element.findall(f"{{{PNS}}}timing"):
            sl._element.remove(old)

prs.save(OUT)
print("saved", OUT, "slides", len(prs.slides), "anim", WITH_ANIM)
