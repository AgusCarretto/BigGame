// Voz del prólogo (R2.6): de la narración entera de cada idioma (WAV PCM, decodificado por prologo_voz.ps1) a
//  - assets/voz/prologo_<idioma>.wav: mono, 24 kHz, 16 bits, con los silencios de más de MAX_SIL s achicados a
//    KEEP_SIL s (se saca el medio del silencio; la voz no se toca) y el volumen igualado entre idiomas;
//  - data/prologo_tiempos.json: las frases (tramos de voz entre pausas) y, para cada plano de data/prologo.json, qué
//    frases cubre y cuándo empieza y termina. Los cortes caen en la mitad de una pausa; el último plano termina con
//    la voz.
// Uso: node tools/audio/prologo_voz.js <carpeta con es.wav y en.wav>
// Sin dependencias: lee y escribe WAV a mano.

const fs = require('fs');
const path = require('path');

const ROOT = path.join(__dirname, '..', '..');
const OUT_RATE = 24000;
const WIN = 0.01; // ventana de la envolvente (s)
const MAX_SIL = 1.0; // silencios más largos que esto se achican...
const KEEP_SIL = 0.5; // ...a esto (mitad a cada lado del corte)
const PHRASE_GAP = 0.3; // una pausa de al menos esto separa frases
const MIN_PHRASE = 0.25; // tramos de voz más cortos se pegan al vecino
const BELOW_SPEECH_DB = 30; // silencio: más de esto por debajo de la voz (percentil 90)...
const ABOVE_FLOOR_DB = 12; // ...y al menos esto por encima del piso de ruido (percentil 10)
const TARGET_P90_DB = -16; // la voz de los dos idiomas queda a este nivel
const PEAK_MAX = 0.89; // -1 dBFS

function readWav(p) {
  const b = fs.readFileSync(p);
  let o = 12, fmt = null, data = null;
  while (o < b.length) {
    const id = b.toString('ascii', o, o + 4), sz = b.readUInt32LE(o + 4);
    if (id === 'fmt ') fmt = { tag: b.readUInt16LE(o + 8), ch: b.readUInt16LE(o + 10), sr: b.readUInt32LE(o + 12), bits: b.readUInt16LE(o + 22) };
    if (id === 'data') { data = b.subarray(o + 8, o + 8 + sz); break; }
    o += 8 + sz + (sz & 1);
  }
  if (!fmt || !data || fmt.tag !== 1 || fmt.bits !== 16) throw new Error(`${p}: se espera WAV PCM de 16 bits`);
  const n = Math.floor(data.length / (2 * fmt.ch)), mono = new Float32Array(n);
  for (let i = 0; i < n; i++) {
    let s = 0;
    for (let c = 0; c < fmt.ch; c++) s += data.readInt16LE((i * fmt.ch + c) * 2);
    mono[i] = s / fmt.ch / 32768;
  }
  return { sr: fmt.sr, x: mono };
}

function writeWav(p, sr, x) {
  const b = Buffer.alloc(44 + x.length * 2);
  b.write('RIFF', 0); b.writeUInt32LE(36 + x.length * 2, 4); b.write('WAVE', 8);
  b.write('fmt ', 12); b.writeUInt32LE(16, 16); b.writeUInt16LE(1, 20); b.writeUInt16LE(1, 22);
  b.writeUInt32LE(sr, 24); b.writeUInt32LE(sr * 2, 28); b.writeUInt16LE(2, 32); b.writeUInt16LE(16, 34);
  b.write('data', 36); b.writeUInt32LE(x.length * 2, 40);
  for (let i = 0; i < x.length; i++) b.writeInt16LE(Math.max(-32768, Math.min(32767, Math.round(x[i] * 32767))), 44 + i * 2);
  fs.writeFileSync(p, b);
}

// Pasa a OUT_RATE con un filtro pasabajos simple (promedio móvil) e interpolación lineal.
function resample(x, sr) {
  if (sr === OUT_RATE) return x;
  const k = Math.max(1, Math.round(sr / OUT_RATE)), lp = new Float32Array(x.length);
  let acc = 0;
  for (let i = 0; i < x.length; i++) { acc += x[i]; if (i >= k) acc -= x[i - k]; lp[i] = acc / Math.min(i + 1, k); }
  const n = Math.floor(x.length * OUT_RATE / sr), y = new Float32Array(n);
  for (let i = 0; i < n; i++) {
    const t = i * sr / OUT_RATE + (k - 1) / 2, a = Math.floor(t), f = t - a;
    y[i] = (lp[Math.min(a, lp.length - 1)] * (1 - f) + lp[Math.min(a + 1, lp.length - 1)] * f);
  }
  return y;
}

function envelopeDb(x, sr) {
  const w = Math.round(sr * WIN), out = [];
  for (let i = 0; i + w <= x.length; i += w) {
    let s = 0;
    for (let j = i; j < i + w; j++) s += x[j] * x[j];
    out.push(10 * Math.log10(s / w + 1e-12));
  }
  return out;
}

function pct(arr, p) { const s = [...arr].sort((a, b) => a - b); return s[Math.floor(p * (s.length - 1))]; }

// Tramos de silencio [inicio, fin] en segundos.
function silences(db, th) {
  const runs = [];
  let st = -1;
  db.forEach((d, i) => {
    if (d < th) { if (st < 0) st = i; } else if (st >= 0) { runs.push([st * WIN, i * WIN]); st = -1; }
  });
  if (st >= 0) runs.push([st * WIN, db.length * WIN]);
  return runs;
}

function analyze(x, sr) {
  const db = envelopeDb(x, sr);
  const p90 = pct(db, 0.9), p10 = pct(db, 0.1);
  const th = Math.max(p90 - BELOW_SPEECH_DB, p10 + ABOVE_FLOOR_DB);
  return { db, p90, th, sil: silences(db, th) };
}

function processLang(file) {
  const src = readWav(file);
  let x = resample(src.x, src.sr);
  const sr = OUT_RATE;
  const before = x.length / sr;
  // 1. Volumen: la voz (percentil 90 de la envolvente) a TARGET_P90_DB, sin pasar de -1 dBFS.
  let a = analyze(x, sr);
  let gain = Math.pow(10, (TARGET_P90_DB - a.p90) / 20);
  let peak = 0;
  for (const v of x) peak = Math.max(peak, Math.abs(v));
  gain = Math.min(gain, PEAK_MAX / Math.max(peak, 1e-6));
  x = x.map((v) => v * gain);
  // 2. Silencios largos: se saca el medio y quedan KEEP_SIL / 2 a cada lado, con un fundido cruzado de 20 ms.
  a = analyze(x, sr);
  const cuts = a.sil.filter(([s, e]) => e - s > MAX_SIL).map(([s, e]) => [s + KEEP_SIL / 2, e - KEEP_SIL / 2]);
  const parts = [];
  let from = 0;
  for (const [c0, c1] of cuts) { parts.push([from, Math.round(c0 * sr)]); from = Math.round(c1 * sr); }
  parts.push([from, x.length]);
  const xf = Math.round(0.02 * sr);
  const out = [];
  for (let p = 0; p < parts.length; p++) {
    const [s, e] = parts[p];
    for (let i = s; i < e; i++) {
      const k = i - s;
      if (p > 0 && k < xf && out.length >= xf - k) {
        const j = out.length - (xf - k), f = k / xf;
        out[j] = out[j] * (1 - f) + x[i] * f;
        continue;
      }
      out.push(x[i]);
    }
  }
  const y = Float32Array.from(out);
  // 3. Frases sobre el audio ya recortado.
  const b = analyze(y, sr);
  const dur = y.length / sr;
  const pauses = b.sil.filter(([s, e]) => e - s >= PHRASE_GAP && s > 0 && e < dur);
  let phrases = [];
  let t = 0;
  const lead = b.sil.find(([s]) => s === 0);
  if (lead) t = lead[1];
  for (const [s, e] of pauses) { if (s > t) phrases.push([t, s]); t = e; }
  const tail = b.sil.find(([, e]) => Math.abs(e - b.db.length * WIN) < 1e-6);
  const end = tail ? tail[0] : dur;
  if (end > t) phrases.push([t, end]);
  // Tramos muy cortos (un ruido, una respiración) se pegan al anterior.
  phrases = phrases.reduce((acc, ph) => {
    if (acc.length && ph[1] - ph[0] < MIN_PHRASE) acc[acc.length - 1][1] = ph[1];
    else acc.push(ph.slice());
    return acc;
  }, []);
  return { y, sr, before, dur, phrases, cuts: cuts.length, removed: before - dur, gainDb: 20 * Math.log10(gain) };
}

// Agrupa las frases en n planos contiguos lo más parejos posible (programación dinámica). El corte entre dos
// planos va en la mitad de la pausa; el primero empieza en 0 y el último termina con el audio.
function planes(phrases, n, dur) {
  const m = phrases.length;
  if (m < n) throw new Error(`hay ${m} frases y ${n} planos`);
  const cutAt = (i) => (phrases[i - 1][1] + phrases[i][0]) / 2; // entre la frase i-1 y la i
  const startOf = (i) => (i === 0 ? 0 : cutAt(i));
  const endOf = (j) => (j === m ? dur : cutAt(j));
  const target = dur / n;
  const cost = Array.from({ length: n + 1 }, () => new Array(m + 1).fill(Infinity));
  const back = Array.from({ length: n + 1 }, () => new Array(m + 1).fill(-1));
  cost[0][0] = 0;
  for (let k = 1; k <= n; k++) {
    for (let j = k; j <= m; j++) {
      for (let i = k - 1; i < j; i++) {
        if (cost[k - 1][i] === Infinity) continue;
        const d = endOf(j) - startOf(i);
        const c = cost[k - 1][i] + (d - target) * (d - target);
        if (c < cost[k][j]) { cost[k][j] = c; back[k][j] = i; }
      }
    }
  }
  const out = [];
  let j = m;
  for (let k = n; k >= 1; k--) {
    const i = back[k][j];
    out.unshift({ frases: [i, j - 1], desde: +startOf(i).toFixed(3), hasta: +endOf(j).toFixed(3) });
    j = i;
  }
  return out;
}

function main() {
  const dir = process.argv[2];
  if (!dir) { console.error('uso: node tools/audio/prologo_voz.js <carpeta con es.wav y en.wav>'); process.exit(1); }
  const cfg = JSON.parse(fs.readFileSync(path.join(ROOT, 'data', 'prologo.json'), 'utf8'));
  const n = cfg.planos.length;
  const tiempos = {
    _comentario: 'Generado por tools/audio/prologo_voz.js (no editar a mano). Por idioma: el audio, cuánto dura (s), las frases [inicio, fin] y, para cada plano de data/prologo.json (mismo orden), qué frases cubre [primera, última] y cuándo empieza y termina. Los cortes caen en la mitad de una pausa; el último plano termina con la voz.',
    idiomas: {},
  };
  for (const lang of ['es', 'en']) {
    const r = processLang(path.join(dir, `${lang}.wav`));
    const rel = `assets/voz/prologo_${lang}.wav`;
    writeWav(path.join(ROOT, rel), r.sr, r.y);
    tiempos.idiomas[lang] = {
      audio: `res://${rel}`,
      duracion: +r.dur.toFixed(3),
      frases: r.phrases.map(([s, e]) => [+s.toFixed(3), +e.toFixed(3)]),
      planos: planes(r.phrases, n, r.dur),
    };
    console.log(`${lang}: ${r.before.toFixed(2)} s -> ${r.dur.toFixed(2)} s (${r.cuts} silencios achicados, ${r.removed.toFixed(2)} s menos), ganancia ${r.gainDb.toFixed(1)} dB, ${r.phrases.length} frases, planos: ${tiempos.idiomas[lang].planos.map((p) => (p.hasta - p.desde).toFixed(1)).join(' / ')} s`);
  }
  fs.writeFileSync(path.join(ROOT, 'data', 'prologo_tiempos.json'), JSON.stringify(tiempos, null, '\t') + '\n');
}

main();
