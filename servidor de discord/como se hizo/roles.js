// Todos los roles separados en la lista de miembros; las razas van encima de Z Warrior para que se vean
var codigo = require('fs').readFileSync(__dirname + '/comunidad.js', 'utf8');
eval(codigo.slice(0, codigo.indexOf('(async () => {')).replace(/\bconst\b/g, 'var'));
const ORDEN = ['zeno', 'sacerdote', 'angel', 'kaioshin', 'capsule', 'campeon', 'cronista', 'ui', 'blue', 'god', 'ssj3', 'ssj', 'r_saiyajin', 'r_humano', 'r_namek', 'r_majin', 'r_frio', 'r_androide', 'z', 'a_novedades', 'a_torneos', 'a_pelea'];
(async () => {
  await paso('separados', async () => { for (const k of ORDEN) await api('PATCH', `/guilds/${G}/roles/${R[k]}`, { hoist: true }); });
  await paso('orden', () => api('PATCH', `/guilds/${G}/roles`, ORDEN.map((k, i) => ({ id: R[k], position: ORDEN.length - i }))).then(() => {}));
  const l = (await api('GET', `/guilds/${G}/roles`)).sort((a, b) => b.position - a.position);
  l.forEach((r) => console.log(`${r.position} ${r.hoist ? 'separado' : 'junto   '} ${r.name}`));
})();
