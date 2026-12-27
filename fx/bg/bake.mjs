// 구역 배경 굽기: node bake.mjs <구역 id> <a|b> <나올 png>. scripts/bake-bg.sh 가 부른다.
// 히든 구역은 원래 구역 그림을 바꿔 그린다 (OF). 보스 맵일 때는 globalThis.BOSS 가 있어 구역 파일이 바닥만 그린다.
import { png, W, hex, mix, clamp, rand, tileNoise, tileFbm, gray } from "./lib.js";
const OF = { rift_youkai: "youkai", rift_scifi: "scifi", rift_dragon: "dragon", rift_forest: "forest", high_shelf: "library" };
const [id, st, out] = process.argv.slice(2);
// 구역 보스 맵: node bake.mjs boss-<보스 id> a <png>. 구역의 바닥 위에 boss/<구역>.js 가 그 보스의 장소를 놓는다
const BZ = { kuroha: "youkai", tsuzura: "youkai", noel: "fantasy", mirabel: "fantasy", fa00: "scifi", cyan: "scifi", lyra: "temple", scarlet: "temple", elise: "clockwork", rivetta: "clockwork", valerie: "clockwork", shiori: "underworld", enju: "underworld", nefer: "desert", maite: "desert", hongran: "dokkaebi", meari: "dokkaebi", bulgasari: "dokkaebi", sigri: "aurora", skadi: "aurora", loki: "aurora", igna: "dragon", aurelia: "dragon", kriemhild: "dragon", astrea: "library", asmo: "library", silva: "forest", melissa: "forest" };
const boss = id.startsWith("boss-") ? id.slice(5) : "";
if (boss) globalThis.BOSS = boss;
const zone = await import(`./${boss ? BZ[boss] : OF[id] || id}.js`), { m, H, stages } = zone;
let S = stages[st];
if (boss) { const put = (await import(`./boss/${BZ[boss]}.js`)).default[boss]; S = st === "a" ? { ...stages.b, ...put(zone.kit) } : null; }
if (OF[id]) S = st === "a" ? variant(id, stages) : null;
if (S) png(out, m.render(S), W, H);

// 틈: 지도 위로 갈라진 금. 가운데는 텅 비고 가장자리가 빛난다. o: 금의 크기 s, 굵기 w, 빛 col, 속 void
function cracks(o) {
  const v = hex(o.void), cs = o.col.map(hex), nY = Math.round(H / o.s);
  return (c, x, sy) => {
    const wx = x + (tileNoise(x / 18, sy / 18, 0, Math.round(H / 18), 5) - 0.5) * 22, wy = sy + (tileNoise(x / 18, sy / 18, 0, Math.round(H / 18), 6) - 0.5) * 22;
    const d = Math.abs(tileNoise(wx / o.s, wy / o.s, 0, nY, o.seed) - 0.5), k = o.w * (0.4 + 1.2 * tileFbm(x / 90, sy / 96, 0, 20, o.seed + 3));
    if (d < k) return rand(x >> 1, sy >> 1, 7) > 0.994 ? cs[0] : v;
    if (d < k + 0.006) return cs[0]; if (d < k + 0.016) return mix(c, cs[1], 0.7); if (d < k + 0.04) return mix(c, cs[1], 0.3);
    return c;
  };
}
function variant(id, sg) {
  const lum = (c) => ((c & 255) * 0.3 + ((c >>> 8) & 255) * 0.59 + ((c >>> 16) & 255) * 0.11), tone = (a, b, k = 1) => (c) => { const l = clamp(lum(c) / 150 * k); return mix(hex(a), hex(b), Math.floor(l * 14 + 0.5) / 14); };
  const both = (f, g) => (c, ...r) => g(f(c, ...r) ?? c, ...r);
  const A = sg.a, B = sg.b;
  if (id === "rift_youkai") { const D = tone("#0c0810", "#807480", 1), W0 = tone("#120a14", "#785a68", 1.1); return { ...A, over: null, post: (c) => c, grade: (c, x, y) => cracks({ s: 120, w: 0.03, seed: 3, col: ["#b8889c", "#7c4a60"], void: "#08040a" })(mix(W0(c), D(c), 0.5), x, y) }; }
  if (id === "rift_scifi") { const T = tone("#08040a", "#8a4458", 1.3); return { ...B, grade: (c, x, y) => { let k = mix(T(c), c, 0.25); if (rand(Math.floor(x / 36), Math.floor(y / 12), 4) > 0.965) k = rand(x >> 1, y >> 1, 3) > 0.5 ? hex("#0a040c") : hex("#3a1424"); return cracks({ s: 150, w: 0.022, seed: 8, col: ["#c84460", "#742038"], void: "#050208" })(k, x, y); } }; }
  if (id === "rift_dragon") { const T = tone("#06030a", "#6a4a8c", 1.2); return { ...B, grade: (c, x, y) => cracks({ s: 170, w: 0.05, seed: 12, col: ["#c898ff", "#5a2c90"], void: "#040208" })(mix(T(c), c, 0.12), x, y) }; }
  if (id === "rift_forest") { const T = tone("#04050a", "#5c6490", 1.2); return { ...B, grade: (c, x, y) => cracks({ s: 140, w: 0.03, seed: 17, col: ["#b48cff", "#4a3488"], void: "#030308" })(mix(T(c), c, 0.12), x, y) }; }
  const T = tone("#070a20", "#c8a868", 1.05); return { ...B, grade: (c) => gray(mix(T(c), c, 0.55), 0.74, [1.02, 0.98, 1]) };
}
