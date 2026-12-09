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
