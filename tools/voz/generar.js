// Voz en off PROVISORIA del prólogo, con Piper (TTS local, MIT). Piper solo se usa para generar los audios: no va
// dentro del juego. Lee los textos PROLOGUE_1..N de i18n/textos.csv y escribe assets/voz/<en|es>/prologo_0N.wav.
//
//   node tools/voz/generar.js
//
// Piper y las voces se bajan aparte a %LOCALAPPDATA%\piper (ver docs/decisiones-region.md, hito 0.5):
//   bin/piper/piper.exe                    https://github.com/rhasspy/piper/releases/tag/2023.11.14-2 (MIT)
//   voces/en_US-ljspeech-high.onnx(.json)  dataset LJ Speech, dominio público
//   voces/es_MX-ald-medium.onnx(.json)     dataset Ald (español de México), Unlicense (dominio público)
// Las fichas .onnx.json nuevas traen fonemas de dos letras ("aɪ") que este Piper no lee; al español no le sirven y
// el script los saca de la copia local antes de usarla.
// Variable PIPER_DIR para usar otra carpeta.
const fs = require('fs'), path = require('path'), { spawnSync } = require('child_process');
const ROOT = path.resolve(__dirname, '../..');
const DIR = process.env.PIPER_DIR || path.join(process.env.LOCALAPPDATA || '', 'piper');
const EXE = path.join(DIR, 'bin', 'piper', 'piper.exe');
const VOCES = { en: 'en_US-ljspeech-high', es: 'es_MX-ald-medium' };
// Narración pausada: un poco más lenta que lo normal y con silencio entre oraciones.
const ARGS = ['--length_scale', '1.18', '--sentence_silence', '0.35'];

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

if (!fs.existsSync(EXE)) { console.error(`No encuentro Piper en ${EXE}`); process.exit(1); }
const [head, ...rows] = parseCsv(fs.readFileSync(path.join(ROOT, 'i18n/textos.csv'), 'utf8'));
const lines = rows.filter(r => /^PROLOGUE_\d+$/.test(r[0])).sort((a, b) => +a[0].split('_')[1] - +b[0].split('_')[1]);
for (const [lang, voz] of Object.entries(VOCES)) {
  const col = head.indexOf(lang), model = path.join(DIR, 'voces', voz + '.onnx');
  const cfgFile = model + '.json', cfg = JSON.parse(fs.readFileSync(cfgFile, 'utf8'));
  const dobles = Object.keys(cfg.phoneme_id_map).filter(k => [...k].length > 1);
  if (dobles.length) { dobles.forEach(k => delete cfg.phoneme_id_map[k]); fs.writeFileSync(cfgFile, JSON.stringify(cfg, null, 2)); }
  const out = path.join(ROOT, 'assets', 'voz', lang);
  fs.mkdirSync(out, { recursive: true });
  for (const r of lines) {
    const n = String(r[0].split('_')[1]).padStart(2, '0'), file = path.join(out, `prologo_${n}.wav`);
    const res = spawnSync(EXE, ['--model', model, '--output_file', file, ...ARGS], { input: r[col], cwd: path.dirname(EXE) });
    if (res.status !== 0) { console.error(String(res.stderr)); process.exit(1); }
    console.log(`${lang} ${n}: ${(fs.statSync(file).size / 1024).toFixed(0)} KB  ${r[col]}`);
  }
}
