// Nivel de poder: sube al hablar, da la transformación sola y se mira con /scouter y /top
const fs = require('fs');
const path = require('path');
const { createCanvas, loadImage } = require('@napi-rs/canvas');
const { cargar, titulo, sabe, hoja } = require('./tarjeta');

const ARCHIVO = process.env.PODER_ARCHIVO || path.join(__dirname, 'poder.json');
const V2 = 32768, SOLO_TU = 64, JADE = 0x2e8b57, ESPERA = 60000; // un mensaje por minuto cuenta: escribir en ráfaga no sirve
// de menor a mayor: rol, poder que pide, nombre
const FORMAS = [['ssj', 1000, 'SUPER SAIYAN'], ['ssj3', 5000, 'SUPER SAIYAN 3'], ['god', 15000, 'SUPER SAIYAN GOD'], ['blue', 40000, 'SUPER SAIYAN BLUE'], ['ui', 100000, 'ULTRA INSTINCT']];
const COMANDOS = [
  { name: 'scouter', description: 'Read a power level', options: [{ type: 6, name: 'warrior', description: 'Whose power? Leave empty for yours', required: false }] },
  { name: 'top', description: 'The strongest warriors of the server' },
];
const num = (n) => n.toLocaleString('en-US');
const texto = (content) => ({ type: 10, content });

async function dibuja(foto, nombre, poder, puesto) {
  const [letras, altar] = await cargar(), W = 1000, H = 340, c = createCanvas(W, H), g = c.getContext('2d');
  g.drawImage(altar, 200, 200, 1250, (1250 * H) / W, 0, 0, W, H);
  g.fillStyle = 'rgba(3,12,12,0.55)'; g.fillRect(0, 0, W, H);
  // el cristal del scouter sobre la cara
  const x = 40, y = 45, t = 250;
  g.save(); g.beginPath(); g.roundRect(x, y, t, t, 10); g.clip();
  g.drawImage(await loadImage(foto), x, y, t, t);
  g.fillStyle = 'rgba(40,190,110,0.28)'; g.fillRect(x, y, t, t);
  g.fillStyle = 'rgba(10,40,25,0.16)'; for (let i = 0; i < t; i += 6) g.fillRect(x, y + i, t, 2);
  g.strokeStyle = 'rgba(190,255,215,0.9)'; g.lineWidth = 3;
  const m = t / 2, cx = x + m, cy = y + m; g.beginPath(); g.arc(cx, cy, 72, 0, Math.PI * 2); g.stroke();
  for (const [a, b] of [[1, 0], [-1, 0], [0, 1], [0, -1]]) { g.beginPath(); g.moveTo(cx + a * 54, cy + b * 54); g.lineTo(cx + a * 104, cy + b * 104); g.stroke(); }
  g.restore();
  g.strokeStyle = 'rgb(10,12,12)'; g.lineWidth = 8; g.beginPath(); g.roundRect(x, y, t, t, 10); g.stroke();

  const X = 330, may = nombre.toLocaleUpperCase('en');
  if (sabe(may)) titulo(g, letras, may, X, 52, 46, 620, 'rgb(244,236,218)');
  else { g.font = 'bold 46px "Segoe UI", "Segoe UI Emoji", Arial'; g.textBaseline = 'middle'; g.fillStyle = 'rgb(244,236,218)'; g.fillText(nombre, X, 76, 620); }
  titulo(g, letras, 'POWER LEVEL', X, 122, 22, 400, 'rgb(88,196,130)');
  titulo(g, letras, String(poder), X, 158, 72, 460, 'rgb(244,236,218)');
  if (puesto) titulo(g, letras, 'RANK ' + puesto, 830, 122, 22, 140, 'rgb(232,80,84)');
  const sig = FORMAS.find((f) => poder < f[1]), antes = FORMAS.filter((f) => poder >= f[1]).at(-1)?.[1] || 0, parte = sig ? (poder - antes) / (sig[1] - antes) : 1;
  g.fillStyle = 'rgb(10,12,12)'; g.fillRect(X, 256, 630, 18);
  g.fillStyle = 'rgb(88,196,130)'; g.fillRect(X + 3, 259, Math.max(4, 624 * parte), 12);
  titulo(g, letras, sig ? `NEXT ${sig[2]} ${sig[1]}` : 'NO LIMITS LEFT', X, 288, 18, 620, 'rgb(244,236,218)');
  g.fillStyle = 'rgb(196,28,40)'; g.fillRect(0, H - 5, W, 5);
  return c.encode('png');
}

function crear({ ROL, CAN, G, log, e = () => '' }) {
  let P = {}; try { P = JSON.parse(fs.readFileSync(ARCHIVO, 'utf8')); } catch (x) { if (fs.existsSync(ARCHIVO)) { fs.copyFileSync(ARCHIVO, ARCHIVO + '.roto'); log('poder: archivo dañado, copia guardada'); } }
  let espera; const guarda = () => { espera ??= setTimeout(() => { espera = null; fs.writeFileSync(ARCHIVO + '.tmp', JSON.stringify(P)); fs.renameSync(ARCHIVO + '.tmp', ARCHIVO); }, 3000); };
  const ultimo = new Map(), CUENTAN = new Set(['general', 'capturas', 'memes', 'teorias', 'ingles', 'espanol', 'guerreros', 'pelea', 'ideas'].map((k) => CAN[k]));
  const orden = () => Object.entries(P).sort((a, b) => b[1] - a[1]);

  // solo sube: nunca quita una forma más alta que haya dado el equipo
  async function transforma(m, poder) {
    const tiene = FORMAS.findLastIndex(([k]) => m.roles.cache.has(ROL[k])), toca = FORMAS.findLastIndex((f) => poder >= f[1]);
    if (toca <= tiene) return null;
    await m.roles.add(ROL[FORMAS[toca][0]], 'Power level');
    const viejas = FORMAS.slice(0, toca).filter(([k]) => m.roles.cache.has(ROL[k])).map(([k]) => ROL[k]);
    if (viejas.length) await m.roles.remove(viejas, 'Power level');
    return FORMAS[toca];
  }

  async function mensaje(x) {
    if (x.guildId !== G || x.author.bot || x.system || !x.member) return;
    if (!CUENTAN.has(x.channelId) && !CUENTAN.has(x.channel?.parentId)) return;
    const id = x.author.id, ahora = Date.now();
    if (ahora - (ultimo.get(id) || 0) < ESPERA) return;
    ultimo.set(id, ahora);
    P[id] = (P[id] || 0) + 20 + Math.floor(Math.random() * 21); guarda();
    const f = await transforma(x.member, P[id]);
    if (!f) return;
    log(`transformacion ${f[0]} de ${id}`);
    await x.channel.send({ flags: V2, components: [{ type: 17, accent_color: JADE, components: [texto(`### ${e('shenlong')}${num(P[id])}?! The scouter just broke!\n<@${id}> has transformed into <@&${ROL[f[0]]}>.`)] }], allowedMentions: { users: [id], roles: [] } });
  }

  async function comando(i) {
    if (!i.isChatInputCommand?.() || i.guildId !== G) return false;
    if (i.commandName === 'scouter') {
      const u = i.options.getUser('warrior') || i.user, m = i.options.getMember('warrior') || (u.id === i.user.id ? i.member : null);
      if (u.bot) { await i.reply({ content: "The scouter can't read a dragon's power.", flags: SOLO_TU }); return true; }
      await i.deferReply();
      const puesto = orden().findIndex(([id]) => id === u.id) + 1;
      await i.editReply({ files: [{ attachment: await dibuja((m || u).displayAvatarURL({ extension: 'png', forceStatic: true, size: 256 }), m?.displayName || u.username, P[u.id] || 0, puesto), name: 'scouter.png' }] });
      return true;
    }
    if (i.commandName === 'top') {
      const l = orden().filter(([id]) => i.guild.members.cache.has(id)).slice(0, 7); // siete, como las esferas
      await i.reply({ flags: V2, components: [{ type: 17, accent_color: JADE, components: [texto('### Strongest warriors\n' + (l.length ? l.map(([id, n], k) => `${e('bola' + (k + 1))} <@${id}>  **${num(n)}**`).join('\n') : 'No power detected yet. Start talking!'))] }], allowedMentions: { parse: [] } });
      return true;
    }
    return false;
  }
  return { mensaje, comando, transforma, poderes: P };
}
module.exports = { crear, dibuja, COMANDOS, FORMAS };
