--!native
--!optimize 2
-- TallerDragon (solo para Studio): esculpe a Shenlong. El juego no usa este módulo.
-- Cabeza: mira a -Z, lomo en +Y. Cuerpo: +Z va hacia la cola, +Y es el lomo.
local V, C3 = Vector3.new, Color3.new
local sqrt, abs, max, min, sin, cos, pi, clamp = math.sqrt, math.abs, math.max, math.min, math.sin, math.cos, math.pi, math.clamp
local AS = game:GetService("AssetService")
local T = {}

local function ell(x, y, z, cx, cy, cz, rx, ry, rz)
	local a, b, c = (x - cx) / rx, (y - cy) / ry, (z - cz) / rz
	local k0 = sqrt(a * a + b * b + c * c)
	local d, e, f = a / rx, b / ry, c / rz
	local k1 = sqrt(d * d + e * e + f * f)
	return k1 < 1e-6 and -min(rx, ry, rz) or k0 * (k0 - 1) / k1
end
local function cap(x, y, z, ax, ay, az, ra, bx, by, bz, rb)
	local ux, uy, uz, wx, wy, wz = bx - ax, by - ay, bz - az, x - ax, y - ay, z - az
	local t = clamp((ux * wx + uy * wy + uz * wz) / (ux * ux + uy * uy + uz * uz), 0, 1)
	local dx, dy, dz = wx - ux * t, wy - uy * t, wz - uz * t
	return sqrt(dx * dx + dy * dy + dz * dz) - (ra + (rb - ra) * t)
end
local function smin(a, b, k) local h = max(k - abs(a - b), 0) / k return min(a, b) - h * h * k * 0.25 end
local function smax(a, b, k) return -smin(-a, -b, k) end
local function paso(a, b, x) x = clamp((x - a) / (b - a), 0, 1) return x * x * (3 - 2 * x) end
T.paso = paso

-- ═════ Cráneo y mandíbula ═════
function T.craneo(x, y, z)
	x = abs(x)
	local d = ell(x, y, z, 0, 1.7, 2.5, 6.1, 5.5, 7.5)
	d = smin(d, cap(x, y, z, 2.0, 0.6, -2, 3.9, 1.35, 0.1, -18.5, 2.55), 2.2)
	d = smin(d, cap(x, y, z, 0, 4.3, -3, 2.2, 0, 2.3, -16.5, 1.35), 2.6) -- caballete
	d = smin(d, ell(x, y, z, 1.1, 1.2, -20.2, 2.9, 2.4, 2.7), 1.8) -- nariz
	d = smin(d, ell(x, y, z, 2.45, 2.15, -20.0, 1.5, 1.1, 2.3), 1.1)
	d = smin(d, ell(x, y, z, 3.1, 0.2, -20.4, 0.75, 0.75, 0.8), 0.7) -- raíz del bigote
	d = smax(d, -ell(x, y, z, 3.0, 1.95 + (x - 3) * 0.35, -21.6, 0.95, 0.4, 1.3), 0.3)
	d = smin(d, cap(x, y, z, 4.4, 0.4, -7.5, 1.4, 6.7, 0.7, 3.5, 2.5), 2) -- pómulo
	d = smin(d, cap(x, y, z, 2.6, -1.5, -20, 0.95, 4.9, -1.9, -3, 1.15), 1.1) -- labio
	d = smin(d, ell(x, y, z, 3.0, -0.9, -18.2, 1.1, 1.3, 1.2), 1) -- raíz del colmillo
	d = smin(d, cap(x, y, z, 0, -0.6, 6, 5.9, 0, -1.4, 17, 6.3), 3) -- nuca
	d = smax(d, -ell(x, y, z, 5.3, 4.0, -4.7, 2.2, 1.5, 3.0), 0.9) -- cuenca del ojo
	d = smin(d, cap(x, y, z, 1.7, 5.3, -9.2, 1.0, 6.3, 7.3, 1.2, 1.35), 1.5) -- ceja caída hacia la nariz
	d = smin(d, cap(x, y, z, 6.3, 7.3, 1.2, 1.35, 7.6, 9.6, 6.4, 0.25), 1.2)
	d = smin(d, cap(x, y, z, 3.5, 2.5, -7.6, 0.6, 6.3, 3.1, -1.6, 0.8), 0.9) -- párpado de abajo
	d -= sin(z * 2.5 + x * 0.9) * 0.2 * paso(-17.5, -14, z) * paso(-5, -9, z) * paso(0.2, 1.6, y) -- arrugas del hocico
	local boca = smax(y + 2.3 - 0.25 * sin(z * 0.45), z - 1.2, 1)
	d = smax(d, -boca, 0.5)
	return smax(d, -ell(x, y, z, 0, -2.5, -9.5, 2.9, 1.5, 10), 0.4)
end
function T.mandibula(x, y, z)
	x = abs(x)
	local d = cap(x, y, z, 2.3, -4.9, 1.5, 2.5, 1.0, -4.4, -17, 1.75)
	d = smin(d, ell(x, y, z, 0.5, -4.6, -18.4, 2.2, 1.7, 1.7), 1.2)
	d = smin(d, cap(x, y, z, 2.35, -3.4, -18, 0.7, 4.5, -3.7, -2, 1.0), 0.9)
	d = smin(d, ell(x, y, z, 4.9, -2.6, 2.6, 2.1, 3.3, 2.7), 2)
	d = smin(d, cap(x, y, z, 0, -6.2, -15, 0.7, 0, -7.0, -3, 1.5), 1.6)
	d = smax(d, -smax(-(y + 2.75), z - 1, 0.8), 0.5)
	d = smax(d, -ell(x, y, z, 0, -2.6, -9, 2.75, 1.5, 10), 0.4)
	return smin(d, ell(x, y, z, 0, -3.35 + 0.5 * sin((z + 4) * 0.25), -8.6, 2.05, 0.6, 7.6), 0.35) -- lengua
end
local VERDE, OSCURO, CLARO, LABIO, CARNE = C3(0.115, 0.30, 0.125), C3(0.030, 0.115, 0.062), C3(0.27, 0.41, 0.17), C3(0.52, 0.44, 0.26), C3(0.30, 0.065, 0.06)
function T.colorCabeza(p, n, ao)
	local x, y, z = abs(p.X), p.Y, p.Z
	local c = VERDE:Lerp(OSCURO, paso(0.35, 0.95, n.Y) * paso(1, 4, y) * 0.85)
	c = c:Lerp(CLARO, paso(3.2, 0, y) * paso(0.7, 0.1, abs(n.Y)) * 0.55)
	c = c:Lerp(LABIO, paso(-0.9, -1.7, y) * paso(3, -2, z) * paso(-0.9, -0.2, n.Y) * 0.85)
	c = c:Lerp(OSCURO, paso(3.4, 1.8, (V(x, y, z) - V(4.7, 4, -4.6)).Magnitude) * 0.9)
	c = c:Lerp(OSCURO, paso(1.15, 0.6, (V(x, y * 1.6, z) - V(3.0, 3.1, -21.6)).Magnitude))
	if z < 1.5 and y < -1.2 and y > -2.9 and n.Y < -0.3 and x < 2.9 and z > -18.3 then c = CARNE end -- paladar
	return C3(c.R * ao, c.G * ao, c.B * ao)
end
function T.colorMandibula(p, n, ao)
	local x, y, z = abs(p.X), p.Y, p.Z
	local c = CLARO:Lerp(LABIO, paso(-4, -5.6, y))
	c = c:Lerp(VERDE, paso(3, 4.6, x) * 0.7 + paso(-1, 3, z) * 0.3)
	if z < 1 and z > -17.4 and y > -4.1 and x < 2.7 - paso(-14, -19, z) * 1.2 and n.Y > -0.1 then c = x < 1.95 and y > -3.75 and C3(0.42, 0.13, 0.125) or CARNE end
	return C3(c.R * ao, c.G * ao, c.B * ao)
end

-- ═════ Brazo: hombro en el origen, cuelga hacia fuera (+X), codo atrás y mano abierta hacia delante (-Z) ═════
local DEDOS = {{V(9.4, -10.6, -7.6), V(11.8, -9.8, -10.4), V(12.6, -11.9, -12.6)}, {V(8.6, -10.8, -8.4), V(9.4, -9.7, -12), V(9.3, -11.9, -14.4)}, {V(7.6, -10.9, -8.0), V(6.6, -9.9, -11.4), V(5.9, -12.0, -13.4)}, {V(8.2, -11.4, -6.2), V(5.9, -13.0, -7.0), V(5.2, -14.4, -9.2)}}
function T.brazo(x, y, z)
	local d = ell(x, y, z, 0, 0, 0, 3.4, 4.2, 4.0)
	d = smin(d, cap(x, y, z, 0.5, -0.6, 0, 3.0, 7.2, -5.2, 4.2, 1.9), 2)
	d = smin(d, ell(x, y, z, 4.2, -2.6, 2.2, 2.6, 2.7, 2.6), 1.5)
	d = smin(d, cap(x, y, z, 7.2, -5.2, 4.2, 1.95, 8.4, -10.2, -4.6, 1.25), 1)
	d = smin(d, ell(x, y, z, 7.6, -6.8, 1.6, 2.0, 2.0, 2.8), 1.2)
	d = smin(d, ell(x, y, z, 8.5, -10.7, -6.6, 1.9, 1.2, 2.2), 1)
	for _, f in DEDOS do
		local a, b, c = f[1], f[2], f[3]
		local e = smin(cap(x, y, z, a.X, a.Y, a.Z, 0.95, b.X, b.Y, b.Z, 0.72), cap(x, y, z, b.X, b.Y, b.Z, 0.78, c.X, c.Y, c.Z, 0.5), 0.35)
		d = smin(d, e, 0.7)
	end
	return d
end
function T.colorBrazo(p, n, ao)
	local c = VERDE:Lerp(OSCURO, paso(0, 0.9, n.Y) * 0.7):Lerp(CLARO, paso(0, -0.9, n.Y) * 0.6)
	return C3(c.R * ao, c.G * ao, c.B * ao)
end

-- ═════ De volumen a malla (redes de superficie) ═════
function T.volumen(sdf, a, b, h, color, espejo, mapa)
	local em = AS:CreateEditableMesh()
	local nx, ny, nz = math.ceil((b.X - a.X) / h) + 1, math.ceil((b.Y - a.Y) / h) + 1, math.ceil((b.Z - a.Z) / h) + 1
	local f = table.create(nx * ny * nz, 1)
	local B = 4
	for bz = 0, nz - 1, B do
		for by = 0, ny - 1, B do for bx = 0, nx - 1, B do
			local d = sdf(a.X + (bx + 1.5) * h, a.Y + (by + 1.5) * h, a.Z + (bz + 1.5) * h)
			local cerca = abs(d) < h * B * 1.7
			for k = bz, min(bz + B, nz) - 1 do for j = by, min(by + B, ny) - 1 do for i = bx, min(bx + B, nx) - 1 do
				f[k * nx * ny + j * nx + i + 1] = cerca and sdf(a.X + i * h, a.Y + j * h, a.Z + k * h) or d
			end end end
		end end
		if bz % 16 == 0 then task.wait() end
	end
	local function grad(x, y, z)
		local e = h * 0.35
		return V(sdf(x + e, y, z) - sdf(x - e, y, z), sdf(x, y + e, z) - sdf(x, y - e, z), sdf(x, y, z + e) - sdf(x, y, z - e)) / (2 * e)
	end
	local vid = {}
	local lo, hi = V(1, 1, 1) * 1e9, V(1, 1, 1) * -1e9
	local nxy = nx * ny
	local pts = {}
	for k = 0, nz - 2 do
		for j = 0, ny - 2 do for i = 0, nx - 2 do
			local o = k * nxy + j * nx + i + 1
			local v = {f[o], f[o + 1], f[o + nx], f[o + nx + 1], f[o + nxy], f[o + nxy + 1], f[o + nxy + nx], f[o + nxy + nx + 1]}
			local neg = 0
			for q = 1, 8 do if v[q] < 0 then neg += 1 end end
			if neg > 0 and neg < 8 then
				local s, n = Vector3.zero, 0
				for q = 0, 7 do for e = 0, 2 do
					local w = bit32.bor(q, bit32.lshift(1, e))
					if w ~= q and (v[q + 1] < 0) ~= (v[w + 1] < 0) then
						local t = v[q + 1] / (v[q + 1] - v[w + 1])
						s += V(q % 2, q // 2 % 2, q // 4):Lerp(V(w % 2, w // 2 % 2, w // 4), t) n += 1
					end
				end end
				local p = a + (V(i, j, k) + s / n) * h
				for _ = 1, 2 do local g = grad(p.X, p.Y, p.Z) local m = g:Dot(g) if m > 0.05 then local mv = g * (sdf(p.X, p.Y, p.Z) / m) if mv.Magnitude < h * 0.6 then p -= mv end end end
				local g = grad(p.X, p.Y, p.Z)
				pts[o] = {p, g.Magnitude > 1e-4 and g.Unit or Vector3.yAxis}
				lo, hi = lo:Min(p), hi:Max(p)
			end
		end end
		if k % 8 == 0 then task.wait() end
	end
	local c0 = (lo + hi) / 2
	local signo = espejo and V(-1, 1, 1) or V(1, 1, 1)
	local function vert(o)
		local q = vid[o]
		if q then return q end
		local p, n = pts[o][1], pts[o][2]
		local a1, a2 = p + n * 0.8, p + n * 2.4
		local ao = clamp(sdf(a1.X, a1.Y, a1.Z) / 0.8, 0, 1) * 0.5 + clamp(sdf(a2.X, a2.Y, a2.Z) / 2.4, 0, 1) * 0.5
		q = {em:AddVertex((p - c0) * signo), em:AddNormal(n * signo), 0, p, n, {}, color(p, n, 0.16 + 0.84 * ao ^ 1.25)}
		q[8] = em:AddColor(Color3.new(clamp(q[7].R, 0, 1), clamp(q[7].G, 0, 1), clamp(q[7].B, 0, 1)), 1) -- color en la malla: las escamas las pone el material EscamasDragon
		vid[o] = q
		return q
	end
	-- cada cara cae en una carta según hacia dónde mira; las cartas se empaquetan y se hornean en T.hornear
	local tris, caras, cartas = 0, {}, {}
	local brazo = mapa == "brazo"
	local function carta(p, n)
		local ax, ay, az = abs(n.X), abs(n.Y), abs(n.Z)
		if ax >= ay * 0.9 and ax >= az * 0.6 then return brazo and (n.X > 0 and "x+" or "x-") or (n.X * p.X > 0 and "xo" or "xi") end
		if ay >= az * 0.6 then return n.Y > 0 and "y+" or "y-" end
		return n.Z > 0 and "z+" or "z-"
	end
	local function tri(p, q, r)
		if espejo then q, r = r, q end
		local k = carta(p[4] + q[4] + r[4], p[5] + q[5] + r[5])
		local c = cartas[k]
		if not c then c = {k = k, a = Vector2.one * 1e9, b = Vector2.one * -1e9} cartas[k] = c end
		for _, w in {p, q, r} do
			if not w[6][k] then
				local P = w[4]
				local X = brazo and P.X or abs(P.X)
				local e = k:sub(1, 1)
				local uv = e == "x" and Vector2.new(P.Z, -P.Y) or e == "y" and Vector2.new(P.Z, X) or Vector2.new(X, -P.Y)
				w[6][k] = uv
				c.a, c.b = c.a:Min(uv), c.b:Max(uv)
			end
		end
		table.insert(caras, {p, q, r, k})
	end
	local function quad(o1, o2, o3, o4, inv)
		if not (pts[o1] and pts[o2] and pts[o3] and pts[o4]) then return end
		local p, q, r, s = vert(o1), vert(o2), vert(o3), vert(o4)
		if inv then q, s = s, q end
		if (p[4] - r[4]).Magnitude < (q[4] - s[4]).Magnitude then tri(p, q, r) tri(p, r, s) else tri(p, q, s) tri(q, r, s) end
	end
	for k = 1, nz - 2 do
		for j = 1, ny - 2 do for i = 1, nx - 2 do
			local o = k * nxy + j * nx + i + 1
			local s = f[o] < 0
			if s ~= (f[o + 1] < 0) then quad(o - nx - nxy, o - nxy, o, o - nx, not s) end
			if s ~= (f[o + nx] < 0) then quad(o - 1 - nxy, o - nxy, o, o - 1, s) end
			if s ~= (f[o + nxy] < 0) then quad(o - 1 - nx, o - nx, o, o - 1, not s) end
		end end
		if k % 8 == 0 then task.wait() end
	end
	-- empaquetar: la escala más grande que quepa en 1024
	local lista = {}
	for _, c in cartas do table.insert(lista, c) end
	table.sort(lista, function(p, q) return (p.b.Y - p.a.Y) > (q.b.Y - q.a.Y) end)
	local esc = 60
	while true do
		local x, y, fila, cabe = 6, 6, 0, true
		for _, c in lista do
			local w, al = (c.b.X - c.a.X) * esc, (c.b.Y - c.a.Y) * esc
			if x + w + 6 > 1024 then x, y, fila = 6, y + fila + 8, 0 end
			if x + w + 6 > 1024 or y + al + 6 > 1024 then cabe = false break end
			c.o = Vector2.new(x, y)
			x += w + 8 fila = max(fila, al)
		end
		if cabe then break end
		esc -= 0.25
	end
	local uvid = {}
	for _, t in caras do
		local ok, id = pcall(em.AddTriangle, em, t[1][1], t[2][1], t[3][1])
		if ok then
			local c, u = cartas[t[4]], {}
			for i = 1, 3 do
				local w = t[i]
				local kk = w[1] .. t[4]
				if not uvid[kk] then uvid[kk] = em:AddUV(((w[6][t[4]] - c.a) * esc + c.o) / 1024) end
				u[i] = uvid[kk]
			end
			em:SetFaceNormals(id, {t[1][2], t[2][2], t[3][2]})
			em:SetFaceUVs(id, u)
			em:SetFaceColors(id, {t[1][8], t[2][8], t[3][8]})
			tris += 1
		end
	end
	return em, c0 * signo, hi - lo, tris, {caras = caras, cartas = cartas, esc = esc, brazo = brazo}
end

-- Hornea color (con su sombra), relieve y aspereza en tres imágenes de 1024
local detalle
function T.hornear(d)
	if not detalle then
		detalle = {}
		for k, id in {c = 86671732142718, n = 74159675653916, r = 112968596461262} do
			local im = AS:CreateEditableImageAsync(Content.fromAssetId(id))
			detalle[k] = im:ReadPixelsBuffer(Vector2.zero, Vector2.new(1024, 1024))
		end
	end
	local N = 1024
	local bc, bn, br = buffer.create(N * N * 4), buffer.create(N * N * 4), buffer.create(N * N * 4)
	for i = 0, N * N - 1 do buffer.writeu32(bc, i * 4, 0xff206020) buffer.writeu32(bn, i * 4, 0xffff8080) buffer.writeu32(br, i * 4, 0xff808080) end
	local TILE = 14.5 -- studs por baldosa de escamas
	local dc, dn, dr = detalle.c, detalle.n, detalle.r
	local paso2 = 1024 / TILE / d.esc
	local function pinta(t, margen)
		local c = d.cartas[t[4]]
		local p, q, r = t[1], t[2], t[3]
		local a, b, e = (p[6][t[4]] - c.a) * d.esc + c.o, (q[6][t[4]] - c.a) * d.esc + c.o, (r[6][t[4]] - c.a) * d.esc + c.o
		local den = (b.Y - e.Y) * (a.X - e.X) + (e.X - b.X) * (a.Y - e.Y)
		if abs(den) < 1e-4 then return end
		local x0, x1 = max(0, math.floor(min(a.X, b.X, e.X) - margen)), min(N - 1, math.ceil(max(a.X, b.X, e.X) + margen))
		local y0, y1 = max(0, math.floor(min(a.Y, b.Y, e.Y) - margen)), min(N - 1, math.ceil(max(a.Y, b.Y, e.Y) + margen))
		local eje = t[4]:sub(1, 1)
		local tol = margen > 0 and -0.35 or -0.02
		for y = y0, y1 do for x = x0, x1 do
			local px, py = x + 0.5, y + 0.5
			local w1 = ((b.Y - e.Y) * (px - e.X) + (e.X - b.X) * (py - e.Y)) / den
			local w2 = ((e.Y - a.Y) * (px - e.X) + (a.X - e.X) * (py - e.Y)) / den
			local w3 = 1 - w1 - w2
			if w1 >= tol and w2 >= tol and w3 >= tol then
				local U, W = (px - c.o.X) / d.esc + c.a.X, (py - c.o.Y) / d.esc + c.a.Y
				local du, dv = U, W -- coordenadas en la baldosa de escamas (dv apunta hacia la cola)
				if not d.brazo then if eje == "x" then du, dv = -W, U elseif eje == "y" then du, dv = W, U end end
				local sx, sy = du / TILE * 1024, dv / TILE * 1024
				local s, nx, ny, rr = 0, 0, 0, 0
				for i = -1, 1 do for j = -1, 1 do
					local o = (math.floor(sy + j * paso2 / 3) % 1024 * 1024 + math.floor(sx + i * paso2 / 3) % 1024) * 4
					s += buffer.readu8(dc, o) nx += buffer.readu8(dn, o) ny += buffer.readu8(dn, o + 1) rr += buffer.readu8(dr, o)
				end end
				s, nx, ny, rr = s / 9 / 255, nx / 9 / 127.5 - 1, ny / 9 / 127.5 - 1, rr / 9
				local c1, c2, c3 = p[7], q[7], r[7]
				local a1, a2, a3 = clamp(w1, 0, 1), clamp(w2, 0, 1), clamp(w3, 0, 1)
				local R, G, B = c1.R * a1 + c2.R * a2 + c3.R * a3, c1.G * a1 + c2.G * a2 + c3.G * a3, c1.B * a1 + c2.B * a2 + c3.B * a3
				if R > G * 1.9 then s, nx, ny, rr = 0.85, nx * 0.12, ny * 0.12, 60 end -- boca y lengua: lisas y húmedas
				local manchas = 0.82 + 0.36 * (math.noise(U * 0.35, W * 0.35, 3) + 0.5) + 0.22 * math.noise(U * 1.3, W * 1.3, 9)
				local k = 1.25 * s * manchas
				rr = min(255, rr * 1.25 + 18)
				local vR, vG = nx, ny
				if not d.brazo then if eje == "x" then vR, vG = -ny, nx elseif eje == "y" then vR, vG = -ny, -nx end end
				local nz = sqrt(max(0, 1 - vR * vR - vG * vG))
				local o = (y * N + x) * 4
				buffer.writeu8(bc, o, clamp(R * k * 255, 0, 255)) buffer.writeu8(bc, o + 1, clamp(G * k * 255, 0, 255)) buffer.writeu8(bc, o + 2, clamp(B * k * 255, 0, 255))
				buffer.writeu8(bn, o, (vR * 0.5 + 0.5) * 255) buffer.writeu8(bn, o + 1, (vG * 0.5 + 0.5) * 255) buffer.writeu8(bn, o + 2, (nz * 0.5 + 0.5) * 255)
				buffer.writeu8(br, o, rr) buffer.writeu8(br, o + 1, rr) buffer.writeu8(br, o + 2, rr)
			end
		end end
	end
	for i, t in d.caras do pinta(t, 2) if i % 1500 == 0 then task.wait() end end
	for i, t in d.caras do pinta(t, 0) if i % 1500 == 0 then task.wait() end end
	local out = {}
	for k, b in {c = bc, n = bn, r = br} do
		local im = AS:CreateEditableImage({Size = Vector2.new(N, N)})
		im:WritePixelsBuffer(Vector2.zero, Vector2.new(N, N), b)
		out[k] = im
	end
	return out
end

-- ═════ Tubos: cuernos, dientes, garras, mechones, bigotes ═════
function T.pieza()
	local P = {em = AS:CreateEditableMesh(), v = {}, lo = V(1, 1, 1) * 1e9, hi = V(1, 1, 1) * -1e9, tris = 0, caras = {}}
	function P.tubo(m, radio, color, o)
		o = o or {}
		local lados, anillos = o.lados or 8, o.anillos or 10
		local function punto(t) local u = 1 - t return m[1] * u ^ 3 + m[2] * 3 * u * u * t + m[3] * 3 * u * t * t + m[4] * t ^ 3 end
		local filas = {}
		local ref = o.ref or V(0, 1, 0.01)
		for i = 0, anillos do
			local t = i / anillos
			local c = punto(t)
			local tg = (punto(min(t + 0.02, 1)) - punto(max(t - 0.02, 0))).Unit
			local fuera = ref - tg * ref:Dot(tg)
			fuera = fuera.Magnitude > 0.05 and fuera.Unit or tg:Cross(V(1, 0, 0)).Unit
			local lado = tg:Cross(fuera)
			local r = max(radio(t), 0.015)
			local col = color(t)
			local fila = {}
			for j = 0, lados - 1 do
				local g = j / lados * 2 * pi
				local s, k = sin(g), cos(g)
				local pl = o.plano or 1
				local p = c + (lado * s + fuera * k * pl) * r
				local n = (lado * s * pl + fuera * k + tg * 0.1).Unit
				local sombra = o.surco and (0.72 + 0.28 * k * k) or 1
				table.insert(P.v, {p, n, C3(col.R * sombra, col.G * sombra, col.B * sombra), Vector2.new(j / lados, t * (o.vueltas or 2)), t})
				fila[j + 1] = #P.v
				P.lo, P.hi = P.lo:Min(p), P.hi:Max(p)
			end
			filas[i + 1] = fila
		end
		for i = 1, #filas - 1 do for j = 1, lados do
			local k = j % lados + 1
			table.insert(P.caras, {filas[i][j], filas[i][k], filas[i + 1][k]})
			table.insert(P.caras, {filas[i][j], filas[i + 1][k], filas[i + 1][j]})
		end end
	end
	function P.par(m, ...) -- a los dos lados
		P.tubo(m, ...)
		local e = {}
		for i, p in m do e[i] = V(-p.X, p.Y, p.Z) end
		local a = {...}
		if a[3] and a[3].ref then a[3] = table.clone(a[3]) a[3].ref = V(-a[3].ref.X, a[3].ref.Y, a[3].ref.Z) end
		P.tubo(e, a[1], a[2], a[3])
	end
	function P.fin(huesos)
		local em, c0 = P.em, (P.lo + P.hi) / 2
		local ids, bs = {}, {}
		if huesos then for i, b in huesos.lista do bs[i] = em:AddBone({Name = b[1], CFrame = CFrame.new(b[2] - c0), Virtual = false}) end end
		for i, v in P.v do
			ids[i] = {em:AddVertex(v[1] - c0), em:AddNormal(v[2]), em:AddColor(v[3], 1), em:AddUV(v[4])}
			if huesos then
				local a, f = huesos.peso(v)
				em:SetVertexBones(ids[i][1], {bs[a], bs[a + 1]})
				em:SetVertexBoneWeights(ids[i][1], {1 - f, f})
			end
			if i % 1500 == 0 then task.wait() end
		end
		for i, t in P.caras do
			local a, b, c = ids[t[1]], ids[t[2]], ids[t[3]]
			local f = em:AddTriangle(a[1], b[1], c[1])
			em:SetFaceNormals(f, {a[2], b[2], c[2]}) em:SetFaceColors(f, {a[3], b[3], c[3]}) em:SetFaceUVs(f, {a[4], b[4], c[4]})
			P.tris += 1
			if i % 2500 == 0 then task.wait() end
		end
		return em, c0, P.hi - P.lo, P.tris
	end
	return P
end

local function mez(a, b) return function(t) return a:Lerp(b, t) end end
function T.cuernos()
	local P = T.pieza()
	local col = function(t) return C3(0.30, 0.17, 0.08):Lerp(C3(0.78, 0.62, 0.38), t ^ 1.4) end
	local anillado = function(r, e) return function(t) return r * (1 - t ^ e) * (1 + 0.07 * sin(t * 46)) end end
	P.par({V(3.2, 5.2, 2.5), V(4.6, 11, 5), V(7.5, 14, 11), V(8.6, 22, 18)}, anillado(1.35, 1.7), col, {lados = 14, anillos = 70})
	P.par({V(5.6, 11.6, 8.2), V(6.6, 14, 6.4), V(8.2, 16.4, 4.6), V(8.4, 20, 5)}, anillado(0.95, 1.7), col, {lados = 12, anillos = 50})
	P.par({V(7.2, 15.6, 12.6), V(9.2, 16.6, 13), V(11.6, 17.4, 15), V(13, 20, 17.5)}, anillado(0.7, 1.7), col, {lados = 12, anillos = 50})
	return P.fin()
end
function T.dientes(abajo)
	local P = T.pieza()
	local col = mez(C3(0.80, 0.68, 0.46), C3(0.97, 0.94, 0.84))
	local function d(x, z, alto, r)
		local s, y = abajo and 1 or -1, abajo and -3.35 or -1.7
		P.par({V(x, y, z), V(x + 0.12, y + s * alto * 0.35, z - 0.05), V(x + 0.1, y + s * alto * 0.75, z + 0.05), V(x - 0.05, y + s * alto, z + 0.35)}, function(t) return r * (1 - t ^ 1.5) end, col, {lados = 8, anillos = 7, ref = V(0, 0, 1)})
	end
	if abajo then
		d(1.75, -18.6, 2.9, 0.55) d(0.6, -19.4, 1.1, 0.33)
		for i = 0, 9 do d(2.35 + i * 0.2, -16.6 + i * 1.45, 1.1 + 0.4 * (i % 3 == 1 and 1 or 0), 0.42) end
	else
		d(2.75, -18.0, 3.6, 0.68) d(1.6, -20.6, 1.5, 0.42) d(0.55, -21.1, 1.2, 0.36)
		for i = 0, 9 do d(3.0 + i * 0.19, -15.9 + i * 1.45, 1.2 + 0.7 * (i % 3 == 0 and 1 or 0), 0.45) end
	end
	return P.fin()
end
function T.melena()
	local P = T.pieza()
	local rnd = Random.new(7)
	local hoja = function(r) return function(t) return r * (t < 0.3 and 0.6 + 0.4 * sin(t / 0.3 * pi / 2) or (1 - ((t - 0.3) / 0.7) ^ 1.35)) end end
	local c1, c2 = C3(0.03, 0.17, 0.09), C3(0.22, 0.58, 0.26)
	local function mechon(ang, z, largo, r, abre, cae)
		local out = V(sin(ang), cos(ang), 0)
		local p = V(out.X * 5.4, out.Y * 5.4 + 0.4, z)
		local j = V(rnd:NextNumber(-1, 1), rnd:NextNumber(-1, 1), rnd:NextNumber(-1, 1)) * largo * 0.07
		P.tubo({p, p + out * largo * abre * 0.55 + V(0, 0, largo * 0.2), p + out * largo * abre * 0.85 + V(0, cae * 0.3, largo * 0.62) + j, p + out * largo * abre * 0.75 + V(0, cae, largo) + j * 1.6},
			hoja(r), mez(c1, c2), {plano = 0.34, ref = out, lados = 8, anillos = 10, surco = true})
	end
	for capa = 0, 3 do
		local n = 25 - capa * 2
		for i = 0, n - 1 do
			local a = (i / (n - 1) - 0.5) * 2 * (2.6 - capa * 0.08) + rnd:NextNumber(-0.09, 0.09)
			local tono = rnd:NextNumber(0.75, 1.25)
			c1, c2 = C3(0.035 * tono, 0.20 * tono, 0.09 * tono), C3(0.30 * tono, 0.68 * tono, 0.30 * tono)
			mechon(a, 5 + capa * 2.1, (14 - capa * 0.6) * rnd:NextNumber(0.7, 1.3), rnd:NextNumber(0.8, 1.15), 0.62 - capa * 0.1, abs(a) > 1.9 and -3 or 1)
		end
	end
	for i = 0, 5 do -- barba y patillas a los lados de la mandíbula
		local q = i / 5
		P.par({V(5.6 - q * 1.4, -1.6 - q * 3.2, 3.6 - q), V(8.4 - q * 2, -2.6 - q * 4, 5), V(9.4 - q * 3, -4 - q * 4.6, 9.5), V(8.8 - q * 3.4, -6.4 - q * 4.6, 13.5 - q * 2)}, hoja(1.35), mez(c1, c2), {plano = 0.36, ref = V(1, -0.3, 0), surco = true})
	end
	-- orejas
	P.par({V(5.4, 3.6, 3.4), V(8.6, 5.2, 4.4), V(11.4, 6.4, 7.4), V(14, 7.2, 12.4)}, hoja(1.9), mez(C3(0.09, 0.32, 0.13), C3(0.36, 0.66, 0.28)), {plano = 0.3, ref = V(-0.3, 1, -0.6), lados = 10, anillos = 14})
	return P.fin()
end
function T.garras(espejo)
	local P = T.pieza()
	for _, f in DEDOS do
		local b, c = f[2], f[3]
		local d = (c - b).Unit
		local m = {c - d * 0.5, c + d * 0.8, c + d * 1.9 + V(0, -0.5, 0.1), c + d * 2.7 + V(0, -1.6, 0.7)}
		if espejo then for i, p in m do m[i] = V(-p.X, p.Y, p.Z) end end
		P.tubo(m, function(t) return 0.56 * (1 - t ^ 1.8) end, mez(C3(0.20, 0.16, 0.12), C3(0.86, 0.80, 0.66)), {lados = 9, anillos = 9})
	end
	return P.fin()
end
T.BIGOTE, T.HBIG = 40, 10
function T.bigote()
	local P = T.pieza()
	local L, H = T.BIGOTE, T.HBIG
	P.tubo({V(0, 0, 0), V(0, 0, L / 3), V(0, 0, L * 2 / 3), V(0, 0, L)}, function(t) return 0.62 * (1 - t ^ 1.3) + 0.03 end, mez(C3(0.10, 0.36, 0.14), C3(0.55, 0.78, 0.36)), {lados = 8, anillos = 40, ref = V(0, 1, 0)})
	local l = {}
	for i = 0, H do l[i + 1] = {"H" .. i, V(0, 0, L * i / H)} end
	return P.fin({lista = l, peso = function(v) local q = clamp(v[1].Z / L * H, 0, H) local a = min(math.floor(q), H - 1) return a + 1, q - a end})
end

-- ═════ Cuerpo ═════
T.LARGO, T.SECCIONES, T.HUESO = 480, 4, 8
function T.radio(s)
	local r = 6.2 + 1.3 * paso(0, 70, s)
	local q = clamp((s - T.LARGO * 0.5) / (T.LARGO * 0.5), 0, 1)
	return r * (1 - q ^ 1.5 * 0.93)
end
function T.cuerpo(n) -- sección n (1..4)
	local L = T.LARGO / T.SECCIONES
	local s0 = (n - 1) * L
	local em = AS:CreateEditableMesh()
	local nh = L / T.HUESO
	local bs = {}
	local zc = L / 2
	for i = 0, nh do bs[i] = em:AddBone({Name = "H" .. i, CFrame = CFrame.new(0, 0, i * T.HUESO - zc), Virtual = false}) end
	local function pesar(id, z)
		local q = clamp(z / T.HUESO, 0, nh)
		local a = min(math.floor(q), nh - 1)
		local f = q - a
		em:SetVertexBones(id, {bs[a], bs[a + 1]})
		em:SetVertexBoneWeights(id, {1 - f, f})
	end
	-- v acumulada para que las escamas encojan con el cuerpo
	local function vDe(s) local t, k = 0, 0 while k < s - 1e-6 do local d = min(0.5, s - k) t += d / (2 * pi * T.radio(k + d / 2)) k += d end return t end
	local LADOS, DZ = 36, n == T.SECCIONES and 1 or 1.25
	local filas, tris = {}, 0
	local nf = math.floor(L / DZ + 0.5)
	local v = vDe(s0)
	for i = 0, nf do
		local z = i * DZ
		local r = T.radio(s0 + z)
		local dr = (T.radio(s0 + z + 0.5) - T.radio(max(s0 + z - 0.5, 0)))
		local fila = {}
		for j = 0, LADOS do
			local g = j / LADOS * 2 * pi
			local sx, cy = sin(g), -cos(g)
			local alto = cy < 0 and 0.94 or 1.12
			local id = em:AddVertex(V(sx * r * 0.96, cy * r * alto, z - zc))
			pesar(id, z)
			fila[j] = {id, em:AddNormal(V(sx * alto, cy * 0.96, -dr).Unit), em:AddUV(Vector2.new(j / LADOS, v))}
		end
		filas[i] = fila
		v += DZ / (2 * pi * T.radio(s0 + z + DZ / 2))
	end
	local function tri(a, b, c)
		local f = em:AddTriangle(a[1], b[1], c[1])
		em:SetFaceNormals(f, {a[2], b[2], c[2]}) em:SetFaceUVs(f, {a[3], b[3], c[3]})
		tris += 1
	end
	for i = 0, nf - 1 do
		for j = 0, LADOS - 1 do
			local a, b, c, d = filas[i][j], filas[i][j + 1], filas[i + 1][j + 1], filas[i + 1][j]
			tri(a, b, c) tri(a, c, d)
		end
		if i % 20 == 0 then task.wait() end
	end
	-- púas del lomo, y penacho en la cola
	local function pua(z, base, largo, ancho, plano, dir, lomo)
		local ant
		for i = 0, 6 do
			local t = i / 6
			local c = base + dir * largo * t + V(0, -0.1, 0.5) * largo * t * t
			local tg = (dir + V(0, -0.2, 1) * t).Unit
			local lado = lomo or V(1, 0, 0)
			local fr = tg:Cross(lado).Unit
			local w = max(ancho * (1 - t ^ 1.4), 0.02)
			local fila = {}
			for j = 0, 7 do
				local g = j / 7 * 2 * pi
				local id = em:AddVertex(c + lado * sin(g) * w * plano + fr * cos(g) * w - V(0, 0, zc))
				pesar(id, z)
				fila[j] = {id, em:AddNormal((lado * sin(g) + fr * cos(g) * plano).Unit), em:AddUV(Vector2.new(0.49 - 0.3 * t, z * 0.05 + t * 0.12))}
			end
			if ant then for j = 0, 6 do tri(ant[j], fila[j + 1], fila[j]) tri(ant[j], ant[j + 1], fila[j + 1]) end end
			ant = fila
		end
	end
	local z = n == 1 and 6 or 1.5
	while z < L - 1 do
		local r = T.radio(s0 + z)
		pua(z, V(0, r * 1.02, z), r * 0.8, r * 0.4, 0.24, V(0, 0.8, 0.6).Unit)
		z += 1.2 + r * 0.55
	end
	if n == T.SECCIONES then
		for i = 0, 10 do
			local g = i / 11 * 2 * pi
			pua(L, V(sin(g) * 0.3, cos(g) * 0.3, L - 2.5), 9 + 5 * cos(g * 3), 1.1, 0.4, V(sin(g) * 0.42, cos(g) * 0.42, 0.9).Unit, V(cos(g), -sin(g), 0))
		end
	end
	return em, tris
end
return T
