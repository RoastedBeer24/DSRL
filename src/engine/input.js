/**
 * 키보드와 포인터(터치·마우스) 입력. 좌표는 전부 게임 내부 해상도 기준이다.
 * 게임 쪽 키 배치는 여기에 두지 않는다 (src/game/controls.js).
 */
export class Input {
  constructor(canvas, w, h) {
    this.keys = new Set();
    this.pressed = new Set();     // 이번 갱신에서 새로 눌린 키
    this.taps = [];               // 이번 갱신에서 새로 눌린 화면 좌표
    this.btnPressed = new Set();  // 이번 갱신에서 새로 눌린 화면 버튼
    this.dragX = 0; this.dragY = 0;
    this.pointers = new Map();
    this.buttons = [];
    this.doubleTap = false;       // 이번 갱신에서 터치로 빈 곳을 두 번 연달아 눌렀는가
    this.doubleTapTime = 0.3; this.doubleTapDist = 36;
    this.lastTap = null;
    this.touchSeen = !!window.matchMedia?.('(pointer: coarse)').matches;
    addEventListener('keydown', (e) => {
      if (['ArrowUp', 'ArrowDown', 'ArrowLeft', 'ArrowRight', 'Space'].includes(e.code)) e.preventDefault();
      if (!e.repeat) this.pressed.add(e.code);
      this.keys.add(e.code);
    });
    addEventListener('keyup', (e) => this.keys.delete(e.code));
    addEventListener('blur', () => { this.keys.clear(); this.pointers.clear(); });
    addEventListener('touchstart', () => { this.touchSeen = true; }, { passive: true });
    const pos = (e) => {
      const r = canvas.getBoundingClientRect();
      return { x: ((e.clientX - r.left) / r.width) * w, y: ((e.clientY - r.top) / r.height) * h };
    };
    addEventListener('pointerdown', (e) => {
      const p = pos(e);
      if (e.pointerType && e.pointerType !== 'mouse') this.touchSeen = true;
      this.taps.push(p);
      let role = 'drag';
      for (const b of this.buttons) if (Math.hypot(p.x - b.x, p.y - b.y) <= b.r + 4) { role = b.id; this.btnPressed.add(b.id); }
      if (role === 'drag' && e.pointerType && e.pointerType !== 'mouse') {
        const now = performance.now() / 1000, l = this.lastTap;
        if (l && now - l.t <= this.doubleTapTime && Math.hypot(p.x - l.x, p.y - l.y) <= this.doubleTapDist) { this.doubleTap = true; this.lastTap = null; }
        else this.lastTap = { t: now, x: p.x, y: p.y };
      }
      this.pointers.set(e.pointerId, { role, x: p.x, y: p.y });
      e.preventDefault();
    }, { passive: false });
    addEventListener('pointermove', (e) => {
      const s = this.pointers.get(e.pointerId);
      if (!s) return;
      const p = pos(e);
      if (s.role === 'drag') { this.dragX += p.x - s.x; this.dragY += p.y - s.y; }
      s.x = p.x; s.y = p.y;
    });
    const up = (e) => this.pointers.delete(e.pointerId);
    addEventListener('pointerup', up);
    addEventListener('pointercancel', up);
    addEventListener('contextmenu', (e) => e.preventDefault());
  }
  /** 화면 버튼 목록 [{ id, x, y, r }]. 버튼 위에서 시작한 터치는 드래그로 치지 않는다. */
  setButtons(list) { this.buttons = list || []; }
  down(...codes) { return codes.some((c) => this.keys.has(c)); }
  hit(...codes) { return codes.some((c) => this.pressed.has(c)); }
  held(id) { for (const s of this.pointers.values()) if (s.role === id) return true; return false; }
  btnHit(id) { return this.btnPressed.has(id); }
  /** 지난번 이후 드래그로 움직인 양을 가져가고 0으로 되돌린다. */
  takeDrag() { const d = { x: this.dragX, y: this.dragY }; this.dragX = this.dragY = 0; return d; }
  /** 갱신 한 번이 끝날 때 불러 '새로 눌림' 상태를 비운다. */
  endStep() { this.pressed.clear(); this.btnPressed.clear(); this.taps.length = 0; this.doubleTap = false; }
}
