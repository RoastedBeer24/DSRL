#!/usr/bin/env python3
"""보스 시트의 가로가 TEX_MAX(8192)를 넘으면 여러 줄로 접고 json 에 cols 를 적는다.

안드로이드 기기 중에는 8192 를 넘는 텍스처를 못 쓰는 것이 있다. 게임은 assets.gd 의 boss_src 로 칸을 찾는다.
쓰는 법: python3 scripts/fold-sheet.py [assets/bosses/<id>-sheet.png ...]  (없으면 보스 시트 전부)
"""
import glob, json, sys
from PIL import Image

TEX_MAX = 8192  # game/core/cfg.gd 의 TEX_MAX 와 같게

def fold(png):
    js = png[:-4] + '.json'
    j = json.load(open(js))
    fw, fh = j['frame']
    im = Image.open(png).convert('RGBA')
    oc = j.get('cols') or im.width // fw
    n = oc * (im.height // fh)
    cells = [im.crop(((i % oc) * fw, (i // oc) * fh, (i % oc) * fw + fw, (i // oc) * fh + fh)) for i in range(n)]
    cols = min(n, TEX_MAX // fw)
    if cols == oc and im.width <= TEX_MAX: return False
    rows = -(-n // cols)
    out = Image.new('RGBA', (cols * fw, rows * fh), (0, 0, 0, 0))
    for i, c in enumerate(cells): out.paste(c, ((i % cols) * fw, (i // cols) * fh))
    out.save(png)
    j['cols'] = cols
    s = json.dumps(j, ensure_ascii=False)
    open(js, 'w').write(s + '\n')
    print(png, f'{im.width}x{im.height} -> {out.width}x{out.height} cols={cols}')
    return True

if __name__ == '__main__':
    for p in sys.argv[1:] or sorted(glob.glob('assets/bosses/*-sheet.png')):
        fold(p)
