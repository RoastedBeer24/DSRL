#!/usr/bin/env python3
"""구운 이펙트 시트에서 프레임마다 빈 여백을 잘라내고 촘촘히 다시 담는다 (메모리와 내려받는 양을 줄인다).
    python3 scripts/trim-fx.py [이름...]     이름을 생략하면 아직 자르지 않은 시트 전부. bake-fx.sh 가 구운 뒤 부른다.
- 시트 정보(.json)는 pixelfx 형식 그대로: frame 은 잘린 칸, spriteSourceSize 의 x·y 가 원래 칸 안에서의 자리.
  게임(assets.gd)은 이것으로 프레임마다의 중심 pv 를 만든다. 그림을 직접 그리는 코드는 s.pivot 이 아니라 s.pv[프레임] 을 쓴다.
- 똑같은 프레임은 한 번만 담는다. 2배 밀도 그림은 짝수 자리에서 자른다 (절반으로 줄여도 어긋나지 않게).
- 이어 붙여 까는 그림(KEEP)은 자르지 않는다."""
import glob, json, math, os, sys
import numpy as np
from PIL import Image

FX = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', 'assets', 'fx')
KEEP = ('strip-', 'silvap-tree', 'silvap-crown', 'vedr-gust', 'vedr-thread', 'vedr-string', 'mumyeong-vedr')
MAX_W = 2048

def trim(name: str) -> bool:
    js, png = os.path.join(FX, name + '.json'), os.path.join(FX, name + '.png')
    j = json.load(open(js)); px = j['meta']['pixelfx']
    if name.startswith(KEEP) or px.get('trimmed'): return False
    im = Image.open(png).convert('RGBA'); al = np.asarray(im)[..., 3]
    d = max(1, int(px.get('density', 1)))
    seen, cells, ref = {}, [], []
    for f in j['frames']:
        r = f['frame']; a = al[r['y']:r['y'] + r['h'], r['x']:r['x'] + r['w']]
        ys, xs = np.where(a > 0)
        if len(ys) == 0: x0 = y0 = 0; x1 = y1 = d
        else:
            x0, y0 = xs.min() // d * d, ys.min() // d * d
            x1, y1 = min(r['w'], -(-(xs.max() + 1) // d) * d), min(r['h'], -(-(ys.max() + 1) // d) * d)
        x0, y0, x1, y1 = int(x0), int(y0), int(x1), int(y1)
        c = im.crop((r['x'] + x0, r['y'] + y0, r['x'] + x1, r['y'] + y1)); k = (c.size, c.tobytes())
        if k not in seen: seen[k] = len(cells); cells.append(c)
        ref.append((seen[k], x0, y0))
    # 키 큰 것부터 줄줄이 담는다. 칸 사이는 1픽셀
    W = min(MAX_W, max(max(c.width for c in cells) + 1, int(math.sqrt(sum((c.width + 1) * (c.height + 1) for c in cells)) * 1.15)))
    pos = [None] * len(cells); x = y = rh = 0
    for i in sorted(range(len(cells)), key=lambda i: (-cells[i].height, i)):
        c = cells[i]
        if x + c.width > W: x = 0; y += rh + 1; rh = 0
        pos[i] = (x, y); x += c.width + 1; rh = max(rh, c.height)
    out = Image.new('RGBA', (max(p[0] + c.width for p, c in zip(pos, cells)), y + rh))
    for p, c in zip(pos, cells): out.paste(c, p)
    for f, (i, x0, y0) in zip(j['frames'], ref):
        w, h = cells[i].size
        f['frame'] = {'x': pos[i][0], 'y': pos[i][1], 'w': w, 'h': h}
        f['spriteSourceSize'] = {'x': x0, 'y': y0, 'w': w, 'h': h}; f['trimmed'] = True
    j['meta']['size'] = {'w': out.width, 'h': out.height}; px['trimmed'] = True; px.pop('columns', None)
    out.save(png, optimize=True); json.dump(j, open(js, 'w'))
    return True

if __name__ == '__main__':
    names = sys.argv[1:] or [os.path.basename(f)[:-5] for f in sorted(glob.glob(os.path.join(FX, '*.json')))]
    print('여백을 잘라낸 시트 %d장' % sum(trim(n) for n in names))
