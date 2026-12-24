// Aura propia de PRUEBAS DB, hecha y animada en Blender con Baku. Unidades = studs; pies en z=0. Ciclo de 12 cuadros.
await ba.session.reset({ width: 341, height: 512, fps: 14 });
const DIR = 'C:/Users/usuario/AppData/Local/Temp/claude/s/451412719352/scratchpad/aura', S = C.scene, CICLO = 12, VIDA = 24;
let sem = 11; const rnd = (a = 0, b = 1) => { sem = (sem * 16807) % 2147483647; return a + (b - a) * sem / 2147483647; };
const sm = (a, b, x) => { x = Math.min(1, Math.max(0, (x - a) / (b - a))); return x * x * (3 - 2 * x); };
const col = (n) => { const c = D.collections.new(n); S.collection.children.link(c); return c; };
const cLlama = col('llama'), cNucleo = col('nucleo');

// materiales: luz plana, la transparencia sale del atributo "a" de cada malla
const mat = (n, rgb, k) => { const m = D.materials.new(n); m.use_nodes = true; const t = m.node_tree; for (const x of Array.from(t.nodes)) t.nodes.remove(x);
  const at = t.nodes.new('ShaderNodeAttribute'); at.attribute_name = 'a'; const mu = t.nodes.new('ShaderNodeMath'); mu.operation = 'MULTIPLY'; mu.inputs[1].default_value = k;
  const tr = t.nodes.new('ShaderNodeBsdfTransparent'), em = t.nodes.new('ShaderNodeEmission'), mx = t.nodes.new('ShaderNodeMixShader'), out = t.nodes.new('ShaderNodeOutputMaterial');
  em.inputs.get('Color').default_value = [...rgb, 1]; t.links.new(at.outputs.get('Fac'), mu.inputs[0]); t.links.new(mu.outputs[0], mx.inputs[0]); t.links.new(tr.outputs[0], mx.inputs[1]); t.links.new(em.outputs[0], mx.inputs[2]); t.links.new(mx.outputs[0], out.inputs.get('Surface'));
  m.surface_render_method = 'BLENDED'; m.diffuse_color = [...rgb, 1]; return m; };
const ORO = mat('llama', [1, 0.62, 0.02], 0.9), CLARO = mat('nucleo', [1, 0.93, 0.5], 1);

const malla = (n, filas, m) => { // filas: [[ [x,z,a], ... ], ...]
  const v = [], a = [], c = [], w = filas[0].length; filas.forEach((f) => f.forEach(([x, z, q]) => { v.push([x, 0, z]); a.push(q); }));
  for (let i = 0; i < filas.length - 1; i++) for (let j = 0; j < w - 1; j++) c.push([i * w + j, i * w + j + 1, (i + 1) * w + j + 1, (i + 1) * w + j]);
  const me = D.meshes.new(n); me.from_pydata(v, [], c); const at = me.attributes.new({ name: 'a', type: 'FLOAT', domain: 'POINT' }); at.data.foreach_set('value', a); me.materials.append(m); return me; };
const objeto = (n, me, c, y) => { const o = D.objects.new(n, me); c.objects.link(o); o.location = [0, y, 0]; return o; };

// una lengua de fuego: base difusa, borde de fuera nítido y punta afilada y curva
const U = [-1, -0.8, -0.3, 0.4, 0.93, 1], AU = [0, 0.55, 0.9, 1, 1, 0], NT = 16;
const lengua = (n, ancho, curva, nucleo) => { const f = []; for (let i = 0; i <= NT; i++) { const t = i / NT, w = ancho * Math.pow(1 - t, 1.12) * (0.7 + 0.3 * sm(0, 0.25, t)), x0 = curva * t * t - 0.12 * Math.sin(t * 3.14) * ancho;
    f.push(U.map((u, j) => nucleo ? [x0 + w * (0.52 + u * 0.17), t * 0.8 + 0.04, AU[j] * sm(0.02, 0.3, t) * sm(1, 0.6, t)] : [x0 + w * u, t, AU[j] * sm(0, 0.42, t)])); } return malla(n, f, nucleo ? CLARO : ORO); };

// silueta (lado derecho): sale de los pies, se abre y se cierra arriba
const P = [[0.7, 0.25], [2.0, 0.35], [2.95, 1.6], [3.25, 3.7], [3.05, 5.9], [2.4, 7.9], [1.45, 9.3], [0.15, 10.1]];
const cr = (a, b, c, d, t) => 0.5 * (2 * b + (c - a) * t + (2 * a - 5 * b + 4 * c - d) * t * t + (3 * b - a - 3 * c + d) * t * t * t);
const camino = (s) => { const u = Math.min(0.9999, Math.max(0, s)) * (P.length - 1), i = Math.floor(u), g = (k) => P[Math.max(0, Math.min(P.length - 1, k))]; return [0, 1].map((e) => cr(g(i - 1)[e], g(i)[e], g(i + 1)[e], g(i + 2)[e], u - i)); };
const anima = (o, fn) => { // fn(cuadro) -> [x, z, giro, sx, sz]; se repite para siempre
  o.animation_data_create(); const act = D.actions.new(o.name); o.animation_data.action = act; const d = [[], [], [], [], []];
  for (let f = 0; f <= VIDA; f++) fn(f).forEach((v, i) => d[i].push(f, v));
  [['location', 0], ['location', 2], ['rotation_euler', 1], ['scale', 0], ['scale', 2]].forEach(([p, e], i) => { const fc = act.fcurve_ensure_for_datablock(o, p, { index: e }); fc.keyframe_points.add(VIDA + 1); fc.keyframe_points.foreach_set('co', d[i]); for (let k = 0; k <= VIDA; k++) fc.keyframe_points[k].interpolation = 'LINEAR'; fc.modifiers.new('CYCLES'); fc.update(); }); };

let orden = 0;
for (const lado of [1, -1]) {
  const L = lado > 0 ? 'D' : 'I', N = 13;
  for (let k = 0; k < N; k++) {
    const largo = rnd(1.9, 3.1) * (k % 3 === 0 ? 1.35 : 1), ancho = rnd(0.72, 1.12), curva = rnd(-0.75, -0.05), fase = (k + rnd(0, 0.6)) * CICLO / N, dentro = rnd(-0.35, 0.12), abre = rnd(-0.1, 0.22), late = rnd(0, 6.28);
    const m1 = lengua(`lengua_${L}${k}`, ancho, curva, false), m2 = lengua(`luz_${L}${k}`, ancho, curva, true);
    for (let c = 0; c < VIDA / CICLO; c++) { // la misma lengua, media vida después: así el ciclo cierra
      const y = -0.01 * orden++, o = objeto(`lengua_${L}${k}_${c}`, m1, cLlama, y), n = objeto(`luz_${L}${k}_${c}`, m2, cNucleo, 0); n.parent = o; n.location = [0, -3, 0];
      anima(o, (f) => { const p = ((f + fase + c * CICLO) / VIDA) % 1, [x, z] = camino(Math.pow(p, 1.08)); const vivo = sm(-0.02, 0.09, p) * sm(1, 0.9, p), pulso = 1 + 0.2 * Math.sin(late + f * 6.2832 / CICLO * 2);
        const fuera = (0.55 * (1 - sm(0, 0.3, p)) + 0.72 * (1 - sm(0.35, 0.92, p)) + abre); // abajo se abren, arriba suben rectas
        return [lado * (x + dentro), z, lado * Math.atan(fuera), lado * vivo * (1 - 0.3 * sm(0.6, 1, p)), vivo * largo * pulso * (0.72 + 0.36 * sm(0.05, 0.55, p) - 0.12 * sm(0.75, 1, p))]; });
    }
  }
  // cresta: puntas altas que cierran el aura arriba, creciendo por turnos
  for (let k = 0; k < 4; k++) { const an = rnd(0.55, 0.8), l0 = [3.3, 2.7, 2.2, 1.7][k], x0 = [0.3, 0.75, 1.2, 0.05][k], f0 = k * 3.1 + (lado > 0 ? 0 : 1.6), m1 = lengua(`cresta_${L}${k}`, an, -0.3, false), m2 = lengua(`crestaluz_${L}${k}`, an, -0.3, true);
    for (let c = 0; c < 2; c++) { const o = objeto(`cresta_${L}${k}_${c}`, m1, cLlama, -0.01 * orden++), n = objeto(`crestaluz_${L}${k}_${c}`, m2, cNucleo, 0); n.parent = o; n.location = [0, -3, 0];
      anima(o, (f) => { const p = ((f + f0 + c * CICLO) / VIDA) % 1, v = sm(0, 0.35, p) * sm(1, 0.7, p); return [lado * x0 * (1.25 - 0.4 * p), 8.9 + 1.5 * p - 0.5 * x0, lado * 0.1, lado * v * (1 - 0.45 * p), v * l0 * (0.7 + 0.45 * p)]; }); } }
  // cuerpo difuso que une las lenguas
  const f = []; for (let i = 0; i <= 48; i++) { const s = i / 48, a = camino(s), b = camino(Math.min(1, s + 0.01)), c = camino(Math.max(0, s - 0.01)); let nx = b[1] - c[1], nz = -(b[0] - c[0]); const l = Math.hypot(nx, nz) || 1; nx /= l; nz /= l; const q = sm(0, 0.07, s) * sm(0.92, 0.66, s);
    f.push([[-1.9, 0], [-1.2, 0.14], [-0.6, 0.42], [-0.1, 0.7], [0.1, 0.5], [0.3, 0]].map(([d, al]) => [lado * (a[0] + nx * d * (0.2 + 0.8 * sm(0.1, 0.35, s) * sm(1, 0.75, s))), a[1] + nz * d * (0.2 + 0.8 * sm(0.1, 0.35, s) * sm(1, 0.75, s)), al * q])); }
  objeto(`cuerpo_${L}`, malla(`cuerpo_${L}`, f, ORO), cLlama, 0.5);
  // jirones sueltos que suben por dentro
  for (let k = 0; k < 7; k++) { const m = lengua(`jiron_${L}${k}`, rnd(0.1, 0.2), rnd(-0.2, 0.2), false), x0 = rnd(1.5, 2.7), z0 = rnd(0.4, 5.5), sube = rnd(3, 5), fase = rnd(0, CICLO), l0 = rnd(0.7, 1.5);
    for (let c = 0; c < 2; c++) { const o = objeto(`jiron_${L}${k}_${c}`, m, k % 2 ? cNucleo : cLlama, -1 - 0.01 * orden++);
      anima(o, (f2) => { const p = ((f2 + fase + c * CICLO) / VIDA) % 1, v = Math.sin(Math.PI * Math.min(1, p * 1.05)) ** 1.2; return [lado * x0 * (1 - 0.3 * p * p), z0 + sube * p, lado * 0.12 * (1 - p), v, v * l0]; }); } }
  // rayitos: chispazo de un cuadro, se apaga y vuelve
  for (let k = 0; k < 5; k++) { const s = 0.14 + 0.16 * k + rnd(0, 0.06), [x, z] = camino(s); let px = x - 0.2, pz = z; const pts = []; for (let i = 0; i < 6; i++) { pts.push([px, pz]); px += (i % 2 ? 0.2 : -0.24) * rnd(0.1, 1.7); pz += rnd(0.12, 0.55); }
    const fl = pts.map(([a, b], i) => { const w = 0.034 * (1 - Math.abs(i / 2.5 - 1) * 0.8), h = w * 0.4; return [[-2.6 * w, 0], [-w, 1], [w, 1], [2.6 * w, 0]].map(([d, al]) => [lado * (a + d), b + h, al]); });
    const o = objeto(`rayo_${L}${k}`, malla(`rayo_${L}${k}`, fl, CLARO), cNucleo, -4), ini = Math.floor(rnd(0, CICLO));
    for (let f2 = 0; f2 < VIDA; f2++) { const e = (f2 - ini + VIDA) % CICLO; o.hide_render = o.hide_viewport = !(e === 0 || e === 1 || e === 3); o.keyframe_insert('hide_render', { frame: f2 }); o.keyframe_insert('hide_viewport', { frame: f2 }); } }
}
// cámara plana de frente: 11.9 x 17.8 studs
const cam = D.cameras.new('camara'); cam.type = 'ORTHO'; cam.ortho_scale = 17.8; const oc = D.objects.new('camara', cam); S.collection.objects.link(oc); oc.location = [0, -20, 8]; oc.rotation_euler = [Math.PI / 2, 0, 0]; S.camera = oc;
S.render.engine = 'BLENDER_EEVEE'; S.eevee.taa_render_samples = 24; S.render.film_transparent = true; S.render.image_settings.file_format = 'PNG'; S.render.image_settings.color_mode = 'RGBA'; S.view_settings.view_transform = 'Standard'; S.render.resolution_x = 341; S.render.resolution_y = 512; S.render.resolution_percentage = 100;
S.frame_start = 0; S.frame_end = VIDA - 1;
await ba.session.save({ path: `${DIR}/aura.blend` });
for (const [n, a, b] of [['llama', false, true], ['nucleo', true, false]]) { cLlama.hide_render = a; cNucleo.hide_render = b; for (let f = 0; f < CICLO; f++) { S.frame_set(f); await ba.render.frame({ path: `${DIR}/r_${n}_${f}.png`, attach: 'none' }); } }
return { objetos: D.objects.length };
