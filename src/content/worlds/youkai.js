// 요괴 세계 (베타용 임시: 세계 목록, 적 구성, 수치, 그림 모두 미정)
import { aim, tick, fan, ring, DOWN } from '../patterns.js';

export default {
  id: 'youkai', name: '요괴의 하늘',
  // 구역 시작 때 캐릭터가 하는 말과 표정
  line: ['와, 고향 하늘이다!', '다들 잘 지냈으려나?'], face: 'laugh',
  // 배경 색: [바탕, 먼 구름, 가까운 구름, 흩날리는 입자]
  bg: ['#1a1028', '#2a1838', '#3a2048', '#ff9ac8'],
  // 적 그림. paint는 임시 코드 그림이고, AI 도트가 생기면 { url: 가져온_이미지 }로 바꾼다.
  sprites: {
    wisp: { w: 18, h: 18, paint(P) { P.tri(5, 9, 13, 9, 12, 1, '#c58cff'); P.disc(9, 11, 5, '#c58cff'); P.disc(8, 10, 3, '#ecd4ff'); P.px(7, 11, '#3a1a5a'); P.px(10, 11, '#3a1a5a'); } },
    lantern: { w: 26, h: 26, paint(P) { P.ell(13, 13, 8, 9, '#ff8a3c'); P.ell(10, 10, 3, 4, '#ffc27a'); P.rect(5, 9, 16, 1, '#d05a20'); P.rect(5, 17, 16, 1, '#d05a20'); P.rect(8, 3, 10, 2, '#3a2030'); P.rect(8, 21, 10, 2, '#3a2030'); P.disc(13, 13, 3.2, '#ffffff'); P.disc(13, 13.5, 1.6, '#b01030'); } },
    kasa: { w: 20, h: 20, paint(P) { P.tri(10, 2, 1, 12, 19, 12, '#d8465a'); P.tri(10, 2, 5, 12, 10, 12, '#f07a88'); P.rect(2, 11, 16, 1, '#8a2038'); P.disc(10, 8.5, 2.2, '#ffffff'); P.px(10, 8, '#201020'); P.rect(9, 12, 2, 5, '#e8c9a0'); P.rect(8, 17, 4, 1, '#8a2038'); } },
    oni: { w: 46, h: 46, paint(P) { P.tri(8, 12, 15, 8, 5, 1, '#f3e6c8'); P.tri(38, 12, 31, 8, 41, 1, '#f3e6c8'); P.disc(23, 25, 17, '#c82c2c'); P.disc(19, 20, 11, '#e85040'); P.tri(10, 17, 20, 21, 10, 21, '#3a0a14'); P.tri(36, 17, 26, 21, 36, 21, '#3a0a14'); P.rect(12, 21, 8, 3, '#ffe46a'); P.rect(26, 21, 8, 3, '#ffe46a'); P.rect(15, 21, 2, 3, '#3a0a14'); P.rect(29, 21, 2, 3, '#3a0a14'); P.rect(14, 32, 18, 5, '#3a0a14'); P.tri(15, 32, 19, 32, 17, 37, '#ffffff'); P.tri(27, 32, 31, 32, 29, 37, '#ffffff'); } },
  },
  // 일반 적: spr 그림, hp 체력, r 판정 반지름, score 점수, fire(g, e) 매 갱신마다 불림, death(g, e) 쓰러질 때
  enemies: {
    a: { spr: 'wisp', hp: 8, r: 6, score: 100, fire(g, e) { if (tick(g, e, 'a', 1.9 / g.diff)) g.shoot(e.x, e.y, aim(g, e), 90, 'orb:pink'); } },
    b: { spr: 'lantern', hp: 44, r: 10, score: 400, fire(g, e) { if (tick(g, e, 'a', 1.6)) { e.a = (e.a || 0) + 0.2; ring(g, e, 6 + 2 * g.zone, 68, e.a, 'rice:orange'); } } },
    c: { spr: 'kasa', hp: 16, r: 7, score: 200, fire(g, e) { if (tick(g, e, 'a', 1.3)) fan(g, e, DOWN, 3, 0.5, 96, 'rice:pink'); } },
  },
  // 구역 끝의 보스. phases는 체력 구간마다 하나씩, 매 갱신마다 불리는 패턴 함수다.
  boss: {
    spr: 'oni', name: '오니 가면', hp: 2200, r: 18, score: 5000,
    phases: [
      (g, e) => {
        if (tick(g, e, 's', 0.1)) { e.a = (e.a || 0) + 0.33; for (let i = 0; i < 2; i++) g.shoot(e.x, e.y, e.a + i * Math.PI, 84, 'rice:pink', { av: 0.22 }); }
        if (tick(g, e, 'f', 2.3)) fan(g, e, aim(g, e), 5, 0.8, 118, 'orb:orange');
      },
      (g, e) => {
        if (tick(g, e, 'r', 1.15)) { e.s = -(e.s || 1); ring(g, e, 18, 70, e.t, 'rice:pink', { av: 0.32 * e.s }); }
        if (tick(g, e, 'f', 0.85)) fan(g, e, aim(g, e), 3, 0.36, 108, 'big:orange');
      },
    ],
  },
};
