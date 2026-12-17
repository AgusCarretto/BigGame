// Prueba el build web en WebKit (el motor de Safari) con la pantalla de un iPhone en horizontal y toques de verdad:
// carga, título, partida nueva, prólogo, creación, aldea, menú y mazmorra. Anota tiempos, memoria y capturas.
//
// ES UNA APROXIMACIÓN: WebKit de escritorio no tiene el límite de memoria de un iPhone (iOS cierra la pestaña mucho
// antes), ni la GPU, ni el audio (WebKit de Windows no trae Web Audio). Sirve para ver que la página y el juego
// arrancan y se juegan con toques, y para comparar memoria entre versiones.
//
// Uso (desde la raíz):
//   npm install --prefix tools/web            (la primera vez; después: npx --prefix tools/web playwright install webkit)
//   node tools/web/probar_iphone.js [carpeta del build] [carpeta de salida] [--motor webkit|chromium|chromium-iphone] [--sin-mazmorra]
// chromium-iphone: Chromium (con audio) que se presenta como iPhone, para ver lo que la página hace distinto en iOS.
// Por defecto prueba build/web y deja todo en build/prueba-iphone/. La mazmorra se alcanza con el menú de desarrollo,
// que esta prueba prende solo para sí (le agrega --dev a la configuración de la página que sirve; el build no cambia).
const path = require('path');
const fs = require('fs');
const http = require('http');
const { webkit, chromium, devices } = require('playwright');

const ROOT = path.resolve(__dirname, '../..');
const args = process.argv.slice(2);
const flag = (n) => args.includes(n);
const opt = (n, d) => { const i = args.indexOf(n); return i >= 0 ? args[i + 1] : d; };
const pos = args.filter((a, i) => !a.startsWith('--') && !(i > 0 && args[i - 1].startsWith('--motor')));
const BUILD = path.resolve(pos[0] || path.join(ROOT, 'build/web'));
const OUT = path.resolve(pos[1] || path.join(ROOT, 'build/prueba-iphone'));
const ENGINE = opt('--motor', 'webkit');
const DUNGEON = !flag('--sin-mazmorra');

const MIME = { '.html': 'text/html; charset=utf-8', '.js': 'text/javascript', '.wasm': 'application/wasm', '.pck': 'application/octet-stream', '.gz': 'application/gzip', '.png': 'image/png', '.ttf': 'font/ttf', '.json': 'application/json', '.webmanifest': 'application/manifest+json' };

function serve(root) {
  const server = http.createServer((req, res) => {
    const u = decodeURIComponent(new URL(req.url, 'http://x').pathname);
    const f = path.normalize(path.join(root, u === '/' ? 'index.html' : u));
    if (!f.startsWith(root) || !fs.existsSync(f) || !fs.statSync(f).isFile()) { res.writeHead(404).end(); return; }
    let body = fs.readFileSync(f);
    if (DUNGEON && f.endsWith('.html')) body = Buffer.from(body.toString('utf8').replace('"args":[]', '"args":["--","--dev"]'));
    res.writeHead(200, { 'Content-Type': MIME[path.extname(f)] || 'application/octet-stream', 'Cache-Control': 'no-store' });
    res.end(body);
  });
  return new Promise((ok) => server.listen(0, '127.0.0.1', () => ok(server)));
}

(async () => {
  fs.mkdirSync(OUT, { recursive: true });
  const server = await serve(BUILD);
  const url = `http://127.0.0.1:${server.address().port}/`;
  const browserType = ENGINE.startsWith('chromium') ? chromium : webkit;
  const device = ENGINE === 'chromium' ? devices['Pixel 7 landscape'] : devices['iPhone 13 landscape'];
  // Chromium: el Edge instalado (mismo motor que Chrome en Android), sin bajar otro navegador.
  const browser = await browserType.launch(ENGINE.startsWith('chromium') ? { channel: 'msedge' } : {});
  const ctx = await browser.newContext({ ...device });
  await ctx.addInitScript({ path: path.join(__dirname, 'medir.js') });
  const page = await ctx.newPage();
  const t0 = Date.now();
  const T = () => ((Date.now() - t0) / 1000).toFixed(1);
  const log = [];
  const say = (s) => { const l = `${T().padStart(6)} s  ${s}`; log.push(l); console.log(l); };
  page.on('console', (m) => { if (/^(ERROR|SCRIPT ERROR|USER ERROR)/.test(m.text()) || m.type() === 'error') log.push(`${T()} s  [consola] ${m.text().slice(0, 200)}`); });
  page.on('pageerror', (e) => say(`[error de página] ${e.message}`));
  const results = { motor: ENGINE, dispositivo: ENGINE === 'chromium' ? 'Pixel 7 horizontal' : 'iPhone 13 horizontal', pasos: [], memoria: {} };
  let ok = true;

  // Pasa de coordenadas del juego (640×360 ampliado, escala entera, centrado) a coordenadas de la página.
  async function at(bx, by) {
    return page.evaluate(([x, y]) => {
      const c = document.getElementById('canvas');
      const r = c.getBoundingClientRect();
      const W = c.width, H = c.height;
      const k = Math.max(1, Math.floor(Math.min(W / 640, H / 360)));
      const bw = Math.floor(W / k), bh = Math.floor(H / k);
      const vw = W / H > 640 / 360 ? Math.round(360 * W / H) : 640;
      const vh = W / H > 640 / 360 ? 360 : Math.round(640 * H / W);
      const ox = (W - Math.min(bw, vw) * k) / 2, oy = (H - Math.min(bh, vh) * k) / 2;
      const px = x < 0 ? Math.min(bw, vw) + x : x;
      return { x: r.left + (ox + px * k) * r.width / W, y: r.top + (oy + y * k) * r.height / H, vw: Math.min(bw, vw), vh: Math.min(bh, vh) };
    }, [bx, by]);
  }
  async function tap(bx, by, what) {
    const p = await at(bx, by);
    await page.touchscreen.tap(p.x, p.y);
    say(`toque: ${what} (${bx}, ${by})`);
  }
  // Menú del jugador → Opciones → 5 toques a la versión → menú de desarrollo.
  async function devMenu() {
    await tap(-36, 21, 'botón Menú');
    await page.waitForTimeout(1200);
    const v = await at(0, 0);
    await tap(v.vw / 2 - 237, 291, 'pestaña Opciones');
    await page.waitForTimeout(800);
    for (let i = 0; i < 5; i++) { await tap(v.vw / 2 + 237, 329, 'versión'); await page.waitForTimeout(150); }
    await page.waitForTimeout(900);
  }
  async function shot(name) { await page.screenshot({ path: path.join(OUT, name + '.png') }); }
  async function mem(label) {
    const m = await page.evaluate(() => ({ ...window.__mem, juego: window.bgDiag && window.bgDiag.mem }));
    const mb = (x) => Math.round((x / 1048576) * 10) / 10;
    results.memoria[label] = { wasm_mb: mb(m.wasm), wasm_max_mb: mb(m.wasmMax), texturas_gl_mb: mb(m.tex), texturas_gl_max_mb: mb(m.texMax), audio_mb: mb(m.audio), audio_copias_mb: mb(m.audioCopias || 0), juego: m.juego };
    say(`memoria ${label}: wasm ${mb(m.wasm)} MB, texturas GL ${mb(m.tex)} MB, audio ${mb(m.audio)} MB${m.audioRate ? ` a ${m.audioRate} Hz` : ''} (copias al sonar, acumulado: ${mb(m.audioCopias || 0)} MB)${m.juego ? `, juego ${JSON.stringify(m.juego)}` : ''}`);
  }
  async function until(fn, ms, what) {
    const end = Date.now() + ms;
    while (Date.now() < end) {
      if (await page.evaluate(fn).catch(() => false)) { say(`llegó: ${what}`); results.pasos.push({ paso: what, s: Number(T()) }); return true; }
      await page.waitForTimeout(200);
    }
    say(`NO llegó: ${what}`);
    results.pasos.push({ paso: what, s: null });
    ok = false;
    return false;
  }
  const step = (s) => `(() => { const d = window.bgDiag; return !!d && d.pasos.some((p) => p.endsWith(' ${s}')); })()`;
  const failed = () => page.evaluate(() => !document.getElementById('error').hidden && document.getElementById('error-texto').textContent);

  await page.goto(url);
  await page.waitForTimeout(700);
  await shot('01-carga');
  if (!(await until(step('juego:carga'), 60000, 'pantalla de carga del juego'))) { say('falla: ' + (await failed())); }
  await page.waitForTimeout(300);
  await shot('02-carga-juego');
  await until(step('juego:titulo'), 90000, 'título');
  results.segundos_hasta_titulo = results.pasos.find((p) => p.paso === 'título').s;
  await page.waitForTimeout(1500);
  await shot('03-titulo');
  await mem('titulo');

  await tap((await at(0, 0)).vw / 2, 207, 'Nueva partida');
  await until(step('juego:prologo'), 10000, 'prólogo');
  await page.waitForTimeout(2500);
  await shot('04-prologo');
  await mem('prologo');
  await tap(-54, 25, 'Saltar');
  await until(step('juego:lugar:casa'), 30000, 'casa (creación de personaje)');
  await page.waitForTimeout(2000);
  await shot('05-creacion');
  const v = await at(0, 0);
  const vw = v.vw;
  await tap(vw / 2 + 97, 286, '¡A la aventura!');
  await page.waitForTimeout(3500);
  await shot('06-despertar');
  // El despertar abre diálogos: se pasan con el botón de la opción (abajo a la derecha del cuadro).
  for (let i = 0; i < 14; i++) { await tap(vw / 2 + 170, 323, 'seguir diálogo'); await page.waitForTimeout(900); }
  await shot('07-casa');
  await tap(-36, 21, 'botón Menú');
  await page.waitForTimeout(1500);
  await shot('08-menu');
  await mem('casa');
  await tap(vw / 2 - 237, 291, 'pestaña Opciones');
  await page.waitForTimeout(900);
  await shot('09-opciones');
  if (DUNGEON) {
    for (let i = 0; i < 5; i++) { await tap(vw / 2 + 237, 329, 'versión (gesto oculto)'); await page.waitForTimeout(150); }
    await page.waitForTimeout(900);
    await shot('10-desarrollo');
    await tap(vw / 2, 66, 'Aldea');
    await until(step('juego:lugar:aldea'), 30000, 'aldea');
    await page.waitForTimeout(3000);
    await shot('11-aldea');
    await mem('aldea');
    await devMenu();
    await tap(vw / 2 - 147, 106, 'Piso 1');
    await until(step('juego:lugar:zona1_piso1'), 30000, 'mazmorra (piso 1)');
    await page.waitForTimeout(3000);
    await shot('12-mazmorra');
    await mem('mazmorra');
    await tap(-36, 21, 'botón Menú');
    await page.waitForTimeout(1200);
    await tap(vw / 2 - 237, 191, 'pestaña Mapa');
    await page.waitForTimeout(900);
    await shot('13-menu-mapa');
    await tap(vw / 2 + 283, 34, 'cerrar menú');
    await page.waitForTimeout(800);
    await shot('14-mazmorra');
  }

  const text = await failed();
  if (text) { say('cartel de error:\n' + text); ok = false; }
  fs.writeFileSync(path.join(OUT, 'resultado.json'), JSON.stringify(results, null, 2));
  fs.writeFileSync(path.join(OUT, 'registro.txt'), log.join('\n'));
  await browser.close();
  server.close();
  console.log(ok ? 'BIEN' : 'CON PROBLEMAS', '→', OUT);
  process.exit(ok ? 0 : 1);
})();
