export function loadImage(url) {
  return new Promise((res, rej) => {
    const i = new Image();
    i.onload = () => res(i);
    i.onerror = () => rej(new Error('이미지를 불러오지 못했습니다: ' + url));
    i.src = url;
  });
}
/** 값이 주소인 객체를 값이 이미지인 객체로 바꾼다. */
export async function loadImages(map) {
  const out = {};
  await Promise.all(Object.entries(map).map(async ([k, u]) => { out[k] = await loadImage(u); }));
  return out;
}
export async function loadFonts(specs) {
  try { await Promise.all(specs.map((s) => document.fonts.load(s, '가A1'))); } catch (e) { /* 못 불러와도 기본 글꼴로 진행 */ }
}
/** pixelfx가 내보낸 시트(PNG + JSON)를 재생용 객체로 만든다. */
export function fxSheet(img, json) {
  const m = json.meta.pixelfx;
  return { img, fps: m.fps, n: m.frames, fw: m.frameSize[0], fh: m.frameSize[1], px: m.pivot[0], py: m.pivot[1], cols: m.columns, loop: m.loop };
}
/** 시트의 i번째 프레임을 기준점(pivot)이 (x, y)에 오게 그린다. */
export function drawFxFrame(ctx, s, i, x, y, scale = 1) {
  ctx.drawImage(s.img, (i % s.cols) * s.fw, Math.floor(i / s.cols) * s.fh, s.fw, s.fh, Math.round(x - s.px * scale), Math.round(y - s.py * scale), s.fw * scale, s.fh * scale);
}
/**
 * 오른쪽을 보게 그린 시트를 n방향으로 미리 돌려 둔다 (탄처럼 방향이 있는 이펙트용). 결과는 시트에 붙여 재사용한다.
 */
export function rotateSheet(s, n = 24) {
  if (s.rot?.n === n) return s.rot;
  const R = Math.ceil(Math.max(Math.hypot(s.px, s.py), Math.hypot(s.fw - s.px, s.py), Math.hypot(s.px, s.fh - s.py), Math.hypot(s.fw - s.px, s.fh - s.py))) + 1;
  const frames = [];
  for (let a = 0; a < n; a++) {
    const row = [];
    for (let i = 0; i < s.n; i++) {
      const c = document.createElement('canvas');
      c.width = c.height = R * 2;
      const x = c.getContext('2d');
      x.imageSmoothingEnabled = false;
      x.translate(R, R); x.rotate((a / n) * Math.PI * 2);
      x.drawImage(s.img, (i % s.cols) * s.fw, Math.floor(i / s.cols) * s.fh, s.fw, s.fh, -s.px, -s.py, s.fw, s.fh);
      row.push(c);
    }
    frames.push(row);
  }
  return (s.rot = { n, R, frames });
}
/** 시트의 i번째 프레임을 ang(라디안) 방향으로 돌려 기준점이 (x, y)에 오게 그린다. */
export function drawFxRot(ctx, s, i, ang, x, y) {
  const r = rotateSheet(s), t = Math.PI * 2;
  const a = Math.round((((ang % t) + t) % t) / t * r.n) % r.n;
  ctx.drawImage(r.frames[a][i % s.n], Math.round(x) - r.R, Math.round(y) - r.R);
}
