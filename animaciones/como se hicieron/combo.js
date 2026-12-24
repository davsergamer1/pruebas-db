// Combo de 5 golpes para el cuerpo R6. Ejes de Roblox: x derecha, y arriba, -z al frente; suelo en y = -3.
// Se animan objetivos (puños, pies, cadera) con curvas de Blender y aquí se resuelve cada articulación.
const DIR = params.dir;
const FPS = 60, PASO = 16, LARGO = 34; // cada golpe encadena a los 16 cuadros (0,27 s)

// ---------- matemáticas (cuaterniones w,x,y,z en ejes de Roblox) ----------
const add = (a, b) => [a[0] + b[0], a[1] + b[1], a[2] + b[2]], sub = (a, b) => [a[0] - b[0], a[1] - b[1], a[2] - b[2]], esc = (a, k) => [a[0] * k, a[1] * k, a[2] * k];
const largo = (a) => Math.hypot(a[0], a[1], a[2]), uni = (a) => esc(a, 1 / (largo(a) || 1));
const qm = (a, b) => [a[0] * b[0] - a[1] * b[1] - a[2] * b[2] - a[3] * b[3], a[0] * b[1] + a[1] * b[0] + a[2] * b[3] - a[3] * b[2], a[0] * b[2] - a[1] * b[3] + a[2] * b[0] + a[3] * b[1], a[0] * b[3] + a[1] * b[2] - a[2] * b[1] + a[3] * b[0]];
const qc = (q) => [q[0], -q[1], -q[2], -q[3]], qr = (q, v) => qm(qm(q, [0, v[0], v[1], v[2]]), qc(q)).slice(1);
const eje = (x, y, z, g) => { const h = (g * Math.PI) / 360, s = Math.sin(h); return [Math.cos(h), x * s, y * s, z * s]; };
const arco = (a, b) => { a = uni(a); b = uni(b); const d = a[0] * b[0] + a[1] * b[1] + a[2] * b[2], q = [1 + d, a[1] * b[2] - a[2] * b[1], a[2] * b[0] - a[0] * b[2], a[0] * b[1] - a[1] * b[0]], n = Math.hypot(...q); return n < 1e-4 ? [0, 1, 0, 0] : q.map((x) => x / n); };
const cf = (p, q) => ({ p, q }), por = (a, b) => cf(add(a.p, qr(a.q, b.p)), qm(a.q, b.q)), inv = (a) => { const q = qc(a.q); return cf(esc(qr(q, a.p), -1), q); };
const ID = [1, 0, 0, 0];

// ---------- cuerpo R6 ----------
const HUESOS = { rShoulder: { c0: [1, 0.5, 0], c1: [-0.5, 0.5, 0], v: [0.15, -1.5, 0], d: [0.35, 0, 0] }, lShoulder: { c0: [-1, 0.5, 0], c1: [0.5, 0.5, 0], v: [-0.15, -1.5, 0], d: [-0.35, 0, 0] }, rHip: { c0: [1, -1, 0], c1: [0.5, 1, 0], v: [0, -2, 0], d: [-0.5, 0, 0] }, lHip: { c0: [-1, -1, 0], c1: [-0.5, 1, 0], v: [0, -2, 0], d: [0.5, 0, 0] } };
const ORDEN = ['rootJoint', 'neck', 'rShoulder', 'lShoulder', 'rHip', 'lHip'];
function partes(m) { // articulaciones -> posición de cada pieza
  const t = m.rootJoint, o = { torso: t, cabeza: por(por(por(t, cf([0, 1, 0], ID)), m.neck), cf([0, 0.5, 0], ID)) };
  for (const k in HUESOS) o[k] = por(por(por(t, cf(HUESOS[k].c0, ID)), m[k]), cf(esc(HUESOS[k].c1, -1), ID));
  return o;
}
// h cadera [x, salto, z] · r tronco [inclinar (- adelante), girar (+ izquierda), ladear] · c cabeza [inclinar, girar] · s empuje de hombros [der, izq]
function resuelve(P) {
  const q = qm(qm(eje(0, 1, 0, P.r[1]), eje(1, 0, 0, P.r[0])), eje(0, 0, 1, P.r[2]));
  const cadera = (y) => por(cf([P.h[0], y - 1, P.h[2]], q), cf([0, 1, 0], ID));
  const punta = (t, k, meta) => { const o = add(t.p, qr(t.q, add(HUESOS[k].c0, HUESOS[k].d))); return add(o, esc(uni(sub(meta, o)), largo(HUESOS[k].v))); };
  let y = 0; for (let i = 0; i < 12; i++) { const t = cadera(y), bajo = Math.min(...[['rHip', P.rf], ['lHip', P.lf]].map(([k, m]) => punta(t, k, m)[1])); y += -3 - bajo; } // el pie de apoyo toca el suelo
  const t = cadera(y + P.h[1]), m = { rootJoint: t };
  const cab = qm(eje(0, 1, 0, P.r[1] * 0.2 + P.c[1]), eje(1, 0, 0, P.c[0])); m.neck = cf([0, 0, 0], qm(qc(t.q), cab)); // la mirada no suelta al rival
  const mete = (k, meta, empuje) => { const H = HUESOS[k], l = sub(por(inv(t), cf(meta, ID)).p, add(H.c0, H.d)), d = uni(l), g = arco(H.v, d), e = empuje * 0.3; m[k] = cf(add(sub(H.d, qr(g, H.d)), esc(d, e)), g); m[k].e = e; };
  mete('rShoulder', P.rh, P.s[0]); mete('lShoulder', P.lh, P.s[1]); mete('rHip', P.rf, 0); mete('lHip', P.lf, 0);
  return m;
}

// ---------- poses clave ----------
const G = { h: [0, 0, 0], r: [-6, -28, 0], c: [0, 0], s: [0, 0], rh: [0.75, 0.75, -0.9], lh: [-0.5, 0.95, -1.7], rf: [0.75, -3, 0.9], lf: [-0.6, -3, -0.9] };
const con = (a, b) => ({ ...a, ...b });
// final de cada golpe = carga del siguiente
const FIN1 = con(G, { h: [0, 0, -0.55], r: [-10, 46, 2], rh: [0.55, 0.7, -2.2], lh: [-1.75, 0.35, 0.75], rf: [0.75, -3, 0.5], lf: [-0.6, -3, -1.45], s: [0.1, -0.1] });
const FIN2 = con(G, { h: [0.05, 0, -0.6], r: [-6, -58, -3], rh: [1.7, 0.5, 0.7], lh: [-0.5, 0.75, -2.0], rf: [1.0, -3, 1.0], lf: [-0.45, -3, -1.2], s: [0, 0.1] });
const FIN3 = con(G, { h: [-0.05, -0.1, -0.4], r: [-20, 58, -8], rh: [0.9, 0.5, -1.7], lh: [-1.55, -1.1, 0.9], rf: [1.0, -3, -1.1], lf: [-0.8, -3, 0.75] });
const FIN4 = con(G, { h: [0, 0, -0.25], r: [-4, -70, 4], rh: [1.75, 0.75, 1.1], lh: [-0.3, 1.5, -1.6], rf: [0.9, -3, 1.25], lf: [-0.55, -3, -1.0], s: [-0.1, 0] });
const GOLPES = [
  // 1 · directo de derecha: la cadera sale antes que el puño
  { 0: con(G, { r: [-4, -46, -2], rh: [1.5, 0.45, 0.25], s: [-0.15, 0] }), 2: con(G, { h: [0, 0, 0.12], r: [-2, -54, -3], rh: [1.75, 0.3, 0.7], lh: [-0.35, 0.95, -1.85], s: [-0.2, 0] }),
    4: con(G, { h: [0, 0, -0.35], r: [-10, -8, 0], rh: [1.35, 0.55, -0.9], lh: [-0.8, 0.8, -1.2], lf: [-0.6, -2.75, -1.35] }),
    6: con(G, { h: [0, 0, -0.75], r: [-15, 50, 3], rh: [0.15, 0.25, -4], lh: [-1.5, 0.45, 0.35], lf: [-0.6, -3, -1.7], rf: [0.7, -3, 0.35], s: [0.38, -0.1] }),
    8: con(G, { h: [0, 0, -0.9], r: [-18, 60, 4], rh: [-0.05, 0.25, -4], lh: [-1.75, 0.4, 0.75], lf: [-0.6, -3, -1.7], rf: [0.7, -3, 0.35], s: [0.45, -0.1] }),
    11: con(G, { h: [0, 0, -0.78], r: [-14, 53, 3], rh: [0.1, 0.25, -3.6], lh: [-1.7, 0.4, 0.7], lf: [-0.6, -3, -1.65], rf: [0.7, -3, 0.4], s: [0.32, -0.1] }), 16: FIN1, 26: con(G, { r: [-7, -34, 0] }), 33: G },
  // 2 · gancho de izquierda que entra por fuera
  { 0: FIN1, 2: con(FIN1, { h: [0, 0, -0.5], r: [-8, 54, 4], lh: [-2.1, 0.45, 0.6], s: [0, -0.2] }),
    4: con(FIN1, { h: [0, 0, -0.75], r: [-10, 10, 2], lh: [-2.6, 0.75, -1.1], rh: [0.9, 0.7, -1.2], rf: [0.85, -3, 0.9] }),
    6: con(FIN1, { h: [0, 0, -0.9], r: [-10, -48, -4], lh: [-0.1, 0.85, -3.6], rh: [1.2, 0.8, -0.2], rf: [0.95, -3, 0.95], s: [0, 0.38] }),
    8: con(FIN1, { h: [0.05, 0, -0.95], r: [-10, -66, -6], lh: [0.9, 0.8, -3.2], rh: [1.55, 0.6, 0.35], rf: [1.0, -3, 1.0], s: [-0.1, 0.42] }),
    11: con(FIN2, { h: [0.05, 0, -0.8], r: [-8, -62, -5], lh: [0.5, 0.8, -2.8], s: [0, 0.28] }), 16: FIN2, 26: con(G, { r: [-7, -34, 0] }), 33: G },
  // 3 · patada circular: la pierna viaja por fuera y el tronco se echa atrás para equilibrar
  { 0: FIN2, 2: con(FIN2, { h: [-0.1, 0, -0.5], r: [0, -60, -8], rf: [1.35, -2.5, 1.1], rh: [1.4, 0.6, -0.2] }),
    4: con(FIN2, { h: [-0.25, 0, -0.45], r: [8, 0, 14], rf: [2.6, -0.9, -0.4], lf: [-0.45, -3, -0.6], rh: [1.8, 0.2, 0.3], lh: [-0.8, 0.9, -1.4] }),
    6: con(FIN2, { h: [-0.3, 0, -0.45], r: [14, 56, 22], rf: [0.35, 1.2, -3.6], lf: [-0.4, -3, -0.4], rh: [1.5, -0.4, 1.2], lh: [-1.1, 1.0, -0.9] }),
    8: con(FIN2, { h: [-0.3, 0, -0.45], r: [13, 82, 20], rf: [-0.9, 1.0, -3.4], lf: [-0.4, -3, -0.3], rh: [1.2, -0.7, 1.5], lh: [-1.4, 0.9, -0.3] }),
    11: con(FIN3, { h: [-0.2, 0, -0.45], r: [2, 80, 10], rf: [-0.5, -1.2, -2.6], lf: [-0.6, -3, 0.2], rh: [0.9, -0.2, 0.2], lh: [-1.6, 0.2, 0.4] }), 16: FIN3, 27: con(G, { r: [-9, -30, 0] }), 33: G },
  // 4 · gancho hacia arriba con la izquierda: se hunde y despega del suelo
  { 0: FIN3, 2: con(FIN3, { h: [-0.05, -0.2, -0.4], r: [-28, 66, -12], lh: [-1.6, -1.7, 0.6], rf: [1.15, -3, -1.3], lf: [-0.95, -3, 1.0] }),
    4: con(FIN3, { h: [0, 0.05, -0.6], r: [-12, 10, -4], lh: [-1.1, -0.6, -2.0], rh: [1.1, 0.6, -0.8] }),
    6: con(FIN3, { h: [0, 0.55, -0.7], r: [12, -40, 8], c: [18, 0], lh: [-0.4, 3.2, -1.7], rh: [1.4, 0.1, 0.4], rf: [0.7, -3.0, 0.5], lf: [-0.6, -2.5, -0.3], s: [0, 0.35] }),
    9: con(FIN3, { h: [0, 0.95, -0.7], r: [17, -56, 11], c: [24, 0], lh: [-0.3, 4, -0.7], rh: [1.6, -0.3, 0.8], rf: [0.7, -3.0, 0.9], lf: [-0.7, -2.1, -0.6], s: [0, 0.42] }),
    12: con(FIN4, { h: [0, 0.6, -0.5], r: [9, -62, 8], c: [12, 0], lh: [-0.3, 3, -1.2], rh: [1.75, 0.2, 0.9], rf: [0.8, -3.0, 1.0], lf: [-0.6, -2.5, -0.7], s: [0, 0.2] }), 16: FIN4, 27: con(G, { r: [-9, -30, 0] }), 33: G },
  // 5 · remate: todo el cuerpo detrás del puño, se clava y vibra
  { 0: FIN4, 2: con(FIN4, { h: [0, 0, 0.1], r: [2, -84, 5], rh: [1.6, 0.8, 1.7], lh: [-0.4, 1.0, -2.0], rf: [0.9, -3, 1.4], s: [-0.25, 0] }),
    4: con(FIN4, { h: [0, 0, -0.7], r: [-14, -20, 0], rh: [1.7, 0.8, -0.6], lh: [-0.9, 0.6, -1.2], lf: [-0.6, -2.7, -1.6], rf: [0.8, -3, 0.7] }),
    6: con(FIN4, { h: [0, 0, -1.3], r: [-24, 62, 4], rh: [-0.1, -0.2, -5], lh: [-1.6, 0.5, 1.0], lf: [-0.65, -3, -2.35], rf: [0.7, -3, 0.15], s: [0.45, -0.2] }),
    8: con(FIN4, { h: [0, 0, -1.55], r: [-28, 76, 6], rh: [-0.4, -0.25, -5], lh: [-1.6, 0.7, 1.4], lf: [-0.65, -3, -2.5], rf: [0.7, -3, 0.1], s: [0.55, -0.2] }),
    12: con(FIN4, { h: [0, 0, -1.4], r: [-24, 68, 5], rh: [-0.2, -0.2, -5], lh: [-1.6, 0.6, 1.2], lf: [-0.65, -3, -2.45], rf: [0.7, -3, 0.1], s: [0.45, -0.2] }),
    18: con(FIN4, { h: [0, 0, -1.4], r: [-25, 69, 5], rh: [-0.2, -0.2, -5], lh: [-1.55, 0.5, 1.2], lf: [-0.65, -3, -2.45], rf: [0.7, -3, 0.1], s: [0.45, -0.2] }),
    30: con(G, { h: [0, 0, -0.5], r: [-12, 8, 0], rh: [0.8, 0.3, -1.3], lh: [-1.0, 0.4, -0.7], lf: [-0.6, -2.9, -1.4], rf: [0.75, -3, 0.6] }), 42: G },
];
const DURA = GOLPES.map((g) => Math.max(...Object.keys(g).map(Number)) + 1);

// ---------- curvas de Blender ----------
await ba.session.reset({ width: 960, height: 540, fps: FPS });
for (const o of Array.from(D.objects)) D.objects.remove(o);
const CAMPOS = ['h', 'r', 'c', 's', 'rh', 'lh', 'rf', 'lf'];
const curvas = GOLPES.map((g, i) => {
  const o = {}, cuadros = Object.keys(g).map(Number).sort((a, b) => a - b);
  for (const c of CAMPOS) {
    const ob = D.objects.new(`g${i + 1}_${c}`, null); C.scene.collection.objects.link(ob); ob.hide_render = true;
    ob.animation_data_create(); const act = D.actions.new(`g${i + 1}_${c}`); ob.animation_data.action = act;
    o[c] = G[c].map((_, e) => {
      const fc = act.fcurve_ensure_for_datablock(ob, 'location', { index: e }); fc.keyframe_points.add(cuadros.length);
      const co = []; cuadros.forEach((f) => co.push(f, g[f][c][e])); fc.keyframe_points.foreach_set('co', co);
      for (let k = 0; k < cuadros.length; k++) { const p = fc.keyframe_points[k]; p.interpolation = 'BEZIER'; p.handle_left_type = 'AUTO_CLAMPED'; p.handle_right_type = 'AUTO_CLAMPED'; }
      fc.update(); return fc;
    });
  }
  return o;
});
const pose = (i, f) => { const P = {}; for (const c of CAMPOS) P[c] = curvas[i][c].map((fc) => fc.evaluate(f)); return resuelve(P); };
const clips = GOLPES.map((_, i) => Array.from({ length: DURA[i] }, (_, f) => pose(i, f)));
const nuevo = [], total = PASO * 4 + DURA[4];
for (let f = 0; f < total; f++) { const i = Math.min(4, Math.floor(f / PASO)); nuevo.push(clips[i][f - i * PASO]); }

// el combo de ahora, grabado de Studio
const antes = fs.read(`${DIR}/antes.txt`).trim().split(/\r?\n/).map((l) => { const n = l.split(' ')[1].split(',').map(Number), m = {}; ORDEN.forEach((k, i) => { const x = n.slice(i * 7, i * 7 + 7); m[k] = cf(x.slice(0, 3), x.slice(3)); }); return m; });

// ---------- muñecos ----------
const mat = (n, c) => { const m = D.materials.new(n); m.diffuse_color = [...c, 1]; m.use_nodes = true; const b = m.node_tree.nodes.get('Principled BSDF'); b.inputs.get('Base Color').default_value = [...c, 1]; b.inputs.get('Roughness').default_value = 0.7; return m; };
const PIEL = mat('piel', [0.85, 0.58, 0.4]), ROPA = mat('ropa', [0.75, 0.1, 0.08]), PANT = mat('pantalon', [0.08, 0.1, 0.16]), PELO = mat('pelo', [0.02, 0.02, 0.025]), PISO = mat('piso', [0.3, 0.36, 0.34]);
const caja = (n, t, m, p = [0, 0, 0]) => { const [a, b, c] = [t[0] / 2, t[2] / 2, t[1] / 2], v = []; for (const x of [-a, a]) for (const y of [-b, b]) for (const z of [-c, c]) v.push([x + p[0], y - p[2], z + p[1]]); const me = D.meshes.new(n); me.from_pydata(v, [], [[0, 1, 3, 2], [4, 6, 7, 5], [0, 4, 5, 1], [2, 3, 7, 6], [0, 2, 6, 4], [1, 5, 7, 3]]); me.materials.append(m); const o = D.objects.new(n, me); C.scene.collection.objects.link(o); return o; };
function muneco(n, [x, yy], cuadros) {
  const o = { torso: caja(n + 'torso', [2, 2, 1], ROPA), cabeza: caja(n + 'cabeza', [1.15, 1.15, 1.15], PIEL), rShoulder: caja(n + 'rs', [0.72, 2, 0.72], PIEL), lShoulder: caja(n + 'ls', [0.72, 2, 0.72], PIEL), rHip: caja(n + 'rh', [0.85, 2, 0.85], PANT), lHip: caja(n + 'lh', [0.85, 2, 0.85], PANT) };
  const pelo = caja(n + 'pelo', [1.3, 0.5, 1.3], PELO, [0, 0.5, 0.08]), ojos = caja(n + 'ojos', [0.7, 0.14, 0.06], PELO, [0, 0.08, -0.58]); pelo.parent = o.cabeza; ojos.parent = o.cabeza;
  for (const k in o) {
    o[k].rotation_mode = 'QUATERNION'; o[k].animation_data_create(); const a = D.actions.new(n + k); o[k].animation_data.action = a;
    const datos = Array.from({ length: 7 }, () => []); let ant;
    cuadros.forEach((m, f) => { const p = partes(m)[k]; let q = [p.q[0], p.q[1], -p.q[3], p.q[2]]; if (ant && q[0] * ant[0] + q[1] * ant[1] + q[2] * ant[2] + q[3] * ant[3] < 0) q = q.map((v) => -v); ant = q; [p.p[0] + x, -p.p[2] + yy, p.p[1], ...q].forEach((v, i) => datos[i].push(f, v)); });
    datos.forEach((co, i) => { const fc = a.fcurve_ensure_for_datablock(o[k], i < 3 ? 'location' : 'rotation_quaternion', { index: i < 3 ? i : i - 3 }); fc.keyframe_points.add(co.length / 2); fc.keyframe_points.foreach_set('co', co); fc.update(); });
  }
}
muneco('antes_', [2.2, -3.2], antes.slice(0, total)); muneco('nuevo_', [-2.2, 3.2], nuevo);
const suelo = caja('suelo', [60, 0.1, 60], PISO, [0, -3.05, 0]);
const sol = D.lights.new('sol', 'SUN'); sol.energy = 3.5; sol.angle = 0.05; const os = D.objects.new('sol', sol); os.rotation_euler = [0.7, 0.35, 0.4]; C.scene.collection.objects.link(os);
const w = D.worlds.new('cielo'); C.scene.world = w; w.use_nodes = true; const bg = w.node_tree.nodes.get('Background'); if (bg) { bg.inputs.get('Color').default_value = [0.55, 0.68, 0.8, 1]; bg.inputs.get('Strength').default_value = 0.8; }
const cam = D.cameras.new('cam'); cam.type = 'ORTHO'; cam.ortho_scale = 14; const oc = D.objects.new('cam', cam); C.scene.collection.objects.link(oc); C.scene.camera = oc;
const pos = Vector([16, 11, 5]), meta = Vector([-0.2, 0.7, -0.1]); oc.location = pos; oc.rotation_mode = 'QUATERNION'; oc.rotation_quaternion = meta.sub(pos).to_track_quat('-Z', 'Y');
C.scene.frame_start = 0; C.scene.frame_end = total - 1;

// ---------- datos para Roblox: cadera con posición, el resto giros y empuje de hombros ----------
const datos = clips.map((c) => c.map((m) => ORDEN.map((k) => { let q = m[k].q; if (q[0] < 0) q = q.map((v) => -v); return [...(m[k].e === undefined ? m[k].p : [m[k].e, 0, 0]).map((v) => Math.round(v * 100)), ...q.slice(1).map((v) => Math.round(v * 1000))]; })));
fs.write(`${DIR}/combo.json`, JSON.stringify(datos));
// medidas: lo que se mueve cada puño/pie de apoyo y si algo atraviesa el suelo
const bajo = (cs) => Math.min(...cs.map((m) => { const p = partes(m); return Math.min(...['rHip', 'lHip'].map((k) => p[k].p[1] + qr(p[k].q, [0, -1, 0])[1])); }));
const alcance = clips.map((c, i) => { const p = partes(c[6]), k = ['rShoulder', 'lShoulder', 'rHip', 'lShoulder', 'rShoulder'][i]; return add(p[k].p, qr(p[k].q, [0, -1, 0])).map((v) => +v.toFixed(2)); });
await ba.session.save({ path: `${DIR}/combo.blend` });
return { total, DURA, pieMasBajo: { antes: +bajo(antes).toFixed(2), nuevo: +bajo(nuevo).toFixed(2) }, alcance };
