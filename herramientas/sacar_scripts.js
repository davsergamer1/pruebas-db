// Saca todos los scripts de un lugar de Roblox (.rbxl) a archivos .luau, en carpetas iguales a las del juego.
// Uso: node sacar_scripts.js "juego/archivo.rbxl" "scripts" "copias/scripts viejos"
const fs = require('fs'), path = require('path'), zlib = require('zlib');
const [, , archivo, destino, destinoViejos] = process.argv, b = fs.readFileSync(archivo);
if (b.toString('latin1', 0, 8) !== '<roblox!') throw new Error('no es un .rbxl');

const lz4 = (s, n) => { const d = Buffer.alloc(n); let i = 0, o = 0; while (i < s.length) { const t = s[i++]; let l = t >> 4; if (l === 15) { let x; do { x = s[i++]; l += x; } while (x === 255); } s.copy(d, o, i, i + l); i += l; o += l; if (i >= s.length) break;
  const off = s[i] | (s[i + 1] << 8); i += 2; let m = (t & 15) + 4; if ((t & 15) === 15) { let x; do { x = s[i++]; m += x; } while (x === 255); } for (let k = 0; k < m; k++, o++) d[o] = d[o - off]; } return d; };
const refs = (d, p, n) => { const r = []; let a = 0; for (let i = 0; i < n; i++) { const v = ((d[p + i] << 24) | (d[p + n + i] << 16) | (d[p + 2 * n + i] << 8) | d[p + 3 * n + i]) >>> 0; a += (v >>> 1) ^ -(v & 1); r.push(a); } return r; };

const clases = {}, nombre = {}, fuente = {}, clase = {}, padre = {};
for (let p = 32; p < b.length;) {
  const tipo = b.toString('latin1', p, p + 4), c = b.readUInt32LE(p + 4), n = b.readUInt32LE(p + 8), crudo = b.subarray(p + 16, p + 16 + (c || n)); p += 16 + (c || n);
  if (tipo === 'END\0') break; if (!['INST', 'PROP', 'PRNT'].includes(tipo)) continue;
  const d = !c ? crudo : crudo.readUInt32LE(0) === 0xfd2fb528 ? zlib.zstdDecompressSync(crudo) : lz4(crudo, n);
  if (tipo === 'PRNT') { const k = d.readUInt32LE(1), h = refs(d, 5, k), q = refs(d, 5 + 4 * k, k); h.forEach((x, i) => { padre[x] = q[i]; }); continue; }
  const id = d.readUInt32LE(0), ln = d.readUInt32LE(4), nom = d.toString('utf8', 8, 8 + ln); let o = 8 + ln;
  if (tipo === 'INST') { const k = d.readUInt32LE(o + 1); clases[id] = refs(d, o + 5, k); clases[id].forEach((r) => { clase[r] = nom; }); continue; }
  if (d[o++] !== 1 || (nom !== 'Name' && nom !== 'Source')) continue;
  for (const r of clases[id]) { const l = d.readUInt32LE(o); o += 4; (nom === 'Name' ? nombre : fuente)[r] = d.toString('utf8', o, o + l); o += l; }
}
const EXT = { Script: '.server.luau', LocalScript: '.client.luau', ModuleScript: '.luau' }, limpio = (s) => s.replace(/[<>:"/\\|?*\x00-\x1f]/g, '_').trim() || '_';
const usados = new Set(); let nuevos = 0, viejos = 0;
for (const r in fuente) { if (!EXT[clase[r]]) continue; const ruta = []; for (let x = +r; x !== undefined && x !== -1; x = padre[x]) ruta.unshift(limpio(nombre[x])); const viejo = ruta[1] === 'Toon_retirado' || /^Backup_/.test(ruta[1] || '');
  const base = path.join(viejo ? destinoViejos : destino, ...(viejo ? ruta.slice(1) : ruta)); let f = base + EXT[clase[r]]; for (let k = 2; usados.has(f.toLowerCase()); k++) f = `${base} (${k})${EXT[clase[r]]}`; usados.add(f.toLowerCase());
  fs.mkdirSync(path.dirname(f), { recursive: true }); fs.writeFileSync(f, fuente[r]); if (viejo) viejos++; else nuevos++; }
console.log(`scripts del juego: ${nuevos}, copias viejas: ${viejos}`);
