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
const flotar = {
  0: Q,
  30: con(Q, { h: [0.03, 0.16, 0], r: [-2, 7, 1.5], c: [4, 2], rh: [2.15, -0.9, -0.25], lh: [-2.1, -0.85, -0.5], rf: [0.72, -2.6, -1.0], lf: [-0.62, -2.98, 0.5] }),
  60: con(Q, { h: [0, 0.05, 0.03], r: [-4, 10, 0], c: [1, 4], rh: [2.2, -0.85, -0.45], lh: [-2.15, -0.8, -0.7], rf: [0.7, -2.5, -1.3], lf: [-0.6, -2.9, 0.75] }),
  90: con(Q, { h: [-0.03, -0.12, 0], r: [-7, 11, -1.5], c: [0, 4], rh: [2.0, -1.1, -0.5], lh: [-1.95, -1.05, -0.75], rf: [0.68, -2.45, -1.35], lf: [-0.58, -2.88, 0.8] }),
  120: Q,
};
const V = { h: [0, 0, 0], r: [-24, 0, 0], c: [32, 0], rh: [2.05, -1.0, 1.25], lh: [-2.05, -1.0, 1.25], rf: [0.55, -2.75, 1.0], lf: [-0.6, -2.55, 1.35] };
const rapido = {
  0: V,
  10: con(V, { h: [0.03, 0.04, 0], r: [-25, 2.5, 3], c: [33, 0], rh: [2.12, -0.92, 1.35], lh: [-2.0, -1.05, 1.15], rf: [0.55, -2.7, 1.15], lf: [-0.6, -2.62, 1.2] }),
  20: con(V, { h: [0, 0.0, 0], r: [-23, 0, 0], c: [31, 0], rh: [2.05, -1.02, 1.3], lh: [-2.08, -0.98, 1.3], rf: [0.56, -2.62, 1.28], lf: [-0.6, -2.72, 1.05] }),
  30: con(V, { h: [-0.03, -0.04, 0], r: [-25, -2.5, -3], c: [33, 0], rh: [2.0, -1.05, 1.15], lh: [-2.12, -0.92, 1.35], rf: [0.55, -2.68, 1.18], lf: [-0.6, -2.66, 1.18] }),
  40: V,
};
const arrancar = {
  0: Q,
  6: { h: [0, -0.35, 0.25], r: [-34, 12, 0], c: [6, 0], rh: [0.55, -0.35, -1.6], lh: [-0.65, -0.1, -1.7], rf: [0.7, -2.1, -1.35], lf: [-0.7, -2.4, -0.9] },   // se encoge y junta los brazos
  9: { h: [0, -0.42, 0.32], r: [-38, 14, 0], c: [8, 0], rh: [0.45, -0.3, -1.6], lh: [-0.55, 0.0, -1.7], rf: [0.7, -2.0, -1.45], lf: [-0.7, -2.35, -1.0] },
  16: { h: [0, 0.35, -0.35], r: [-12, -6, 0], c: [30, 0], rh: [2.6, -0.1, 0.4], lh: [-2.6, 0.1, 0.3], rf: [0.65, -2.9, 0.5], lf: [-0.65, -2.8, 0.7] },             // estalla: pecho primero, brazos abiertos
  23: { h: [0, 0.22, -0.3], r: [-31, -3, 0], c: [36, 0], rh: [2.15, -0.75, 1.65], lh: [-2.15, -0.75, 1.65], rf: [0.6, -2.4, 1.6], lf: [-0.62, -2.25, 1.75] },      // se pasa un poco
  31: { h: [0, -0.05, 0.05], r: [-21, 1, 0], c: [30, 0], rh: [2.0, -1.12, 1.1], lh: [-2.0, -1.12, 1.1], rf: [0.55, -2.8, 0.85], lf: [-0.6, -2.62, 1.2] },
  40: V,
};
const frenar = {
  0: V,
  5: { h: [0, 0, 0.1], r: [4, 0, 0], c: [8, 0], rh: [2.25, -0.6, 0.7], lh: [-2.25, -0.65, 0.75], rf: [0.6, -2.85, 0.55], lf: [-0.6, -2.7, 0.9] },
  11: { h: [0, 0.05, 0.2], r: [20, 4, 0], c: [-12, 0], rh: [2.35, -0.1, -1.15], lh: [-2.45, -0.2, -0.95], rf: [0.7, -2.35, -1.5], lf: [-0.65, -2.75, -0.9] },
  18: { h: [0, 0.08, 0.12], r: [11, 8, 0], c: [-5, 1], rh: [2.4, -0.5, -1.0], lh: [-2.35, -0.45, -1.05], rf: [0.7, -2.4, -1.5], lf: [-0.6, -2.9, -0.4] },
  27: { h: [0, -0.04, -0.03], r: [-9, 10, 0], c: [4, 3], rh: [2.0, -1.15, -0.25], lh: [-1.95, -1.1, -0.45], rf: [0.7, -2.65, -0.85], lf: [-0.6, -2.9, 0.85] },
  38: Q,
};
const PARTES = [['flotar', flotar, 0], ['arrancar', arrancar, 120], ['rapido', rapido, 160], ['frenar', frenar, 204]];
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
C.scene.render.fps = 60; C.scene.frame_start = 0; C.scene.frame_end = 242;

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
const FILAS = { flotar: [0, 10, 20, 30, 40, 50, 60, 70, 80, 90, 100, 110, 120], arrancar: [0, 3, 6, 9, 11, 13, 15, 17, 20, 23, 27, 31, 35, 40], rapido: [0, 5, 10, 15, 20, 25, 30, 35, 40], frenar: [0, 3, 5, 8, 11, 14, 18, 22, 27, 32, 38] };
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
fs.write(`${DIR}/vuelo3.txt`, Object.keys(datos).map((k) => `#${k}\n` + datos[k].map((f) => `{${f.join(',')}},`).join('\n')).join('\n') + `\n# suma ${s} n ${n}`);
C.scene.frame_set(0);
// vista cómoda
const cam = D.cameras.new('Camara vuelo'); cam.type = 'ORTHO'; cam.ortho_scale = 9; const oc = D.objects.new('Camara vuelo', cam); C.scene.collection.objects.link(oc); C.scene.camera = oc;
const pos = Vector([13, 9, 7]); oc.location = pos; oc.rotation_mode = 'QUATERNION'; oc.rotation_quaternion = Vector([0, 0, 3]).sub(pos).to_track_quat('-Z', 'Y');
await ba.session.save({ path: SALIDA });
const chapa = Object.fromEntries(Object.entries(sep).map(([k, v]) => [k, +v.toFixed(3)]));
return { chapa, s, n };
