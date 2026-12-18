// Voz en off PROVISORIA del prólogo (R3.10b), con Piper (TTS local, MIT). Piper solo se usa para generar los audios:
// no va dentro del juego.
//
// Lee el guion de i18n/textos.csv: claves PROLOGUE_<plano>_<frase> (cada una, un subtítulo y un tramo de voz).
// Para cada idioma:
//   1. Piper dice cada frase por separado (así se sabe exactamente cuándo empieza y termina cada subtítulo);
//   2. se recorta el silencio de las puntas, se iguala el volumen entre idiomas y se arma una sola narración, mono a
//      22 050 Hz, con cada plano de PLANE_MIN a PLANE_MAX s: la voz entra a LEAD s del corte, con una pausa corta
//      después de una coma y una más larga después de un punto;
//   3. escribe assets/voz/prologo_<idioma>.wav y data/prologo_tiempos.json (planos y frases, en segundos).
// Si un plano no entra en PLANE_MAX s, falla: hay que acortar el texto (o bajar SPEED).
//
//   node tools/voz/generar.js
//   después: godot --headless --path . --import
//
// Piper y las voces se bajan aparte a %LOCALAPPDATA%\piper (docs/decisiones-region.md, hito 0.5; docs/decisiones-r3.10.md):
//   bin/piper/piper.exe                    https://github.com/rhasspy/piper/releases/tag/2023.11.14-2 (MIT)
//   voces/en_US-ljspeech-high.onnx(.json)  dataset LJ Speech, dominio público
//   voces/es_MX-ald-medium.onnx(.json)     dataset Ald (español de México), Unlicense (dominio público)
// Las fichas .onnx.json nuevas traen fonemas de dos letras ("aɪ") que este Piper no lee; al español no le sirven y
// el script los saca de la copia local antes de usarla. Variable PIPER_DIR para usar otra carpeta.
const fs = require('fs'), os = require('os'), path = require('path'), { spawnSync } = require('child_process');
const ROOT = path.resolve(__dirname, '../..');
const DIR = process.env.PIPER_DIR || path.join(process.env.LOCALAPPDATA || '', 'piper');
const EXE = path.join(DIR, 'bin', 'piper', 'piper.exe');
const VOCES = { es: 'es_MX-ald-medium', en: 'en_US-ljspeech-high' };
// Velocidad de cada voz (length_scale de Piper: más de 1 es más lento). Narración pausada, sin arrastrar.
const SPEED = { es: 1.08, en: 1.1 };
// R3.11a: sin ruido en la duración de los fonemas (noise_w de Piper), los tiempos salen iguales en cada corrida.
const NOISE_W = 0;
const RATE = 22050;
const LEAD = 0.5;          // de la entrada del plano a la primera palabra
const PAUSE_COMMA = 0.22;  // entre dos frases de una misma oración
const PAUSE_STOP = 0.5;    // después de un punto
const TAIL = 0.9;          // de la última palabra al corte siguiente
const PLANE_MIN = 7.0;
const PLANE_MAX = 8.5;
const TARGET_RMS = 0.12;   // volumen igual en los dos idiomas (con tope de pico en -1 dBFS)

function parseCsv(text) {
  const rows = []; let row = [], cell = '', q = false;
  for (let i = 0; i < text.length; i++) {
    const c = text[i];
    if (q) { if (c === '"' && text[i + 1] === '"') { cell += '"'; i++; } else if (c === '"') q = false; else cell += c; }
    else if (c === '"') q = true;
    else if (c === ',') { row.push(cell); cell = ''; }
    else if (c === '\n') { row.push(cell.replace(/\r$/, '')); rows.push(row); row = []; cell = ''; }
    else cell += c;
  }
  if (cell || row.length) { row.push(cell); rows.push(row); }
  return rows;
}

// WAV PCM 16 bits → muestras en [-1, 1] (mono: si viniera en estéreo, se mezcla).
function readWav(file) {
  const b = fs.readFileSync(file);
  let off = 12, fmt = null, data = null;
  while (off + 8 <= b.length) {
    const id = b.toString('ascii', off, off + 4), size = b.readUInt32LE(off + 4);
    if (id === 'fmt ') fmt = { ch: b.readUInt16LE(off + 10), rate: b.readUInt32LE(off + 12), bits: b.readUInt16LE(off + 22) };
    if (id === 'data') data = b.subarray(off + 8, off + 8 + size);
    off += 8 + size + (size % 2);
  }
  if (!fmt || !data || fmt.bits !== 16) throw new Error('WAV no soportado: ' + file);
  if (fmt.rate !== RATE) throw new Error(`${file}: ${fmt.rate} Hz (se esperaba ${RATE})`);
  const n = data.length / 2 / fmt.ch, out = new Float32Array(n);
  for (let i = 0; i < n; i++) { let s = 0; for (let c = 0; c < fmt.ch; c++) s += data.readInt16LE((i * fmt.ch + c) * 2); out[i] = s / fmt.ch / 32768; }
  return out;
}

function writeWav(file, samples) {
  const b = Buffer.alloc(44 + samples.length * 2);
  b.write('RIFF', 0); b.writeUInt32LE(36 + samples.length * 2, 4); b.write('WAVE', 8);
  b.write('fmt ', 12); b.writeUInt32LE(16, 16); b.writeUInt16LE(1, 20); b.writeUInt16LE(1, 22);
  b.writeUInt32LE(RATE, 24); b.writeUInt32LE(RATE * 2, 28); b.writeUInt16LE(2, 32); b.writeUInt16LE(16, 34);
  b.write('data', 36); b.writeUInt32LE(samples.length * 2, 40);
  for (let i = 0; i < samples.length; i++) b.writeInt16LE(Math.max(-32768, Math.min(32767, Math.round(samples[i] * 32767))), 44 + i * 2);
  fs.writeFileSync(file, b);
}

// Recorta el silencio de las puntas (ventanas de 10 ms 40 dB debajo del pico), dejando 30 ms de aire.
function trim(s) {
  const win = Math.round(RATE * 0.01);
  let peak = 0; for (const v of s) peak = Math.max(peak, Math.abs(v));
  const floor = peak * 0.01;
  const loud = (i) => { let m = 0; for (let k = i; k < Math.min(s.length, i + win); k++) m = Math.max(m, Math.abs(s[k])); return m > floor; };
  let a = 0; while (a < s.length && !loud(a)) a += win;
  let z = s.length - win; while (z > a && !loud(z)) z -= win;
  const pad = Math.round(RATE * 0.03);
  return s.subarray(Math.max(0, a - pad), Math.min(s.length, z + win + pad));
}

const rms = (parts) => { let sum = 0, n = 0; for (const p of parts) for (const v of p) { sum += v * v; n++; } return Math.sqrt(sum / Math.max(1, n)); };

if (!fs.existsSync(EXE)) { console.error(`No encuentro Piper en ${EXE} (ver el encabezado de este script).`); process.exit(1); }
const [head, ...rows] = parseCsv(fs.readFileSync(path.join(ROOT, 'i18n/textos.csv'), 'utf8'));
const cues = rows.filter((r) => /^PROLOGUE_\d+_\d+$/.test(r[0]))
  .map((r) => ({ key: r[0], plane: +r[0].split('_')[1], n: +r[0].split('_')[2], row: r }))
  .sort((a, b) => a.plane - b.plane || a.n - b.n);
const planes = Math.max(...cues.map((c) => c.plane));
const tmp = fs.mkdtempSync(path.join(os.tmpdir(), 'prologo-voz-'));
const tiempos = {
  _comentario: 'Generado por tools/voz/generar.js (no editar a mano). Por idioma: el audio, cuánto dura (s), cada plano de data/prologo.json (mismo orden) con cuándo empieza y termina, y cada frase del guion (clave de i18n/textos.csv) con su plano y cuándo se dice. Los subtítulos y los toques usan estos tiempos.',
  idiomas: {},
};
for (const [lang, voz] of Object.entries(VOCES)) {
  const col = head.indexOf(lang), model = path.join(DIR, 'voces', voz + '.onnx');
  const cfgFile = model + '.json', cfg = JSON.parse(fs.readFileSync(cfgFile, 'utf8'));
  const dobles = Object.keys(cfg.phoneme_id_map).filter((k) => [...k].length > 1);
  if (dobles.length) { dobles.forEach((k) => delete cfg.phoneme_id_map[k]); fs.writeFileSync(cfgFile, JSON.stringify(cfg, null, 2)); }
  const audio = [];
  for (const c of cues) {
    const file = path.join(tmp, `${lang}_${c.key}.wav`);
    const res = spawnSync(EXE, ['--model', model, '--output_file', file, '--length_scale', String(SPEED[lang]), '--sentence_silence', '0', '--noise_w', String(NOISE_W)], { input: c.row[col], cwd: path.dirname(EXE) });
    if (res.status !== 0) { console.error(String(res.stderr)); process.exit(1); }
    audio.push(trim(readWav(file)));
  }
  // Volumen parejo entre idiomas, con tope de pico en -1 dBFS.
  let gain = TARGET_RMS / Math.max(1e-6, rms(audio));
  let peak = 0; for (const p of audio) for (const v of p) peak = Math.max(peak, Math.abs(v));
  gain = Math.min(gain, 0.89 / Math.max(1e-6, peak));
  // Línea de tiempo: cada plano arranca donde terminó el anterior.
  const planos = [], frases = [];
  const placed = [];
  let t0 = 0;
  for (let p = 1; p <= planes; p++) {
    let t = t0 + LEAD;
    cues.forEach((c, i) => {
      if (c.plane !== p) return;
      const len = audio[i].length / RATE;
      placed.push({ at: t, s: audio[i] });
      frases.push({ clave: c.key, plano: p - 1, desde: +t.toFixed(3), hasta: +(t + len).toFixed(3) });
      t += len + (/[.!?…]$/.test(c.row[col].trim()) ? PAUSE_STOP : PAUSE_COMMA);
    });
    const spoken = frases[frases.length - 1].hasta;
    const len = Math.max(PLANE_MIN, spoken - t0 + TAIL);
    if (len > PLANE_MAX) { console.error(`${lang}: el plano ${p} necesita ${len.toFixed(2)} s (más de ${PLANE_MAX}): acortá el texto.`); process.exit(1); }
    planos.push({ desde: +t0.toFixed(3), hasta: +(t0 + len).toFixed(3) });
    t0 += len;
  }
  const total = new Float32Array(Math.ceil(t0 * RATE));
  for (const { at, s } of placed) { const o = Math.round(at * RATE); for (let k = 0; k < s.length && o + k < total.length; k++) total[o + k] += s[k] * gain; }
  const rel = `assets/voz/prologo_${lang}.wav`;
  writeWav(path.join(ROOT, rel), total);
  tiempos.idiomas[lang] = { audio: 'res://' + rel, duracion: +t0.toFixed(3), planos, frases };
  console.log(`${lang}: ${t0.toFixed(2)} s, planos ${planos.map((p) => (p.hasta - p.desde).toFixed(2)).join(' / ')} s`);
}
fs.writeFileSync(path.join(ROOT, 'data/prologo_tiempos.json'), JSON.stringify(tiempos, null, '\t') + '\n');
fs.rmSync(tmp, { recursive: true, force: true });
