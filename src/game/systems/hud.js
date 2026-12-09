// 플레이 화면 위의 표시: 체력, 점수, 구역, 버스트 게이지, 보스 체력, 구역 연출, 터치 버튼.
import { clamp } from '../../engine/util.js';
import { W, H, INTRO_TIME, PORTRAIT } from '../config.js';
import { BUTTONS } from '../controls.js';

export function drawHud(app, g, { live }) {
  const c = app.ctx, ui = app.ui, p = g.p, S = app.S, touch = app.input.touchSeen;
  for (let i = 0; i < p.maxHp; i++) c.drawImage(i < p.hp ? S.heart : S.heartEmpty, 5 + i * 13, 5);
  ui.text(String(g.score).padStart(7, '0'), touch ? W - 30 : W - 5, 4, { size: 9, align: 'right' });
  ui.text(g.isFinal ? '최종 구역' : `구역 ${g.zone + 1}/${g.zones}`, W / 2, 4, { size: 9, align: 'center', color: '#d8c8e8' });

  const full = p.gauge >= 100, gx = 62, gw = W - 124, gy = H - 9;
  c.fillStyle = '#08060c'; c.fillRect(gx - 1, gy - 1, gw + 2, 6);
  c.fillStyle = '#2a2444'; c.fillRect(gx, gy, gw, 4);
  c.fillStyle = full ? (Math.floor(g.time * 6) % 2 ? '#ffffff' : '#ff8ab8') : '#5fb4ff';
  c.fillRect(gx, gy, Math.round((gw * p.gauge) / 100), 4);

  if (g.boss) {
    const e = g.boss, bw = W - 20, n = e.def.phases.length;
    ui.text(e.def.title ? `${e.def.title}  ${e.def.name}` : e.def.name, 10, 18, { size: 9, color: '#ffe2b8' });
    c.fillStyle = '#08060c'; c.fillRect(9, 31, bw + 2, 6);
    c.fillStyle = '#4a1a2a'; c.fillRect(10, 32, bw, 4);
    c.fillStyle = '#ff5a6a'; c.fillRect(10, 32, Math.max(0, Math.round((bw * e.hp) / e.max)), 4);
    c.fillStyle = '#08060c';
    for (let i = 1; i < n; i++) c.fillRect(10 + Math.round((bw * i) / n), 32, 1, 4);
  }
  if (!live) return;

  if (full) ui.text(touch ? '버스트 준비 · 화면 두 번 누르기' : '버스트 준비 · X 키', W / 2, gy - 15, { size: 9, align: 'center', color: '#ffd0e4' });
  if (g.phase === 'intro') {
    const w = g.world;
    c.globalAlpha = clamp(Math.min(g.pt / 0.3, (INTRO_TIME - g.pt) / 0.3), 0, 1);
    // 구역 이름, 그 아래 초상화와 한마디
    ui.text(g.isFinal ? '최종 구역' : `구역 ${g.zone + 1}`, W / 2, 50, { size: 9, align: 'center', color: '#ffd24a' });
    ui.text(w.name, W / 2, 64, { size: 22, align: 'center' });
    const px = 8, py = 104, tx = px + PORTRAIT + 10;
    ui.framed(g.A.char.portraits[w.face] || g.A.char.portraits.base, px, py);
    ui.panel(tx - 4, py + 26, W - tx - 2, 78, '#ff8ab8');
    ui.text(g.char.name, tx + 2, py + 32, { size: 9, color: '#ff8ab8' });
    ui.text(ui.wrap(w.line, W - tx - 14), tx + 2, py + 48);
    c.globalAlpha = 1;
  } else if (g.phase === 'warn' && Math.floor(g.pt * 5) % 2 === 0) {
    ui.text('강한 기척이 다가온다…!', W / 2, 150, { align: 'center', color: '#ff8a7a' });
  } else if (g.phase === 'clear') {
    ui.text(g.isFinal ? '균열이 닫힌다…' : '구역 돌파!', W / 2, 180, { size: 22, align: 'center', color: '#ffe46a' });
  }
  if (touch) {
    for (const b of BUTTONS) {
      if (b.id === 'pause') { c.globalAlpha = 0.7; c.drawImage(S.pause, b.x - 4, b.y - 4); continue; }
      const on = b.id === 'focus' ? app.input.held('focus') : full;
      c.globalAlpha = on ? 0.9 : 0.4;
      if (b.id === 'burst') {
        // 버스트 버튼은 충전 표시를 겸한다: 게이지만큼 아래부터 차오른다
        const R = b.r - 3, top = R - Math.round((2 * R * p.gauge) / 100);
        c.fillStyle = full ? (Math.floor(g.time * 6) % 2 ? '#ffffff' : '#ff8ab8') : '#5fb4ff';
        c.globalAlpha = full ? 0.55 : 0.4;
        for (let y = Math.max(top, -R); y < R; y++) { const hw = Math.floor(Math.sqrt(R * R - (y + 0.5) * (y + 0.5))); c.fillRect(b.x - hw, b.y + y, hw * 2, 1); }
        c.globalAlpha = on ? 0.9 : 0.5;
      }
      c.drawImage(S.button, b.x - b.r - 1, b.y - b.r - 1);
      if (b.id === 'burst') {
        ui.text(b.label, b.x, b.y - 11, { size: 9, align: 'center', color: on ? '#ffe46a' : '#ffffff' });
        ui.text(full ? '준비!' : `${Math.floor(p.gauge)}%`, b.x, b.y + 1, { size: 9, align: 'center', color: on ? '#ffe46a' : '#d8e8ff' });
      } else ui.text(b.label, b.x, b.y - 6, { size: 9, align: 'center', color: on ? '#ffe46a' : '#ffffff' });
    }
    c.globalAlpha = 1;
  }
}
