#!/usr/bin/env python3
"""이펙트·탄 그림에서 '빛 번짐(블룸)' 그림을 만든다. 게임은 이 그림을 더하기 합성으로 본체 아래에 깔아 VFX 느낌을 낸다.
    python3 scripts/make-glow.py            → assets/fx/glow/<이름>.png, assets/bullets/glow/<모양-색>.png
- 이펙트: 시트의 프레임마다 사방으로 PAD 픽셀 넓힌 칸에 흐리게 한 그림을 넣고, 칸을 가로 한 줄로 늘어놓는다.
  (게임은 원래 프레임 순서대로 칸 너비를 더해 가며 찾는다: assets.gd 의 glow 읽기)
- 탄: 그림 하나를 사방으로 PAD 넓혀 흐리게 한다.
색은 미리 알파를 곱한 RGB(빛의 양)로 저장하고 알파는 255 다. 더하기 합성에서 검은 곳은 아무것도 더하지 않는다."""
import glob, json, os
import numpy as np
from PIL import Image, ImageFilter

ROOT = os.path.join(os.path.dirname(__file__), '..', 'assets')
PAD = 8
RADIUS = 2.2     # 흐림 정도(게임 픽셀)
GAIN = 1.5       # 밝기

def bloom(im: Image.Image) -> Image.Image:
    a = np.asarray(im.convert('RGBA')).astype(np.float32) / 255.0
    pm = a[..., :3] * a[..., 3:4]                      # 미리 알파를 곱한 색 = 빛의 양
    h, w = pm.shape[:2]
    big = np.zeros((h + 2 * PAD, w + 2 * PAD, 3), np.float32)
    big[PAD:PAD + h, PAD:PAD + w] = pm
    out = np.zeros_like(big)
    for ch in range(3):
        L = Image.fromarray((big[..., ch] * 255).astype(np.uint8), 'L')
        # 넓고 옅은 번짐 + 좁고 진한 번짐
        wide = np.asarray(L.filter(ImageFilter.GaussianBlur(RADIUS * 1.8))).astype(np.float32) / 255
        tight = np.asarray(L.filter(ImageFilter.GaussianBlur(RADIUS * 0.7))).astype(np.float32) / 255
        out[..., ch] = wide * 0.65 + tight * 0.45
    out = np.clip(out * GAIN, 0, 1)
    rgba = np.concatenate([out, np.ones(out.shape[:2] + (1,), np.float32)], -1)
    return Image.fromarray((rgba * 255).astype(np.uint8), 'RGBA')

TEX_MAX = 8192  # game/core/cfg.gd 의 TEX_MAX 와 같게

def fx():
    for js in sorted(glob.glob(os.path.join(ROOT, 'fx', '*.json'))):
        name = os.path.basename(js)[:-5]
        if name.startswith(('strip-', 'silvap-tree', 'silvap-crown')): continue      # 띠 그림의 번짐은 strip-halo 로 따로 그린다. 세계수는 뒤에 깔리는 그림이라 빛나지 않는다
        j = json.load(open(js)); den = int(j['meta']['pixelfx'].get('density', 1))   # 2배 밀도 그림은 화면 크기로 줄여 흐린다
        sheet = Image.open(os.path.join(ROOT, 'fx', name + '.png')).convert('RGBA')
        cells = []
        for f in j['frames']:
            r = f['frame']
            cel = sheet.crop((r['x'], r['y'], r['x'] + r['w'], r['y'] + r['h']))
            if den > 1: cel = cel.resize((r['w'] // den, r['h'] // den), Image.BOX)
            cells.append(bloom(cel))
        # 가로가 TEX_MAX 를 넘으면 다음 줄로 접는다 (게임의 assets.gd 가 같은 규칙으로 칸을 찾는다)
        rh = max(c.height for c in cells)
        pos = []; x = y = 0; W = 0
        for c in cells:
            if x + c.width > TEX_MAX: x = 0; y += rh
            pos.append((x, y)); x += c.width; W = max(W, x)
        out = Image.new('RGBA', (W, y + rh), (0, 0, 0, 255))
        for c, q in zip(cells, pos):
            out.paste(c, q)
        out.save(os.path.join(ROOT, 'fx', 'glow', name + '.png'))

def bullets():
    for p in sorted(glob.glob(os.path.join(ROOT, 'bullets', '*.png'))):
        bloom(Image.open(p)).save(os.path.join(ROOT, 'bullets', 'glow', os.path.basename(p)))

if __name__ == '__main__':
    fx(); bullets()
    print('블룸 그림을 만들었다 (PAD %d)' % PAD)
