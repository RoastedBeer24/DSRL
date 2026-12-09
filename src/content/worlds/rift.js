// 최종 구역: 균열의 근원 (베타용 임시). final: true인 세계는 구역 무작위 뽑기에 들어가지 않고 마지막에만 나온다.
import { TAU } from '../../engine/util.js';
import { aim, tick, fan, ring, rain, DOWN } from '../patterns.js';

export default {
  id: 'rift', name: '균열의 근원', final: true,
  line: ['여기가 하늘이 찢어진 곳…', '좋아, 꿰매 주고 올게!'], face: 'smile',
  bg: ['#14081c', '#221030', '#341848', '#e0b0ff'],
  sprites: {
    rift: { w: 70, h: 70, paint(P) {
      const cols = ['#ff5fa2', '#5fa8ff', '#5dff9a', '#ffd24a', '#b47aff', '#5ff0ff'];
      for (let i = 0; i < 6; i++) { const a = (i / 6) * Math.PI * 2 + 0.3, c = Math.cos(a), s = Math.sin(a); P.tri(35 + c * 33, 35 + s * 33, 35 + c * 22 - s * 6, 35 + s * 22 + c * 6, 35 + c * 22 + s * 6, 35 + s * 22 - c * 6, cols[i]); }
      P.disc(35, 35, 25, '#2a1440'); P.disc(35, 35, 22, '#4a2470'); P.disc(31, 30, 12, '#643290');
      P.ell(35, 35, 17, 12, '#f3e6ff'); P.disc(35, 36, 9, '#ff5fa2'); P.disc(35, 36, 6, '#b01a60'); P.ell(35, 36, 2, 6, '#1a0a24'); P.rect(30, 30, 3, 2, '#ffffff');
    } },
  },
  enemies: {},
  boss: {
    spr: 'rift', name: '균열의 근원', hp: 4200, r: 24, score: 30000,
    phases: [
      (g, e) => {
        if (tick(g, e, 's', 0.1)) { e.a = (e.a || 0) + 0.27; for (let i = 0; i < 3; i++) g.shoot(e.x, e.y, e.a + (i / 3) * TAU, 82, 'rice:pink', { av: 0.2 }); }
        if (tick(g, e, 'f', 1.9)) fan(g, e, aim(g, e), 5, 0.7, 122, 'orb:gold');
      },
      (g, e) => {
        if (tick(g, e, 'r', 0.85)) { e.s = !e.s; ring(g, e, 16, 40, e.s ? 0 : TAU / 32, e.s ? 'orb:blue' : 'orb:gold', { acc: 0.9, max: 128 }); }
        if (tick(g, e, 's', 0.15)) g.shoot(e.x, e.y + 12, DOWN + Math.sin(e.pt * 1.3) * 1.1, 150, 'rice:green');
      },
      (g, e) => {
        if (tick(g, e, 's', 0.12)) { e.a = (e.a || 0) + 0.29; g.shoot(e.x, e.y, e.a, 86, 'rice:pink', { av: 0.2 }); g.shoot(e.x, e.y, -e.a, 86, 'rice:cyan', { av: -0.2 }); g.shoot(e.x, e.y, e.a + Math.PI, 86, 'rice:violet', { av: 0.2 }); }
        if (tick(g, e, 'r', 2.2)) ring(g, e, 18, 54, e.t, 'big:orange');
        if (tick(g, e, 'c', 0.5)) rain(g, 100, 'orb:cyan');
      },
    ],
  },
};
