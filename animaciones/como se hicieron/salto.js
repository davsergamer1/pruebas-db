// Vuelo sobre el rig R6 del usuario (copia). Ejes de Roblox en las poses: x derecha, y arriba, -z al frente, centro del cuerpo en 0.
// En el .blend: x derecha, +Y al frente, z arriba, centro del cuerpo en z = 3.
const DIR = params.dir, SALIDA = params.salida;
const A = D.objects.get('Armature'), B = A.pose.bones;
const mundo = (p) => Vector([p[0], -p[2], p[1] + 3]);
const G = Math.PI / 180;
const eu = (r) => Quaternion([0, 1, 0], r[1] * G).matmul(Quaternion([1, 0, 0], r[0] * G)).matmul(Quaternion([0, 0, 1], r[2] * G)); // inclinar, girar, ladear

// ---------- controles ----------
A.animation_data_clear(); for (const o of D.objects) if (o.name === '__Rig') o.animation_data_clear();
for (const b of B) { b.rotation_mode = 'QUATERNION'; b.location = [0, 0, 0]; b.rotation_quaternion = [1, 0, 0, 0]; }
for (const c of B.get('Head').constraints) c.mute = true; // la cabeza pasa a tener control propio
const manos = {};
for (const [n, h, x] of [['Mano derecha', 'RightUpperArm', 1.5], ['Mano izquierda', 'LeftUpperArm', -1.5]]) {
  const e = D.objects.new(n, null); e.empty_display_type = 'SPHERE'; e.empty_display_size = 0.28; e.show_in_front = true; C.scene.collection.objects.link(e); e.location = [x, 0, 1.9]; manos[n] = e;
  const c = B.get(h).constraints.new('DAMPED_TRACK'); c.target = e; c.track_axis = 'TRACK_Y'; c.name = 'Seguir la mano';
}
for (const l of ['Left', 'Right']) { // pierna rígida: sigue al pie sin salirse de la cadera
  for (const c of B.get(l + 'LowerLeg').constraints) c.mute = true;
  const c = B.get(l + 'UpperLeg').constraints.new('DAMPED_TRACK'); c.target = A; c.subtarget = l + 'Leg-IKTarget'; c.track_axis = 'TRACK_Y'; c.name = 'Seguir el pie';
}

// ---------- poses ----------
// h cadera · r tronco [inclinar (- adelante), girar, ladear] · c mirada [inclinar, girar] · rh lh manos · rf lf pies
const con = (a, b) => ({ ...a, ...b });
const Q = { h: [0, 0, 0], r: [-5, 9, 0], c: [2, 3], rh: [2.05, -1.05, -0.35], lh: [-2.0, -1.0, -0.6], rf: [0.7, -2.55, -1.15], lf: [-0.6, -2.95, 0.6] };
const paso3 = (n) => { const o = []; for (let i = 0; i < n; i += 2) o.push(i); o.push(n); return o; };
const parado = {
  0: { h: [0, -0.3, 0], r: [-22, 0, 0], c: [14, 0], rh: [1.75, -0.7, 0.95], lh: [-1.75, -0.75, 0.85], rf: [0.6, -2.9, -0.75], lf: [-0.6, -2.9, 0.8] },
  4: { h: [0, 0.12, 0], r: [6, 0, 0], c: [10, 0], rh: [1.75, 1.15, -0.95], lh: [-1.8, 0.8, -1.1], rf: [0.55, -3.1, 0.35], lf: [-0.55, -3.1, 0.55] },
  9: { h: [0, 0.05, 0], r: [-3, 4, 0], c: [6, 0], rh: [2.05, 1.4, -0.6], lh: [-2.15, 1.0, -0.8], rf: [0.6, -2.5, -1.1], lf: [-0.6, -2.95, 0.7] },
  15: { h: [0, 0, 0], r: [-9, 6, 0], c: [0, 0], rh: [2.45, 0.6, -0.4], lh: [-2.45, 0.45, -0.6], rf: [0.65, -2.35, -1.25], lf: [-0.6, -2.6, 1.1] },
  22: { h: [0, 0, 0], r: [-11, 3, 0], c: [-8, 0], rh: [2.55, 1.0, -0.1], lh: [-2.5, 1.15, -0.25], rf: [0.65, -2.7, -0.85], lf: [-0.65, -2.75, 0.9] },
  30: { h: [0, 0, 0], r: [-5, 0, 0], c: [-12, 0], rh: [2.4, 1.25, -0.3], lh: [-2.45, 1.35, -0.2], rf: [0.65, -2.95, -0.5], lf: [-0.65, -2.95, 0.5] },
};
const corriendo = {
  0: { h: [0, -0.2, 0], r: [-16, -10, 0], c: [8, 0], rh: [1.65, -0.9, 1.0], lh: [-1.5, -0.5, -1.3], rf: [0.6, -2.6, -1.2], lf: [-0.55, -2.9, 1.1] },
  4: { h: [0, 0.1, 0], r: [-5, -7, 0], c: [6, 0], rh: [1.95, -0.2, 1.5], lh: [-1.55, 0.9, -1.55], rf: [0.6, -1.95, -1.75], lf: [-0.55, -2.8, 1.3] },
  9: { h: [0, 0.05, 0], r: [-10, -5, 0], c: [6, 0], rh: [2.3, 0.15, 1.3], lh: [-1.85, 0.9, -1.35], rf: [0.6, -1.85, -1.8], lf: [-0.6, -2.5, 1.65] },
  15: { h: [0, 0, 0], r: [-14, 0, 0], c: [2, 0], rh: [2.45, 0.45, 0.6], lh: [-2.25, 0.7, -0.85], rf: [0.6, -2.05, -1.65], lf: [-0.6, -2.25, 1.55] },
  22: { h: [0, 0, 0], r: [-13, 4, 0], c: [-4, 0], rh: [2.5, 0.7, -0.1], lh: [-2.5, 0.8, 0.1], rf: [0.6, -2.5, -1.3], lf: [-0.6, -2.5, 1.3] },
  30: { h: [0, 0, 0], r: [-12, 6, 0], c: [-2, 0], rh: [2.25, 0.2, -0.6], lh: [-2.35, 0.5, 0.45], rf: [0.6, -2.8, -1.0], lf: [-0.6, -2.7, 1.1] },
};
const K0 = { h: [0, 0, 0], r: [-14, 0, 0], c: [-6, 0], rh: [2.5, 1.2, 0.2], lh: [-2.5, 1.3, 0.1], rf: [0.7, -2.7, -0.75], lf: [-0.7, -2.6, 0.95] };
const caer = {
  0: K0,
  12: con(K0, { r: [-12, 3, 3], rh: [2.5, 1.5, -0.2], lh: [-2.5, 0.95, 0.4], rf: [0.75, -2.8, -0.35], lf: [-0.7, -2.7, 0.6] }),
  24: con(K0, { r: [-15, 0, 0], rh: [2.55, 1.05, -0.4], lh: [-2.55, 1.1, -0.3], rf: [0.7, -2.65, -0.9], lf: [-0.75, -2.75, 0.5] }),
  36: con(K0, { r: [-13, -3, -3], rh: [2.5, 0.9, 0.35], lh: [-2.5, 1.55, -0.25], rf: [0.7, -2.6, -1.0], lf: [-0.7, -2.55, 1.05] }),
  48: K0,
};
const aterrizar = {
  0: { h: [0, 0, 0], r: [-6, 0, 0], c: [-8, 0], rh: [2.35, 0.9, -0.3], lh: [-2.4, 1.0, -0.2], rf: [0.65, -3, -0.5], lf: [-0.65, -3, 0.5] },
  4: { h: [0, -0.52, 0], r: [-29, 4, 0], c: [14, 0], rh: [2.35, -0.6, -0.6], lh: [-2.35, -0.5, -0.4], rf: [0.8, -3, -1.45], lf: [-0.8, -3, 1.35] },
  7: { h: [0, -0.6, 0], r: [-34, 5, 0], c: [22, 0], rh: [1.95, -1.4, 0.2], lh: [-1.95, -1.4, 0.4], rf: [0.8, -3, -1.55], lf: [-0.8, -3, 1.45] },
  13: { h: [0, -0.25, 0], r: [-15, 3, 0], c: [12, 0], rh: [1.8, -1.2, 0.5], lh: [-1.8, -1.2, 0.55], rf: [0.7, -3, -0.95], lf: [-0.7, -3, 0.9] },
  20: { h: [0, 0, 0], r: [3, 0, 0], c: [-3, 0], rh: [1.75, -1.0, -0.2], lh: [-1.72, -1.0, -0.12], rf: [0.55, -3, -0.35], lf: [-0.55, -3, 0.3] },
  32: { h: [0, 0, 0], r: [0, 0, 0], c: [0, 0], rh: [1.5, -1, 0], lh: [-1.5, -1, 0], rf: [0.5, -3, 0], lf: [-0.5, -3, 0] },
};
const PARTES = [['parado', parado, 0], ['corriendo', corriendo, 40], ['caer', caer, 80], ['aterrizar', aterrizar, 136]];
const pie = (n) => { const b = A.data.bones.get(n), i = b.matrix_local.to_3x3().inverted(), h = b.head_local; const mi = A.matrix_world.inverted(); return (p) => i.matmul(mi.matmul(mundo(p)).sub(h)); };
const pr = pie('RightLeg-IKTarget'), pl = pie('LeftLeg-IKTarget');
for (const [nom, k, f0] of PARTES) {
  C.scene.timeline_markers.new(nom, { frame: f0 });
  for (const f of Object.keys(k).map(Number).sort((a, b) => a - b)) {
    const P = k[f], fr = f0 + f, t = eu(P.r);
    B.get('Torso').location = P.h; B.get('Torso').rotation_quaternion = t;
    B.get('Head').rotation_quaternion = eu([P.c[0], P.r[1] * 0.2 + P.c[1], 0]);
    B.get('RightLeg-IKTarget').location = pr(P.rf); B.get('LeftLeg-IKTarget').location = pl(P.lf);
    manos['Mano derecha'].location = mundo(P.rh); manos['Mano izquierda'].location = mundo(P.lh);
    for (const n of ['Torso', 'Head']) B.get(n).keyframe_insert('rotation_quaternion', { frame: fr });
    for (const n of ['Torso', 'RightLeg-IKTarget', 'LeftLeg-IKTarget']) B.get(n).keyframe_insert('location', { frame: fr });
    for (const n in manos) manos[n].keyframe_insert('location', { frame: fr });
  }
}
C.scene.render.fps = 60; C.scene.frame_start = 0; C.scene.frame_end = 168;

// ---------- lectura de cada cuadro para el juego ----------
const PZ = ['Torso', 'Head', 'Right Arm', 'Left Arm', 'Right Leg', 'Left Leg'], PIV = { 'Head': [0, 0, 4], 'Right Arm': [1.35, 0, 3.5], 'Left Arm': [-1.35, 0, 3.5], 'Right Leg': [0.5, 0, 2], 'Left Leg': [-0.5, 0, 2] };
const lee = () => { const dg = C.evaluated_depsgraph_get(), o = {}; for (const n of PZ) o[n] = D.objects.get(n).evaluated_get(dg).matrix_world.copy(); return o; };
// reposo: sin animación ni seguimientos
const guard = []; const act = A.animation_data.action; A.animation_data.action = null;
for (const n of ['RightUpperArm', 'LeftUpperArm', 'RightUpperLeg', 'LeftUpperLeg']) for (const c of B.get(n).constraints) if (!c.mute) { guard.push(c); c.mute = true; }
for (const b of B) { b.location = [0, 0, 0]; b.rotation_quaternion = [1, 0, 0, 0]; }
C.view_layer.update(); const R0 = lee();
for (const c of guard) c.mute = false; A.animation_data.action = act; if (act.slots.length) A.animation_data.action_slot = act.slots[0];
const rq = (q) => { let v = [q.w, q.x, q.z, -q.y]; if (v[0] < 0) v = v.map((x) => -x); return v; }; // giro de Blender -> Roblox
const giroBrazo = (s) => Quaternion([0, 1, 0], s * Math.atan2(0.15, 1.5)); // el juego guarda el brazo medido desde (0.15, -1.5)
const FILAS = { parado: paso3(30), corriendo: paso3(30), caer: [0, 6, 12, 18, 24, 30, 36, 42, 48], aterrizar: paso3(32) };
const datos = {}, sep = {};
for (const [nom, , f0] of PARTES) {
  datos[nom] = FILAS[nom].map((f) => {
    C.scene.frame_set(f0 + f); const m = lee(), T = m.Torso.matmul(R0.Torso.inverted()), c = Vector([0, 0, 3]), p = T.matmul(c).sub(c), fila = [f, p.x * 100, p.z * 100, -p.y * 100, ...rq(T.to_quaternion()).slice(1).map((x) => x * 100)];
    for (const n of PZ.slice(1)) {
      const J = T.inverted().matmul(m[n].matmul(R0[n].inverted())); const k = Vector(PIV[n]); sep[n] = Math.max(sep[n] || 0, J.matmul(k).sub(k).length);
      let q = J.to_quaternion(); if (n === 'Right Arm') q = q.matmul(giroBrazo(1)); if (n === 'Left Arm') q = q.matmul(giroBrazo(-1));
      if (n.endsWith('Arm')) fila.push(0); fila.push(...rq(q).slice(1).map((x) => x * 100));
    }
    return fila.map((x) => Math.round(x) || 0);
  });
}
// comprobación de ejes: a dónde apunta la mano derecha en Roblox en el cuadro de encogerse y en vuelo
let s = 0, n = 0; for (const k in datos) for (const f of datos[k]) for (const x of f) { n++; s = (s * 31 + x + 1000) % 1000003; }
fs.write(`${DIR}/salto.txt`, Object.keys(datos).map((k) => `#${k}\n` + datos[k].map((f) => `{${f.join(',')}},`).join('\n')).join('\n') + `\n# suma ${s} n ${n}`);
C.scene.frame_set(0);
// vista cómoda
const cam = D.cameras.new('Camara salto'); cam.type = 'ORTHO'; cam.ortho_scale = 9; const oc = D.objects.new('Camara salto', cam); C.scene.collection.objects.link(oc); C.scene.camera = oc;
const pos = Vector([13, 9, 7]); oc.location = pos; oc.rotation_mode = 'QUATERNION'; oc.rotation_quaternion = Vector([0, 0, 3]).sub(pos).to_track_quat('-Z', 'Y');
await ba.session.save({ path: SALIDA });
const chapa = Object.fromEntries(Object.entries(sep).map(([k, v]) => [k, +v.toFixed(3)]));
return { chapa, s, n };
