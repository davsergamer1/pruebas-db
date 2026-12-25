// Bot Shenlong de R&C Studios (juego ShenKai DB): tarjeta de llegada, verificación con pregunta y roles que elige cada quien.
// La clave NUNCA va aquí: se lee de la variable DISCORD_TOKEN o de su archivo privado.
const fs = require('fs');
const os = require('os');
const path = require('path');
const { Client, GatewayIntentBits, Events, ActivityType } = require('discord.js');
const { tarjeta } = require('./tarjeta');

const { servidor: G, roles: ROL, canales: CAN, comunidad, emojis: EMO = {} } = JSON.parse(fs.readFileSync(path.join(__dirname, 'ids.json'), 'utf8').replace(/^\uFEFF/, ''));
const clave = process.env.DISCORD_TOKEN || fs.readFileSync(path.join(os.homedir(), '.discord-pruebas-db', 'clave.txt'), 'utf8').trim();
const e = (n) => (EMO[n] ? `<:${n}:${EMO[n]}> ` : ''); // emojis propios del juego
const JADE = 0x2e8b57, RUBI = 0xb5182b, V2 = 32768, SOLO_TU = 64;
const RAZAS = ['r_saiyajin', 'r_humano', 'r_namek', 'r_majin', 'r_frio', 'r_androide'];
const AVISOS = ['a_novedades', 'a_torneos', 'a_pelea'];

const REGISTRO = path.join(__dirname, 'registro.txt');
function log(t) {
  const l = `${new Date().toLocaleString('sv')} ${t}`;
  console.log(l);
  try {
    if (fs.existsSync(REGISTRO) && fs.statSync(REGISTRO).size > 1e6) fs.unlinkSync(REGISTRO);
    fs.appendFileSync(REGISTRO, l + '\n');
  } catch {}
}

// ---------- piezas de los mensajes ----------
const texto = (content) => ({ type: 10, content });
const fila = (...components) => ({ type: 1, components });
const enlace = (label, canal) => ({ type: 2, style: 5, label, url: `https://discord.com/channels/${G}/${CAN[canal]}` });
const mensaje = (color, piezas, flags = 0) => ({ flags: V2 | flags, components: [{ type: 17, accent_color: color, components: piezas }], allowedMentions: { parse: [] } });

// ---------- llegadas ----------
const SALUDADOS = path.join(__dirname, 'saludados.json');
const primera = !fs.existsSync(SALUDADOS);
const saludados = new Set(primera ? [] : JSON.parse(fs.readFileSync(SALUDADOS, 'utf8')));
const guarda = () => fs.writeFileSync(SALUDADOS, JSON.stringify([...saludados]));

const dibuja = (m) => tarjeta(m.displayAvatarURL({ extension: 'png', forceStatic: true, size: 256 }), m.displayName, Math.max(1, m.guild.memberCount - 1));
async function saluda(m) {
  if (m.user.bot || m.guild.id !== G || saludados.has(m.id)) return;
  saludados.add(m.id);
  const canal = await m.guild.channels.fetch(CAN.llegadas);
  await canal.send({
    ...mensaje(JADE, [
      { type: 12, items: [{ media: { url: 'attachment://e_bienvenida.png' } }, { media: { url: 'attachment://llegada.png' } }] },
      texto(`${e('shenlong')}<@${m.id}> just landed at Kami Lookout.${comunidad ? '' : ' Take the trial to open the rest of the server.'}`),
      comunidad ? fila(enlace('Read the rules', 'reglas'), enlace('Game guide', 'guia')) : fila(enlace('Take the trial', 'verificar'), enlace('Read the rules', 'reglas')),
    ]),
    allowedMentions: { users: [m.id] },
    files: [{ attachment: path.resolve(__dirname, '../servidor de discord/arte/e_bienvenida.png'), name: 'e_bienvenida.png' }, { attachment: await dibuja(m), name: 'llegada.png' }],
  });
  guarda();
  log(`saludo a ${m.id}`);
}

// ---------- la prueba ----------
function pregunta(aviso) {
  const op = [1, 2, 3, 4, 5, 6, 7].map((n) => ({ n, r: Math.random() })).sort((a, b) => a.r - b.r)
    .map(({ n }) => ({ label: n === 1 ? '1 star' : `${n} stars`, value: String(n), emoji: EMO['bola' + n] ? { id: EMO['bola' + n], name: 'bola' + n } : { name: '🟠' } }));
  return mensaje(aviso ? RUBI : JADE, [
    texto(`${aviso ? aviso + '\n\n' : ''}### ${e('shenlong')}Shenlong's trial\nLook at the **server icon**. How many stars are on the Dragon Ball the dragon guards?`),
    fila({ type: 3, custom_id: 'prueba', placeholder: 'Pick a Dragon Ball', options: op }),
  ]);
}
const SEGUIR = () => fila(enlace('Go to general', 'general'));

async function atiende(i) {
  if (i.guildId !== G || !(i.isButton() || i.isStringSelectMenu())) return;
  const tiene = i.member.roles.cache, dentro = tiene.has(ROL.z), equipo = ['zeno', 'sacerdote', 'angel', 'kaioshin'].some((r) => tiene.has(ROL[r]));
  if (i.customId === 'verificar') {
    const m = dentro ? mensaje(JADE, [texto('You already passed the trial. The whole server is open to you.'), SEGUIR()]) : pregunta();
    return i.reply({ ...m, flags: V2 | SOLO_TU });
  }
  if (i.customId === 'prueba') {
    if (i.values[0] !== '4') return i.update(pregunta('**Not that one.** Look closely and try again.'));
    await i.deferUpdate();
    await i.member.roles.add(ROL.z, 'Passed the trial');
    log(`verificado ${i.user.id}`);
    return i.editReply(mensaje(JADE, [texto(`### Trial passed\nYou are now <@&${ROL.z}> and the whole server is open to you.`), SEGUIR()]));
  }
  if (i.customId === 'raza' || i.customId === 'avisos') {
    await i.deferReply({ flags: SOLO_TU });
    if (!dentro && !equipo) return i.editReply(mensaje(RUBI, [texto('Pass the trial first.'), fila(enlace('Take the trial', 'verificar'))]));
    const raza = i.customId === 'raza', lista = raza ? RAZAS : AVISOS, quiere = lista.filter((k) => i.values.includes(k));
    const quita = lista.filter((k) => !quiere.includes(k) && tiene.has(ROL[k])).map((k) => ROL[k]);
    const pone = quiere.filter((k) => !tiene.has(ROL[k])).map((k) => ROL[k]);
    if (quita.length) await i.member.roles.remove(quita);
    if (pone.length) await i.member.roles.add(pone);
    const l = quiere.map((k) => `<@&${ROL[k]}>`).join(', ');
    return i.editReply(mensaje(JADE, [texto(raza ? (l ? `Your race is now ${l}.` : 'Done, your race was removed.') : l ? `We will ping you for: ${l}.` : 'Done, no more pings for you.')]));
  }
}

module.exports = { atiende, pregunta, ROL, CAN, G };
if (require.main === module) {
  const bot = new Client({
    intents: [GatewayIntentBits.Guilds, GatewayIntentBits.GuildMembers, GatewayIntentBits.GuildMessages],
    presence: { activities: [{ name: 'estado', type: ActivityType.Custom, state: 'Guarding the seven Dragon Balls' }] },
  });
  bot.once(Events.ClientReady, async () => {
    log('conectado');
    try {
      const miembros = await (await bot.guilds.fetch(G)).members.fetch();
      if (process.argv[2] === 'tarjeta') {
        fs.writeFileSync(path.join(__dirname, 'prueba.png'), await dibuja(miembros.get(process.argv[3])));
        await bot.destroy();
        return;
      }
      // quien haya entrado con el bot apagado recibe su tarjeta al encenderlo; los que ya estaban la primera vez, no
      if (primera) { miembros.forEach((m) => saludados.add(m.id)); guarda(); }
      else for (const m of miembros.values()) await saluda(m).catch((e) => log('saludo: ' + e.message));
    } catch (e) { log('inicio: ' + e.message); }
  });
  if (process.argv[2] !== 'tarjeta') {
    bot.on(Events.GuildMemberAdd, (m) => saluda(m).catch((e) => log('saludo: ' + e.message)));
    const tickets = require('./tickets')({ ROL, CAN, G, log, e });
    const poder = require('./poder').crear({ ROL, CAN, G, log, e });
    bot.on(Events.MessageCreate, (m) => poder.mensaje(m).catch((x) => log('poder: ' + x.message)));
    bot.on(Events.InteractionCreate, async (i) => {
      log(`toque ${i.customId || i.commandName} de ${i.user.id}`);
      try { if (!(await tickets(i)) && !(await poder.comando(i))) await atiende(i); } catch (e) {
        log('boton: ' + e.message);
        const m = mensaje(RUBI, [texto('Something failed on our side. Try again in a moment.')], SOLO_TU);
        if (i.isRepliable()) await (i.deferred || i.replied ? i.followUp(m) : i.reply(m)).catch(() => {});
      }
    });
  }
  bot.on(Events.Error, (e) => log('conexion: ' + e.message));
  const entra = () => bot.login(clave).catch((e) => { log('no pudo entrar: ' + e.message); process.exit(1); });
  // seguro: solo un bot encendido a la vez en este equipo
  if (process.argv[2] === 'tarjeta') entra();
  else require('net').createServer().once('error', () => { log('ya estaba encendido'); process.exit(0); }).listen(47811, '127.0.0.1', entra);
}
