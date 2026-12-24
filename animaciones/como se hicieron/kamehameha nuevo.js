const DIR = 'C:/Users/davse/AppData/Local/Temp/claude/s/451412719352/scratchpad/baku', SALIDA = 'C:/Users/davse/AppData/Local/Temp/claude/s/451412719352/scratchpad/baku/rig/kame_nuevo3.blend';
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

const TAU = Math.PI * 2, mod = (x, n) => ((x % n) + n) % n;
const V = (x, y, z) => Vector([x, y, z]);
const giraV = (t, v) => t.matmul(v);
const pie = (n) => { const b = A.data.bones.get(n), i = b.matrix_local.to_3x3().inverted(), h = b.head_local; const mi = A.matrix_world.inverted(); return (p) => i.matmul(mi.matmul(mundo(p)).sub(h)); };
const pr = pie('RightLeg-IKTarget'), pl = pie('LeftLeg-IKTarget');
const corre = (n, o) => A.data.bones.get(n).matrix_local.to_3x3().inverted().matmul(A.matrix_world.to_3x3().inverted().matmul(Vector([o[0], -o[2], o[1]])));
function poner(P, fr) {
  const t = eu(P.r), H = V(P.h[0], P.h[1], P.h[2]), ti = t.inverted(), xyz = (v) => [v.x, v.y, v.z];
  B.get('Torso').location = P.h; B.get('Torso').rotation_quaternion = t; B.get('Head').rotation_quaternion = eu([P.c[0], P.r[1] * 0.2 + P.c[1], 0]);
  for (const [L, lado, q, conv] of [['Right', 1, P.pr, pr], ['Left', -1, P.pl, pl]]) {
    const dir = (q.dir ? q.dir : V(0, -Math.cos(q.a), -Math.sin(q.a))).normalized(), cad = H.add(giraV(t, V(0.5 * lado, -1, 0))), sub = giraV(ti, dir.mul(-q.sube));
    const ub = B.get(L + 'UpperLeg'); ub.location = corre(L + 'UpperLeg', xyz(sub)); ub.keyframe_insert('location', { frame: fr });
    const tg = B.get(L + 'Leg-IKTarget'); tg.location = conv(xyz(cad.add(dir.mul(3.2)))); tg.keyframe_insert('location', { frame: fr });
  }
  for (const [n, lado, q] of [['Mano derecha', 1, P.br], ['Mano izquierda', -1, P.bl]]) {
    const a = q.ad * G, f = q.fu * G, d = V(lado * Math.sin(f), -Math.cos(f) * Math.cos(a), -Math.cos(f) * Math.sin(a)); manos[n].location = mundo(xyz(H.add(giraV(t, V(lado * 1.0, 0.5, 0).add(d.mul(2.4)))))); manos[n].keyframe_insert('location', { frame: fr });
  }
  for (const n of ['Torso', 'Head']) B.get(n).keyframe_insert('rotation_quaternion', { frame: fr }); B.get('Torso').keyframe_insert('location', { frame: fr });
}
const bajo = (n) => { const o = D.objects.get(n), dg = C.evaluated_depsgraph_get(), e = o.evaluated_get(dg); let z = 99; for (const p of o.bound_box) z = Math.min(z, e.matrix_world.matmul(Vector([p[0], p[1], p[2]])).z); return z; };
const apoyar = (P, fr) => { for (let v = 0; v < 2; v++) { poner(P, fr); C.scene.frame_set(fr); C.view_layer.update(); const d = -Math.min(bajo("Right Leg"), bajo("Left Leg")); if (d < 0.003) break; P.h[1] += d; } poner(P, fr); return P; }; // ningún pie se hunde
const Z0 = [0, 0, 0], con = (a, b) => ({ ...a, ...b });
const BASE = { h: [0, -0.1, 0], r: [-2, -13, 0], c: [1, 2.6], rh: [1.75, -1.35, 0.1], lh: [-1.75, -1.3, -0.45], rf: [0.72, -3, 0.42], lf: [-0.7, -3, -0.38], or: Z0, ol: Z0, su: [0, 0], ro: [0, 0], ap: [0] };
const suma = (a, b) => [a[0] + b[0], a[1] + b[1], a[2] + b[2]], arr = (v) => [v.x, v.y, v.z];
// todo se guarda medido desde el cuerpo cuando el clip gira en el aire; si no, los pies se quedan fijos en el suelo
const aLocal = (P, p) => arr(eu(P.r).inverted().matmul(V(p[0] - P.h[0], p[1] - P.h[1], p[2] - P.h[2]))), aMundo = (P, p) => suma(arr(eu(P.r).matmul(V(p[0], p[1], p[2]))), P.h);
function prepara(k, local) { const o = {}; for (const f in k) { const P = { ...k[f] }; if (local && !P.loc) for (const q of ['rh', 'lh', 'rf', 'lf']) P[q] = aLocal(P, P[q]); if (!local && P.ml) for (const q of ['rh', 'lh']) P[q] = P[q]; o[f] = P; } return o; }
const CAN = ['h', 'r', 'c', 'rh', 'lh', 'rf', 'lf', 'or', 'ol', 'su', 'ro', 'ap'];
function en(k, f) { // curva suave que nunca se pasa de la pose
  const T = Object.keys(k).map(Number).sort((a, b) => a - b); let i = 0; while (i < T.length - 2 && T[i + 1] <= f) i++;
  const o = {}; for (const c of CAN) o[c] = k[T[i]][c].map((_, q) => {
    const y = (j) => k[T[j]][c][q], d = (j) => (y(j + 1) - y(j)) / (T[j + 1] - T[j]);
    const m = (j) => { if (j === 0 || j === T.length - 1) return 0; const a = d(j - 1), b = d(j); if (a * b <= 0) return 0; const h0 = T[j] - T[j - 1], h1 = T[j + 1] - T[j], w1 = 2 * h1 + h0, w2 = h1 + 2 * h0; return (w1 + w2) / (w1 / a + w2 / b); };
    const h = T[i + 1] - T[i], s = Math.min(1, Math.max(0, (f - T[i]) / h)), s2 = s * s, s3 = s2 * s; return (2 * s3 - 3 * s2 + 1) * y(i) + (s3 - 2 * s2 + s) * h * m(i) + (3 * s2 - 2 * s3) * y(i + 1) + (s3 - s2) * h * m(i + 1); });
  return o; }
function brazos(P, H, fr, manosLocal) { // manos a su sitio y hombro corrido
  for (const [n, u, p, o] of [['Mano derecha', 'RightUpperArm', P.rh, P.or], ['Mano izquierda', 'LeftUpperArm', P.lh, P.ol]]) {
    manos[n].location = mundo(manosLocal ? aMundo({ h: H, r: P.r }, p) : p); manos[n].keyframe_insert('location', { frame: fr });
    const b = B.get(u); b.location = corre(u, o); b.keyframe_insert('location', { frame: fr }); const qm = A.matrix_world.to_3x3().matmul(A.data.bones.get(u).matrix_local.to_3x3()).to_quaternion(), g = P.ro ? P.ro[u[0] === 'R' ? 0 : 1] : 0; b.rotation_quaternion = qm.inverted().matmul(Quaternion([1, 0, 0], g * G)).matmul(qm); b.keyframe_insert('rotation_quaternion', { frame: fr }); } }
const caras = {}; // esquinas de la cara de la mano, siempre las mismas
const manoPunta = (n) => { const o = D.objects.get(n), m = o.evaluated_get(C.evaluated_depsgraph_get()).matrix_world, q = [...o.bound_box].map((p) => Vector([p[0], p[1], p[2]])); if (!caras[n]) { const e = q.map((p, i) => [m.matmul(p).z, i]).sort((a, b) => a[0] - b[0]).slice(0, 4).map((x) => x[1]); caras[n] = e; } return caras[n].reduce((a, i) => a.add(m.matmul(q[i])), V(0, 0, 0)).mul(0.25); };
C.scene.frame_set(0); C.view_layer.update(); manoPunta('Right Arm'); manoPunta('Left Arm'); // en reposo la mano es la cara de abajo
function apilar(P, dy, fr, w) { // derecha arriba e izquierda abajo, las dos en el centro
  const cy = (P.rh[1] + P.lh[1]) / 2 + dy - 0.52, meta = { 'Right Arm': [0, cy + 0.53], 'Left Arm': [0, cy - 0.53] };
  for (let v = 0; v < 6; v++) { C.scene.frame_set(fr); C.view_layer.update();
    for (const [n, e] of [['Right Arm', 'Mano derecha'], ['Left Arm', 'Mano izquierda']]) { const p = manoPunta(n), o = manos[e]; const l = o.location; const k = 1.15; if (v === 0) inicio[e] = [l.x, l.y, l.z]; o.location = [l.x + (meta[n][0] - p.x) * k, l.y, l.z + (meta[n][1] - (p.z - 3)) * k]; o.keyframe_insert('location', { frame: fr }); } }
  // cuadrar: gira cada brazo sobre si mismo hasta que su cara de arriba quede plana
  for (const [n, uu, g0] of [['Right Arm', 'RightUpperArm', P.ro[0]], ['Left Arm', 'LeftUpperArm', P.ro[1]]]) { let gi = 0; const b = B.get(uu), q0 = A.matrix_world.to_3x3().matmul(A.data.bones.get(uu).matrix_local.to_3x3()).to_quaternion();
    const pon = (x) => { b.rotation_quaternion = q0.inverted().matmul(Quaternion([0, 1, 0], x)).matmul(Quaternion([1, 0, 0], g0 * G)).matmul(q0); b.keyframe_insert('rotation_quaternion', { frame: fr }); };
    if (w < 0.999) gi = (n[0] === 'R' ? (fr > 300 ? -5 : -7) : (fr > 300 ? 19 : 26)) * G; // entrando y saliendo: giro fijo, sin saltos
    else for (let v = 0; v < 5; v++) { C.scene.frame_set(fr); C.view_layer.update(); const e = ladeo(n); if (Math.abs(e) < 0.002) break; gi += e; pon(gi); }
    giros[n + fr] = +(gi / G).toFixed(1); pon(gi * w); }
  for (const e in manos) { const l = manos[e].location, i = inicio[e]; manos[e].location = [i[0] + (l.x - i[0]) * w, i[1], i[2] + (l.z - i[2]) * w]; manos[e].keyframe_insert('location', { frame: fr }); }
}
const inicio = {}, giros = {};
function ladeo(n) { // cuanto esta girada la caja sobre su propio largo
  const o = D.objects.get(n), m = o.evaluated_get(C.evaluated_depsgraph_get()).matrix_world, q = [...o.bound_box].map((p) => m.matmul(Vector([p[0], p[1], p[2]]))), prom = (l) => l.reduce((a, i) => a.add(q[i]), V(0, 0, 0)).mul(0.25);
  const cara = caras[n], d = prom(cara).sub(prom([0, 1, 2, 3, 4, 5, 6, 7].filter((i) => !cara.includes(i)))).normalized();
  const p0 = q[cara[0]], l = cara.slice(1).map((i) => q[i].sub(p0)).sort((a, c) => a.length - c.length)[0].normalized(); // un borde de la mano
  const h = d.cross(Vector([0, 0, 1])).normalized(), up = h.cross(d);
  let a = Math.atan2(l.dot(up), l.dot(h)); const M = Math.PI / 2; return a - Math.round(a / M) * M; }
function fija(P0, fr, local, manosLocal) {
  const P = { ...P0, h: [...P0.h] }, t = eu(P.r);
  const pierna = (p, lado, su) => { const w = local ? aMundo(P, p) : p, cad = aMundo(P, [0.5 * lado, -1, 0]), d = V(w[0] - cad[0], w[1] - cad[1], w[2] - cad[2]); return { dir: d, sube: local ? su : Math.max(su, 2 - d.length) }; };
  const Q = { h: P.h, r: P.r, c: P.c, pr: pierna(P.rf, 1, P.su[0]), pl: pierna(P.lf, -1, P.su[1]), br: { ad: 0, fu: 0 }, bl: { ad: 0, fu: 0 } };
  Q.pr.sube = Math.max(0, Q.pr.sube); Q.pl.sube = Math.max(0, Q.pl.sube);
  const dy = P.h[1]; apoyar(Q, fr); brazos(local || manosLocal ? P : { ...P, ro: P.ro, rh: suma(P.rh, [0, Q.h[1] - dy, 0]), lh: suma(P.lh, [0, Q.h[1] - dy, 0]) }, Q.h, fr, local || manosLocal); if (P.ap && P.ap[0] > 0.001) apilar(P, Q.h[1] - dy, fr, P.ap[0]);
}
// ========== KAMEHAMEHA NUEVO, cuadro por cuadro ==========
const JV = { or: [-0.2, 0.12, -0.2], ol: [0.2, -0.42, -0.2], ro: [92, 78], ap: [1] }; // disparo: derecha arriba, izquierda abajo
const JF = { or: [-0.2, 0, -0.2], ol: [0.2, 0, -0.2] }, JC = { or: [-0.05, 0, 0], ol: [0.35, -0.05, -0.62] }; // hombros: manos al frente / manos en la cadera
const C0 = con(BASE, { h: [0.12, -0.62, 0.2], r: [-14, -64, 3], c: [6, 9], rh: [1.52, -0.86, 0.26], lh: [1.62, -0.72, -0.06], rf: [1.5, -3, 0.9], lf: [-1.4, -3, -0.9], ...JC });
const C1 = con(C0, { h: [0.2, -0.88, 0.34], r: [-25, -75, 4], c: [13, 12], rh: [1.58, -1.12, 0.58], lh: [1.7, -1.0, 0.24], rf: [1.65, -3, 1.05], lf: [-1.55, -3, -1.0] });
const F0 = con(BASE, { h: [0, -0.72, -0.5], r: [-17, 0, 0], c: [13, 0], rh: [-0.45, 0.38, -2.3], lh: [0.45, -0.73, -2.3], rf: [1.4, -3, 1.3], lf: [-1.15, -3, -1.6], ...JV });
const entrar = {
  0: BASE,
  7: con(BASE, { h: [0, -0.34, 0.14], r: [-15, -6, 0], c: [9, 2], rh: [1.7, -1.25, 0.75], lh: [-1.7, -1.2, 0.6] }),
  12: con(BASE, { h: [0, -0.12, 0.08], r: [2, -4, 0], c: [2, 1], rh: [2.5, -0.1, 0.35], lh: [-2.5, 0.0, 0.25], rf: [1.05, -2.72, 0.45], lf: [-0.95, -3, -0.4] }),
  17: con(BASE, { h: [0, -0.02, 0.0], r: [7, -2, 0], c: [-2, 0], rh: [2.1, 1.0, -0.9], lh: [-2.1, 1.05, -0.95], rf: [1.3, -2.9, 0.5], lf: [-1.1, -2.8, -0.45], or: [-0.08, 0, -0.08], ol: [0.08, 0, -0.08] }),
  23: con(BASE, { h: [0, -0.56, -0.16], r: [-15, 0, 0], c: [11, 0], rh: [0.1, 0.3, -1.95], lh: [-0.1, 0.3, -1.95], rf: [1.35, -3, 0.5], lf: [-1.25, -3, -0.5], ...JF }),
  29: con(BASE, { h: [0, -0.38, -0.08], r: [-6, 2, 0], c: [4, 0], rh: [0.1, 0.42, -1.75], lh: [-0.1, 0.42, -1.75], rf: [1.35, -3, 0.5], lf: [-1.25, -3, -0.5], ...JF }),
  38: con(BASE, { h: [-0.06, -0.42, -0.1], r: [-8, 9, -1], c: [5, -2], rh: [0.02, 0.32, -1.8], lh: [-0.18, 0.32, -1.8], rf: [1.35, -3, 0.5], lf: [-1.25, -3, -0.5], ...JF }),
  47: con(C0, { h: [0.02, -0.52, 0.02], r: [-11, -26, 1], c: [6, 4], rh: [1.0, -0.35, -1.2], lh: [0.85, -0.25, -1.3], rf: [1.42, -2.94, 0.7], lf: [-1.3, -3, -0.7], or: [-0.12, 0, -0.08], ol: [0.3, -0.04, -0.4] }),
  56: con(C0, { h: [0.17, -0.78, 0.32], r: [-21, -79, 5], c: [11, 13], rh: [1.55, -1.04, 0.55], lh: [1.66, -0.9, 0.2] }),
  64: con(C0, { h: [0.1, -0.54, 0.16], r: [-10, -59, 2], c: [4, 7], rh: [1.48, -0.78, 0.18], lh: [1.58, -0.64, -0.14] }),
  72: C0,
};
const sostener = { // respira hondo, pasa el peso de un pie al otro y aprieta la bola
  0: C0,
  16: con(C0, { h: [0.17, -0.72, 0.26], r: [-19, -69, 4], c: [9, 11], rh: [1.55, -0.97, 0.38], lh: [1.65, -0.83, 0.06] }),
  34: con(C0, { h: [0.05, -0.54, 0.14], r: [-10, -60, 1.5], c: [4, 8], rh: [1.49, -0.78, 0.16], lh: [1.59, -0.64, -0.16] }),
  48: con(C0, { h: [0.09, -0.6, 0.18], r: [-13, -62, 2.5], c: [6, 8.5], rh: [1.51, -0.84, 0.23], lh: [1.61, -0.7, -0.09] }),
  60: C0,
};
const hondo = { // la energía ya casi no se deja sujetar
  0: C1,
  14: con(C1, { h: [0.24, -0.94, 0.4], r: [-29, -79, 5], c: [16, 13] }),
  30: con(C1, { h: [0.14, -0.8, 0.27], r: [-20, -70, 3], c: [10, 10], lh: [1.68, -0.95, 0.17] }),
  44: con(C1, { h: [0.23, -0.92, 0.37], r: [-28, -77, 5], c: [15, 12.5] }),
  60: C1,
};
const PIES1 = { rf: C1.rf, lf: C1.lf };
const disparo = { // impulso atrás, paso, cadera, tronco y al final los brazos: un látigo
  0: C1,
  3: con(C1, { h: [0.26, -0.96, 0.48], r: [-28, -86, 6], c: [15, 14], rh: [1.5, -1.12, 0.82], lh: [1.64, -1.0, 0.45] }),
  5: con(C1, { h: [0.16, -0.86, 0.12], r: [-22, -62, 3], c: [14, 9], rh: [1.5, -1.0, 0.35], lh: [1.5, -0.88, 0.0], lf: [-1.4, -2.72, -1.35] }),
  7: con(F0, { h: [0.05, -0.72, -0.45], r: [-23, -24, 0], c: [17, 3], rh: [0.5, -0.15, -1.6], lh: [0.75, -0.85, -1.6], ro: [60, 50], ap: [0.6], rf: [1.6, -3, 1.05], lf: [-1.2, -2.76, -1.8], or: [-0.12, 0, -0.1], ol: [0.3, -0.25, -0.42] }),
  9: con(F0, { h: [0, -0.8, -0.95], r: [-32, 8, -1], c: [25, 0], rh: [-0.45, 0.22, -2.95], lh: [0.45, -0.89, -2.95], rf: [1.5, -3, 1.1], lf: [-1.15, -3, -1.95], or: [-0.2, 0.12, -0.3], ol: [0.2, -0.42, -0.3] }),
  12: con(F0, { h: [0, -0.82, -0.98], r: [-33, 6, -1], c: [26, 0], rh: [-0.45, 0.22, -2.97], lh: [0.45, -0.89, -2.97], rf: [1.5, -3, 1.1], lf: [-1.15, -3, -1.95], or: [-0.2, 0.12, -0.3], ol: [0.2, -0.42, -0.3] }),
  19: con(F0, { h: [0, -0.56, -0.34], r: [-7, -3, 0], c: [6, 0], rh: [-0.45, 0.65, -2.15], lh: [0.45, -0.46, -2.15], rf: [1.42, -3, 1.3], lf: [-1.15, -3, -1.65] }),
  27: con(F0, { h: [0, -0.78, -0.58], r: [-21, 1, 0], c: [16, 0], rh: [-0.45, 0.31, -2.4], lh: [0.45, -0.8, -2.4] }),
  36: F0,
};
const rayo = { // el rayo lo empuja y vuelve a clavarse
  0: F0,
  13: con(F0, { h: [0.03, -0.64, -0.36], r: [-10, 2.5, 1], c: [8, -1], rh: [-0.45, 0.51, -2.15], lh: [0.45, -0.6, -2.15] }),
  29: con(F0, { h: [-0.02, -0.82, -0.64], r: [-24, -2, -1], c: [18, 1], rh: [-0.45, 0.27, -2.45], lh: [0.45, -0.84, -2.45] }),
  45: con(F0, { h: [0.01, -0.68, -0.44], r: [-14, 1, 0.5], c: [11, 0], rh: [-0.45, 0.43, -2.23], lh: [0.45, -0.68, -2.23] }),
  60: F0,
};
const soltar = { // se acaba el rayo: cae hacia delante, vacía el pecho, respira y se endereza
  0: F0,
  5: con(F0, { h: [0, -0.76, -0.66], r: [-25, 0, 0], c: [12, 0], rh: [0.05, -0.05, -2.35], lh: [-0.05, -0.9, -2.3], or: [-0.12, 0.05, -0.12], ol: [0.12, -0.25, -0.12], ro: [80, 65], ap: [0.55] }),
  13: con(F0, { h: [0, -0.72, -0.56], r: [-31, -3, 0], c: [-6, 0], rh: [1.3, -1.35, -1.6], lh: [-1.25, -1.4, -1.65], or: Z0, ol: Z0, ro: [30, 25], ap: [0] }),
  22: con(F0, { h: [0, -0.56, -0.38], r: [-26, -5, 0], c: [-9, 0], rh: [1.55, -1.7, -0.75], lh: [-1.5, -1.7, -0.95], or: Z0, ol: Z0, ro: [0, 0], ap: [0] }),
  33: con(BASE, { h: [0, -0.26, -0.08], r: [-6, -10, 0], c: [4, 1], rh: [1.8, -1.35, -0.1], lh: [-1.78, -1.3, -0.55], rf: [1.0, -2.9, 0.8], lf: [-0.9, -3, -0.9] }),
  42: con(BASE, { h: [0, -0.05, 0.03], r: [3, -14, 0], c: [6, 3], rh: [1.85, -1.25, 0.12], lh: [-1.85, -1.2, -0.38], rf: [0.76, -3, 0.46], lf: [-0.74, -2.9, -0.5] }),
  54: BASE,
};
const tiembla = (P, f, N, k) => { const s = (c, q) => Math.sin(TAU * c * f / N + q) * k; const m = [s(7, 0) * 0.018, s(9, 1) * 0.022, s(8, 2) * 0.02]; // vueltas enteras: el bucle no salta
  return con(P, { h: suma(P.h, [s(8, 0.5) * 0.01, 0, s(7, 1.3) * 0.014]), r: suma(P.r, [s(9, 0.4) * 0.5, s(7, 2.1) * 0.5, 0]), c: [P.c[0] + s(8, 1) * 0.7, P.c[1] + s(9, 0) * 0.5], rh: suma(P.rh, m), lh: suma(P.lh, m) }); };
const CLIPS = [['entrar', entrar, 72, 0], ['sostener', sostener, 60, 0.35], ['hondo', hondo, 60, 1], ['disparo', disparo, 36, 0], ['rayo', rayo, 60, 1], ['soltar', soltar, 54, 0]];
const PARTES = []; let ini = 0;
for (const [nom, k, N, t] of CLIPS) {
  PARTES.push([nom, ini, N]); C.scene.timeline_markers.new(nom, { frame: ini });
  for (let f = 0; f <= N; f++) { let P = en(k, f); if (t) P = tiembla(P, f, N, t); fija(P, ini + f); }
  ini += N + 4;
}
C.scene.render.fps = 60; C.scene.frame_start = 0; C.scene.frame_end = ini - 4; C.scene.frame_set(0);
const cam = D.cameras.new('Camara kame'); cam.type = 'ORTHO'; cam.ortho_scale = 9; const oc = D.objects.new('Camara kame', cam); C.scene.collection.objects.link(oc); C.scene.camera = oc;
const pos = Vector([13, 9, 7]); oc.location = pos; oc.rotation_mode = 'QUATERNION'; oc.rotation_quaternion = Vector([0, 0, 3]).sub(pos).to_track_quat('-Z', 'Y');
await ba.session.save({ path: SALIDA });
const at = (nom, f) => PARTES.find((p) => p[0] === nom)[1] + f, views = [];
for (const [nom, f] of [['disparo', 9], ['rayo', 0], ['soltar', 5], ['soltar', 9], ['soltar', 13], ['soltar', 22]]) for (const [v, l] of [['frente', [0, 12, 3.4]], ['derecha', [12, 1, 3.4]], ['diagonal', [8, 9, 5]]]) views.push({ label: `  `, frame: at(nom, f), location: l, target: [0, 0.8, 2.6], lens: 60 });
await ba.render.contact_sheet({ path: `${DIR}/kame_nuevo3.png`, preset: 'workbench', tile_width: 260, tile_height: 250, cols: 6, views });
let hund = 9, sepa = {}; const HB = { 'Right Arm': [1.35, 0, 3.5], 'Left Arm': [-1.35, 0, 3.5] };
for (let f = 0; f < ini - 4; f += 2) { C.scene.frame_set(f); hund = Math.min(hund, bajo('Right Leg'), bajo('Left Leg')); }
const med = {}; for (const [nom, f] of [['disparo', 9], ['disparo', 19], ['rayo', 0], ['rayo', 29]]) { C.scene.frame_set(at(nom, f)); C.view_layer.update(); med[nom + f] = ['Right Arm', 'Left Arm'].map((n) => { const p = manoPunta(n); return [+p.x.toFixed(2), +(p.z - 3).toFixed(2), +p.y.toFixed(2)]; }); }
const tor = {}; for (const [nom, f] of [['disparo', 9], ['disparo', 19], ['rayo', 0], ['rayo', 29]]) { C.scene.frame_set(at(nom, f)); C.view_layer.update(); tor[nom + f] = ['Right Arm', 'Left Arm'].map((n) => +(ladeo(n) / G).toFixed(1)); }
return { tor, giros: Object.entries(giros).filter(([k]) => +k.slice(-3) < 322).map(([k, v]) => k[0] + k.slice(-3) + ':' + v).join(' '), med, hund, PARTES, fin: C.scene.frame_end };