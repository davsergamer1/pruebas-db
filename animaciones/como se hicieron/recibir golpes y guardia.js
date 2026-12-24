// Carga de ki sobre el rig R6 del usuario (copia). Ejes de Roblox en las poses: x derecha, y arriba, -z al frente, centro del cuerpo en 0.
// En el .blend: x derecha, +Y al frente, z arriba, centro del cuerpo en z = 3.
const DIR = 'C:/Users/davse/AppData/Local/Temp/claude/s/451412719352/scratchpad/baku', SALIDA = 'C:/Users/davse/AppData/Local/Temp/claude/s/451412719352/scratchpad/baku/rig/golpeado.blend';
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
// Quieto, caminar, trotar y correr. Cada paso se calcula: el pie que pisa se queda clavado en el suelo mientras el cuerpo pasa por encima.
const TAU = Math.PI * 2, mod = (x, n) => ((x % n) + n) % n;
// curva cerrada que pasa por [fase, valor]
const curva = (pts, per) => (p) => { p = mod(p, per); const n = pts.length; let i = n - 1; for (let j = 0; j < n; j++) if (pts[j][0] <= p) i = j; const P = (j) => { const q = Math.floor(j / n); return [pts[mod(j, n)][0] + q * per, pts[mod(j, n)][1]]; }; const [a, b, c, d] = [P(i - 1), P(i), P(i + 1), P(i + 2)], h = c[0] - b[0], t = (p - b[0]) / h; const m1 = (c[1] - a[1]) / (c[0] - a[0]) * h, m2 = (d[1] - b[1]) / (d[0] - b[0]) * h; const t2 = t * t, t3 = t2 * t; return (2 * t3 - 3 * t2 + 1) * b[1] + (t3 - 2 * t2 + t) * m1 + (3 * t2 - 2 * t3) * c[1] + (t3 - t2) * m2; };
// D = lo que avanza en un ciclo · S = parte del ciclo con el pie en el suelo · a0 = donde pisa por delante
const MARCHA = {
  caminar: { N: 48, D: 4.0, S: 0.55, a0: 1.1, y: [[0, -0.2], [0.08, -0.22], [0.29, -0.06]], lean: -5, bob: 1.2, yaw: 8, roll: 2.2, x: 0.09, brazo: 27, medio: 4, fuera: 9, cruza: 7, alza: 0.24, vuelo: [[0.7, 6], [0.82, 30], [0.93, 36]], cab: 1 },
  trotar: { N: 32, D: 8.6, S: 0.26, a0: 1.06, y: [[0, -0.24], [0.1, -0.34], [0.3, -0.16], [0.41, 0.14]], lean: -15, bob: 3, yaw: 14, roll: 3, x: 0.06, brazo: 46, medio: 19, fuera: 14, cruza: 14, alza: 0.34, vuelo: [[0.42, -52], [0.55, -26], [0.68, 24], [0.8, 54], [0.91, 50]], cab: 0 },
  correr: { N: 26, D: 13, S: 0.18, a0: 1.02, y: [[0, -0.32], [0.08, -0.42], [0.22, -0.26], [0.36, 0.1]], lean: -31, bob: 3.5, yaw: 18, roll: 3.5, x: 0.04, brazo: 58, medio: 32, fuera: 17, cruza: 16, alza: 0.36, vuelo: [[0.31, -66], [0.46, -40], [0.6, 18], [0.74, 66], [0.88, 60]], cab: 4 },
};
const V = (x, y, z) => Vector([x, y, z]);
const giraV = (t, v) => t.matmul(v);
function pose(M, p) {
  const c1 = Math.cos(TAU * p), y = curva(M.y, 0.5)(p), inc = M.lean - M.bob * Math.cos(2 * TAU * (p - 0.1));
  const h = [M.x * Math.cos(TAU * (p - M.S / 2)), y, 0], r = [inc, -M.yaw * c1, M.roll * Math.cos(TAU * (p - M.S / 2))], t = eu(r);
  const pierna = (q, lado) => { // q = fase de esa pierna; 0 = pisa delante
    const cad = giraV(t, V(0.5 * lado, -1, 0)), alto = 3 + h[1] + cad.y; q = mod(q, 1);
    // ángulo de la pierna para que el punto que toca el suelo (talón delante, punta detrás) quede a x de la cadera del cuerpo
    const ang = (x0) => { const x = x0 + cad.z; let lo = -1.2, hi = 1.2; for (let i = 0; i < 30; i++) { const m = (lo + hi) / 2, s = Math.abs(Math.sin(m)), l = Math.min(2, (alto - 0.5 * s) / Math.cos(m)); const X = l * Math.sin(m) + 0.5 * Math.sign(m) * (1 - Math.cos(m)); if (X < x) lo = m; else hi = m; } return (lo + hi) / 2 / G; };
    const paso = (x) => { const a = ang(x) * G; return a; };
    let a, sube;
    const largo = (g) => Math.max(0, 2 - (alto - 0.5 * Math.abs(Math.sin(g))) / Math.cos(g)); // cuánto se encoge para que la suela toque justo el suelo
    if (q <= M.S) { a = paso(M.a0 + cad.z * 0 - M.D * q); sube = largo(a); }
    else { const f = (q - M.S) / (1 - M.S), fin = ang(M.a0 - M.D * M.S), ini = ang(M.a0); const pts = [[M.S - 0.04, ang(M.a0 - M.D * (M.S - 0.04))], [M.S, fin], ...M.vuelo, [1, ini], [1.04, ang(M.a0 - M.D * 0.04)]];
      let i = 1; while (i < pts.length - 3 && pts[i + 1][0] <= q) i++; const [A0, B0, C0, D0] = [pts[i - 1], pts[i], pts[i + 1], pts[i + 2]], hh = C0[0] - B0[0], u = (q - B0[0]) / hh, m1 = (C0[1] - A0[1]) / (C0[0] - A0[0]) * hh, m2 = (D0[1] - B0[1]) / (D0[0] - B0[0]) * hh, u2 = u * u, u3 = u2 * u;
      a = ((2 * u3 - 3 * u2 + 1) * B0[1] + (u3 - 2 * u2 + u) * m1 + (3 * u2 - 2 * u3) * C0[1] + (u3 - u2) * m2) * G;
      sube = Math.max(largo(a) + 0.07 * Math.sin(Math.PI * f), M.alza * Math.pow(Math.sin(Math.PI * f), 0.8)); }
    return { a, sube };
  };
  const brazo = (q, lado) => { const s = Math.cos(TAU * (q - 0.035)), ad = M.medio + M.brazo * (s > 0 ? s : s * 0.92); const fu = s > 0 ? M.fuera + (-M.cruza - M.fuera) * s : M.fuera; return { ad, fu }; };
  return { h, r, c: [M.cab + 0.8 * Math.cos(2 * TAU * (p - 0.18)), 0], pr: pierna(p, 1), pl: pierna(p + 0.5, -1), br: brazo(p + 0.5, 1), bl: brazo(p, -1) };
}
function quieto(f) { // dos respiraciones y un cambio de peso cada 6 segundos; torso un poco de lado, como se para Goku
  const w = Math.sin(TAU * f / 360), res = Math.sin(TAU * f / 180), res2 = Math.sin(TAU * (f - 14) / 180), mira = Math.sin(TAU * (f - 60) / 360);
  const h = [0.1 * w, -0.1 + 0.035 * res, 0.02 * res], r = [-2 + 1.8 * res, -13 + 1.5 * w, -1.6 * w], t = eu(r);
  const pierna = (lado, pie) => { const cad = giraV(t, V(0.5 * lado, -1, 0)), X = pie[0] - h[0] - cad.x, Z = pie[1] - h[2] - cad.z, alto = 3 + h[1] + cad.y; return { dir: V(X, -alto, Z), sube: Math.max(0, 2 - Math.hypot(X, alto, Z) + 0.08) }; };
  return { h, r, c: [1 + 1.2 * res2, 2.5 * mira + 2.6], pr: pierna(1, [0.72, 0.42]), pl: pierna(-1, [-0.7, -0.38]), br: { ad: 7 + 2.5 * res2, fu: 11 + 2.2 * res2 }, bl: { ad: 12 + 2.5 * res2, fu: 10 + 2.2 * res2 } };
}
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
// ========== RECIBIR GOLPES Y GUARDIA ==========
// h cadera, r tronco [inclinar (- adelante), girar, ladear], c mirada, rh lh manos, rf lf pies (y = -3 es el suelo), or ol hombro corrido, su encoger piernas
const Z0 = [0, 0, 0], con = (a, b) => ({ ...a, ...b });
const BASE = { h: [0, -0.1, 0], r: [-2, -13, 0], c: [1, 2.6], rh: [1.75, -1.35, 0.1], lh: [-1.75, -1.3, -0.45], rf: [0.72, -3, 0.42], lf: [-0.7, -3, -0.38], or: Z0, ol: Z0, su: [0, 0] };
// puño en la cara: la cabeza sale primero, el tronco la sigue y los brazos llegan tarde
const cara = {
  0: BASE,
  3: con(BASE, { h: [0.05, -0.12, 0.14], r: [7, -30, -6], c: [10, -34], rh: [1.75, -1.2, -0.35], lh: [-1.7, -1.1, -0.9] }),
  8: con(BASE, { h: [0.16, -0.2, 0.42], r: [15, -44, -11], c: [14, -40], rh: [2.3, -0.45, 0.9], lh: [-1.75, -0.1, -1.3], rf: [0.85, -3, 1.15] }),
  14: con(BASE, { h: [0.12, -0.26, 0.46], r: [6, -38, -7], c: [2, -22], rh: [2.1, -0.95, 1.0], lh: [-1.7, -0.7, -1.0], rf: [0.85, -3, 1.2] }),
  22: con(BASE, { h: [0.03, -0.22, 0.2], r: [-9, -20, 0], c: [4, 4], rh: [1.8, -1.0, -0.2], lh: [-1.65, -0.95, -0.85], rf: [0.8, -3, 0.95] }),
  34: BASE,
};
// golpe al estómago: se dobla sobre el golpe, brazos y cabeza van hacia delante y luego se agarra la barriga
const estomago = {
  0: BASE,
  3: con(BASE, { h: [0, -0.12, 0.4], r: [-24, -8, 0], c: [12, 0], rh: [1.35, 0.1, -1.6], lh: [-1.35, 0.1, -1.7] }),
  8: con(BASE, { h: [0, -0.42, 0.72], r: [-50, -5, 2], c: [-8, 0], rh: [1.0, -0.75, -1.75], lh: [-1.0, -0.7, -1.8], rf: [0.85, -3, 1.35], lf: [-0.8, -3, 0.0] }),
  15: con(BASE, { h: [0, -0.5, 0.66], r: [-47, -9, 3], c: [-14, 0], rh: [0.35, -1.0, -0.95], lh: [-0.3, -1.1, -1.0], rf: [0.85, -3, 1.4], lf: [-0.8, -3, 0.0], or: [-0.1, 0, -0.2], ol: [0.1, 0, -0.2] }),
  24: con(BASE, { h: [0, -0.36, 0.45], r: [-30, -12, 1], c: [16, 2], rh: [0.6, -1.1, -1.0], lh: [-0.8, -1.05, -1.15], rf: [0.8, -3, 1.1], lf: [-0.75, -3, -0.1], or: [-0.05, 0, -0.1], ol: [0.05, 0, -0.1] }),
  40: BASE,
};
// gancho a la barbilla: la cabeza salta atrás, el cuerpo se arquea y sube colgando
const gancho = {
  0: BASE,
  3: con(BASE, { h: [0, 0.05, 0.1], r: [15, -8, 0], c: [36, 0], rh: [1.8, -1.35, -0.35], lh: [-1.8, -1.35, -0.45], rf: [0.65, -3, 0.2], lf: [-0.65, -3, -0.3] }),
  9: con(BASE, { h: [0, 0.5, 0.2], r: [36, -4, 3], c: [30, 0], rh: [2.35, 0.55, -0.55], lh: [-2.35, 0.75, -0.4], rf: [0.7, -1.7, -1.4], lf: [-0.75, -2.1, -1.0] }),
  18: con(BASE, { h: [0, 0.75, 0.2], r: [27, 0, 4], c: [12, 0], rh: [2.4, 1.35, -0.2], lh: [-2.35, 1.5, -0.1], rf: [0.7, -1.35, -1.25], lf: [-0.75, -1.8, -0.7] }),
  28: con(BASE, { h: [0, 0.3, 0.1], r: [2, -6, 0], c: [-6, 0], rh: [2.25, 0.2, -0.6], lh: [-2.25, 0.3, -0.6], rf: [0.75, -2.55, -0.3], lf: [-0.75, -2.7, -0.4] }),
  34: con(BASE, { h: [0, -0.42, 0], r: [-20, -10, 0], c: [12, 2], rh: [1.95, -1.0, -0.35], lh: [-1.95, -0.95, -0.5], rf: [0.95, -3, 0.85], lf: [-0.9, -3, -0.7] }),
  50: BASE,
};
// por la espalda: el pecho sale hacia delante, los brazos se quedan atrás y da un paso para no caer
const espalda = {
  0: BASE,
  3: con(BASE, { h: [0, -0.1, -0.25], r: [16, -10, 0], c: [26, 0], rh: [1.85, -0.75, 1.0], lh: [-1.85, -0.75, 0.9] }),
  9: con(BASE, { h: [0, -0.3, -0.7], r: [-14, -4, -3], c: [18, 0], rh: [2.2, 0.15, 0.6], lh: [-2.2, 0.25, 0.4], lf: [-0.75, -2.8, -1.4], rf: [0.7, -3, 0.3] }),
  16: con(BASE, { h: [0, -0.42, -0.75], r: [-32, 2, -2], c: [16, 0], rh: [1.95, -0.7, -1.5], lh: [-1.95, -0.6, -1.5], lf: [-0.8, -3, -1.6], rf: [0.7, -3, 0.25] }),
  26: con(BASE, { h: [0, -0.24, -0.4], r: [-16, -8, 0], c: [8, 2], rh: [1.8, -1.05, -0.8], lh: [-1.75, -1.0, -0.95], lf: [-0.75, -3, -1.0], rf: [0.7, -3, 0.35] }),
  40: BASE,
};
// golpe fuerte: se dobla, sale volando de espaldas, da una voltereta y frena derrapando agachado (manos y pies medidos desde el cuerpo)
const L = (h, r, c, rh, lh, rf, lf, su = [0, 0]) => ({ h, r, c, rh, lh, rf, lf, or: Z0, ol: Z0, su, loc: 1 });
const lanzado = {
  0: BASE,
  3: L([0, 0.05, 0.25], [-40, -8, 0], [6, 0], [1.3, 0.2, -1.9], [-1.3, 0.3, -1.9], [0.6, -2.6, -1.0], [-0.6, -2.7, -0.8]),
  10: L([0, 0.45, 0.2], [30, -4, 3], [16, 0], [1.75, 0.9, -1.7], [-1.7, 1.1, -1.6], [0.7, -2.1, -1.55], [-0.65, -2.45, -1.2]),
  20: L([0, 0.7, 0], [72, 0, 5], [4, 0], [2.3, 1.2, -0.9], [-2.25, 1.5, -0.7], [0.75, -2.4, -1.3], [-0.7, -2.8, -0.75]),
  27: L([0, 0.95, 0], [100, 0, 3], [-10, 0], [2.1, 0.0, -1.2], [-2.1, 0.1, -1.2], [0.65, -2.0, -1.6], [-0.65, -2.15, -1.5], [0.2, 0.2]),
  36: L([0, 1.35, 0], [205, 0, 0], [-24, 0], [1.35, -0.8, -1.3], [-1.35, -0.8, -1.3], [0.6, -1.3, -1.95], [-0.6, -1.35, -1.95], [0.45, 0.45]),
  45: L([0, 0.6, 0], [312, 0, 0], [-8, 0], [2.0, -0.2, -1.1], [-2.0, -0.2, -1.1], [0.7, -2.7, -0.9], [-0.7, -2.6, -1.1], [0.1, 0.1]),
  51: { h: [0, -0.72, 0], r: [326, -14, 0], c: [20, 6], rh: [2.35, -0.6, 0.9], lh: [-2.1, -0.9, -1.35], rf: [1.35, -3, 1.2], lf: [-1.25, -3, -1.15], or: Z0, ol: Z0, su: [0, 0] },
  58: { h: [0, -0.8, 0.05], r: [320, -20, 0], c: [26, 10], rh: [2.3, -0.9, 1.15], lh: [-1.85, -1.25, -1.5], rf: [1.4, -3, 1.25], lf: [-1.3, -3, -1.2], or: Z0, ol: Z0, su: [0, 0] },
  70: { h: [0, -0.55, 0.02], r: [334, -18, 0], c: [16, 8], rh: [2.05, -1.1, 0.75], lh: [-1.8, -1.15, -1.1], rf: [1.15, -3, 0.95], lf: [-1.05, -3, -0.9], or: Z0, ol: Z0, su: [0, 0] },
  88: con(BASE, { r: [358, -13, 0] }),
};
// guardia: antebrazos cruzados delante de la cara, cuerpo bajo y apretado (manos medidas desde el cuerpo)
const GU = { h: [0, -0.32, 0.05], r: [-11, -9, 0], c: [3, 8], rh: [-0.42, 2.05, -1.0], lh: [0.42, 2.0, -1.5], rf: [0.95, -3, 0.75], lf: [-0.9, -3, -0.72], or: [-0.32, 0.15, -0.5], ol: [0.32, 0.1, -0.88], su: [0, 0], ml: 1 };
const guardia = { 0: GU, 30: con(GU, { h: [0.03, -0.36, 0.06], r: [-12.5, -9.6, 0.4], c: [4, 8.5], rh: [-0.42, 2.0, -1.01], lh: [0.42, 1.95, -1.51] }), 75: con(GU, { h: [-0.02, -0.29, 0.04], r: [-9.8, -8.6, -0.4], c: [2.4, 7.8], rh: [-0.42, 2.1, -0.99], lh: [0.42, 2.05, -1.49] }), 120: GU };
const bloqueo = { // el golpe le empuja los brazos contra la cara, resbala un poco y vuelve a cerrarse
  0: GU,
  2: con(GU, { h: [0, -0.36, 0.3], r: [3, -13, 0], c: [-4, 10], or: [-0.32, 0.2, -0.42], ol: [0.32, 0.16, -0.74], rh: [-0.42, 2.2, -0.65], lh: [0.42, 2.15, -1.1] }),
  6: con(GU, { h: [0, -0.46, 0.42], r: [-5, -15, 1], c: [0, 11], rf: [0.95, -3, 1.15], lf: [-0.9, -3, -0.35] }),
  12: con(GU, { h: [0, -0.4, 0.2], r: [-15, -10, 0], c: [6, 8], rf: [0.95, -3, 0.95], lf: [-0.9, -3, -0.55] }),
  22: GU,
};
const suma = (a, b) => [a[0] + b[0], a[1] + b[1], a[2] + b[2]], arr = (v) => [v.x, v.y, v.z];
// todo se guarda medido desde el cuerpo cuando el clip gira en el aire; si no, los pies se quedan fijos en el suelo
const aLocal = (P, p) => arr(eu(P.r).inverted().matmul(V(p[0] - P.h[0], p[1] - P.h[1], p[2] - P.h[2]))), aMundo = (P, p) => suma(arr(eu(P.r).matmul(V(p[0], p[1], p[2]))), P.h);
function prepara(k, local) { const o = {}; for (const f in k) { const P = { ...k[f] }; if (local && !P.loc) for (const q of ['rh', 'lh', 'rf', 'lf']) P[q] = aLocal(P, P[q]); if (!local && P.ml) for (const q of ['rh', 'lh']) P[q] = P[q]; o[f] = P; } return o; }
const CAN = ['h', 'r', 'c', 'rh', 'lh', 'rf', 'lf', 'or', 'ol', 'su'];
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
    const b = B.get(u); b.location = corre(u, o); b.keyframe_insert('location', { frame: fr }); } }
function fija(P0, fr, local, manosLocal) {
  const P = { ...P0, h: [...P0.h] }, t = eu(P.r);
  const pierna = (p, lado, su) => { const w = local ? aMundo(P, p) : p, cad = aMundo(P, [0.5 * lado, -1, 0]), d = V(w[0] - cad[0], w[1] - cad[1], w[2] - cad[2]); return { dir: d, sube: local ? su : Math.max(su, 2 - d.length) }; };
  const Q = { h: P.h, r: P.r, c: P.c, pr: pierna(P.rf, 1, P.su[0]), pl: pierna(P.lf, -1, P.su[1]), br: { ad: 0, fu: 0 }, bl: { ad: 0, fu: 0 } };
  Q.pr.sube = Math.max(0, Q.pr.sube); Q.pl.sube = Math.max(0, Q.pl.sube);
  const dy = P.h[1]; apoyar(Q, fr); brazos(local || manosLocal ? P : { ...P, rh: suma(P.rh, [0, Q.h[1] - dy, 0]), lh: suma(P.lh, [0, Q.h[1] - dy, 0]) }, Q.h, fr, local || manosLocal);
}
const CLIPS = [['cara', cara, 34], ['estomago', estomago, 40], ['gancho', gancho, 50], ['espalda', espalda, 40], ['lanzado', lanzado, 88, 1], ['guardia', guardia, 120, 0, 1], ['bloqueo', bloqueo, 22, 0, 1]];
const PARTES = []; let ini = 0;
for (const [nom, k0, N, local, ml] of CLIPS) {
  const k = prepara(k0, local); PARTES.push([nom, ini, N]); C.scene.timeline_markers.new(nom, { frame: ini });
  for (let f = 0; f <= N; f++) fija(en(k, f), ini + f, local, ml);
  if (nom === 'guardia') { ini += 124; PARTES.push(['guardia caminando', ini, 48]); C.scene.timeline_markers.new('guardia caminando', { frame: ini }); // las piernas son las de caminar, ya aprobadas
    const lista = []; for (let f = 0; f <= 48; f++) { const P = pose(MARCHA.caminar, f / 48), y = P.r[1]; P.r = [-9 + (P.r[0] + 5) * 0.8, y * 0.5 - 4, P.r[2]]; P.c = [3, 4 - y * 0.35]; lista.push(apoyar(P, ini + f)); }
    for (let f = 0; f <= 144; f++) { const P = lista[f % 48]; if (f > 48) poner(P, ini + f); const g = 0.03 * Math.sin(2 * TAU * f / 48); brazos({ r: P.r, or: GU.or, ol: GU.ol, rh: suma(GU.rh, [0, g, 0]), lh: suma(GU.lh, [0, g, 0]) }, P.h, ini + f, true); }
    ini += 144; } else ini += N; ini += 16;
}
C.scene.render.fps = 60; C.scene.frame_start = 0; C.scene.frame_end = ini - 16;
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
const FILAS = { cara: cada(34, 2), estomago: cada(40, 2), gancho: cada(50, 2), espalda: cada(40, 2), lanzado: cada(88, 2), guardia: cada(120, 15), 'guardia caminando': cada(24, 2), bloqueo: cada(22, 2) };
const datos = {}, sep = {};
for (const [nom, f0] of PARTES) {
  datos[nom] = FILAS[nom].map((f) => {
    C.scene.frame_set(Math.floor(f0 + f), { subframe: (f0 + f) % 1 }); const m = lee(), T = m.Torso.matmul(R0.Torso.inverted()), c = Vector([0, 0, 3]), p = T.matmul(c).sub(c), fila = [f, p.x * 100, p.z * 100, -p.y * 100, ...rq(T.to_quaternion()).slice(1).map((x) => x * 100)];
    const hombros = [], caderas = []; for (const n of PZ.slice(1)) {
      const J = T.inverted().matmul(m[n].matmul(R0[n].inverted())); const k = Vector(PIV[n]); sep[n] = Math.max(sep[n] || 0, J.matmul(k).sub(k).length);
      let q = J.to_quaternion(); if (n === 'Right Arm') q = q.matmul(giroBrazo(1)); if (n === 'Left Arm') q = q.matmul(giroBrazo(-1));
      if (n.endsWith('Leg')) { const e = J.matmul(k).sub(k); caderas.push(e.x * 100, e.z * 100, -e.y * 100); } if (n.endsWith('Arm')) { fila.push(0); const e = J.matmul(k).sub(k); hombros.push(e.x * 100, e.z * 100, -e.y * 100); } fila.push(...rq(q).slice(1).map((x) => x * 100));
    }
    fila.push(...hombros, ...caderas); return fila.map((x, q) => q ? Math.round(x) || 0 : x);
  });
}
// comprobación de ejes: a dónde apunta la mano derecha en Roblox en el cuadro de encogerse y en vuelo
let s = 0, n = 0; for (const k in datos) for (const f of datos[k]) for (const x of f) { n++; s = (s * 31 + Math.round(x) + 1000) % 1000003; }
fs.write(`${DIR}/golpeado.txt`, Object.keys(datos).map((k) => `#${k}\n` + datos[k].map((f) => `{${f.join(',')}},`).join('\n')).join('\n') + `\n# suma ${s} n ${n}`);
C.scene.frame_set(0);
// vista cómoda
const cam = D.cameras.new('Camara golpes'); cam.type = 'ORTHO'; cam.ortho_scale = 9; const oc = D.objects.new('Camara golpes', cam); C.scene.collection.objects.link(oc); C.scene.camera = oc;
const pos = Vector([13, 9, 7]); oc.location = pos; oc.rotation_mode = 'QUATERNION'; oc.rotation_quaternion = Vector([0, 0, 3]).sub(pos).to_track_quat('-Z', 'Y');
await ba.session.save({ path: SALIDA });
let hund = {}; for (const [nom, f0, N] of PARTES) { let m = 9; for (let f = 0; f <= N; f += 2) { C.scene.frame_set(f0 + f); for (const n of PZ) m = Math.min(m, bajo(n)); } hund[nom] = +m.toFixed(3); }
const me = D.meshes.new('nariz'); me.from_pydata([[-.12,0,-.12],[.12,0,-.12],[.12,0,.12],[-.12,0,.12],[0,.35,0]], [], [[0,1,2,3],[0,1,4],[1,2,4],[2,3,4],[3,0,4]]); const na = D.objects.new('nariz', me); C.scene.collection.objects.link(na);
C.scene.frame_set(0); C.view_layer.update(); const hd = D.objects.get('Head'); na.parent = hd; na.matrix_parent_inverse = R0.Head.inverted(); na.location = [0, 0.55, 4.55];
const V0 = { cara: [3, 8], guardia: [0], 'guardia caminando': [0, 24], bloqueo: [2, 6] };
const views = []; for (const [nom, f0] of PARTES) for (const f of V0[nom] || []) for (const v of nom === 'cara' ? [[3, 12, 4.4]] : [[3, 12, 4.4], [12, 2, 4]]) views.push({ label: `${nom} ${f}`, frame: f0 + f, location: v, target: [0, 0, 3], lens: 55 });
await ba.render.contact_sheet({ path: `${DIR}/golpeado.png`, preset: 'workbench', tile_width: 300, tile_height: 300, cols: 6, views });
return { hund, sep, s, n, fin: C.scene.frame_end };