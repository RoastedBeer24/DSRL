// 최종 구역: 균열의 근원 (베타용 임시). final: true인 세계는 구역 무작위 뽑기에 들어가지 않고 마지막에만 나온다.
import { TAU } from '../../engine/util.js';
import { aim, tick, fan, ring, rain, DOWN } from '../patterns.js';

import { bossAssets } from '../boss-assets.js';
export default {
  id: 'rift', name: '균열의 근원', final: true, music: 'boss-nihil',   // 웨이브 없이 바로 보스라 처음부터 보스 곡
  line: '여기가 하늘이 찢어진 곳… 좋아, 꼼꼼하게 꿰매 줄게!', face: 'smile',
  bg: ['#14081c', '#221030', '#341848', '#e0b0ff'],
  sprites: {
  },
  enemies: {},
  boss: {
    id: 'nihil', name: '니힐', title: '균열의 소녀', color: '#b47aff', ...bossAssets('nihil'),
    hp: 4200, r: 20, score: 30000,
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
