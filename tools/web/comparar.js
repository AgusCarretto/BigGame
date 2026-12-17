// Compara dos builds web (por ejemplo, antes y después de un cambio) en el mismo navegador: cuánto se baja, cuánto
// tarda en verse el título y cuánta memoria usa al título. Sirve también con builds viejos (no necesita los pasos
// de la página propia: el título se reconoce porque la pantalla se aclara; la carga es oscura).
// Uso: node tools/web/comparar.js <build A> <build B> [--motor webkit|chromium|escritorio] [--veces 3] [--red 20]
//   --red N: limita la bajada a N Mbit/s con 40 ms de latencia, como un celular (solo Chromium y escritorio).
//   webkit: iPhone 13 horizontal · chromium: Pixel 7 horizontal (Android) · escritorio: Chromium de PC, 1280×720.
// Es una aproximación: corre en esta PC, con la red local y sin los límites de memoria de un celular.
const path = require('path');
const fs = require('fs');
const os = require('os');
const http = require('http');
const { webkit, chromium, devices } = require('playwright');
const { decode } = require('../arte/png.js');

const args = process.argv.slice(2);
const opt = (n, d) => { const i = args.indexOf(n); return i >= 0 ? args[i + 1] : d; };
const builds = args.filter((a, i) => !a.startsWith('--') && !(i > 0 && args[i - 1].startsWith('--')));
const MOTOR = opt('--motor', 'webkit');
const VECES = Number(opt('--veces', '3'));
const RED = Number(opt('--red', '0'));
const MIME = { '.html': 'text/html; charset=utf-8', '.js': 'text/javascript', '.wasm': 'application/wasm', '.png': 'image/png', '.ttf': 'font/ttf' };

function serve(root) {
  const stats = { bytes: 0 };
  const server = http.createServer((req, res) => {
    const u = decodeURIComponent(new URL(req.url, 'http://x').pathname);
    const f = path.normalize(path.join(root, u === '/' ? 'index.html' : u));
    if (!f.startsWith(root) || !fs.existsSync(f) || !fs.statSync(f).isFile()) { res.writeHead(404).end(); return; }
    const body = fs.readFileSync(f);
    stats.bytes += body.length;
    res.writeHead(200, { 'Content-Type': MIME[path.extname(f)] || 'application/octet-stream', 'Cache-Control': 'no-store' });
    res.end(body);
  });
  return new Promise((ok) => server.listen(0, '127.0.0.1', () => ok({ server, stats })));
}

async function once(root) {
  const { server, stats } = await serve(path.resolve(root));
  const type = MOTOR === 'webkit' ? webkit : chromium;
  // Chromium: el Edge instalado (mismo motor que Chrome en Android), sin bajar otro navegador.
  const browser = await type.launch(MOTOR === 'webkit' ? {} : { channel: 'msedge' });
  const device = MOTOR === 'webkit' ? devices['iPhone 13 landscape'] : MOTOR === 'chromium' ? devices['Pixel 7 landscape'] : { viewport: { width: 1280, height: 720 } };
  const ctx = await browser.newContext({ ...device });
  await ctx.addInitScript({ path: path.join(__dirname, 'medir.js') });
  const page = await ctx.newPage();
  if (RED && MOTOR !== 'webkit') {
    const cdp = await ctx.newCDPSession(page);
    await cdp.send('Network.enable');
    await cdp.send('Network.emulateNetworkConditions', { offline: false, latency: 40, downloadThroughput: (RED * 1e6) / 8, uploadThroughput: (RED * 1e6) / 8 });
  }
  const tmp = path.join(os.tmpdir(), `bg-comparar-${process.pid}.png`);
  const t0 = Date.now();
  await page.goto(`http://127.0.0.1:${server.address().port}/`);
  let title = null;
  while (Date.now() - t0 < 180000) {
    await page.screenshot({ path: tmp });
    const img = decode(tmp);
    let sum = 0;
    for (let i = 0; i < img.px.length; i += 4 * 97) sum += (img.px[i] + img.px[i + 1] + img.px[i + 2]) / 3;
    if (sum / (img.px.length / (4 * 97)) > 70) { title = (Date.now() - t0) / 1000; break; }
    await page.waitForTimeout(150);
  }
  await page.waitForTimeout(2000);
  const m = await page.evaluate(() => ({ ...window.__mem, js: performance.memory ? performance.memory.usedJSHeapSize : 0 }));
  await browser.close();
  server.close();
  fs.rmSync(tmp, { force: true });
  const mb = (x) => Math.round((x / 1048576) * 10) / 10;
  return { titulo_s: title, bajado_mb: mb(stats.bytes), wasm_mb: mb(m.wasm), texturas_gl_mb: mb(m.tex), texturas_gl_max_mb: mb(m.texMax), audio_mb: mb(m.audio), js_mb: mb(m.js) };
}

(async () => {
  const out = {};
  for (const b of builds) {
    const runs = [];
    for (let i = 0; i < VECES; i++) runs.push(await once(b));
    const med = (k) => { const v = runs.map((r) => r[k]).filter((x) => x != null).sort((a, c) => a - c); return v.length ? v[Math.floor(v.length / 2)] : null; };
    out[b] = Object.fromEntries(Object.keys(runs[0]).map((k) => [k, med(k)]));
    console.log(MOTOR + (RED ? ' ' + RED + ' Mbit/s' : ''), b, JSON.stringify(out[b]));
  }
})();
