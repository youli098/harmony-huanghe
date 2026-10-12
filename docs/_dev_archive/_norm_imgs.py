# -*- coding: utf-8 -*-
from pathlib import Path
from PIL import Image

media = Path(r"C:\Users\A\Desktop\harmony_huanghe\entry\src\main\resources\base\media")
for p in list(media.glob("type_*.jpg")) + list(media.glob("city_*.jpg")):
    im = Image.open(p)
    if im.size[0] > 1024 or im.format != "JPEG":
        im = im.convert("RGB")
        if im.size[0] != 1024:
            im = im.resize((1024, 1024), Image.Resampling.LANCZOS)
        im.save(p, "JPEG", quality=82, optimize=True)
    print(p.name, p.stat().st_size)
