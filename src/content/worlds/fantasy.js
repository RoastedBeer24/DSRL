// 하이판타지 세계 (베타용 임시)
import { TAU } from '../../engine/util.js';
import { aim, tick, ring, DOWN } from '../patterns.js';

import { bossAssets } from '../boss-assets.js';
export default {
  id: 'fantasy', name: '마법 왕국의 하늘',
  line: '성이 하늘에 둥둥 떠 있어! 저 책… 방금 눈 깜빡였지?', face: 'base',
  bg: ['#0e1830', '#182848', '#203860', '#ffe9a0'],
  sprites: {
    imp: { w: 20, h: 18, paint(P) { P.tri(1, 3, 9, 9, 3, 13, '#7a4ad8'); P.tri(19, 3, 11, 9, 17, 13, '#7a4ad8'); P.disc(10, 10, 4.5, '#a06af0'); P.disc(9, 9, 2, '#c8a0ff'); P.px(8, 10, '#ffe46a'); P.px(11, 10, '#ffe46a'); P.px(7, 5, '#a06af0'); P.px(12, 5, '#a06af0'); } },
    tome: { w: 26, h: 26, paint(P) { P.rect(5, 4, 16, 18, '#3a4ab0'); P.rect(5, 4, 3, 18, '#27307a'); P.rect(8, 5, 12, 1, '#ffd24a'); P.rect(8, 20, 12, 1, '#ffd24a'); P.rect(20, 5, 1, 16, '#f3e6c8'); P.disc(14, 13, 4.2, '#ffd24a'); P.disc(14, 13, 2.2, '#3a1a5a'); P.px(13, 12, '#ffffff'); } },
    crystal: { w: 18, h: 20, paint(P) { P.tri(9, 1, 2, 10, 16, 10, '#7fe0ff'); P.tri(2, 10, 16, 10, 9, 19, '#3aa0e0'); P.tri(9, 1, 9, 10, 2, 10, '#c8f6ff'); P.tri(9, 10, 9, 19, 16, 10, '#2a78c0'); } },
  },
  enemies: {
    a: { spr: 'imp', hp: 8, r: 6, score: 100, fire(g, e) { if (tick(g, e, 'a', 1.7 / g.diff)) g.shoot(e.x, e.y, aim(g, e), 128, 'orb:blue'); } },
    b: { spr: 'tome', hp: 48, r: 10, score: 400, fire(g, e) { if (tick(g, e, 'a', 1.9)) ring(g, e, 8 + 2 * g.zone, 34, e.t, 'orb:gold', { acc: 1.1, max: 150 }); } },
    c: { spr: 'crystal', hp: 20, r: 7, score: 200, fire(g, e) { if (tick(g, e, 'a', 1.8)) { e.a = (e.a || 0) + 0.4; ring(g, e, 4, 84, e.a, 'rice:blue'); } }, death(g, e) { ring(g, e, 6, 78, 0.3, 'orb:blue'); } },
  },
  boss: {
    id: 'noel', name: '노엘', title: '장난꾸러기 고양이 마녀', color: '#8a9aff', ...bossAssets('noel'),
    hp: 2250, r: 15, score: 5000,
    phases: [
      (g, e) => { if (tick(g, e, 'r', 0.9)) { e.s = !e.s; ring(g, e, 14, 40, e.s ? 0 : TAU / 28, e.s ? 'orb:blue' : 'orb:gold', { acc: 0.9, max: 130 }); } },
      (g, e) => {
        const w = e.pt % 2.6;
        if (w < 0.05) e.a0 = aim(g, e);
        if (w < 1.3 && tick(g, e, 's', 0.13)) for (const d of [-0.42, 0, 0.42]) g.shoot(e.x, e.y, (e.a0 ?? DOWN) + d, 168, 'rice:gold');
        if (tick(g, e, 'r', 1.7)) ring(g, e, 10, 58, e.t, 'big:blue');
      },
    ],
  },
};
