const fs = require('fs'), zlib = require('zlib');
function decode(file) {
  const b = fs.readFileSync(file); let o = 8, w, h, bd, ct, pal, trns; const idat = [];
  while (o < b.length) {
    const len = b.readUInt32BE(o), type = b.toString('ascii', o + 4, o + 8), d = b.subarray(o + 8, o + 8 + len);
    if (type === 'IHDR') { w = d.readUInt32BE(0); h = d.readUInt32BE(4); bd = d[8]; ct = d[9]; if (d[12]) throw new Error('interlaced ' + file); }
    else if (type === 'PLTE') pal = d; else if (type === 'tRNS') trns = d; else if (type === 'IDAT') idat.push(d);
    o += 12 + len;
  }
  const ch = { 0: 1, 2: 3, 3: 1, 4: 2, 6: 4 }[ct], raw = zlib.inflateSync(Buffer.concat(idat));
  const stride = Math.ceil(w * ch * bd / 8), bpp = Math.max(1, ch * bd >> 3), px = Buffer.alloc(w * h * 4);
  let prev = Buffer.alloc(stride);
  for (let y = 0; y < h; y++) {
    const f = raw[y * (stride + 1)], line = Buffer.from(raw.subarray(y * (stride + 1) + 1, (y + 1) * (stride + 1)));
    for (let i = 0; i < stride; i++) {
      const a = i >= bpp ? line[i - bpp] : 0, u = prev[i], c = i >= bpp ? prev[i - bpp] : 0;
      let p = 0;
      if (f === 1) p = a; else if (f === 2) p = u; else if (f === 3) p = (a + u) >> 1;
      else if (f === 4) { const q = a + u - c, pa = Math.abs(q - a), pb = Math.abs(q - u), pc = Math.abs(q - c); p = pa <= pb && pa <= pc ? a : pb <= pc ? u : c; }
      line[i] = (line[i] + p) & 255;
    }
    prev = line;
    for (let x = 0; x < w; x++) {
      let r, g, bl, al = 255;
      if (bd < 8) {
        const v = (line[(x * bd) >> 3] >> (8 - bd - (x * bd) % 8)) & ((1 << bd) - 1);
        if (ct === 3) { r = pal[v * 3]; g = pal[v * 3 + 1]; bl = pal[v * 3 + 2]; al = trns && v < trns.length ? trns[v] : 255; }
        else r = g = bl = Math.round(v * 255 / ((1 << bd) - 1));
      } else {
        const s = bd / 8, at = k => line[(x * ch + k) * s];
        if (ct === 3) { const v = at(0); r = pal[v * 3]; g = pal[v * 3 + 1]; bl = pal[v * 3 + 2]; al = trns && v < trns.length ? trns[v] : 255; }
        else if (ct === 6) { r = at(0); g = at(1); bl = at(2); al = at(3); }
        else if (ct === 2) { r = at(0); g = at(1); bl = at(2); }
        else { r = g = bl = at(0); if (ct === 4) al = at(1); }
      }
      px.set([r, g, bl, al], (y * w + x) * 4);
    }
  }
  return { w, h, px };
}
const CRC = Array.from({ length: 256 }, (_, n) => { let c = n; for (let k = 0; k < 8; k++) c = c & 1 ? 0xedb88320 ^ (c >>> 1) : c >>> 1; return c >>> 0; });
function encode(file, { w, h, px }) {
  const chunk = (t, d) => {
    const b = Buffer.alloc(12 + d.length); b.writeUInt32BE(d.length, 0); b.write(t, 4); d.copy(b, 8);
    let c = 0xffffffff; for (const v of b.subarray(4, 8 + d.length)) c = CRC[(c ^ v) & 255] ^ (c >>> 8);
    b.writeUInt32BE((c ^ 0xffffffff) >>> 0, 8 + d.length); return b;
  };
  const ih = Buffer.alloc(13); ih.writeUInt32BE(w, 0); ih.writeUInt32BE(h, 4); ih[8] = 8; ih[9] = 6;
  const raw = Buffer.alloc(h * (w * 4 + 1));
  for (let y = 0; y < h; y++) px.copy(raw, y * (w * 4 + 1) + 1, y * w * 4, (y + 1) * w * 4);
  fs.writeFileSync(file, Buffer.concat([Buffer.from([137, 80, 78, 71, 13, 10, 26, 10]), chunk('IHDR', ih), chunk('IDAT', zlib.deflateSync(raw)), chunk('IEND', Buffer.alloc(0))]));
}

function canvas(w, h, fill) { const px = Buffer.alloc(w * h * 4); if (fill) for (let i = 0; i < w * h; i++) px.set(fill, i * 4); return { w, h, px }; }
function blit(dst, src, sx, sy, sw, sh, dx, dy, scale = 1, map) {
  for (let y = 0; y < sh * scale; y++) for (let x = 0; x < sw * scale; x++) {
    const ix = sx + (x / scale | 0), iy = sy + (y / scale | 0), tx = dx + x, ty = dy + y;
    if (ix < 0 || iy < 0 || ix >= src.w || iy >= src.h || tx < 0 || ty < 0 || tx >= dst.w || ty >= dst.h) continue;
    const s = (iy * src.w + ix) * 4, a = src.px[s + 3] / 255; if (!a) continue;
    let rgb = [src.px[s], src.px[s + 1], src.px[s + 2]];
    if (map) rgb = map.get(rgb.join()) || rgb;
    const t = (ty * dst.w + tx) * 4, da = dst.px[t + 3] / 255, oa = a + da * (1 - a);
    for (let c = 0; c < 3; c++) dst.px[t + c] = Math.round((rgb[c] * a + dst.px[t + c] * da * (1 - a)) / oa);
    dst.px[t + 3] = Math.round(oa * 255);
  }
}
module.exports = { decode, encode, canvas, blit };
