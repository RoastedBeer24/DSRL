// 코드로 도트를 그리는 도구. 탄, UI 아이콘, AI 도트로 바꾸기 전의 임시 그림에 쓴다.
const OUTLINE = '#1a1024';

export function canvas(w, h) {
  const c = document.createElement('canvas');
  c.width = w; c.height = h;
  return c;
}

/** 작은 캔버스에 픽셀 단위 도형을 그리고 어두운 외곽선을 두른다. draw(P)의 P: px rect ell disc tri. */
export function make(w, h, draw, outline = OUTLINE) {
  const c = canvas(w, h), x = c.getContext('2d');
  const P = {
    px(a, b, col) { x.fillStyle = col; x.fillRect(a | 0, b | 0, 1, 1); },
    rect(a, b, w2, h2, col) { x.fillStyle = col; x.fillRect(a, b, w2, h2); },
    ell(cx, cy, rx, ry, col) {
      x.fillStyle = col;
      for (let j = Math.floor(cy - ry); j <= cy + ry; j++)
        for (let i = Math.floor(cx - rx); i <= cx + rx; i++) {
          const u = (i + 0.5 - cx) / rx, v = (j + 0.5 - cy) / ry;
          if (u * u + v * v <= 1) x.fillRect(i, j, 1, 1);
        }
    },
    disc(cx, cy, r, col) { P.ell(cx, cy, r, r, col); },
    tri(x0, y0, x1, y1, x2, y2, col) {
      x.fillStyle = col;
      const s = (ax, ay, bx, by, px, py) => (bx - ax) * (py - ay) - (by - ay) * (px - ax);
      for (let j = Math.floor(Math.min(y0, y1, y2)); j <= Math.max(y0, y1, y2); j++)
        for (let i = Math.floor(Math.min(x0, x1, x2)); i <= Math.max(x0, x1, x2); i++) {
          const a = s(x0, y0, x1, y1, i + 0.5, j + 0.5), b = s(x1, y1, x2, y2, i + 0.5, j + 0.5), d = s(x2, y2, x0, y0, i + 0.5, j + 0.5);
          if ((a >= 0 && b >= 0 && d >= 0) || (a <= 0 && b <= 0 && d <= 0)) x.fillRect(i, j, 1, 1);
        }
    },
  };
  draw(P);
  if (outline) {
    const d = x.getImageData(0, 0, w, h).data, src = new Uint8Array(w * h);
    for (let i = 0; i < w * h; i++) src[i] = d[i * 4 + 3] > 0 ? 1 : 0;
    x.fillStyle = outline;
    for (let j = 0; j < h; j++)
      for (let i = 0; i < w; i++) {
        if (src[j * w + i]) continue;
        if ((i > 0 && src[j * w + i - 1]) || (i < w - 1 && src[j * w + i + 1]) || (j > 0 && src[(j - 1) * w + i]) || (j < h - 1 && src[(j + 1) * w + i])) x.fillRect(i, j, 1, 1);
      }
  }
  return c;
}

/** 피격 번쩍임용 흰 실루엣. 이미지와 캔버스 모두 받는다. */
export function whiten(src) {
  const c = canvas(src.width, src.height), x = c.getContext('2d');
  x.drawImage(src, 0, 0);
  x.globalCompositeOperation = 'source-in';
  x.fillStyle = '#ffffff';
  x.fillRect(0, 0, c.width, c.height);
  return c;
}

/** 방향이 있는 도트: 회전마다 픽셀을 새로 찍어 흐려지지 않게 한다. shade(u, v)는 색 또는 null (u: 진행 방향, v: 옆). */
export function rotated(size, n, shade) {
  const out = [];
  for (let k = 0; k < n; k++) {
    const a = (k / n) * Math.PI * 2, cs = Math.cos(a), sn = Math.sin(a), c = canvas(size, size), x = c.getContext('2d');
    for (let j = 0; j < size; j++)
      for (let i = 0; i < size; i++) {
        const dx = i + 0.5 - size / 2, dy = j + 0.5 - size / 2;
        const col = shade(dx * cs + dy * sn, -dx * sn + dy * cs);
        if (col) { x.fillStyle = col; x.fillRect(i, j, 1, 1); }
      }
    out.push(c);
  }
  return out;
}
/** rotated()로 만든 묶음에서 각도에 맞는 그림을 골라 (x, y)를 중심으로 그린다. */
export function drawRot(ctx, rot, ang, x, y) {
  const t = Math.PI * 2, img = rot[Math.round((((ang % t) + t) % t) / t * rot.length) % rot.length];
  ctx.drawImage(img, Math.round(x - img.width / 2), Math.round(y - img.height / 2));
}
/** 캔버스·이미지를 (x, y)를 중심으로 그린다. */
export function drawCentered(ctx, img, x, y) { ctx.drawImage(img, Math.round(x - img.width / 2), Math.round(y - img.height / 2)); }
