// Carga de ki sobre el rig R6 del usuario (copia). Ejes de Roblox en las poses: x derecha, y arriba, -z al frente, centro del cuerpo en 0.
// En el .blend: x derecha, +Y al frente, z arriba, centro del cuerpo en z = 3.
const DIR = 'C:/Users/davse/AppData/Local/Temp/claude/s/451412719352/scratchpad/baku', SALIDA = 'C:/Users/davse/AppData/Local/Temp/claude/s/451412719352/scratchpad/baku/rig/andar2.blend';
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
const PARTES = [['quieto', 0, 360, 1], ['caminar', 380, 48, 4], ['trotar', 590, 32, 5], ['correr', 770, 26, 7]];
for (const [nom, f0, N, veces] of PARTES) {
  C.scene.timeline_markers.new(nom, { frame: f0 });
  if (nom === 'quieto') for (let f = 0; f <= N; f += 15) apoyar(quieto(f), f0 + f); else { const lista = []; for (let f = 0; f <= N; f++) lista.push(apoyar(pose(MARCHA[nom], f / N), f0 + f)); for (let f = N + 1; f <= N * veces; f++) poner(lista[f % N], f0 + f); }
}
C.scene.render.fps = 60; C.scene.frame_start = 0; C.scene.frame_end = 952;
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
const FILAS = { quieto: cada(360, 30), caminar: cada(24, 2), trotar: cada(16, 1), correr: cada(13, 1) }; // caminar, trotar y correr: medio ciclo, la otra mitad es el espejo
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
fs.write(`${DIR}/andar2.txt`, Object.keys(datos).map((k) => `#${k}\n` + datos[k].map((f) => `{${f.join(',')}},`).join('\n')).join('\n') + `\n# suma ${s} n ${n}`);
C.scene.frame_set(0);
// vista cómoda
const cam = D.cameras.new('Camara andar'); cam.type = 'ORTHO'; cam.ortho_scale = 9; const oc = D.objects.new('Camara andar', cam); C.scene.collection.objects.link(oc); C.scene.camera = oc;
const pos = Vector([13, 9, 7]); oc.location = pos; oc.rotation_mode = 'QUATERNION'; oc.rotation_quaternion = Vector([0, 0, 3]).sub(pos).to_track_quat('-Z', 'Y');
await ba.session.save({ path: SALIDA });
// el suelo: cuánto se hunde o flota el pie más bajo en cada cuadro, y cuánto patina el pie apoyado
const inf = {}; const esq = (n) => { const o = D.objects.get(n), e = o.evaluated_get(C.evaluated_depsgraph_get()); return [...o.bound_box].map((p) => { const w = e.matrix_world.matmul(Vector([p[0], p[1], p[2]])); return [w.y, w.z]; }); };
for (const [nom, f0, N] of PARTES.slice(1)) { let ant = null, l = [], hund = 0; for (let f = 0; f <= N; f++) { C.scene.frame_set(f0 + f); const h = { R: esq('Right Leg'), L: esq('Left Leg') }; if (ant) for (const k of ['R', 'L']) for (let q = 0; q < 8; q++) { hund = Math.min(hund, h[k][q][1]); if (h[k][q][1] < 0.02 && ant[k][q][1] < 0.02) l.push(-(h[k][q][0] - ant[k][q][0]) * N / MARCHA[nom].D); } ant = h; } l.sort((a, b) => a - b); inf[nom] = { n: l.length, min: +l[0].toFixed(2), med: +l[l.length >> 1].toFixed(2), max: +l[l.length - 1].toFixed(2), hund: +hund.toFixed(3) }; }
const views = []; for (const [nom, f0, N] of [['caminar', 380, 48], ['trotar', 590, 32], ['correr', 770, 26]]) for (const [v, loc] of [['lado', [12, 1.5, 3.2]], ['frente', [3, 11.5, 3.6]]]) for (let i = 0; i < 6; i++) { const f = Math.round(f0 + N * i / 6); views.push({ label: `${nom} ${v} ${f - f0}`, frame: f, location: loc, target: [0, 0, 2.7], lens: 50 }); }
await ba.render.contact_sheet({ path: `${DIR}/andar2.png`, preset: 'workbench', tile_width: 270, tile_height: 270, cols: 6, views });
return { inf, sep, s, n };