// 구역 배경 공용 도구: 비스듬히 내려다본 지도(화면 y = 땅 y - 높이)를 세로로 이어지게 그린다. 도트·빛·노이즈는 pixelfx core.
import { clamp, rand, tileNoise, tileFbm, hex, mix, scale, createFrame, composite, noise2 } from "../core/index.js";
import { painterFor } from "../core/fx.js";
import zlib from "zlib"; import fs from "fs";
export { clamp, rand, tileNoise, tileFbm, hex, mix, scale };
export const W = 540;
const mod = (a, m) => ((a % m) + m) % m;
export const ramp = (l) => l.map(hex);
export class Map3 {
  constructor(H, sun = [-0.55, -0.38, 0.74]) {
    this.H = H; const n = W * H;
    this.z = new Float32Array(n).fill(-999); this.mat = new Uint8Array(n); this.nx = new Float32Array(n); this.ny = new Float32Array(n); this.nz = new Float32Array(n);
    this.u = new Float32Array(n); this.v = new Float32Array(n); this.add = new Float32Array(n);
    this.top = new Float32Array(n); this.f0 = new Float32Array(n).fill(999); this.f1 = new Float32Array(n).fill(-999);
    this.mats = []; this.lights = []; this.sun = sun;
  }
  material(m) { this.mats.push(m); return this.mats.length - 1; }
  plot(x, gy, z, m, nx, ny, nz, u, v, add = 0) {
    x |= 0; if (x < 0 || x >= W) return;
    const i = mod(Math.floor(gy - z), this.H) * W + x;
    if (z < this.z[i]) return;
    this.z[i] = z; this.mat[i] = m; this.nx[i] = nx; this.ny[i] = ny; this.nz[i] = nz; this.u[i] = u; this.v[i] = v; this.add[i] = add;
  }
  solid(x, gy, z0, z1, flo) {
    x |= 0; if (x < 0 || x >= W) return; const i = mod(Math.floor(gy), this.H) * W + x;
    if (flo) { this.f0[i] = Math.min(this.f0[i], z0); this.f1[i] = Math.max(this.f1[i], z1); } else if (z1 > this.top[i]) this.top[i] = z1;
  }
  box(x, y, w, d, z0, z1, mt, mf = mt, o = {}) {
    x = Math.round(x); y = Math.round(y); const add = o.add || 0;
    for (let a = 0; a < w; a++) {
      for (let b = 0; b < d; b++) { this.plot(x + a, y + b, z1, mt, 0, 0, 1, a, b, add); this.solid(x + a, y + b, z0, z1, o.float); }
      for (let z = z0; z < z1; z++) this.plot(x + a, y + d - 0.01, z, mf, 0, 1, 0, a, z1 - z, add);
    }
  }
  // 바닥이 다각형인 기둥 (점은 시계 방향)
  prism(pts, z0, z1, mt, mf = mt, o = {}) {
    let x0 = 1e9, x1 = -1e9, y0 = 1e9, y1 = -1e9; for (const [a, b] of pts) { x0 = Math.min(x0, a); x1 = Math.max(x1, a); y0 = Math.min(y0, b); y1 = Math.max(y1, b); }
    const ins = (x, y) => { let c = false; for (let i = 0, j = pts.length - 1; i < pts.length; j = i++) { const [xi, yi] = pts[i], [xj, yj] = pts[j]; if (yi > y !== yj > y && x < (xj - xi) * (y - yi) / (yj - yi) + xi) c = !c; } return c; };
    const tz = o.tz || (() => z1);
    for (let x = Math.floor(x0); x <= x1; x++) {
      let last = null;
      for (let y = Math.floor(y0); y <= y1; y++) if (ins(x + 0.5, y + 0.5)) { const t = tz(x, y); this.plot(x, y, t, mt, 0, 0, 1, x - x0, y - y0, o.add || 0); this.solid(x, y, z0, t, o.float); last = y; }
      else if (last !== null) { this._wall(x, last, z0, tz(x, last), mf, x - x0, o); last = null; }
      if (last !== null) this._wall(x, last, z0, tz(x, last), mf, x - x0, o);
    }
  }
  _wall(x, y, z0, z1, m, u, o) { for (let z = z0; z < z1; z++) this.plot(x, y + 0.99, z, m, o.wx || 0, 1, 0, u, z1 - z, o.add || 0); }
  cyl(cx, cy, r, z0, z1, m, o = {}) {
    const mt = o.top ?? m;
    for (let dx = -Math.ceil(r); dx <= r; dx++) {
      const h = Math.sqrt(Math.max(0, r * r - dx * dx)); if (h <= 0 && r > 1) continue;
      const cut = o.cut ? o.cut(dx) : 0, zt = z1 - cut;
      for (let b = -h; b <= h; b++) { this.plot(cx + dx, cy + b, zt, mt, 0, 0, 1, dx, b, o.add || 0); this.solid(cx + dx, cy + b, z0, zt, o.float); }
      for (let z = z0; z < zt; z++) this.plot(cx + dx, cy + h, z, m, dx / r, h / r, 0, dx, z1 - z, o.add || 0);
    }
  }
  blob(cx, cy, cz, r, m, o = {}) {
    const ry = r * (o.sy || 1), rz = r * (o.sz || 1);
    for (let dx = -Math.ceil(r); dx <= r; dx++) {
      const q = 1 - (dx * dx) / (r * r); if (q <= 0) continue;
      const lim = (ry + rz) * Math.sqrt(q);
      for (let s = -Math.ceil(lim); s <= lim; s++) { // s = 화면에서 가운데와의 차이: y = s + z
        const A = 1 / (ry * ry) + 1 / (rz * rz), B = s / (ry * ry), C = (s * s) / (ry * ry) - q, D = B * B - A * C; if (D < 0) continue;
        const z = (-B + Math.sqrt(D)) / A, y = s + z; if (o.clip && !o.clip(cx + dx, cy + y)) continue;
        this.plot(cx + dx, cy + y, cz + z, m, dx / r, y / ry, z / rz, cx + dx, cy + s - cz, o.add || 0);
      }
      const hy = ry * Math.sqrt(q);
      for (let y = -hy; y <= hy; y++) this.solid(cx + dx, cy + y, 0, cz + rz * Math.sqrt(Math.max(0, q - (y * y) / (ry * ry))) * 0.9, false);
    }
  }
  // 높이 함수로 된 면 (지붕, 언덕). fn 은 높이나 null
  field(x0, y0, x1, y1, fn, m, o = {}) {
    for (let x = Math.floor(x0); x < x1; x++) {
      let pz = null;
      for (let y = Math.floor(y0); y < y1; y++) {
        const z = fn(x, y); if (z === null || z === undefined) { pz = null; continue; }
        const zx = (fn(x + 1, y) ?? z) - (fn(x - 1, y) ?? z), zy = (fn(x, y + 1) ?? z) - (fn(x, y - 1) ?? z), l = Math.hypot(zx / 2, zy / 2, 1);
        const mm = typeof m === "function" ? m(x, y, z) : m;
        const lo = pz === null ? z : Math.min(z, pz);
        this.plot(x, y, z, mm, -zx / 2 / l, -zy / 2 / l, 1 / l, x - x0, y - y0, o.add || 0);
        if (pz !== null && pz > z) for (let q = z; q <= pz + 1; q++) this.plot(x, y, Math.min(q, pz), mm, -zx / 2 / l, -zy / 2 / l, 1 / l, x - x0, y - y0, o.add || 0);
        this.solid(x, y, o.z0 || 0, z, o.float); pz = z;
      }
    }
  }
  light(x, y, z, r, col, k = 1, halo = 0) { this.lights.push({ x, y, z, r, col: hex(col), k, halo }); }
  // 그늘: 해 쪽으로 걸어가며 막히는지 본다
  shadow(x, y, z) {
    const [lx, ly, lz] = this.sun, m = Math.max(Math.abs(lx), Math.abs(ly)), sx = lx / m, sy = ly / m, sz = lz / m;
    let px = x, py = y, pz = z + 1.5;
    for (let i = 0; i < 230; i++) {
      px += sx; py += sy; pz += sz; if (pz > 230 || px < 0 || px >= W) return 0;
      const j = mod(Math.floor(py), this.H) * W + (px | 0);
      if (this.top[j] > pz && i > 2) return 1; if (this.f1[j] > pz && this.f0[j] < pz && i > 2) return 1;
    }
    return 0;
  }
  render(st) {
    const { H } = this, f = createFrame(W, H), p = painterFor(f), out = new Uint32Array(W * H), S = this.sun;
    const amb = st.amb ?? 0.34, sunK = st.sun ?? 0.5, B = [0, 8, 2, 10, 12, 4, 14, 6, 3, 11, 1, 9, 15, 7, 13, 5];
    for (let sy = 0; sy < H; sy++) for (let sx = 0; sx < W; sx++) {
      const i = sy * W + sx, z = this.z[i], gy = sy + z, M = this.mats[this.mat[i]];
      const nx = this.nx[i], ny = this.ny[i], nz = this.nz[i];
      let L = amb + ny * 0.05 + nz * 0.06, nl = nx * S[0] + ny * S[1] + nz * S[2];
      const sh = nl > 0 ? this.shadow(sx, gy, z) : 1;
      if (!sh) L += nl * sunK;
      // 구석 그늘
      if (nz > 0.7) { let o = 0; for (const [a, b, w] of [[-3, 0, 1], [3, 0, 1], [0, -4, 1.4], [0, 3, 0.6], [-7, -4, 0.5], [6, -5, 0.5]]) { const x = sx + a; if (x < 0 || x >= W) continue; if (this.top[mod(Math.floor(gy + b), H) * W + x] > z + 4) o += w; } L -= o * 0.03; }
      if (M.tex) L += M.tex(this.u[i], this.v[i], sx, gy, z, nx, ny, nz) || 0;
      // 위 모서리 빛, 아래 뒤쪽 그늘
      const up = this.z[mod(sy - 1, H) * W + sx], lf = sx ? this.z[i - 1] : z, rt = sx < W - 1 ? this.z[i + 1] : z, dn = this.z[mod(sy + 1, H) * W + sx];
      if (!M.soft) { if (z - up > 7) L += sh ? 0.06 : 0.16; else if (z - lf > 9) L += sh ? 0.03 : 0.08; }
      if (rt - z > 9 || lf - z > 9 || dn - z > 9) L -= 0.1;
      L += this.add[i];
      const R = M.ramp, d = M.dither ? ((B[((sy & 3) << 2) | (sx & 3)] + 0.5) / 16 - 0.5) * M.dither : 0;
      let c = R[clamp(Math.floor((L + d) * R.length), 0, R.length - 1)];
      if (M.emit) c = R[clamp(Math.floor((M.emit(this.u[i], this.v[i], st) + d) * R.length), 0, R.length - 1)];
      // 가까운 불빛: 색을 단계로 섞는다
      if (!M.emit) for (const q of this.lights) {
        let dy = gy - q.y; if (dy > H / 2) dy -= H; else if (dy < -H / 2) dy += H; if (dy > q.r || dy < -q.r) continue;
        if (z > q.z + 22) continue; const dx = sx - q.x, dz = z - q.z, dd = Math.hypot(dx, dy, dz); if (dd > q.r) continue;
        const nd = dd < 1 ? 1 : clamp((-(dx * nx + dy * ny + dz * nz)) / dd * 0.7 + 0.45), a = (1 - dd / q.r) ** 1.4 * nd * q.k * (st.lamp ?? 1), s = Math.floor(a * 6 + 0.35 * ((B[((sy & 3) << 2) | (sx & 3)] + 0.5) / 16)) / 6;
        if (s > 0) c = mix(c, addc(c, q.col), clamp(s));
      }
      if (st.post) c = st.post(c, sx, sy, gy, z, M, this, i) ?? c;
      out[i] = c;
    }
    for (const q of this.lights) if (q.halo) for (const k of [-H, 0, H]) p.glow(q.x, q.y - q.z + k, q.halo, q.col, 0.32 * q.k * (st.lamp ?? 1));
    if (st.over) st.over(p, this, out);
    for (let i = 0; i < out.length; i++) {
      let c = out[i]; const F = f.color[i], g = f.light[i];
      if (F) c = mix(c, F | 0xff000000, (F >>> 24) / 255);
      if (g & 0xffffff) c = addq(c, g);
      out[i] = st.grade ? st.grade(c, i % W, (i / W) | 0) : c;
    }
    return out;
  }
}
const addc = (c, l) => { const f = (s) => Math.min(255, ((c >>> s) & 255) * 0.75 + ((l >>> s) & 255) * 0.42 + ((c >>> s) & 255) * ((l >>> s) & 255) / 255 * 0.9) | 0; return (255 << 24) | (f(16) << 16) | (f(8) << 8) | f(0); };
const addq = (c, g) => { const q = (v) => Math.floor(v / 10) * 10, f = (s) => Math.min(255, ((c >>> s) & 255) + q((g >>> s) & 255)) | 0; return (255 << 24) | (f(16) << 16) | (f(8) << 8) | f(0); };
export const gray = (c, k, t = [1, 1, 1]) => { const r = c & 255, g = (c >>> 8) & 255, b = (c >>> 16) & 255; return ((255 << 24) | (Math.min(255, b * k * t[2]) << 16) | (Math.min(255, g * k * t[1]) << 8) | Math.min(255, r * k * t[0])) >>> 0; };
// 잎 뭉치 무늬: 칸마다 하나씩 흩어진 점에서 왼쪽 위가 밝고 오른쪽 아래가 어둡다
export const tuft = (x, y, s, seed, H) => {
  const cy = Math.floor(y / s), cx = Math.floor(x / s), nY = Math.round(H / s); let bd = 9, r = 0;
  for (let j = -1; j <= 1; j++) for (let i = -1; i <= 1; i++) { const a = cx + i, b = cy + j, bb = mod(b, nY), px = (a + 0.2 + 0.6 * rand(a, bb, seed)) * s, py = (b + 0.2 + 0.6 * rand(a, bb, seed + 1)) * s, d = Math.hypot(x - px, y - py) / s; if (d < bd) { bd = d; r = (-(x - px) * 0.6 - (y - py)) / s + (rand(a, bb, seed + 2) - 0.5) * 0.7; } }
  return r;
};
export function png(file, px, w, h) {
  const raw = Buffer.alloc((w * 3 + 1) * h); for (let y = 0; y < h; y++) { for (let x = 0; x < w; x++) { const c = px[y * w + x], o = y * (w * 3 + 1) + 1 + x * 3; raw[o] = c & 255; raw[o + 1] = (c >>> 8) & 255; raw[o + 2] = (c >>> 16) & 255; } }
  const T = []; for (let n = 0; n < 256; n++) { let c = n; for (let k = 0; k < 8; k++) c = c & 1 ? 0xedb88320 ^ (c >>> 1) : c >>> 1; T[n] = c >>> 0; }
  const crc = (b) => { let c = 0xffffffff; for (const v of b) c = T[(c ^ v) & 255] ^ (c >>> 8); return (c ^ 0xffffffff) >>> 0; };
  const ch = (t, d) => { const b = Buffer.concat([Buffer.from(t), d]), l = Buffer.alloc(4), e = Buffer.alloc(4); l.writeUInt32BE(d.length); e.writeUInt32BE(crc(b)); return Buffer.concat([l, b, e]); };
  const hd = Buffer.alloc(13); hd.writeUInt32BE(w, 0); hd.writeUInt32BE(h, 4); hd[8] = 8; hd[9] = 2;
  fs.writeFileSync(file, Buffer.concat([Buffer.from([137, 80, 78, 71, 13, 10, 26, 10]), ch("IHDR", hd), ch("IDAT", zlib.deflateSync(raw, { level: 9 })), ch("IEND", Buffer.alloc(0))]));
}
export const TAU = Math.PI * 2;
// 옅은 안개: 낮은 곳일수록 짙다. amt 짙기, z1 이 높이 위로는 안개가 없다
export const fog = (H, col, amt, z1, o = {}) => { const k = hex(col); return (c, x, sy, gy, z) => { const n = tileFbm(x / (o.sx || 100), sy / 64, 0, Math.round(H / 64), o.seed || 77), t = clamp((n - (o.lo ?? 0.34)) * 2) * clamp(1 - (z - (o.z0 || 0)) / z1) * amt; return t > 0.03 ? mix(c, k, Math.floor(Math.min(t, 1) * 8 + 0.5) / 8) : c; }; };
export const seq = (...fs) => (c, ...r) => { for (const f of fs) c = f(c, ...r) ?? c; return c; };
// 바닥 채우기: fn(x, y) → [재질, 높이, 밝기 더하기]
Map3.prototype.ground = function (fn) { for (let y = 0; y < this.H; y++) for (let x = 0; x < W; x++) { const i = y * W + x, [mt, z = 0, add = 0] = fn(x, y); this.z[i] = z; this.nz[i] = 1; this.mat[i] = mt; this.u[i] = x; this.v[i] = y; this.add[i] = add; if (z < 0) this.top[i] = z; } };
// 두 점을 잇는 줄 (늘어짐 sag), 사이에 등을 단다
Map3.prototype.rope = function (x0, y0, z0, x1, y1, z1, sag, mt, every, fn) { const n = Math.ceil(Math.hypot(x1 - x0, y1 - y0)); for (let i = 0; i <= n; i++) { const t = i / n, x = x0 + (x1 - x0) * t, y = y0 + (y1 - y0) * t, z = z0 + (z1 - z0) * t - sag * 4 * t * (1 - t); this.box(x, y, 1, 2, z, z + 2, mt, mt, { float: true }); if (every && i % every === (every >> 1)) fn(x, y, z); } };
// 맞배·우진각 지붕: 가운데 (x, y), 반너비 hw, 반깊이 hd, 처마 높이 z, 높이 h
Map3.prototype.roof = function (x, y, hw, hd, z, h, mt, o = {}) { const hip = o.hip || 0, up = o.up ?? 6; this.field(x - hw, y - hd, x + hw + 1, y + hd + 1, (a, b) => { const dx = Math.abs(a - x) / hw, dy = Math.abs(b - y) / hd; if (dx > 1 || dy > 1) return null; let t = 1 - dy; if (hip) t = Math.min(t, (1 - dx) * hw / hip); return z + h * t ** (o.pow || 1.3) + dx ** 3 * up; }, mt, { float: true, z0: z - 2 }); if (o.ridge !== undefined) { const r = hw - hip * 0.9; this.box(x - r, y - 2, r * 2, 5, z + h - 3, z + h + 4, o.ridge, o.ridge, { float: true }); } };
// 격자로 흩어 놓기: 비어 있는 자리(둘레에 높은 것이 없는 곳)에만 fn(x, y, k)
Map3.prototype.scatter = function (seed, dx, dy, ok, fn, gap = 18, lim = 9) { let k = seed * 1000; const H = this.H, top = (a, b) => this.top[((b % H) + H) % H * W + clamp(a, 0, W - 1)]; for (let gy = 0; gy < H; gy += dy) for (let gx = 0; gx < W; gx += dx) { k++; const x = Math.floor(gx + dx * 0.8 * rand(k, 1)), y = Math.floor(gy + dy * 0.8 * rand(k, 2)); if (!ok(x, y, k)) continue; let hit = false; for (const [a, b] of [[0, 0], [gap, 0], [-gap, 0], [0, gap], [0, -gap], [gap, gap], [-gap, gap]]) if (top(x + a, y + b) > lim) hit = true; if (!hit) fn(x, y, k); } };
// 바닥에 무늬 찍기: fn(dx, dy, r) → 재질 | null
Map3.prototype.decal = function (cx, cy, r, z, fn, o = {}) { const k = o.k || 1; for (let b = -Math.ceil(r * k); b <= r * k; b++) for (let a = -r; a <= r; a++) { const q = fn(a, b / k, Math.hypot(a, b / k)); if (q !== null && q !== undefined) this.plot(cx + a, cy + b, z, q, 0, 0, 1, a, b / k, o.add || 0); } };
// 사슬: 두 점 사이에 고리를 번갈아 놓는다
Map3.prototype.chain = function (x0, y0, z0, x1, y1, z1, mt, r = 3, sag = 0) { const n = Math.max(1, Math.round(Math.hypot(x1 - x0, y1 - y0, z1 - z0) / (r * 1.7))); for (let i = 0; i <= n; i++) { const t = i / n, x = x0 + (x1 - x0) * t, y = y0 + (y1 - y0) * t, z = z0 + (z1 - z0) * t - sag * 4 * t * (1 - t); if (i % 2) this.blob(x, y, z, r * 0.62, mt, { sz: 1.3, sy: 1 }); else for (let a = 0; a < TAU; a += 0.5) this.blob(x + Math.cos(a) * r, y + Math.sin(a) * r * 0.8, z, r * 0.42, mt); } };
// 땅을 파낸 자리: fn(x, y) 가 참인 곳이 깊이 d 만큼 꺼진다. 위쪽 가장자리로 벽이 보인다
Map3.prototype.carve = function (x0, y0, x1, y1, fn, d, mt, wall) { for (let y = Math.floor(y0); y < y1; y++) for (let x = Math.max(0, Math.floor(x0)); x < Math.min(W, x1); x++) { if (!fn(x, y)) continue; const i = ((y % this.H) + this.H) % this.H * W + x; let k = 0; while (k < d && fn(x, y - k)) k++; const fl = k >= d; this.mat[i] = fl ? mt : wall; this.z[i] = fl ? -d : -k; this.nx[i] = 0; this.ny[i] = fl ? 0 : 1; this.nz[i] = fl ? 1 : 0; this.u[i] = x; this.v[i] = fl ? y - d : k; this.add[i] = 0; this.top[i] = -d; } };
