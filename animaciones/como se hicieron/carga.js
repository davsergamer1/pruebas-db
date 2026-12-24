// Carga de ki sobre el rig R6 del usuario (copia). Ejes de Roblox en las poses: x derecha, y arriba, -z al frente, centro del cuerpo en 0.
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
const paso3 = (n) => { const o = []; for (let i = 0; i < n; i += 2) o.push(i); o.push(n); return o; };
// or / ol = cuánto se corre cada brazo desde el hombro [afuera, arriba, atrás]: codo salido y puño en la cintura
const Z0 = [0, 0, 0];
const REPOSO = { h: [0, 0, 0], r: [0, 0, 0], c: [0, 0], rh: [1.5, -1, 0], lh: [-1.5, -1, 0], rf: [0.5, -3, 0], lf: [-0.5, -3, 0], or: Z0, ol: Z0 };
// base: sentado en el aire, pecho adelante, puños a la cintura, cara al frente
const L0 = { h: [0, -0.45, 0], r: [-20, 0, 0], c: [17, 0], rh: [1.5, -1.45, -0.95], lh: [-1.5, -1.45, -1.0], rf: [1.75, -3, -0.45], lf: [-1.75, -3, 0.1], or: [0.22, 0.12, 0.38], ol: [-0.22, 0.12, 0.38] };
const entrar = { // junta los puños delante del pecho, aprieta y los baja de golpe a la cintura
  0: REPOSO,
  6: con(REPOSO, { h: [0, 0.03, 0], r: [2, 0, 0], c: [2, 0], rh: [0.75, -0.15, -1.55], lh: [-0.75, -0.1, -1.6], rf: [0.7, -3, -0.12], lf: [-0.7, -3, 0.05] }),
  12: con(REPOSO, { h: [0, 0, 0], r: [-3, 0, 0], c: [-6, 0], rh: [0.22, 0.15, -1.6], lh: [-0.22, 0.2, -1.65], rf: [0.95, -3, -0.2], lf: [-0.95, -3, 0.05] }),
  17: con(REPOSO, { h: [0, 0.02, 0], r: [3, 0, 0], c: [-10, 0], rh: [0.18, 0.4, -1.5], lh: [-0.18, 0.45, -1.55], rf: [1.05, -3, -0.22], lf: [-1.05, -3, 0.05] }),
  21: con(L0, { h: [0, -0.5, 0], r: [-29, 0, 0], c: [14, 0], rh: [1.75, -1.6, -0.45], lh: [-1.75, -1.6, -0.5], rf: [1.85, -3, -0.5], lf: [-1.85, -3, 0.1], or: [0.28, 0.02, 0.5], ol: [-0.28, 0.02, 0.5] }),
  26: con(L0, { r: [-15, 0, 0], c: [20, 0], rh: [1.55, -1.35, -0.9], lh: [-1.55, -1.35, -0.95] }),
  32: con(L0, { r: [-22, 0, 0] }),
  38: L0,
};
const sostener = { // la fuerza sube desde las piernas: hunde, llena el pecho y aprieta los codos
  0: L0,
  10: con(L0, { h: [0, -0.5, 0], r: [-25, 1, 0.5], c: [19, -1], rf: [1.8, -3, -0.47], lf: [-1.8, -3, 0.1], or: [0.25, 0.05, 0.46], ol: [-0.24, 0.07, 0.42] }),
  22: con(L0, { h: [0, -0.4, 0], r: [-14, -1, -0.5], c: [17, 1], rf: [1.7, -3, -0.44], lf: [-1.7, -3, 0.1], or: [0.24, 0.2, 0.34], ol: [-0.22, 0.17, 0.36], rh: [1.55, -1.3, -0.95], lh: [-1.52, -1.35, -1.0] }),
  32: con(L0, { h: [0, -0.48, 0], r: [-23, -1.5, 0], c: [19, 1.5], rf: [1.78, -3, -0.46], lf: [-1.78, -3, 0.1], or: [0.22, 0.08, 0.42], ol: [-0.26, 0.05, 0.47] }),
  42: con(L0, { h: [0, -0.42, 0], r: [-17, 0, 0.5], c: [17, 0], or: [0.22, 0.16, 0.36], ol: [-0.24, 0.18, 0.35] }),
  52: L0,
};
const lleno = { // al máximo: se hunde, y el grito le levanta el pecho y la cara sin soltar los puños de la cintura
  0: L0,
  7: con(L0, { h: [0, -0.6, 0], r: [-36, 0, 0], c: [6, 0], rf: [1.9, -3, -0.5], lf: [-1.9, -3, 0.1], rh: [1.35, -1.6, -1.15], lh: [-1.35, -1.6, -1.2] }),
  10: con(L0, { h: [0, -0.62, 0], r: [-38, 0, 0], c: [4, 0], rf: [1.92, -3, -0.5], lf: [-1.92, -3, 0.1], rh: [1.3, -1.65, -1.15], lh: [-1.3, -1.65, -1.2] }),
  15: con(L0, { h: [0, -0.32, 0], r: [9, 0, 0], c: [27, 0], rh: [1.85, -1.0, -0.55], lh: [-1.85, -1.0, -0.6], or: [0.3, 0.12, 0.42], ol: [-0.3, 0.12, 0.42] }),
  21: con(L0, { h: [0, -0.42, 0], r: [-2, 0, 0], c: [22, 0], rh: [1.7, -1.25, -0.7], lh: [-1.7, -1.25, -0.75] }),
  30: con(L0, { h: [0, -0.38, 0], r: [2, 0, 0], c: [25, 0], rh: [1.75, -1.15, -0.65], lh: [-1.75, -1.15, -0.7] }),
  40: con(L0, { h: [0, -0.4, 0], r: [0, 0, 0], c: [24, 0], rh: [1.72, -1.2, -0.68], lh: [-1.72, -1.2, -0.72] }),
};
const soltar = { // suelta el aire y se endereza
  0: L0,
  7: con(L0, { h: [0, -0.3, 0], r: [-8, 0, 0], c: [10, 0], rf: [1.45, -3, -0.35], lf: [-1.45, -3, 0.08], or: [0.15, 0.12, 0.25], ol: [-0.15, 0.12, 0.25] }),
  16: con(REPOSO, { h: [0, -0.08, 0], r: [-11, 0, 0], c: [-7, 0], rh: [1.6, -1.1, -0.45], lh: [-1.6, -1.1, -0.5], rf: [0.95, -3, -0.2], lf: [-0.95, -3, 0.05] }),
  25: con(REPOSO, { r: [2, 0, 0], c: [2, 0], rh: [1.55, -1, 0.05], lh: [-1.55, -1, 0.03], rf: [0.62, -3, -0.06], lf: [-0.62, -3, 0.02] }),
  34: REPOSO,
};
const PARTES = [['entrar', entrar, 0], ['sostener', sostener, 40], ['lleno', lleno, 100], ['soltar', soltar, 144]];
const pie = (n) => { const b = A.data.bones.get(n), i = b.matrix_local.to_3x3().inverted(), h = b.head_local; const mi = A.matrix_world.inverted(); return (p) => i.matmul(mi.matmul(mundo(p)).sub(h)); };
const pr = pie('RightLeg-IKTarget'), pl = pie('LeftLeg-IKTarget');
const corre = (n, o) => A.data.bones.get(n).matrix_local.to_3x3().inverted().matmul(A.matrix_world.to_3x3().inverted().matmul(Vector([o[0], -o[2], o[1]])));
for (const [nom, k, f0] of PARTES) {
  C.scene.timeline_markers.new(nom, { frame: f0 });
  for (const f of Object.keys(k).map(Number).sort((a, b) => a - b)) {
    const P = k[f], fr = f0 + f, t = eu(P.r);
    B.get('Torso').location = P.h; B.get('Torso').rotation_quaternion = t;
    B.get('Head').rotation_quaternion = eu([P.c[0], P.r[1] * 0.2 + P.c[1], 0]);
    B.get('RightLeg-IKTarget').location = pr(P.rf); B.get('LeftLeg-IKTarget').location = pl(P.lf);
    manos['Mano derecha'].location = mundo(P.rh); manos['Mano izquierda'].location = mundo(P.lh);
    for (const [n, o] of [['RightUpperArm', P.or], ['LeftUpperArm', P.ol]]) { B.get(n).location = corre(n, o); B.get(n).keyframe_insert('location', { frame: fr }); }
    for (const n of ['Torso', 'Head']) B.get(n).keyframe_insert('rotation_quaternion', { frame: fr });
    for (const n of ['Torso', 'RightLeg-IKTarget', 'LeftLeg-IKTarget']) B.get(n).keyframe_insert('location', { frame: fr });
    for (const n in manos) manos[n].keyframe_insert('location', { frame: fr });
  }
}
C.scene.render.fps = 60; C.scene.frame_start = 0; C.scene.frame_end = 178;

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
const FILAS = { entrar: paso3(38), sostener: paso3(52).filter((f) => f % 4 === 0), lleno: paso3(40), soltar: paso3(34) };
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
fs.write(`${DIR}/carga2.txt`, Object.keys(datos).map((k) => `#${k}\n` + datos[k].map((f) => `{${f.join(',')}},`).join('\n')).join('\n') + `\n# suma ${s} n ${n}`);
C.scene.frame_set(0);
// vista cómoda
const cam = D.cameras.new('Camara carga'); cam.type = 'ORTHO'; cam.ortho_scale = 9; const oc = D.objects.new('Camara carga', cam); C.scene.collection.objects.link(oc); C.scene.camera = oc;
const pos = Vector([13, 9, 7]); oc.location = pos; oc.rotation_mode = 'QUATERNION'; oc.rotation_quaternion = Vector([0, 0, 3]).sub(pos).to_track_quat('-Z', 'Y');
await ba.session.save({ path: SALIDA });
const chapa = Object.fromEntries(Object.entries(sep).map(([k, v]) => [k, +v.toFixed(3)]));
return { chapa, s, n };
