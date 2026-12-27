# -*- coding: utf-8 -*-
"""把滑动核对截图拼成两张图：sw_<label>_a.png（end=左滑露出的按钮）/_b.png（start=右滑露出的按钮）"""
import pathlib
import sys
from PIL import Image
label = sys.argv[1]
base = str(pathlib.Path(__file__).resolve().parents[3] / "docs" / "阶段3" / "verify") + "/"
def sheet(names, out):
    ims = [Image.open(base + n).convert("RGB") for n in names]
    w, h = ims[0].size
    th = 1200; tw = int(w * th / h)
    s = Image.new("RGB", (tw * len(ims) + 8 * (len(ims) - 1), th), (255, 0, 255))
    for i, im in enumerate(ims):
        s.paste(im.resize((tw, th)), (i * (tw + 8), 0))
    s.save(out); print(out, s.size)
sheet([f"sw_{p}_end_{label}.png" for p in ("tasks", "env", "subscribe", "appkey")], f"sw_{label}_end_a.png")
sheet([f"sw_{p}_end_{label}.png" for p in ("deps", "logs", "accounts")], f"sw_{label}_end_b.png")
sheet([f"sw_{p}_start_{label}.png" for p in ("tasks", "env", "subscribe")], f"sw_{label}_start.png")
