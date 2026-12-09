// 모든 세계·캐릭터가 함께 쓰는 코드 도트: 적 탄, UI 아이콘.
import { make, rotated } from '../engine/pixel.js';

// 탄 색: [진한 테두리, 본색, 밝은 색]. 탄 종류는 '모양:색' (예: 'orb:pink')으로 부른다.
export const BULLET_COLORS = {
  pink: ['#8a1450', '#ff5fa2', '#ffd0e4'], orange: ['#8a3a10', '#ff9a3c', '#ffe2b8'],
  blue: ['#183a9a', '#5fa8ff', '#d4e8ff'], gold: ['#8a6410', '#ffd24a', '#fff4c4'],
  green: ['#0f6a3a', '#5dff9a', '#d8ffe6'], cyan: ['#0f5a7a', '#5ff0ff', '#dcfcff'],
  violet: ['#4a1a8a', '#b47aff', '#ead8ff'],
};

function orb(r, [d, m, l]) {
  const s = Math.ceil(r) * 2 + 2;
  return make(s, s, (P) => {
    P.disc(s / 2, s / 2, r, d);
    P.disc(s / 2, s / 2, r - 0.8, m);
    P.disc(s / 2, s / 2, r - 2, l);
    P.disc(s / 2, s / 2, r - 3, '#ffffff');
  }, null);
}

// 탄 모양: 이름 → (색) => { img 또는 rot, r: 판정 반지름 }. 모양을 추가하려면 여기에 한 줄 넣는다.
export const BULLET_SHAPES = {
  orb: (col) => ({ img: orb(4.5, col), r: 2.4 }),
  big: (col) => ({ img: orb(8, col), r: 5.2 }),
  rice: (col) => ({
    rot: rotated(12, 24, (u, v) => {
      const e = (u * u) / 32 + (v * v) / 8;
      return e > 1 ? null : e > 0.72 ? col[0] : e > 0.36 ? col[1] : e > 0.1 ? col[2] : '#ffffff';
    }), r: 1.8,
  }),
};

function ringButton(r) {
  const s = r * 2 + 2;
  return make(s, s, (P) => {
    for (let j = 0; j < s; j++)
      for (let i = 0; i < s; i++) {
        const d = Math.hypot(i + 0.5 - s / 2, j + 0.5 - s / 2);
        if (d <= r) P.px(i, j, d > r - 1.5 ? '#ffffff' : 'rgba(255,255,255,0.22)');
      }
  }, null);
}

export function buildCommonSprites() {
  const S = { bullets: {} };
  for (const [shape, build] of Object.entries(BULLET_SHAPES))
    for (const [name, col] of Object.entries(BULLET_COLORS)) S.bullets[`${shape}:${name}`] = build(col);
  S.heart = make(11, 10, (P) => { P.disc(3.5, 3.5, 2.6, '#ff4a6a'); P.disc(7.5, 3.5, 2.6, '#ff4a6a'); P.tri(1, 4.5, 10, 4.5, 5.5, 9, '#ff4a6a'); P.px(3, 3, '#ffc0cc'); });
  S.heartEmpty = make(11, 10, (P) => { P.disc(3.5, 3.5, 2.6, '#4a3040'); P.disc(7.5, 3.5, 2.6, '#4a3040'); P.tri(1, 4.5, 10, 4.5, 5.5, 9, '#4a3040'); });
  S.button = ringButton(24);
  // 차원석: 마름모꼴 보석
  S.stone = make(9, 11, (P) => {
    P.tri(4.5, 0, 9, 5.5, 0, 5.5, '#7fe8ff'); P.tri(0, 5.5, 9, 5.5, 4.5, 11, '#3a8adf');
    P.tri(4.5, 1.5, 7, 5.5, 4.5, 5.5, '#e4fbff'); P.tri(2, 5.5, 4.5, 5.5, 4.5, 9, '#6fc4ff');
  });
  S.pause = make(9, 9, (P) => { P.rect(1, 0, 3, 9, '#ffffff'); P.rect(5, 0, 3, 9, '#ffffff'); });
  return S;
}
