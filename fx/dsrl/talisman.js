// 코하쿠의 유도 부적: 붉은 글씨가 적힌 종이 부적이 빛을 머금고 날아간다. 오른쪽을 향해 그리고, 게임에서 돌려 쓴다.
// '종이'로 읽혀야 한다: 또렷한 직사각형(14×6), 테두리, 붉은 글씨 획과 앞쪽 인장. 종이 자체가 빛나도록
// 가운데는 흰빛, 테두리는 따뜻한 연금빛, 둘레에 진짜 알파의 옅은 빛 테 한 칸. 뒤로 같은 모양의 잔상 두 겹이 진짜 알파로 옅어진다.
// 움직임: 빛 테의 은은한 맥동과 글씨를 따라 흐르는 밝은 띠 하나. 팔랑임으로 모양을 일그러뜨리지 않는다.
import { fit, WHITE } from "../../core/index.js";

export const meta = {
  name: "DSRL talisman", desc: "A glowing paper ofuda flying right: a crisp bright paper strip with a warm rim, red glyph strokes and a seal, a soft translucent halo and two fading afterimages. Seamless loop.",
  tags: ["dsrl", "projectile", "loop"],
  size: [72, 32], origin: [50, 16], density: 2, duration: 0.4, loop: true, fps: 20, bg: "dark",
  // 종이 그림자, 종이, 종이 밝은 면, 먹 테두리, 붉은 글씨, 빛
  options: { palette: ["#c9b48a", "#f4ead0", "#ffffff", "#5a3a2a", "#d8243c", "#ffd9a0"] },
};

const paint = (p, x0, y0, x1, y1, fn) => p.each(x0 * 2, y0 * 2, x1 * 2, y1 * 2, (x, y, sx, sy) => { const r = fn(x / 2, y / 2); if (r) p.blendPx(sx, sy, r[0], r[1]); });   // 2배 밀도: 좌표는 화면 px 그대로 쓰고 반 칸마다 칠한다

// 종이 칸: x -8 ~ 7, y -3 ~ 2 (칸 번호). 글씨: 세 획 + 점, 앞쪽에 인장
function glyph(x, y) {
  if (x === -5 || x === -2) return y >= -1 && y <= 0;          // 세로 획
  if (x === -4 || x === -1) return y === -2 + ((x + 5) % 2);    // 점
  if (x === 1) return y === -1 || y === 0 ? true : false;
  return false;
}

export function draw(p, t, o) {
  const C = fit(o.palette, 6), k = t / meta.duration, pulse = 0.5 - 0.5 * Math.cos(k * Math.PI * 2);
  const band = -8 + k * 16;                                      // 글씨를 따라 흐르는 밝은 띠
  paint(p, -25, -8, 11, 8, (fx, fy) => {
    const x = Math.floor(fx), y = Math.floor(fy);
    const inPaper = x >= -8 && x <= 7 && y >= -3 && y <= 2;
    if (inPaper) {
      const edge = x === -8 || x === 7 || y === -3 || y === 2;
      if (edge) return [C[5], 1];                                // 따뜻한 빛 테두리
      if (x >= 3 && x <= 5 && y >= -1 && y <= 0) return [x === 4 && y === -1 ? C[5] : C[4], 1];   // 인장
      if (glyph(x, y)) return [C[4], 1];
      const hl = Math.abs(x - band) < 1.2;
      return [hl || y === -2 ? WHITE : y === 1 ? C[1] : C[2], 1]; // 종이: 흰빛, 아래 줄만 살짝 어둡게
    }
    // 둘레 한 칸의 옅은 빛 테
    if (x >= -9 && x <= 8 && y >= -4 && y <= 3) {
      const corner = (x === -9 || x === 8) && (y === -4 || y === 3);
      if (!corner) return [C[5], 0.32 + 0.18 * pulse];
    }
    // 잔상 두 겹: 종이 높이 그대로 뒤로 밀린 자리, 진짜 알파
    if (y >= -3 && y <= 2) {
      if (x >= -14 && x <= -10) return [C[5], 0.28 * (x + 15) / 5];
      if (x >= -19 && x <= -16) return [C[5], 0.12 * (x + 20) / 4];
    }
  });
}
