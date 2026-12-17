// Música propia sintetizada por código (siempre igual): un tema tranquilo para la aldea y uno oscuro para la
// mazmorra. Cada tema es un loop exacto: lo que suena pasado el final (ecos, colas) se suma al principio.
// uso: node tools/arte/musica.js → assets/propio/musica_aldea.wav, assets/propio/musica_mazmorra.wav
const fs = require('fs'), path = require('path');
const ROOT = path.resolve(__dirname, '../..');
const RATE = 22050;

const NOTE = { C: 0, D: 2, E: 4, F: 5, G: 7, A: 9, B: 11 };
function freq(name) { // "A4", "F#3", "Bb2"
  const m = /^([A-G])([#b]?)(\d)$/.exec(name);
  const semi = NOTE[m[1]] + (m[2] === '#' ? 1 : m[2] === 'b' ? -1 : 0) + (Number(m[3]) + 1) * 12;
  return 440 * Math.pow(2, (semi - 69) / 12);
}

// Generador pseudoaleatorio con semilla (mismo archivo siempre).
function rng(seed) { let s = seed >>> 0; return () => ((s = (s * 1664525 + 1013904223) >>> 0) / 4294967296); }

const WAVES = {
  sine: ph => Math.sin(ph * 2 * Math.PI),
  tri: ph => 1 - 4 * Math.abs(Math.round(ph - 0.25) - (ph - 0.25)),
  pulse: ph => ((ph % 1) < 0.25 ? 0.6 : -0.6),
};

function track(seconds) {
  const buf = new Float32Array(Math.round(seconds * RATE));
  return {
    buf,
    // nota con envolvente ataque/caída/sostén/liberación; todo lo que pase del final vuelve al principio
    note(t, dur, f, { wave = 'tri', vol = 0.2, a = 0.01, d = 0.2, s = 0.5, r = 0.2, vib = 0, mix = null } = {}) {
      const start = Math.round(t * RATE), n = Math.round((dur + r) * RATE);
      let ph = 0;
      for (let i = 0; i < n; i++) {
        const tt = i / RATE;
        let env = tt < a ? tt / a : tt < a + d ? 1 - (1 - s) * (tt - a) / d : s;
        if (tt > dur) env *= Math.max(0, 1 - (tt - dur) / r);
        ph += (f * (1 + vib * Math.sin(tt * 2 * Math.PI * 5))) / RATE;
        let v = WAVES[wave](ph % 1);
        if (mix) v = v * (1 - mix[1]) + WAVES[mix[0]](ph % 1) * mix[1];
        buf[(start + i) % buf.length] += v * env * vol;
      }
    },
    // eco circular (dos vueltas, así el loop queda continuo)
    echo(delay, feedback, wet) {
      const dn = Math.round(delay * RATE), out = Float32Array.from(buf), len = buf.length;
      for (let pass = 0; pass < 2; pass++)
        for (let i = 0; i < len; i++) out[i] = buf[i] + out[(i - dn + len) % len] * feedback;
      for (let i = 0; i < len; i++) buf[i] = buf[i] * (1 - wet) + out[i] * wet;
    },
    // ruido filtrado (R2.4: pasos y silbidos): pasa banda entre lo y hi (hi puede moverse de hi a hi2 durante el
    // sonido), con ataque y caída al cuadrado; no da la vuelta al final.
    noise(t, dur, { vol = 0.3, a = 0.003, lo = 200, hi = 4000, hi2 = null, seed = 1 } = {}) {
      const r = rng(seed), start = Math.round(t * RATE), n = Math.round(dur * RATE);
      let low = 0, lowLo = 0;
      for (let i = 0; i < n && start + i < buf.length; i++) {
        const tt = i / RATE, k = tt / dur;
        const env = tt < a ? tt / a : Math.pow(1 - (tt - a) / (dur - a), 2);
        const cut = hi2 == null ? hi : hi + (hi2 - hi) * Math.sin(Math.min(1, k * 1.4) * Math.PI);
        const kh = 1 - Math.exp(-2 * Math.PI * cut / RATE), kl = 1 - Math.exp(-2 * Math.PI * lo / RATE);
        const w = r() * 2 - 1;
        low += kh * (w - low);
        lowLo += kl * (low - lowLo);
        buf[start + i] += (low - lowLo) * env * vol;
      }
    },
    // pasa bajos de un polo (suaviza las ondas cuadradas)
    soften(cut) {
      const k = 1 - Math.exp(-2 * Math.PI * cut / RATE); let y = buf[buf.length - 1];
      for (let pass = 0; pass < 2; pass++) for (let i = 0; i < buf.length; i++) { y += k * (buf[i] - y); if (pass) buf[i] = y; }
    },
  };
}

function save(file, buf, peak = 0.7) {
  let max = 0; for (const v of buf) max = Math.max(max, Math.abs(v));
  const g = peak / (max || 1), data = Buffer.alloc(buf.length * 2);
  for (let i = 0; i < buf.length; i++) data.writeInt16LE(Math.round(Math.max(-1, Math.min(1, buf[i] * g)) * 32767), i * 2);
  const h = Buffer.alloc(44);
  h.write('RIFF', 0); h.writeUInt32LE(36 + data.length, 4); h.write('WAVE', 8); h.write('fmt ', 12);
  h.writeUInt32LE(16, 16); h.writeUInt16LE(1, 20); h.writeUInt16LE(1, 22); h.writeUInt32LE(RATE, 24);
  h.writeUInt32LE(RATE * 2, 28); h.writeUInt16LE(2, 32); h.writeUInt16LE(16, 34); h.write('data', 36); h.writeUInt32LE(data.length, 40);
  fs.writeFileSync(path.join(ROOT, file), Buffer.concat([h, data]));
  console.log('compuesto', file, (buf.length / RATE).toFixed(1) + ' s');
}

// --- Aldea: Re mayor, 92 negras por minuto, 16 compases (D Bm G A ×2, G A F#m Bm, G A D D).
(function aldea() {
  const beat = 60 / 92, bar = beat * 4, T = track(bar * 16);
  const chords = ['D', 'Bm', 'G', 'A', 'D', 'Bm', 'G', 'A', 'G', 'A', 'F#m', 'Bm', 'G', 'A', 'D', 'D'];
  const tones = { D: ['D3', 'F#3', 'A3'], Bm: ['B2', 'D3', 'F#3'], G: ['G2', 'B2', 'D3'], A: ['A2', 'C#3', 'E3'], 'F#m': ['F#2', 'A2', 'C#3'] };
  // melodía: corcheas; '-' alarga la nota anterior, '.' silencio
  const mel = [
    'F#4 - A4 - B4 A4 F#4 -', 'D4 - - - F#4 - E4 -', 'D4 - B3 - D4 E4 F#4 -', 'E4 - - - . . A3 -',
    'F#4 - A4 - D5 - C#5 B4', 'A4 - F#4 - . . F#4 G4', 'A4 - G4 F#4 E4 - D4 -', 'E4 - - - - - . .',
    'D4 - G4 - B4 - A4 G4', 'A4 - - - E4 - C#4 -', 'F#4 - A4 - C#5 - B4 A4', 'B4 - - - . . F#4 -',
    'G4 - B4 - D5 - B4 -', 'C#5 - B4 - A4 - G4 -', 'F#4 - - - E4 - D4 -', 'D4 - - - - - . .',
  ];
  for (let b = 0; b < 16; b++) {
    const t0 = b * bar, ch = tones[chords[b]];
    // bajo: fundamental en 1 y 3, quinta en 2 y 4 más suave
    T.note(t0, beat * 1.6, freq(ch[0].replace(/\d/, d => d - 1)), { wave: 'tri', vol: 0.34, d: 0.3, s: 0.6, r: 0.15 });
    T.note(t0 + beat * 2, beat * 1.6, freq(ch[0].replace(/\d/, d => d - 1)), { wave: 'tri', vol: 0.3, d: 0.3, s: 0.6, r: 0.15 });
    // arpegio suave en corcheas
    for (let i = 0; i < 8; i++) T.note(t0 + i * beat / 2, beat / 2, freq(ch[[0, 1, 2, 1][i % 4]].replace(/\d/, d => +d + 1)), { wave: 'sine', vol: 0.07, a: 0.005, d: 0.25, s: 0.0, r: 0.1 });
    // melodía (pulso suavizado con un poco de triángulo y vibrato)
    const toks = mel[b].split(' ');
    for (let i = 0; i < 8; i++) {
      if (toks[i] === '-' || toks[i] === '.') continue;
      let len = 1; while (i + len < 8 && toks[i + len] === '-') len++;
      T.note(t0 + i * beat / 2, len * beat / 2 * 0.92, freq(toks[i]), { wave: 'tri', mix: ['pulse', 0.35], vol: 0.2, a: 0.012, d: 0.18, s: 0.55, r: 0.12, vib: 0.004 });
    }
  }
  T.soften(3800);
  T.echo(beat * 0.75, 0.28, 0.35);
  save('assets/propio/musica_aldea.wav', T.buf);
})();

// --- Mazmorra: La menor, 66 negras por minuto, 8 compases (Am F Dm E ×2): bordón grave, punteo con eco y gotas.
(function mazmorra() {
  const beat = 60 / 66, bar = beat * 4, T = track(bar * 8), rand = rng(7);
  const chords = ['Am', 'F', 'Dm', 'E', 'Am', 'F', 'Dm', 'E'];
  const tones = { Am: ['A1', 'E2', 'A2', 'C3'], F: ['F1', 'C2', 'F2', 'A2'], Dm: ['D2', 'A2', 'D3', 'F3'], E: ['E1', 'B1', 'E2', 'G#2'] };
  const lead = [
    ['A3', 0, 'C4', 1.5, 'B3', 2, 'E3', 3], ['A3', 0, 'F3', 1, 'C4', 2.5], ['D4', 0, 'C4', 1, 'A3', 1.5, 'F3', 3], ['G#3', 0, 'B3', 2],
    ['E4', 0, 'C4', 1.5, 'B3', 2, 'A3', 3], ['C4', 0, 'A3', 1, 'F3', 2.5], ['F3', 0, 'A3', 1, 'D4', 2, 'C4', 3], ['B3', 0, 'G#3', 1.5, 'E3', 3],
  ];
  for (let b = 0; b < 8; b++) {
    const t0 = b * bar, ch = tones[chords[b]];
    // bordón: fundamental y quinta, largos, con un poco de vibrato
    T.note(t0, bar, freq(ch[0]), { wave: 'tri', vol: 0.32, a: 0.4, d: 0.5, s: 0.8, r: 0.6, vib: 0.002 });
    T.note(t0, bar, freq(ch[1]), { wave: 'sine', vol: 0.14, a: 0.6, d: 0.5, s: 0.8, r: 0.6 });
    // pulso grave en el tiempo 1 y 3
    for (const k of [0, 2]) T.note(t0 + k * beat, 0.25, freq(ch[2]), { wave: 'tri', vol: 0.12, a: 0.004, d: 0.2, s: 0.0, r: 0.1 });
    // punteo
    const L = lead[b];
    for (let i = 0; i < L.length; i += 2) T.note(t0 + L[i + 1] * beat, beat * 0.7, freq(L[i]), { wave: 'pulse', mix: ['sine', 0.6], vol: 0.12, a: 0.005, d: 0.4, s: 0.15, r: 0.4 });
    // gotas agudas al azar (fijas por la semilla)
    for (let k = 0; k < 2; k++) if (rand() < 0.7) T.note(t0 + Math.floor(rand() * 8) * beat / 2, 0.05, freq(['E6', 'A5', 'C6', 'B5'][Math.floor(rand() * 4)]), { wave: 'sine', vol: 0.05, a: 0.002, d: 0.08, s: 0, r: 0.05 });
  }
  T.soften(2600);
  T.echo(beat * 1.5, 0.42, 0.45);
  save('assets/propio/musica_mazmorra.wav', T.buf);
})();

// --- La Cámara del Juramento (piso 5, M5.4a): Re menor, 50 negras por minuto, 8 compases (Dm Bb Gm A ×2). Más quieto
// que la mazmorra: solo el bordón grave, una campana lenta cada compás y mucho aire. La antesala de algo grande.
(function camara() {
  const beat = 60 / 50, bar = beat * 4, T = track(bar * 8), rand = rng(11);
  const chords = ['Dm', 'Bb', 'Gm', 'A', 'Dm', 'Bb', 'Gm', 'A'];
  const tones = { Dm: ['D2', 'A2', 'F3'], Bb: ['Bb1', 'F2', 'D3'], Gm: ['G1', 'D2', 'Bb2'], A: ['A1', 'E2', 'C#3'] };
  const bell = [['A4', 0], ['F4', 0], ['G4', 0, 'D4', 2], ['E4', 0], ['D5', 0], ['D4', 0, 'F4', 2], ['Bb4', 0], ['C#5', 0, 'A4', 3]];
  for (let b = 0; b < 8; b++) {
    const t0 = b * bar, ch = tones[chords[b]];
    T.note(t0, bar, freq(ch[0]), { wave: 'tri', vol: 0.3, a: 1.2, d: 0.8, s: 0.85, r: 1.2, vib: 0.0015 });
    T.note(t0, bar, freq(ch[1]), { wave: 'sine', vol: 0.12, a: 1.4, d: 0.8, s: 0.8, r: 1.2 });
    T.note(t0 + beat, bar - beat, freq(ch[2]), { wave: 'sine', vol: 0.05, a: 1.6, d: 0.5, s: 0.9, r: 1.0 });
    const L = bell[b];
    for (let i = 0; i < L.length; i += 2) T.note(t0 + L[i + 1] * beat, beat * 1.6, freq(L[i]), { wave: 'sine', mix: ['tri', 0.25], vol: 0.09, a: 0.004, d: 1.2, s: 0.0, r: 0.8 });
    if (rand() < 0.5) T.note(t0 + 3 * beat, 0.05, freq(['D6', 'A5'][Math.floor(rand() * 2)]), { wave: 'sine', vol: 0.03, a: 0.002, d: 0.1, s: 0, r: 0.08 });
  }
  T.soften(1800);
  T.echo(beat * 2, 0.5, 0.55);
  save('assets/propio/musica_camara.wav', T.buf, 0.5);
})();

// --- Prólogo: Re menor, 60 negras por minuto, 8 compases (Dm Bb F C Dm Bb Gm A): colchón de senos, celesta lenta
// con mucho eco. Suave para que la voz se escuche encima.
(function prologo() {
  const beat = 1.0, bar = beat * 4, T = track(bar * 8);
  const chords = ['Dm', 'Bb', 'F', 'C', 'Dm', 'Bb', 'Gm', 'A'];
  const tones = { Dm: ['D2', 'A2', 'D3', 'F3'], Bb: ['Bb1', 'F2', 'Bb2', 'D3'], F: ['F2', 'C3', 'F3', 'A3'], C: ['C2', 'G2', 'C3', 'E3'], Gm: ['G1', 'D2', 'G2', 'Bb2'], A: ['A1', 'E2', 'A2', 'C#3'] };
  const bell = [['A4', 0, 'F4', 2], ['D5', 1], ['C5', 0, 'A4', 2], ['G4', 1], ['A4', 0, 'D5', 2], ['F5', 1], ['D5', 0, 'Bb4', 2], ['C#5', 1]];
  for (let b = 0; b < 8; b++) {
    const t0 = b * bar, ch = tones[chords[b]];
    for (let k = 0; k < 4; k++) T.note(t0, bar * 0.95, freq(ch[k]), { wave: 'sine', vol: [0.26, 0.14, 0.1, 0.08][k], a: 1.2, d: 0.8, s: 0.85, r: 1.4, vib: 0.0015 });
    const L = bell[b];
    for (let i = 0; i < L.length; i += 2) T.note(t0 + L[i + 1] * beat, beat * 1.5, freq(L[i]), { wave: 'sine', mix: ['tri', 0.2], vol: 0.09, a: 0.004, d: 1.2, s: 0.0, r: 0.8 });
  }
  T.soften(2200);
  T.echo(beat * 0.75, 0.5, 0.5);
  save('assets/propio/musica_prologo.wav', T.buf);
})();

// --- Aldea de noche: la misma melodía, más lenta (70), en senos suaves con mucho eco y sin bajo marcado.
(function aldeaNoche() {
  const beat = 60 / 70, bar = beat * 4, T = track(bar * 16);
  const chords = ['D', 'Bm', 'G', 'A', 'D', 'Bm', 'G', 'A', 'G', 'A', 'F#m', 'Bm', 'G', 'A', 'D', 'D'];
  const tones = { D: ['D3', 'F#3', 'A3'], Bm: ['B2', 'D3', 'F#3'], G: ['G2', 'B2', 'D3'], A: ['A2', 'C#3', 'E3'], 'F#m': ['F#2', 'A2', 'C#3'] };
  const mel = ['F#4 - A4 - B4 A4 F#4 -', 'D4 - - - F#4 - E4 -', 'D4 - B3 - D4 E4 F#4 -', 'E4 - - - . . A3 -', 'F#4 - A4 - D5 - C#5 B4', 'A4 - F#4 - . . F#4 G4', 'A4 - G4 F#4 E4 - D4 -', 'E4 - - - - - . .', 'D4 - G4 - B4 - A4 G4', 'A4 - - - E4 - C#4 -', 'F#4 - A4 - C#5 - B4 A4', 'B4 - - - . . F#4 -', 'G4 - B4 - D5 - B4 -', 'C#5 - B4 - A4 - G4 -', 'F#4 - - - E4 - D4 -', 'D4 - - - - - . .'];
  for (let b = 0; b < 16; b++) {
    const t0 = b * bar, ch = tones[chords[b]];
    for (let k = 0; k < 3; k++) T.note(t0, bar * 0.95, freq(ch[k]), { wave: 'sine', vol: [0.16, 0.09, 0.07][k], a: 0.9, d: 0.6, s: 0.8, r: 1.0 });
    const toks = mel[b].split(' ');
    for (let i = 0; i < 8; i++) {
      if (toks[i] === '-' || toks[i] === '.') continue;
      let len = 1; while (i + len < 8 && toks[i + len] === '-') len++;
      T.note(t0 + i * beat / 2, len * beat / 2 * 0.9, freq(toks[i]), { wave: 'sine', mix: ['tri', 0.15], vol: 0.13, a: 0.03, d: 0.5, s: 0.3, r: 0.5 });
    }
  }
  T.soften(2400);
  T.echo(beat, 0.45, 0.5);
  save('assets/propio/musica_aldea_noche.wav', T.buf, 0.6);
})();

// --- Ambiente de día: pájaros (trinos cortos de senos que suben y bajan), 20 s en loop.
(function ambienteDia() {
  const T = track(20), rand = rng(31);
  for (let i = 0; i < 26; i++) {
    const t0 = rand() * 20, base = 2200 + rand() * 1600, n = 2 + Math.floor(rand() * 4);
    for (let k = 0; k < n; k++) {
      const f = base * (1 + (rand() - 0.5) * 0.3);
      T.note(t0 + k * 0.09, 0.05, f, { wave: 'sine', vol: 0.06 + rand() * 0.05, a: 0.005, d: 0.04, s: 0.2, r: 0.04, vib: 0.03 });
    }
  }
  T.soften(6000);
  T.echo(0.12, 0.2, 0.2);
  save('assets/propio/ambiente_dia.wav', T.buf, 0.5);
})();

// --- Ambiente de noche: grillos (pulsos agudos) y ranas (graves cortos), 20 s en loop.
(function ambienteNoche() {
  const T = track(20), rand = rng(53);
  for (let c = 0; c < 3; c++) {
    const f = 4200 + c * 380, period = 0.45 + c * 0.13, off = rand();
    for (let t = off; t < 20; t += period) for (let k = 0; k < 3; k++) T.note(t + k * 0.035, 0.018, f, { wave: 'sine', vol: 0.035, a: 0.002, d: 0.015, s: 0, r: 0.01 });
  }
  for (let i = 0; i < 14; i++) {
    const t0 = rand() * 20, f = 160 + rand() * 90;
    T.note(t0, 0.12, f, { wave: 'pulse', mix: ['sine', 0.7], vol: 0.08, a: 0.01, d: 0.1, s: 0.2, r: 0.06 });
    T.note(t0 + 0.16, 0.1, f * 1.05, { wave: 'pulse', mix: ['sine', 0.7], vol: 0.06, a: 0.01, d: 0.08, s: 0.2, r: 0.05 });
  }
  T.soften(5000);
  save('assets/propio/ambiente_noche.wav', T.buf, 0.45);
})();

// --- Portal del pergamino de regreso (efecto, 1,8 s): un zumbido grave que crece y un arpegio brillante que sube
// (Do mayor hasta el Mi agudo), con vibrato y eco, como una grieta de luz que se abre.
(function portal() {
  const T = track(1.8);
  T.note(0, 1.1, freq('C3'), { wave: 'sine', vol: 0.22, a: 0.7, d: 0.2, s: 0.8, r: 0.35, vib: 0.01 });
  T.note(0.05, 1.0, freq('G3'), { wave: 'tri', vol: 0.08, a: 0.6, d: 0.2, s: 0.7, r: 0.3, vib: 0.015 });
  ['C5', 'E5', 'G5', 'C6', 'E6', 'G6'].forEach((n, i) => {
    T.note(0.35 + i * 0.075, 0.18, freq(n), { wave: 'sine', mix: ['tri', 0.25], vol: 0.12, a: 0.005, d: 0.12, s: 0.35, r: 0.25, vib: 0.006 });
  });
  T.note(0.82, 0.35, freq('C7'), { wave: 'sine', vol: 0.05, a: 0.01, d: 0.2, s: 0.3, r: 0.4, vib: 0.01 });
  T.echo(0.11, 0.35, 0.3);
  T.soften(6500);
  save('assets/propio/portal.wav', T.buf, 0.6);
})();

// --- Leer el pergamino (efecto, 1,6 s): un zumbido que crece durante la lectura (1,2 s), con un trémolo que se acelera
// y notas de cristal sueltas que suben (La menor con la novena), hasta un brillo arriba al final.
(function lectura() {
  const T = track(1.6);
  T.note(0, 1.15, freq('A2'), { wave: 'sine', vol: 0.18, a: 1.0, d: 0.1, s: 0.9, r: 0.3, vib: 0.02 });
  T.note(0, 1.15, freq('E3'), { wave: 'tri', vol: 0.07, a: 1.0, d: 0.1, s: 0.8, r: 0.3, vib: 0.03 });
  ['A4', 'C5', 'E5', 'B5', 'A5', 'E6'].forEach((n, i) => {
    T.note(0.08 + i * 0.18, 0.12, freq(n), { wave: 'sine', vol: 0.05 + i * 0.012, a: 0.005, d: 0.1, s: 0.3, r: 0.3, vib: 0.008 });
  });
  T.note(1.1, 0.12, freq('A6'), { wave: 'sine', vol: 0.06, a: 0.005, d: 0.1, s: 0.3, r: 0.35 });
  T.echo(0.13, 0.3, 0.25);
  T.soften(6000);
  save('assets/propio/lectura.wav', T.buf, 0.5);
})();

// --- Caer (efecto, 2,4 s): un acorde grave y oscuro (Re menor con la sexta bemol) que baja de a poco, y dos latidos
// sordos que se apagan. Acompaña la cámara lenta y el velo de la pantalla de muerte.
(function caer() {
  const T = track(2.6);
  for (const [n, v] of [['D2', 0.24], ['A2', 0.12], ['F3', 0.1], ['Bb3', 0.07]])
    T.note(0.05, 1.5, freq(n), { wave: 'tri', mix: ['sine', 0.6], vol: v, a: 0.08, d: 0.9, s: 0.45, r: 0.8, vib: 0.004 });
  for (const t0 of [0.55, 0.85, 1.55, 1.85]) {
    const strong = t0 === 0.55 || t0 === 1.55;
    T.note(t0, 0.07, freq('D1') * (strong ? 1 : 0.94), { wave: 'sine', vol: strong ? 0.5 : 0.32, a: 0.004, d: 0.06, s: 0.2, r: 0.12 });
  }
  T.soften(1800);
  save('assets/propio/caer.wav', T.buf, 0.6);
})();

// --- Caja de música (easter egg de la sala del eco, piso 1): el punteo de la mazmorra dos octavas arriba, con timbre
// de campanita (seno con un armónico que se apaga rápido), un arpegio chico abajo y mucho eco. Más lenta (56).
(function cajaDeMusica() {
  const beat = 60 / 56, bar = beat * 4, T = track(bar * 8);
  const up = (n) => n.replace(/(\d)$/, d => String(Number(d) + 2));
  const lead = [
    ['A3', 0, 'C4', 1.5, 'B3', 2, 'E3', 3], ['A3', 0, 'F3', 1, 'C4', 2.5], ['D4', 0, 'C4', 1, 'A3', 1.5, 'F3', 3], ['G#3', 0, 'B3', 2],
    ['E4', 0, 'C4', 1.5, 'B3', 2, 'A3', 3], ['C4', 0, 'A3', 1, 'F3', 2.5], ['F3', 0, 'A3', 1, 'D4', 2, 'C4', 3], ['B3', 0, 'G#3', 1.5, 'E3', 3],
  ];
  const arp = { 0: ['A4', 'C5', 'E5'], 1: ['F4', 'A4', 'C5'], 2: ['D4', 'F4', 'A4'], 3: ['E4', 'G#4', 'B4'] };
  const bell = (t, n, vol) => {
    T.note(t, 0.05, freq(n), { wave: 'sine', vol, a: 0.002, d: 0.9, s: 0.0, r: 0.6 });
    T.note(t, 0.03, freq(n) * 2.76, { wave: 'sine', vol: vol * 0.25, a: 0.001, d: 0.25, s: 0.0, r: 0.1 });
  };
  for (let b = 0; b < 8; b++) {
    const t0 = b * bar, L = lead[b];
    for (let i = 0; i < L.length; i += 2) bell(t0 + L[i + 1] * beat, up(L[i]), 0.2);
    const a = arp[b % 4];
    for (let k = 0; k < 4; k++) bell(t0 + k * beat + beat / 2, a[k % 3], 0.07);
  }
  T.echo(beat * 0.75, 0.38, 0.4);
  T.soften(7000);
  save('assets/propio/musica_caja.wav', T.buf, 0.55);
})();

// --- R2.4: pasos por tipo de piso (tres variantes cada uno, cortos y suaves: se repiten mucho).
// Piedra: un clic seco y un golpe grave corto. Tierra: golpe sordo y ruido bajo. Pasto: un roce de hojas, sin golpe.
// Madera: un toc hueco que resuena un poco.
(function pasos() {
  for (let v = 1; v <= 3; v++) {
    const p = 1 + (v - 2) * 0.06;
    let T = track(0.12);
    T.noise(0, 0.03, { vol: 0.5, lo: 1800 * p, hi: 6500, seed: 10 + v });
    T.note(0, 0.02, 140 * p, { wave: 'sine', vol: 0.35, a: 0.002, d: 0.03, s: 0.1, r: 0.03 });
    save(`assets/propio/paso_piedra_${v}.wav`, T.buf, 0.5);
    T = track(0.14);
    T.noise(0, 0.07, { vol: 0.5, lo: 120, hi: 1100 * p, seed: 20 + v });
    T.note(0, 0.03, 85 * p, { wave: 'sine', vol: 0.4, a: 0.003, d: 0.04, s: 0.1, r: 0.04 });
    save(`assets/propio/paso_tierra_${v}.wav`, T.buf, 0.5);
    T = track(0.16);
    T.noise(0, 0.13, { vol: 0.5, a: 0.025, lo: 2200 * p, hi: 7000, seed: 30 + v });
    save(`assets/propio/paso_pasto_${v}.wav`, T.buf, 0.4);
    T = track(0.16);
    T.note(0, 0.015, 230 * p, { wave: 'sine', mix: ['tri', 0.3], vol: 0.4, a: 0.002, d: 0.05, s: 0.15, r: 0.08 });
    T.note(0, 0.01, 470 * p, { wave: 'sine', vol: 0.15, a: 0.002, d: 0.03, s: 0.1, r: 0.04 });
    T.noise(0, 0.02, { vol: 0.25, lo: 900, hi: 4000, seed: 40 + v });
    save(`assets/propio/paso_madera_${v}.wav`, T.buf, 0.5);
  }
})();

// --- R2.4: silbido de la espada cuando no pega (dos variantes): ruido que se abre y se cierra, como aire cortado.
(function silbido() {
  for (let v = 1; v <= 2; v++) {
    const T = track(0.22);
    T.noise(0, 0.2, { vol: 0.6, a: 0.05, lo: 500 + v * 150, hi: 900, hi2: 4200 + v * 500, seed: 50 + v });
    save(`assets/propio/silbido_${v}.wav`, T.buf, 0.5);
  }
})();

// --- R2.4: victoria corta (2,4 s) al vencer al Capitán: Do mayor, tres notas que suben y un acorde que queda, con eco.
(function victoria() {
  const T = track(2.4);
  const o = { wave: 'pulse', mix: ['tri', 0.6], a: 0.01, d: 0.12, s: 0.6, r: 0.12 };
  T.note(0, 0.13, freq('G4'), { ...o, vol: 0.14 });
  T.note(0.15, 0.13, freq('C5'), { ...o, vol: 0.14 });
  T.note(0.3, 0.13, freq('E5'), { ...o, vol: 0.14 });
  for (const [n, v] of [['G5', 0.13], ['E5', 0.08], ['C5', 0.08], ['C4', 0.12], ['G3', 0.08]])
    T.note(0.48, 1.1, freq(n), { ...o, vol: v, d: 0.5, s: 0.45, r: 0.7, vib: 0.006 });
  T.note(0.48, 0.05, freq('C2'), { wave: 'sine', vol: 0.4, a: 0.003, d: 0.2, s: 0.2, r: 0.3 });
  T.echo(0.16, 0.3, 0.25);
  T.soften(5000);
  save('assets/propio/victoria.wav', T.buf, 0.6);
})();

// --- El Rey Esqueleto (M5.4b): Re menor como la Cámara, para que la pelea nazca de ella. 'rey' (fases 1 y 2): 92 negras
// por minuto, timbales en 1 y 3, ostinato grave en corcheas y una melodía de metal que retoma la campana de la Cámara.
// 'rey_furia' (fase 3): lo mismo a 118, con semicorcheas, tambor en todos los tiempos y la melodía una octava arriba.
function king(file, bpm, fury) {
  const beat = 60 / bpm, bar = beat * 4, T = track(bar * 8), rand = rng(fury ? 31 : 23);
  const chords = ['Dm', 'Dm', 'Bb', 'A', 'Dm', 'Gm', 'A', 'A'];
  const tones = { Dm: ['D2', 'A2', 'D3', 'F3'], Bb: ['Bb1', 'F2', 'Bb2', 'D3'], Gm: ['G1', 'D2', 'G2', 'Bb2'], A: ['A1', 'E2', 'A2', 'C#3'] };
  const lead = [
    ['D4', 0, 'F4', 1.5, 'E4', 2, 'D4', 3], ['A4', 0, 'G4', 1, 'F4', 2, 'E4', 3], ['F4', 0, 'D4', 1.5, 'Bb3', 2], ['C#4', 0, 'E4', 2, 'A3', 3],
    ['D4', 0, 'A4', 1, 'F4', 2, 'D4', 3], ['G4', 0, 'Bb4', 1.5, 'A4', 2, 'G4', 3], ['E4', 0, 'C#4', 1, 'E4', 2, 'G4', 3], ['A4', 0, 'C#5', 2],
  ];
  const up = fury ? 2 : 1;
  for (let b = 0; b < 8; b++) {
    const t0 = b * bar, ch = tones[chords[b]];
    T.note(t0, bar, freq(ch[0]), { wave: 'tri', vol: 0.26, a: 0.3, d: 0.5, s: 0.8, r: 0.5, vib: 0.0015 });
    T.note(t0, bar, freq(ch[1]), { wave: 'sine', vol: 0.1, a: 0.5, d: 0.5, s: 0.8, r: 0.5 });
    // Ostinato grave: corcheas (o semicorcheas en la furia) entre la fundamental y la octava.
    const steps = fury ? 16 : 8;
    for (let k = 0; k < steps; k++) {
      const n = k % 4 === 2 ? ch[3] : (k % 2 ? ch[2] : ch[1]);
      T.note(t0 + k * bar / steps, bar / steps * 0.6, freq(n), { wave: 'pulse', mix: ['tri', 0.7], vol: fury ? 0.07 : 0.08, a: 0.003, d: 0.1, s: 0.3, r: 0.05 });
    }
    // Timbal: grave, en 1 y 3 (en la furia, en los cuatro tiempos y un repique al final del compás).
    const hits = fury ? [0, 1, 2, 3, 3.5] : [0, 2, 2.5];
    for (const h of hits) T.note(t0 + h * beat, 0.18, freq(h % 2 === 0 ? 'D2' : 'A1'), { wave: 'sine', vol: 0.34, a: 0.002, d: 0.16, s: 0.0, r: 0.08 });
    for (const h of (fury ? [1, 3] : [1, 3])) T.noise(t0 + h * beat, 0.12, { vol: fury ? 0.16 : 0.1, lo: 700, hi: 4500, seed: 7 + b * 4 + h });
    // Metal: la melodía.
    const L = lead[b];
    for (let i = 0; i < L.length; i += 2) {
      const f = freq(L[i]) * up;
      T.note(t0 + L[i + 1] * beat, beat * 0.9, f, { wave: 'pulse', mix: ['tri', 0.55], vol: 0.1, a: 0.02, d: 0.3, s: 0.5, r: 0.3, vib: 0.004 });
    }
    if (rand() < 0.5) T.note(t0 + 3 * beat, 0.05, freq(['D6', 'A5'][Math.floor(rand() * 2)]), { wave: 'sine', vol: 0.03, a: 0.002, d: 0.1, s: 0, r: 0.08 });
  }
  T.soften(fury ? 3200 : 2600);
  T.echo(beat * (fury ? 0.75 : 1.5), 0.32, 0.35);
  save(file, T.buf, 0.6);
}
king('assets/propio/musica_rey.wav', 92, false);
king('assets/propio/musica_rey_furia.wav', 118, true);
// --- R3.6b: el menú del jugador. Abrir: un roce de cuero y dos notas que suben (Sol, Do). Cerrar: lo mismo al revés,
// más corto. Pestaña: un golpecito de papel.
(function menu() {
  let T = track(0.32);
  T.noise(0, 0.09, { vol: 0.35, a: 0.01, lo: 900, hi: 2500, hi2: 5200, seed: 61 });
  T.note(0.02, 0.05, freq('G5'), { wave: 'sine', mix: ['tri', 0.25], vol: 0.12, a: 0.003, d: 0.06, s: 0.3, r: 0.08 });
  T.note(0.08, 0.07, freq('C6'), { wave: 'sine', mix: ['tri', 0.25], vol: 0.12, a: 0.003, d: 0.08, s: 0.3, r: 0.12 });
  T.soften(7000);
  save('assets/propio/menu_abrir.wav', T.buf, 0.45);
  T = track(0.24);
  T.noise(0, 0.07, { vol: 0.3, a: 0.004, lo: 700, hi: 3800, hi2: 1800, seed: 62 });
  T.note(0.01, 0.04, freq('C6'), { wave: 'sine', mix: ['tri', 0.25], vol: 0.1, a: 0.003, d: 0.05, s: 0.3, r: 0.08 });
  T.note(0.06, 0.05, freq('G5'), { wave: 'sine', mix: ['tri', 0.25], vol: 0.1, a: 0.003, d: 0.06, s: 0.3, r: 0.1 });
  T.soften(7000);
  save('assets/propio/menu_cerrar.wav', T.buf, 0.4);
  T = track(0.1);
  T.noise(0, 0.045, { vol: 0.5, a: 0.002, lo: 1800, hi: 6500, seed: 63 });
  T.note(0, 0.012, 1250, { wave: 'sine', vol: 0.12, a: 0.001, d: 0.02, s: 0.1, r: 0.02 });
  save('assets/propio/menu_pestana.wav', T.buf, 0.4);
})();
// --- R3.9: los premios. Un motivo propio (Do, Sol, Mi, La: sube una quinta, baja, y salta a la sexta) que cada
// premio completa un poco más: el nivel dice las tres primeras notas, el pedazo de corazón las cuatro y una
// cadencia, el corazón entero el motivo dos veces, armonizado, y un acorde largo. Mono, 22 kHz y cortos (en la web
// Godot guarda cada sonido descomprimido y nunca lo suelta: docs/decisiones-iphone.md). 'nota' es una campanita
// que se reusa con otro tono (cada punto de atributo, cada corazón que se llena).
(function premios() {
  const bell = (T, t, f, vol, len = 0.5) => {
    T.note(t, 0.02, f, { wave: 'sine', vol, a: 0.002, d: len, s: 0.0, r: len * 0.6 });
    T.note(t, 0.02, f * 2, { wave: 'sine', vol: vol * 0.35, a: 0.002, d: len * 0.4, s: 0.0, r: len * 0.3 });
    T.note(t, 0.02, f * 3.01, { wave: 'sine', vol: vol * 0.12, a: 0.002, d: len * 0.2, s: 0.0, r: len * 0.2 });
  };
  const lead = { wave: 'pulse', mix: ['tri', 0.65], a: 0.008, d: 0.1, s: 0.55, r: 0.12 };
  // La nota (0,4 s): Do5, campana con un brillo arriba.
  let T = track(0.4);
  bell(T, 0, freq('C5'), 0.3, 0.32);
  save('assets/propio/nota.wav', T.buf, 0.5);
  // Nivel (0,95 s): Do Sol Mi rápidas y Sol arriba con el acorde.
  T = track(0.95);
  [['C5', 0], ['G5', 0.09], ['E5', 0.18]].forEach(([n, t]) => T.note(t, 0.08, freq(n), { ...lead, vol: 0.12 }));
  for (const [n, v] of [['G5', 0.12], ['E5', 0.07], ['C5', 0.07], ['C4', 0.1]])
    T.note(0.28, 0.35, freq(n), { ...lead, vol: v, d: 0.25, s: 0.4, r: 0.3 });
  bell(T, 0.28, freq('C6'), 0.08, 0.4);
  T.echo(0.12, 0.25, 0.2);
  T.soften(6000);
  save('assets/propio/fanfarria_nivel.wav', T.buf, 0.55);
  // Pedazo de corazón (1,7 s): el motivo entero, más despacio, y una cadencia Fa → Do con campana.
  T = track(1.7);
  [['C5', 0], ['G5', 0.14], ['E5', 0.28], ['A5', 0.42]].forEach(([n, t]) => T.note(t, 0.12, freq(n), { ...lead, vol: 0.12 }));
  for (const [n, v] of [['F5', 0.08], ['A4', 0.06], ['F3', 0.09]]) T.note(0.58, 0.22, freq(n), { ...lead, vol: v, d: 0.2, s: 0.5, r: 0.15 });
  for (const [n, v] of [['G5', 0.11], ['E5', 0.07], ['C5', 0.07], ['C3', 0.1]])
    T.note(0.82, 0.5, freq(n), { ...lead, vol: v, d: 0.4, s: 0.45, r: 0.4, vib: 0.005 });
  bell(T, 0.82, freq('C6'), 0.1, 0.7);
  T.echo(0.15, 0.28, 0.22);
  T.soften(5500);
  save('assets/propio/fanfarria_pedazo.wav', T.buf, 0.55);
  // Corazón entero (3,6 s): el motivo, su respuesta una cuarta arriba (Fa Do La Re), un pasaje que sube y el acorde
  // largo de Do con la campana arriba. Bajo y armonía debajo de cada frase.
  T = track(3.6);
  const step = 0.17;
  const phrase = (t0, notes, bass) => {
    notes.forEach((n, i) => T.note(t0 + i * step, step * 0.85, freq(n), { ...lead, vol: 0.12 }));
    T.note(t0, step * 4, freq(bass), { wave: 'tri', vol: 0.14, a: 0.02, d: 0.3, s: 0.7, r: 0.15 });
  };
  phrase(0, ['C5', 'G5', 'E5', 'A5'], 'C3');
  phrase(step * 4, ['F5', 'C6', 'A5', 'D6'], 'F2');
  const run = ['G5', 'A5', 'B5', 'D6'];
  run.forEach((n, i) => T.note(step * 8 + i * 0.09, 0.08, freq(n), { ...lead, vol: 0.1 }));
  T.note(step * 8, 0.36, freq('G2'), { wave: 'tri', vol: 0.14, a: 0.02, d: 0.3, s: 0.7, r: 0.1 });
  const end = step * 8 + 0.4;
  for (const [n, v] of [['E6', 0.1], ['C6', 0.09], ['G5', 0.07], ['E5', 0.06], ['C4', 0.1], ['C3', 0.12]])
    T.note(end, 1.3, freq(n), { ...lead, vol: v, d: 0.8, s: 0.4, r: 0.8, vib: 0.006 });
  bell(T, end, freq('C6'), 0.12, 1.2);
  bell(T, end + 0.3, freq('G6'), 0.06, 0.8);
  T.note(end, 0.05, freq('C2'), { wave: 'sine', vol: 0.35, a: 0.003, d: 0.3, s: 0.2, r: 0.4 });
  T.echo(0.17, 0.3, 0.24);
  T.soften(5200);
  save('assets/propio/fanfarria_corazon.wav', T.buf, 0.6);
})();
