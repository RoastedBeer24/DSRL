/** 도트 글꼴 글자와 패널 그리기. 글꼴 이름은 만들 때 받는다. */
export function createUi(ctx, { font, fontSmall, outline = '#1a1024' }) {
  const ui = {
    /** size 9는 작은 글꼴, 그 밖에는 기본 글꼴을 11px 기준 배율로 쓴다. '\n'으로 줄을 나눈다. */
    text(str, x, y, { size = 11, color = '#ffffff', align = 'left', outline: ol = outline } = {}) {
      ctx.font = size === 9 ? `10px ${fontSmall}, sans-serif` : `${Math.round((size / 11) * 12)}px ${font}, sans-serif`;
      ctx.textBaseline = 'top'; ctx.textAlign = align;
      const lh = size + 4;
      String(str).split('\n').forEach((line, i) => {
        const yy = Math.round(y + i * lh), xx = Math.round(x);
        if (ol) {
          ctx.fillStyle = ol;
          for (const [dx, dy] of [[-1, 0], [1, 0], [0, -1], [0, 1], [1, 1]]) ctx.fillText(line, xx + dx, yy + dy);
        }
        ctx.fillStyle = color;
        ctx.fillText(line, xx, yy);
      });
    },
    /** 글자를 폭 w에 맞춰 줄바꿈한 문자열로 돌려준다 (띄어쓰기에서 끊고, 없으면 글자에서 끊는다). */
    wrap(str, w, size = 11) {
      ctx.font = size === 9 ? `10px ${fontSmall}, sans-serif` : `${Math.round((size / 11) * 12)}px ${font}, sans-serif`;
      const out = [];
      for (const para of String(str).split('\n')) {
        let line = '';
        for (const word of para.split(' ')) {
          const tryLine = line ? line + ' ' + word : word;
          if (ctx.measureText(tryLine).width <= w) { line = tryLine; continue; }
          if (line) out.push(line);
          line = word;
          while (ctx.measureText(line).width > w) {   // 한 낱말이 폭보다 길면 글자 단위로
            let n = line.length - 1;
            while (n > 1 && ctx.measureText(line.slice(0, n)).width > w) n--;
            out.push(line.slice(0, n)); line = line.slice(n);
          }
        }
        out.push(line);
      }
      return out.join('\n');
    },
    panel(x, y, w, h, border = '#f3e6c8', fill = '#1a1024') {
      ctx.fillStyle = '#08060c'; ctx.fillRect(x - 1, y - 1, w + 2, h + 2);
      ctx.fillStyle = border; ctx.fillRect(x, y, w, h);
      ctx.fillStyle = fill; ctx.fillRect(x + 1, y + 1, w - 2, h - 2);
    },
    /** 테두리를 두른 그림 (초상화 등). */
    framed(img, x, y) {
      ui.panel(x - 2, y - 2, img.width + 4, img.height + 4, '#f3e6c8', '#2a1838');
      ctx.drawImage(img, x, y);
    },
    dim(w, h, a = 0.82) { ctx.fillStyle = `rgba(8,6,12,${a})`; ctx.fillRect(0, 0, w, h); },
  };
  return ui;
}
