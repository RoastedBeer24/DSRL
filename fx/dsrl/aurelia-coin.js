// 아우렐리아: 거울 금화 (반복 0.9초, 원점이 금화 가운데). 큰 금화가 세로축으로 돌며(첫 칸은 정면),
// 정면일 때 테두리 톱니와 가운데 루비, 둘레에 새긴 용 비늘 무늬가 보이고, 거울처럼 매끈한 면 위로 흰 빛줄기가 비스듬히 훑고 지나간다.
// 옆으로 서면 두께(옆면)가 띠로 보인다. 색: palette(금, 어두운 → 밝은), gem(루비)
import { fit, WHITE, TAU, clamp } from "../../core/index.js";
import { hd } from "./lib/hd.js";

export const meta = {
  name: "DSRL aurelia mirror coin", desc: "A large mirror-polished gold coin spinning on its vertical axis: milled rim, a ruby in the center, engraved scales around it, a white glint sweeping across the face; edge-on it shows its thickness.",
  tags: ["dsrl", "gold", "prop", "loop"],
  size: [52, 52], density: 2, origin: [26, 26], duration: 0.9, loop: true, fps: 20, bg: "dark",
  options: {
    palette: ["#4a2a04", "#8a5a0c", "#d09a1c", "#ffd24a", "#fff4c0"],
    gem: ["#5a0618", "#e8203e", "#ffb0c0"],
  },
};

export function draw(p, t, o) {
  p = hd(p);
  const C = fit(o.palette, 5), G = fit(o.gem, 3), R = 10;
  const ph = (t / meta.duration) * TAU;
  const cw = Math.cos(ph), sx = Math.abs(cw), w = Math.max(1.2, R * sx), face = cw >= 0;
  const thick = 2.2 * Math.sqrt(1 - sx * sx);          // 옆면 두께가 보이는 만큼
  const side = Math.sin(ph) >= 0 ? 1 : -1;
  // 옆면 (두께): 면 뒤쪽으로 어두운 금 띠
  if (thick > 0.3) {
    for (let y = -R; y <= R; y++) {
      const hw = w * Math.sqrt(Math.max(0, 1 - (y / R) ** 2));
      for (let k = 0; k <= thick; k++) p.blend(side * (hw + k) , y, k < thick - 0.5 ? C[1] : C[0], 1);
    }
  }
  // 면
  for (let y = -R; y <= R; y++) for (let x = -Math.ceil(w); x <= Math.ceil(w); x++) {
    const u = x / w, v = y / R, d = Math.hypot(u, v);
    if (d > 1) continue;
    const rr = d * R;
    let c;
    if (rr > R - 1.0) c = C[0];                                     // 바깥 테
    else if (rr > R - 2.4) c = ((Math.floor(Math.atan2(v, u) * 8) & 1) ? C[3] : C[2]);   // 톱니 테
    else if (rr > R - 3.2) c = C[1];                                 // 안쪽 홈
    else {
      // 비늘 무늬 + 빛 받는 쪽(왼쪽 위)이 밝다
      const sc = (Math.floor((u * 3 + 3) + (Math.floor(v * 3 + 3) & 1) * 0.5) + Math.floor(v * 3 + 3)) & 1;
      const lit = -(u * 0.6 + v * 0.8);
      c = lit > 0.25 ? C[4] : lit > -0.2 ? C[3] : C[2];
      if (sc && rr > 3.2 && face) c = lit > 0.1 ? C[3] : C[2];
    }
    p.blend(x, y, c, 1);
  }
  // 가운데 루비 (정면일 때만)
  if (face && sx > 0.35) {
    const gw = Math.max(1, 3.6 * sx);
    for (let y = -4; y <= 4; y++) for (let x = -Math.ceil(gw); x <= Math.ceil(gw); x++) {
      const ax = Math.abs(x / gw), ay = Math.abs(y / 3.6);
      const d = Math.max(ax, ay, (ax + ay) / 1.45);
      if (d > 1.0) continue;
      let c = d > 0.72 ? G[0] : (x + y < -1 ? G[2] : G[1]);
      if (x === -1 && y === -2) c = WHITE;
      p.blend(x, y, c, 1);
    }
    p.light(0, 0, G[1], 0.35);
  }
  // 거울 빛줄기: 비스듬한 흰 띠가 면을 훑는다
  const sw = ((ph / Math.PI + 0.5) % 1) * 2.2 - 0.6;   // 면이 정면일 때 가운데를 지난다 (-0.6 .. 1.6)
  for (let y = -R; y <= R; y++) for (let x = -Math.ceil(w); x <= Math.ceil(w); x++) {
    const u = x / w, v = y / R;
    if (Math.hypot(u, v) > 0.86) continue;
    const band = Math.abs((u * 0.7 - v * 0.7) - (sw * 2 - 1));
    if (band < 0.12) p.blend(x, y, WHITE, 0.9);
    else if (band < 0.24) p.blend(x, y, C[4], 0.6);
  }
  // 가장자리 반짝임
  const tw = 0.5 + 0.5 * Math.sin(ph * 2);
  p.light(-w * 0.6, -R * 0.6, C[4], 0.3 + 0.3 * tw);
  if (tw > 0.85) { p.blend(-Math.round(w * 0.6), -7, WHITE, 1); p.blend(-Math.round(w * 0.6) - 1, -7, C[4], 0.7); p.blend(-Math.round(w * 0.6), -8, C[4], 0.7); }
}
