// Pasa los textos del bot a inglés. Si algún texto no aparece, no escribe nada.
const fs = require('fs'), D = 'C:/Users/usuario/Bot Discord PRUEBASDB/', S = __dirname + '/';
const CAMBIOS = {
  [D + 'tarjeta.js']: [["'NUEVO PODER'", "'NEW WARRIOR'"], ["'LLEGADA '", "'ARRIVAL '"]],
  [D + 'index.js']: [
    ["acaba de aterrizar en el Templo de Kami.${comunidad ? '' : ' Pasa la prueba para abrir el resto del servidor.'}", "just landed at Kami Lookout.${comunidad ? '' : ' Take the trial to open the rest of the server.'}"],
    ["comunidad ? fila(enlace('Leer las reglas', 'reglas'), enlace('Guía del juego', 'guia'))", "comunidad ? fila(enlace('Read the rules', 'reglas'), enlace('Game guide', 'guia'))"],
    ["fila(enlace('Pasar la prueba', 'verificar'), enlace('Leer las reglas', 'reglas'))", "fila(enlace('Take the trial', 'verificar'), enlace('Read the rules', 'reglas'))"],
    ["n === 1 ? '1 estrella' : `${n} estrellas`", "n === 1 ? '1 star' : `${n} stars`"],
    ['La prueba de Shenlong\\nMira el **icono del servidor**. ¿Cuántas estrellas tiene la esfera que cuida el dragón?', "Shenlong's trial\\nLook at the **server icon**. How many stars are on the Dragon Ball the dragon guards?"],
    ['Elige una esfera', 'Pick a Dragon Ball'], ["enlace('Elegir mi raza', 'roles'), enlace('Ir a general', 'general')", "enlace('Go to general', 'general')"],
    ['Ya pasaste la prueba. El servidor entero está abierto para ti.', 'You already passed the trial. The whole server is open to you.'],
    ['**Esa no es.** Fíjate bien y prueba otra vez.', '**Not that one.** Look closely and try again.'],
    ['### Prueba superada\\nYa eres <@&${ROL.z}> y tienes abierto todo el servidor.', '### Trial passed\\nYou are now <@&${ROL.z}> and the whole server is open to you.'],
    ['Primero pasa la prueba de Shenlong.', "Pass the trial first."], ["fila(enlace('Pasar la prueba', 'verificar'))", "fila(enlace('Take the trial', 'verificar'))"],
    ['`Tu raza ahora es ${l}.`', '`Your race is now ${l}.`'], ['Listo, te quité la raza.', 'Done, your race was removed.'], ['`Te avisaremos de: ${l}.`', '`We will ping you for: ${l}.`'], ['Listo, no te avisaré de nada.', "Done, no more pings for you."],
    ['Cuidando las siete esferas', 'Guarding the seven Dragon Balls'], ['Algo falló de nuestro lado. Inténtalo otra vez en un momento.', 'Something failed on our side. Try again in a moment.'],
  ],
  [D + 'tickets.js']: [
    ["label: 'Capturas o videos'", "label: 'Screenshots or videos'"], ["'¿Dónde juegas?'", "'Where do you play?'"], ["'Celular', 'Tablet', 'Consola'", "'Phone', 'Tablet', 'Console'"],
    ["  error: { emoji: '🐛', nombre: 'Error del juego'", "  bug: { emoji: '🐛', nombre: 'Game bug'"], ["largo('que', '¿Qué pasó?', 'Cuéntalo como lo viste'", "largo('que', 'What happened?', 'Tell it the way you saw it'"], ["'¿Qué estabas haciendo?', 'Así podemos repetirlo'", "'What were you doing?', 'So we can repeat it'"], ['Ayudan mucho, pero no son obligatorias', 'They help a lot, but are optional'],
    ["  reporte: { emoji: '🚨', nombre: 'Reportar a alguien'", "  report: { emoji: '🚨', nombre: 'Report someone'"], ["'¿A quién reportas?', 'Su nombre en Discord o en Roblox'", "'Who are you reporting?', 'Their Discord or Roblox name'"], ["'¿Qué hizo?', 'Cuándo y dónde pasó'", "'What did they do?', 'When and where it happened'"], ['Las pruebas aceleran todo', 'Proof speeds everything up'],
    ["  ayuda: { emoji: '🙋', nombre: 'Necesito ayuda'", "  help: { emoji: '🙋', nombre: 'I need help'"], ["'¿En qué te ayudamos?', 'Con el juego o con el servidor'", "'How can we help?', 'With the game or the server'"], ['Si hacen falta', 'If needed'],
    ["  otro: { emoji: '✉️', nombre: 'Otra cosa'", "  other: { emoji: '✉️', nombre: 'Something else'"], ["'Cuéntanos', 'Lo que quieras decirle al equipo'", "'Tell us', 'Anything you want to say to the team'"],
    ["{ que: 'Qué pasó', haciendo: 'Qué estaba haciendo', quien: 'A quién reporta', equipo: 'Dónde juega' }", "{ que: 'What happened', haciendo: 'What they were doing', quien: 'Reported person', equipo: 'Plays on' }"],
    ["tipo === 'ayuda' || tipo === 'otro' ? 'Mensaje'", "tipo === 'help' || tipo === 'other' ? 'Message'"], ["|| 'guerrero'", "|| 'warrior'"],
    ['Ya tienes un ticket abierto: <#${ya.id}>. Sigue por ahí.', 'You already have an open ticket: <#${ya.id}>. Keep going there.'], ['Tu ticket ya se está abriendo.', 'Your ticket is already being opened.'],
    ["el equipo ya recibió tu mensaje. ${e('shenlong')} Puedes añadir más detalles aquí; esta sala solo la ven tú y el equipo.", "the team got your message. ${e('shenlong')} You can add more details here. Only you and the team can see this room."],
    ["'Atender'", "'Claim'"], ["'Cerrar ticket'", "'Close ticket'"], ["'Avisando a '", "'Pinging '"], ['Aún no hay nadie más en el equipo', 'There is no one else on the team yet'], ['Capturas:', 'Screenshots:'],
    ['Ticket abierto\\nSigue por aquí: ', 'Ticket opened\\nContinue here: '], ['adjuntos: ', 'attachments: '],
    ["\\nDe <@${d.dueno}> · guardado por <@${quien}> · ${todos.length} mensajes${adj.length > caben.length ? ` · ${adj.length - caben.length} adjuntos no cupieron`", "\\nFrom <@${d.dueno}> · saved by <@${quien}> · ${todos.length} messages${adj.length > caben.length ? ` · ${adj.length - caben.length} attachments did not fit`"],
    ['Eso solo lo puede hacer el equipo.', 'Only the team can do that.'], ["'Lo atiende '", "'Claimed by '"], ['se encarga de tu ticket, <@${d.dueno}>.', 'is taking care of your ticket, <@${d.dueno}>.'],
    ['Este ticket ya está cerrado.', 'This ticket is already closed.'], ['Ticket cerrado\\nLo cerró <@${i.user.id}>. Si falta algo, el equipo puede reabrirlo.', 'Ticket closed\\nClosed by <@${i.user.id}>. If something is missing, the team can reopen it.'],
    ["'Reabrir'", "'Reopen'"], ["'Guardar y borrar'", "'Save and delete'"], ['Ticket reabierto\\nLo reabrió <@${i.user.id}>.', 'Ticket reopened\\nReopened by <@${i.user.id}>.'], ['Primero hay que cerrarlo.', 'Close it first.'], ['Guardando la conversación…', 'Saving the conversation…'],
    ['No pude guardar la conversación, así que no borré nada.', 'I could not save the conversation, so nothing was deleted.'], ['Intentar otra vez', 'Try again'],
  ],
  [S + 'probar.js']: [["includes('estrellas')", "includes('stars')"], ["includes('Ya pasaste')", "includes('You already passed')"], ["includes('Esa no es')", "includes('Not that one')"]],
  [S + 'probar_tickets.js']: [["['error', 'reporte', 'ayuda', 'otro']", "['bug', 'report', 'help', 'other']"], ["'abre:error'", "'abre:bug'"], ["'ticket:ayuda'", "'ticket:help'"], ["includes('Lo atiende')", "includes('Claimed by')"]],
};
const listo = {}; let mal = 0;
for (const f in CAMBIOS) { let t = fs.readFileSync(f, 'utf8'); for (const [a, b] of CAMBIOS[f]) { if (!t.includes(a)) { if (!t.includes(b)) { console.log('NO ESTÁ', f.split('/').pop(), a.slice(0, 70)); mal++; } continue; } t = t.split(a).join(b); } listo[f] = t; }
if (!mal) { for (const f in listo) fs.writeFileSync(f, listo[f]); console.log('OK  bot traducido'); }
for (const f of [D + 'index.js', D + 'tickets.js']) listo[f].split('\n').forEach((l, i) => { if (!/^\s*\/\//.test(l) && /[áéíóúñ¿¡]/.test(l.replace(/\/\/.*$/, ''))) console.log('queda', f.split('/').pop(), i + 1, l.trim().slice(0, 120)); });
