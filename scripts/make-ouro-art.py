#!/usr/bin/env python3
"""우로보로스 버스트 '한입'의 도트 그림을 만든다 (2배 밀도: 그림 2픽셀 = 게임 좌표 1).
    python3 scripts/make-ouro-art.py [미리보기 폴더]   → assets/characters/ouroboros-maw-*.png
- ouroboros-maw-scale.png  고리 몸의 비늘 띠. 위 칸은 검은 비늘, 아래 칸은 금빛으로 달아오른 비늘 (24×24 둘, 가로로 이어진다)
- ouroboros-maw-head.png   고리 머리(위에서 본 모습, 오른쪽을 본다). 위 칸 검은 머리, 아래 칸 금빛 머리
- ouroboros-maw-ring.png   한입 끝에 번쩍이는 '제 꼬리를 문 금빛 고리' (큰 그림)
- ouroboros-maw-upper.png, -lower.png  화면을 삼키는 용의 턱 (위·아래, 540 폭)
그림은 전부 이 스크립트가 식으로 그린다(색 단계가 뚝뚝 끊어지는 도트 음영, 알파는 0 또는 255).
게임은 game/content/ouroboros_p.gd 가 preload 로 불러 쓴다. 고친 뒤에는 godot --headless --path . --import."""
import os, sys
import numpy as np
from PIL import Image

ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', 'assets', 'characters')

def hx(s):
    return np.array([int(s[i:i + 2], 16) for i in (0, 2, 4)], np.float32)

# 검은 비늘: 윤곽 → 골 → 바탕 → 밝은 면 → 윤기 / 금 테
INK = [hx('07050b'), hx('120d19'), hx('1d1630'), hx('31264c'), hx('564678')]
RIM = [hx('7a4a10'), hx('d09a2c'), hx('ffd45a')]
# 금빛으로 달아오른 비늘
GOLD = [hx('6a3806'), hx('b87414'), hx('f0ae2c'), hx('ffd95e'), hx('fff6cc')]
GRIM = [hx('ffd45a'), hx('fff2c0'), hx('ffffff')]
STUD = hx('ffd45a')
EYE = [hx('7a1408'), hx('ff5a3a'), hx('ffd0a0')]
IVORY = [hx('241018'), hx('6e4a44'), hx('a98a66'), hx('dcc79c'), hx('f6ebcc'), hx('ffffff')]
GUM = [hx('1c0610'), hx('3a0c1c'), hx('5e1628'), hx('8a2a38')]

def frac(x):
    return x - np.floor(x)

def scale_level(U, V, sw, sh):
    """비늘 무늬의 밝기 단계 0(골)~3(윤기). U 는 몸을 따라(머리 쪽이 +), V 는 몸을 가로질러.
    마름모 비늘이 어긋나게 덮인다: 꼬리 쪽 두 변이 골(어두운 선), 머리 쪽 모서리가 윤기."""
    fa = frac(U / sw + V / sh)
    fb = frac(U / sw - V / sh)
    lo = np.minimum(fa, fb)
    lv = np.where(lo < 0.17, 0, np.where(lo < 0.42, 1, np.where(lo < 0.68, 2, 3)))
    return lv.astype(np.int32)

def body_rgb(U, Vp, hw, gold, sw=12.0, sh=8.0, stud=12.0):
    """뱀 몸의 색. Vp 는 가운데(등줄기)에서의 거리(픽셀, 부호 있음), hw 는 몸 반폭. 반환: rgb, 불투명 여부"""
    ramp = GOLD if gold else INK
    rim = GRIM if gold else RIM
    lv = scale_level(U, Vp, sw, sh)
    av = np.abs(Vp)
    edge = hw - av                                           # 가장자리에서 안쪽으로의 거리
    # 원통 음영: 가장자리는 한 단계 어둡게, 등줄기는 한 단계 밝게
    lv = lv + np.where(edge < hw * 0.32, -1, 0) + np.where(av < hw * 0.22, 1, 0)
    lv = np.clip(lv, 0, 3)
    rgb = np.zeros(U.shape + (3,), np.float32)
    for i in range(4):
        rgb[lv == i] = ramp[i + 1]
    # 등줄기의 금 징
    su = frac(U / stud)
    studm = (av < 1.0) & (su > 0.4) & (su < 0.6)
    rgb[studm] = GRIM[2] if gold else STUD
    # 금 테와 윤곽
    r1 = max(1.0, hw * 0.09)
    rgb[edge < r1 + max(2.0, hw * 0.17)] = rim[1]
    rgb[(edge < r1 + max(2.0, hw * 0.17)) & (frac(U / (sw * 0.5)) < 0.3)] = rim[0]
    rgb[edge < r1 + max(1.0, hw * 0.08)] = rim[2] if gold else rim[0]
    rgb[edge < r1] = ramp[0]
    return rgb, edge >= 0.0

def save(arr, name):
    im = Image.fromarray(np.clip(arr, 0, 255).astype(np.uint8), 'RGBA')
    im.save(os.path.join(ROOT, name))
    return im

def rgba(rgb, mask):
    out = np.zeros(rgb.shape[:2] + (4,), np.float32)
    out[..., :3] = rgb
    out[..., 3] = np.where(mask, 255, 0)
    return out

# ── 비늘 띠 (24×24, 위 검정·아래 금)
def make_scale():
    T = 24
    ys, xs = np.mgrid[0:T, 0:T].astype(np.float32)
    tiles = []
    for gold in (False, True):
        rgb, m = body_rgb(xs + 0.5, ys + 0.5 - T / 2.0, T / 2.0, gold)
        tiles.append(rgba(rgb, m))
    return save(np.concatenate(tiles, 0), 'ouroboros-maw-scale.png')

# ── 머리 (위에서 본 모습, 오른쪽을 본다). k = 몸 반폭(픽셀). 그림 크기 (5.6k × 4.6k)
def head_art(k, gold):
    W, H = int(round(k * 5.8)), int(round(k * 4.8))
    cx, cy = k * 2.5, H / 2.0
    ys, xs = np.mgrid[0:H, 0:W].astype(np.float32)
    X = (xs + 0.5 - cx) / k           # 앞(+)·뒤(-), 몸 반폭 단위
    Y = (ys + 0.5 - cy) / k
    AY = np.abs(Y)
    ramp = GOLD if gold else INK
    out = np.zeros((H, W, 4), np.float32)
    px = 1.0 / k                       # 한 픽셀
    # 머리 윤곽: 목(-1.3) → 볼(0.2 에서 가장 넓다) → 주둥이 → 둥근 코끝(3.1)
    def half(x):
        return np.interp(x, [-1.4, -0.9, -0.2, 0.5, 1.3, 2.1, 2.7, 3.0, 3.15], [0.95, 1.0, 1.32, 1.4, 1.02, 0.78, 0.66, 0.42, 0.0])
    hw = half(X)
    inside = (X > -1.4) & (X < 3.15) & (AY < hw)
    edge = (hw - AY) * k               # 가장자리까지 픽셀
    # 비늘 바탕
    lv = scale_level(X * k, Y * k, k, k * 0.667)
    lv = lv + np.where(edge < k * 0.3, -1, 0)
    lv = np.clip(lv, 0, 3)
    # 주둥이 등판: 매끈한 큰 판 (가운데 밝게)
    snout = (X > 1.25) & inside
    lv = np.where(snout, np.where(AY < hw * 0.35, 2, 1), lv)
    lv = np.where(snout & (frac(X * 1.6) < 0.16), 0, lv)                       # 주둥이 판의 이음매
    # 이마 판
    brow = (X > 0.1) & (X <= 1.25) & (AY < 0.42)
    lv = np.where(brow, 2, lv)
    lv = np.where(brow & (AY < 0.16), 3, lv)
    rgb = np.zeros((H, W, 3), np.float32)
    for i in range(4):
        rgb[lv == i] = ramp[i + 1]
    # 눈두덩(눈 위 능선): 밝은 선
    ridge = np.abs(AY - (0.86 - 0.26 * (X - 0.3))) < 1.2 * px
    rgb[ridge & (X > 0.25) & (X < 1.35) & inside] = ramp[4]
    # 눈: 뒤로 치켜 올라간 붉은 눈
    ex, ey = (X - 0.82), (AY - 0.62 + 0.18 * (X - 0.82))
    eye = (ex / 0.36) ** 2 + (ey / 0.17) ** 2
    rgb[(eye < 1.9) & inside] = ramp[0]
    if gold:
        rgb[(eye < 1.0) & inside] = GRIM[2]
    else:
        rgb[(eye < 1.0) & inside] = EYE[1]
        rgb[(eye < 0.28) & inside] = EYE[2]
        rgb[(eye < 1.0) & (ex > 0.16) & inside] = EYE[0]
    # 콧구멍
    rgb[(np.abs(X - 2.78) < 0.13) & (np.abs(AY - 0.28) < 0.1) & inside] = ramp[0]
    # 등줄기 금 징 (이마까지 이어진다)
    su = frac(X * k / 12.0)
    rgb[(AY < 1.0 * px) & (su > 0.4) & (su < 0.6) & (X < 0.1) & inside] = GRIM[2] if gold else STUD
    # 윤곽과 금 테
    rim = GRIM if gold else RIM
    rgb[(edge < 2.6) & inside & (X < 2.9)] = rim[1]
    rgb[(edge < 2.6) & inside & (X < 2.9) & (frac(X * k / 3.0) < 0.3)] = rim[0]
    rgb[(edge < 1.2) & inside] = ramp[0]
    out[..., :3] = rgb
    out[..., 3] = np.where(inside, 255, 0)
    # 뿔: 볼 뒤에서 뒤·바깥으로 휘어 뻗는다 (금). 큰 뿔 한 쌍 + 작은 가시 한 쌍
    hr = [hx('5a3208'), hx('b07818'), hx('f0b436'), hx('ffe08a')] if not gold else [hx('b87414'), hx('ffd95e'), hx('fff6cc'), hx('ffffff')]
    def horn(x0, y0, x1, y1, bend, w0):
        n = 60
        for i in range(n + 1):
            s = i / n
            bx = x0 + (x1 - x0) * s
            by = y0 + (y1 - y0) * s + bend * np.sin(s * np.pi)
            r = w0 * (1.0 - s) ** 0.8 + 0.4 * px
            for sgn in (1.0, -1.0):
                d = np.hypot(X - bx, Y - sgn * by)
                o = d < r + 1.0 * px
                out[o & (out[..., 3] == 0)] = np.append(INK[0] if not gold else GOLD[0], 255)
        for i in range(n + 1):
            s = i / n
            bx = x0 + (x1 - x0) * s
            by = y0 + (y1 - y0) * s + bend * np.sin(s * np.pi)
            r = w0 * (1.0 - s) ** 0.8 + 0.4 * px
            for sgn in (1.0, -1.0):
                d = np.hypot(X - bx, Y - sgn * by)
                o = d < r
                side = (Y * sgn - by)                       # 바깥쪽(+)이 그늘
                col = np.where(side[..., None] > r * 0.25, hr[1], np.where(side[..., None] > -r * 0.35, hr[2], hr[3]))
                band = (frac(s * 4.0) < 0.14) & (s > 0.1)    # 뿔 마디
                c2 = np.where(band, hr[0] if s < 0.8 else hr[1], col)
                out[o, :3] = c2[o]
                out[o, 3] = 255
    # 그리는 순서: 뿔을 먼저 바탕에 깔지 않고 머리 위에 얹는다 (뿌리는 머리 위)
    horn(0.05, 0.98, -2.4, 1.9, 0.26, 0.3)
    horn(0.7, 1.1, -0.5, 1.85, 0.14, 0.17)
    return out

def make_head():
    a = head_art(12.0, False)
    b = head_art(12.0, True)
    return save(np.concatenate([a, b], 0), 'ouroboros-maw-head.png')

# ── 제 꼬리를 문 금빛 고리 (한입의 마지막). 반지름 R(그림 픽셀), 몸 반폭 hw. 머리는 맨 위에서 오른쪽을 본다
def make_ring():
    R, hw0 = 116.0, 15.0
    S = 336
    c = S / 2.0
    ys, xs = np.mgrid[0:S, 0:S].astype(np.float32)
    dx, dy = xs + 0.5 - c, ys + 0.5 - c
    rad = np.hypot(dx, dy)
    th = np.arctan2(dy, dx)                                   # 화면 각도 (y 아래)
    # 머리는 -90도(맨 위). 몸은 머리 뒤(왼쪽, 반시계)로 한 바퀴 돌아 꼬리 끝이 머리 앞(오른쪽)에 온다
    back = (-np.pi / 2.0 - th) % (2 * np.pi)                  # 머리에서 뒤로 돈 각도 0~2π
    arc = back * R                                            # 머리에서부터의 몸 길이
    total = 2 * np.pi * R
    tail = total - arc                                        # 꼬리 끝에서의 거리
    hw = hw0 * np.clip(0.1 + 0.9 * (tail / 250.0) ** 0.75, 0.0, 1.0)
    hw = np.where(tail < 10.0, 0.0, hw)                       # 꼬리 끝은 머리(입) 속에 있다
    Vp = rad - R                                              # +: 바깥
    U = -arc                                                  # 머리 쪽이 +
    out = np.zeros((S, S, 4), np.float32)
    av = np.abs(Vp)
    rgb = np.zeros((S, S, 3), np.float32)
    lv = scale_level(U, Vp, 16.0, 10.0)
    edge = hw - av
    # 빛은 바깥 위에서: 안쪽(배)은 한 단계 어둡고 등줄기는 밝다
    lv = lv + np.where(Vp < -hw * 0.45, -1, 0) + np.where((Vp > -hw * 0.1) & (Vp < hw * 0.5), 1, 0)
    lv = np.clip(lv, 0, 3)
    for i in range(4):
        rgb[lv == i] = GOLD[i + 1]
    su = frac(U / 16.0)
    rgb[(av < 1.5) & (su > 0.4) & (su < 0.6) & (hw > 8)] = GRIM[2]
    rgb[edge < 4.2] = GRIM[1]
    rgb[(edge < 4.2) & (frac(U / 4.0) < 0.3)] = GRIM[0]
    rgb[(edge < 4.2) & (Vp < 0)] = GOLD[2]
    rgb[edge < 2.4] = GRIM[2]
    rgb[(edge < 2.4) & (Vp < 0)] = GOLD[3]
    rgb[edge < 1.3] = GOLD[0]
    m = (edge >= 0.0) & (hw > 0.5)
    out[..., :3] = rgb
    out[..., 3] = np.where(m, 255, 0)
    # 머리: 맨 위, 오른쪽을 본다 (몸보다 조금 크게. 입가가 꼬리 끝을 덮는다)
    hk = hw0 * 1.3
    h = head_art(hk, True)
    hh, hw_ = h.shape[:2]
    ox = int(round(c - hk * 2.5 - 6))
    oy = int(round(c - R - hh / 2.0))
    sub = out[oy:oy + hh, ox:ox + hw_]
    a = h[..., 3:4] / 255.0
    sub[...] = h * a + sub * (1 - a)
    return save(out, 'ouroboros-maw-ring.png')

# ── 턱
def jaw_art(teeth, gum_y, sag, seed):
    """위턱 그림(아래로 송곳니가 난다). teeth: (가운데 x, 폭, 길이, 기울기). gum_y: 잇몸 선 높이, sag: 양옆이 처지는 양"""
    W, H = 540, 600
    ys, xs = np.mgrid[0:H, 0:W].astype(np.float32)
    X, Y = xs + 0.5, ys + 0.5
    t = (X - W / 2.0) / (W / 2.0)
    gy = gum_y + sag * t * t
    out = np.zeros((H, W, 4), np.float32)
    # 턱의 살(검은 비늘): 잇몸 선 위쪽 전부
    d = gy - Y                                                # 잇몸 선에서 위로의 거리
    mass = d >= 0
    # 비늘은 입술 쪽으로 덮인다. 입술에서 멀수록 크고, 어둠에 묻힌다
    lv = scale_level(-d * (1.0 + d / 900.0), X - W / 2.0, 44.0, 30.0)
    far = d + 26.0 * np.sin(X / 61.0 + seed) * (d / 300.0)
    lv = np.where(far > 300, 0, np.where(far > 215, np.minimum(lv, 1), np.where(far > 120, np.minimum(lv, 2), lv)))
    lv = np.where((far > 215) & (lv == 1) & (scale_level(-d * (1.0 + d / 900.0), X - W / 2.0, 44.0, 30.0) < 3), 0, lv)
    rgb = np.zeros((H, W, 3), np.float32)
    dark = [INK[0], INK[1], INK[2], INK[3]]
    for i in range(4):
        rgb[lv == i] = dark[i]
    # 입 속의 금빛을 받는 입술 가까운 비늘: 윤기가 금빛으로 물든다
    rgb[(lv == 3) & (d < 70)] = hx('8a6a3a')
    rgb[(lv == 3) & (d < 44)] = hx('c8962c')
    # 입술 능선: 굵은 어두운 띠 + 안쪽(입 속의 금빛)에서 받는 금 테
    rgb[(d < 32)] = INK[1]
    rgb[(d < 32) & (frac((X + 6) / 15.0) < 0.2)] = INK[0]
    rgb[(d >= 27) & (d < 32)] = hx('d09a2c')
    rgb[(d >= 27) & (d < 29)] = hx('ffd45a')
    rgb[(d >= 27) & (d < 32) & (frac((X + 6) / 15.0) < 0.2)] = hx('7a4a10')
    # 잇몸
    rgb[d < 20] = GUM[1]
    rgb[(d < 20) & (d >= 14)] = GUM[2]
    rgb[(d < 20) & (d >= 17)] = GUM[3]
    rgb[d < 5] = GUM[0]
    out[..., :3] = rgb
    out[..., 3] = np.where(mass, 255, 0)
    # 송곳니
    for (tx, tw, tl, lean) in teeth:
        tt = (tx - W / 2.0) / (W / 2.0)
        root = gum_y + sag * tt * tt - 4.0
        s = (Y - root) / tl                                   # 0 뿌리 ~ 1 끝
        cxl = tx + lean * tl * s * s                          # 휘는 중심선
        hwid = (tw / 2.0) * np.clip(1.0 - np.clip(s, 0, 1) ** 1.7, 0.0, 1.0) * np.where(s < 0.0, 0.0, 1.0)
        hwid = np.where(s < 0.1, hwid * (0.86 + 1.4 * np.clip(s, 0, 0.1)), hwid)   # 뿌리는 잇몸에 살짝 묻힌다
        q = (X - cxl) / np.maximum(hwid, 0.01)
        tooth = (s >= 0.0) & (s <= 1.0) & (np.abs(X - cxl) < hwid)
        # 잇몸이 뿌리를 감싼다
        cup = (Y - root < 16.0 - 10.0 * np.abs(q)) & (Y >= root - 2.0) & (np.abs(X - cxl) < tw / 2.0 + 5.0)
        out[cup, :3] = GUM[2]
        out[cup & (Y - root > 11.0 - 10.0 * np.abs(q)), :3] = GUM[0]
        out[cup, 3] = 255
        # 빛은 화면 가운데(입 속)에서 온다: 가운데를 향한 면이 밝다
        ql = q * (1.0 if tx < W / 2.0 else -1.0)             # +: 가운데 쪽
        col = np.zeros((H, W, 3), np.float32)
        col[...] = IVORY[3]
        col[ql < -0.45] = IVORY[2]
        col[ql < -0.78] = IVORY[1]
        col[ql > 0.05] = IVORY[4]
        col[(ql > 0.38) & (ql < 0.62)] = IVORY[5]
        col[ql > 0.86] = IVORY[3]
        # 뿌리 쪽은 그늘, 끝은 금빛을 받는다
        col[(s < 0.16) & (ql < 0.3)] = IVORY[2]
        col[s < 0.07] = IVORY[1]
        tip = (s > 0.78) & (ql > -0.45)
        col[tip & (col.sum(-1) < IVORY[5].sum())] = hx('ffe9a0')
        # 세로 결 한 줄
        col[(np.abs(ql + 0.18) < 0.06) & (s > 0.2) & (s < 0.7)] = IVORY[3]
        out[tooth, :3] = col[tooth]
        out[tooth, 3] = 255
        ol = tooth & ((hwid - np.abs(X - cxl) < 2.2) | (s > 0.985))
        out[ol, :3] = IVORY[0]
    return out

UPPER = [(-6, 50, 96, 0.0), (44, 46, 108, 0.05), (108, 68, 178, 0.08), (153, 26, 58, 0.0), (193, 42, 98, 0.03), (244, 46, 112, 0.0),
         (296, 46, 112, 0.0), (347, 42, 98, -0.03), (387, 26, 58, 0.0), (432, 68, 178, -0.08), (496, 46, 108, -0.05), (546, 50, 96, 0.0)]
LOWER = [(18, 42, 86, 0.0), (76, 58, 152, 0.06), (131, 24, 60, 0.0), (172, 28, 68, 0.0), (219, 40, 102, 0.02), (270, 36, 90, 0.0),
         (321, 40, 102, -0.02), (368, 28, 68, 0.0), (409, 24, 60, 0.0), (464, 58, 152, -0.06), (522, 42, 86, 0.0)]

def make_jaws():
    up = jaw_art(UPPER, 428.0, 20.0, 1)
    lo = jaw_art(LOWER, 440.0, -16.0, 2)[::-1]                # 아래턱: 위아래를 뒤집는다 (가운데가 처진다)
    return save(up, 'ouroboros-maw-upper.png'), save(lo, 'ouroboros-maw-lower.png')

if __name__ == '__main__':
    sc = make_scale()
    hd = make_head()
    rg = make_ring()
    up, lo = make_jaws()
    if len(sys.argv) > 1:
        pv = sys.argv[1]
        os.makedirs(pv, exist_ok=True)
        def on_bg(im, z, bg=(40, 44, 60)):
            b = Image.new('RGBA', im.size, bg + (255,))
            b.alpha_composite(im)
            return b.resize((im.width * z, im.height * z), Image.NEAREST)
        # 비늘 띠를 가로로 이어 붙여 본다
        strip = Image.new('RGBA', (24 * 6, 48))
        for i in range(6): strip.paste(sc, (24 * i, 0))
        on_bg(strip, 8).save(os.path.join(pv, 'scale.png'))
        on_bg(hd, 8).save(os.path.join(pv, 'head.png'))
        on_bg(rg, 3, (8, 6, 12)).save(os.path.join(pv, 'ring.png'))
        # 닫힌 턱 (게임 화면 540×960): 위턱 위 끝 -60, 아래턱 위 끝 420
        scr = Image.new('RGBA', (540, 960), (0, 0, 0, 255))
        scr.alpha_composite(lo, (0, 368))
        scr.alpha_composite(up, (0, -60))
        scr.save(os.path.join(pv, 'jaws-closed.png'))
        half = Image.new('RGBA', (540, 960), (60, 70, 110, 255))
        half.alpha_composite(lo, (0, 368 + 190))
        half.alpha_composite(up, (0, -60 - 190))
        half.save(os.path.join(pv, 'jaws-half.png'))
