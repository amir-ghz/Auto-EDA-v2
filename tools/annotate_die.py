#!/usr/bin/env python3
"""Add region labels and a caption strip to the KLayout die render.
usage: annotate_die.py <raw.png> <out.png> <die_um>"""
import sys
from PIL import Image, ImageDraw, ImageFont
raw, out, die = sys.argv[1], sys.argv[2], float(sys.argv[3])
im = Image.open(raw).convert("RGB")
W, H = im.size
# KLayout zoom_fit leaves a white margin: find the layout extent (the die outline) in pixels
from PIL import ImageOps
bx0, by0, bx1, by1 = ImageOps.invert(im).getbbox()
s = (bx1 - bx0) / die                           # px per um
ox, oy = bx0, by1                               # die origin (lower-left) in pixels
def font(sz):
    for p in ("/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf",
              "/usr/share/fonts/dejavu/DejaVuSans-Bold.ttf"):
        try: return ImageFont.truetype(p, sz)
        except OSError: pass
    return ImageFont.load_default()
F, f2 = font(int(W / 65)), font(int(W / 75))
d = ImageDraw.Draw(im)
def box(x0, y0, x1, y1, label, color, right=False):
    # die coords (um, origin lower-left) -> image coords
    X0, X1 = ox + x0 * s, ox + x1 * s
    Y0, Y1 = oy - y1 * s, oy - y0 * s
    d.rectangle([X0, Y0, X1, Y1], outline=color, width=max(3, W // 500))
    tw = d.textlength(label, font=F)
    tx = X1 - tw - 16 if right else X0 + 8
    d.rectangle([tx, Y0 + 4, tx + tw + 8, Y0 + 8 + F.size], fill="white")
    d.text((tx + 4, Y0 + 5), label, fill=color, font=F)
P = 172.0; x0 = 47.88; yP = 361.2
box(x0 - 4, yP - 4, x0 + 13 * P + 144, yP + 11 * P + 144, "PE array 12 x 14 (168 PE macros, 140 x 140 um)", (200, 0, 0))
box(x0 - 4, 39.2 - 4, x0 + 13 * P + 157, 179.2 + 117.4, "GLB: 27 x 4 KB SRAM banks (108 KB)", (0, 0, 200))
box(x0 - 4, 179.2 + 117.4, x0 + 13 * P + 157, yP - 6, "controller / RLC / GIN logic strip", (0, 120, 0), right=True)
cap = Image.new("RGB", (W, int(f2.size * 3.2)), "white")
c = ImageDraw.Draw(cap)
c.text((20, 10), "Eyeriss-45: routed chip, nangate45, die %.0f x %.0f um (no I/O pads)." % (die, die), fill="black", font=f2)
c.text((20, 18 + f2.size), "Host I/O pins on the left edge (y 20-800 um). Blank rectangles: fakeram45 SRAMs (LEF/LIB only, no internal layout).", fill="black", font=f2)
img = Image.new("RGB", (W, H + cap.size[1]), "white"); img.paste(im, (0, 0)); img.paste(cap, (0, H))
img.save(out)
print("wrote", out, img.size)
