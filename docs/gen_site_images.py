# -*- coding: utf-8 -*-
"""为 57 处遗址生成互不重样的详情页图文插画（暖琥珀水彩/羊皮纸风格）。

唯一性保证：site id 作为随机种子，驱动色相偏移、构图、纹样、母题摆放与边框花样，
因此即使同年代同类型，成图也不同。
"""
from __future__ import annotations

import hashlib
import json
import math
import random
from pathlib import Path

from PIL import Image, ImageDraw, ImageFilter, ImageFont

ROOT = Path(r"C:\Users\A\Desktop\harmony_huanghe")
SITES = ROOT / r"entry\src\main\resources\rawfile\sites.json"
OUT = ROOT / r"entry\src\main\resources\base\media"
OUT.mkdir(parents=True, exist_ok=True)

W, H = 1280, 720  # 16:9 详情页横图

# 年代主色（底色/主墨/强调）
ERA_PALETTE = {
    "仰韶": {"bg": (232, 196, 160), "ink": (92, 48, 28), "accent": (196, 88, 48), "mist": (250, 228, 196)},
    "龙山": {"bg": (198, 186, 168), "ink": (32, 36, 40), "accent": (70, 90, 88), "mist": (230, 224, 210)},
    "夏商": {"bg": (188, 168, 128), "ink": (52, 42, 28), "accent": (120, 92, 40), "mist": (220, 206, 170)},
    "周": {"bg": (176, 188, 168), "ink": (36, 52, 42), "accent": (90, 110, 70), "mist": (214, 224, 204)},
    "汉唐": {"bg": (214, 168, 120), "ink": (70, 36, 22), "accent": (176, 72, 40), "mist": (246, 214, 176)},
    "宋": {"bg": (200, 192, 178), "ink": (48, 44, 40), "accent": (110, 90, 70), "mist": (236, 230, 218)},
}

# 类型母题：用简单几何拼出辨识度
TYPE_MOTIF = {
    "都城遗址": "city",
    "聚落遗址": "settlement",
    "墓葬群": "tomb",
    "窑址": "kiln",
    "古建筑": "arch",
    "石窟寺": "grotto",
}


def seed_rng(site_id: str) -> random.Random:
    h = hashlib.sha256(site_id.encode("utf-8")).hexdigest()
    return random.Random(int(h[:16], 16))


def lerp(a, b, t):
    return tuple(int(a[i] + (b[i] - a[i]) * t) for i in range(3))


def hexc(c):
    return "#{:02x}{:02x}{:02x}".format(*c)


def vgrad(draw: ImageDraw.ImageDraw, box, c1, c2):
    x0, y0, x1, y1 = box
    for y in range(y0, y1):
        t = (y - y0) / max(1, y1 - y0 - 1)
        draw.line([(x0, y), (x1, y)], fill=lerp(c1, c2, t))


def paper_texture(img: Image.Image, rng: random.Random) -> Image.Image:
    """轻微纸纹噪点，保持水彩纸感。"""
    noise = Image.new("L", img.size)
    px = noise.load()
    w, h = img.size
    for y in range(0, h, 2):
        for x in range(0, w, 2):
            v = 118 + rng.randint(-18, 18)
            px[x, y] = v
            if x + 1 < w:
                px[x + 1, y] = v
            if y + 1 < h:
                px[x, y + 1] = v
            if x + 1 < w and y + 1 < h:
                px[x + 1, y + 1] = v
    noise = noise.filter(ImageFilter.GaussianBlur(0.6))
    overlay = Image.merge("RGB", (noise, noise, noise))
    return Image.blend(img, overlay, 0.07)


def draw_border(img: Image.Image, rng: random.Random, ink, accent):
    d = ImageDraw.Draw(img, "RGBA")
    # 双线外框 + 节点
    d.rounded_rectangle([28, 28, W - 28, H - 28], radius=18, outline=ink + (90,), width=2)
    d.rounded_rectangle([40, 40, W - 40, H - 40], radius=12, outline=accent + (55,), width=1)
    # 四角花样
    for cx, cy in [(40, 40), (W - 40, 40), (40, H - 40), (W - 40, H - 40)]:
        for r in (6, 10, 14):
            d.ellipse([cx - r, cy - r, cx + r, cy + r], outline=accent + (70,), width=1)


def draw_decor_scatter(img: Image.Image, rng: random.Random, accent, ink, era):
    """散落纹样：每站数量/位置/形态都由 seed 决定。"""
    d = ImageDraw.Draw(img, "RGBA")
    n = rng.randint(10, 18)
    for _ in range(n):
        x = rng.randint(70, W - 70)
        y = rng.randint(70, H - 70)
        kind = rng.choice(["dot", "dash", "arc", "diamond", "wave"])
        a = rng.randint(28, 70)
        col = accent if rng.random() < 0.7 else ink
        if kind == "dot":
            r = rng.randint(2, 5)
            d.ellipse([x - r, y - r, x + r, y + r], fill=col + (a,))
        elif kind == "dash":
            L = rng.randint(18, 40)
            ang = rng.uniform(0, math.pi)
            dx, dy = int(L * math.cos(ang)), int(L * math.sin(ang))
            d.line([x - dx, y - dy, x + dx, y + dy], fill=col + (a,), width=2)
        elif kind == "arc":
            r = rng.randint(10, 22)
            d.arc([x - r, y - r, x + r, y + r], rng.randint(0, 180), rng.randint(200, 360),
                  fill=col + (a,), width=2)
        elif kind == "diamond":
            s = rng.randint(4, 8)
            d.polygon([(x, y - s), (x + s, y), (x, y + s), (x - s, y)], outline=col + (a + 10,), width=1)
        else:
            # 小波浪
            pts = []
            amp = rng.randint(3, 6)
            for i in range(8):
                pts.append((x + i * 6, y + int(amp * math.sin(i + rng.random()))))
            if len(pts) >= 2:
                d.line(pts, fill=col + (a,), width=1)


def draw_mountains(d, rng, base_y, color, n=5):
    pts = [(0, H)]
    x = 0
    while x < W:
        peak_h = rng.randint(60, 140)
        w = rng.randint(120, 220)
        pts.append((x, base_y))
        pts.append((x + w // 2, base_y - peak_h))
        pts.append((x + w, base_y))
        x += w
    pts.append((W, H))
    d.polygon(pts, fill=color)


def draw_river(d, rng, color):
    """一条从左下到右上的柔和河道。"""
    y0 = int(H * rng.uniform(0.55, 0.72))
    y1 = int(H * rng.uniform(0.22, 0.38))
    pts = []
    for i in range(40):
        t = i / 39
        x = int(W * t)
        y = int(y0 + (y1 - y0) * t + 18 * math.sin(t * math.pi * rng.uniform(1.2, 2.4) + rng.random()))
        pts.append((x, y))
    # 多层河
    d.line(pts, fill=(255, 255, 255, 70), width=14)
    d.line(pts, fill=color + (140,), width=9)
    d.line(pts, fill=(255, 255, 255, 100), width=3)


def draw_motif_city(d, rng, cx, cy, s, ink, accent):
    """都城：台基 + 宫殿轮廓 + 城墙齿。"""
    # 台基
    d.rounded_rectangle([cx - s, cy + s * 0.2, cx + s, cy + s * 0.55], radius=6, fill=ink + (55,), outline=accent + (120,), width=2)
    # 宫
    d.rectangle([cx - s * 0.55, cy - s * 0.35, cx + s * 0.55, cy + s * 0.2], fill=accent + (90,), outline=ink + (130,), width=2)
    # 顶
    d.polygon([(cx - s * 0.7, cy - s * 0.35), (cx, cy - s * 0.85), (cx + s * 0.7, cy - s * 0.35)],
              fill=ink + (100,), outline=accent + (150,))
    # 城墙齿
    for i in range(9):
        x = cx - s + i * (2 * s / 8)
        d.rectangle([x - 4, cy + s * 0.05, x + 4, cy + s * 0.18], fill=ink + (70,))


def draw_motif_settlement(d, rng, cx, cy, s, ink, accent):
    """聚落：环壕圆 + 成排房址。"""
    for r, w in [(s, 2), (s * 0.72, 1)]:
        d.ellipse([cx - r, cy - r * 0.55, cx + r, cy + r * 0.55], outline=accent + (110,), width=w)
    for i in range(5):
        x = cx - s * 0.55 + i * s * 0.28
        y = cy + (8 if i % 2 else -6)
        d.rounded_rectangle([x, y - 14, x + 22, y + 10], radius=3, fill=ink + (80,), outline=accent + (130,))
        d.polygon([(x - 3, y - 14), (x + 11, y - 28), (x + 25, y - 14)], fill=accent + (90,))


def draw_motif_tomb(d, rng, cx, cy, s, ink, accent):
    """墓葬：封土 + 石像生剪影。"""
    d.polygon([(cx - s * 0.85, cy + s * 0.4), (cx, cy - s * 0.55), (cx + s * 0.85, cy + s * 0.4)],
              fill=ink + (70,), outline=accent + (120,))
    # 神道
    d.line([cx - s * 0.6, cy + s * 0.45, cx + s * 0.6, cy + s * 0.45], fill=accent + (100,), width=2)
    for i, x in enumerate([-0.45, -0.25, 0.25, 0.45]):
        xx = cx + s * x
        d.ellipse([xx - 5, cy + s * 0.2, xx + 5, cy + s * 0.38], fill=ink + (110,))


def draw_motif_kiln(d, rng, cx, cy, s, ink, accent):
    """窑址：窑室 + 烟囱 + 陶片。"""
    d.pieslice([cx - s * 0.7, cy - s * 0.2, cx + s * 0.7, cy + s * 0.7], 180, 360, fill=accent + (100,), outline=ink + (120,), width=2)
    d.rectangle([cx - 10, cy - s * 0.7, cx + 10, cy - s * 0.1], fill=ink + (80,))
    # 烟
    for i in range(3):
        d.arc([cx - 18 + i * 8, cy - s * 0.95 - i * 10, cx + 18 + i * 8, cy - s * 0.7 - i * 10], 0, 180,
              fill=ink + (50,), width=2)
    # 陶片
    for _ in range(4):
        x = cx + rng.randint(-s, s)
        y = cy + rng.randint(20, 50)
        d.ellipse([x - 6, y - 4, x + 6, y + 4], outline=accent + (90,), width=2)


def draw_motif_arch(d, rng, cx, cy, s, ink, accent):
    """古建筑：大殿 + 斗拱轮廓。"""
    d.rectangle([cx - s * 0.75, cy - s * 0.15, cx + s * 0.75, cy + s * 0.45], fill=ink + (60,), outline=accent + (130,), width=2)
    # 歇山顶
    d.polygon([(cx - s * 0.95, cy - s * 0.15), (cx, cy - s * 0.8), (cx + s * 0.95, cy - s * 0.15)],
              fill=accent + (95,), outline=ink + (140,))
    # 柱列
    for i in range(5):
        x = cx - s * 0.55 + i * s * 0.28
        d.line([x, cy - s * 0.05, x, cy + s * 0.4], fill=ink + (100,), width=3)
    # 台阶
    d.rectangle([cx - s * 0.35, cy + s * 0.45, cx + s * 0.35, cy + s * 0.55], fill=ink + (50,))


def draw_motif_grotto(d, rng, cx, cy, s, ink, accent):
    """石窟：崖面 + 拱窟 + 造像光背。"""
    # 崖
    d.polygon([(cx - s * 0.9, cy + s * 0.5), (cx - s * 0.7, cy - s * 0.7),
               (cx + s * 0.7, cy - s * 0.55), (cx + s * 0.9, cy + s * 0.5)], fill=ink + (55,))
    for i, dx in enumerate([-0.4, 0, 0.4]):
        x = cx + s * dx
        # 拱门
        d.pieslice([x - 28, cy - 20, x + 28, cy + 50], 180, 360, fill=(250, 240, 220, 200), outline=accent + (140,), width=2)
        d.rectangle([x - 28, cy + 10, x + 28, cy + 50], fill=(250, 240, 220, 200), outline=accent + (140,))
        # 光背
        r = 12 + i
        d.ellipse([x - r, cy - 8 - r, x + r, cy - 8 + r], outline=accent + (100,), width=2)


MOTIFS = {
    "city": draw_motif_city,
    "settlement": draw_motif_settlement,
    "tomb": draw_motif_tomb,
    "kiln": draw_motif_kiln,
    "arch": draw_motif_arch,
    "grotto": draw_motif_grotto,
}


def load_font(size: int):
    candidates = [
        r"C:\Windows\Fonts\msyh.ttc",
        r"C:\Windows\Fonts\msyhbd.ttc",
        r"C:\Windows\Fonts\simhei.ttf",
        r"C:\Windows\Fonts\simsun.ttc",
    ]
    for p in candidates:
        try:
            return ImageFont.truetype(p, size)
        except Exception:
            continue
    return ImageFont.load_default()


def make_site_card(site: dict) -> Image.Image:
    rng = seed_rng(site["id"])
    era = site["era"]
    typ = site["type"]
    pal = ERA_PALETTE.get(era, ERA_PALETTE["宋"])
    bg, ink, accent, mist = pal["bg"], pal["ink"], pal["accent"], pal["mist"]

    # 全局色相微偏，保证同年代也不重样
    def shift(c, amount):
        return tuple(max(0, min(255, int(v + amount))) for v in c)

    hue_shift = rng.randint(-18, 18)
    bg = shift(bg, hue_shift)
    mist = shift(mist, hue_shift // 2)
    accent = shift(accent, rng.randint(-12, 12))

    img = Image.new("RGB", (W, H), bg)
    d = ImageDraw.Draw(img, "RGBA")

    # 背景渐变（方向随机）
    if rng.random() < 0.5:
        vgrad(d, (0, 0, W, H), mist, bg)
    else:
        vgrad(d, (0, 0, W, H), bg, mist)

    # 远山 / 地平
    draw_mountains(d, rng, int(H * rng.uniform(0.42, 0.55)), ink + (28,), n=rng.randint(4, 7))
    draw_mountains(d, rng, int(H * rng.uniform(0.50, 0.62)), accent + (35,), n=rng.randint(5, 8))

    # 河（约 70% 出现，位置随机）
    if rng.random() < 0.75:
        river_col = lerp((90, 140, 180), accent, 0.25)
        draw_river(d, rng, river_col)

    # 散落纹样
    draw_decor_scatter(img, rng, accent, ink, era)

    # 主母题位置：避开正中，偏左或偏右
    side = -1 if rng.random() < 0.5 else 1
    mx = int(W * (0.62 if side > 0 else 0.38) + rng.randint(-40, 40))
    my = int(H * 0.48 + rng.randint(-30, 30))
    ms = rng.randint(100, 130)
    motif = MOTIFS[TYPE_MOTIF.get(typ, "arch")]
    # 光晕
    for r in range(int(ms * 1.4), int(ms * 0.7), -8):
        d.ellipse([mx - r, my - r * 0.75, mx + r, my + r * 0.75], outline=accent + (18,), width=2)
    motif(d, rng, mx, my, ms, ink, accent)

    # 左侧文字区（与母题错开）
    font_title = load_font(48)
    font_sub = load_font(26)
    font_small = load_font(22)
    tx = 80 if side > 0 else int(W * 0.55)
    # 半透明文字底
    d.rounded_rectangle([tx - 16, 120, min(W - 40, tx + 420), 360], radius=16, fill=(255, 250, 240, 90))

    title = site["name"]
    # 自动换行（>8 字折行）
    if len(title) > 8:
        line1, line2 = title[:8], title[8:]
    else:
        line1, line2 = title, ""
    d.text((tx, 150), line1, font=font_title, fill=ink + (230,))
    if line2:
        d.text((tx, 215), line2, font=font_title, fill=ink + (230,))
        sub_y = 285
    else:
        sub_y = 220
    d.text((tx, sub_y), f"{site['era']} · {site['type']} · {site['city']}", font=font_sub, fill=accent + (220,))

    # 底部说明条
    d.rounded_rectangle([60, H - 110, W - 60, H - 60], radius=14, fill=(40, 28, 16, 55))
    tip = site["summary"]
    if len(tip) > 42:
        tip = tip[:42] + "…"
    d.text((84, H - 98), tip, font=font_small, fill=(255, 248, 236, 220))

    # 边框
    draw_border(img, rng, ink, accent)

    # 纸纹
    img = paper_texture(img, rng)
    # 轻微晕染
    img = img.filter(ImageFilter.GaussianBlur(0.4))
    return img


def main():
    data = json.loads(SITES.read_text(encoding="utf-8"))
    sites = data["sites"]
    print(f"sites: {len(sites)}")
    hashes = []
    for s in sites:
        img = make_site_card(s)
        # 先存 1280，再压到 960 宽控体积
        out = OUT / f"site_{s['id']}.jpg"
        img.save(out, "JPEG", quality=82, optimize=True)
        # 内容指纹，验证唯一
        small = img.resize((16, 9))
        ph = hashlib.md5(small.tobytes()).hexdigest()[:12]
        hashes.append(ph)
        print(f"  {s['id']:20s} {out.name:40s} {out.stat().st_size//1024:4d}KB  hash={ph}")

    uniq = len(set(hashes))
    print(f"unique hashes: {uniq}/{len(hashes)}")
    if uniq != len(hashes):
        from collections import Counter
        c = Counter(hashes)
        dups = [k for k, v in c.items() if v > 1]
        print("DUPLICATES:", dups)
        raise SystemExit(1)
    print("ALL UNIQUE OK")


if __name__ == "__main__":
    main()
