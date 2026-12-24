// Piezas del aura de PRUEBAS DB (Blender + Baku): 3 llamas plumosas que nacen, crecen y se deshacen en 7 cuadros, 4 rayos y 3 destellos.
await ba.session.reset({ width: 876, height: 682, fps: 14 });
const DIR = 'C:/Users/usuario/AppData/Local/Temp/claude/s/451412719352/scratchpad/aura', S = C.scene, CW = 2.2, CH = CW * 341 / 146, FIN = 60; // la vida se anima en 60 cuadros suaves; se toman 7
let sem = 23; const rnd = (a = 0, b = 1) => { sem = (sem * 16807) % 2147483647; return a + (b - a) * sem / 2147483647; };
const sm = (a, b, x) => { x = Math.min(1, Math.max(0, (x - a) / (b - a))); return x * x * (3 - 2 * x); };
const col = (n) => { const c = D.collections.new(n); S.collection.children.link(c); return c; };
const cL = col('llamas'), cN = col('luz'), cXL = col('extras'), cXN = col('extras_luz');
const mat = (n, rgb) => { const m = D.materials.new(n); m.use_nodes = true; const t = m.node_tree; for (const x of Array.from(t.nodes)) t.nodes.remove(x);
  const at = t.nodes.new('ShaderNodeAttribute'); at.attribute_name = 'a'; const tr = t.nodes.new('ShaderNodeBsdfTransparent'), em = t.nodes.new('ShaderNodeEmission'), mx = t.nodes.new('ShaderNodeMixShader'), out = t.nodes.new('ShaderNodeOutputMaterial');
  em.inputs.get('Color').default_value = [...rgb, 1]; t.links.new(at.outputs.get('Fac'), mx.inputs[0]); t.links.new(tr.outputs[0], mx.inputs[1]); t.links.new(em.outputs[0], mx.inputs[2]); t.links.new(mx.outputs[0], out.inputs.get('Surface')); m.surface_render_method = 'BLENDED'; m.diffuse_color = [...rgb, 1]; return m; };
const ORO = mat('oro', [1, 0.7, 0.01]), CLARO = mat('claro', [1, 0.97, 0.55]);
const malla = (n, filas, m) => { const v = [], a = [], c = [], w = filas[0].length; filas.forEach((f) => f.forEach(([x, z, q]) => { v.push([x, 0, z]); a.push(q); }));
  for (let i = 0; i < filas.length - 1; i++) for (let j = 0; j < w - 1; j++) c.push([i * w + j, i * w + j + 1, (i + 1) * w + j + 1, (i + 1) * w + j]);
  const me = D.meshes.new(n); me.from_pydata(v, [], c); const at = me.attributes.new({ name: 'a', type: 'FLOAT', domain: 'POINT' }); at.data.foreach_set('value', a); me.materials.append(m); return me; };
let ord = 0; const obj = (n, filas, m, c, padre, y) => { const o = D.objects.new(n, malla(n, filas, m)); c.objects.link(o); if (padre) o.parent = padre; o.location = [0, y ?? -0.002 * ord++, 0]; return o; };

const perfil = (t) => Math.pow(1 - t, 1.55) * (0.8 + 0.2 * sm(0, 0.2, t)); // costados hundidos: punta larga y afilada
const pico = (W, k) => { const f = []; for (let i = 0; i <= 26; i++) { const t = i / 26, w = W * perfil(t) + 0.004; f.push([[-1.12, 0], [-0.86, 0.62], [-0.4, 0.86], [0.3, 0.94], [0.86, 0.94], [1.06, 0]].map(([u, a]) => [k * t * t + u * w, t, a * sm(0.03, 0.72, t)])); } return f; };
// veta: aguja fina que sigue la corriente de la llama
const veta = (W, k, u, g, t0, t1, a, fu = 0.5) => { const f = []; for (let i = 0; i <= 12; i++) { const s = i / 12, t = t0 + (t1 - t0) * s, x = k * t * t + u * W * perfil(Math.min(t, 0.98)), w = g * Math.pow(Math.sin(Math.PI * Math.pow(s, 0.8)), 0.8) + 0.001; f.push([[-1, 0], [-0.45, 1], [0.45, 1], [1, 0]].map(([q, al]) => [x + q * w, t, al * a * sm(0, fu, s)])); } return f; };
const claves = (o, fn) => { o.animation_data_create(); const act = D.actions.new(o.name); o.animation_data.action = act; const d = [[], [], [], []]; for (let f = 0; f <= FIN; f += 4) fn(f / FIN).forEach((v, i) => d[i].push(f, v));
  [['location', 0], ['location', 2], ['scale', 0], ['scale', 2]].forEach(([p, e], i) => { const fc = act.fcurve_ensure_for_datablock(o, p, { index: e }); fc.keyframe_points.add(d[i].length / 2); fc.keyframe_points.foreach_set('co', d[i]); for (let k = 0; k < d[i].length / 2; k++) { const q = fc.keyframe_points[k]; q.interpolation = 'BEZIER'; q.handle_left_type = q.handle_right_type = 'AUTO_CLAMPED'; } fc.update(); }); };

// [x, alto, medio ancho, curva]: un pico principal y puntas menores pegadas a él
const FORMAS = [
  [[0.22, 4.15, 0.62, 0.22], [-0.2, 3.05, 0.42, 0.08], [-0.52, 2.15, 0.34, 0.0], [0.52, 2.5, 0.28, 0.2], [0.0, 3.55, 0.3, 0.12]],
  [[0.05, 4.2, 0.55, 0.3], [0.42, 3.1, 0.36, 0.26], [-0.34, 2.75, 0.42, 0.02], [-0.62, 1.7, 0.26, -0.03], [-0.12, 3.5, 0.28, 0.14]],
  [[0.36, 3.85, 0.6, 0.18], [-0.04, 3.5, 0.4, 0.14], [-0.42, 2.5, 0.4, 0.04], [0.66, 1.9, 0.22, 0.16], [-0.68, 1.6, 0.24, 0]],
];
FORMAS.forEach((picos, v) => { const X = (v - 1) * CW;
  [...picos].reverse().forEach(([x, L, W, k], i) => { const n = `llama${v + 1}_${i}`, o = obj(n, pico(W, k), ORO, cL), fase = i === picos.length - 1 ? 0 : rnd(-0.1, 0.12), amp = rnd(0.03, 0.09);
    claves(o, (p0) => { const p = Math.min(1, Math.max(0, p0 + fase)); return [X + x * (0.75 + 0.25 * sm(0, 0.4, p)) + amp * Math.sin(p * 6.28 + i), 0.3 + 1.75 * sm(0.42, 1, p), 1.12 - 0.62 * sm(0.45, 1, p), L * (0.5 + 0.54 * sm(0, 0.42, p) - 0.5 * sm(0.5, 1, p))]; });
    const m = Math.round(9 + W * 14); for (let q = 0; q < m; q++) { const t0 = rnd(0.02, 0.5), borde = q % 3 === 0; obj(`${n}_v${q}`, veta(W, k, borde ? rnd(0.85, 1.2) * (q % 2 ? 1 : -1) : rnd(-1.0, 1.0), rnd(0.016, 0.04), borde ? t0 * 0.7 : t0 * 0.6, borde ? t0 * 0.7 + rnd(0.25, 0.45) : rnd(0.5, 0.8), 0.95), ORO, cL, o); }
    const h = Math.round(3 + W * 11); for (let q = 0; q < h; q++) { const t0 = rnd(0.08, 0.42); obj(`${n}_l${q}`, veta(W, k, rnd(-0.45, 0.86), rnd(0.015, 0.05), t0, Math.min(0.97, t0 + rnd(0.28, 0.55)), rnd(0.3, 0.75)), CLARO, cN, o); }
    obj(`${n}_alma`, veta(W, k, 0.3, W * 0.22, 0.25, 0.99, 0.42), CLARO, cN, o); }); });

// extras: 4 rayos quebrados con ramas y 3 destellos de plumas (7 celdas en fila)
const EX = (i) => 20 + (i - 3) * CW;
const trazo = (pts, g) => pts.map(([x, z], i) => { const a = pts[Math.max(0, i - 1)], b = pts[Math.min(pts.length - 1, i + 1)], l = Math.hypot(b[0] - a[0], b[1] - a[1]) || 1, nx = (b[1] - a[1]) / l, nz = -(b[0] - a[0]) / l, w = g * (Math.pow(Math.sin(Math.PI * (0.04 + 0.92 * i / (pts.length - 1))), 0.6)) * (i % 2 ? 1.35 : 0.8); return [[-1, 0.0], [-0.7, 1], [0.7, 1], [1, 0.0]].map(([q, al]) => [x + nx * q * w, z + nz * q * w, al]); });
for (let r = 0; r < 4; r++) { const pts = []; let x = -0.55, z = 4.5; const n = 13; for (let i = 0; i < n; i++) { pts.push([EX(r) + x, z]); const plano = i % 4 === 1 || (i + r) % 5 === 0; x += (plano ? rnd(0.16, 0.28) : rnd(-0.05, 0.1)); z -= plano ? rnd(0.02, 0.12) : rnd(0.32, 0.5); if (x > 0.72) x -= rnd(0.1, 0.25); if (z < 0.5) break; }
  obj(`rayo${r}`, trazo(pts, 0.05), CLARO, cXN); obj(`rayo${r}_halo`, trazo(pts, 0.1), ORO, cXL);
  for (const k of [3, 7]) if (pts[k]) { const s = k === 3 ? 1 : -1, rama = [pts[k]]; for (let i = 1; i < 5; i++) rama.push([rama[i - 1][0] + s * rnd(0.06, 0.2), rama[i - 1][1] - rnd(0.08, 0.3)]); obj(`rama${r}_${k}`, trazo(rama, 0.028), CLARO, cXN); obj(`rama${r}_${k}h`, trazo(rama, 0.05), ORO, cXL); } }
for (let r = 0; r < 3; r++) for (let q = 0; q < 9; q++) { const L = q ? rnd(0.8, 2.2) : 3.4, x = EX(4 + r) + (q ? rnd(-0.32, 0.32) : 0), z = 2.55 + (q ? rnd(-0.7, 0.5) : 0) - L / 2, w = q ? rnd(0.05, 0.11) : 0.17; const f = (g, a) => { const o = []; for (let i = 0; i <= 14; i++) { const s = i / 14, h = g * Math.pow(Math.sin(Math.PI * s), 1.7) + 0.001; o.push([[-1, 0], [-0.6, a], [0.6, a], [1, 0]].map(([u, al]) => [x + u * h + 0.12 * (s - 0.5), z + L * s, al])); } return o; }; obj(`destello${r}_${q}`, f(w, 0.95), ORO, cXL); if (q < 5) obj(`destello${r}_${q}l`, f(w * 0.45, 0.8), CLARO, cXN); }

const cam = D.cameras.new('camara'); cam.type = 'ORTHO'; const oc = D.objects.new('camara', cam); S.collection.objects.link(oc); oc.rotation_euler = [Math.PI / 2, 0, 0]; S.camera = oc;
S.render.engine = 'BLENDER_EEVEE'; S.eevee.taa_render_samples = 16; S.render.film_transparent = true; S.render.image_settings.file_format = 'PNG'; S.render.image_settings.color_mode = 'RGBA'; S.view_settings.view_transform = 'Standard'; S.render.resolution_percentage = 100; S.frame_start = 0; S.frame_end = FIN;
const encuadre = (x, celdas) => { oc.location = [x, -20, CH / 2]; cam.ortho_scale = Math.max(CW * celdas, CH); S.render.resolution_x = 292 * celdas; S.render.resolution_y = 682; };
encuadre(0, 3); await ba.session.save({ path: `${DIR}/aura.blend` });
const solo = (c) => { for (const x of [cL, cN, cXL, cXN]) x.hide_render = x !== c; };
for (const [n, c] of [['L', cL], ['N', cN]]) { solo(c); for (let k = 0; k < 7; k++) { S.frame_set(Math.round(3 + k * 53 / 6)); await ba.render.frame({ path: `${DIR}/z_${n}_${k}.png`, attach: 'none' }); } }
encuadre(20, 7); for (const [n, c] of [['XL', cXL], ['XN', cXN]]) { solo(c); await ba.render.frame({ path: `${DIR}/z_${n}.png`, attach: 'none' }); }
return { objetos: D.objects.length };
