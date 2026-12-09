// SF 폐허 세계 (베타용 임시)
import { aim, tick, fan, ring, rain, DOWN } from '../patterns.js';

export default {
  id: 'scifi', name: '폐허 도시의 하늘',
  line: ['쇠로 된 새가 날아다녀!', '삑삑거리는 게 귀엽다~'], face: 'wink',
  bg: ['#0c1a1c', '#12282a', '#1a383a', '#8affc0'],
  sprites: {
    drone: { w: 20, h: 18, paint(P) { P.rect(1, 7, 4, 4, '#5a6478'); P.rect(15, 7, 4, 4, '#5a6478'); P.disc(10, 9, 5.5, '#9aa6bc'); P.disc(9, 7, 2.5, '#c8d2e4'); P.disc(10, 10.5, 2.2, '#1a1024'); P.px(9, 10, '#5dff9a'); P.px(10, 10, '#5dff9a'); P.px(10, 11, '#5dff9a'); } },
    turret: { w: 26, h: 26, paint(P) { P.rect(5, 6, 16, 12, '#7a8498'); P.rect(7, 3, 12, 3, '#9aa6bc'); P.rect(5, 6, 16, 2, '#9aa6bc'); P.rect(11, 18, 4, 6, '#4a5468'); P.rect(8, 10, 10, 2, '#5dff9a'); P.px(6, 16, '#4a5468'); P.px(19, 16, '#4a5468'); P.rect(12, 22, 2, 2, '#1a1024'); } },
    mine: { w: 20, h: 20, paint(P) { P.rect(9, 1, 2, 18, '#5a6478'); P.rect(1, 9, 18, 2, '#5a6478'); P.rect(4, 4, 2, 2, '#5a6478'); P.rect(14, 4, 2, 2, '#5a6478'); P.rect(4, 14, 2, 2, '#5a6478'); P.rect(14, 14, 2, 2, '#5a6478'); P.disc(10, 10, 6, '#3a4254'); P.disc(8.5, 8.5, 2.5, '#566078'); P.disc(10, 10, 2.2, '#ff5a5a'); P.px(9, 9, '#ffc8c8'); } },
    gunship: { w: 50, h: 42, paint(P) { P.ell(25, 19, 22, 10, '#7a8498'); P.ell(25, 16, 20, 6, '#9aa6bc'); P.ell(25, 14, 10, 7, '#2a7a9a'); P.ell(23, 12, 5, 3, '#5ff0ff'); P.rect(5, 22, 40, 4, '#4a5468'); P.rect(9, 26, 4, 8, '#5a6478'); P.rect(37, 26, 4, 8, '#5a6478'); P.rect(23, 26, 4, 11, '#5a6478'); for (let i = 0; i < 6; i++) P.px(11 + i * 5.5, 23, i % 2 ? '#5dff9a' : '#ff5a5a'); } },
  },
  enemies: {
    a: { spr: 'drone', hp: 8, r: 6, score: 100, fire(g, e) { if (tick(g, e, 'a', 2.0 / g.diff)) { const a = aim(g, e); for (const s of [150, 134, 118]) g.shoot(e.x, e.y, a, s, 'rice:green'); } } },
    b: { spr: 'turret', hp: 52, r: 10, score: 400, fire(g, e) { if (tick(g, e, 'a', 2.1)) { const a = aim(g, e); fan(g, e, a, 3, 0.34, 128, 'rice:cyan'); fan(g, e, a, 1 + g.zone, 0.34, 104, 'rice:cyan'); } } },
    c: { spr: 'mine', hp: 16, r: 7, score: 200, death(g, e) { ring(g, e, 8, 74, 0.2, 'orb:green'); } },
  },
  boss: {
    spr: 'gunship', name: '무인 경비함', hp: 2300, r: 19, score: 5000,
    phases: [
      (g, e) => { if (tick(g, e, 's', 0.11)) { const a = Math.sin(e.pt * 1.5) * 1.0; g.shoot(e.x - 14, e.y + 10, DOWN + a, 148, 'rice:green'); g.shoot(e.x + 14, e.y + 10, DOWN - a, 148, 'rice:green'); } },
      (g, e) => {
        if (tick(g, e, 'c', 0.26)) rain(g, 108, 'orb:cyan');
        if (tick(g, e, 'f', 1.35)) fan(g, e, aim(g, e), 3, 0.42, 120, 'big:green');
      },
    ],
  },
};
