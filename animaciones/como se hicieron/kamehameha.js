// Carga de ki sobre el rig R6 del usuario (copia). Ejes de Roblox en las poses: x derecha, y arriba, -z al frente, centro del cuerpo en 0.
// En el .blend: x derecha, +Y al frente, z arriba, centro del cuerpo en z = 3.
const DIR = 'C:/Users/davse/AppData/Local/Temp/claude/s/451412719352/scratchpad/baku', SALIDA = 'C:/Users/davse/AppData/Local/Temp/claude/s/451412719352/scratchpad/baku/rig/kame6.blend';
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
// KAMEHAMEHA. C0 = manos en cuenco junto a la cadera derecha, cuerpo girado, cara al frente
const C0 = { h: [0, -0.5, 0.1], r: [-12, -58, 0], c: [5, 8], rh: [1.2, -0.75, 0.2], lh: [1.2, -0.6, -0.05], rf: [1.35, -3, 0.75], lf: [-1.25, -3, -0.7], or: [-0.05, 0, 0], ol: [0.4, -0.1, -0.3] };
const C1 = con(C0, { h: [0, -0.8, 0.2], r: [-20, -68, 0], c: [8, 10], rh: [1.2, -1.0, 0.5], lh: [1.2, -0.88, 0.22], rf: [1.6, -3, 0.95], lf: [-1.55, -3, -0.85] });
const E0 = { h: [0, -0.15, 0], r: [-4, 0, 0], c: [3, 0], rh: [0.1, 0.4, -1.6], lh: [-0.1, 0.4, -1.6], rf: [0.9, -3, 0.3], lf: [-0.9, -3, -0.3], or: [-0.2, 0, -0.12], ol: [0.2, 0, -0.12] };
const F0 = { h: [0, -0.6, -0.25], r: [-15, 0, 0], c: [12, 0], rh: [0.1, 0.0, -2.05], lh: [-0.1, 0.0, -2.05], rf: [1.35, -3, 1.05], lf: [-1.2, -3, -0.95], or: [-0.2, 0, -0.15], ol: [0.2, 0, -0.15] };
const entrar = { // muñecas juntas al frente, y en un solo arco giran cuerpo y manos hasta la cadera
  0: REPOSO,
  8: con(REPOSO, { h: [0, -0.1, 0.05], r: [-5, 0, 0], c: [-2, 0], rh: [1.1, -0.9, -0.7], lh: [-1.1, -0.9, -0.75], rf: [0.7, -3, 0.12], lf: [-0.7, -3, -0.12] }),
  18: con(E0, { h: [0, -0.1, -0.05], r: [-7, 2, 0] }),
  30: con(E0, { h: [0, -0.17, 0], r: [-2, -3, 0], rh: [0.1, 0.3, -1.6], lh: [-0.1, 0.3, -1.6] }),
  42: con(C0, { h: [0, -0.3, 0.02], r: [-7, -26, 0], c: [3, 4], rh: [0.95, -0.25, -1.15], lh: [0.8, -0.15, -1.25], rf: [1.1, -3, 0.5], lf: [-1.05, -3, -0.5], or: [-0.12, 0, -0.06], ol: [0.3, -0.05, -0.22] }),
  54: con(C0, { h: [0, -0.58, 0.14], r: [-15, -64, 0], c: [8, 9], rh: [1.2, -0.85, 0.35], lh: [1.2, -0.7, 0.1] }),
  66: C0,
};
const sostener = { // respira con las piernas y las manos aprietan la bola
  0: C0,
  14: con(C0, { h: [0, -0.56, 0.12], r: [-15, -61, 0.5], c: [7, 9], rh: [1.2, -0.82, 0.27], lh: [1.2, -0.65, 0.05] }),
  30: con(C0, { h: [0, -0.46, 0.08], r: [-9, -55, -0.5], c: [4, 7], rh: [1.2, -0.7, 0.15], lh: [1.18, -0.56, -0.12] }),
  46: con(C0, { h: [0, -0.54, 0.12], r: [-14, -60, 0], c: [6, 8], rh: [1.2, -0.8, 0.25], lh: [1.2, -0.64, 0.02] }),
  60: C0,
};
const hondo = { // carga casi llena: hundido y retorcido como un resorte
  0: C1,
  12: con(C1, { h: [0, -0.85, 0.22], r: [-23, -71, 0.6], c: [10, 11] }),
  28: con(C1, { h: [0, -0.76, 0.18], r: [-17, -65, -0.6], c: [7, 9], lh: [1.18, -0.84, 0.17] }),
  44: con(C1, { h: [0, -0.84, 0.21], r: [-22, -70, 0], c: [9, 11] }),
  60: C1,
};
const disparo = { // coge impulso, la cadera arranca primero y los brazos salen rectos detrás
  0: C1,
  4: con(C1, { h: [0, -0.9, 0.3], r: [-23, -75, 0], c: [10, 12], rh: [1.15, -1.05, 0.65], lh: [1.15, -0.93, 0.35] }),
  7: con(F0, { h: [0, -0.7, -0.05], r: [-20, -30, 0], c: [12, 4], rh: [0.7, -0.35, -1.35], lh: [0.5, -0.3, -1.5], or: [-0.12, 0, -0.08], ol: [0.3, -0.04, -0.25] }),
  10: con(F0, { h: [0, -0.62, -0.5], r: [-26, 7, 0], c: [20, 0], rh: [0.08, -0.15, -2.45], lh: [-0.08, -0.15, -2.45], or: [-0.2, 0, -0.25], ol: [0.2, 0, -0.25] }),
  17: con(F0, { h: [0, -0.56, -0.12], r: [-9, -2, 0], c: [8, 0], rh: [0.1, 0.05, -1.9], lh: [-0.1, 0.05, -1.9] }),
  27: F0,
};
const rayo = { // aguanta la fuerza del rayo: lo empuja hacia atrás y se vuelve a clavar
  0: F0,
  12: con(F0, { h: [0, -0.64, -0.18], r: [-12, 1.5, 0.6], c: [10, -1], rh: [0.1, 0.03, -1.98], lh: [-0.1, 0.03, -1.98] }),
  26: con(F0, { h: [0, -0.68, -0.32], r: [-19, -1.5, -0.6], c: [15, 1], rh: [0.1, -0.06, -2.15], lh: [-0.1, -0.06, -2.15] }),
  38: con(F0, { h: [0, -0.61, -0.21], r: [-13, 0.5, 0], c: [11, 0] }),
  48: F0,
};
const soltar = { // baja los brazos, suelta el aire y se endereza
  0: F0,
  8: con(F0, { h: [0, -0.5, -0.18], r: [-18, 0, 0], c: [6, 0], rh: [0.5, -0.4, -1.85], lh: [-0.45, -0.45, -1.85], or: [-0.1, 0, -0.08], ol: [0.1, 0, -0.08] }),
  20: con(REPOSO, { h: [0, -0.24, -0.05], r: [-13, 0, 0], c: [-5, 0], rh: [1.45, -1.1, -0.65], lh: [-1.4, -1.1, -0.75], rf: [0.95, -3, 0.5], lf: [-0.9, -3, -0.45] }),
  31: con(REPOSO, { h: [0, -0.02, 0], r: [2, 0, 0], c: [2, 0], rh: [1.55, -1, 0.05], lh: [-1.55, -1, 0.02], rf: [0.62, -3, 0.12], lf: [-0.6, -3, -0.1] }),
  40: REPOSO,
};
const PARTES = [['entrar', entrar, 0], ['sostener', sostener, 70], ['hondo', hondo, 134], ['disparo', disparo, 198], ['rayo', rayo, 228], ['soltar', soltar, 280]];const pie = (n) => { const b = A.data.bones.get(n), i = b.matrix_local.to_3x3().inverted(), h = b.head_local; const mi = A.matrix_world.inverted(); return (p) => i.matmul(mi.matmul(mundo(p)).sub(h)); };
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
    for (const [n, o, lado, mano] of [['RightUpperArm', P.or, 1, P.rh], ['LeftUpperArm', P.ol, -1, P.lh]]) {
      const b = B.get(n); b.location = corre(n, o); b.keyframe_insert('location', { frame: fr });
      const hom = t.matmul(Vector([lado * 1.35 + o[0], o[1] + 0.5, o[2]])), v = t.inverted().matmul(Vector([mano[0] - P.h[0] - hom.x, mano[1] - P.h[1] - hom.y, mano[2] - P.h[2] - hom.z]));
      const qm = A.matrix_world.to_3x3().matmul(A.data.bones.get(n).matrix_local.to_3x3()).to_quaternion();
      b.rotation_quaternion = qm.inverted().matmul(Quaternion([1, 0, 0], 0)).matmul(qm); b.keyframe_insert('rotation_quaternion', { frame: fr });
    }
    for (const n of ['Torso', 'Head']) B.get(n).keyframe_insert('rotation_quaternion', { frame: fr });
    for (const n of ['Torso', 'RightLeg-IKTarget', 'LeftLeg-IKTarget']) B.get(n).keyframe_insert('location', { frame: fr });
    for (const n in manos) manos[n].keyframe_insert('location', { frame: fr });
  }
}
const bajo = () => { let z = 99; for (const n of ['Right Leg', 'Left Leg']) { const o = D.objects.get(n); for (const p of o.bound_box) z = Math.min(z, o.matrix_world.matmul(Vector([p[0], p[1], p[2]])).z); } return z; };
C.scene.frame_set(0); C.view_layer.update(); const suelo0 = bajo(); const alza = {};
for (let v = 0; v < 4; v++) for (const [, k, f0] of PARTES) for (const f of Object.keys(k).map(Number)) {
  const fr = f0 + f, P = k[f]; C.scene.frame_set(fr); C.view_layer.update(); alza[fr] = (alza[fr] || 0) + suelo0 - bajo(); const a = alza[fr];
  B.get('Torso').location = [P.h[0], P.h[1] + a, P.h[2]]; B.get('Torso').keyframe_insert('location', { frame: fr });
  for (const [n, p] of [['Mano derecha', P.rh], ['Mano izquierda', P.lh]]) { manos[n].location = mundo([p[0], p[1] + a, p[2]]); manos[n].keyframe_insert('location', { frame: fr }); }
}
C.scene.render.fps = 60; C.scene.frame_start = 0; C.scene.frame_end = 320;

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
const cada = (n, p) => { const o = []; for (let i = 0; i <= n; i += p) o.push(i); return o; };
const FILAS = { entrar: [...cada(52, 4), 55, 58, 62, 66], sostener: cada(60, 6), hondo: cada(60, 6), disparo: [0, 2, 4, 5, 6, 7, 8, 9, 10, 12, 14, 17, 20, 23, 27], rayo: cada(48, 6), soltar: cada(40, 4) };
const datos = {}, sep = {};
for (const [nom, , f0] of PARTES) {
  datos[nom] = FILAS[nom].map((f) => {
    C.scene.frame_set(f0 + f); const m = lee(), T = m.Torso.matmul(R0.Torso.inverted()), c = Vector([0, 0, 3]), p = T.matmul(c).sub(c), fila = [f, p.x * 100, p.z * 100, -p.y * 100, ...rq(T.to_quaternion()).slice(1).map((x) => x * 100)];
    const hombros = []; for (const n of PZ.slice(1)) {
      const J = T.inverted().matmul(m[n].matmul(R0[n].inverted())); const k = Vector(PIV[n]); sep[n] = Math.max(sep[n] || 0, J.matmul(k).sub(k).length);
      let q = J.to_quaternion(); if (n === 'Right Arm') q = q.matmul(giroBrazo(1)); if (n === 'Left Arm') q = q.matmul(giroBrazo(-1));
      if (n.endsWith('Arm')) { fila.push(0); const e = J.matmul(k).sub(k); hombros.push(e.x * 100, e.z * 100, -e.y * 100); } fila.push(...rq(q).slice(1).map((x) => x * 100));
    }
    fila.push(...hombros); return fila.map((x) => Math.round(x) || 0);
  });
}
// comprobación de ejes: a dónde apunta la mano derecha en Roblox en el cuadro de encogerse y en vuelo
let s = 0, n = 0; for (const k in datos) for (const f of datos[k]) for (const x of f) { n++; s = (s * 31 + x + 1000) % 1000003; }
fs.write(`${DIR}/kame6.txt`, Object.keys(datos).map((k) => `#${k}\n` + datos[k].map((f) => `{${f.join(',')}},`).join('\n')).join('\n') + `\n# suma ${s} n ${n}`);
C.scene.frame_set(0);
// vista cómoda
const cam = D.cameras.new('Camara kame'); cam.type = 'ORTHO'; cam.ortho_scale = 9; const oc = D.objects.new('Camara kame', cam); C.scene.collection.objects.link(oc); C.scene.camera = oc;
const pos = Vector([13, 9, 7]); oc.location = pos; oc.rotation_mode = 'QUATERNION'; oc.rotation_quaternion = Vector([0, 0, 3]).sub(pos).to_track_quat('-Z', 'Y');
await ba.session.save({ path: SALIDA });
const views = [];
for (const f of [18, 66, 134, 205, 208, 228]) { views.push({ label: 'frente ' + f, frame: f, location: [0, 12, 3.4], target: [0, 0, 2.6], lens: 50 }); views.push({ label: 'lado derecho ' + f, frame: f, location: [12, 1.5, 3.4], target: [0, 0, 2.6], lens: 50 }); }
await ba.render.contact_sheet({ path: 'C:/Users/davse/AppData/Local/Temp/claude/s/451412719352/scratchpad/v_kame6.png', preset: 'workbench', tile_width: 400, tile_height: 330, views });
return { alza, s, n };