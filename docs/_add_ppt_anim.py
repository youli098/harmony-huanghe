# -*- coding: utf-8 -*-
"""给 gen_pptx.py 补玻璃与入场动画，然后重新生成 PPT"""
from pathlib import Path

# 1) 已在 gen_pptx 顶部写入 set_alpha_fill / glass_card / soft_shadow
# 2) 追加动画逻辑到文件末尾

anim_code = r'''

# ===== 入场动画：每页元素依次淡入 =====
from lxml import etree

PNS = "http://schemas.openxmlformats.org/presentationml/2006/main"


def animate_slide(slide, stagger_ms=110):
    shapes = list(slide.shapes)
    if not shapes:
        return
    for old in slide._element.findall(f"{{{PNS}}}timing"):
        slide._element.remove(old)

    tnLst = etree.Element(f"{{{PNS}}}tnLst")
    par = etree.SubElement(tnLst, f"{{{PNS}}}par")
    root = etree.SubElement(par, f"{{{PNS}}}cTn", id="1", dur="indefinite",
                            restart="never", nodeType="tmRoot")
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
        delay = str(i * stagger_ms)
        cid = 10 + i * 8
        par2 = etree.SubElement(gch, f"{{{PNS}}}par")
        ctn = etree.SubElement(par2, f"{{{PNS}}}cTn", id=str(cid), presetID="10",
                               presetClass="entr", presetSubtype="0", fill="hold",
                               nodeType="afterEffect")
        stc = etree.SubElement(ctn, f"{{{PNS}}}stCondLst")
        etree.SubElement(stc, f"{{{PNS}}}cond", delay=delay)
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
        etree.SubElement(cb2, f"{{{PNS}}}cTn", id=str(cid + 2), dur="400")
        tgt2 = etree.SubElement(cb2, f"{{{PNS}}}tgtEl")
        etree.SubElement(tgt2, f"{{{PNS}}}spTgt", spid=sid)

    timing = etree.Element(f"{{{PNS}}}timing")
    timing.append(tnLst)
    slide._element.append(timing)


for sl in prs.slides:
    animate_slide(sl, stagger_ms=110)

prs.save(OUT)
print("saved", OUT, "slides", len(prs.slides), "glass+fade")
'''

p = Path(r"C:\Users\A\Desktop\harmony_huanghe\docs\gen_pptx.py")
t = p.read_text(encoding="utf-8")
if "def animate_slide" in t:
    print("already has animate_slide")
else:
    # remove trailing save
    t = t.replace('prs.save(OUT)\nprint("saved", OUT, "slides", len(prs.slides))\n', "")
    t = t.replace('prs.save(OUT)\nprint("saved", OUT, "slides", len(prs.slides))', "")
    t = t.rstrip() + "\n" + anim_code
    p.write_text(t, encoding="utf-8")
    print("appended animation")
