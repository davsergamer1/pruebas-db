// Espera a que el usuario active Comunidad y entonces deja el servidor como su imagen guía:
// preguntas de entrada, canales y roles, guía del servidor, anuncios de verdad, foro de ideas y canales abiertos.
const fs = require('fs'), { execSync } = require('child_process');
const S = __dirname.replace(/\\/g, '/') + '/', D = require('path').resolve(__dirname, '../../bot de discord') + '/', AHORA = process.argv.includes('ahora');
const ids = JSON.parse(fs.readFileSync(D + 'ids.json', 'utf8').replace(/^\uFEFF/, '')), G = ids.servidor, BOT = ids.app, R = ids.roles, C = ids.canales;
const H = { Authorization: 'Bot ' + (process.env.DISCORD_TOKEN || fs.readFileSync(require('path').join(require('os').homedir(), '.discord-pruebas-db', 'clave.txt'), 'utf8').trim()), 'User-Agent': 'DiscordBot (https://discord.com, 1.0)' };
const espera = (ms) => new Promise((r) => setTimeout(r, ms));
async function api(metodo, ruta, cuerpo, archivo) {
  for (let n = 0; n < 6; n++) {
    const o = { method: metodo, headers: { ...H } };
    if (archivo) { o.body = new FormData(); o.body.append('payload_json', JSON.stringify(cuerpo)); o.body.append('files[0]', new Blob([fs.readFileSync(require('path').resolve(__dirname, '../arte', archivo))], { type: 'image/png' }), archivo); }
    else if (cuerpo !== undefined) { o.body = JSON.stringify(cuerpo); o.headers['Content-Type'] = 'application/json'; }
    const r = await fetch('https://discord.com/api/v10' + ruta, o), t = await r.text();
    if (r.status === 429) { const s = JSON.parse(t).retry_after; if (s > 30) throw new Error(`límite de Discord, ${Math.round(s)} s`); await espera(s * 1000 + 200); continue; }
    if (!r.ok) throw new Error(`${r.status} ${t.slice(0, 400)}`);
    return t ? JSON.parse(t) : null;
  }
}
const paso = async (que, f) => { try { const r = await f(); console.log('OK  ' + que + (typeof r === 'string' ? ': ' + r : '')); return true; } catch (e) { console.log('NO  ' + que + ': ' + e.message); return false; } };
const guarda = () => { const t = JSON.stringify(ids, null, 2); fs.writeFileSync(D + 'ids.json', t); fs.writeFileSync(S + 'ids.json', t); };
const JADE = 0x2e8b57, RUBI = 0xb5182b, HUESO = 0xede6d6, M = (k) => `<#${C[k]}>`, Ro = (k) => `<@&${R[k]}>`;
const T = (content) => ({ type: 10, content }), RAYA = { type: 14, divider: true, spacing: 1 }, fila = (...components) => ({ type: 1, components });
const ir = (label, k, name) => ({ type: 2, style: 5, label, url: `https://discord.com/channels/${G}/${C[k]}`, ...(name && { emoji: { name } }) });
async function panel(k, color, img, piezas) {
  const o = { flags: 32768, allowed_mentions: { parse: [] }, attachments: [{ id: 0, filename: img }], components: [{ type: 17, accent_color: color, components: [{ type: 12, items: [{ media: { url: 'attachment://' + img } }] }, ...piezas] }] };
  const m = (await api('GET', `/channels/${C[k]}/messages?limit=30`)).filter((x) => x.author.id === BOT && x.type === 0).at(-1);
  await (m ? api('PATCH', `/channels/${C[k]}/messages/${m.id}`, o, img) : api('POST', `/channels/${C[k]}/messages`, o, img));
}
const VER = 1024n, regla = (id, type, allow, deny) => ({ id, type, allow: String(allow), deny: String(deny) });

(async () => {
  const fin = Date.now() + 58 * 60000; let g;
  while (!(g = await api('GET', '/guilds/' + G).catch(() => ({ features: [] }))).features.includes('COMMUNITY')) { if (AHORA || Date.now() > fin) { console.log('Comunidad sigue sin activar'); return; } await espera(12000); }
  console.log('Comunidad activada');

  await paso('canales abiertos para todos', async () => { for (const k of ['c_com', 'c_juego', 'c_voz', 'general', 'capturas', 'memes', 'teorias', 'guerreros', 'pelea', 'voz1', 'voz2', 'voz3', 'duo', 'afk']) await api('PATCH', '/channels/' + C[k], { permission_overwrites: k === 'afk' ? [regla(G, 0, 0n, 2097152n)] : [] }); });
  await paso('anuncios y novedades como canales de anuncios', async () => { for (const k of ['anuncios', 'novedades']) await api('PATCH', '/channels/' + C[k], { type: 5 }); });
  await paso('foro de ideas', async () => {
    if (ids.foro) return 'ya estaba';
    const viejo = C.ideas, f = await api('POST', `/guilds/${G}/channels`, { name: '💡┃ideas', type: 15, parent_id: C.c_juego, topic: '**Una idea por publicación.** Di qué te gustaría y por qué haría mejor el juego. Si ya está publicada, vota con 👍 en vez de repetirla.\n\nLas más votadas se miran primero.', default_reaction_emoji: { emoji_name: '👍' }, default_sort_order: 0, default_forum_layout: 1, rate_limit_per_user: 60, available_tags: [['Personajes', '🥋'], ['Técnicas', '💥'], ['Transformaciones', '⚡'], ['Mapa', '🗺️'], ['Interfaz', '🖥️'], ['Servidor', '💬']].map(([name, emoji_name]) => ({ name, emoji_name, moderated: false })).concat([['En camino', '🔧'], ['Ya está', '✅']].map(([name, emoji_name]) => ({ name, emoji_name, moderated: true }))) });
    C.ideas = ids.foro = f.id; guarda();
    const m = await api('GET', `/channels/${viejo}/messages?limit=100`); // el canal viejo solo se quita si nadie escribió ahí
    if (m.every((x) => x.author.id === BOT)) { await api('DELETE', '/channels/' + viejo); return 'el canal viejo solo tenía el cartel del bot; quitado'; }
    return 'el canal viejo tiene mensajes de personas; se queda';
  });

  const entrada = await paso('preguntas de entrada', async () => {
    let n = 1; const op = (rol, title, emoji_name, description, mas = []) => ({ id: String(n++), title, description, emoji_name, emoji_id: null, emoji_animated: false, role_ids: [R[rol], ...mas], channel_ids: [] });
    await api('PUT', `/guilds/${G}/onboarding`, { enabled: true, mode: 0, default_channel_ids: ['bienvenida', 'reglas', 'anuncios', 'novedades', 'rangos', 'soporte', 'llegadas', 'general', 'capturas', 'memes', 'teorias', 'guia', 'guerreros', 'pelea', 'ideas'].map((k) => C[k]), prompts: [
      { id: '101', type: 0, title: '¿De qué raza eres?', single_select: true, required: true, in_onboarding: true, options: [op('r_saiyajin', 'Saiyajin', '🐒', 'Orgullo, cola y ganas de pelear', [R.z]), op('r_humano', 'Humano', '👊', 'Puro entrenamiento', [R.z]), op('r_namek', 'Namekiano', '🟢', 'Calma, antenas y mucha fuerza', [R.z]), op('r_majin', 'Majin', '🍬', 'Dulces primero, preguntas después', [R.z]), op('r_frio', 'Raza del Frío', '❄️', 'Esta no es ni su forma final', [R.z]), op('r_androide', 'Androide', '🤖', 'Energía que no se acaba', [R.z])] },
      { id: '102', type: 0, title: '¿De qué te avisamos?', single_select: false, required: false, in_onboarding: true, options: [op('a_novedades', 'Novedades', '✨', 'Versiones nuevas del juego'), op('a_torneos', 'Torneos', '🏆', 'Fechas y premios'), op('a_pelea', 'Buscar pelea', '⚔️', 'Cuando alguien busca rival')] },
    ] });
  });
  if (entrada) await paso('la-prueba y elige-tu-raza escondidos', async () => { for (const k of ['verificar', 'roles']) await api('PATCH', '/channels/' + C[k], { permission_overwrites: [regla(G, 0, 0n, VER), regla(BOT, 1, VER + 2048n + 16384n + 32768n, 0n)], parent_id: C.c_staff }); ids.comunidad = true; guarda(); });

  await paso('pantalla de bienvenida', () => api('PATCH', `/guilds/${G}/welcome-screen`, { enabled: true, description: 'Un juego de Dragon Ball en Roblox. Entrena, transfórmate y reúne las siete esferas.', welcome_channels: [['reglas', 'Lee el código del guerrero', '📜'], ['guia', 'Aprende los controles', '📖'], ['general', 'Saluda a la comunidad', '💬'], ['ideas', 'Propón ideas para el juego', '💡'], ['soporte', 'Reporta errores o pide ayuda', '🎫']].map(([k, description, emoji_name]) => ({ channel_id: C[k], description, emoji_id: null, emoji_name })) }).then(() => {}));
  await paso('guia del servidor', () => api('PUT', `/guilds/${G}/new-member-welcome`, { guild_id: G, enabled: true, welcome_message: { author_ids: [g.owner_id], message: 'Te damos la bienvenida al Templo de Kami, [username]. Lee las reglas, mira la guía y saluda en general.' }, new_member_actions: [['reglas', 0, 'Lee las reglas', '📜'], ['guia', 0, 'Aprende los controles', '📖'], ['general', 1, 'Saluda en general', '💬'], ['guerreros', 1, 'Enseña tu guerrero', '🥋']].map(([k, action_type, title, name]) => ({ channel_id: C[k], action_type, title, description: '', emoji: { id: null, name, animated: false } })), resource_channels: [['guia', 'Guía del guerrero', '📖'], ['rangos', 'Rangos', '👑'], ['novedades', 'Novedades', '✨']].map(([k, title, name]) => ({ channel_id: C[k], title, description: '', emoji: { id: null, name, animated: false } })) }).then(() => {}));

  await paso('orden', async () => { const o = []; [['bienvenida', 'reglas', 'anuncios'], ['novedades', 'rangos', 'soporte', 'llegadas'], ['general', 'capturas', 'memes', 'teorias'], ['guia', 'guerreros', 'pelea', 'ideas']].forEach((l) => l.forEach((k, i) => o.push({ id: C[k], position: i }))); await api('PATCH', `/guilds/${G}/channels`, o); });
  const customize = '<id:customize>';
  await paso('panel bienvenida', () => panel('bienvenida', JADE, 'e_bienvenida.png', [T('# Te damos la bienvenida al Templo de Kami\n**ShenKai DB** es un juego de Dragon Ball en Roblox que construimos poco a poco. Crea tu guerrero, entrena, transfórmate y reúne las siete esferas para llamar a Shenlong.'), RAYA, T(`**1.** Lee las ${M('reglas')}\n**2.** Mira los controles en la ${M('guia')}\n**3.** Cambia tu raza y tus avisos en ${customize}\n**4.** Saluda en ${M('general')}`), fila(ir('Reglas', 'reglas', '📜'), ir('Guía del juego', 'guia', '📖'), ir('General', 'general', '💬')), RAYA, T(`-# El juego sigue en pruebas y todavía no hay enlace público. Cuando se abra, saldrá en ${M('anuncios')}.`)]));
  await paso('panel anuncios', () => panel('anuncios', RUBI, 'p_anuncios.png', [T(`### Se abre el templo\nEste es el servidor oficial de **ShenKai DB**. El juego sigue en pruebas y aquí contaremos cada avance.\n\nLas ideas van en ${M('ideas')} y los errores en ${M('soporte')}. El equipo lee las dos cosas.`)]));
  await paso('panel reglas', () => panel('reglas', RUBI, 'p_reglas.png', [T(`**1. Respeto ante todo.** Nada de insultos, acoso ni discriminación.\n**2. Sin spam.** Ni mensajes repetidos, ni menciones en masa, ni publicidad de otros servidores.\n**3. Contenido para todos.** Nada sexual, sangriento ni ilegal.\n**4. Cada cosa en su canal.** Las ideas en ${M('ideas')} y los errores en ${M('soporte')}.\n**5. Pelea limpio.** Nada de trampas ni de aprovechar errores del juego.\n**6. Cuida tu cuenta.** No compartas contraseñas ni datos personales. El equipo **nunca** te los pedirá.\n**7. Avisa de los spoilers** y ocúltalos.\n**8. La edad mínima es la de Discord:** 13 años, o más si tu país lo pide.`), RAYA, T(`### Si alguien las rompe\nPrimero, un aviso. Después, silencio por un tiempo. Si sigue, fuera. Las faltas graves van directo a lo último.\n\n¿Problemas con alguien? Abre un ticket en ${M('soporte')}.`)]));
  await paso('panel staff', () => panel('staff', HUESO, 'p_staff.png', [T(`**Tickets:** llegan solos a su categoría. **Atender** avisa de quién se encarga, **Cerrar** deja la sala en solo lectura y **Guardar y borrar** manda la conversación a ${M('archivo')}.\n**Reportes:** no los ven los ${Ro('kaioshin')}.`), RAYA, T(`**Nuevos:** Discord les pregunta su raza al entrar y les da ${Ro('z')}.\n**Dar un rango:** clic derecho en la persona > Roles.\n**Ideas:** marca con etiqueta las que estén en camino o ya hechas.\n**Sanciones:** anótalas en ${M('casos')} con el motivo.\n**Nadie** pide contraseñas ni códigos a un miembro, nunca.`)]));
  await paso('bot reiniciado con el saludo nuevo', async () => { const p = execSync(`powershell -NoProfile -Command "Get-CimInstance Win32_Process -Filter \\"Name='node.exe'\\" | Where-Object { $_.CommandLine -match 'index\\.js\\s*$' } | ForEach-Object { Stop-Process -Id $_.ProcessId -Force; $_.ProcessId }"`).toString().trim(); return p || 'no estaba encendido'; }); // vuelve solo a los 30 s

  const o = await api('GET', `/guilds/${G}/onboarding`); console.log(`entrada activa: ${o.enabled}, preguntas: ${o.prompts.map((p) => p.title + ' (' + p.options.length + ')').join(', ')}`);
  const t = await api('GET', `/guilds/${G}/channels`); for (const c of t.filter((x) => !x.parent_id && x.type !== 4).sort((a, b) => a.position - b.position)) console.log('- ' + c.name); for (const k of t.filter((x) => x.type === 4).sort((a, b) => a.position - b.position)) { console.log(k.name); t.filter((x) => x.parent_id === k.id).sort((a, b) => (a.type === 2) - (b.type === 2) || a.position - b.position).forEach((x) => console.log(`   ${x.name} (${x.type})`)); }
})().catch((e) => console.log('FALLO ' + e.message));
