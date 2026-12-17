// Se inyecta antes que la página (tools/web/probar_iphone.js): mide el heap del wasm, las texturas vivas en WebGL y los
// buffers de audio. Solo para pruebas: el juego publicado no lo lleva.
(() => {
  const M = (window.__mem = { wasm: 0, wasmMax: 0, tex: 0, texMax: 0, texN: 0, big: [], audio: 0, audioN: 0, t0: performance.now(), mems: [] });
  const grab = (res) => {
    const inst = res && (res.instance || res);
    if (inst && inst.exports) for (const k in inst.exports) if (inst.exports[k] instanceof WebAssembly.Memory) M.mems.push(inst.exports[k]);
    return res;
  };
  const oi = WebAssembly.instantiate, ois = WebAssembly.instantiateStreaming;
  WebAssembly.instantiate = function (...a) { return oi.apply(this, a).then(grab); };
  if (ois) WebAssembly.instantiateStreaming = function (...a) { return ois.apply(this, a).then(grab); };
  const sizes = new Map();
  let bound = null;
  const P = WebGL2RenderingContext.prototype;
  const ob = P.bindTexture;
  P.bindTexture = function (t, tex) { if (t === this.TEXTURE_2D) bound = tex; return ob.call(this, t, tex); };
  const setSize = (bytes, w, h) => {
    if (!bound) return;
    const old = sizes.get(bound) || 0;
    if (bytes > old) { M.tex += bytes - old; sizes.set(bound, bytes); }
    if (M.tex > M.texMax) M.texMax = M.tex;
    if (w * h >= 1000 * 500) M.big.push(((performance.now() - M.t0) / 1000).toFixed(1) + 's ' + w + 'x' + h);
  };
  const ots = P.texStorage2D;
  P.texStorage2D = function (t, levels, fmt, w, h) { if (t === this.TEXTURE_2D) setSize(w * h * 4 * (levels > 1 ? 1.34 : 1), w, h); return ots.apply(this, arguments); };
  const oti = P.texImage2D;
  P.texImage2D = function (t, level, ifmt, w, h) { if (t === this.TEXTURE_2D && level === 0 && typeof w === 'number' && typeof h === 'number' && arguments.length >= 9) setSize(w * h * 4, w, h); return oti.apply(this, arguments); };
  const od = P.deleteTexture;
  P.deleteTexture = function (tex) { const s = sizes.get(tex); if (s) { M.tex -= s; sizes.delete(tex); } return od.call(this, tex); };
  const AC = window.AudioContext || window.webkitAudioContext;
  if (AC) {
    const oc = AC.prototype.createBuffer;
    // audio: lo registrado como sample (queda para siempre en Godot 4.7.2). Godot además copia el buffer entero en
    // cada reproducción (_duplicateAudioBuffer): esas copias viven mientras suena y se suman aparte (acumulado).
    AC.prototype.createBuffer = function (ch, len, rate) {
      const bytes = ch * len * 4;
      M.audioRate = this.sampleRate;
      if (/register_stream/.test(new Error().stack || '')) { M.audio += bytes; M.audioN++; } else M.audioCopias = (M.audioCopias || 0) + bytes;
      return oc.apply(this, arguments);
    };
  }
  setInterval(() => {
    let w = 0;
    for (const m of M.mems) w = Math.max(w, m.buffer.byteLength);
    M.wasm = w; if (w > M.wasmMax) M.wasmMax = w;
  }, 200);
})();
