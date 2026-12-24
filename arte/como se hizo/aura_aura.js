// Aura 2D del usuario -> hojas animadas (12 cuadros, 3x2 por hoja de 1024) en blanco + transparencia, para teñir en el juego
const fs = require('fs'), zlib = require('zlib'), path = require('path');
const DIR = __dirname, W = 1122, H = 1402, raw = fs.readFileSync(path.join(DIR, 'aura.rgb'));
const MX = 75, TOP = 300, BOT = 24, CW = W + MX * 2, CH = H + TOP + BOT, N = CW * CH;
const sm = (a, b, x) => { x = Math.min(1, Math.max(0, (x - a) / (b - a))); return x * x * (3 - 2 * x); };

// ---- 1. quitar el fondo gris: transparencia (llama) y núcleo claro ----
const llama = new Float32Array(N), claro = new Float32Array(N), rayo = new Uint8Array(N);
for (let y = 0; y < H; y++) for (let x = 0; x < W; x++) {
  const i = (y * W + x) * 3, r = raw[i], g = raw[i + 1], b = raw[i + 2], o = (y + TOP) * CW + x + MX;
  llama[o] = Math.min(1, Math.max(0, (r - 80) / 170));
  claro[o] = r > 190 ? sm(85, 215, b) : 0;
  if (r > 235 && g > 225 && b > 196) rayo[o] = 1;
}
// ---- 2. rayos: manchas blancas alargadas; se separan y se rellena el hueco ----
const comp = new Int32Array(N).fill(-1), comps = [];
for (let s = 0; s < N; s++) if (rayo[s] && comp[s] < 0) {
  const pila = [s], id = comps.length; comp[s] = id; let n = 0, x0 = 1e9, x1 = 0, y0 = 1e9, y1 = 0;
  while (pila.length) { const p = pila.pop(), x = p % CW, y = (p / CW) | 0; n++; x0 = Math.min(x0, x); x1 = Math.max(x1, x); y0 = Math.min(y0, y); y1 = Math.max(y1, y);
    for (let dy = -4; dy <= 4; dy++) for (let dx = -4; dx <= 4; dx++) { const q = p + dy * CW + dx; if (q >= 0 && q < N && rayo[q] && comp[q] < 0) { comp[q] = id; pila.push(q); } } }
  comps.push({ n, x0, x1, y0, y1, l: Math.hypot(x1 - x0, y1 - y0) });
}
const buenos = comps.map((c, i) => ({ ...c, i })).filter((c) => c.l > 45 && c.n > 60);
const cerca = new Int32Array(N).fill(-1), dist = new Float32Array(N).fill(99); const RAD = 24;
buenos.forEach((c, k) => { for (let y = c.y0; y <= c.y1; y++) for (let x = c.x0; x <= c.x1; x++) { const p = y * CW + x; if (comp[p] !== c.i) continue;
  for (let dy = -RAD; dy <= RAD; dy++) for (let dx = -RAD; dx <= RAD; dx++) { const d = Math.hypot(dx, dy), q = p + dy * CW + dx; if (d <= RAD && q >= 0 && q < N && d < dist[q]) { dist[q] = d; cerca[q] = k; } } } });
const conRayo = [llama.slice(), claro.slice()];
for (const A of [llama, claro]) { // relleno: se propaga desde el borde y se suaviza
  const m = []; for (let p = 0; p < N; p++) if (cerca[p] >= 0) { m.push(p); A[p] = 0; }
  const hecho = new Uint8Array(N); let falta = m;
  while (falta.length) { const ok = [], no = []; for (const p of falta) { let s = 0, n = 0; for (const d of [1, -1, CW, -CW, CW + 1, CW - 1, -CW + 1, -CW - 1]) { const q = p + d; if (q >= 0 && q < N && (cerca[q] < 0 || hecho[q])) { s += A[q]; n++; } } if (n) ok.push([p, s / n]); else no.push(p); } if (!ok.length) break; for (const [p, v] of ok) { A[p] = v; hecho[p] = 1; } falta = no; }
  for (let k = 0; k < 80; k++) for (const p of m) A[p] = (A[p + 1] + A[p - 1] + A[p + CW] + A[p - CW]) / 4;
}
// ---- 3. puntas de arriba: cada llama cortada se prolonga afinándose ----
const f0 = TOP + 1, seg = []; let ini = -1;
for (let x = 0; x < CW; x++) { const v = llama[f0 * CW + x] > 0.5; if (v && ini < 0) ini = x; if (!v && ini >= 0) { if (x - ini > 5) seg.push([ini, x]); ini = -1; } }
for (const A of [llama, claro, ...conRayo]) {
  const fila = A.slice(f0 * CW, (f0 + 1) * CW);
  const fila2 = (x) => { if (x < 0 || x >= CW - 1) return 0; const i = x | 0, f = x - i; return fila[i] * (1 - f) + fila[i + 1] * f; };
  for (let h = 1; h < 170; h++) for (let x = 0; x < CW; x++) A[(f0 - h) * CW + x] = Math.max(A[(f0 - h) * CW + x], fila[x] * 0.9 * Math.exp(-h / 38) * sm(170, 60, h)); // el resplandor se apaga poco a poco
  for (const [a, b] of seg) {
    const c = (a + b) / 2, w = b - a, alto = Math.min(TOP - 25, 60 + w * 2.6), inc = (c - CW / 2) / CW * 0.5;
    for (let h = 0; h < alto; h++) { const s = Math.pow(1 - h / alto, 0.85), y = f0 - h; for (let x = Math.max(0, (a - 60) | 0); x < Math.min(CW, b + 60); x++) {
      const u = (x - c - inc * h) / Math.max(s, 0.02); if (Math.abs(u) > w / 2 + 28) continue; const v = fila2(c + u) * sm(w / 2 + 28, w / 2, Math.abs(u)) * (1 - 0.25 * h / alto); const o = y * CW + x; if (v > A[o]) A[o] = v; } }
  }
}
// ---- 4. animar: cada llama crece y tiembla hacia arriba y hacia fuera; el ciclo cierra ----
let sem = 7; const rnd = () => { sem = (sem * 16807) % 2147483647; return sem / 2147483647; };
const G = 32, tab = Float32Array.from({ length: G * G * G }, () => rnd() * 2 - 1);
const ruido = (x, y, z) => { const X = Math.floor(x), Y = Math.floor(y), Z = Math.floor(z), f = (t) => t * t * (3 - 2 * t), u = f(x - X), v = f(y - Y), w = f(z - Z); const g = (a, b, c) => tab[((a % G + G) % G) + ((b % G + G) % G) * G + ((c % G + G) % G) * G * G], l = (a, b, t) => a + (b - a) * t;
  return l(l(l(g(X, Y, Z), g(X + 1, Y, Z), u), l(g(X, Y + 1, Z), g(X + 1, Y + 1, Z), u), v), l(l(g(X, Y, Z + 1), g(X + 1, Y, Z + 1), u), l(g(X, Y + 1, Z + 1), g(X + 1, Y + 1, Z + 1), u), v), w); };
const FR = 12, FW = 341, FH = 512, cx = CW / 2, cy = TOP + 760;
const lee = (A, x, y) => { if (x < 0 || y < 0 || x >= CW - 1 || y >= CH - 1) return 0; const X = x | 0, Y = y | 0, u = x - X, v = y - Y, p = Y * CW + X; return (A[p] * (1 - u) + A[p + 1] * u) * (1 - v) + (A[p + CW] * (1 - u) + A[p + CW + 1] * u) * v; };
const prende = buenos.map(() => { const a = (rnd() * FR) | 0; return new Set([a, (a + 1) % FR, (a + 3) % FR]); }); // chispazo doble
const cuadros = [];
for (let f = 0; f < FR; f++) {
  const T = f / FR, gl = new Float32Array(FW * FH), co = new Float32Array(FW * FH), ca = Math.cos(T * 6.2832), sa = Math.sin(T * 6.2832);
  for (let j = 0; j < FH; j++) for (let i = 0; i < FW; i++) {
    const x = (i + 0.5) / FW * CW, y = (j + 0.5) / FH * CH, ex = (x - cx) / 480, ey = (y - cy) / 720, r = Math.hypot(ex, ey);
    const fuera = sm(0.62, 1.12, r), dx = ex * 0.62, n0 = Math.hypot(dx, 1), fx = dx / n0, fy = -1 / n0; // hacia dónde sube la llama aquí
    const n1 = ruido(x / 85 + ca * 0.8, y / 230 + sa * 0.8 + 9, 3.3) , n2 = ruido(x / 120 + sa * 0.6 + 40, y / 160 + ca * 0.6, 11.7);
    const ola = Math.sin(6.2832 * (y / 330 + T) + ex * 3), largo = (n1 * 74 + ola * 14) * (0.18 + 0.82 * fuera), lat = (n2 * 7 + Math.sin(6.2832 * (y / 420 + T) + 1.7) * 3) * (0.3 + 0.7 * fuera);
    const sx = x - fx * largo + fy * lat, sy = y - fy * largo - fx * lat; let g = 0, c = 0;
    for (let a = -1; a <= 1; a++) for (let b = -1; b <= 1; b++) { const X = sx + a * 1.2, Y = sy + b * 1.1; let vg = lee(llama, X, Y), vc = lee(claro, X, Y);
      const q = (Y | 0) * CW + (X | 0), k = q >= 0 && q < N ? cerca[q] : -1;
      if (k >= 0 && prende[k].has(f)) { const m = sm(RAD, RAD * 0.55, dist[q]); vg += (lee(conRayo[0], X, Y) - vg) * m; vc += (Math.max(lee(conRayo[1], X, Y), vc) - vc) * m; }
      g += vg; c += vc; }
    gl[j * FW + i] = g / 9; co[j * FW + i] = c / 9;
  }
  for (const A of [gl, co]) for (let j = 0; j < FH; j++) for (let i = 0; i < FW; i++) A[j * FW + i] *= sm(0, 5, Math.min(i, FW - 1 - i)) * sm(0, 5, Math.min(j, FH - 1 - j)); // que un cuadro no manche al vecino
  cuadros.push([gl, co]);
}
// ---- 5. PNG ----
const crcT = Array.from({ length: 256 }, (_, n) => { for (let k = 0; k < 8; k++) n = n & 1 ? 0xedb88320 ^ (n >>> 1) : n >>> 1; return n >>> 0; });
const crc = (b) => { let c = 0xffffffff; for (const x of b) c = crcT[(c ^ x) & 255] ^ (c >>> 8); return (c ^ 0xffffffff) >>> 0; };
const png = (file, w, h, rgba) => { const ch = (t, d) => { const l = Buffer.alloc(4); l.writeUInt32BE(d.length); const b = Buffer.concat([Buffer.from(t), d]), c = Buffer.alloc(4); c.writeUInt32BE(crc(b)); return Buffer.concat([l, b, c]); };
  const ih = Buffer.alloc(13); ih.writeUInt32BE(w, 0); ih.writeUInt32BE(h, 4); ih[8] = 8; ih[9] = 6; const s = Buffer.alloc(h * (w * 4 + 1)); for (let y = 0; y < h; y++) rgba.copy(s, y * (w * 4 + 1) + 1, y * w * 4, (y + 1) * w * 4);
  fs.writeFileSync(path.join(DIR, file), Buffer.concat([Buffer.from([137, 80, 78, 71, 13, 10, 26, 10]), ch('IHDR', ih), ch('IDAT', zlib.deflateSync(s, { level: 9 })), ch('IEND', Buffer.alloc(0))])); };
['llama', 'nucleo'].forEach((nom, capa) => { for (let h = 0; h < 2; h++) { const o = Buffer.alloc(1024 * 1024 * 4); for (let p = 0; p < 1024 * 1024; p++) o[p * 4] = o[p * 4 + 1] = o[p * 4 + 2] = 255;
  for (let k = 0; k < 6; k++) { const A = cuadros[h * 6 + k][capa], X = (k % 3) * 341, Y = ((k / 3) | 0) * 512; for (let j = 0; j < FH; j++) for (let i = 0; i < FW; i++) o[((Y + j) * 1024 + X + i) * 4 + 3] = Math.round(A[j * FW + i] * 255); }
  png(`${nom}_${h + 1}.png`, 1024, 1024, o); } });
// vista previa: seis cuadros sobre fondo oscuro/claro con tres colores
const PW = FW * 6, prev = Buffer.alloc(PW * FH * 4), tint = [[255, 205, 40], [255, 205, 40], [255, 205, 40], [255, 205, 40], [70, 165, 255], [255, 40, 45]];
for (let k = 0; k < 6; k++) { const [g, c] = cuadros[k * 2], t = tint[k]; for (let j = 0; j < FH; j++) for (let i = 0; i < FW; i++) { const p = j * FW + i, o = (j * PW + k * FW + i) * 4, bg = k % 2 ? [120, 160, 205] : [48, 62, 50]; for (let q = 0; q < 3; q++) { let v = bg[q] * (1 - g[p]) + t[q] * g[p]; const cl = t[q] + (255 - t[q]) * 0.75; v = v * (1 - c[p]) + cl * c[p]; prev[o + q] = v; } prev[o + 3] = 255; } }
png('previa.png', PW, FH, prev);
console.log('puntas', seg.length, 'rayos', buenos.length, 'lienzo', CW, CH);
