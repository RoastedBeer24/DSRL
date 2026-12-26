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
 # 가라앉은 신전: 물고기, 해파리, 소라
 'fish': (20, 14, lambda P: (P.tri(1, 2, 6, 7, 1, 12, '#3ab0c8'), P.ell(11, 7, 7, 4.5, '#5fd8e8'), P.ell(10, 5.5, 4, 1.8, '#b8f4ff'), P.px(15, 6, '#1a1024'), P.tri(9, 3, 13, 3, 11, 0, '#3ab0c8'))),
 'jelly': (22, 24, lambda P: (P.ell(11, 8, 9, 7, '#c890ff'), P.ell(9, 6, 4, 3, '#f0dcff'), P.rect(3, 9, 16, 2, '#9a5ae0'), P.rect(5, 11, 2, 9, '#b47aff'), P.rect(10, 11, 2, 11, '#b47aff'), P.rect(15, 11, 2, 8, '#b47aff'), P.px(8, 9, '#ffffff'), P.px(13, 9, '#ffffff'))),
 'conch': (20, 20, lambda P: (P.tri(10, 1, 2, 15, 18, 15, '#f0b890'), P.tri(10, 1, 6, 15, 10, 15, '#ffe0c8'), P.rect(3, 9, 14, 1, '#c07850'), P.rect(5, 12, 10, 1, '#c07850'), P.ell(10, 16, 6, 2.5, '#ff8aa8'), P.disc(10, 16, 1.4, '#ffffff'))),
 # 태엽 공중 도시: 톱니 드론, 작은 비행선, 용수철 폭탄
 'cogbot': (20, 20, lambda P: ([P.rect(9 + 7 * math.cos(a * math.pi / 4) - 1, 9 + 7 * math.sin(a * math.pi / 4) - 1, 3, 3, '#b07a30') for a in range(8)], P.disc(10, 10, 6.5, '#d8a04a'), P.disc(10, 10, 3.2, '#5a3a20'), P.disc(10, 10, 1.6, '#7fe8ff'))),
 'blimp': (28, 20, lambda P: (P.ell(14, 8, 12, 6, '#c8885a'), P.ell(12, 6, 7, 2.5, '#f0c898'), P.rect(2, 7, 24, 1, '#8a5a3a'), P.rect(10, 14, 8, 4, '#6a4a3a'), P.rect(11, 15, 2, 2, '#ffd24a'), P.rect(15, 15, 2, 2, '#ffd24a'), P.tri(0, 4, 4, 8, 0, 12, '#8a5a3a'))),
 'spring': (18, 20, lambda P: ([P.rect(4, 9 + k * 2, 10, 1, '#c8d2e4' if k % 2 else '#8a94a8') for k in range(5)], P.disc(9, 6, 5, '#b04a3a'), P.disc(8, 5, 2, '#ff9a7a'), P.rect(8, 0, 2, 2, '#ffd24a'))),
 # 저승 등불 거리: 혼불, 유령, 탈
 'soulfire': (16, 20, lambda P: (P.tri(4, 11, 12, 11, 8, 1, '#5aa0ff'), P.disc(8, 13, 5, '#5aa0ff'), P.disc(8, 13, 3, '#c8e4ff'), P.disc(8, 14, 1.5, '#ffffff'))),
 'ghost': (22, 24, lambda P: (P.disc(11, 9, 8, '#e8ecff'), P.rect(3, 9, 16, 9, '#e8ecff'), P.tri(3, 18, 7, 18, 5, 22, '#e8ecff'), P.tri(9, 18, 13, 18, 11, 22, '#e8ecff'), P.tri(15, 18, 19, 18, 17, 22, '#e8ecff'), P.ell(8, 9, 1.5, 2.5, '#1a1024'), P.ell(14, 9, 1.5, 2.5, '#1a1024'), P.rect(4, 6, 2, 1, '#ff6a7a'))),
 # 리베타가 부르는 졸개: 낙하산 병사(빨간·흰 줄무늬 낙하산 아래 놋쇠 헬멧 병사), 윙맨 드론(빨간 작은 복엽 드론, 정면)
 'paratrooper': (20, 26, lambda P: (P.ell(10, 7, 9, 6, '#d8343a'), P.rect(1, 7, 18, 3, '#1a1024'), P.tri(4, 2, 8, 2, 6, 10, '#f3e6c8'), P.tri(12, 2, 16, 2, 14, 10, '#f3e6c8'), P.ell(8, 4, 3, 1.5, '#ff8a8a'),
     P.rect(3, 10, 1, 8, '#c8b890'), P.rect(16, 10, 1, 8, '#c8b890'), P.rect(7, 11, 1, 6, '#c8b890'), P.rect(12, 11, 1, 6, '#c8b890'),
     P.rect(6, 17, 8, 6, '#6a4a32'), P.rect(6, 17, 8, 1, '#8a6a4a'), P.disc(10, 16, 2.6, '#d8a04a'), P.rect(8, 16, 4, 1, '#7fe8ff'), P.rect(5, 19, 2, 3, '#e8c9a0'), P.rect(13, 19, 2, 3, '#e8c9a0'), P.rect(7, 23, 2, 2, '#2a1a14'), P.rect(11, 23, 2, 2, '#2a1a14'))),
 'wingdrone': (24, 16, lambda P: (P.rect(1, 3, 22, 3, '#c8283a'), P.rect(1, 3, 22, 1, '#ff6a6a'), P.rect(3, 10, 18, 2, '#a81c2a'), P.rect(5, 5, 1, 6, '#d8a04a'), P.rect(18, 5, 1, 6, '#d8a04a'),
     P.disc(12, 8, 4.2, '#d8a04a'), P.disc(12, 8, 2.6, '#5a3a20'), P.rect(5, 8, 14, 1, '#dce2ec'), P.disc(12, 8, 1.2, '#ffe0a0'), P.rect(11, 13, 2, 2, '#c8283a'), P.px(2, 4, '#ffd24a'), P.px(21, 4, '#ffd24a'))),
 # 엔쥬가 부르는 저승사자: 넓은 검은 갓, 창백한 얼굴에 붉은 눈, 검보랏빛 도포와 붉은 갓끈, 손에 쥔 금 사슬 끝
 'saja': (24, 28, lambda P: (P.tri(12, 9, 3, 27, 21, 27, '#3a3450'), P.tri(12, 9, 6, 27, 12, 27, '#5a5278'), P.rect(9, 9, 6, 4, '#3a3450'),
     P.disc(12, 9, 3.6, '#e4e0f0'), P.rect(10, 9, 1, 1, '#ff3a4a'), P.rect(13, 9, 1, 1, '#ff3a4a'), P.rect(8, 2, 8, 5, '#221c30'), P.rect(9, 2, 3, 4, '#3a3450'),
     P.rect(1, 6, 22, 2, '#2a2438'), P.rect(1, 6, 22, 1, '#6a6290'), P.rect(9, 12, 1, 4, '#c8243a'), P.rect(14, 12, 1, 4, '#c8243a'), P.rect(10, 18, 4, 1, '#c8243a'),
     P.rect(2, 18, 2, 2, '#ffd24a'), P.rect(20, 18, 2, 2, '#ffd24a'), P.rect(4, 17, 2, 3, '#e4e0f0'), P.rect(18, 17, 2, 3, '#e4e0f0'))),
 'oni': (22, 22, lambda P: (P.disc(11, 12, 9, '#d8465a'), P.tri(3, 2, 7, 6, 4, 8, '#f3e6c8'), P.tri(19, 2, 15, 6, 18, 8, '#f3e6c8'), P.rect(6, 10, 4, 2, '#ffd24a'), P.rect(12, 10, 4, 2, '#ffd24a'), P.rect(7, 16, 8, 2, '#1a1024'), P.px(8, 15, '#ffffff'), P.px(13, 15, '#ffffff'))),
 # 태양의 사막: 풍뎅이, 오벨리스크, 코브라
 'beetle': (20, 18, lambda P: (P.ell(10, 10, 7, 7, '#2a8a7a'), P.rect(10, 4, 1, 13, '#1a5a50'), P.ell(10, 4, 4, 2.5, '#ffd24a'), P.ell(7, 8, 2, 3, '#5fd8c0'), P.rect(1, 8, 2, 1, '#2a8a7a'), P.rect(17, 8, 2, 1, '#2a8a7a'), P.rect(2, 13, 2, 1, '#2a8a7a'), P.rect(16, 13, 2, 1, '#2a8a7a'))),
 'obelisk': (16, 28, lambda P: (P.tri(8, 1, 3, 6, 13, 6, '#ffd24a'), P.rect(3, 6, 10, 20, '#c8a060'), P.rect(3, 6, 3, 20, '#e8c890'), P.rect(7, 11, 3, 3, '#ff6a3a'), P.rect(7, 17, 3, 1, '#8a6430'), P.rect(7, 20, 3, 1, '#8a6430'))),
 'cobra': (20, 22, lambda P: (P.ell(10, 7, 7, 6, '#d89a3a'), P.ell(10, 8, 3.5, 4, '#f3d890'), P.rect(8, 12, 4, 8, '#b07a2a'), P.rect(5, 18, 10, 2, '#b07a2a'), P.px(8, 6, '#ff3a3a'), P.px(12, 6, '#ff3a3a'))),
 # 도깨비 달밤 장터: 도깨비불, 엽전 꾸러미, 탈 쓴 도깨비
 'dokkaebibul': (18, 20, lambda P: (P.tri(4, 11, 14, 11, 9, 1, '#3ad0a0'), P.disc(9, 13, 5.5, '#3ad0a0'), P.disc(9, 13, 3.5, '#b8ffe4'), P.disc(9, 13, 1.5, '#ffffff'), P.px(7, 12, '#0a3a2a'), P.px(11, 12, '#0a3a2a'))),
 'coinpouch': (22, 22, lambda P: (P.ell(11, 14, 8, 7, '#b0703a'), P.ell(9, 12, 4, 3, '#d89a5a'), P.rect(7, 5, 8, 3, '#8a4a20'), P.tri(6, 2, 16, 2, 11, 6, '#c8343a'), P.disc(5, 17, 3, '#ffd24a'), P.rect(4, 16, 2, 2, '#8a6410'), P.disc(17, 17, 3, '#ffd24a'), P.rect(16, 16, 2, 2, '#8a6410'))),
 'talmask': (22, 24, lambda P: (P.ell(11, 12, 9, 10, '#f0e2c0'), P.ell(9, 9, 4, 3, '#fff6e0'), P.tri(3, 2, 7, 7, 3, 8, '#d8465a'), P.tri(19, 2, 15, 7, 19, 8, '#d8465a'), P.rect(5, 10, 4, 2, '#2a1a1a'), P.rect(13, 10, 4, 2, '#2a1a1a'), P.disc(6, 15, 2, '#ff8a9a'), P.disc(16, 15, 2, '#ff8a9a'), P.rect(8, 18, 6, 2, '#8a2a2a'), P.rect(9, 18, 4, 1, '#ffffff'))),
 # 오로라 빙하 성채: 얼음 정령, 눈 늑대, 서리 까마귀
 'icesprite': (18, 20, lambda P: (P.tri(9, 1, 3, 10, 15, 10, '#9ae8ff'), P.tri(3, 10, 15, 10, 9, 19, '#4ab0e8'), P.tri(9, 3, 6, 10, 9, 10, '#e8fbff'), P.rect(1, 9, 3, 1, '#c8f4ff'), P.rect(14, 9, 3, 1, '#c8f4ff'), P.px(7, 9, '#1a3a6a'), P.px(11, 9, '#1a3a6a'))),
 'snowwolf': (24, 20, lambda P: (P.ell(12, 12, 9, 6, '#dce8f4'), P.ell(12, 8, 6, 5, '#eef6ff'), P.tri(6, 1, 9, 6, 5, 7, '#dce8f4'), P.tri(18, 1, 15, 6, 19, 7, '#dce8f4'), P.tri(7, 3, 8, 6, 6, 6, '#9ab8d8'), P.tri(17, 3, 16, 6, 18, 6, '#9ab8d8'), P.rect(9, 8, 2, 1, '#3a8adf'), P.rect(13, 8, 2, 1, '#3a8adf'), P.rect(11, 11, 2, 1, '#2a3a5a'), P.rect(4, 15, 3, 3, '#c8d8ea'), P.rect(17, 15, 3, 3, '#c8d8ea'))),
 'frostcrow': (24, 16, lambda P: (P.tri(1, 6, 10, 5, 6, 12, '#3a4a7a'), P.tri(23, 6, 14, 5, 18, 12, '#3a4a7a'), P.ell(12, 8, 4, 5, '#2a3460'), P.disc(12, 4, 3, '#2a3460'), P.tri(12, 6, 14, 6, 13, 9, '#ffd24a'), P.px(11, 4, '#9ae8ff'), P.px(13, 4, '#9ae8ff'), P.rect(3, 6, 5, 1, '#9ae8ff'), P.rect(16, 6, 5, 1, '#9ae8ff'))),
 # 용암 용의 둥지: 불도마뱀, 용암 덩어리, 비늘 기사
 'salamander': (20, 22, lambda P: (P.ell(10, 11, 5, 7, '#e8541a'), P.disc(10, 5, 4, '#ff7a2e'), P.tri(10, 17, 8, 21, 12, 21, '#c8401a'), P.rect(3, 8, 3, 2, '#e8541a'), P.rect(14, 8, 3, 2, '#e8541a'), P.rect(3, 14, 3, 2, '#e8541a'), P.rect(14, 14, 3, 2, '#e8541a'), P.rect(9, 8, 2, 8, '#ffd070'), P.px(8, 4, '#2a0a00'), P.px(12, 4, '#2a0a00'))),
 'magma': (22, 22, lambda P: (P.disc(11, 11, 9, '#3a1a14'), P.disc(11, 11, 7, '#5a2a1a'), P.rect(6, 7, 6, 2, '#ff7a2e'), P.rect(11, 12, 6, 2, '#ffb040'), P.rect(7, 15, 4, 1, '#ff7a2e'), P.rect(14, 6, 2, 4, '#ffd070'), P.disc(11, 11, 2, '#fff0b0'))),
 'scaleknight': (22, 24, lambda P: (P.rect(5, 8, 12, 12, '#4a2a2a'), P.rect(6, 9, 10, 2, '#8a3a2a'), P.rect(6, 13, 10, 2, '#8a3a2a'), P.disc(11, 6, 5, '#3a2020'), P.rect(8, 5, 6, 2, '#ff7a2e'), P.tri(5, 1, 8, 4, 5, 5, '#2a1414'), P.tri(17, 1, 14, 4, 17, 5, '#2a1414'), P.rect(1, 9, 3, 12, '#c8a060'), P.rect(18, 8, 3, 9, '#6a3a2a'), P.rect(19, 9, 1, 7, '#ffb040'))),
 # 별의 도서관: 날아다니는 책, 잉크 요정, 촛대 골렘
 'flybook': (24, 18, lambda P: (P.tri(12, 9, 1, 3, 2, 14, '#5a3a9a'), P.tri(12, 9, 23, 3, 22, 14, '#5a3a9a'), P.tri(12, 9, 3, 4, 4, 13, '#f0e8d8'), P.tri(12, 9, 21, 4, 20, 13, '#f0e8d8'), P.rect(11, 4, 2, 11, '#ffd24a'), P.rect(5, 7, 4, 1, '#9a8ac8'), P.rect(15, 7, 4, 1, '#9a8ac8'), P.rect(5, 10, 4, 1, '#9a8ac8'), P.rect(15, 10, 4, 1, '#9a8ac8'))),
 'inkfairy': (20, 20, lambda P: (P.ell(5, 8, 4, 5, '#b8a8ff'), P.ell(15, 8, 4, 5, '#b8a8ff'), P.disc(10, 10, 4.5, '#1a1440'), P.disc(10, 6, 3.5, '#2a2060'), P.px(9, 6, '#ffffff'), P.px(11, 6, '#ffffff'), P.tri(8, 14, 12, 14, 10, 19, '#1a1440'), P.px(10, 18, '#7a6aff'))),
 'candlegolem': (20, 28, lambda P: (P.rect(5, 12, 10, 14, '#c8b890'), P.rect(5, 12, 3, 14, '#e8dcb8'), P.rect(3, 24, 14, 3, '#8a6a32'), P.rect(9, 7, 2, 5, '#3a2a1a'), P.disc(10, 5, 3, '#ffb040'), P.disc(10, 4, 1.5, '#fff6c0'), P.rect(6, 16, 2, 2, '#2a1a1a'), P.rect(12, 16, 2, 2, '#2a1a1a'), P.rect(1, 14, 4, 2, '#c8b890'), P.rect(15, 14, 4, 2, '#c8b890'))),
 # 세계수의 숲: 포자 버섯, 딱정벌레 기사, 꽃 요정
 'sporecap': (22, 20, lambda P: (P.ell(11, 8, 10, 6, '#b04a8a'), P.ell(8, 6, 4, 2, '#e88ac0'), P.disc(5, 8, 1.5, '#ffe0f0'), P.disc(11, 5, 1.5, '#ffe0f0'), P.disc(16, 8, 1.5, '#ffe0f0'), P.rect(8, 12, 6, 7, '#f0e0c8'), P.px(9, 14, '#2a1a1a'), P.px(12, 14, '#2a1a1a'))),
 'beetleknight': (22, 22, lambda P: (P.ell(11, 13, 8, 8, '#2a6a3a'), P.rect(11, 6, 1, 15, '#1a4a2a'), P.ell(8, 11, 2, 4, '#6ad07a'), P.disc(11, 5, 4, '#1a3a24'), P.rect(10, 0, 2, 5, '#c8e0a0'), P.rect(9, 4, 1, 1, '#ffd24a'), P.rect(12, 4, 1, 1, '#ffd24a'), P.rect(1, 12, 3, 1, '#2a6a3a'), P.rect(18, 12, 3, 1, '#2a6a3a'))),
 'flowerfairy': (20, 20, lambda P: ([P.disc(10 + 5 * math.cos(a * math.pi / 2.5), 10 + 5 * math.sin(a * math.pi / 2.5), 3.2, '#ff9ac8') for a in range(5)], P.disc(10, 10, 3.5, '#ffd24a'), P.disc(10, 10, 1.5, '#fff6c0'), P.px(9, 10, '#5a3a1a'), P.px(11, 10, '#5a3a1a'))),
 # 보스가 부르는 졸개: 불사조 새끼(용의 둥지), 꼬마 버섯(세계수의 숲)
 'firechick': (20, 18, lambda P: (P.tri(1, 5, 9, 8, 5, 12, '#ff7a2e'), P.tri(19, 5, 11, 8, 15, 12, '#ff7a2e'), P.tri(3, 6, 9, 8, 6, 10, '#ffd070'), P.tri(17, 6, 11, 8, 14, 10, '#ffd070'), P.ell(10, 10, 4, 5, '#ffb040'), P.disc(10, 6, 3.2, '#ffb040'), P.ell(10, 10, 2, 3, '#fff0b0'), P.tri(8, 2, 10, 4, 9, 0, '#ff5a2e'), P.tri(10, 3, 12, 2, 11, 0, '#ff7a2e'), P.tri(9, 7, 11, 7, 10, 9, '#ffe46a'), P.px(9, 5, '#2a0a00'), P.px(11, 5, '#2a0a00'), P.tri(8, 14, 12, 14, 10, 17, '#ff5a2e'))),
 'mushling': (16, 16, lambda P: (P.ell(8, 6, 7, 4.5, '#e07ab0'), P.ell(6, 4, 3, 1.5, '#ffb8dc'), P.disc(4, 6, 1.1, '#fff0f8'), P.disc(9, 3.5, 1.1, '#fff0f8'), P.disc(12, 6, 1.1, '#fff0f8'), P.rect(5, 9, 6, 5, '#f0e0c8'), P.px(6, 11, '#2a1a1a'), P.px(9, 11, '#2a1a1a'), P.rect(4, 14, 3, 1, '#c8a880'), P.rect(9, 14, 3, 1, '#c8a880'))),
 # 츠즈라가 실로 내려보내는 새끼 거미 (요괴): 보랏빛 몸, 등의 금 무늬, 붉은 눈, 무릎을 세운 여덟 다리
 'spiderling': (22, 18, lambda P: ([P.px(11 + sx * dx, y0 + dy, c) for sx in (-1, 1) for (y0, leg) in ((6, ((4, 0), (5, -1), (6, -2), (7, -2), (8, -1), (9, 0), (10, 1))), (8, ((4, 0), (5, -1), (6, -1), (7, -1), (8, 0), (9, 1), (10, 2))),
     (10, ((4, 0), (5, 0), (6, 0), (7, 1), (8, 2), (9, 3))), (12, ((4, 0), (5, 1), (6, 1), (7, 2), (8, 3), (8, 4)))) for (dx, dy) in leg for c in ['#6a3a9a']],
     P.ell(11, 11, 4.5, 4.5, '#3a1a5a'), P.ell(10, 10, 2.2, 2, '#7a4ab8'), P.disc(11, 6, 2.8, '#5a2a8a'), P.rect(10, 10, 2, 3, '#ffd24a'), P.px(10, 5, '#ff4a6a'), P.px(12, 5, '#ff4a6a'), P.px(11, 1, '#dcd8ff'), P.px(11, 2, '#dcd8ff'))),
 'spiderling': (22, 18, lambda P: ([(P.rect(10 - 3 - k * 2, 7 + k * 2 - (2 if k < 2 else 0), 3, 1, '#4a2a6a'), P.rect(10 + 3 + k * 2, 7 + k * 2 - (2 if k < 2 else 0), 3, 1, '#4a2a6a'),
     P.px(10 - 4 - k * 2, 8 + k * 2 - (2 if k < 2 else 0), '#4a2a6a'), P.px(12 + 4 + k * 2, 8 + k * 2 - (2 if k < 2 else 0), '#4a2a6a')) for k in range(4)],
     P.ell(11, 10, 5, 4.5, '#3a1a5a'), P.ell(10, 9, 2.5, 2, '#7a4ab8'), P.disc(11, 5, 3, '#5a2a8a'), P.rect(10, 9, 2, 3, '#ffd24a'), P.px(10, 4, '#ff4a6a'), P.px(12, 4, '#ff4a6a'), P.px(11, 1, '#dcd8ff'))),
}
for name, (w, h, fn) in ENEMIES.items(): make(f'enemies/{name}.png', w, h, fn)

# ── 적 탄 (VFX 풍: 매끈한 그라데이션, 진짜 알파로 다듬은 가장자리, 흰 심지. 빛 번짐은 게임이 make-glow.py 그림으로 더한다)
# 색: [진한 테두리, 본색, 밝은 색]
COLORS = {
 'pink': ['#8a1450', '#ff5fa2', '#ffd0e4'], 'orange': ['#8a3a10', '#ff9a3c', '#ffe2b8'],
 'blue': ['#183a9a', '#5fa8ff', '#d4e8ff'], 'gold': ['#8a6410', '#ffd24a', '#fff4c4'],
 'green': ['#0f6a3a', '#5dff9a', '#d8ffe6'], 'cyan': ['#0f5a7a', '#5ff0ff', '#dcfcff'],
 'violet': ['#4a1a8a', '#b47aff', '#ead8ff'], 'red': ['#7a0f1c', '#ff4a5a', '#ffd0d0'],
}
SS = 4   # 한 픽셀을 SS×SS 로 나눠 계산해 가장자리를 매끈하게 한다

def lerp(c1, c2, t): return tuple(c1[i] + (c2[i] - c1[i]) * t for i in range(4))

def energy(col, core=1.0):
    """깊이(가장자리에서 안쪽으로 몇 픽셀인가, 가장 깊은 곳 depth_max) → RGBA. 테두리 → 본색 → 밝은 색 → 흰 심지."""
    d, m, l = (rgba(c) for c in col); w = rgba('#ffffff')
    def f(dd, dmax):
        if dd < 0: return None
        rim = min(0.9, dmax * 0.3)          # 가는 탄은 테두리도 가늘게
        if dd < rim: return d
        t = min(1.0, (dd - rim) / max(0.4, dmax - rim))
        if t < 0.35: return lerp(m, l, t / 0.35)
        if t < 0.7: return lerp(l, w, (t - 0.35) / 0.35 * core)
        return lerp(l, w, core)
    return f

def sdf_sprite(path, w, h, sdf, paint, dmax=None, cx=None, cy=None):
    """sdf(u, v): 모양 안쪽이면 음수(가장자리까지의 거리). paint(깊이, 최대 깊이) → RGBA 또는 None."""
    cx = w / 2 if cx is None else cx; cy = h / 2 if cy is None else cy
    if dmax is None:
        dmax = max(-sdf(i / SS + .5 / SS - cx, j / SS + .5 / SS - cy) for i in range(w * SS) for j in range(h * SS))
    im = Image.new('RGBA', (w, h), (0, 0, 0, 0))
    for j in range(h):
        for i in range(w):
            acc = [0.0, 0.0, 0.0, 0.0]
            for sj in range(SS):
                for si in range(SS):
                    u = i + (si + .5) / SS - cx; v = j + (sj + .5) / SS - cy
                    c = paint(-sdf(u, v), dmax)
                    if c is None: continue
                    a = c[3] / 255
                    acc[0] += c[0] * a; acc[1] += c[1] * a; acc[2] += c[2] * a; acc[3] += a
            if acc[3] <= 0: continue
            n = SS * SS
            im.putpixel((i, j), (int(acc[0] / acc[3]), int(acc[1] / acc[3]), int(acc[2] / acc[3]), int(255 * acc[3] / n)))
    full = os.path.join(ROOT, path); os.makedirs(os.path.dirname(full), exist_ok=True)
    im.save(full)

def circle(r): return lambda u, v: math.hypot(u, v) - r
def ellipse(a, b): return lambda u, v: (math.hypot(u / a, v / b) - 1) * min(a, b)
def seg_dist(px_, py_, ax, ay, bx, by):
    dx, dy = bx - ax, by - ay
    t = max(0, min(1, ((px_ - ax) * dx + (py_ - ay) * dy) / (dx * dx + dy * dy)))
    return math.hypot(px_ - ax - dx * t, py_ - ay - dy * t)
def poly(pts):
    """볼록·오목 다각형의 부호 있는 거리 (안쪽 음수)."""
    def f(u, v):
        d = min(seg_dist(u, v, *pts[i], *pts[(i + 1) % len(pts)]) for i in range(len(pts)))
        inside = False
        for i in range(len(pts)):
            (x1, y1), (x2, y2) = pts[i], pts[(i + 1) % len(pts)]
            if (y1 > v) != (y2 > v) and u < (x2 - x1) * (v - y1) / (y2 - y1) + x1: inside = not inside
        return -d if inside else d
    return f

for cn, col in COLORS.items():
    sdf_sprite(f'bullets/orb-{cn}.png', 11, 11, circle(4.5), energy(col))
    sdf_sprite(f'bullets/big-{cn}.png', 18, 18, circle(8), energy(col))
    sdf_sprite(f'bullets/rice-{cn}.png', 12, 6, ellipse(5.6, 2.6), energy(col))

# 여우불: 물방울 꼴 불꽃 (오른쪽이 앞, 꼬리가 왼쪽). 머리 반지름 R, 꼬리 길이 L
def teardrop(R, L, hx):
    def f(u, v):
        x = u - hx
        if x >= 0: return math.hypot(x, v) - R
        k = max(0.0, 1 + x / L)
        return max(abs(v) - R * k ** 0.8, -L - x, math.hypot(x, v) - R - L)
    return f
for cn in ('red', 'violet'):
    sdf_sprite(f'bullets/flame-{cn}.png', 14, 11, teardrop(3.8, 8, 2.2), energy(COLORS[cn]))
# 노엘: 별 (돌면서 난다)
def star_sdf(u, v):
    r, a = math.hypot(u, v), math.atan2(v, u)
    k = math.cos(2.5 * (a + math.pi / 2)) ** 2
    return (r - (2.6 + 3.6 * k ** 1.6)) * 0.8
for cn in ('gold', 'pink', 'blue'): sdf_sprite(f'bullets/star-{cn}.png', 14, 14, star_sdf, energy(COLORS[cn]))
# 노엘: 고양이 발자국 (발바닥 + 발가락 넷)
def paw_sdf(u, v):
    parts = [ellipse(3.8, 3.0)(u - 0, v - 2.2), circle(1.8)(u + 4.4, v + 1.2), circle(1.8)(u + 1.6, v + 3.6), circle(1.8)(u - 1.6, v + 3.6), circle(1.8)(u - 4.4, v + 1.2)]
    return min(parts)
for cn in ('violet', 'pink'): sdf_sprite(f'bullets/paw-{cn}.png', 14, 13, paw_sdf, energy(COLORS[cn], 0.8), cy=6.5)
# 노엘: 물약병 (던져서 터진다) — 빛나는 초록 물약, 유리병 윤곽
def potion_paint(dd, dmax):
    return energy(['#2a7a5a', '#5dff9a', '#d8ffe6'])(dd, dmax)
def potion_sdf(u, v):
    return min(circle(4.3)(u, v - 2), poly([(-1.8, -7), (1.8, -7), (1.8, -1), (-1.8, -1)])(u, v))
sdf_sprite('bullets/potion-green.png', 13, 15, potion_sdf, potion_paint, cy=7.5)
# FA-00: 미사일 — 앞이 둥근 빛 탄두, 뒤로 길게 가늘어지는 분사 꼬리 (오른쪽이 앞)
sdf_sprite('bullets/missile-red.png', 17, 8, teardrop(2.6, 10, 4.4), energy(COLORS['red']))
sdf_sprite('bullets/bolt-cyan.png', 14, 5, ellipse(6.6, 2.1), energy(COLORS['cyan']))
# 뇌수: 노란 번개탄 — 꺾인 번개 줄기 (오른쪽이 앞). 파란 구름 위에서 잘 보이게 금색
def zigzag_sdf(pts, w):
    def f(u, v):
        d = 1e9
        for (ax, ay), (bx, by) in zip(pts, pts[1:]):
            dx, dy = bx - ax, by - ay
            t = max(0.0, min(1.0, ((u - ax) * dx + (v - ay) * dy) / (dx * dx + dy * dy)))
            d = min(d, math.hypot(u - ax - dx * t, v - ay - dy * t))
        return d - w
    return f
sdf_sprite('bullets/bolt-gold.png', 15, 7, zigzag_sdf([(-6.0, 1.0), (-2.0, -1.6), (1.4, 1.6), (6.0, -0.6)], 1.25), energy(COLORS['gold']))
# 쿠로하: 검은 부적 — 붉게 타오르는 빛 종이. 글씨 획은 심지보다 어두운 붉은 빛 (오른쪽이 앞)
def ofuda_sprite(path, w, h):
    sdf_sprite(path, w, h, poly([(-6.8, -2.8), (6.8, -2.8), (6.8, 2.8), (-6.8, 2.8)]), energy(COLORS['red'], 0.85))
    im = Image.open(os.path.join(ROOT, path))
    for (x, y) in [(4, 3), (4, 4), (7, 3), (8, 4), (10, 3), (10, 4), (11, 4)]:
        im.putpixel((x, y), rgba('#c81a3a'))
    im.save(os.path.join(ROOT, path))
ofuda_sprite('bullets/ofuda-dark.png', 16, 8)
# 균열의 코하쿠: 흰 부적 — 하얗게 빛나는 종이에 붉은 먹 글씨 (오른쪽이 앞)
sdf_sprite('bullets/ofuda-white.png', 16, 8, poly([(-6.8, -2.8), (6.8, -2.8), (6.8, 2.8), (-6.8, 2.8)]), energy(['#7a6a8a', '#ece6ff', '#ffffff'], 0.6))
_im = Image.open(os.path.join(ROOT, 'bullets/ofuda-white.png'))
for (x, y) in [(4, 3), (4, 4), (7, 3), (8, 4), (10, 3), (10, 4), (11, 4)]:
    _im.putpixel((x, y), rgba('#e8243e'))
_im.save(os.path.join(ROOT, 'bullets/ofuda-white.png'))
# 균열의 코하쿠: 검은 여우불 — 붉게 빛나는 테와 먹빛 속, 가운데 붉은 눈 (쿠로하에게서 빼앗은 불. 오른쪽이 앞)
def darkfire_paint(dd, dmax):
    if dd < 0: return None
    if dd < 0.7: return rgba('#ffb0c0')
    if dd < 1.5: return lerp(rgba('#ff3a5a'), rgba('#6a1030'), (dd - 0.7) / 0.8)
    if dd < dmax - 1.0: return rgba('#1a0614')
    return rgba('#ff4a6a')
sdf_sprite('bullets/flame-dark.png', 14, 11, teardrop(3.8, 8, 2.2), darkfire_paint)
# 니힐: 공허 구체 — 빛나는 테두리 고리와 검은 속
def void_paint(dd, dmax):
    if dd < 0: return None
    if dd < 0.8: return rgba('#ead8ff')
    if dd < 2.0: return lerp(rgba('#ffffff'), rgba('#b47aff'), (dd - 0.8) / 1.2)
    if dd < 3.2: return lerp(rgba('#b47aff'), rgba('#2a0e4a'), (dd - 2.0) / 1.2)
    return rgba('#0c0414')
sdf_sprite('bullets/void-violet.png', 14, 14, circle(6.5), void_paint)
sdf_sprite('bullets/voidbig-violet.png', 24, 24, circle(11.5), void_paint)
# 균열의 우로보로스: 구멍으로 빨려 드는 소용돌이 (고리의 보라와 구분되는 푸른 테)
def void_blue_paint(dd, dmax):
    if dd < 0: return None
    if dd < 0.8: return rgba('#cfe4ff')
    if dd < 1.8: return lerp(rgba('#cfe4ff'), rgba('#3f78e8'), (dd - 0.8) / 1.0)
    if dd < 3.0: return lerp(rgba('#3f78e8'), rgba('#0c1c4a'), (dd - 1.8) / 1.2)
    return rgba('#050a1c')
sdf_sprite('bullets/void-blue.png', 14, 14, circle(6.0), void_blue_paint)
# 니힐: 균열 조각 (오른쪽이 앞)
for cn, col in (('violet', COLORS['violet']), ('white', ['#6a6a8a', '#e8e8ff', '#ffffff'])):
    sdf_sprite(f'bullets/shard-{cn}.png', 14, 7, poly([(-7, 0), (6.5, -3), (6.5, 3)]), energy(col))

# 리라: 거품 — 빛나는 테(흰 심지)와 옅게 비치는 속, 왼쪽 위 반짝임
def bubble_paint_r(R):
    def f(dd, dmax):
        if dd < 0: return None
        if dd < 1.0: return lerp(rgba('#5fd8f0'), rgba('#ffffff'), dd)
        if dd < 2.2: return lerp(rgba('#ffffff'), rgba('#7fe8ff'), (dd - 1.0) / 1.2)
        k = min(1.0, (dd - 2.2) / max(1.0, R - 2.2))
        c = lerp(rgba('#7fe8ff'), rgba('#2a90c0'), k); return (c[0], c[1], c[2], 150 - 90 * k)
    return f
def bubble_sdf(R):
    return lambda u, v: min(math.hypot(u, v) - R, max(-(math.hypot(u, v) - R), 0) if False else math.hypot(u, v) - R)
for nm, w, R in (('bubble', 14, 6.3), ('bubblebig', 22, 10.3)):
    sdf_sprite(f'bullets/{nm}-cyan.png', w, w, circle(R), bubble_paint_r(R))
    im = Image.open(os.path.join(ROOT, f'bullets/{nm}-cyan.png'))
    hx = int(w / 2 - R * 0.45); hy = int(w / 2 - R * 0.45)
    im.putpixel((hx, hy), (255, 255, 255, 255)); im.putpixel((hx + 1, hy), (230, 252, 255, 230)); im.putpixel((hx, hy + 1), (230, 252, 255, 230))
    im.save(os.path.join(ROOT, f'bullets/{nm}-cyan.png'))
# 리라: 음표 — 머리·대·깃발 모두 빛으로 (대는 2픽셀 굵기)
def note_sdf(u, v):
    return min(ellipse(3.2, 2.5)(u + 1.4, v - 3.2), poly([(0.4, -5.6), (2.3, -5.6), (2.3, 3), (0.4, 3)])(u, v), poly([(2.3, -5.6), (5.2, -3.0), (5.2, -1.2), (2.3, -3.4)])(u, v))
def bright(col):
    """가는 모양용: 테두리를 아주 얇게 두고 곧장 밝은 색 → 흰 심지."""
    d, m, l = (rgba(c) for c in col); w = rgba('#ffffff')
    def f(dd, dmax):
        if dd < 0: return None
        if dd < 0.35: return m
        t = min(1.0, (dd - 0.35) / max(0.3, dmax - 0.35))
        return lerp(m, l, t / 0.5) if t < 0.5 else lerp(l, w, (t - 0.5) / 0.5)
    return f
for cn in ('pink', 'violet', 'cyan'): sdf_sprite(f'bullets/note-{cn}.png', 12, 14, note_sdf, bright(COLORS[cn]), cy=7)
# 엘리제: 톱니 — 빛나는 톱니바퀴 (가운데 구멍), 돈다
def gear_sdf(u, v):
    r, a = math.hypot(u, v), math.atan2(v, u)
    tooth = max(0.0, min(1.0, (math.cos(a * 8) - 0.1) * 3))
    return max(r - (4.4 + 1.6 * tooth), 1.5 - r)
for cn in ('gold', 'orange'): sdf_sprite(f'bullets/gear-{cn}.png', 14, 14, gear_sdf, bright(COLORS[cn]))
# 시오리: 혼불 (오른쪽이 앞)
for cn, col in (('blue', COLORS['blue']), ('white', ['#6a7aa8', '#e8ecff', '#ffffff'])):
    sdf_sprite(f'bullets/soul-{cn}.png', 15, 11, teardrop(3.6, 9, 3.2), energy(col))
# 네페르: 스카라베 — 빛나는 딱정벌레 꼴 (오른쪽이 앞), 모래알
def scarab_sdf(u, v):
    return min(ellipse(4.0, 3.6)(u + 0.8, v), circle(2.0)(u - 4.0, v), ellipse(5.8, 1.1)(u + 0.6, v - 0.0) if False else ellipse(4.0, 3.6)(u + 0.8, v))
sdf_sprite('bullets/scarab-gold.png', 14, 12, scarab_sdf, bright(COLORS['gold']))
sdf_sprite('bullets/grain-orange.png', 7, 7, circle(2.6), energy(COLORS['orange']))
sdf_sprite('bullets/grain-gold.png', 7, 7, circle(2.6), energy(COLORS['gold']))

# 홍란: 엽전 — 가운데 네모 구멍이 뚫린 둥근 동전, 돈다
def coin_sdf(u, v): return max(math.hypot(u, v) - 4.6, 1.5 - max(abs(u), abs(v)))
SILVER = ['#4a5470', '#c8d4ec', '#ffffff']
sdf_sprite('bullets/coin-gold.png', 12, 12, coin_sdf, bright(COLORS['gold']))
sdf_sprite('bullets/coin-silver.png', 12, 12, coin_sdf, bright(SILVER))
sdf_sprite('bullets/coin-red.png', 12, 12, coin_sdf, bright(COLORS['red']))
# 시그리: 얼음 결정 (육각, 천천히 돈다), 얼음 조각
def hexa(u, v):
    a = math.atan2(v, u); r = math.hypot(u, v)
    k = math.cos(math.pi / 6) / math.cos(((a + math.pi / 6) % (math.pi / 3)) - math.pi / 6)
    return r - 4.4 * k
sdf_sprite('bullets/crystal-cyan.png', 12, 12, hexa, energy(COLORS['cyan']))
sdf_sprite('bullets/crystal-blue.png', 12, 12, hexa, energy(COLORS['blue']))
sdf_sprite('bullets/shard-cyan.png', 14, 7, poly([(-7, 0), (6.5, -3), (6.5, 3)]), energy(COLORS['cyan']))
# 이그나: 불꽃 (주황·금)
for cn in ('orange', 'gold'): sdf_sprite(f'bullets/flame-{cn}.png', 14, 11, teardrop(3.8, 8, 2.2), energy(COLORS[cn]))
# 아스트레아: 글자 — 빛나는 룬 획(세로 대 + 가지 둘)
def glyph_sdf(u, v):
    w = 0.95
    return min(seg_dist(u, v, 0, -4.6, 0, 4.6) - w, seg_dist(u, v, 0, -1.6, 3.4, -4.2) - w, seg_dist(u, v, 0, 1.4, -3.4, -1.2) - w, seg_dist(u, v, 0, 4.6, 3.0, 3.0) - w)
for cn in ('violet', 'gold', 'blue'): sdf_sprite(f'bullets/glyph-{cn}.png', 12, 13, glyph_sdf, bright(COLORS[cn]), cy=6.5)
# 실바: 꽃잎(오른쪽이 앞), 잎, 포자
def petal_sdf(u, v): return max(ellipse(5.2, 2.8)(u, v), -(math.hypot(u + 6.2, v) - 2.0))
for cn in ('pink', 'gold'): sdf_sprite(f'bullets/petal-{cn}.png', 12, 8, petal_sdf, energy(COLORS[cn]))
def leaf_sdf(u, v): return max(math.hypot(u, v + 4.2) - 6.0, math.hypot(u, v - 4.2) - 6.0) if False else max(math.hypot(u, v + 4.0) - 5.6, math.hypot(u, v - 4.0) - 5.6)
LEAF_AUT = ['#7a2a0a', '#ff8a2a', '#ffe0a0']
for cn, col in (('green', COLORS['green']), ('orange', LEAF_AUT)):
    sdf_sprite(f'bullets/leaf-{cn}.png', 13, 7, lambda u, v: max(math.hypot(u, v + 4.0) - 5.6, math.hypot(u, v - 4.0) - 5.6) if False else max(math.hypot(u, v + 2.6) - 5.4, math.hypot(u, v - 2.6) - 5.4), energy(col))
def spore_paint(dd, dmax):
    c = energy(['#5a1a6a', '#d87aff', '#f8e0ff'])(dd, dmax)
    return c
sdf_sprite('bullets/spore-violet.png', 11, 11, lambda u, v: math.hypot(u, v) - (4.0 + 0.6 * math.cos(6 * math.atan2(v, u))), spore_paint)
sdf_sprite('bullets/spore-gold.png', 11, 11, lambda u, v: math.hypot(u, v) - (4.0 + 0.6 * math.cos(6 * math.atan2(v, u))), energy(COLORS['gold']))

# 츠즈라: 이슬 구슬(실에 맺히는 탄, 왼쪽 위 반짝임), 새끼 거미(오른쪽이 앞), 금 비녀(오른쪽이 뾰족한 끝), 고치
def dew_sprite(path, col):
    sdf_sprite(path, 9, 9, circle(3.6), energy(col, 0.9))
    im = Image.open(os.path.join(ROOT, path)); im.putpixel((3, 3), (255, 255, 255, 255)); im.save(os.path.join(ROOT, path))
for cn, col in (('silver', SILVER), ('violet', COLORS['violet']), ('gold', COLORS['gold'])): dew_sprite(f'bullets/dew-{cn}.png', col)
def spider_sdf(u, v):
    body = min(ellipse(3.0, 2.5)(u + 1.6, v), circle(1.7)(u - 2.2, v))
    legs = []
    for s in (-1, 1):
        for i, (ax, kx, ex) in enumerate(((1.6, 3.4, 5.4), (0.6, 1.4, 2.4), (-0.6, -1.2, -1.6), (-1.6, -3.6, -4.6))):
            legs.append(seg_dist(u, v, ax, s * 1.2, kx, s * 3.6) - 0.5)
            legs.append(seg_dist(u, v, kx, s * 3.6, ex, s * 5.6) - 0.45)
    return min(body, min(legs))
def thin(col, full=0.9):
    """가는 획용: 깊이 full 이면 흰 심지 (모양 전체의 최대 깊이와 상관없이)."""
    d, m, l = (rgba(c) for c in col); w = rgba('#ffffff')
    def f(dd, dmax):
        if dd < 0: return None
        if dd < 0.25: return lerp(d, m, dd / 0.25)
        t = min(1.0, (dd - 0.25) / (full - 0.25))
        return lerp(m, l, t / 0.6) if t < 0.6 else lerp(l, w, (t - 0.6) / 0.4)
    return f
def spider_paint(dd, dmax):
    return thin(['#5a2a9a', '#b47aff', '#ead8ff'], 1.6)(dd, dmax)
sdf_sprite('bullets/spider-violet.png', 13, 13, spider_sdf, spider_paint)
im = Image.open(os.path.join(ROOT, 'bullets/spider-violet.png'))
for (x, y) in [(4, 6), (5, 6)]: im.putpixel((x, y), rgba('#ffd24a'))   # 등의 금 무늬
im.putpixel((9, 6), rgba('#ff6a8a'))                                     # 붉은 눈
im.save(os.path.join(ROOT, 'bullets/spider-violet.png'))
def pin_sdf(u, v): return min(seg_dist(u, v, -4.5, 0, 6.8, 0) - 0.95 + 0.04 * (u + 4.5), circle(2.0)(u + 5.0, v))
sdf_sprite('bullets/pin-gold.png', 16, 5, pin_sdf, thin(COLORS['gold'], 0.8))
def cocoon_sdf(u, v): return ellipse(4.4, 6.4)(u, v)
def cocoon_paint(dd, dmax):
    return energy(['#3a2a5a', '#c8c0e8', '#ffffff'], 0.8)(dd, dmax)
sdf_sprite('bullets/cocoon-silver.png', 11, 15, cocoon_sdf, cocoon_paint)
im = Image.open(os.path.join(ROOT, 'bullets/cocoon-silver.png'))
for (x, y) in [(3, 4), (4, 5), (6, 7), (7, 8), (3, 9), (4, 10), (6, 4), (7, 3), (5, 11), (6, 12)]:
    if im.getpixel((x, y))[3] > 0: im.putpixel((x, y), rgba('#8a5ad8'))   # 감긴 실
im.save(os.path.join(ROOT, 'bullets/cocoon-silver.png'))

# 미라벨: 거울 조각 — 길쭉한 마름모 유리(오른쪽이 앞). 가운데 결을 경계로 윗면은 빛을 받아 밝고 아랫면은 어둡다
def mirror_sprite(path, col):
    d, m, l = (rgba(c) for c in col); wh = rgba('#ffffff')
    sdf = poly([(-6.2, 0.6), (-1.0, -2.6), (6.4, 0), (-1.0, 2.6)])
    def paint(u, v):
        dd = -sdf(u, v)
        if dd < 0: return None
        if dd < 0.55: return d if v > 0 else m                      # 테두리: 아래는 진하게
        if abs(v - u * 0.05) < 0.45 and u > -4: return wh            # 가운데 결 (흰 심지)
        return lerp(l, wh, 0.55) if v < 0 else m                     # 윗면 밝게, 아랫면 본색
    w, h = 14, 7
    im = Image.new('RGBA', (w, h), (0, 0, 0, 0))
    for j in range(h):
        for i in range(w):
            acc = [0.0, 0.0, 0.0, 0.0]
            for sj in range(SS):
                for si in range(SS):
                    c = paint(i + (si + .5) / SS - w / 2, j + (sj + .5) / SS - h / 2)
                    if c is None: continue
                    a = c[3] / 255
                    acc[0] += c[0] * a; acc[1] += c[1] * a; acc[2] += c[2] * a; acc[3] += a
            if acc[3] <= 0: continue
            im.putpixel((i, j), (int(acc[0] / acc[3]), int(acc[1] / acc[3]), int(acc[2] / acc[3]), int(255 * acc[3] / (SS * SS))))
    im.save(os.path.join(ROOT, path))
for cn, col in (('violet', COLORS['violet']), ('silver', SILVER), ('lilac', ['#6a3aa0', '#d8b8ff', '#f6eeff'])):
    mirror_sprite(f'bullets/mirror-{cn}.png', col)

# 시안: 데이터 탄(모서리가 살짝 둥근 네모 + 가운데 흰 심지, 돌지 않는다), 커서 탄(화살표 커서, 끝이 오른쪽 = 앞)
def rbox(h, r): return lambda u, v: math.hypot(max(abs(u) - h + r, 0), max(abs(v) - h + r, 0)) + min(max(abs(u) - h + r, abs(v) - h + r), 0) - r
for cn in ('cyan', 'pink'): sdf_sprite(f'bullets/packet-{cn}.png', 10, 10, rbox(3.9, 1.1), energy(COLORS[cn]))
def cursor_sdf(u, v):
    return poly([(6.6, 0), (-5.6, -5.4), (-2.6, -0.2), (-6.2, 3.0), (-4.6, 4.8), (-1.2, 1.6)])(u, v)
for cn in ('pink', 'cyan'): sdf_sprite(f'bullets/cursor-{cn}.png', 15, 12, cursor_sdf, bright(COLORS[cn]), cx=7.5, cy=5.5)
# 균열의 시안: 진홍 데이터 탄, 지워진 데이터 탄(먹빛 속에 진홍 테와 붉은 심지), 진홍 커서 탄
sdf_sprite('bullets/packet-red.png', 10, 10, rbox(3.9, 1.1), energy(COLORS['red']))
def erased_paint(dd, dmax):
    if dd < 0: return None
    if dd < 0.7: return rgba('#ffc0cc')
    if dd < 1.6: return lerp(rgba('#ff3a5a'), rgba('#7a0a22'), (dd - 0.7) / 0.9)
    if dd < dmax - 1.0: return rgba('#12040a')
    return lerp(rgba('#ff4a6a'), rgba('#ffd0d8'), min(1.0, (dd - dmax + 1.0) / 0.6))
sdf_sprite('bullets/packet-dark.png', 10, 10, rbox(3.9, 1.1), erased_paint)
sdf_sprite('bullets/cursor-red.png', 15, 12, cursor_sdf, bright(COLORS['red']), cx=7.5, cy=5.5)

# 엔쥬(꼬마 염라 판관): 주묵 방울(붓끝에서 튄 먹, 오른쪽이 앞), 저울추(위에 고리), 도장(네모 인면에 안쪽 테), 사슬 고리(오른쪽이 앞)
for cn in ('red', 'gold'): sdf_sprite(f'bullets/ink-{cn}.png', 12, 10, teardrop(3.6, 5.5, 2.0), energy(COLORS[cn]))
def weight_sdf(u, v):
    body = poly([(-2.8, -3.2), (2.8, -3.2), (5.6, 5.4), (-5.6, 5.4)])(u, v) - 0.9
    loop = abs(math.hypot(u, v + 5.6) - 2.0) - 0.75
    return min(body, loop)
sdf_sprite('bullets/weight-gold.png', 16, 20, weight_sdf, energy(COLORS['gold']), cy=10.0)
def seal_paint(dd, dmax):
    if 1.5 < dd < 2.3: return rgba('#7a0f1c')
    return energy(COLORS['red'])(dd, dmax)
sdf_sprite('bullets/seal-red.png', 11, 11, rbox(4.3, 1.0), seal_paint)
def link_sdf(u, v): return abs(ellipse(4.6, 2.7)(u, v)) - 0.8
sdf_sprite('bullets/link-gold.png', 12, 8, link_sdf, bright(COLORS['gold']))

# 리베타(에이스 파일럿): 예광탄(길쭉한 빛줄기, 머리가 밝다. 오른쪽이 앞), 비행운 구름(뭉게뭉게한 흰 증기), 투하 폭탄(꼬리 날개, 오른쪽이 앞)
def tracer_sdf(u, v): return seg_dist(u, v, -5.8, 0, 3.8, 0) - (0.7 + 0.15 * max(0.0, u + 5.8))
for cn in ('red', 'gold'): sdf_sprite(f'bullets/tracer-{cn}.png', 16, 7, tracer_sdf, bright(COLORS[cn]))
def puff_sdf(u, v): return min(math.hypot(u, v + 0.4) - 3.3, math.hypot(u - 2.0, v - 1.2) - 2.3, math.hypot(u + 2.1, v - 1.0) - 2.2, math.hypot(u + 0.6, v - 2.0) - 2.3)
sdf_sprite('bullets/puff-white.png', 11, 11, puff_sdf, energy(['#5a6070', '#dce2ec', '#ffffff'], 0.7))
sdf_sprite('bullets/puff-red.png', 11, 11, puff_sdf, energy(COLORS['red'], 0.8))
def bomb_sdf(u, v): return min(ellipse(4.2, 2.4)(u - 0.8, v), poly([(-6.0, -3.2), (-2.6, 0), (-6.0, 3.2), (-4.8, 0)])(u, v))
sdf_sprite('bullets/bomb-red.png', 14, 9, bomb_sdf, bright(COLORS['red']))

# 스칼렛(유령선 선장): 포탄(쇠 껍데기 띠 + 달아오른 속), 닻 사슬(가운데 버팀대가 있는 고리, 오른쪽이 앞), 닻(오른쪽 = 닻머리가 앞),
# 유령 해골(눈·코 구멍이 어둡다)
def uv_sprite(path, w, h, paint):
    im = Image.new('RGBA', (w, h), (0, 0, 0, 0))
    for j in range(h):
        for i in range(w):
            acc = [0.0, 0.0, 0.0, 0.0]
            for sj in range(SS):
                for si in range(SS):
                    c = paint(i + (si + .5) / SS - w / 2, j + (sj + .5) / SS - h / 2)
                    if c is None: continue
                    a = c[3] / 255
                    acc[0] += c[0] * a; acc[1] += c[1] * a; acc[2] += c[2] * a; acc[3] += a
            if acc[3] <= 0: continue
            im.putpixel((i, j), (int(acc[0] / acc[3]), int(acc[1] / acc[3]), int(acc[2] / acc[3]), int(255 * acc[3] / (SS * SS))))
    full = os.path.join(ROOT, path); os.makedirs(os.path.dirname(full), exist_ok=True)
    im.save(full)
def cannon_paint(col, iron):
    d, m, l = (rgba(c) for c in col); wh = rgba('#ffffff'); ir0, ir1 = rgba(iron[0]), rgba(iron[1])
    def f(u, v):
        r = math.hypot(u, v)
        if r > 4.8: return None
        if r > 4.0: return m                                            # 달아오른 테
        cr = math.hypot(u - 0.6, v - 0.6)                               # 달아오른 속 (가운데에서 조금 아래로)
        if cr < 0.9: return wh
        if cr < 1.7: return lerp(l, wh, (1.7 - cr) / 0.8 * 0.7)
        if cr < 2.3: return lerp(m, l, (2.3 - cr) / 0.6)
        k = min(1.0, max(0.0, (u + v) / 8.0 + 0.5))                     # 쇠 껍데기: 왼쪽 위가 밝다
        if math.hypot(u + 2.0, v + 2.0) < 0.9: return lerp(ir1, wh, 0.5)
        return lerp(ir1, ir0, k)
    return f
for cn, iron in (('red', ('#2a1018', '#6a3440')), ('cyan', ('#0e2028', '#3a6470'))): uv_sprite(f'bullets/cannon-{cn}.png', 11, 11, cannon_paint(COLORS[cn], iron))
def chain_sdf(u, v): return min(abs(ellipse(4.4, 2.9)(u, v)) - 0.85, max(abs(u) - 0.55, abs(v) - 2.6))
sdf_sprite('bullets/chain-cyan.png', 12, 9, chain_sdf, bright(COLORS['cyan']))
def anchor_sdf(u, v):
    shank = seg_dist(u, v, -6.0, 0, 6.0, 0) - 1.05
    ring = abs(math.hypot(u + 7.6, v) - 1.9) - 0.7
    stock = seg_dist(u, v, -4.4, -4.6, -4.4, 4.6) - 0.9
    r = math.hypot(u + 1.5, v)
    ang = math.atan2(v, u + 1.5)
    arms = (abs(r - 7.2) - 1.15) if abs(ang) < 1.25 else 9.0
    fl = min(poly([(1.6, -6.6), (-2.6, -9.2), (-0.4, -4.8)])(u, v), poly([(1.6, 6.6), (-2.6, 9.2), (-0.4, 4.8)])(u, v))
    crown = math.hypot(u - 5.7, v) - 1.5
    return min(shank, ring, stock, arms, fl - 0.15, crown)
sdf_sprite('bullets/anchor-cyan.png', 21, 20, anchor_sdf, bright(COLORS['cyan']), cx=10.5, cy=10.0)
def skull_paint(col):
    d, m, l = (rgba(c) for c in col); wh = rgba('#ffffff'); hole = rgba('#10202a')
    head = lambda u, v: min(math.hypot(u, v + 0.9) - 4.3, max(abs(u) - 2.5, abs(v - 3.0) - 1.7))
    def f(u, v):
        dd = -head(u, v)
        if dd < 0: return None
        if math.hypot(abs(u) - 1.75, v + 0.3) < 1.15: return hole                     # 눈구멍
        if abs(u) < 0.6 and 1.2 < v < 2.2: return hole                                # 코
        if v > 3.0 and abs(u) < 2.2 and int(math.floor(u + 3.0)) % 2 == 0: return lerp(d, m, 0.5)   # 이빨 사이
        if dd < 0.6: return d
        t = min(1.0, (dd - 0.6) / 2.6)
        return lerp(m, l, t / 0.5) if t < 0.5 else lerp(l, wh, (t - 0.5) / 0.5 * 0.8)
    return f
for cn in ('cyan', 'red'): uv_sprite(f'bullets/skull-{cn}.png', 11, 11, skull_paint(COLORS[cn]))
# 마이트(스핑크스 판관): 마아트의 깃털(끝이 살짝 휘어 늘어진 타조 깃털, 꼬리는 V 로 갈라짐. 오른쪽이 앞),
# 석판 조각(모래색 돌 조각에 빛나는 테와 상형 획 하나. 굴러가며 돈다)
def feather_sdf(u, v):
    vb = v + 0.028 * (u + 1.0) ** 2 - 0.45          # 앞(오른쪽)으로 갈수록 살짝 아래로 휜다
    body = ellipse(6.4, 2.5)(u, vb)
    notch = poly([(-7.2, -1.6), (-4.4, 0.2), (-7.2, 1.8)])(u, vb)
    return max(body, -notch)
for cn in ('gold', 'blue', 'violet'): sdf_sprite(f'bullets/feather-{cn}.png', 15, 9, feather_sdf, energy(COLORS[cn]), cx=7.5, cy=4.5)
# 균열의 베드르폴니르: 흰 깃(매), 수리 칼깃(길고 깃대가 흰 금빛 깃. 오른쪽이 앞), 눈동자(세로로 찢어진 눈. 보라는 매의 눈, 금은 삼킨 수리의 눈)
VEDR_W = ['#6a5a9a', '#e8e4ff', '#ffffff']
sdf_sprite('bullets/feather-white.png', 15, 9, feather_sdf, energy(VEDR_W, 0.7), cx=7.5, cy=4.5)
def quill_paint(col):
    d, m, l = (rgba(c) for c in col); wh = rgba('#ffffff')
    def f(u, v):
        vb = v + 0.007 * (u + 2.0) ** 2 - 0.3
        t = (u + 6.4) / 16.0                                            # 0 깃촉 쪽 → 1 깃 끝(앞)
        if u < -9.4 or t > 1: return None
        if t < 0: return wh if abs(vb) < 0.5 else None                  # 깃촉(뒤로 나온 깃대)
        hw = 3.6 * math.sin(math.pi * min(1.0, t * 1.25) ** 0.8 * 0.5) * (1 - max(0.0, t - 0.55) / 0.45) ** 0.7 + 0.25
        av = abs(vb)
        if av > hw: return None
        if av < 0.5: return wh                                          # 깃대
        if hw - av < 0.7: return d
        barb = 0.5 + 0.5 * math.sin((u - av * 1.4) * 2.4)               # 비스듬한 깃가지 결
        return lerp(m, l, 0.15 + 0.6 * barb)
    return f
for cn, col in (('gold', COLORS['gold']), ('white', VEDR_W)): uv_sprite(f'bullets/quill-{cn}.png', 21, 9, quill_paint(col))
def eye_paint(col):
    d, m, l = (rgba(c) for c in col); wh = rgba('#ffffff'); ink = rgba('#0c0618')
    def f(u, v):
        r = math.hypot(u, v)
        if r > 5.6: return None
        if r > 4.7: return d                                            # 어두운 테
        if r > 3.5: return lerp(l, wh, (4.7 - r) / 1.2)                 # 흰자
        if math.hypot(u + 1.3, v + 1.4) < 0.85: return wh               # 반짝임
        if abs(u) < 0.95 * (1 - (v / 3.3) ** 2) and abs(v) < 3.2: return ink   # 세로로 찢어진 눈동자
        return lerp(m, d, max(0.0, (r - 1.2) / 2.6) * 0.7)             # 홍채
    return f
for cn in ('violet', 'gold'): uv_sprite(f'bullets/eye-{cn}.png', 12, 12, eye_paint(COLORS[cn]))
def slab_paint(col):
    d, m, l = (rgba(c) for c in col); wh = rgba('#ffffff'); st0, st1 = rgba('#6a4a28'), rgba('#c8a070')
    box = rbox(4.0, 1.0)
    def f(u, v):
        uu, vv = u / 0.85, v
        dd = -box(uu, vv)
        if dd < 0: return None
        if dd < 0.7: return m                                         # 빛나는 테
        if dd < 1.2: return lerp(m, l, 0.6)
        if abs(uu) < 0.55 and abs(vv) < 2.2: return lerp(l, wh, 0.7)  # 상형 획
        if abs(vv + 0.6) < 0.4 and abs(uu) < 1.6: return lerp(l, wh, 0.4)
        return lerp(st1, st0, min(1.0, max(0.0, (uu + vv) / 6.0 + 0.5)))
    return f
for cn in ('gold', 'blue'): uv_sprite(f'bullets/slab-{cn}.png', 9, 10, slab_paint(COLORS[cn]))
# 미믹 상자 (스칼렛이 부르는 졸개): 이빨을 드러내고 벌어진 보물 상자, 어둠 속 청록 눈, 금 테·자물쇠
def mimic_draw(P):
    P.rect(3, 10, 18, 8, '#7a3a1c'); P.rect(4, 10, 16, 1, '#a85a2a'); P.rect(3, 14, 18, 1, '#5a2a14')
    P.rect(3, 17, 18, 1, '#e0b040'); P.rect(3, 10, 1, 8, '#e0b040'); P.rect(20, 10, 1, 8, '#e0b040')
    P.rect(11, 11, 3, 4, '#ffd24a'); P.px(12, 12, '#6a4a10'); P.px(12, 13, '#6a4a10')
    P.rect(4, 6, 16, 4, '#1a0a14')
    for x in range(5, 20, 2): P.px(x, 6, '#fff4dc'); P.px(x + 1, 9, '#fff4dc')
    P.disc(12, 9.2, 1.7, '#e04a6a'); P.px(12, 8, '#ff9ab0')
    P.px(8, 7, '#7affe8'); P.px(9, 7, '#d8fff8'); P.px(15, 7, '#7affe8'); P.px(16, 7, '#d8fff8')
    P.rect(2, 1, 20, 5, '#5a2c18'); P.rect(3, 1, 18, 1, '#8a4a24'); P.rect(2, 5, 20, 1, '#e0b040'); P.rect(11, 2, 2, 3, '#e0b040')
    P.px(1, 8, '#5ff0e0'); P.px(0, 7, '#5ff0e0'); P.px(22, 9, '#5ff0e0'); P.px(23, 8, '#5ff0e0')
make('enemies/mimic.png', 24, 20, mimic_draw)

# 스카디(설원의 사냥꾼): 얼음 화살 (오른쪽이 앞. 결정 촉이 하얗게 빛나고, 가는 살, 꼬리에 깃 둘). white 는 남색 테, cyan 은 얼음 하늘색
def arrow_sdf(u, v):
    shaft = seg_dist(u, v, -6.6, 0, 3.0, 0) - 0.62
    head = poly([(7.6, 0), (3.9, -2.5), (2.3, 0), (3.9, 2.5)])(u, v)
    fl = min(poly([(-3.8, 0), (-7.6, -2.6), (-6.4, 0)])(u, v), poly([(-3.8, 0), (-7.6, 2.6), (-6.4, 0)])(u, v)) + 0.1
    return min(shaft, head, fl)
sdf_sprite('bullets/arrow-white.png', 17, 7, arrow_sdf, bright(['#3a58b0', '#a8d4ff', '#eef8ff']), cx=8.5, cy=3.5)
sdf_sprite('bullets/arrow-cyan.png', 17, 7, arrow_sdf, bright(['#1a5a9a', '#4ab8f0', '#b8ecff']), cx=8.5, cy=3.5)
# 스카디가 부르는 흰 늑대 졸개: 시트 칸만 둔다 (그림은 보스 그리기가 skadi-wolf 이펙트로 그린다)
make('enemies/skadiwolf.png', 2, 2, lambda P: None, None)

# 메아리(장산범): 범 발자국(발바닥 + 발가락 넷, 오른쪽 = 발가락이 앞), 머리카락 매듭(가는 고리 셋이 엉킨 흰 타래, 천천히 돈다),
# 종이 탈(흰 탈에 먹색 웃는 눈과 지나치게 큰 입. 볼이 붉다)
MEARI_W = ['#5a5a78', '#e4e6f2', '#ffffff']
MEARI_G = ['#7a6420', '#f0d890', '#fff8dc']
def print_sdf(u, v):
    pad = ellipse(2.4, 3.1)(u + 2.2, v)
    toes = [circle(1.25)(u + 2.2 - 4.9 * math.cos(a), v - 4.9 * math.sin(a)) for a in (-1.0, -0.36, 0.36, 1.0)]
    return min([pad] + toes)
for cn, col in (('white', MEARI_W), ('gold', MEARI_G)): sdf_sprite(f'bullets/print-{cn}.png', 13, 12, print_sdf, bright(col))
def knot_sdf(u, v):
    # 동그랗게 말린 머리카락 한 타래: 바깥에서 안으로 감기는 나선 (두 바퀴)
    r, a = math.hypot(u, v), math.atan2(v, u)
    best = 9.0
    for k in range(-1, 3):
        th = a + k * 2 * math.pi
        if th < 0 or th > 4.2 * math.pi: continue
        best = min(best, abs(r - (0.9 + 0.33 * th)))
    return best - 0.5
sdf_sprite('bullets/knot-white.png', 11, 11, knot_sdf, bright(MEARI_W))
def tal_paint(col, cheek):
    d, m, l = (rgba(c) for c in col); wh = rgba('#ffffff'); ink = rgba('#24202e'); ck = rgba(cheek)
    face = ellipse(5.0, 5.9)
    def f(u, v):
        dd = -face(u, v)
        if dd < 0: return None
        # 웃는 눈 (^ ^ 모양으로 휜 먹색 눈매, 바깥 끝이 처진다)
        for sx in (-1, 1):
            ex = u - sx * 2.1
            if abs(ex) < 1.5 and abs(v + 1.6 + 0.55 * abs(ex) - 0.6 - 0.25 * ex * sx) < 0.55: return ink
        # 지나치게 큰 입 (양 끝이 치켜 올라간 초승달)
        if abs(u) < 3.6 and v > 0.6:
            top = 1.6 - 0.22 * (3.6 - abs(u)) * 0 + 0.12 * u * u * -1 + 1.0
            mid = 1.5 + 1.8 * (1 - (u / 3.6) ** 2)
            if 1.1 - 0.15 * u * u * -0.3 < v and v < mid + 0.9 and v > 2.5 - 0.11 * u * u: return ink
        if dd < 0.6: return d
        if math.hypot(abs(u) - 3.4, v - 0.6) < 0.9: return lerp(m, ck, 0.6)     # 볼
        t = min(1.0, (dd - 0.6) / 2.4)
        return lerp(m, l, t / 0.6) if t < 0.6 else lerp(l, wh, (t - 0.6) / 0.4 * 0.7)
    return f
for cn, col, ck in (('white', MEARI_W, '#ff8aa0'), ('gold', MEARI_G, '#ff9a6a')): uv_sprite(f'bullets/tal-{cn}.png', 13, 14, tal_paint(col, ck))

# 아스모(금서의 악마): 작은 잉크 방울 drop(오른쪽이 앞. 먹빛 몸에 빛나는 테·흰 반짝임. 웅덩이 물보라·거품),
# 하트(자홍 빛 하트, 낙인·유혹), 잉크 글자 abca…abcz(마도서가 쓰는 손글씨 영어 대문자 A~Z. 돌지 않고 늘 바로 선다),
# 검열 띠 cbar(보이지 않는 판정 조각. 이어 놓으면 띠가 되고, 띠 그림은 보스 그리기 훅이 길이에 맞춰 그린다)
ASMO_INK = {'violet': ['#c48cff', '#4a1c74', '#1e0c30'], 'pink': ['#ff5fd0', '#4a1040', '#200818']}
def drip_paint(rim, sdf):
    r0, mid, ink = (rgba(c) for c in rim); wh = rgba('#ffffff')
    def f(u, v):
        dd = -sdf(u, v)
        if dd < 0: return None
        if dd < 0.75: return r0                                                      # 빛나는 테
        if dd < 1.3: return lerp(r0, mid, (dd - 0.75) / 0.55)
        if math.hypot(u - 0.9, v + 1.0) < 0.9: return lerp(wh, r0, 0.25)             # 반짝임 (앞쪽 위)
        return lerp(mid, ink, min(1.0, (dd - 1.3) / 1.6))                             # 먹빛 속
    return f
for cn, col in ASMO_INK.items():
    uv_sprite(f'bullets/drop-{cn}.png', 9, 7, drip_paint(col, teardrop(2.9, 6.2, 1.6)))
def heart_sdf(u, v):
    v = -v + 0.6
    return min(math.hypot(u - 2.05, v - 1.0) - 2.6, math.hypot(u + 2.05, v - 1.0) - 2.6, poly([(-4.5, 0.4), (4.5, 0.4), (0, -5.2)])(u, v))
for cn in ('pink', 'violet'): sdf_sprite(f'bullets/heart-{cn}.png', 13, 12, heart_sdf, energy(COLORS[cn]), cy=6.2)
def strokes(segs, w=0.85, rings=()):
    def f(u, v):
        d = min(seg_dist(u, v, *s) for s in segs) - w
        for (cx, cy, r) in rings: d = min(d, abs(math.hypot(u - cx, v - cy) - r) - w)
        return d
    return f
def arc(cx, cy, r, a0, a1, n=10):
    """원호를 선분 n 개로. 각도는 도, 0 = 오른쪽, 90 = 아래(v 가 아래로 커진다)"""
    pts = [(cx + r * math.cos(math.radians(a0 + (a1 - a0) * k / n)), cy + r * math.sin(math.radians(a0 + (a1 - a0) * k / n))) for k in range(n + 1)]
    return [(pts[k][0], pts[k][1], pts[k + 1][0], pts[k + 1][1]) for k in range(n)]
def path(*pts): return [(pts[k][0], pts[k][1], pts[k + 1][0], pts[k + 1][1]) for k in range(len(pts) - 1)]
# 마도서가 쓰는 손글씨 영어 대문자 abca…abcz (아스모가 무작위로 늘어놓는다)
T, B, L, R = -4.2, 4.2, -3.1, 3.1
GLYPHS = {
    'a': path((-3.4, B), (0, -4.4), (3.4, B)) + path((-1.9, 1.3), (1.9, 1.3)),
    'b': path((L, T), (L, B)) + path((L, T), (0.6, T)) + arc(0.6, -2.1, 2.1, -90, 90) + path((0.6, 0), (L, 0)) + path((0.8, 0), (L, 0)) + arc(0.8, 2.1, 2.1, -90, 90) + path((0.8, B), (L, B)),
    'c': arc(0.5, 0, 3.9, 40, 320, 14),
    'd': path((L, T), (L, B)) + path((L, T), (-0.9, T)) + arc(-0.9, 0, 4.2, -90, 90, 12) + path((-0.9, B), (L, B)),
    'e': path((R, T), (L, T), (L, B), (R, B)) + path((L, 0), (1.8, 0)),
    'f': path((R, T), (L, T), (L, B)) + path((L, 0), (1.8, 0)),
    'g': arc(0.5, 0, 3.9, 40, 320, 14) + path((0.8, 0.6), (3.5, 0.6), (3.5, 2.4)),
    'h': path((L, T), (L, B)) + path((R, T), (R, B)) + path((L, 0), (R, 0)),
    'i': path((0, T), (0, B)) + path((-1.8, T), (1.8, T)) + path((-1.8, B), (1.8, B)),
    'j': path((-0.4, T), (3.2, T)) + path((1.6, T), (1.6, 1.8)) + arc(-0.7, 1.8, 2.3, 0, 180, 8),
    'k': path((L, T), (L, B)) + path((R, T), (L, 0.6)) + path((-1.0, -0.9), (3.4, B)),
    'l': path((L, T), (L, B), (R, B)),
    'm': path((-3.4, B), (-3.0, T), (0, 1.2), (3.0, T), (3.4, B)),
    'n': path((L, B), (L, T), (R, B), (R, T)),
    'o': arc(0, 0, 3.9, 0, 360, 16),
    'p': path((L, B), (L, T), (0.6, T)) + arc(0.6, -2.0, 2.2, -90, 90) + path((0.6, 0.4), (L, 0.4)),
    'q': arc(0, -0.2, 3.7, 0, 360, 16) + path((0.8, 1.6), (3.6, 4.4)),
    'r': path((L, B), (L, T), (0.6, T)) + arc(0.6, -2.0, 2.2, -90, 90) + path((0.6, 0.4), (L, 0.4)) + path((0.0, 0.4), (3.4, B)),
    's': arc(0, -2.1, 2.1, -15, -270, 10) + arc(0, 2.1, 2.1, -90, 165, 10),
    't': path((-3.4, T), (3.4, T)) + path((0, T), (0, B)),
    'u': path((L, T), (L, 1.2)) + arc(0, 1.2, 3.1, 180, 0, 10) + path((R, 1.2), (R, T)),
    'v': path((-3.4, T), (0, B), (3.4, T)),
    'w': path((-3.7, T), (-1.9, B), (0, -0.8), (1.9, B), (3.7, T)),
    'x': path((-3.2, T), (3.2, B)) + path((3.2, T), (-3.2, B)),
    'y': path((-3.3, T), (0, 0), (3.3, T)) + path((0, 0), (0, B)),
    'z': path((L, T), (R, T), (L, B), (R, B)),
}
LETTERS = {'abc' + k: strokes(v, w=0.8) for k, v in GLYPHS.items()}
ASMO_MAG = ['#7a1060', '#ff5fd0', '#ffd8f4']
for nm, sdf in LETTERS.items():
    for cn, col in (('pink', ASMO_MAG), ('violet', COLORS['violet'])): sdf_sprite(f'bullets/{nm}-{cn}.png', 11, 11, sdf, bright(col))
Image.new('RGBA', (4, 4), (0, 0, 0, 0)).save(os.path.join(ROOT, 'bullets/cbar-pink.png'))

# 멜리사(꿀벌 여왕): 꿀 칸 cell(꼭짓점이 위인 육각, 꿀이 찬 칸. 위가 번들거린다), 꿀 방울 honey(오른쪽이 앞인 물방울, 꼬리가 늘어진다),
# 독침 sting(오른쪽이 뾰족한 가는 가시), 꿀 웅덩이 pool(물결진 가장자리의 둥근 꿀 덩이, 윤기 둘)
HONEY = ['#7a3a06', '#ffb020', '#ffe9a0']
AMBER = ['#6a2004', '#ff8a1a', '#ffd090']
def hexp(r):
    def f(u, v):
        a = math.atan2(u, -v); rr = math.hypot(u, v)
        k = math.cos(math.pi / 6) / math.cos(((a + math.pi / 6) % (math.pi / 3)) - math.pi / 6)
        return rr - r * k
    return f
def honey_paint(col, shape, gloss):
    d, m, l = (rgba(c) for c in col); wh = rgba('#ffffff')
    def f(u, v):
        dd = -shape(u, v)
        if dd < 0: return None
        if dd < 0.75: return d
        if any(math.hypot(u - gx, v - gy) < gr for gx, gy, gr in gloss): return wh
        t = min(1.0, (dd - 0.75) / 2.6)
        base = lerp(m, l, t * 0.6)
        return lerp(base, l, max(0.0, min(1.0, (-u - v) / 9.0)))   # 왼쪽 위가 밝다
    return f
for cn, col in (('gold', HONEY), ('violet', COLORS['violet'])):
    uv_sprite(f'bullets/cell-{cn}.png', 15, 16, honey_paint(col, hexp(7.4), [(-2.4, -2.6, 1.1), (-0.6, -3.6, 0.6)]))
for cn, col in (('gold', HONEY), ('amber', AMBER)):
    sdf_sprite(f'bullets/honey-{cn}.png', 13, 9, teardrop(3.0, 7, 2.0), energy(col))
def sting_sdf(u, v): return poly([(7.2, 0), (-2.4, -2.1), (-6.4, 0), (-2.4, 2.1)])(u, v)
for cn, col in (('gold', HONEY), ('violet', COLORS['violet'])): sdf_sprite(f'bullets/sting-{cn}.png', 15, 6, sting_sdf, bright(col), cx=7.5, cy=3)
def pool_sdf(u, v):
    a = math.atan2(v, u)
    return math.hypot(u, v) - (9.6 + 0.35 * math.sin(a * 7) + 0.3 * math.sin(a * 3 + 1))
uv_sprite('bullets/pool-gold.png', 24, 24, honey_paint(HONEY, pool_sdf, [(-3.6, -4.0, 1.4), (-0.8, -6.0, 0.8), (3.8, 3.0, 0.7)]))

# 아우렐리아(황금룡): 깎은 보석 gem(위에서 본 팔각 브릴리언트 컷. 가운데 테이블 면, 둘레 여덟 면이 왼쪽 위 빛을 받아 밝고 어둡다.
# red 루비·green 에메랄드·white 다이아몬드·gold 숨결에 굳은 금 조각상), 금박 조각 flake(오른쪽이 앞인 얇고 모난 조각, gold·white)
GEMS = {'red': ['#5a0618', '#e8203e', '#ff9aaa'], 'green': ['#064a2a', '#18c070', '#9affc8'],
        'white': ['#4a5a8a', '#c8d8ff', '#ffffff'], 'gold': ['#6a4808', '#e8b020', '#fff0a0']}
def gem_paint(col):
    d, m, l = (rgba(c) for c in col); wh = rgba('#ffffff'); dk = lerp(d, m, 0.35)
    R, RT = 5.2, 2.4
    def octo(u, v): return max(abs(u), abs(v), (abs(u) + abs(v)) / math.sqrt(2))
    def f(u, v):
        o = octo(u, v)
        if o > R: return None
        if R - o < 0.75: return d                                                     # 테
        if abs(o - RT) < 0.4: return lerp(d, m, 0.6)                                  # 테이블 모서리 (어두운 선)
        if o < RT:                                                                    # 테이블 면
            if u + v < -1.2: return wh
            return lerp(l, wh, 0.35)
        sec = math.floor((math.atan2(v, u) + math.pi) / (math.pi / 4))
        ca = -math.pi + (sec + 0.5) * math.pi / 4
        lf = math.cos(ca - math.atan2(-1, -1))                                        # 왼쪽 위에서 오는 빛
        if lf > 0.5: return lerp(l, wh, 0.3)
        if lf > -0.2: return m
        return dk
    return f
for cn, col in GEMS.items(): uv_sprite(f'bullets/gem-{cn}.png', 11, 11, gem_paint(col))
FLAKE = {'gold': ['#6a4808', '#ffc83a', '#fff6c8'], 'white': ['#5a5a7a', '#f0f0ff', '#ffffff']}
for cn, col in FLAKE.items():
    sdf_sprite(f'bullets/flake-{cn}.png', 11, 7, poly([(-4.6, -1.2), (1.2, -2.6), (4.8, 0.4), (-1.6, 2.5)]), bright(col), cx=5.5, cy=3.5)

# 균열의 코하쿠(음양): 양 구슬(흰 몸에 검은 점), 음 구슬(먹빛 몸에 분홍 테와 흰 점), 태극 구슬(흰 반·검은 반, 돈다), 흰 여우불
def yy_paint(body, rim, dot, R=4.6, dr=1.3):
    b, rm, dt = rgba(body), rgba(rim), rgba(dot)
    def f(u, v):
        r = math.hypot(u, v)
        if r > R: return None
        if r > R - 0.9: return rm
        if math.hypot(u, v) < dr: return dt
        return lerp(b, rgba('#ffffff'), 0.25) if (u + v) < -1.5 and body != '#1a0614' else b
    return f
uv_sprite('bullets/yang-white.png', 11, 11, yy_paint('#f4f0ff', '#ff9ac0', '#1a0614'))
uv_sprite('bullets/yin-dark.png', 11, 11, yy_paint('#1a0614', '#ff5a8a', '#ffffff'))
def taiji_paint(u, v, R=8.2):
    r = math.hypot(u, v)
    if r > R: return None
    if r > R - 1.0: return rgba('#ff8ab4')                     # 분홍 테 (어두운 하늘에서도 보이게)
    h = R / 2
    if math.hypot(u, v + h) < R / 6.5: return rgba('#1a0614')   # 위 둥근 머리 안의 검은 점
    if math.hypot(u, v - h) < R / 6.5: return rgba('#ffffff')   # 아래 둥근 머리 안의 흰 점
    if math.hypot(u, v + h) < h: white = True
    elif math.hypot(u, v - h) < h: white = False
    else: white = u < 0
    return rgba('#f4f0ff') if white else rgba('#1a0614')
uv_sprite('bullets/taiji-white.png', 19, 19, taiji_paint)
sdf_sprite('bullets/flame-white.png', 14, 11, teardrop(3.8, 8, 2.2), energy(['#8a7aa8', '#e8e6ff', '#ffffff'], 0.8))

# ── 와카모 전용 탄 (꽃꽂이·여우불·무녀 도구). 다른 보스 탄을 빌리지 않는다
WK_GOLD = ['#7a5410', '#f0c860', '#fff6d0']
WK_PINK = ['#9a3a62', '#ffb4cc', '#fff0f4']
WK_BLUE = ['#1e4a8a', '#9fd8ff', '#ffffff']
WK_VIO = ['#4a2a8a', '#c8a8ff', '#ffffff']
# 침봉 바늘: 가는 금 바늘 + 뒤쪽의 어두운 받침 (오른쪽이 앞)
def wkpin_paint(u, v):
    if -6.5 <= u <= -4.5 and abs(v) <= 1.6: return rgba('#3a2a1a') if abs(v) > 0.7 or u < -6 else rgba('#6a5030')
    d = seg_dist(u, v, -4.5, 0, 7.0, 0) - (1.25 - 0.06 * (u + 4.5))
    if d > 0: return None
    t = min(1.0, -d / 0.9)
    return rgba(WK_GOLD[0]) if t < 0.2 else lerp(rgba(WK_GOLD[1]), rgba('#ffffff'), (t - 0.2) / 0.8)
uv_sprite('bullets/wkpin-gold.png', 16, 5, wkpin_paint)
# 매화 한 송이: 둥근 꽃잎 다섯, 가운데 금 꽃술 (돈다)
def ume_sdf(u, v):
    r = math.hypot(u, v); a = math.atan2(v, u)
    return r - (3.6 + 1.5 * abs(math.cos(2.5 * a)))
def ume_paint(dd, dmax):
    if dd < 0: return None
    if dd < 0.7: return rgba(WK_PINK[0])
    if dd > dmax - 1.2: return rgba('#ffe070')
    t = min(1.0, (dd - 0.7) / max(0.5, dmax - 1.9))
    return lerp(rgba(WK_PINK[1]), rgba('#ffffff'), t)
sdf_sprite('bullets/ume-pink.png', 13, 13, ume_sdf, ume_paint)
# 매화 꽃잎 한 장: 둥근 잎 끝이 살짝 패인 모양 (오른쪽이 앞)
def umep_sdf(u, v): return max(ellipse(4.2, 3.0)(u, v), -(math.hypot(u - 5.4, v) - 1.3))
sdf_sprite('bullets/umep-pink.png', 10, 8, umep_sdf, energy(WK_PINK, 0.8))
# 동백 꽃송이: 붉은 겹꽃잎, 노란 꽃술 (크다)
def tsubaki_sdf(u, v):
    r = math.hypot(u, v); a = math.atan2(v, u)
    return r - (6.4 + 1.0 * math.cos(5 * a))
def tsubaki_paint(dd, dmax):
    if dd < 0: return None
    if dd < 0.8: return rgba('#5a0a18')
    if dd > dmax - 2.2: return rgba('#fff4a0') if dd > dmax - 1.1 else rgba('#ffd040')
    t = min(1.0, (dd - 0.8) / max(0.5, dmax - 3.0))
    return lerp(rgba('#d8203a'), rgba('#ff8a9a'), t)
sdf_sprite('bullets/tsubaki-red.png', 17, 17, tsubaki_sdf, tsubaki_paint)
# 매화 가지 마디: 금빛 나무결 가지 + 앞쪽 분홍 봉오리 (오른쪽이 앞)
def branch_paint(u, v):
    if math.hypot(u - 4.2, v) < 2.3:
        return rgba('#ffffff') if math.hypot(u - 4.6, v + 0.4) < 0.9 else rgba(WK_PINK[1]) if math.hypot(u - 4.2, v) < 1.6 else rgba(WK_PINK[0])
    d = seg_dist(u, v, -6.0, 0.8, 3.0, -0.2) - 1.15
    if d > 0: return None
    return rgba('#5a3418') if d > -0.4 else rgba('#e8b070') if d > -0.9 else rgba('#fff0d0')
uv_sprite('bullets/branch-plum.png', 14, 7, branch_paint)
# 청백 여우불: 끝이 갈고리로 말린 불꽃 (오른쪽이 앞)
def kitsune_sdf(u, v):
    base = teardrop(3.6, 8.5, 2.4)(u, v + 0.6 * max(0.0, -u - 2.0) ** 1.2 * 0.25)
    return base
sdf_sprite('bullets/kitsune-blue.png', 15, 11, kitsune_sdf, energy(WK_BLUE, 0.9))
# 와카모 부적: 금 테 두른 흰 종이에 붉은 여우 문양 (오른쪽이 앞)
def wkfuda_paint(u, v):
    if abs(u) > 7.0 or abs(v) > 3.2: return None
    if abs(u) > 6.2 or abs(v) > 2.4: return rgba('#c89a30')
    if abs(u) > 5.4 or abs(v) > 1.7: return rgba('#fff0b0')
    if (abs(u - 1.0) < 0.8 and abs(v) < 1.0) or (abs(u + 1.6) < 0.6 and abs(abs(v) - 0.9) < 0.5) or (abs(u - 3.4) < 0.5 and abs(v) < 0.5):
        return rgba('#e02040')
    return rgba('#ffffff')
uv_sprite('bullets/wkfuda-gold.png', 16, 8, wkfuda_paint)
# 금 방울: 둥근 몸, 가로 홈과 아래 틈, 위 고리
def suzu_paint(u, v):
    if math.hypot(u, v + 5.0) < 1.6 and math.hypot(u, v + 5.0) > 0.7: return rgba('#c89a30')
    r = math.hypot(u, v + 0.4)
    if r > 4.6: return None
    if r > 3.9: return rgba('#7a5410')
    if abs(v - 1.6) < 0.5 and abs(u) < 3.2: return rgba('#7a5410')
    if v > 2.2 and abs(u) < 0.5: return rgba('#3a2a10')
    t = max(0.0, 1.0 - math.hypot(u + 1.3, v + 1.6) / 4.0)
    return lerp(rgba('#f0c040'), rgba('#ffffff'), t * t)
uv_sprite('bullets/suzu-gold.png', 11, 13, suzu_paint)
# 시메나와 매듭: 꼬인 새끼줄 고리 (빗금) + 흰 가운데
def nawa_paint(u, v):
    r = math.hypot(u, v)
    if r > 4.9: return None
    if r < 2.0: return rgba('#ffffff') if r < 1.2 else rgba('#fff4c8')
    if r > 4.3 or r < 2.5: return rgba('#7a5410')
    a = math.atan2(v, u)
    return rgba('#fff0b8') if math.sin(a * 6 + (r - 2.5) * 2.4) > 0 else rgba('#d8a840')
uv_sprite('bullets/nawa-gold.png', 11, 11, nawa_paint)
# 꼬리 끝 털: 은빛에서 끝이 보랏빛으로 물드는 털 뭉치 (오른쪽이 앞)
def fur_sdf(u, v): return teardrop(2.6, 8.0, 3.0)(u, v + 0.8 * math.sin(u * 0.7))
def fur_paint(dd, dmax):
    if dd < 0: return None
    if dd < 0.6: return rgba('#4a2a8a')
    t = min(1.0, (dd - 0.6) / max(0.5, dmax - 0.6))
    return lerp(rgba('#c8a8ff'), rgba('#ffffff'), t)
sdf_sprite('bullets/fur-violet.png', 13, 7, fur_sdf, fur_paint)

# ── UI 아이콘
make('ui/heart.png', 13, 12, lambda P: (P.disc(4.5, 4.5, 2.6, '#ff4a6a'), P.disc(8.5, 4.5, 2.6, '#ff4a6a'), P.tri(2, 5.5, 11, 5.5, 6.5, 10, '#ff4a6a'), P.px(4, 4, '#ffc0cc')))
make('ui/heart-empty.png', 13, 12, lambda P: (P.disc(4.5, 4.5, 2.6, '#4a3040'), P.disc(8.5, 4.5, 2.6, '#4a3040'), P.tri(2, 5.5, 11, 5.5, 6.5, 10, '#4a3040')))
make('ui/stone.png', 11, 13, lambda P: (P.tri(5.5, 1, 10, 6.5, 1, 6.5, '#7fe8ff'), P.tri(1, 6.5, 10, 6.5, 5.5, 12, '#3a8adf'), P.tri(5.5, 2.5, 8, 6.5, 5.5, 6.5, '#e4fbff'), P.tri(3, 6.5, 5.5, 6.5, 5.5, 10, '#6fc4ff')))
make('ui/pause.png', 9, 9, lambda P: (P.rect(1, 0, 3, 9, '#ffffff'), P.rect(5, 0, 3, 9, '#ffffff')), None)
make('ui/dash.png', 11, 9, lambda P: (P.tri(4, 0, 10, 4.5, 4, 9, '#ffffff'), P.rect(0, 2, 3, 1, '#ffffff'), P.rect(1, 4, 3, 1, '#ffffff'), P.rect(0, 6, 3, 1, '#ffffff')), None)
print('ok')

# 발레리(황실 근위대장): 훈장(붉은 띠 아래 금빛 별 원판), 리벳(대갈못. 둥근 머리의 놋쇠 못). 로키: 사슬 끝 얼음 칼날(오른쪽이 앞)
def medal_paint(u, v):
    r = math.hypot(u, v - 1.2)
    if r <= 4.6:
        a = math.atan2(v - 1.2, u) + math.pi / 2
        star = 1.35 + 1.75 * (0.5 + 0.5 * math.cos(a * 5)) ** 1.6
        if r > 3.9: return rgba('#8a5a10')
        if r < star: return lerp(rgba('#ffffff'), rgba('#fff0b0'), min(1, r / 3))
        return lerp(rgba('#ffd24a'), rgba('#d8902a'), min(1.0, max(0.0, (u + v) / 7 + 0.4)))
    if -6.4 <= v <= -2.4 and abs(u) <= 2.6 + (v + 6.4) * -0.12: return rgba('#f3e6c8') if abs(u) < 0.7 else rgba('#e0344a')
    return None
uv_sprite('bullets/medal-gold.png', 12, 14, medal_paint)
def rivet_paint(u, v):
    r = math.hypot(u, v)
    if r > 3.6: return None
    if r > 2.9: return rgba('#7a3a10')
    return lerp(rgba('#ffffff'), rgba('#ffb04a'), min(1.0, max(0.0, math.hypot(u + 0.9, v + 0.9) / 3.2)))
uv_sprite('bullets/rivet-gold.png', 9, 9, rivet_paint)
sdf_sprite('bullets/iceblade-cyan.png', 22, 11, poly([(10, 0), (2, -4.2), (-8, -1.8), (-5, 0), (-8, 1.8), (2, 4.2)]), bright(['#12407a', '#4ac0f0', '#d8f8ff']), cx=11, cy=5.5)
# ── 파순 (욕망을 부리는 하늘): 분홍은 천천히 흐르는 것, 진홍은 칼날, 검정은 가시, 금은 감로와 거둬 가는 것
PS_PINK = ['#b0346a', '#ff9cc4', '#fff4f8']
PS_RED = ['#6a0a24', '#ff3a5c', '#ffe8ec']
# 꽃잎: 한쪽이 뾰족하고 끝이 살짝 갈라진 벚꽃잎보다 긴 잎 (오른쪽이 앞)
def pspetal_sdf(u, v): return max(teardrop(3.0, 5.5, 2.0)(-u + 0.6, v), -(math.hypot(u - 5.2, v) - 1.2))
sdf_sprite('bullets/pspetal-pink.png', 13, 9, pspetal_sdf, energy(PS_PINK, 0.8))
# 검은 꽃잎: 속은 검고 테가 진홍으로 빛난다 (어두운 배경에서도 윤곽이 보이게)
def psdark_paint(dd, dmax):
    if dd < 0: return None
    if dd < 0.9: return rgba('#ff5a86')
    if dd < 1.6: return rgba('#8a1840')
    return rgba('#1c0a16')
sdf_sprite('bullets/pspetal-dark.png', 14, 10, pspetal_sdf, psdark_paint)
# 칼날: 꽃잎이 날을 세운 모습. 가늘고 곧다
sdf_sprite('bullets/psblade-red.png', 20, 7, poly([(9.4, 0), (1.5, -2.6), (-8.6, -0.9), (-6.4, 0), (-8.6, 0.9), (1.5, 2.6)]), energy(PS_RED, 0.75))
# 가시: 검은 줄기 가시, 끝과 테만 붉다
def psthorn_paint(dd, dmax):
    if dd < 0: return None
    if dd < 0.8: return rgba('#ff4a70')
    if dd < 1.4: return rgba('#6a1030')
    return rgba('#12060e')
sdf_sprite('bullets/psthorn-dark.png', 18, 10, poly([(8.4, 0), (-3.0, -2.0), (-7.0, -4.2), (-5.4, 0), (-7.0, 4.2), (-3.0, 2.0)]), psthorn_paint)
# 금 방울: 둥근 금 구슬에 꽃 모양 홈
def psgold_paint(u, v):
    r = math.hypot(u, v); a = math.atan2(v, u)
    if r > 4.4: return None
    if r > 3.6: return rgba('#8a5a10')
    if abs(r - 1.6 - 0.7 * abs(math.cos(2.5 * a))) < 0.45: return rgba('#b07818')
    return lerp(rgba('#ffffff'), rgba('#ffcf4a'), min(1.0, math.hypot(u + 1.2, v + 1.4) / 3.8))
uv_sprite('bullets/psgold-gold.png', 11, 11, psgold_paint)
# 감로 방울: 금빛 물방울, 속은 분홍 (오른쪽이 앞)
sdf_sprite('bullets/psdew-gold.png', 13, 8, teardrop(2.8, 6.4, 2.2), energy(['#a8741a', '#ffd878', '#fff0f6'], 0.75))
# 로키의 얼음 뱀: 머리는 PixelLab 그림(assets/bosses/loki-serpent.png, 아래를 본다)을 오른쪽을 보게 돌려 줄인다. 마디는 비늘 원
def serpent():
    im = Image.open(os.path.join(ROOT, 'bosses/loki-serpent.png')).convert('RGBA').rotate(90, expand=True)
    im = im.resize((im.width // 2, im.height // 2), Image.LANCZOS)
    im.save(os.path.join(ROOT, 'bullets/serphead-cyan.png'))
serpent()
def serp_paint(u, v):
    r = math.hypot(u * 0.92, v)
    if r > 5.4: return None
    if r > 4.5: return rgba('#1a4a90')
    if abs(u + 1.5 - abs(v) * 0.5) < 0.55 and r < 4.2: return rgba('#5ab8f0')
    return lerp(rgba('#ffffff'), rgba('#7ad8ff'), min(1.0, max(0.0, (math.hypot(u, v + 1.6)) / 5.0)))
uv_sprite('bullets/serp-cyan.png', 13, 12, serp_paint)

# ── 불가사리 (쇠를 먹는 마수): 흑철 조각(검은 쇠에 진홍 테), 달궈진 쇳물 조각, 이빨 자국이 난 엽전
def iron_paint(rim, glow, core):
    r0, r1, c0 = rgba(rim), rgba(glow), rgba(core)
    def f(dd, dmax):
        if dd < 0: return None
        if dd < 0.8: return r0
        if dd < 1.5: return r1
        return c0
    return f
iron_sdf = poly([(9.4, 0.4), (3.0, -3.6), (-4.6, -3.0), (-8.6, -0.6), (-5.4, 1.0), (-6.6, 3.2), (2.2, 3.0)])
sdf_sprite('bullets/iron-red.png', 20, 10, iron_sdf, iron_paint('#ff5a46', '#a01624', '#1c0c14'), cx=10, cy=5)
sdf_sprite('bullets/iron-orange.png', 20, 10, iron_sdf, energy(['#a02a10', '#ff9a3a', '#fff2c8'], 0.9), cx=10, cy=5)
def bcoin_paint(u, v):
    r = math.hypot(u, v)
    if r > 5.2: return None
    for bu, bv in ((4.6, -3.4), (5.4, -0.4), (2.0, -5.2)):          # 이빨 자국 셋
        if math.hypot(u - bu, v - bv) < 2.1: return None
    if abs(u) < 1.3 and abs(v) < 1.3: return rgba('#5a2a08')
    if r > 4.3: return rgba('#8a5210')
    if r > 3.6: return rgba('#ffe9a0')
    return lerp(rgba('#ffd24a'), rgba('#d8902a'), min(1.0, max(0.0, (u + v) / 8 + 0.45)))
uv_sprite('bullets/bcoin-gold.png', 12, 12, bcoin_paint)

# ── 크림힐트 (용살자): 톱날 조각(은빛 날에 진홍 테), 도톰한 장미 꽃잎, 장미 송이
kspike_sdf = poly([(9.2, 0), (2.4, -2.6), (1.4, -4.6), (-2.0, -2.4), (-3.4, -4.2), (-7.4, -1.6), (-5.6, 1.6), (2.4, 2.0)])
def kspike_paint(dd, dmax):
    if dd < 0: return None
    if dd < 0.8: return rgba('#ff3a5c')
    if dd < 1.4: return rgba('#8a1230')
    return rgba('#f4e6ee')
sdf_sprite('bullets/kspike-red.png', 20, 11, kspike_sdf, kspike_paint, cx=10, cy=5.5)
def kpetal_sdf(u, v): return max(ellipse(5.0, 3.6)(u, v), -(math.hypot(u + 6.4, v) - 2.4))
def kpetal_paint(u, v):   # 앞쪽 테가 밝고 가운데 골이 진 도톰한 장미 꽃잎
    d = kpetal_sdf(u, v)
    if d > 0: return None
    if d > -0.9: return rgba('#ffd6dc') if u > 0.5 else rgba('#ff6a80')
    if abs(v) < 0.5 and u < 2.6: return rgba('#6a0f26')
    return lerp(rgba('#b41a38'), rgba('#ff5a74'), min(1.0, max(0.0, (u + 5) / 9)))
uv_sprite('bullets/kpetal-red.png', 13, 10, kpetal_paint)
def krose_paint(u, v):
    r = math.hypot(u, v); a = math.atan2(v, u); ed = 6.6 * (0.9 + 0.1 * math.cos(a * 5))
    if r > ed: return None
    if r > ed - 0.9: return rgba('#ffc2cc')
    if ((a / math.tau) * 2 + r / 3.6) % 1.0 < 0.3: return rgba('#5a0c20')
    return lerp(rgba('#ff8a98'), rgba('#c8203e'), min(1.0, r / 6.0))
uv_sprite('bullets/krose-red.png', 15, 15, krose_paint)
