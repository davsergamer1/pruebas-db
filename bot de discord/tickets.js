// Tickets: botón -> formulario -> sala privada con el equipo -> cerrar -> guardar la conversación y borrar la sala
const fs = require('fs');
const path = require('path');
const { ChannelType, OverwriteType, PermissionFlagsBits: P } = require('discord.js');

const V2 = 32768, SOLO_TU = 64, JADE = 0x2e8b57, RUBI = 0xb5182b, HUESO = 0xede6d6;
const largo = (id, label, description, max, style = 2) => ({ type: 18, label, description, component: { type: 4, custom_id: id, style, max_length: max, required: true } });
const captura = (description) => ({ type: 18, label: 'Screenshots or videos', description, component: { type: 19, custom_id: 'captura', min_values: 0, max_values: 4, required: false } });
const equipo = { type: 18, label: 'Where do you play?', component: { type: 3, custom_id: 'equipo', required: true, options: ['PC', 'Phone', 'Tablet', 'Console'].map((x) => ({ label: x, value: x })) } };

const TIPOS = {
  bug: { emoji: '🐛', nombre: 'Game bug', color: RUBI, roles: ['sacerdote', 'angel', 'kaioshin'], campos: [largo('que', 'What happened?', 'Tell it the way you saw it', 1000), largo('haciendo', 'What were you doing?', 'So we can repeat it', 600), equipo, captura('They help a lot, but are optional')] },
  report: { emoji: '🚨', nombre: 'Report someone', color: RUBI, roles: ['sacerdote', 'angel'], campos: [largo('quien', 'Who are you reporting?', 'Their Discord or Roblox name', 100, 1), largo('que', 'What did they do?', 'When and where it happened', 1000), captura('Proof speeds everything up')] },
  help: { emoji: '🫘', nombre: 'I need help', color: JADE, roles: ['sacerdote', 'angel', 'kaioshin'], campos: [largo('que', 'How can we help?', 'With the game or the server', 1000), captura('If needed')] },
  other: { emoji: '✉️', nombre: 'Something else', color: HUESO, roles: ['sacerdote', 'angel', 'kaioshin'], campos: [largo('que', 'Tell us', 'Anything you want to say to the team', 1000), captura('If needed')] },
};
const TITULOS = { que: 'What happened', haciendo: 'What they were doing', quien: 'Reported person', equipo: 'Plays on' };

const texto = (content) => ({ type: 10, content });
const raya = { type: 14, divider: true, spacing: 1 };
const fila = (...components) => ({ type: 1, components });
const boton = (custom_id, label, style, name) => ({ type: 2, style, custom_id, label, emoji: { name } });
const mensaje = (color, piezas, flags = 0) => ({ flags: V2 | flags, components: [{ type: 17, accent_color: color, components: piezas }], allowedMentions: { parse: [] } });
const cita = (t) => '> ' + t.trim().replace(/\n+/g, '\n> ');

module.exports = function crear({ ROL, CAN, G, log, e = () => '' }) {
  const CUENTA = path.join(__dirname, 'tickets.json');
  const numero = () => { let n = 0; try { n = JSON.parse(fs.readFileSync(CUENTA, 'utf8')).n; } catch {} fs.writeFileSync(CUENTA, JSON.stringify({ n: ++n })); return String(n).padStart(4, '0'); };
  const abriendo = new Set();
  const datos = (c) => { const m = /^Ticket (\d+) · (\w+) · (\d+)$/.exec(c?.topic || ''); return m && c.parentId === CAN.c_tickets ? { n: m[1], tipo: m[2], dueno: m[3] } : null; };
  const cerrado = (c, id) => c.permissionOverwrites.cache.get(id)?.deny.has(P.SendMessages) ?? false;
  const abierto = (guild, id) => guild.channels.cache.find((c) => datos(c)?.dueno === id && !cerrado(c, id));
  const esEquipo = (m, tipo) => ['zeno', ...(TIPOS[tipo]?.roles || [])].some((r) => m.roles.cache.has(ROL[r]));
  const aviso = (color, t) => mensaje(color, [texto(t)], SOLO_TU);

  async function abre(i, tipo) {
    const T = TIPOS[tipo];
    await i.deferReply({ flags: SOLO_TU });
    const ya = abierto(i.guild, i.user.id);
    if (ya || abriendo.has(i.user.id)) return i.editReply(aviso(RUBI, ya ? `You already have an open ticket: <#${ya.id}>. Keep going there.` : 'Your ticket is already being opened.'));
    abriendo.add(i.user.id);
    try {
      const n = numero(), lee = [P.ViewChannel, P.SendMessages, P.AttachFiles, P.EmbedLinks, P.ReadMessageHistory], quien = i.user.username.replace(/[^\p{L}\p{N}_-]/gu, '').slice(0, 20) || 'warrior';
      const canal = await i.guild.channels.create({
        name: `「${T.emoji}」${tipo}-${n}-${quien}`, type: ChannelType.GuildText, parent: CAN.c_tickets, topic: `Ticket ${n} · ${tipo} · ${i.user.id}`,
        permissionOverwrites: [
          { id: G, type: OverwriteType.Role, deny: [P.ViewChannel] },
          { id: i.client.user.id, type: OverwriteType.Member, allow: lee },
          { id: i.user.id, type: OverwriteType.Member, allow: lee },
          ...['zeno', ...T.roles].map((r) => ({ id: ROL[r], type: OverwriteType.Role, allow: lee })),
        ],
      });
      const partes = [];
      for (const { component: c } of T.campos) {
        if (c.type === 19) continue;
        const v = c.type === 3 ? i.fields.getStringSelectValues(c.custom_id).join(', ') : i.fields.getTextInputValue(c.custom_id);
        partes.push(`**${tipo === 'help' || tipo === 'other' ? 'Message' : TITULOS[c.custom_id]}**\n${cita(v)}`);
      }
      // se avisa a quienes tengan el rol; si aún no hay nadie, a la persona dueña del servidor
      const eq = i.guild.members.cache.filter((m) => !m.user.bot && m.id !== i.user.id && T.roles.some((r) => m.roles.cache.has(ROL[r]))).map((m) => m.id).slice(0, 10);
      if (!eq.length && i.user.id !== i.guild.ownerId) eq.push(i.guild.ownerId);
      await canal.send({
        ...mensaje(T.color, [
          texto(`## ${T.emoji} ${T.nombre} · ${n}\n<@${i.user.id}>, the team got your message. ${e('shenlong')} You can add more details here. Only you and the team can see this room.`), raya,
          texto(partes.join('\n\n')), raya,
          fila(boton('t_atender', 'Claim', 3, '🙌'), boton('t_cerrar', 'Close ticket', 2, '🔒')),
          texto(`-# ${eq.length ? 'Pinging ' + eq.map((x) => `<@${x}>`).join(' ') : 'There is no one else on the team yet'}`),
        ]),
        allowedMentions: { users: [i.user.id, ...eq] },
      });
      const fotos = T.campos.some((c) => c.component.type === 19) ? [...(i.fields.getUploadedFiles('captura')?.values() || [])] : [];
      if (fotos.length) await canal.send({ content: 'Screenshots:', files: fotos.map((f) => ({ attachment: f.url, name: f.name })) }).catch(() => canal.send({ content: 'Screenshots:\n' + fotos.map((f) => f.url).join('\n') }));
      log(`ticket ${n} (${tipo}) de ${i.user.id}`);
      return i.editReply(aviso(JADE, `### ${e('garra')}Ticket opened\nContinue here: <#${canal.id}>`));
    } finally { abriendo.delete(i.user.id); }
  }

  // junta los textos de un mensaje hecho con paneles
  const saca = (cs) => (cs || []).map((c) => c.content || saca(c.components)).filter(Boolean).join('\n');
  async function archiva(c, d, quien) {
    const todos = [];
    for (let antes; todos.length < 2000;) { const l = [...(await c.messages.fetch({ limit: 100, ...(antes && { before: antes }) })).values()]; todos.push(...l); if (l.length < 100) break; antes = l.at(-1).id; }
    todos.reverse();
    const hora = (m) => m.createdAt.toLocaleString('sv').slice(0, 16);
    const lineas = todos.map((m) => `[${hora(m)}] ${m.author.username}: ${m.content || saca(m.components.map((x) => x.toJSON()))}${m.attachments.size ? '\n    attachments: ' + m.attachments.map((a) => a.name).join(', ') : ''}`);
    const adj = todos.flatMap((m) => [...m.attachments.values()]), caben = []; let peso = 0;
    for (const a of adj) if (caben.length < 8 && peso + a.size < 8e6) { caben.push({ attachment: a.url, name: a.name }); peso += a.size; }
    const archivo = await c.guild.channels.fetch(CAN.archivo);
    await archivo.send({
      content: `**Ticket ${d.n}** · ${TIPOS[d.tipo]?.nombre || d.tipo}\nFrom <@${d.dueno}> · saved by <@${quien}> · ${todos.length} messages${adj.length > caben.length ? ` · ${adj.length - caben.length} attachments did not fit` : ''}`,
      files: [{ attachment: Buffer.from('\uFEFF' + lineas.join('\r\n'), 'utf8'), name: `ticket-${d.n}.txt` }, ...caben], allowedMentions: { parse: [] },
    });
  }

  // devuelve true si el toque era de los tickets
  return async function tickets(i) {
    const id = i.customId || '';
    if (i.guildId !== G) return false;
    if (i.isButton() && id.startsWith('ticket:')) {
      const tipo = id.slice(7), T = TIPOS[tipo], ya = abierto(i.guild, i.user.id);
      if (!T) return false;
      if (ya) await i.reply(aviso(RUBI, `You already have an open ticket: <#${ya.id}>. Keep going there.`));
      else await i.showModal({ custom_id: 'abre:' + tipo, title: T.nombre, components: T.campos });
      return true;
    }
    if (i.isModalSubmit() && id.startsWith('abre:')) { if (TIPOS[id.slice(5)]) await abre(i, id.slice(5)); return true; }
    if (!i.isButton() || !id.startsWith('t_')) return false;
    const c = i.channel, d = datos(c);
    if (!d) return true;
    const mio = i.user.id === d.dueno, staff = esEquipo(i.member, d.tipo);
    if (id === 't_cerrar' ? !(mio || staff) : !staff) { await i.reply(aviso(RUBI, 'Only the team can do that.')); return true; }

    if (id === 't_atender') {
      const j = i.message.components.map((x) => x.toJSON());
      for (const x of j[0].components) if (x.type === 1) x.components[0] = { type: 2, style: 2, custom_id: 't_atender', label: 'Claimed by ' + i.member.displayName.slice(0, 40), disabled: true, emoji: { name: '🙌' } };
      await i.update({ flags: V2, components: j, allowedMentions: { parse: [] } });
      await c.send({ ...mensaje(JADE, [texto(`<@${i.user.id}> is taking care of your ticket, <@${d.dueno}>. ${e('bola7')}`)]), allowedMentions: { users: [d.dueno] } });
    } else if (id === 't_cerrar') {
      if (cerrado(c, d.dueno)) { await i.reply(aviso(HUESO, 'This ticket is already closed.')); return true; }
      await i.deferUpdate();
      await c.permissionOverwrites.edit(d.dueno, { SendMessages: false });
      await c.send(mensaje(HUESO, [texto(`### 🔒 Ticket closed\nClosed by <@${i.user.id}>. If something is missing, the team can reopen it.`), fila(boton('t_reabrir', 'Reopen', 2, '🔓'), boton('t_borrar', 'Save and delete', 4, '🗃️'))]));
      log(`ticket ${d.n} cerrado por ${i.user.id}`);
    } else if (id === 't_reabrir') {
      await i.update(mensaje(JADE, [texto(`### 🔓 Ticket reopened\nReopened by <@${i.user.id}>.`)]));
      await c.permissionOverwrites.edit(d.dueno, { SendMessages: true });
    } else if (id === 't_borrar') {
      if (!cerrado(c, d.dueno)) { await i.reply(aviso(RUBI, 'Close it first.')); return true; }
      await i.update(mensaje(HUESO, [texto('Saving the conversation…')]));
      try { await archiva(c, d, i.user.id); } catch (e) { // sin copia no se borra nada
        log(`ticket ${d.n} no se pudo guardar: ${e.message}`);
        await i.editReply(mensaje(RUBI, [texto('I could not save the conversation, so nothing was deleted.'), fila(boton('t_borrar', 'Try again', 4, '🗃️'))]));
        return true;
      }
      await c.delete(`Ticket ${d.n} guardado`);
      log(`ticket ${d.n} guardado y borrado por ${i.user.id}`);
    }
    return true;
  };
};
module.exports.TIPOS = TIPOS;
