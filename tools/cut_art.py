#!/usr/bin/env python3
"""Cuts Ivy's pictures out of her character sheet (tools/ivy_sheet.webp) into game/art/*.png.

Each picture is cropped from the sheet, the sheet's flat background is flooded away from the
top and sides, stray marks (hearts, lines, neighbours' hair) are dropped by keeping the biggest
piece, and the edge is softened. Run it again after changing the sheet: python3 tools/cut_art.py
"""
from collections import deque
from pathlib import Path

from PIL import Image, ImageFilter

HERE = Path(__file__).resolve().parent
OUT = HERE.parent / "game" / "art"
SHEET = HERE / "ivy_sheet.webp"

# name: (left, top, right, bottom) on the 1536 x 1024 sheet
PICS = {
    "affectionate": (292, 470, 484, 668), "playful": (487, 470, 670, 668), "happy": (674, 470, 853, 668),
    "curious": (855, 470, 1034, 668), "surprised": (1041, 470, 1225, 668), "anxious": (1231, 470, 1424, 668),
    "jealous": (283, 718, 489, 946), "angry": (491, 718, 680, 946), "hurt": (681, 718, 870, 946),
    "depressed": (872, 718, 1057, 946), "emotionless": (1064, 718, 1255, 946), "unsettling": (1257, 718, 1440, 946),
    "portrait": (6, 8, 352, 417), "sitting": (1330, 10, 1536, 548), "standing": (630, 6, 770, 392),
}
PAGE = (227, 215, 213)
TOL = 40        # how far from the page colour still counts as background
POCKET = 12     # page showing through her hair, at least this many pixels, is cut out too
# bits of other drawings that reach into a picture: painted over with the page first (sheet coordinates)
CLEAR = {"anxious": [("all", 1382, 440, 1440, 492), ("all", 1396, 492, 1440, 500), ("all", 1406, 500, 1440, 565), ("light", 1340, 440, 1396, 500), ("notgreen", 1388, 492, 1424, 600)],
         "sitting": [("all", 1330, 522, 1388, 560), ("light", 1400, 520, 1536, 560)]}


def cut(img, name):
    w, h = img.size
    px = img.load()
    def page_like(c):
        # close to the page (or the panels' lighter card) and pinkish like it; her shirt is a bluish white, so it stays
        near = sum(abs(a - b) for a, b in zip(c, PAGE)) < TOL or (min(c) > 200 and max(c) - min(c) < 28)
        return near and c[0] - c[2] >= 3
    bgish = [[page_like(px[x, y]) for x in range(w)] for y in range(h)]
    bg = [[False] * w for _ in range(h)]
    q = deque()
    seeds = [(x, 0) for x in range(w)] + [(0, y) for y in range(h)] + [(w - 1, y) for y in range(h)]
    if name in ("sitting", "standing"):
        seeds += [(x, h - 1) for x in range(w)]
    for x, y in seeds:
        if bgish[y][x] and not bg[y][x]:
            bg[y][x] = True
            q.append((x, y))
    while q:
        x, y = q.popleft()
        for nx, ny in ((x + 1, y), (x - 1, y), (x, y + 1), (x, y - 1)):
            if 0 <= nx < w and 0 <= ny < h and not bg[ny][nx] and bgish[ny][nx]:
                bg[ny][nx] = True
                q.append((nx, ny))
    # pockets of page showing through gaps in her hair
    seen = [[False] * w for _ in range(h)]
    for sy in range(h):
        for sx in range(w):
            if not bgish[sy][sx] or bg[sy][sx] or seen[sy][sx]:
                continue
            comp, q = [], deque([(sx, sy)])
            seen[sy][sx] = True
            while q:
                x, y = q.popleft()
                comp.append((x, y))
                for nx, ny in ((x + 1, y), (x - 1, y), (x, y + 1), (x, y - 1)):
                    if 0 <= nx < w and 0 <= ny < h and bgish[ny][nx] and not bg[ny][nx] and not seen[ny][nx]:
                        seen[ny][nx] = True
                        q.append((nx, ny))
            # only gaps in her hair: what's round them is dark (a light patch on her skin or shirt is left alone)
            ring = [px[nx, ny] for x, y in comp for nx, ny in ((x + 1, y), (x - 1, y), (x, y + 1), (x, y - 1))
                    if 0 <= nx < w and 0 <= ny < h and not bgish[ny][nx]]
            dark = sum(1 for c in ring if sum(c) < 330) / max(1, len(ring))
            if len(comp) >= POCKET and dark > 0.25:
                for x, y in comp:
                    bg[y][x] = True
    # keep the biggest piece of her (drops hearts, motion lines and a neighbour's hair at the edge)
    seen = [[False] * w for _ in range(h)]
    best = []
    for sy in range(h):
        for sx in range(w):
            if bg[sy][sx] or seen[sy][sx]:
                continue
            comp, q = [], deque([(sx, sy)])
            seen[sy][sx] = True
            while q:
                x, y = q.popleft()
                comp.append((x, y))
                for nx, ny in ((x + 1, y), (x - 1, y), (x, y + 1), (x, y - 1)):
                    if 0 <= nx < w and 0 <= ny < h and not bg[ny][nx] and not seen[ny][nx]:
                        seen[ny][nx] = True
                        q.append((nx, ny))
            if len(comp) > len(best):
                best = comp
    alpha = Image.new("L", (w, h), 0)
    ap = alpha.load()
    for x, y in best:
        ap[x, y] = 255
    alpha = alpha.filter(ImageFilter.MinFilter(3)).filter(ImageFilter.GaussianBlur(0.7))
    out = img.convert("RGBA")
    out.putalpha(alpha)
    return out


def main():
    sheet = Image.open(SHEET).convert("RGB")
    OUT.mkdir(parents=True, exist_ok=True)
    for name, box in PICS.items():
        crop = sheet.crop(box)
        cp = crop.load()
        for kind, l, t, r, b in CLEAR.get(name, []):
            for y in range(max(t, box[1]), min(b, box[3])):
                for x in range(max(l, box[0]), min(r, box[2])):
                    c = cp[x - box[0], y - box[1]]
                    if (kind == "all" or (kind == "light" and sum(c) > 450 and max(c) - min(c) < 20)  # the grey shadow stripes
                            or (kind == "notgreen" and c[1] - c[2] < 6)):  # anything that isn't her green hair
                        cp[x - box[0], y - box[1]] = PAGE
        pic = cut(crop, name)
        pic = pic.resize((pic.width * 2, pic.height * 2), Image.LANCZOS)
        pic = pic.filter(ImageFilter.UnsharpMask(radius=1.2, percent=60, threshold=2))
        pic.save(OUT / f"{name}.png", optimize=True)
        print(name, pic.size)


if __name__ == "__main__":
    main()
