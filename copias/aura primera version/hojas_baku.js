// junta los renders de Blender: hojas blancas + transparencia (3x2 por hoja) y una vista previa con color
const fs = require('fs'), path = require('path');
const { createCanvas, loadImage } = require('C:/Users/usuario/Bot Discord PRUEBASDB/node_modules/@napi-rs/canvas');
const D = __dirname, W = 341, H = 512;
(async () => {
  const A = {};
  for (const n of ['llama', 'nucleo']) { A[n] = []; for (let f = 0; f < 12; f++) { const c = createCanvas(W, H), x = c.getContext('2d'); x.drawImage(await loadImage(path.join(D, `r_${n}_${f}.png`)), 0, 0); const d = x.getImageData(0, 0, W, H).data, a = new Uint8Array(W * H); let borde = 0; for (let p = 0; p < W * H; p++) { a[p] = d[p * 4 + 3]; const i = p % W, j = (p / W) | 0; if ((i < 2 || i > W - 3 || j < 2 || j > H - 3)) { borde = Math.max(borde, a[p]); a[p] = 0; } } if (borde > 8) console.log('toca el borde', n, f, borde); A[n].push(a); }
    for (let h = 0; h < 2; h++) { const c = createCanvas(1024, 1024), x = c.getContext('2d'), im = x.createImageData(1024, 1024); im.data.fill(255); for (let p = 3; p < im.data.length; p += 4) im.data[p] = 0;
      for (let k = 0; k < 6; k++) for (let j = 0; j < H; j++) for (let i = 0; i < W; i++) im.data[(((((k / 3) | 0) * H + j) * 1024) + (k % 3) * W + i) * 4 + 3] = A[n][h * 6 + k][j * W + i];
      // los píxeles a cero conservan el blanco: se escribe el PNG a mano para no perderlo
      fs.writeFileSync(path.join(D, `b_${n}_${h + 1}.png`), png(1024, 1024, Buffer.from(im.data))); } }
  const c = createCanvas(W * 6, H), x = c.getContext('2d'), im = x.createImageData(W * 6, H), T = [[255, 205, 40], [255, 205, 40], [255, 205, 40], [255, 205, 40], [70, 165, 255], [255, 40, 45]];
  for (let k = 0; k < 6; k++) for (let j = 0; j < H; j++) for (let i = 0; i < W; i++) { const p = j * W + i, o = (j * W * 6 + k * W + i) * 4, g = A.llama[k * 2][p] / 255 * 0.9, n = A.nucleo[k * 2][p] / 255 * 0.95, bg = k % 2 ? [120, 160, 205] : [48, 62, 50]; const cu = i > 142 && i < 199 && j > 290 && j < 488; for (let q = 0; q < 3; q++) { let v = (cu ? 90 : bg[q]) * (1 - g) + T[k][q] * g; v = v * (1 - n) + (T[k][q] + (255 - T[k][q]) * 0.72) * n; im.data[o + q] = v; } im.data[o + 3] = 255; }
  x.putImageData(im, 0, 0); fs.writeFileSync(path.join(D, 'b_previa.png'), c.toBuffer('image/png'));
})();
const zlib = require('zlib'), T = Array.from({ length: 256 }, (_, n) => { for (let k = 0; k < 8; k++) n = n & 1 ? 0xedb88320 ^ (n >>> 1) : n >>> 1; return n >>> 0; });
function png(w, h, d) { const crc = (b) => { let c = 0xffffffff; for (const x of b) c = T[(c ^ x) & 255] ^ (c >>> 8); return (c ^ 0xffffffff) >>> 0; }, ch = (t, b0) => { const l = Buffer.alloc(4); l.writeUInt32BE(b0.length); const b = Buffer.concat([Buffer.from(t), b0]), c = Buffer.alloc(4); c.writeUInt32BE(crc(b)); return Buffer.concat([l, b, c]); }; const ih = Buffer.alloc(13); ih.writeUInt32BE(w, 0); ih.writeUInt32BE(h, 4); ih[8] = 8; ih[9] = 6; const s = Buffer.alloc(h * (w * 4 + 1)); for (let y = 0; y < h; y++) d.copy(s, y * (w * 4 + 1) + 1, y * w * 4, (y + 1) * w * 4); return Buffer.concat([Buffer.from([137, 80, 78, 71, 13, 10, 26, 10]), ch('IHDR', ih), ch('IDAT', zlib.deflateSync(s)), ch('IEND', Buffer.alloc(0))]); }
