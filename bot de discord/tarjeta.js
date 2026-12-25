// Tarjeta de llegada (cielo, marco y logo de ShenKai DB) y la letra tallada que usa el medidor de poder
const fs = require('fs');
const path = require('path');
const { createCanvas, loadImage, GlobalFonts } = require('@napi-rs/canvas');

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

// ---------- tarjeta de llegada: estilo del banner de ShenKai DB ----------
if (fs.existsSync('C:/Windows/Fonts/ariblk.ttf')) GlobalFonts.registerFromPath('C:/Windows/Fonts/ariblk.ttf', 'Negra');
let logo;
function nube(x, X, Y, s) {
  const L = [[-95, 8, 38], [-45, -22, 52], [25, -34, 60], [85, -4, 44], [125, 16, 28]];
  const forma = (r, dy) => { x.beginPath(); for (const [a, b, w] of L) { x.moveTo(X + (a + w + r) * s, Y + (b + dy) * s); x.arc(X + a * s, Y + (b + dy) * s, (w + r) * s, 0, 7); } x.fill(); };
  const corta = (h) => { x.beginPath(); x.rect(X - 160 * s, Y - 130 * s, 330 * s, (130 + h) * s); x.clip(); };
  x.save(); corta(44); x.fillStyle = '#1d3f63'; forma(3, 0); corta(41); x.fillStyle = '#e9d9b4'; forma(0, 0); x.fillStyle = '#fdf4dc'; forma(-5, -7); x.restore();
  x.fillStyle = '#1d3f63'; x.fillRect(X - 100 * s, Y + 41 * s, 230 * s, 3 * s);
}
function cielo(x, W, H) {
  const g = x.createLinearGradient(0, 0, 0, H); g.addColorStop(0, '#1a63cc'); g.addColorStop(1, '#3f97ee'); x.fillStyle = g; x.fillRect(0, 0, W, H);
}
function marco(x, W, H) {
  for (const [m, q, l] of [[4, '#7c2208', 8], [8, '#f39a1d', 7], [13, '#c8330f', 3]]) { x.strokeStyle = q; x.lineWidth = l; x.strokeRect(m, m, W - 2 * m, H - 2 * m); }
}
function letrero(x, t, X, Y, alto, max, color) { // letra gorda con borde y relieve negro; se encoge si no cabe
  const fuente = () => (x.font = `${alto}px Negra, "Segoe UI Emoji", "Segoe UI", sans-serif`); fuente();
  while (alto > 22 && x.measureText(t).width > max) { alto -= 2; fuente(); }
  x.lineJoin = 'round'; x.textBaseline = 'middle'; x.strokeStyle = '#0b0b0b'; x.lineWidth = alto * 0.2;
  for (let q = 0; q <= alto * 0.08; q++) x.strokeText(t, X + q * 0.6, Y + q, max);
  x.fillStyle = color; x.fillText(t, X, Y, max);
}
async function tarjeta(foto, nombre) {
  logo ??= await loadImage(path.join(ARTE, 'shenkai_logo.png'));
  const cara = await loadImage(foto), W = 1000, H = 380, c = createCanvas(W, H), x = c.getContext('2d');
  x.imageSmoothingQuality = 'high';
  cielo(x, W, H); nube(x, 430, 75, 0.42); nube(x, 330, 322, 0.36); nube(x, 900, 330, 0.3);
  const cx = 140, cy = 190, r = 82;
  for (const [k, q] of [[16, '#0b0b0b'], [12, '#ff9310'], [3, '#0b0b0b']]) { x.fillStyle = q; x.beginPath(); x.arc(cx, cy, r + k, 0, 7); x.fill(); }
  x.save(); x.beginPath(); x.arc(cx, cy, r, 0, 7); x.clip(); x.drawImage(cara, cx - r, cy - r, 2 * r, 2 * r); x.restore();
  letrero(x, nombre, 268, 168, 66, 300, '#ffd91a');
  letrero(x, 'has landed!', 268, 230, 32, 300, '#fdf4dc');
  x.drawImage(logo, 583, 90, 400, 200);
  marco(x, W, H);
  return c.encode('png');
}
module.exports = { tarjeta, cargar, titulo, sabe, hoja };
