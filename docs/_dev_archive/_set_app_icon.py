# -*- coding: utf-8 -*-
"""用整图替换应用图标（layered foreground + startIcon）"""
from pathlib import Path
from PIL import Image

SRC = Path(r'C:\Users\A\xwechat_files\wxid_2o64u5g6wd522_2322\temp\RWTemp\2026-09\63c7eeec8918e4923652f67d2edf6286\b65d2c0d1fd7b822dd8cfb26bb2bc923.jpg')
ROOT = Path(r'C:\Users\A\Desktop\harmony_huanghe')

im = Image.open(SRC).convert('RGB')
# 裁成正方形居中，再放到 1024
w, h = im.size
side = min(w, h)
left = (w - side) // 2
top = (h - side) // 2
sq = im.crop((left, top, left + side, top + side))
full = sq.resize((1024, 1024), Image.Resampling.LANCZOS)
# 前景：整图（含米白底与山河），转 RGBA
fg = full.convert('RGBA')
# 背景：取四角均值作纯色，保证分层时不露空
corners = [
    full.getpixel((4, 4)),
    full.getpixel((full.width - 5, 4)),
    full.getpixel((4, full.height - 5)),
    full.getpixel((full.width - 5, full.height - 5)),
]
bg_rgb = tuple(sum(c[i] for c in corners) // 4 for i in range(3))
bg = Image.new('RGBA', (1024, 1024), bg_rgb + (255,))
start = full.resize((512, 512), Image.Resampling.LANCZOS).convert('RGBA')

targets = [
    ROOT / 'AppScope/resources/base/media',
    ROOT / 'entry/src/main/resources/base/media',
]
for d in targets:
    fg.save(d / 'foreground.png')
    bg.save(d / 'background.png')
    print('wrote', d)

start.save(ROOT / 'entry/src/main/resources/base/media/startIcon.png')
print('startIcon', start.size, 'bg_rgb', bg_rgb)
print('done')
