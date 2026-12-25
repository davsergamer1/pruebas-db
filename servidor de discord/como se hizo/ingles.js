// Servidor en inglés y limpio, como la imagen guía: sustituye a estilo.js.   «node ingles.js nombres» solo repite los nombres que Discord dejó en espera
var codigo = require('fs').readFileSync(__dirname + '/comunidad.js', 'utf8');
eval(codigo.slice(0, codigo.indexOf('(async () => {')).replace(/\bconst\b/g, 'var'));
const SOLO = process.argv[2] === 'nombres', E = ids.emojis, e = (n) => `<:${n}:${E[n]}>`, b = (n) => e('bola' + n) + '  ';
const negrita = (t) => [...t.toUpperCase()].map((c) => (/[A-Z]/.test(c) ? String.fromCodePoint(0x1d5d4 + c.charCodeAt(0) - 65) : c)).join('');

// clave, nombre, tema
const PLAN = [
  [null, null, [['bienvenida', '「🐉」welcome-warrior', 'Welcome! Your training starts here.'], ['reglas', '「📜」roshi-rules', 'Server rules, by Master Roshi.'], ['anuncios', '「📢」king-kai-says', 'Announcements. When King Kai talks, everyone listens.'], ['novedades', '「⚡」power-ups', 'Game updates: what is new in every version.']]],
  ['c_info', '神 Kami Lookout', [['guia', '「🥋」roshi-training', 'Game guide: controls and first steps.'], ['rangos', '「👑」power-levels', 'Ranks, from Z Warrior to Ultra Instinct.'], ['soporte', '「🫘」senzu-support', 'Open a ticket: bugs, reports and help, in a private room.'], ['llegadas', '「☄️」saiyan-pods', 'New warriors land here.']]],
  ['c_com', '亀 Kame House', [['general', '「🐢」kame-chat', 'General chat. Pull up a chair, Roshi is making tea.'], ['capturas', '「📸」scouter-shots', 'Screenshots, clips and art.'], ['memes', '「🦍」ozaru-memes', 'Make the Ozaru laugh. Keep it friendly.'], ['teorias', '「🟠」dragon-ball', 'Shows, movies, manga and theories. Hide your spoilers.']]],
  ['c_idiomas', '界 Universes', [['ingles', '「🇺🇸」universe-english', 'English chat.'], ['espanol', '「🇪🇸」universe-spanish', 'Chat en español.']]],
  ['c_juego', '武 World Tournament', [['guerreros', '「🔥」z-fighters', 'Show the warrior you created.'], ['pelea', '「💥」find-a-rival', 'Find a rival or a team.'], ['ideas', '「🐲」shenlong-wishes', '**Shenlong is listening.** One wish per post. If it is already there, vote with 👍.']]],
  ['c_voz', '時 Time Chamber', [['voz1', '「🐢」Kame House'], ['voz2', '「💪」Gravity Room'], ['voz3', '「🏆」Tournament Arena'], ['duo', '「🤝」Fusion Dance'], ['afk', '「😇」Snake Way']]],
  ['c_tickets', '豆 Senzu Tickets', []],
  ['c_cap', '技 Capsule Corp', [['lab', '「🔬」bulma-lab', 'Things to test before anyone else. Nothing here is shared outside.'], ['vozlab', '「🎧」Bulma Lab']]],
  ['c_staff', '全 Zeno Palace', [['staff', '「🪽」angel-hall', 'Team only.'], ['casos', '「💀」hakai-list', 'Warnings and penalties: who, what happened and what was done.'], ['archivo', '「🗃️」kaioshin-archive', 'Conversations from closed tickets.'], ['roles', '「🎭」pick-your-race', 'Old race menu, kept as a backup.'], ['verificar', '「🔮」the-trial', 'Old entry test, kept as a backup.'], ['vozstaff', '「👑」Zeno Table']]],
];
const ROLES = { zeno: '👑 Zeno-sama · Creator', sacerdote: '🔱 Grand Priest · Admin', angel: '🪽 Angel · Moderator', kaioshin: '🌌 Kaioshin · Helper', capsule: '🧪 Beta Tester', campeon: '🏆 Tournament Champion', cronista: '🎥 Z Reporter · Content', ui: '🌀 Ultra Instinct', z: '🐉 Z Warrior', r_saiyajin: '🐒 Saiyan', r_humano: '👊 Human', r_namek: '🟢 Namekian', r_frio: '❄️ Frost Race', r_androide: '🤖 Android', a_novedades: '🔔 Updates', a_torneos: '🔔 Tournaments', a_pelea: '🔔 Find a Fight' };
const TODOS = PLAN.flatMap(([cat, titulo, l]) => [...(cat ? [[cat, titulo.replace(/^(\S+ )(.*)$/, (_, i, t) => i.trim() + ' ・ ' + negrita(t))]] : []), ...l]);

async function nombres(aguanta) {
  const hay = await api('GET', `/guilds/${G}/channels`), falta = []; let n = 0;
  await Promise.all(TODOS.map(async ([k, name, topic]) => {
    const c = hay.find((x) => x.id === C[k]); if (!c) { falta.push(k + ' no existe'); return; }
    const o = {}; if (c.name !== name) o.name = name; if (topic && c.topic !== topic) o.topic = topic; if (!Object.keys(o).length) return;
    for (let v = 0; ; v++) try { await api('PATCH', '/channels/' + C[k], o); n++; return; } catch (x) {
      const s = /Discord, (\d+) s/.exec(x.message); if (!s || !aguanta || v > 3) { falta.push(name + ' ' + x.message); return; } await espera(s[1] * 1000 + 2000);
    }
  }));
  console.log(`OK  nombres y temas cambiados: ${n}` + (falta.length ? '\nEN ESPERA ' + falta.join('\n  ') : ''));
}

(async () => {
  if (SOLO) return nombres(true);
  if (process.argv[2] === 'paneles') { const todo = paso; paso = (n, f) => (/^(panel|publicaci)/.test(n) ? todo(n, f) : undefined); } // solo los carteles
  await paso('canales de idioma', async () => {
    for (const [k, name, type, parent, topic] of [['c_idiomas', TODOS.find((x) => x[0] === 'c_idiomas')[1], 4], ['ingles', '🇺🇸┃english', 0, 'c_idiomas', 'English chat.'], ['espanol', '🇪🇸┃spanish', 0, 'c_idiomas', 'Chat en español.']]) if (!C[k]) { C[k] = (await api('POST', `/guilds/${G}/channels`, { name, type, ...(parent && { parent_id: C[parent], topic }) })).id; guarda(); }
  });
  if (process.argv[2] !== 'paneles') await nombres(false);
  await paso('orden', () => api('PATCH', `/guilds/${G}/channels`, PLAN.flatMap(([cat, , l], i) => [...(cat ? [{ id: C[cat], position: i }] : []), ...l.map(([k], n) => ({ id: C[k], position: n }))])).then(() => {}));
  await paso('roles', async () => { for (const k in ROLES) await api('PATCH', `/guilds/${G}/roles/${R[k]}`, { name: ROLES[k] }); });
  await paso('servidor', () => api('PATCH', '/guilds/' + G, { preferred_locale: 'en-US', description: 'Home of ShenKai DB, a Dragon Ball game on Roblox. Train, transform and gather the seven Dragon Balls.' }).then(() => {}));
  await paso('filtros', async () => { const N = { 1: 'Invites to other servers', 3: 'Anti spam', 4: 'Strong insults', 5: 'Mass mentions' }; for (const r of await api('GET', `/guilds/${G}/auto-moderation/rules`)) await api('PATCH', `/guilds/${G}/auto-moderation/rules/${r.id}`, { name: N[r.trigger_type] || r.name, actions: r.actions.map((a) => (a.type === 1 ? { type: 1, metadata: { custom_message: 'Message blocked by the server rules.' } } : a)) }); });
  await paso('etiquetas del foro', async () => { const N = { Personajes: 'Characters', 'Técnicas': 'Techniques', Transformaciones: 'Transformations', Mapa: 'Map', Interfaz: 'Interface', Servidor: 'Server', 'En camino': 'In progress', 'Ya está': 'Done' }; const f = await api('GET', '/channels/' + C.ideas); await api('PATCH', '/channels/' + C.ideas, { available_tags: f.available_tags.map((t) => ({ ...t, name: N[t.name] || t.name })) }); });
  await paso('preguntas de entrada', async () => {
    let n = 1; const op = (rol, title, emoji_name, description, mas = []) => ({ id: String(n++), title, description, emoji_name, emoji_id: null, emoji_animated: false, role_ids: [R[rol], ...mas], channel_ids: [] });
    const idioma = (k, title, emoji_name, description) => ({ id: String(n++), title, description, emoji_name, emoji_id: null, emoji_animated: false, role_ids: [], channel_ids: [C[k]] });
    await api('PUT', `/guilds/${G}/onboarding`, { enabled: true, mode: 0, default_channel_ids: ['bienvenida', 'reglas', 'anuncios', 'novedades', 'guia', 'rangos', 'soporte', 'llegadas', 'general', 'capturas', 'memes', 'teorias', 'ingles', 'espanol', 'guerreros', 'pelea', 'ideas'].map((k) => C[k]), prompts: [
      { id: '101', type: 0, title: 'What race are you?', single_select: true, required: true, in_onboarding: true, options: [op('r_saiyajin', 'Saiyan', '🐒', 'Pride, a tail and a taste for battle', [R.z]), op('r_humano', 'Human', '👊', 'Pure training', [R.z]), op('r_namek', 'Namekian', '🟢', 'Calm, antennae and great power', [R.z]), op('r_majin', 'Majin', '🍬', 'Candy first, questions later', [R.z]), op('r_frio', 'Frost Race', '❄️', 'This is not even their final form', [R.z]), op('r_androide', 'Android', '🤖', 'Energy that never runs out', [R.z])] },
      { id: '102', type: 0, title: 'What language do you speak?', single_select: false, required: false, in_onboarding: true, options: [idioma('ingles', 'English', '🇺🇸', 'Chat in English'), idioma('espanol', 'Español', '🇪🇸', 'Habla en español')] },
      { id: '103', type: 0, title: 'What should we ping you for?', single_select: false, required: false, in_onboarding: true, options: [op('a_novedades', 'Updates', '✨', 'New versions of the game'), op('a_torneos', 'Tournaments', '🏆', 'Dates and prizes'), op('a_pelea', 'Find a Fight', '🔥', 'When someone wants a rival')] },
    ] });
  });
  await paso('pantalla de bienvenida', () => api('PATCH', `/guilds/${G}/welcome-screen`, { enabled: true, description: 'Home of ShenKai DB, a Dragon Ball game on Roblox. Train, transform and gather the seven Dragon Balls.', welcome_channels: [['reglas', 'Read the code', '📜'], ['guia', 'Learn the controls', '📖'], ['general', 'Say hi at Kame House', '💬'], ['ideas', 'Make a wish to Shenlong', '🌠'], ['soporte', 'Report a bug or get help', '🎫']].map(([k, description, emoji_name]) => ({ channel_id: C[k], description, emoji_id: null, emoji_name })) }).then(() => {}));

  const SIETE = T([1, 2, 3, 4, 5, 6, 7].map((n) => e('bola' + n)).join(' '));
  const boton = (style, custom_id, label, name) => ({ type: 2, style, custom_id, label, emoji: { name } });
  const menu = (custom_id, placeholder, max, l) => fila({ type: 3, custom_id, placeholder, min_values: 0, max_values: max, options: l.map(([value, label, name]) => ({ value, label, emoji: { name } })) });
  const P = [
    ['bienvenida', JADE, [T(`# Welcome, warrior\n**ShenKai DB** is a Dragon Ball game on Roblox by **R&C Studios**.\nCreate your warrior, transform and summon Shenlong.`), fila(ir('Rules', 'reglas'), ir('How to play', 'guia'), ir('Start chatting', 'general')), T(`-# In development. The game link will be posted in ${M('anuncios')}.`)]],
    ['reglas', JADE, [T(`**1.** Respect every warrior. No insults, harassment or discrimination.\n**2.** No spam, mass pings or ads.\n**3.** Nothing sexual, gory or illegal.\n**4.** No cheats and no abusing bugs.\n**5.** Never share passwords or personal data. The team will **never** ask for them.\n**6.** Hide your spoilers.`), RAYA, T(`Warning, then timeout, then **Hakai** (a ban). Serious cases go straight to Hakai.\n-# You must meet Discord's minimum age: 13, or older if your country requires it.`)]],
    ['anuncios', JADE, [T(`**Can you hear me? This is King Kai.**\nEvery big step of **ShenKai DB** will be announced here.`)]],
    ['novedades', JADE, [T(`### Already working in our tests\n**Super Saiyan** has a new transformation scene.\n**Kamehameha** has new animations and energy rays.\n**Shenlong** has his own scene, voice and roar.\n**Beam clashes** show each beam in its own color.\n**New look:** logo, menu and loading screen.`)]],
    ['guia', JADE, [T(`**Create** your warrior, **train** to level up, **unlock** transformations and **gather** the 7 Dragon Balls.`), RAYA, T(`\`G\`  Transform (hold for the full scene)\n\`N\`  Aura on or off\n\`Alt\`  Lock the camera\n\`M\`  Menu, stats and controls`), T('-# Your technique keys are on the right side of the screen.')]],
    ['rangos', JADE, [T(`Chat to raise your power level. You transform on your own.`), T(`${Ro('ssj')}  1,000\n${Ro('ssj3')}  5,000\n${Ro('god')}  15,000\n${Ro('blue')}  40,000\n${Ro('ui')}  100,000`), RAYA, T(`**Team**\n${['zeno', 'sacerdote', 'angel', 'kaioshin'].map(Ro).join('  ')}\n**Special**\n${['capsule', 'campeon', 'cronista'].map(Ro).join('  ')}`), T('-# /scouter reads a power level. /top shows the strongest.')]],
    ['soporte', JADE, [T(`**Need a hand?** Pick an option and a private room opens with the team.`), fila(boton(2, 'ticket:bug', 'Game bug', '🐛'), boton(2, 'ticket:report', 'Report someone', '🚨'), boton(2, 'ticket:help', 'I need help', '🫘'), boton(2, 'ticket:other', 'Something else', '✉️')), T('-# One ticket at a time. The team keeps a private copy of the conversation.')]],
    ['general', JADE, [T(`**Pull up a chair, Roshi is making tea.** Talk about anything here.`)], null],
    ['capturas', JADE, [T(`**Share your screenshots, clips and art.** If it is not yours, say whose it is.`)], null],
    ['memes', JADE, [T(`**If the Ozaru laughs, it counts.** Never make fun of members.`)], 'ozaru_memes.jpg'],
    ['teorias', JADE, [T(`**Shows, movies, manga and theories.** Hide spoilers like this: \`||spoiler||\``)], null],
    ['ingles', JADE, [T(`**English universe.** ¿Hablas español? Ve a ${M('espanol')}.`)], null],
    ['espanol', JADE, [T(`**Universo en español.** English? Go to ${M('ingles')}.`)], null],
    ['guerreros', JADE, [T(`**Show your warrior:** name, race, level, favorite technique and a screenshot.`)], null],
    ['pelea', JADE, [T(`**Looking for a fight?** Say your level and when you play. You can ping ${Ro('a_pelea')}.`)], null],
    ['lab', JADE, [T(`**For ${Ro('capsule')} only.** Say what you tried, on what device and how it went. Nothing leaves this room.`)], null],
    ['staff', JADE, [T(`**Tickets:** Claim, Close, then Save and delete. They end up in ${M('archivo')}.\n**Reports** are hidden from ${Ro('kaioshin')}.\n**Penalties:** write them in ${M('casos')} with the reason.\n**Ranks:** right click the person > Roles.`)], null],
  ];
  const cuerpo = (color, img, piezas) => ({ flags: 32768, allowed_mentions: { parse: [] }, attachments: img ? [{ id: 0, filename: img }] : [], components: [{ type: 17, accent_color: color, components: [...(img ? [{ type: 12, items: [{ media: { url: 'attachment://' + img } }] }] : []), ...piezas] }] });
  await Promise.all(P.map(([k, color, piezas, img = k === 'bienvenida' ? 'shenkai_banner.jpg' : `e_${k}.png`]) => paso('panel ' + k, async () => {
    const ruta = `/channels/${C[k]}/messages`, id = ids.paneles[k] || (await api('GET', ruta + '?limit=30')).filter((x) => x.author.id === BOT && x.type === 0).at(-1)?.id;
    ids.paneles[k] = (await (id ? api('PATCH', ruta + '/' + id, cuerpo(color, img, piezas), img || undefined) : api('POST', ruta, cuerpo(color, img, piezas), img || undefined))).id;
  }))); guarda();
  await paso('publicación del foro', async () => { await api('PATCH', '/channels/' + ids.deseo, { name: '🐉 How to summon Shenlong' }); await api('PATCH', `/channels/${ids.deseo}/messages/${ids.deseo}`, cuerpo(JADE, 'e_ideas.png', [T(`**One wish per post,** with a clear title and a tag.\nIf it is already there, vote with 👍. The most voted go first.`)]), 'e_ideas.png'); });
  await paso('ficha del bot', async () => { await api('PATCH', '/applications/@me', { description: 'Guardian of R&C Studios, home of ShenKai DB. I welcome new warriors, open senzu tickets and watch over the seven Dragon Balls.' }); await api('PATCH', '/users/@me', { banner: 'data:image/png;base64,' + fs.readFileSync(S + 'shenkai_bot.png').toString('base64') }); });
  await paso('archivo', async () => { for (const m of await api('GET', `/channels/${C.archivo}/messages?limit=50`)) if (m.author.id === BOT && m.content.includes('Necesito ayuda')) await api('PATCH', `/channels/${C.archivo}/messages/${m.id}`, { content: m.content.replace('Necesito ayuda', 'I need help').replace('\nDe ', '\nFrom ').replace('guardado por', 'saved by').replace('mensajes', 'messages'), allowed_mentions: { parse: [] } }); });
  await paso('fijar', async () => { for (const k of ['general', 'capturas', 'memes', 'teorias', 'ingles', 'espanol', 'guerreros', 'pelea']) { await api('PUT', `/channels/${C[k]}/pins/${ids.paneles[k]}`); for (const x of await api('GET', `/channels/${C[k]}/messages?limit=10`)) if (x.type === 6 && x.author.id === BOT) await api('DELETE', `/channels/${C[k]}/messages/${x.id}`); } await api('PATCH', '/channels/' + ids.deseo, { flags: 2 }); });
})().catch((x) => console.log('FALLO ' + x.message));
