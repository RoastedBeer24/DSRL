#!/usr/bin/env node
/* DSRL 플레이테스트 도구: 게임을 헤드리스 Chromium으로 띄워 조작하고 스크린샷과 콘솔 오류를 모은다.
 *
 *   node playtest.cjs [--dir 폴더 | --url 주소] [--out 폴더] [--scale N] [--touch] "단계" "단계" ...
 *
 * 단계:
 *   wait:500           실제 시간으로 500ms 기다림
 *   advance:1000       window.__dsrl.advance(1000) 호출 (게임이 지원할 때, 고정 간격으로 시간을 넘김)
 *   down:ArrowLeft     키 누르기      up:ArrowLeft   키 떼기      press:KeyX  눌렀다 떼기
 *   drag:135,400,60,300  (x1,y1)에서 (x2,y2)로 드래그 (게임 좌표가 아닌 화면 CSS 픽셀)
 *   tap:135,400        한 번 누르기 (마우스)
 *   touch:135,400      손가락으로 한 번 누르기 (--touch 필요). 두 번 연달아 쓰면 더블탭
 *   shot:이름          스크린샷 저장 (out/이름.png)
 *   state              window.__dsrl.state() 결과를 출력 (게임이 지원할 때)
 *   eval:식            페이지에서 식을 실행하고 결과 출력
 */
const { chromium } = require('playwright');
const http = require('http'), fs = require('fs'), path = require('path');

const args = process.argv.slice(2);
const opt = { dir: null, url: null, out: 'playtest-out', scale: 1, touch: false, width: 270, height: 480 };
const steps = [];
for (let i = 0; i < args.length; i++) {
  const a = args[i];
  if (a === '--dir') opt.dir = args[++i];
  else if (a === '--url') opt.url = args[++i];
  else if (a === '--out') opt.out = args[++i];
  else if (a === '--scale') opt.scale = Number(args[++i]);
  else if (a === '--size') { const [w, h] = args[++i].split('x').map(Number); opt.width = w; opt.height = h; }
  else if (a === '--touch') opt.touch = true;
  else if (a === '--help' || a === '-h') { console.log(fs.readFileSync(__filename, 'utf8').split('*/')[0]); process.exit(0); }
  else steps.push(a);
}
if (!opt.dir && !opt.url) opt.dir = '.';

const MIME = { '.html': 'text/html', '.js': 'text/javascript', '.mjs': 'text/javascript', '.css': 'text/css',
  '.json': 'application/json', '.png': 'image/png', '.jpg': 'image/jpeg', '.gif': 'image/gif',
  '.svg': 'image/svg+xml', '.wav': 'audio/wav', '.mp3': 'audio/mpeg', '.ogg': 'audio/ogg' };

function serve(dir) {
  const root = path.resolve(dir);
  const srv = http.createServer((req, res) => {
    let p = decodeURIComponent(req.url.split('?')[0]);
    if (p.endsWith('/')) p += 'index.html';
    const f = path.join(root, p);
    if (!f.startsWith(root)) { res.writeHead(403); return res.end(); }
    fs.readFile(f, (e, buf) => {
      if (e) { res.writeHead(404); return res.end('not found'); }
      res.writeHead(200, { 'Content-Type': MIME[path.extname(f)] || 'application/octet-stream', 'Cache-Control': 'no-store' });
      res.end(buf);
    });
  });
  return new Promise(r => srv.listen(0, '127.0.0.1', () => r(srv)));
}

(async () => {
  let srv = null, url = opt.url;
  if (!url) { srv = await serve(opt.dir); url = `http://127.0.0.1:${srv.address().port}/`; }
  fs.mkdirSync(opt.out, { recursive: true });
  const browser = await chromium.launch();
  const page = await browser.newPage({ viewport: { width: opt.width, height: opt.height },
    deviceScaleFactor: opt.scale, hasTouch: opt.touch, isMobile: opt.touch });
  const problems = [];
  page.on('console', m => { if (m.type() === 'error') problems.push('console.error: ' + m.text()); });
  page.on('pageerror', e => problems.push('예외: ' + e.message));
  page.on('requestfailed', r => problems.push('요청 실패: ' + r.url()));
  page.on('response', r => { if (r.status() >= 400) problems.push(`HTTP ${r.status()}: ${r.url()}`); });
  await page.goto(url, { waitUntil: 'load' });
  const hook = await page.evaluate(() => ({ advance: !!(window.__dsrl && window.__dsrl.advance), state: !!(window.__dsrl && window.__dsrl.state) }));
  console.log(`열림: ${url} (${opt.width}x${opt.height}, 배율 ${opt.scale}) 훅: advance=${hook.advance} state=${hook.state}`);
  for (const s of steps) {
    const i = s.indexOf(':'), cmd = i < 0 ? s : s.slice(0, i), arg = i < 0 ? '' : s.slice(i + 1);
    if (cmd === 'wait') await page.waitForTimeout(Number(arg));
    else if (cmd === 'advance') {
      if (!hook.advance) { console.log('advance 훅이 없어 실제 시간으로 기다림'); await page.waitForTimeout(Number(arg)); }
      else await page.evaluate(ms => window.__dsrl.advance(ms), Number(arg));
    }
    else if (cmd === 'down') await page.keyboard.down(arg);
    else if (cmd === 'up') await page.keyboard.up(arg);
    else if (cmd === 'press') await page.keyboard.press(arg);
    else if (cmd === 'tap') { const [x, y] = arg.split(',').map(Number); await page.mouse.click(x, y); }
    else if (cmd === 'touch') { const [x, y] = arg.split(',').map(Number); await page.touchscreen.tap(x, y); }
    else if (cmd === 'drag') {
      const [x1, y1, x2, y2] = arg.split(',').map(Number);
      await page.mouse.move(x1, y1); await page.mouse.down();
      await page.mouse.move(x2, y2, { steps: 10 }); await page.mouse.up();
    }
    else if (cmd === 'shot') { const f = path.join(opt.out, (arg || 'shot') + '.png'); await page.screenshot({ path: f }); console.log('스크린샷:', f); }
    else if (cmd === 'state') console.log('상태:', JSON.stringify(hook.state ? await page.evaluate(() => window.__dsrl.state()) : null));
    else if (cmd === 'eval') console.log('결과:', JSON.stringify(await page.evaluate(arg)));
    else { console.error('모르는 단계:', s); process.exitCode = 2; }
  }
  await browser.close(); if (srv) srv.close();
  if (problems.length) { console.log(`문제 ${problems.length}건:`); for (const p of [...new Set(problems)]) console.log('  ' + p); process.exitCode = 1; }
  else console.log('콘솔 오류 없음');
})().catch(e => { console.error(e); process.exit(1); });
