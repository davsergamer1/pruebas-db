// Rol propio y separado para Shenlong (un bot no puede cambiar el suyo) y comandos /scouter y /top
var codigo = require('fs').readFileSync(__dirname + '/comunidad.js', 'utf8');
eval(codigo.slice(0, codigo.indexOf('(async () => {')).replace(/\bconst\b/g, 'var'));
(async () => {
  await paso('rol de Shenlong', async () => {
    if (!R.dragon) { R.dragon = (await api('POST', `/guilds/${G}/roles`, { name: '🐲 Eternal Dragon', color: 0x2e8b57, hoist: true, permissions: '0', mentionable: false })).id; guarda(); }
    const l = (await api('GET', `/guilds/${G}/roles`)), k = l.find((r) => r.id === R.kaioshin).position; await api('PATCH', `/guilds/${G}/roles`, [{ id: R.dragon, position: k }]);
    await api('PUT', `/guilds/${G}/members/${BOT}/roles/${R.dragon}`);
    const m = await api('GET', `/guilds/${G}/members/${BOT}`), v = (await api('GET', `/guilds/${G}/roles`)).sort((a, b) => b.position - a.position);
    return `puesto: ${m.roles.includes(R.dragon)} | ` + v.slice(0, 7).map((r) => r.name + (r.hoist ? '' : ' (junto)')).join(' > ');
  });
  await paso('comandos', async () => (await api('PUT', `/applications/${BOT}/guilds/${G}/commands`, require(D + 'poder.js').COMANDOS)).map((c) => '/' + c.name).join(' '));
})();