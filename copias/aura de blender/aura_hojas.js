// renders de piezas.js -> hojas de 1024 (celdas de 146x341, 7 columnas): c_llama (3 llamas x 7 cuadros), c_luz (igual) y c_extras (fila 1 color, fila 2 luz)
const fs = require('fs'), path = require('path'), zlib = require('zlib');
const { createCanvas, loadImage } = require('C:/Users/usuario/Bot Discord PRUEBASDB/node_modules/@napi-rs/canvas');
const D = __dirname, W = 146, H = 341;
const T = Array.from({ length: 256 }, (_, n) => { for (let k = 0; k < 8; k++) n = n & 1 ? 0xedb88320 ^ (n >>> 1) : n >>> 1; return n >>> 0; });
function png(w, h, d) { const crc = (b) => { let c = 0xffffffff; for (const x of b) c = T[(c ^ x) & 255] ^ (c >>> 8); return (c ^ 0xffffffff) >>> 0; }, ch = (t, b0) => { const l = Buffer.alloc(4); l.writeUInt32BE(b0.length); const b = Buffer.concat([Buffer.from(t), b0]), c = Buffer.alloc(4); c.writeUInt32BE(crc(b)); return Buffer.concat([l, b, c]); }; const ih = Buffer.alloc(13); ih.writeUInt32BE(w, 0); ih.writeUInt32BE(h, 4); ih[8] = 8; ih[9] = 6; const s = Buffer.alloc(h * (w * 4 + 1)); for (let y = 0; y < h; y++) d.copy(s, y * (w * 4 + 1) + 1, y * w * 4, (y + 1) * w * 4); return Buffer.concat([Buffer.from([137, 80, 78, 71, 13, 10, 26, 10]), ch('IHDR', ih), ch('IDAT', zlib.deflateSync(s)), ch('IEND', Buffer.alloc(0))]); }
const blur = (a, s) => { const r = Math.ceil(s * 2.5), k = []; let t = 0; for (let i = -r; i <= r; i++) { const v = Math.exp(-i * i / (2 * s * s)); k.push(v); t += v; } const pasa = (src, dx, dy) => { const o = new Float32Array(W * H); for (let y = 0; y < H; y++) for (let x = 0; x < W; x++) { let v = 0; for (let i = -r; i <= r; i++) { const X = x + dx * i, Y = y + dy * i; if (X >= 0 && Y >= 0 && X < W && Y < H) v += src[Y * W + X] * k[i + r]; } o[y * W + x] = v / t; } return o; }; return pasa(pasa(a, 1, 0), 0, 1); };
const celdas = async (f, n) => { const im = await loadImage(path.join(D, f)), out = []; for (let i = 0; i < n; i++) { const c = createCanvas(W, H), x = c.getContext('2d'); x.imageSmoothingQuality = 'high'; x.drawImage(im, i * W * 2, 0, W * 2, H * 2, 0, 0, W, H); const d = x.getImageData(0, 0, W, H).data; out.push(Float32Array.from({ length: W * H }, (_, p) => d[p * 4 + 3] / 255)); } return out; };
const orilla = (a) => { let m = 0; for (let p = 0; p < W * H; p++) { const i = p % W, j = (p / W) | 0, e = Math.min(i, W - 1 - i, j, H - 1 - j); if (e < 6) { if (e === 0) m = Math.max(m, a[p]); a[p] *= e / 6; } } return m; };
const halo = (a, k1, k2) => { const b1 = blur(a, 3.2), b2 = blur(a, 9); return a.map((v, p) => 1 - (1 - v) * (1 - Math.min(1, b1[p] * k1)) * (1 - Math.min(1, b2[p] * k2))); };
const hoja = (n, cel) => { const d = Buffer.alloc(1024 * 1024 * 4, 255); for (let p = 3; p < d.length; p += 4) d[p] = 0; cel.forEach((fila, r) => fila.forEach((a, c) => { for (let j = 0; j < H; j++) for (let i = 0; i < W; i++) d[((r * H + j) * 1024 + c * W + i) * 4 + 3] = Math.round(Math.min(1, a[j * W + i]) * 255); })); fs.writeFileSync(path.join(D, n), png(1024, 1024, d)); };
(async () => {
  const L = [[], [], []], N = [[], [], []]; let mx = 0;
  for (let k = 0; k < 7; k++) { const a = await celdas(`z_L_${k}.png`, 3), b = await celdas(`z_N_${k}.png`, 3); for (let v = 0; v < 3; v++) { const h = halo(a[v], 0.45, 0.4); mx = Math.max(mx, orilla(h)); orilla(b[v]); L[v].push(h); N[v].push(b[v]); } }
  const xl = (await celdas('z_XL.png', 7)).map((a) => { const h = halo(a, 0.8, 0.9); orilla(h); return h; }), xn = await celdas('z_XN.png', 7); xn.forEach(orilla);
  hoja('c_llama.png', L); hoja('c_luz.png', N); hoja('c_extras.png', [xl, xn]); console.log('orilla más alta', mx.toFixed(2));
  // vista previa: las 7 fases de cada llama y los extras
  const c = createCanvas(1022, 341 * 4), x = c.getContext('2d'), im = x.createImageData(1022, 1364), t = [255, 215, 10], cl = [255, 250, 170];
  const pinta = (r, k, a, b) => { for (let j = 0; j < H; j++) for (let i = 0; i < W; i++) { const p = j * W + i, o = ((r * H + j) * 1022 + k * W + i) * 4; for (let q = 0; q < 3; q++) { let v = [66, 68, 72][q]; v += (t[q] - v) * a[p]; v += (cl[q] - v) * b[p]; im.data[o + q] = v; } im.data[o + 3] = 255; } };
  for (let v = 0; v < 3; v++) for (let k = 0; k < 7; k++) pinta(v, k, L[v][k], N[v][k]); for (let k = 0; k < 7; k++) pinta(3, k, xl[k], xn[k]);
  x.putImageData(im, 0, 0); fs.writeFileSync(path.join(D, 'c_previa.png'), c.toBuffer('image/png'));
})();
