// Tarjeta de llegada: la foto de la persona dentro del aro de Shenlong, con la letra tallada del juego
const fs = require('fs');
const path = require('path');
const { createCanvas, loadImage } = require('@napi-rs/canvas');

const ARTE = path.join(__dirname, 'arte');
const U = 9.4; // puntos por unidad en la hoja de letras; una letra mide 94 de alto
const HUESO = 'rgb(244,236,218)', TINTA = 'rgb(10,12,12)', RUBI = 'rgb(196,28,40)', JADE = 'rgb(88,196,130)';

const mapa = {}; // letra -> [x, fila, ancho en la hoja, ancho en unidades]
for (const m of fs.readFileSync(path.join(ARTE, 'letras.txt'), 'utf8').matchAll(/\["(.)"\]=\{(\d+),(\d+),(\d+),([\d.]+)\}/g)) mapa[m[1]] = m.slice(2, 6).map(Number);

let arte;
const cargar = () => (arte ??= Promise.all(['letras', 'altar', 'shenaro'].map((n) => loadImage(path.join(ARTE, n + '.png')))));

const hojas = {};
function hoja(letras, color) { // la hoja de letras teñida de un color
  if (!hojas[color]) {
    const c = createCanvas(letras.width, letras.height), g = c.getContext('2d');
    g.drawImage(letras, 0, 0);
    g.globalCompositeOperation = 'source-in';
    g.fillStyle = color;
    g.fillRect(0, 0, c.width, c.height);
    hojas[color] = c;
  }
  return hojas[color];
}
const sabe = (t) => t.trim() !== '' && [...t].every((c) => c === ' ' || mapa[c]);
const ancho = (t) => (([...t].reduce((x, c) => x + (c === ' ' ? 4.2 : mapa[c][3] + 1.05), 0) - 1.05) * U) / 94;

function pasa(g, im, t, x, y, alto) {
  const s = alto / 94;
  for (const c of t) {
    if (c === ' ') { x += 4.2 * U * s; continue; }
    const [lx, fila, lw, w] = mapa[c];
    g.drawImage(im, lx, 4 + fila * 130, lw, 126, x - 0.7 * U * s, y - 2.8 * U * s, lw * s, 126 * s);
    x += (w + 1.05) * U * s;
  }
}
function titulo(g, letras, t, x, y, alto, max, color) { // se encoge si no cabe
  const an = ancho(t) * alto;
  if (an > max) { y += (alto * (1 - max / an)) / 2; alto *= max / an; }
  const b = Math.max(2.5, alto * 0.075), negra = hoja(letras, TINTA);
  for (let i = 0; i < 16; i++) pasa(g, negra, t, x + Math.cos((i * Math.PI) / 8) * b, y + Math.sin((i * Math.PI) / 8) * b + b * 0.4, alto);
  pasa(g, hoja(letras, color), t, x, y, alto);
}

async function tarjeta(foto, nombre, numero) {
  const [letras, altar, aro] = await cargar();
  const W = 1000, H = 380, c = createCanvas(W, H), g = c.getContext('2d');
  g.drawImage(altar, 330, 120, 1150, (1150 * H) / W, 0, 0, W, H);
  g.fillStyle = 'rgba(3,12,12,0.33)';
  g.fillRect(0, 0, W, H);

  const k = 0.6, ox = 34, oy = 6, cx = ox + 224 * k, cy = oy + 376 * k, r = 163 * k;
  const cara = await loadImage(foto);
  g.save();
  g.beginPath(); g.arc(cx, cy, r, 0, Math.PI * 2); g.clip();
  g.drawImage(cara, cx - r, cy - r + 8, 2 * r, 2 * r);
  g.restore();
  g.drawImage(aro, 0, 0, 512, 608, ox, oy, 512 * k, 608 * k);

  const X = 392, may = nombre.toLocaleUpperCase('es');
  titulo(g, letras, 'NEW WARRIOR', X, 84, 40, 560, JADE);
  if (sabe(may)) titulo(g, letras, may, X, 154, 78, 560, HUESO);
  else { // nombres con signos o letras que no están talladas
    let t = 66;
    const fuente = () => (g.font = `bold ${t}px "Segoe UI", "Segoe UI Emoji", Arial, sans-serif`);
    fuente();
    while (t > 24 && g.measureText(nombre).width > 560) { t -= 3; fuente(); }
    g.textBaseline = 'middle'; g.lineJoin = 'round'; g.lineWidth = 9; g.strokeStyle = TINTA; g.fillStyle = HUESO;
    g.strokeText(nombre, X, 193, 570); g.fillText(nombre, X, 193, 570);
  }
  titulo(g, letras, 'ARRIVAL ' + numero, X, 270, 30, 560, 'rgb(232,80,84)');
  g.fillStyle = RUBI; g.fillRect(0, H - 5, W, 5);
  g.fillStyle = 'rgba(244,236,218,0.6)'; g.fillRect(0, H - 9, W, 1.5);
  return c.encode('png');
}
module.exports = { tarjeta, cargar, titulo, sabe, hoja };
