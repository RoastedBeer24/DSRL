// 코하쿠의 유도 부적: 붉은 글씨가 적힌 흰 종이 부적이 팔랑이며 날아간다. 오른쪽을 향해 그리고, 게임에서 돌려 쓴다.
// 불꽃이 아니라 '종이'로 읽혀야 한다: 또렷한 직사각형, 테두리, 붉은 글씨와 인장. 빛은 옅은 잔상만 둔다.
import { fit, TAU } from "../../core/index.js";

export const meta = {
  name: "DSRL talisman", desc: "A paper ofuda talisman flying right: cream paper strip with red brush glyphs and a seal, fluttering, with a faint afterimage. Seamless loop.",
  tags: ["dsrl", "projectile", "loop"],
  size: [36, 16], origin: [25, 8], duration: 0.4, loop: true, fps: 20, bg: "dark",
  // 종이 그림자, 종이, 종이 밝은 면, 먹 테두리, 붉은 글씨, 잔상 빛
  options: { palette: ["#c9b48a", "#f4ead0", "#ffffff", "#5a3a2a", "#d8243c", "#ffd9a0"] },
};

export function draw(p, t, o) {
  const C = fit(o.palette, 6), ph = (t / meta.duration) * TAU;
  // 바람결: 종이 뒤로 짧은 선 두 줄만 남긴다 (불꽃처럼 보이지 않게 가늘고 짧게)
  const w = Math.floor((t / meta.duration) * 4) % 2;
  p.rect(-14 - w, -2, 5, 1, C[5]); p.rect(-12 + w, 1, 3, 1, C[5]);
  // 종이 본체 (길이 14, 폭 6). 칸마다 위아래로 살짝 물결쳐 팔랑인다
  for (let x = -7; x <= 6; x++) {
    const y = Math.round(Math.sin(ph + x * 0.5) * 0.7 * (x < 0 ? 1 : 0.4));   // 꼬리 쪽이 더 많이 흔들린다
    p.px(x, y - 3, C[3]); p.px(x, y + 2, C[3]);                 // 위아래 테두리
    for (let v = -2; v <= 1; v++) p.px(x, y + v, v === 1 ? C[0] : v === -2 ? C[2] : C[1]);
    // 붉은 글씨: 세로 획과 점을 번갈아
    if (x >= -5 && x <= 1) {
      const k = (x + 5) % 3;
      if (k === 0) { p.px(x, y - 1, C[4]); p.px(x, y, C[4]); }
      else if (k === 1) p.px(x, y - 2 + ((x + 5) % 2), C[4]);
    }
    // 앞쪽의 붉은 인장
    if (x >= 3 && x <= 5) { p.px(x, y - 1, C[4]); p.px(x, y, C[4]); }
    if (x === 4) p.px(x, y - 1, C[2]);
  }
  const yl = Math.round(Math.sin(ph - 3.5) * 0.7), yr = Math.round(Math.sin(ph + 3) * 0.28);
  for (let v = -3; v <= 2; v++) { p.px(-8, yl + v, C[3]); p.px(7, yr + v, C[3]); }   // 양 끝 테두리
}
