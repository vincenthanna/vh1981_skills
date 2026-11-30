'use strict';
// Run through check-figures.sh, which installs playwright-core and sets NODE_PATH.
// Stops each animated figure (.flow, .steps, .build) at every frame through the
// template's window.__figs hook, screenshots it, and checks what a person would
// look for in those screenshots (techreport/reference/animation-resources.md §5).
const { chromium } = require('playwright-core');
const fs = require('fs');
const http = require('http');
const os = require('os');
const path = require('path');

const arg = process.argv[2];
const isUrl = /^https?:\/\//.test(arg);
let url = arg;   // 로컬 파일이면 main 이 띄운 임시 서버 주소로 바꾼다
const stem = path.basename(isUrl ? new URL(arg).pathname : arg).replace(/\.html?$/, '') || 'report';
const out = path.resolve(process.argv[3] || path.join(os.tmpdir(), 'figcheck-' + stem));
const WIDTHS = [400, 1280];
const MAX_STEPS = 12;       // animation-resources.md §2
const MIN_LABEL_PX = 8;     // 휴대폰 폭에서 이보다 작은 그림 글자는 읽기 어렵다
// 한글 글꼴이 없는 서버에서도 글자가 네모로 찍히지 않게, 보고서 글꼴 목록에 있는
// "Noto Sans KR" 이름으로 serve_devlog 가 쓰는 번들 글꼴(Pretendard 부분집합)을 건다.
const FONT_FILE = path.join(__dirname, 'fonts', 'KBSans-Variable.woff2');
const FONT_CSS = fs.existsSync(FONT_FILE)
  ? '@font-face{font-family:"Noto Sans KR";font-weight:45 930;src:local("Noto Sans KR"),url(data:font/woff2;base64,'
    + fs.readFileSync(FONT_FILE).toString('base64') + ') format("woff2")}'
  : '';

const problems = {};
const warnings = {};
const add = (bag, key, v) => { (bag[key] = bag[key] || []).push(v); };

function findBrowser() {
  if (process.env.CHROME_PATH) return process.env.CHROME_PATH;
  const base = process.env.PLAYWRIGHT_BROWSERS_PATH || path.join(os.homedir(), '.cache', 'ms-playwright');
  const cands = [];
  let dirs = [];
  try { dirs = fs.readdirSync(base); } catch (e) { /* no playwright browsers */ }
  const rev = (pre) => dirs.filter((d) => d.startsWith(pre))
    .sort((a, b) => +b.split('-').pop() - +a.split('-').pop());
  for (const d of rev('chromium-')) {
    cands.push(path.join(base, d, 'chrome-linux64', 'chrome'), path.join(base, d, 'chrome-linux', 'chrome'));
  }
  for (const d of rev('chromium_headless_shell-')) {
    cands.push(path.join(base, d, 'chrome-headless-shell-linux64', 'chrome-headless-shell'),
      path.join(base, d, 'chrome-linux', 'headless_shell'));
  }
  cands.push('/usr/bin/google-chrome', '/usr/bin/chromium', '/usr/bin/chromium-browser');
  return cands.find((p) => fs.existsSync(p));
}

async function open(browser, opts) {
  const ctx = await browser.newContext({ viewport: { width: opts.width, height: 900 },
    reducedMotion: opts.reduce ? 'reduce' : 'no-preference', javaScriptEnabled: opts.js !== false });
  const page = await ctx.newPage();
  const errors = [];
  page.on('pageerror', (e) => errors.push(e.message));
  page.on('console', (m) => { if (m.type() === 'error' && !/^Failed to load resource/.test(m.text())) errors.push(m.text()); });
  page.on('response', (r) => { if (r.status() >= 400 && !/\/favicon\.ico$/.test(r.url())) errors.push(r.status() + ' ' + r.url().replace(/^http:\/\/127\.0\.0\.1:\d+\//, '')); });
  // 글꼴은 문서 응답에 직접 넣는다. addStyleTag 는 JS 를 끈 페이지에서 멈춘다.
  // 로컬 파일은 serveLocal 이 넣고, 원격 주소만 여기서 넣는다.
  if (FONT_CSS && isUrl) {
    await page.route((u) => u.href === page.url() || u.href === url, async (route) => {
      if (route.request().resourceType() !== 'document') return route.continue();
      const res = await route.fetch();
      const html = withFont(await res.text());
      return route.fulfill({ response: res, body: html, headers: { ...res.headers(), 'content-type': 'text/html; charset=utf-8' } });
    });
  }
  await page.goto(url, { waitUntil: 'load' });
  await page.evaluate(() => document.fonts.ready);
  const figs = await page.evaluate(() => {
    const hooks = window.__figs || [];
    return [...document.querySelectorAll('.flow, .steps, .build')].map((box, i) => {
      box.setAttribute('data-figcheck', String(i));
      const h = hooks.find((f) => f.box === box);
      return { id: box.id || 'fig' + (i + 1), sel: `[data-figcheck="${i}"]`,
        kind: ['flow', 'steps', 'build'].find((c) => box.classList.contains(c)),
        n: h ? h.n : 0, stepMode: h ? h.stepMode : false };
    });
  });
  return { ctx, page, errors, figs };
}

// Let rAF-driven frames draw, then jump CSS transitions to their end.
async function settle(page) {
  await page.evaluate(() => new Promise((r) => requestAnimationFrame(() => requestAnimationFrame(r))));
  await page.evaluate(() => document.getAnimations().forEach((a) => {
    try { if (a.effect && a.effect.getComputedTiming().iterations !== Infinity) a.finish(); } catch (e) { /* ignore */ }
  }));
}

const HIDE_NAV = '.pl-nav{visibility:hidden !important}';

// Things in the final frame a reader would notice: labels cut off by the
// figure's edge, labels on top of each other, labels too small to read.
function labelCheck(sel) {
  const box = document.querySelector(sel);
  const res = { clipped: [], overlap: [], minPx: Infinity };
  const opacity = (el) => { let o = 1; for (let e = el; e && e !== box; e = e.parentElement) o *= +getComputedStyle(e).opacity; return o; };
  box.querySelectorAll('svg').forEach((svg) => {
    const sr = svg.getBoundingClientRect();
    const vb = svg.viewBox && svg.viewBox.baseVal;
    const scale = vb && vb.width ? sr.width / vb.width : 1;
    const texts = [...svg.querySelectorAll('text')]
      .filter((t) => t.textContent.trim() && opacity(t) > 0.05 && getComputedStyle(t).display !== 'none');
    const rs = texts.map((t) => t.getBoundingClientRect());
    texts.forEach((t, i) => {
      const r = rs[i];
      const name = t.textContent.trim().slice(0, 30);
      if (r.left < sr.left - 1 || r.right > sr.right + 1 || r.top < sr.top - 1 || r.bottom > sr.bottom + 1) res.clipped.push(name);
      res.minPx = Math.min(res.minPx, parseFloat(getComputedStyle(t).fontSize) * scale);
      for (let j = i + 1; j < texts.length; j++) {
        const q = rs[j];
        const w = Math.min(r.right, q.right) - Math.max(r.left, q.left);
        const h = Math.min(r.bottom, q.bottom) - Math.max(r.top, q.top);
        if (w > 0 && h > 0 && w * h > 0.3 * Math.min(r.width * r.height, q.width * q.height)) {
          res.overlap.push(name + ' / ' + texts[j].textContent.trim().slice(0, 30));
        }
      }
    });
  });
  if (res.minPx === Infinity) res.minPx = null;
  return res;
}

// Parts that must be fully visible when nothing animates (reduced motion, no JS).
function finalState(sel) {
  const box = document.querySelector(sel);
  const bad = [];
  const shown = (el) => {
    for (let e = el; e && e !== box.parentElement; e = e.parentElement) {
      const s = getComputedStyle(e);
      if (s.display === 'none' || s.visibility === 'hidden' || +s.opacity < 0.95) return false;
    }
    return true;
  };
  box.querySelectorAll('g[data-step], .fl-val').forEach((el) => {
    if (!shown(el)) bad.push((el.dataset.step ? 'data-step=' + el.dataset.step : '.fl-val') + ' "' + el.textContent.trim().slice(0, 20) + '"');
  });
  return bad;
}

function pageFinal() {
  const bad = [];
  document.querySelectorAll('.gw[data-w]').forEach((el) => { if (el.getAttribute('width') !== el.dataset.w) bad.push('.gw width ' + el.getAttribute('width') + ' ≠ ' + el.dataset.w); });
  document.querySelectorAll('.dr[data-len]').forEach((el) => { if (parseFloat(el.style.strokeDashoffset || '0') > 0.5) bad.push('.dr 선이 덜 그려짐'); });
  document.querySelectorAll('.cu[data-to]').forEach((el) => { if (el.textContent.trim() !== el.dataset.to) bad.push('.cu ' + el.textContent.trim() + ' ≠ ' + el.dataset.to); });
  return bad;
}

function overflow() {
  const W = document.documentElement.clientWidth;
  const sw = document.documentElement.scrollWidth;
  if (sw <= W + 1) return null;
  const els = [];
  for (const el of document.body.querySelectorAll('*')) {
    if (el.parentElement && el.parentElement.closest('.tw, .svgwrap, pre')) continue;
    if (el.getBoundingClientRect().right > W + 1) {
      els.push(el.tagName.toLowerCase() + (el.id ? '#' + el.id : typeof el.className === 'string' && el.className ? '.' + el.className.split(' ')[0] : ''));
      if (els.length >= 5) break;
    }
  }
  return `scrollWidth ${sw} > ${W}: ${els.join(', ')}`;
}

function withFont(html) {
  return FONT_CSS ? html.replace(/<head[^>]*>|^/i, (m) => m + '<style>' + FONT_CSS + '</style>') : html;
}

// 보고서가 있는 디렉터리를 127.0.0.1 의 빈 포트로 잠깐 연다. file:// 는 응답을 고칠 수 없다.
function serveLocal(file) {
  const root = path.dirname(file);
  const types = { '.html': 'text/html; charset=utf-8', '.htm': 'text/html; charset=utf-8', '.svg': 'image/svg+xml',
    '.png': 'image/png', '.jpg': 'image/jpeg', '.jpeg': 'image/jpeg', '.gif': 'image/gif', '.webp': 'image/webp',
    '.css': 'text/css', '.js': 'text/javascript', '.json': 'application/json', '.woff2': 'font/woff2' };
  const server = http.createServer((req, res) => {
    const p = path.join(root, decodeURIComponent(new URL(req.url, 'http://x').pathname));
    if (!p.startsWith(root + path.sep)) { res.writeHead(403); return res.end(); }
    fs.readFile(p, (err, buf) => {
      if (err) { res.writeHead(404); return res.end(); }
      const ext = path.extname(p).toLowerCase();
      res.writeHead(200, { 'content-type': types[ext] || 'application/octet-stream' });
      res.end(/^\.html?$/.test(ext) ? withFont(buf.toString('utf8')) : buf);
    });
  });
  return new Promise((ok) => server.listen(0, '127.0.0.1', () => ok(server)));
}

async function main() {
  let server = null;
  if (!isUrl) {
    const file = path.resolve(arg);
    if (!fs.existsSync(file)) {
      console.log(JSON.stringify({ ok: null, skipped: '파일이 없다: ' + file }));
      return 2;
    }
    server = await serveLocal(file);
    url = `http://127.0.0.1:${server.address().port}/${encodeURIComponent(path.basename(file))}`;
  }
  const exe = findBrowser();
  if (!exe) {
    console.log(JSON.stringify({ ok: null, skipped: 'Chromium 을 찾지 못했다. CHROME_PATH 로 지정하거나 npx playwright install chromium' }));
    return 2;
  }
  fs.rmSync(out, { recursive: true, force: true });
  const browser = await chromium.launch({ executablePath: exe, args: ['--no-sandbox'] });
  const shots = {};   // id -> { kind, n, stepMode, w400: [], w1280: [], reduced, nojs }
  const errs = new Set();
  try {
    for (const width of WIDTHS) {
      const { ctx, page, errors, figs } = await open(browser, { width });
      const dir = path.join(out, 'w' + width);
      fs.mkdirSync(dir, { recursive: true });
      const ov = await page.evaluate(overflow);
      if (ov) problems['overflow_' + width] = ov;
      if (width === WIDTHS[0]) {
        const inf = await page.evaluate(() => document.getAnimations()
          .filter((a) => a.effect && a.effect.getComputedTiming().iterations === Infinity)
          .map((a) => (a.animationName || 'animation') + ' on ' + ((a.effect.target && (a.effect.target.id || a.effect.target.getAttribute('class'))) || '?')));
        if (inf.length) warnings.infinite_animation = [...new Set(inf)].slice(0, 5);
        if (!figs.length) warnings.no_figures = '흐름·단계·누적 도식이 없다';
      }
      for (const f of figs) {
        const s = shots[f.id] = shots[f.id] || { kind: f.kind, n: f.n, stepMode: f.stepMode, w400: [], w1280: [] };
        const loc = page.locator(f.sel);
        await loc.scrollIntoViewIfNeeded();
        await page.waitForTimeout(500);   // 화면에 들어오면 한 번 자동 재생된다. 그것이 시작된 뒤 멈춘다
        if (!f.n) {
          // 재생기 훅이 없는 옛 보고서: 다음 버튼이 있으면 눌러 가며 찍고, 없으면 그림이 멈출 때까지 기다려 한 장 찍는다
          const next = loc.locator('.pl-nav [data-d="1"]');
          const shoot = async (k) => { await settle(page); const p = path.join(dir, `${f.id}-${k}.png`); const buf = await loc.screenshot({ path: p, style: HIDE_NAV }); s['w' + width].push(p); return buf; };
          if (await next.count()) {
            await shoot(1);
            for (let k = 2; k <= 20 && await next.isEnabled(); k++) { await next.click(); await shoot(k); }
          } else {
            let last = await shoot(1);
            for (let t = 0; t < 9; t++) {
              await page.waitForTimeout(1000);
              const cur = await loc.screenshot({ style: HIDE_NAV });
              if (cur.equals(last)) break;
              last = cur;
            }
            s['w' + width].pop();
            await shoot(1);
          }
          if (width === WIDTHS[0]) add(warnings, 'no_player_hook', `${f.id}: 재생기 훅이 없다(옛 템플릿이거나 JS 오류). ${await next.count() ? '다음 버튼으로 넘기며' : '움직임이 멈춘 뒤 한 장만'} 찍었고 단계 비교 검사는 건너뛰었다`);
          continue;
        }
        if (width === WIDTHS[0] && f.n > MAX_STEPS) add(warnings, 'too_many_steps', `${f.id}: ${f.n}단계(${MAX_STEPS} 이하 권장, 넘으면 그림을 나눈다)`);
        const nav = await page.evaluate((sel) => {
          const b = document.querySelector(sel);
          return { replay: !!b.querySelector('.pl-nav [data-d="0"]'), prev: !!b.querySelector('.pl-nav [data-d="-1"]'), next: !!b.querySelector('.pl-nav [data-d="1"]') };
        }, f.sel);
        if (width === WIDTHS[0] && (!nav.replay || (f.stepMode && !(nav.prev && nav.next)))) {
          add(problems, 'missing_buttons', `${f.id}: ${!nav.replay ? '다시 보기 버튼 없음' : '단계 모드인데 이전/다음 버튼 없음'}`);
        }
        let prev = null;
        for (let k = 0; k < f.n; k++) {
          await page.evaluate(([sel, k]) => window.__figs.find((x) => x.box === document.querySelector(sel)).go(k), [f.sel, k]);
          await settle(page);
          const p = path.join(dir, `${f.id}-${k + 1}.png`);
          const buf = await loc.screenshot({ path: p, style: HIDE_NAV });
          if (prev && buf.equals(prev)) add(problems, 'frame_unchanged', `${f.id} ${k}→${k + 1}단계 (${width}px): 단계가 넘어가도 그림이 같다`);
          prev = buf;
          s['w' + width].push(p);
        }
        const lab = await page.evaluate(labelCheck, f.sel);
        lab.clipped.forEach((t) => add(problems, 'label_clipped', `${f.id} (${width}px): "${t}" 이 그림 밖으로 나간다`));
        lab.overlap.forEach((t) => add(warnings, 'label_overlap', `${f.id} (${width}px): ${t}`));
        if (width === WIDTHS[0] && lab.minPx !== null && lab.minPx < MIN_LABEL_PX) {
          add(warnings, 'labels_small_400', `${f.id}: 가장 작은 글자 ${lab.minPx.toFixed(1)}px (${MIN_LABEL_PX}px 미만)`);
        }
      }
      errors.forEach((e) => errs.add(e));
      await ctx.close();
    }

    for (const mode of ['reduced', 'nojs']) {
      const { ctx, page, errors, figs } = await open(browser, { width: 1280, reduce: mode === 'reduced', js: mode !== 'nojs' });
      const dir = path.join(out, mode);
      fs.mkdirSync(dir, { recursive: true });
      const key = mode === 'reduced' ? 'reduced_not_final' : 'nojs_incomplete';
      for (const f of figs) {
        const loc = page.locator(f.sel);
        await loc.scrollIntoViewIfNeeded();
        if (mode === 'reduced') { await page.waitForTimeout(300); await settle(page); }
        if (f.kind !== 'steps' || mode === 'nojs') {
          (await page.evaluate(finalState, f.sel)).forEach((b) => add(problems, key, `${f.id}: ${b} 가 보이지 않는다`));
        }
        const p = path.join(dir, f.id + '.png');
        await loc.screenshot({ path: p });
        if (shots[f.id]) shots[f.id][mode] = p;
      }
      if (mode === 'reduced') {
        await page.evaluate(() => window.scrollTo(0, document.body.scrollHeight));
        await page.waitForTimeout(300);
        (await page.evaluate(pageFinal)).forEach((b) => add(problems, key, b));
      }
      if (mode === 'nojs') (await page.evaluate(pageFinal)).forEach((b) => add(problems, key, b));
      errors.forEach((e) => errs.add(e));
      await ctx.close();
    }
    if (errs.size) problems.page_errors = [...errs].slice(0, 10);

    // Contact sheet: every frame of every figure on one page, then one PNG of it.
    const rel = (p) => path.relative(out, p).split(path.sep).join('/');
    const esc = (t) => String(t).replace(/[&<>"]/g, (c) => ({ '&': '&amp;', '<': '&lt;', '>': '&gt;', '"': '&quot;' }[c]));
    // items: [경로, 아래 글] 쌍. 단계 줄은 아래 글이 단계 번호다
    const row = (label, items) => items.length ? `<div class="row"><b>${esc(label)}</b>${items.map(([p, cap]) => `<figure><img src="${rel(p)}"><figcaption>${esc(cap)}</figcaption></figure>`).join('')}</div>` : '';
    const steps = (ps) => (ps || []).map((p, i) => [p, ps.length > 1 ? (i + 1) + '단계' : '']);
    const body = Object.entries(shots).map(([id, s]) => `<section><h2>${esc(id)} <small>${s.kind}, ${s.n || '?'}단계${s.stepMode ? ', 단계 모드' : ''}</small></h2>` +
      row('1280px', steps(s.w1280)) + row('400px', steps(s.w400)) +
      row('정적 화면', [[s.reduced, '움직임 줄이기'], [s.nojs, 'JS 끔']].filter((x) => x[0])) + '</section>').join('');
    const sheet = path.join(out, 'index.html');
    fs.writeFileSync(sheet, `<!doctype html><meta charset="utf-8"><title>${esc(stem)} 그림 단계 모음</title>
<style>${FONT_CSS}body{font:14px "Noto Sans KR",sans-serif;margin:16px;background:#fff;color:#222}h2{font-size:16px;margin:24px 0 8px}small{color:#777;font-weight:normal}
.row{display:flex;flex-wrap:wrap;gap:8px;align-items:flex-start;margin:6px 0}.row>b{width:110px;flex:none;font-size:12px;color:#555}
figure{margin:0}img{max-width:360px;border:1px solid #ccc;display:block}figcaption{font-size:11px;color:#777;text-align:center}</style>
<h1>${esc(stem)} 그림 단계 모음</h1>${body || '<p>그림이 없다.</p>'}`);
    const ctx = await browser.newContext({ viewport: { width: 1600, height: 900 } });
    const pg = await ctx.newPage();
    await pg.goto('file://' + sheet, { waitUntil: 'load' });
    await pg.evaluate(() => document.fonts.ready);
    await pg.screenshot({ path: path.join(out, 'contact-sheet.png'), fullPage: true });
    await ctx.close();
  } finally {
    await browser.close();
    if (server) server.close();
  }

  const ok = !Object.keys(problems).length;
  console.log(JSON.stringify({ ok, problems, warnings, info: {
    out, contact_sheet: path.join(out, 'contact-sheet.png'), browser: exe,
    figures: Object.entries(shots).map(([id, s]) => ({ id, kind: s.kind, frames: s.n, step_mode: s.stepMode })),
  } }, null, 1));
  return ok ? 0 : 1;
}

main().then((c) => process.exit(c), (e) => {
  console.log(JSON.stringify({ ok: null, skipped: 'check-figures 실행 오류: ' + (e && e.message ? e.message.split('\n')[0] : e) }));
  process.exit(2);
});
