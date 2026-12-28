// 구르는 톱니(태엽 공중 도시 구역 환경): 이가 굵은 황동 톱니바퀴 한 장. 게임이 돌려 그린다(빛은 위에서 오지 않고 둘레가 고르게 밝다).
import { clamp, mix, hex, TAU } from "../../core/index.js";
import { hd } from "./lib/hd.js";
export const meta = {
  name: "DSRL env cog", desc: "A heavy brass cog wheel with ten blunt teeth, five spokes, rivets and a red-hot rim, rotated by the game.",
  tags: ["dsrl", "env"], size: [96, 96], density: 2, origin: [48, 48], duration: 0.05, loop: true, fps: 20, bg: "dark", options: {},
};
const B = ["#2a1608", "#6e3e14", "#b87428", "#f0b84c", "#fff0b0"].map(hex), H = hex("#ff6a2a");
export function draw(p) {
  p = hd(p);
  p.each(-23, -23, 23, 23, (x, y, sx, sy) => {
    const d = Math.hypot(x, y), a = Math.atan2(y, x), q = Math.abs(((a / TAU * 10 + 10) % 1) - 0.5), R = 17.6 + 4.2 * clamp((0.27 - q) * 14);
    if (d > R) return;
    const sq = Math.abs(((a / TAU * 5 + 5) % 1) - 0.5) * TAU / 5 * d;   // 살까지 거리
    let c;
    if (d > 12.2) c = R - d < 1 ? B[0] : R - d < 2.1 ? mix(H, B[4], 0.35) : d < 13.2 ? B[0] : d < 14.4 ? B[4] : mix(B[2], B[3], 0.5 + 0.5 * Math.sin(a * 10));
    else if (d < 6.2) c = d < 1.9 ? B[0] : d < 2.8 ? B[4] : d > 5.3 ? B[1] : B[3];
    else if (sq < 2) c = sq < 0.8 ? B[3] : B[1];
    else return;
    p.blendPx(sx, sy, c, 1);
  });
  for (let i = 0; i < 10; i++) { const a = (i + 0.5) * TAU / 10; p.disc(Math.cos(a) * 15.4, Math.sin(a) * 15.4, 1.1, B[0], 1); p.disc(Math.cos(a) * 15.3 - 0.2, Math.sin(a) * 15.3 - 0.2, 0.55, B[4], 1); }
}
