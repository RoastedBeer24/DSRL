// 웨이브 틀 (베타용 임시). e: 세계의 적 칸(a 약한 적, b 버티는 적, c 중간 적), n 수, move 움직임, gap 등장 간격(초), x 배치.
// 세계 파일이 waves를 따로 두면 그것을 쓴다.
export const WAVES = [
  { e: 'a', n: 6, move: 'drift', gap: 0.42, x: 'col' },
  { e: 'a', n: 8, move: 'drift', gap: 0.3, x: 'rand' },
  { e: 'c', n: 5, move: 'sweep', gap: 0.55, x: 'lr' },
  { e: 'b', n: 2, move: 'dive', gap: 0.7, x: 'spread' },
  { e: 'b', n: 3, move: 'dive', gap: 0.6, x: 'spread' },
  { e: 'c', n: 4, move: 'drift', gap: 0.5, x: 'spread' },
];

/** 구역 하나에 쓸 웨이브 목록을 뽑는다. 뒤 구역일수록 수가 늘어난다. */
export function pickWaves(rng, zone, count, pool = WAVES) {
  const out = [];
  for (let i = 0; i < count; i++) {
    const w = { ...(i === 0 ? pool[0] : pool[Math.floor(rng() * pool.length)]) }; // 첫 웨이브는 가장 쉬운 것으로
    w.n += Math.floor(zone * (w.e === 'b' ? 0.5 : 1.5));
    out.push(w);
  }
  return out;
}
