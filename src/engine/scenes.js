/**
 * 장면 스택. 맨 위 장면만 갱신하고, 그리기는 아래부터 전부 한다 (위 장면이 아래 장면 위에 덮어 그린다).
 * 장면은 { update(dt), draw(), enter?(), exit?() } 형태의 객체다.
 */
export class Scenes {
  constructor() { this.stack = []; }
  get top() { return this.stack[this.stack.length - 1]; }
  /** 스택을 비우고 이 장면만 남긴다. */
  set(scene) { while (this.stack.length) this.stack.pop().exit?.(); this.push(scene); }
  push(scene) { this.stack.push(scene); scene.enter?.(); }
  pop() { this.stack.pop()?.exit?.(); }
  update(dt) { this.top?.update(dt); }
  draw() { for (const s of this.stack) s.draw(); }
}
