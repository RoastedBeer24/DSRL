/** 브라우저 저장소 래퍼. 저장소를 못 쓰는 환경에서도 게임이 멈추지 않게 한다. */
export function createSave(prefix) {
  return {
    get(key, fallback) {
      try { const v = localStorage.getItem(prefix + key); return v === null ? fallback : JSON.parse(v); } catch (e) { return fallback; }
    },
    set(key, value) {
      try { localStorage.setItem(prefix + key, JSON.stringify(value)); } catch (e) { /* 무시 */ }
    },
  };
}
