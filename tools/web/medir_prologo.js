// Mide el prólogo en el build web (R3.10b): cuánto pasa entre el toque en "Nueva partida" y la primera imagen, entre
// un plano y el siguiente, y el cuadro más largo (el tiempo más largo sin que nada se mueva en pantalla).
// Edge (Chromium) con la pantalla de un iPhone 13 en horizontal, red lenta y CPU frenada (como un celular).
//
// Uso (desde la raíz): node tools/web/medir_prologo.js [carpeta del build] [salida.json] [--red kbps] [--cpu N] [--veces N] [--espera s] [--despues s]
//   Por defecto: build/web, build/medir-prologo.json, 4000 kbit/s con 150 ms de latencia, CPU 4 veces más lenta, 1 vez.
// Los pasos los avisa el juego (core/web_shell.gd → window.bgPaso): "prologo" al tocar Nueva partida y, desde R3.10b,
// "prologo:N" cuando el plano N empieza a verse. El cuadro más largo sale de requestAnimationFrame (Godot dibuja en él).
const path = require('path');
const fs = require('fs');
const http = require('http');
const { chromium, devices } = require('playwright');

const ROOT = path.resolve(__dirname, '../..');
const args = process.argv.slice(2);
const opt = (n, d) => { const i = args.indexOf(n); return i >= 0 ? args[i + 1] : d; };
const pos = args.filter((a, i) => !a.startsWith('--') && !(i > 0 && args[i - 1].startsWith('--')));
const BUILD = path.resolve(pos[0] || path.join(ROOT, 'build/web'));
const OUT = path.resolve(pos[1] || path.join(ROOT, 'build/medir-prologo.json'));
const KBPS = +opt('--red', 4000);
const CPU = +opt('--cpu', 4);
const TIMES = +opt('--veces', 1);
const WAIT = +opt('--espera', 70);
// R3.11b: segundos que sigue grabando después de llegar a la casa (armar Main, la casa y la creación de personaje).
const AFTER = +opt('--despues', 0);
const MIME = { '.html': 'text/html; charset=utf-8', '.js': 'text/javascript', '.wasm': 'application/wasm', '.png': 'image/png', '.ttf': 'font/ttf', '.gz': 'application/gzip' };

function serve(root) {
  const server = http.createServer((req, res) => {
    const u = decodeURIComponent(new URL(req.url, 'http://x').pathname);
    const f = path.normalize(path.join(root, u === '/' ? 'index.html' : u));
    if (!f.startsWith(root) || !fs.existsSync(f) || !fs.statSync(f).isFile()) { res.writeHead(404).end(); return; }
    res.writeHead(200, { 'Content-Type': MIME[path.extname(f)] || 'application/octet-stream', 'Cache-Control': 'no-store' });
    res.end(fs.readFileSync(f));
  });
  return new Promise((ok) => server.listen(0, '127.0.0.1', () => ok(server)));
}

// Corre en la página antes que nada: anota cada cuadro y cada paso del juego con performance.now().
function hooks() {
  window.__cuadros = [];
  window.__pasos = [];
  const loop = (t) => { window.__cuadros.push(t); requestAnimationFrame(loop); };
  requestAnimationFrame(loop);
  let real = null;
  Object.defineProperty(window, 'bgPaso', {
    configurable: true,
    get() { return (p, m) => { window.__pasos.push([p, performance.now()]); return real && real(p, m); }; },
    set(f) { real = f; },
  });
}

async function once(url, n) {
  const browser = await chromium.launch({ channel: 'msedge' });
  const ctx = await browser.newContext({ ...devices['iPhone 13 landscape'], locale: 'es-AR' });
  await ctx.addInitScript(hooks);
  const page = await ctx.newPage();
  const cdp = await ctx.newCDPSession(page);
  await cdp.send('Network.enable');
  await cdp.send('Network.emulateNetworkConditions', { offline: false, latency: 150, downloadThroughput: (KBPS * 1000) / 8, uploadThroughput: (KBPS * 250) / 8 });
  await page.goto(url);
  // La carga se mide sin frenar la CPU (si no, el wasm tarda minutos en compilar); el prólogo, frenado.
  await page.waitForFunction(() => window.__pasos.some((p) => p[0] === 'titulo'), null, { timeout: 240000 });
  await page.waitForTimeout(2500);
  await cdp.send('Emulation.setCPUThrottlingRate', { rate: CPU });
  await page.waitForTimeout(1000);
  // "Nueva partida": el primer botón del título sin partida (centro en y = 198 del juego de 640×360).
  const at = await page.evaluate(() => {
    const c = document.getElementById('canvas');
    const r = c.getBoundingClientRect();
    const W = c.width, H = c.height;
    const k = Math.max(1, Math.floor(Math.min(W / 640, H / 360)));
    const vw = W / H > 640 / 360 ? Math.round(360 * W / H) : 640;
    const bw = Math.min(Math.floor(W / k), vw), bh = Math.min(Math.floor(H / k), 360);
    const ox = (W - bw * k) / 2, oy = (H - bh * k) / 2;
    return { x: r.left + (ox + (bw / 2) * k) * r.width / W, y: r.top + (oy + 198 * k) * r.height / H };
  });
  const tap = await page.evaluate(() => performance.now());
  await page.touchscreen.tap(at.x, at.y);
  // Hasta que termina el prólogo (Main arranca: paso "lugar:..." o "creacion") o --espera segundos (70).
  await page.waitForFunction(() => window.__pasos.some((p) => /^(lugar|casa|creacion|main)/.test(p[0])), null, { timeout: WAIT * 1000 }).catch(() => {});
  if (AFTER > 0) await page.waitForTimeout(AFTER * 1000);
  const data = await page.evaluate(() => ({ cuadros: window.__cuadros, pasos: window.__pasos, fin: performance.now() }));
  await page.screenshot({ path: OUT.replace(/\.json$/, `-${n}.png`) });
  await browser.close();
  const steps = data.pasos.filter((p) => p[1] >= tap);
  const frames = data.cuadros.filter((t) => t >= tap && t <= data.fin);
  let worst = 0, worstAt = 0;
  for (let i = 1; i < frames.length; i++) if (frames[i] - frames[i - 1] > worst) { worst = frames[i] - frames[i - 1]; worstAt = frames[i - 1] - tap; }
  const gaps = [];
  for (let i = 1; i < frames.length; i++) if (frames[i] - frames[i - 1] > 250) gaps.push({ desde_s: +((frames[i - 1] - tap) / 1000).toFixed(2), ms: Math.round(frames[i] - frames[i - 1]) });
  const s = (t) => +((t - tap) / 1000).toFixed(2);
  return {
    red_kbps: KBPS, cpu: CPU,
    pasos: steps.map((p) => ({ paso: p[0], s: s(p[1]) })),
    cuadro_mas_largo_ms: Math.round(worst), cuadro_mas_largo_en_s: +(worstAt / 1000).toFixed(2),
    medido_s: s(data.fin),
    cuadros_de_mas_de_250_ms: gaps,
    fps_medio: frames.length > 1 ? +((frames.length - 1) / ((frames[frames.length - 1] - frames[0]) / 1000)).toFixed(1) : 0,
  };
}

(async () => {
  const server = await serve(BUILD);
  const url = `http://127.0.0.1:${server.address().port}/`;
  const runs = [];
  for (let n = 1; n <= TIMES; n++) {
    const r = await once(url, n);
    runs.push(r);
    console.log(JSON.stringify(r, null, 1));
  }
  fs.mkdirSync(path.dirname(OUT), { recursive: true });
  fs.writeFileSync(OUT, JSON.stringify({ build: path.relative(ROOT, BUILD), corridas: runs }, null, 1));
  server.close();
})();
