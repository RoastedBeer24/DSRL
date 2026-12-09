// 어느 캐릭터든 뽑을 수 있는 공용 강화 (베타용 임시).
// 강화 정의: { id, branch, name, desc, max, available?(g), apply?(g, level) }
//   max        최대 단계. 단계는 g.up[id]에 쌓인다.
//   available  뽑기 후보에 넣을지 (없으면 항상 넣는다)
//   apply      고른 순간 한 번 실행. instant: true면 단계가 쌓이지 않는 일회성 효과다.
export default [
  { id: 'heal', branch: '회복', name: '유부 한 입', desc: '체력을 한 칸 회복한다.', max: 99, instant: true,
    available: (g) => g.p.hp < g.p.maxHp, apply: (g) => { g.p.hp = Math.min(g.p.maxHp, g.p.hp + 1); } },
];
