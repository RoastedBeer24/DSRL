/** 아주 작은 이벤트 버스. 시스템끼리 직접 부르지 않고 사건을 알린다. */
export class Events {
  constructor() { this.map = new Map(); }
  on(name, fn) {
    if (!this.map.has(name)) this.map.set(name, []);
    this.map.get(name).push(fn);
    return () => this.off(name, fn);
  }
  off(name, fn) { const l = this.map.get(name); if (l) l.splice(l.indexOf(fn) >>> 0, 1); }
  emit(name, a, b) { const l = this.map.get(name); if (l) for (const fn of l.slice()) fn(a, b); }
}
