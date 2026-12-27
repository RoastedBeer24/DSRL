#!/usr/bin/env python3
"""시험장 허수아비 시트 (assets/bosses/dummy-sheet.png/.json)를 만든다. 2배 밀도, 네 칸(살짝 흔들림).
짚으로 엮은 몸에 삼베 자루 머리, 가슴에 과녁을 단 연습용 허수아비."""
import json, math, random
from PIL import Image

W, H, N = 96, 108, 4
OUT = (34, 22, 26)
STRAW = [(92, 58, 34), (138, 92, 44), (184, 132, 62), (222, 176, 88), (246, 214, 132)]
SACK = [(110, 82, 62), (152, 118, 86), (190, 156, 116), (218, 190, 148), (238, 218, 182)]
WOOD = [(62, 38, 30), (94, 60, 42), (128, 86, 56), (160, 114, 74)]
ROPE = [(84, 44, 40), (132, 62, 52), (178, 88, 68)]
RED, WHITE = (204, 62, 62), (240, 230, 214)

random.seed(7)
img = {}


def put(x, y, c):
    if 0 <= x < W and 0 <= y < H: img[(x, y)] = c


def ball(cx, cy, rx, ry, pal, grain=0.0):
    """왼쪽 위에서 빛을 받는 덩어리. grain 은 결(세로 줄)의 세기"""
    seeds = {x: random.uniform(-1, 1) for x in range(W)}
    for y in range(int(cy - ry), int(cy + ry) + 1):
        for x in range(int(cx - rx), int(cx + rx) + 1):
            u, v = (x - cx) / rx, (y - cy) / ry
            if u * u + v * v > 1: continue
            l = 0.62 - u * 0.42 - v * 0.38 - (u * u + v * v) * 0.22 + seeds[x] * grain
            put(x, y, pal[max(0, min(len(pal) - 1, int(l * len(pal))))])


def bar(x0, y0, x1, y1, pal, side=True):
    n = (y1 - y0) if side else (x1 - x0)
    for y in range(y0, y1):
        for x in range(x0, x1):
            k = (x - x0) / (x1 - x0) if side else (y - y0) / (y1 - y0)
            l = 0.9 - k * 0.8 + (0.12 if ((y if side else x) * 7 + (x if side else y) * 3) % 11 == 0 else 0)
            put(x, y, pal[max(0, min(len(pal) - 1, int(l * len(pal))))])


def straws(cx, cy, n, a0, a1, l0, l1):
    """묶인 자리에서 뻗는 짚 가닥"""
    for i in range(n):
        a = math.radians(a0 + (a1 - a0) * (i + random.random() * 0.6) / n)
        ln = random.uniform(l0, l1)
        c = random.choice(STRAW[1:])
        for s in range(int(ln)):
            put(int(cx + math.cos(a) * s), int(cy + math.sin(a) * s + s * s * 0.004), c if s < ln - 2 else STRAW[4])


# 기둥과 가로대
bar(44, 20, 52, 104, WOOD)
bar(10, 43, 86, 50, WOOD, side=False)
# 팔: 가로대를 감은 짚, 끝은 풀려 있다
for sx in (-1, 1):
    cx = 48 + sx * 24
    straws(48 + sx * 33, 46, 20, *((-32, 40) if sx > 0 else (140, 212)), 8, 14)
    ball(cx, 46, 13, 7, STRAW, 0.16)
    for x in range(48 + sx * 32 - 1, 48 + sx * 32 + 2):
        for y in range(40, 53): put(x, y, ROPE[2 - (y - 40) // 5] if (x + y) % 3 else ROPE[0])
# 몸통과 치마처럼 퍼진 짚
straws(48, 74, 46, 52, 128, 16, 24)
ball(48, 60, 17, 20, STRAW, 0.2)
for y in range(74, 79):
    for x in range(34, 63):
        if abs(x - 48) < 14 - abs(y - 76): put(x, y, ROPE[2 - (y - 74) // 2] if (x + y) % 4 else ROPE[0])
# 가슴 과녁
for y in range(48, 72):
    for x in range(36, 61):
        d = math.hypot(x - 48, y - 59)
        if d < 10.6:
            c = RED if d < 2.6 or 5.4 < d < 8.2 else WHITE
            k = 1.0 - max(0, (x - 48) + (y - 59)) * 0.014
            put(x, y, tuple(int(v * k) for v in c))
# 머리: 삼베 자루, 목은 끈으로 묶었다
straws(48, 13, 12, 205, 335, 5, 10)
ball(48, 24, 14, 14, SACK, 0.05)
for y in range(36, 41):
    for x in range(40, 57): put(x, y, ROPE[2 - (y - 36) // 2] if (x + y) % 3 else ROPE[0])
# 얼굴: 꿰맨 눈(가위표와 단추)과 실밥 입
for i in range(-2, 3):
    for w in (0, 1):
        put(42 + i + w, 23 + i, OUT); put(42 + i + w, 23 - i, OUT)
for y in range(-3, 4):
    for x in range(-3, 4):
        if x * x + y * y <= 9: put(54 + x, 23 + y, ROPE[1] if x * x + y * y > 4 else ROPE[2])
put(53, 23, OUT); put(55, 23, OUT)
for x in range(42, 55):
    put(x, 31, OUT)
    if x % 3 == 0: put(x, 30, OUT); put(x, 32, OUT)
# 기운 자국
for x in range(50, 57):
    for y in range(13, 18): put(x, y, (126, 146, 138) if (x + y) % 5 else (96, 116, 112))

# 바깥 테두리
edge = {}
for (x, y) in img:
    for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
        q = (x + dx, y + dy)
        if q not in img: edge[q] = OUT
img.update(edge)

sheet = Image.new("RGBA", (W * N, H))
for f, k in enumerate((0.0, 1.6, 0.0, -1.6)):   # 위쪽으로 갈수록 더 흔들린다
    for (x, y), c in img.items():
        q = x + int(round(k * (1.0 - y / H)))
        if 0 <= q < W and 0 <= y < H: sheet.putpixel((f * W + q, y), c + (255,))
sheet.save("assets/bosses/dummy-sheet.png")
json.dump({"frame": [W, H], "density": 2, "animations": {"idle": {"frames": [0, 1, 2, 3], "fps": 4}, "attack": {"frames": [0], "fps": 4}}, "cols": N}, open("assets/bosses/dummy-sheet.json", "w"))
