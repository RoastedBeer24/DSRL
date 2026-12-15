// 시안(해커 소녀): 홀로그램 창 (2.0초. 게임이 sp 로 창 수명에 맞춘다).
// 0~0.6초: 왼쪽 위 귀퉁이에 빛점이 켜지고, 위 테와 왼쪽 테가 동시에 그어진 뒤 오른쪽·아래 테가 마저 닫힌다(테두리부터 열림).
//          제목 막대가 강조색으로 차오르고, 주사선이 위에서 아래로 훑으며 창 속을 옅게 채운다.
// 0.6~1.76초: 코드 줄이 위로 흐르고 아래 전송 막대가 강조색으로 차오른다(다 차는 순간 탄이 쏟아진다). 테가 가끔 색 분리로 지직인다.
// 1.76~2.0초: 브라운관이 꺼지듯 위아래로 접혀 가로줄 → 점 → 사라짐.
// 색: palette(창 테·글자, 어두운 → 밝은), accent(제목 막대·전송 막대). mode "error" 면 제목에 ! 표시와 붉은 줄무늬(시스템 다운의 오류 창).
import { fit, ease, WHITE, Rng } from "../../core/index.js";

export const meta = {
  name: "DSRL cyan hologram window", desc: "A hologram window: the frame traces itself from a corner, a title bar fills, code lines scroll while an upload bar fills, then it folds shut like a CRT turning off.",
  tags: ["dsrl", "scifi", "ui", "hologram", "one-shot"],
  size: [64, 48], origin: [32, 24], duration: 2.0, loop: false, fps: 30, bg: "dark",
  options: {
    palette: ["#042028", "#0c6a78", "#3ee8f0", "#b4fcff", "#ffffff"],
    accent: ["#2a0620", "#8a1a62", "#ff5fc8", "#ffc4ec", "#ffffff"],
    mode: "send", seed: 5,
  },
};

const HW = 26, HH = 18;          // 창 반 너비·반 높이
const OPEN = 0.6, CLOSE = 1.76, D = 2.0;

// 가로·세로 1px 선 (반투명)
const hl = (p, x0, x1, y, c, a) => { for (let x = Math.round(x0); x <= Math.round(x1); x++) p.blend(x, y, c, a); };
const vl = (p, x, y0, y1, c, a) => { for (let y = Math.round(y0); y <= Math.round(y1); y++) p.blend(x, y, c, a); };
// 반투명 네모 (망점 없이 진짜 알파)
const fr_ = (p, x, y, w, h, c, a) => { for (let j = 0; j < h; j++) for (let i = 0; i < w; i++) p.blend(Math.round(x) + i, Math.round(y) + j, c, a); };

export function draw(p, t, o) {
  const C = fit(o.palette, 5), A = fit(o.accent, 5), err = o.mode === "error";
  if (t >= D - 0.01) return;
  const fr = Math.floor(t * 30), Q = new Rng(o.seed * 31 + fr);

  // ── 닫힘: 위아래로 접혀 가로줄 → 점
  if (t >= CLOSE) {
    const k = (t - CLOSE) / (D - CLOSE);
    const hh = Math.max(0, HH * (1 - ease.inCubic(Math.min(1, k / 0.55))));
    const hw = k < 0.55 ? HW : HW * (1 - ease.inCubic((k - 0.55) / 0.45));
    if (hh >= 1) {
      fr_(p, -hw, -hh, hw * 2, hh * 2, C[1], 0.25);
      hl(p, -hw, hw, -hh, C[3], 0.9); hl(p, -hw, hw, hh, C[3], 0.9);
    }
    hl(p, -hw - 2, hw + 2, 0, WHITE, 0.95);
    hl(p, -hw - 3, hw + 3, -1, C[2], 0.45); hl(p, -hw - 3, hw + 3, 1, C[2], 0.45);
    if (k > 0.75) { p.disc(0, 0, 2.5 * (1 - k) / 0.25 + 0.5, WHITE, 0.9); }
    return;
  }

  // ── 열림: 테두리 긋기
  const s1 = ease.outCubic(Math.min(1, t / 0.22));               // 위·왼쪽 테
  const s2 = ease.outCubic(Math.min(1, Math.max(0, (t - 0.16) / 0.2)));   // 오른쪽·아래 테
  const opened = t >= 0.36;
  // 지직임: 열린 뒤 몇 프레임마다 테가 강조색·본색으로 1~2px 갈라진다 (색 분리)
  const jit = opened && t < CLOSE && (fr % 11 === 3 || fr % 17 === 8) ? (Q.next() < 0.5 ? 1 : 2) : 0;
  const fa = opened ? 0.95 : 1;
  const frame = (dx, c, a) => {
    hl(p, -HW + dx, -HW + 2 * HW * s1 + dx, -HH, c, a);
    vl(p, -HW + dx, -HH, -HH + 2 * HH * s1, c, a);
    if (s2 > 0) {
      vl(p, HW + dx, -HH, -HH + 2 * HH * s2, c, a);
      hl(p, -HW + dx, -HW + 2 * HW * s2 + dx, HH, c, a);
    }
  };
  if (jit) { frame(-jit, A[2], 0.75); frame(jit, C[2], 0.75); }
  frame(0, opened ? C[3] : WHITE, fa);
  // 테 바깥 1px 옅은 테 (홀로그램 두께)
  if (opened) {
    hl(p, -HW - 1, HW + 1, -HH - 1, C[2], 0.25); hl(p, -HW - 1, HW + 1, HH + 1, C[2], 0.25);
    vl(p, -HW - 1, -HH, HH, C[2], 0.25); vl(p, HW + 1, -HH, HH, C[2], 0.25);
  }
  // 긋는 끝의 빛점
  if (t < 0.38) {
    p.blend(-HW + 2 * HW * s1, -HH, WHITE, 1); p.blend(-HW, -HH + 2 * HH * s1, WHITE, 1);
    if (s2 > 0 && s2 < 1) { p.blend(HW, -HH + 2 * HH * s2, WHITE, 1); p.blend(-HW + 2 * HW * s2, HH, WHITE, 1); }
    if (t < 0.1) p.disc(-HW, -HH, 2.5 - t * 15, WHITE, 0.9);
  }
  // 귀퉁이 꺾쇠 (밝게)
  if (opened) for (const [sx, sy] of [[-1, -1], [1, -1], [-1, 1], [1, 1]]) {
    p.blend(sx * HW, sy * HH, WHITE, 1);
    p.blend(sx * (HW + 2), sy * HH, C[3], 0.8); p.blend(sx * HW, sy * (HH + 2), C[3], 0.8);
  }

  // 제목 막대: 왼쪽에서 차오른다
  const tb = ease.outQuad(Math.min(1, Math.max(0, (t - 0.28) / 0.16)));
  if (tb > 0) {
    const x1 = -HW + 1 + (2 * HW - 2) * tb;
    for (let y = -HH + 1; y <= -HH + 4; y++) hl(p, -HW + 1, x1, y, err && (y === -HH + 2) ? A[3] : A[2], y === -HH + 1 ? 0.95 : 0.7);
    if (tb >= 1) {
      // 단추 셋(오른쪽), 제목 글자 자리(왼쪽 짧은 막대)
      for (let i = 0; i < 3; i++) { p.blend(HW - 4 - i * 4, -HH + 2, i === 0 ? WHITE : A[4], 1); p.blend(HW - 4 - i * 4, -HH + 3, A[3], 0.9); }
      if (err) { vl(p, -HW + 4, -HH + 1, -HH + 2, WHITE, 1); p.blend(-HW + 4, -HH + 4, WHITE, 1); hl(p, -HW + 7, -HW + 16, -HH + 2, A[4], 0.9); }
      else { hl(p, -HW + 3, -HW + 12, -HH + 2, A[4], 0.9); hl(p, -HW + 3, -HW + 8, -HH + 3, A[3], 0.7); }
    }
  }

  // 창 속: 주사선이 훑으며 채운다
  const fill = ease.inOutQuad(Math.min(1, Math.max(0, (t - 0.34) / 0.26)));
  const fy = -HH + 5 + (2 * HH - 5) * fill;
  if (fill > 0) {
    fr_(p, -HW + 1, -HH + 5, 2 * HW - 1, fy - (-HH + 5), C[0], 0.6);
    // 옅은 가로 주사선 무늬 (두 줄마다)
    for (let y = -HH + 6; y < fy; y += 2) hl(p, -HW + 1, HW - 1, y, C[1], 0.12);
    if (fill < 1) { hl(p, -HW + 1, HW - 1, Math.round(fy), WHITE, 0.9); hl(p, -HW + 1, HW - 1, Math.round(fy) - 1, C[2], 0.4); }
  }

  // 내용: 코드 줄이 위로 흐른다 (열린 뒤)
  if (t >= OPEN - 0.04) {
    const scroll = Math.floor((t - OPEN) * 14);
    const top = -HH + 7, bot = HH - 8;
    for (let y = top; y <= bot; y += 3) {
      const li = Math.floor((y - top) / 3) + scroll, L = new Rng(o.seed * 101 + li * 7);
      let x = -HW + 3 + (L.next() < 0.3 ? 3 : 0);
      const end = HW - 4 - Math.floor(L.next() * 16);
      while (x < end) {
        const w = 2 + Math.floor(L.next() * 6);
        const hot = L.next() < 0.18;
        const col = err ? (hot ? WHITE : L.next() < 0.5 ? C[3] : C[2]) : (hot ? A[3] : L.next() < 0.5 ? C[3] : C[2]);
        const x2 = Math.min(end, x + w - 1);
        // 오류 창: 가운데 느낌표 둘레는 비운다
        if (!(err && y > -9 && y < 8 && x2 > -6 && x < 6)) hl(p, x, x2, y, col, hot ? 0.95 : 0.7);
        x += w + 1 + Math.floor(L.next() * 2);
      }
    }
    // 깜빡이는 글자 자리 표시(커서 칸)
    if (Math.floor(t * 4) % 2 === 0) { fr_(p, -HW + 3, bot + 1 - 3, 2, 3, WHITE, 0.9); }
    // 전송 막대: 바닥에서 강조색으로 차오른다
    const pk = Math.min(1, (t - OPEN) / (CLOSE - OPEN - 0.12));
    const by = HH - 4;
    hl(p, -HW + 3, HW - 3, by - 1, C[1], 0.6); hl(p, -HW + 3, HW - 3, by + 1, C[1], 0.6);
    p.blend(-HW + 2, by, C[2], 0.8); p.blend(HW - 2, by, C[2], 0.8);
    const bx = -HW + 3 + (2 * HW - 6) * Math.max(0, pk);
    if (pk > 0) hl(p, -HW + 3, bx, by, pk >= 1 && fr % 2 === 0 ? WHITE : A[2], 0.95);
    if (pk > 0 && pk < 1) p.blend(bx, by, WHITE, 1);
    if (err) {
      // 오류 창: 가운데 큰 느낌표가 깜빡인다
      if (fr % 8 < 5) { fr_(p, -1, -6, 3, 7, WHITE, 0.95); fr_(p, -1, 3, 3, 2, WHITE, 0.95); fr_(p, -2, -6, 5, 1, A[2], 0.6); }
    }
  }

  // 지직임 때 창 속 한 줄이 옆으로 밀린다 (보기용 찢김)
  if (jit && t >= OPEN) {
    const y = Math.round(Q.range(-HH + 6, HH - 6));
    hl(p, -HW + 1 + jit * 2, HW - 1 + jit * 2, y, A[2], 0.6);
    hl(p, -HW + 1 - jit * 2, HW - 1 - jit * 2, y + 1, C[2], 0.5);
  }
}
