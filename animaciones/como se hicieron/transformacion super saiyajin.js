const DIR = 'C:/Users/davse/AppData/Local/Temp/claude/s/451412719352/scratchpad/baku', SALIDA = 'C:/Users/davse/AppData/Local/Temp/claude/s/451412719352/scratchpad/baku/rig/ssj.blend';
await ba.session.open({ path: DIR + '/rig/R6IKFIX.blend' });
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
// ========== SUPER SAIYAJIN, como la primera vez frente a Freezer (30 cuadros por segundo) ==========
// la cabeza lleva control propio: su giro es el que se ve, no se suma al del pecho
const PS = { rf: [0.95, -3, 0.3], lf: [-0.95, -3, -0.2] }, PA = { rf: [1.4, -3, 0.35], lf: [-1.4, -3, -0.2] };
const hom = (y, z) => ({ or: [0, y, z], ol: [0, y, z] }); // hombros arriba / adelante
const S = (h, r, c, rh, lh, mas) => con(BASE, { h, r, c, rh, lh, ...PS, ...mas });
// los punos se aprietan abajo y ahi se quedan: la rabia la hacen el pecho, la espalda y la cabeza (nada de braceo)
const M = (x, y, z) => [[x, y, z], [-x, y, z]];
const S2 = (h, r, c, m, mas) => S(h, r, c, m[0], m[1], mas);
const K = {
  0: BASE,
  // se le va el aire y la cabeza cae despacio
  16: S2([0, -0.06, 0.06], [2, -8, 0], [4, -2], M(1.42, -1.5, -0.02)),
  40: S2([0, -0.12, 0.02], [-5, -4, 0], [-14, -1], M(1.24, -1.62, -0.12)),
  66: S2([0, -0.17, 0], [-10, -1, 0], [-28, 0], M(1.18, -1.64, -0.22)),
  // aprieta los punos: suben los hombros
  84: S2([0, -0.2, 0], [-12, 0, 0], [-30, 0], M(1.3, -1.52, -0.26), hom(0.12, 0)),
  105: S2([0, -0.25, -0.02], [-15, 0, 0], [-32, 0], M(1.28, -1.5, -0.32), hom(0.17, 0)),
  // primera sacudida: el pecho se abre y la cabeza sube de golpe
  110: S2([0, -0.12, 0.08], [3, 0, 0], [7, 2], M(1.36, -1.5, 0.12), hom(0.12, 0.03)),
  118: S2([0, -0.15, 0.06], [0, 0, 0], [3, 1], M(1.35, -1.5, 0.04), hom(0.12, 0.02)),
  138: S2([0, -0.34, -0.02], [-17, 0, 0], [-22, 0], M(1.28, -1.48, -0.36), hom(0.16, 0)),
  // abre los pies y mira de frente, por debajo de las cejas
  150: S2([0.06, -0.4, 0], [-15, 0, 1], [-12, 0], M(1.31, -1.48, -0.32), { rf: [1.0, -3, 0.3], lf: [-1.2, -2.78, -0.2], ...hom(0.15, 0) }),
  160: S2([0, -0.5, 0], [-15, 0, 0], [-4, 0], M(1.33, -1.46, -0.3), { ...PA, ...hom(0.15, 0) }),
  184: S2([0, -0.54, 0], [-17, 0, 0], [-7, 0], M(1.32, -1.46, -0.34), { ...PA, ...hom(0.17, 0) }),
  // segunda sacudida: el golpe le dobla la espalda
  189: S2([0, -0.7, 0.05], [-27, 2, 0], [-26, 2], M(1.3, -1.46, -0.5), { ...PA, ...hom(0.18, -0.04) }),
  198: S2([0, -0.66, 0.04], [-24, 1, 0], [-22, 1], M(1.3, -1.46, -0.45), { ...PA, ...hom(0.17, -0.03) }),
  // tercera: se levanta con un tiron y mira al cielo
  206: S2([0, -0.42, 0.12], [4, -2, 0], [14, -2], M(1.38, -1.47, 0.16), { ...PA, ...hom(0.1, 0.05) }),
  216: S2([0, -0.46, 0.1], [0, -1, 0], [8, -1], M(1.36, -1.47, 0.06), { ...PA, ...hom(0.12, 0.03) }),
  // lo mete todo hacia dentro
  240: S2([0, -0.76, 0.06], [-27, 0, 0], [-26, 0], M(1.22, -1.44, -0.6), { ...PA, ...hom(0.15, -0.06) }),
  262: S2([0, -0.92, 0.08], [-35, 0, 0], [-37, 0], M(1.14, -1.44, -0.8), { ...PA, ...hom(0.17, -0.1) }),
  // sube sin prisa mientras crece el grito, y el ultimo apreton
  284: S2([0, -0.76, 0.06], [-25, 0, 0], [-14, 0], M(1.2, -1.46, -0.58), { ...PA, ...hom(0.16, -0.06) }),
  296: S2([0, -0.88, 0.06], [-31, 0, 0], [-20, 0], M(1.17, -1.46, -0.7), { ...PA, ...hom(0.18, -0.08) }),
  // ESTALLA (segundo 10,05): pecho al cielo, punos abajo y atras
  302: S2([0, -0.32, 0.2], [15, 0, 0], [32, 0], M(1.5, -1.42, 0.62), { ...PA, ...hom(0.04, 0.08) }),
  308: S2([0, -0.36, 0.26], [21, 0, 0], [40, 0], M(1.56, -1.38, 0.76), { ...PA, ...hom(0.04, 0.1) }),
  326: S2([0, -0.36, 0.23], [18, 0, 0], [36, 0], M(1.53, -1.41, 0.68), { ...PA, ...hom(0.05, 0.08) }),
  352: S2([0, -0.39, 0.25], [20, 0, 0], [39, 0], M(1.55, -1.39, 0.73), { ...PA, ...hom(0.05, 0.09) }),
  382: S2([0, -0.36, 0.22], [17, 0, 0], [34, 0], M(1.52, -1.42, 0.66), { ...PA, ...hom(0.05, 0.08) }),
  // se vacia: la cabeza cae y los hombros sueltan
  414: S2([0, -0.4, 0.02], [-11, 0, 0], [-25, 0], M(1.27, -1.58, -0.2), PA),
  438: S2([0, -0.33, 0.03], [-7, -2, 0], [-27, 0], M(1.27, -1.58, -0.12), { ...PA, ...hom(0.08, 0) }),
  // de espaldas en la luz dorada (imagen sayan.jpg): firme, punos a los lados, vuelve la cara por encima del hombro izquierdo
  456: S2([0, -0.26, 0], [-5, 5, 0], [-26, 8], M(1.3, -1.55, -0.04), { rf: [1.15, -3, 0.35], lf: [-1.15, -3, -0.25] }),
  476: S2([0, -0.22, 0.02], [-1, 8, 0], [-17, 42], M(1.36, -1.52, 0.05), { rf: [1.15, -3, 0.35], lf: [-1.15, -3, -0.25], ...hom(0.05, 0) }),
  500: S2([0, -0.2, 0.03], [2, 9, 0], [-9, 75], M(1.38, -1.5, 0.08), { rf: [1.15, -3, 0.35], lf: [-1.15, -3, -0.25], ...hom(0.07, 0) }),
  526: S2([0, -0.23, 0.02], [0, 9, 0], [-11, 78], M(1.36, -1.53, 0.05), { rf: [1.15, -3, 0.35], lf: [-1.15, -3, -0.25] }),
  546: S2([0, -0.2, 0.03], [2, 8, 0], [-9, 75], M(1.38, -1.5, 0.08), { rf: [1.15, -3, 0.35], lf: [-1.15, -3, -0.25], ...hom(0.07, 0) }),
  572: S2([0, -0.23, 0.02], [0, 9, 0], [-11, 78], M(1.36, -1.53, 0.05), { rf: [1.15, -3, 0.35], lf: [-1.15, -3, -0.25] }),
  596: S2([0, -0.2, 0.03], [2, 8, 0], [-9, 76], M(1.38, -1.5, 0.08), { ...{ rf: [1.15, -3, 0.35], lf: [-1.15, -3, -0.25] }, ...hom(0.07, 0) }),
  620: S2([0, -0.23, 0.02], [0, 9, 0], [-11, 78], M(1.36, -1.53, 0.05), { rf: [1.15, -3, 0.35], lf: [-1.15, -3, -0.25] }),
  656: BASE,
};
const N = 656;
for (let f = 0; f <= N; f++) fija(en(K, f), f);
for (const [n, f] of [['shock', 14], ['sacudida 1', 110], ['sacudida 2', 189], ['se encoge', 258], ['ESTALLA', 302], ['se vacia', 412], ['mirada fria', 532]]) C.scene.timeline_markers.new(n, { frame: f });
C.scene.render.fps = 30; C.scene.frame_start = 0; C.scene.frame_end = N; C.scene.frame_set(0);
const cam = D.cameras.new('Camara ssj'); cam.lens = 50; const oc = D.objects.new('Camara ssj', cam); C.scene.collection.objects.link(oc); C.scene.camera = oc;
const pos = Vector([5, 12, 4]); oc.location = pos; oc.rotation_mode = 'QUATERNION'; oc.rotation_quaternion = Vector([0, 0, 3]).sub(pos).to_track_quat('-Z', 'Y');
await ba.session.save({ path: SALIDA });
const views = [];
for (const f of [414, 438, 456, 476, 500, 526, 562, 600]) for (const l of [[0, 12, 3.4], [-7.6, -15, 1.9]]) views.push({ label: 'c' + f, frame: f, location: l, target: [0, 0, 2.9], lens: 55 });
await ba.render.contact_sheet({ path: `${DIR}/ssj.png`, preset: 'workbench', tile_width: 230, tile_height: 230, cols: 8, views });
let hund = 9; for (let f = 0; f < N; f += 6) { C.scene.frame_set(f); hund = Math.min(hund, bajo('Right Leg'), bajo('Left Leg')); }
return { hund };