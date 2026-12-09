/**
 * 고정 간격 게임 루프. update는 항상 step초 단위로 불리고 draw는 화면 주사율에 맞춰 불린다.
 * advance(ms)를 부르면 실시간 진행을 멈추고 수동으로만 진행한다 (플레이테스트용, 결과가 재현된다).
 */
export function createLoop({ update, draw, step = 1 / 60 }) {
  let last = 0, acc = 0, manual = false;
  function frame(now) {
    const dt = Math.min(0.1, (now - last) / 1000);
    last = now;
    if (!manual) {
      acc += dt;
      while (acc >= step) { update(step); acc -= step; }
    }
    draw();
    requestAnimationFrame(frame);
  }
  return {
    start() { last = performance.now(); requestAnimationFrame(frame); },
    advance(ms) { manual = true; for (let i = 0, n = Math.round(ms / 1000 / step); i < n; i++) update(step); draw(); },
  };
}
