#!/usr/bin/env python3
"""코드로 그리는 도트(일반 적, 적 탄, UI 아이콘)를 PNG로 굽는다.
    python3 scripts/make-sprites.py
방향이 있는 탄은 오른쪽(+x)을 보게 그린다. 게임이 진행 방향으로 돌려 그린다."""
import math, os
from PIL import Image

ROOT = os.path.join(os.path.dirname(__file__), '..', 'assets')
OUTLINE = '#1a1024'

def rgba(c):
    if c is None: return (0, 0, 0, 0)
    c = c.lstrip('#')
    return tuple(int(c[i:i + 2], 16) for i in (0, 2, 4)) + ((int(c[6:8], 16),) if len(c) == 8 else (255,))

class P:
    """작은 캔버스에 픽셀 도형을 그린다 (좌표 규칙은 예전 src/engine/pixel.js 와 같다)."""
    def __init__(s, w, h): s.w, s.h, s.im = w, h, Image.new('RGBA', (w, h), (0, 0, 0, 0))
    def px(s, a, b, col):
        a, b = int(a), int(b)
        if 0 <= a < s.w and 0 <= b < s.h: s.im.putpixel((a, b), rgba(col))
    def rect(s, a, b, w, h, col):
        for j in range(int(b), int(b + h)):
            for i in range(int(a), int(a + w)): s.px(i, j, col)
    def ell(s, cx, cy, rx, ry, col):
        if rx <= 0 or ry <= 0: return
        for j in range(math.floor(cy - ry), math.floor(cy + ry) + 1):
            for i in range(math.floor(cx - rx), math.floor(cx + rx) + 1):
                u, v = (i + .5 - cx) / rx, (j + .5 - cy) / ry
                if u * u + v * v <= 1: s.px(i, j, col)
    def disc(s, cx, cy, r, col): s.ell(cx, cy, r, r, col)
    def tri(s, x0, y0, x1, y1, x2, y2, col):
        f = lambda ax, ay, bx, by, px, py: (bx - ax) * (py - ay) - (by - ay) * (px - ax)
        for j in range(math.floor(min(y0, y1, y2)), math.floor(max(y0, y1, y2)) + 1):
            for i in range(math.floor(min(x0, x1, x2)), math.floor(max(x0, x1, x2)) + 1):
                a, b, d = f(x0, y0, x1, y1, i + .5, j + .5), f(x1, y1, x2, y2, i + .5, j + .5), f(x2, y2, x0, y0, i + .5, j + .5)
                if (a >= 0 and b >= 0 and d >= 0) or (a <= 0 and b <= 0 and d <= 0): s.px(i, j, col)
    def outline(s, col=OUTLINE):
        src = [[s.im.getpixel((i, j))[3] > 0 for i in range(s.w)] for j in range(s.h)]
        for j in range(s.h):
            for i in range(s.w):
                if src[j][i]: continue
                if (i > 0 and src[j][i - 1]) or (i < s.w - 1 and src[j][i + 1]) or (j > 0 and src[j - 1][i]) or (j < s.h - 1 and src[j + 1][i]): s.px(i, j, col)
        return s

def make(path, w, h, draw, outline=OUTLINE):
    p = P(w, h); draw(p)
    if outline: p.outline(outline)
    full = os.path.join(ROOT, path); os.makedirs(os.path.dirname(full), exist_ok=True)
    p.im.save(full)

def shade(path, w, h, fn):
    """fn(u, v) → 색 또는 None. (u, v)는 중심 기준 좌표."""
    im = Image.new('RGBA', (w, h), (0, 0, 0, 0))
    for j in range(h):
        for i in range(w):
            c = fn(i + .5 - w / 2, j + .5 - h / 2)
            if c: im.putpixel((i, j), rgba(c))
    im.save(os.path.join(ROOT, path))

# ── 일반 적 (베타용 임시 그림)
ENEMIES = {
 'wisp': (18, 18, lambda P: (P.tri(5, 9, 13, 9, 12, 1, '#c58cff'), P.disc(9, 11, 5, '#c58cff'), P.disc(8, 10, 3, '#ecd4ff'), P.px(7, 11, '#3a1a5a'), P.px(10, 11, '#3a1a5a'))),
 'lantern': (26, 26, lambda P: (P.ell(13, 13, 8, 9, '#ff8a3c'), P.ell(10, 10, 3, 4, '#ffc27a'), P.rect(5, 9, 16, 1, '#d05a20'), P.rect(5, 17, 16, 1, '#d05a20'), P.rect(8, 3, 10, 2, '#3a2030'), P.rect(8, 21, 10, 2, '#3a2030'), P.disc(13, 13, 3.2, '#ffffff'), P.disc(13, 13.5, 1.6, '#b01030'))),
 'kasa': (20, 20, lambda P: (P.tri(10, 2, 1, 12, 19, 12, '#d8465a'), P.tri(10, 2, 5, 12, 10, 12, '#f07a88'), P.rect(2, 11, 16, 1, '#8a2038'), P.disc(10, 8.5, 2.2, '#ffffff'), P.px(10, 8, '#201020'), P.rect(9, 12, 2, 5, '#e8c9a0'), P.rect(8, 17, 4, 1, '#8a2038'))),
 'imp': (20, 18, lambda P: (P.tri(1, 3, 9, 9, 3, 13, '#7a4ad8'), P.tri(19, 3, 11, 9, 17, 13, '#7a4ad8'), P.disc(10, 10, 4.5, '#a06af0'), P.disc(9, 9, 2, '#c8a0ff'), P.px(8, 10, '#ffe46a'), P.px(11, 10, '#ffe46a'), P.px(7, 5, '#a06af0'), P.px(12, 5, '#a06af0'))),
 'tome': (26, 26, lambda P: (P.rect(5, 4, 16, 18, '#3a4ab0'), P.rect(5, 4, 3, 18, '#27307a'), P.rect(8, 5, 12, 1, '#ffd24a'), P.rect(8, 20, 12, 1, '#ffd24a'), P.rect(20, 5, 1, 16, '#f3e6c8'), P.disc(14, 13, 4.2, '#ffd24a'), P.disc(14, 13, 2.2, '#3a1a5a'), P.px(13, 12, '#ffffff'))),
 'crystal': (18, 20, lambda P: (P.tri(9, 1, 2, 10, 16, 10, '#7fe0ff'), P.tri(2, 10, 16, 10, 9, 19, '#3aa0e0'), P.tri(9, 1, 9, 10, 2, 10, '#c8f6ff'), P.tri(9, 10, 9, 19, 16, 10, '#2a78c0'))),
 'drone': (20, 18, lambda P: (P.rect(1, 7, 4, 4, '#5a6478'), P.rect(15, 7, 4, 4, '#5a6478'), P.disc(10, 9, 5.5, '#9aa6bc'), P.disc(9, 7, 2.5, '#c8d2e4'), P.disc(10, 10.5, 2.2, '#1a1024'), P.px(9, 10, '#5dff9a'), P.px(10, 10, '#5dff9a'), P.px(10, 11, '#5dff9a'))),
 'turret': (26, 26, lambda P: (P.rect(5, 6, 16, 12, '#7a8498'), P.rect(7, 3, 12, 3, '#9aa6bc'), P.rect(5, 6, 16, 2, '#9aa6bc'), P.rect(11, 18, 4, 6, '#4a5468'), P.rect(8, 10, 10, 2, '#5dff9a'), P.px(6, 16, '#4a5468'), P.px(19, 16, '#4a5468'), P.rect(12, 22, 2, 2, '#1a1024'))),
 'mine': (20, 20, lambda P: (P.rect(9, 1, 2, 18, '#5a6478'), P.rect(1, 9, 18, 2, '#5a6478'), P.rect(4, 4, 2, 2, '#5a6478'), P.rect(14, 4, 2, 2, '#5a6478'), P.rect(4, 14, 2, 2, '#5a6478'), P.rect(14, 14, 2, 2, '#5a6478'), P.disc(10, 10, 6, '#3a4254'), P.disc(8.5, 8.5, 2.5, '#566078'), P.disc(10, 10, 2.2, '#ff5a5a'), P.px(9, 9, '#ffc8c8'))),
 # FA-00이 부르는 포대 드론
 'bit': (16, 14, lambda P: (P.rect(2, 4, 12, 6, '#7a8498'), P.rect(2, 4, 12, 2, '#c8d2e4'), P.rect(6, 10, 4, 3, '#4a5468'), P.rect(5, 6, 6, 2, '#5ff0ff'), P.px(1, 6, '#5a6478'), P.px(14, 6, '#5a6478'))),
}
for name, (w, h, fn) in ENEMIES.items(): make(f'enemies/{name}.png', w, h, fn)

# ── 적 탄. 색: [진한 테두리, 본색, 밝은 색]
COLORS = {
 'pink': ['#8a1450', '#ff5fa2', '#ffd0e4'], 'orange': ['#8a3a10', '#ff9a3c', '#ffe2b8'],
 'blue': ['#183a9a', '#5fa8ff', '#d4e8ff'], 'gold': ['#8a6410', '#ffd24a', '#fff4c4'],
 'green': ['#0f6a3a', '#5dff9a', '#d8ffe6'], 'cyan': ['#0f5a7a', '#5ff0ff', '#dcfcff'],
 'violet': ['#4a1a8a', '#b47aff', '#ead8ff'], 'red': ['#7a0f1c', '#ff4a5a', '#ffd0d0'],
}
def orb(name, r, col):
    s = math.ceil(r) * 2 + 2; d, m, l = col
    make(name, s, s, lambda P: (P.disc(s / 2, s / 2, r, d), P.disc(s / 2, s / 2, r - .8, m), P.disc(s / 2, s / 2, r - 2, l), P.disc(s / 2, s / 2, r - 3, '#ffffff')), None)
for cn, col in COLORS.items():
    orb(f'bullets/orb-{cn}.png', 4.5, col)
    orb(f'bullets/big-{cn}.png', 8, col)
    def rice(u, v, col=col):
        e = u * u / 32 + v * v / 8
        return None if e > 1 else col[0] if e > .72 else col[1] if e > .36 else col[2] if e > .1 else '#ffffff'
    shade(f'bullets/rice-{cn}.png', 12, 6, rice)

# 쿠로하: 검은 부적 (오른쪽이 앞)
def ofuda(P):
    P.rect(1, 1, 14, 6, '#241228'); P.rect(2, 2, 12, 4, '#3a1c44')
    P.rect(4, 3, 1, 2, '#ff4a5a'); P.rect(6, 2, 1, 4, '#ff4a5a'); P.rect(8, 3, 2, 1, '#ff4a5a'); P.rect(8, 5, 2, 1, '#ff4a5a'); P.rect(11, 3, 2, 2, '#ff8a9a')
make('bullets/ofuda-dark.png', 16, 8, ofuda, '#ff4a5a')
# 여우불: 물방울 꼴 불꽃 (오른쪽이 앞, 꼬리가 왼쪽)
def flame(col):
    d, m, l = col
    def f(P):
        P.tri(1, 5.5, 8, 2, 8, 9, d); P.disc(9, 5.5, 4, d)
        P.tri(4, 5.5, 8, 3.4, 8, 7.6, m); P.disc(9, 5.5, 3, m); P.disc(9.6, 5.5, 1.8, l); P.px(10, 5, '#ffffff')
    return f
make('bullets/flame-red.png', 14, 11, flame(COLORS['red']), None)
make('bullets/flame-violet.png', 14, 11, flame(COLORS['violet']), None)
# 노엘: 별 (돌면서 난다)
def star(col):
    d, m, l = col
    def f(u, v):
        r, a = math.hypot(u, v), math.atan2(v, u)
        k = math.cos(2.5 * (a + math.pi / 2)) ** 2          # 다섯 갈래
        lim = 2.3 + 3.6 * k ** 1.6
        return None if r > lim + .9 else d if r > lim else m if r > lim - 1.6 else l if r > 1 else '#ffffff'
    return f
for cn in ('gold', 'pink', 'blue'): shade(f'bullets/star-{cn}.png', 14, 14, star(COLORS[cn]))
# 노엘: 고양이 발자국
def paw(col):
    d, m, l = col
    def f(P):
        P.ell(6.5, 8.5, 3.6, 2.8, m); P.disc(2.5, 5, 1.6, m); P.disc(5, 2.6, 1.6, m); P.disc(8.5, 2.6, 1.6, m); P.disc(11, 5, 1.6, m)
        P.ell(6.5, 8.2, 2, 1.4, l)
    return f
make('bullets/paw-violet.png', 14, 13, paw(COLORS['violet']), COLORS['violet'][0])
make('bullets/paw-pink.png', 14, 13, paw(COLORS['pink']), COLORS['pink'][0])
# 노엘: 물약병 (던져서 터진다)
def potion(P):
    P.rect(5, 1, 3, 2, '#c8a070'); P.rect(5, 3, 3, 2, '#dcfcff'); P.disc(6.5, 9, 4.2, '#dcfcff'); P.disc(6.5, 9.6, 3.4, '#5dff9a'); P.rect(4, 8, 5, 1, '#d8ffe6'); P.px(5, 10, '#ffffff')
make('bullets/potion-green.png', 13, 15, potion)
# FA-00: 미사일, 광탄
def missile(P):
    P.rect(4, 2, 8, 4, '#c8d2e4'); P.tri(12, 1.5, 12, 6.5, 16, 4, '#ff4a5a'); P.rect(4, 2, 8, 1, '#ffffff'); P.rect(3, 1, 2, 6, '#5a6478'); P.rect(0, 3, 3, 2, '#ffd24a'); P.px(0, 3, '#ff9a3c')
make('bullets/missile-red.png', 17, 8, missile)
def bolt(u, v):
    e = u * u / 49 + v * v / 2.6
    return None if e > 1 else '#0f5a7a' if e > .7 else '#5ff0ff' if e > .3 else '#ffffff'
shade('bullets/bolt-cyan.png', 14, 4, bolt)
# 니힐: 공허 구체, 균열 조각
def void(r):
    def f(u, v):
        d = math.hypot(u, v)
        return None if d > r else '#ead8ff' if d > r - 1 else '#b47aff' if d > r - 2.2 else '#2a0e4a' if d > r - 3.4 else '#0c0414'
    return f
shade('bullets/void-violet.png', 14, 14, void(6.5))
shade('bullets/voidbig-violet.png', 24, 24, void(11.5))
def shard(col):
    d, m, l = col
    return lambda P: (P.tri(0, 3.5, 13, 0.5, 13, 6.5, d), P.tri(2, 3.5, 12, 1.5, 12, 5.5, m), P.tri(6, 3.5, 12, 2.5, 12, 4.5, l))
make('bullets/shard-violet.png', 14, 7, shard(COLORS['violet']), None)
make('bullets/shard-white.png', 14, 7, shard(['#6a6a8a', '#e8e8ff', '#ffffff']), None)

# ── UI 아이콘
make('ui/heart.png', 13, 12, lambda P: (P.disc(4.5, 4.5, 2.6, '#ff4a6a'), P.disc(8.5, 4.5, 2.6, '#ff4a6a'), P.tri(2, 5.5, 11, 5.5, 6.5, 10, '#ff4a6a'), P.px(4, 4, '#ffc0cc')))
make('ui/heart-empty.png', 13, 12, lambda P: (P.disc(4.5, 4.5, 2.6, '#4a3040'), P.disc(8.5, 4.5, 2.6, '#4a3040'), P.tri(2, 5.5, 11, 5.5, 6.5, 10, '#4a3040')))
make('ui/stone.png', 11, 13, lambda P: (P.tri(5.5, 1, 10, 6.5, 1, 6.5, '#7fe8ff'), P.tri(1, 6.5, 10, 6.5, 5.5, 12, '#3a8adf'), P.tri(5.5, 2.5, 8, 6.5, 5.5, 6.5, '#e4fbff'), P.tri(3, 6.5, 5.5, 6.5, 5.5, 10, '#6fc4ff')))
make('ui/pause.png', 9, 9, lambda P: (P.rect(1, 0, 3, 9, '#ffffff'), P.rect(5, 0, 3, 9, '#ffffff')), None)
make('ui/dash.png', 11, 9, lambda P: (P.tri(4, 0, 10, 4.5, 4, 9, '#ffffff'), P.rect(0, 2, 3, 1, '#ffffff'), P.rect(1, 4, 3, 1, '#ffffff'), P.rect(0, 6, 3, 1, '#ffffff')), None)
print('ok')
