--!native
--!optimize 2
--[[
TallerMallas (solo para Studio): esculpe los rasgos de las razas (antenas, tentáculos, cuernos, cabezas...).
Cada receta es una lista de formas que se funden entre sí; T.malla la convierte en un MeshPart liso.
Espacio de la cabeza: centro (0,0,0), la cara mira a -Z, coronilla en y = 0.6, radio 0.62. Las colas usan el espacio del torso.
El resultado se guarda en ReplicatedStorage.RasgosPersonaje. El juego no usa este módulo.
]]
local AssetService = game:GetService("AssetService")
local T = {}
local V = Vector3.new
local sqrt, abs, min, max, floor = math.sqrt, math.abs, math.min, math.max, math.floor

-- formas: {tipo, ...}  1 = tramo que se afina, 2 = elipsoide
function T.tramo(l, a, b, ra, rb, plano) table.insert(l, {1, a, b, ra, rb, plano or 1}) end
function T.elip(l, c, r) table.insert(l, {2, c, r}) end
-- curva de 4 puntos con radio r0 -> r1. anillos = nº de relieves, hinchado = bola en la punta, plano > 1 = hoja aplastada
function T.tubo(l, p, r0, r1, o)
	o = o or {}
	local n = o.n or 14
	local function en(t) local u = 1 - t return p[1] * u ^ 3 + p[2] * 3 * u * u * t + p[3] * 3 * u * t * t + p[4] * t ^ 3 end
	local function radio(t)
		local r = r0 + (r1 - r0) * t ^ (o.curva or 1)
		if o.vientre then r = r * (1 + o.vientre * math.sin(math.pi * t)) end
		if o.anillos then r = r * (1 + (o.relieve or 0.09) * math.cos(t * o.anillos * 2 * math.pi)) end
		return r
	end
	if o.anillos then n = max(n, floor(o.anillos * 5)) end
	for i = 0, n - 1 do T.tramo(l, en(i / n), en((i + 1) / n), radio(i / n), radio((i + 1) / n), o.plano) end
	if o.hinchado then T.elip(l, p[4], V(1, 1, 1) * o.hinchado) end
end
-- curva por función f(t) -> punto
function T.curva(l, f, r0, r1, n)
	for i = 0, n - 1 do
		local a, b = i / n, (i + 1) / n
		T.tramo(l, f(a), f(b), r0 + (r1 - r0) * a, r0 + (r1 - r0) * b)
	end
end

-- piedra = {fuerza, tamaño}: rompe la superficie en facetas de roca · tapa = corta por arriba a esa altura (islas)
local function campo(l, k, simetrico, piedra, tapa)
	local noise = math.noise
	local n = #l
	return function(x: number, y: number, z: number): number
		if simetrico then x = abs(x) end
		local d = 1e9
		for i = 1, n do
			local f = l[i]
			local e
			if f[1] == 1 then
				local a, b, pl = f[2], f[3], f[6]
				local bx, by, bz = b.X - a.X, b.Y - a.Y, (b.Z - a.Z)
				local px, py, pz = x - a.X, y - a.Y, z - a.Z
				local t = (px * bx + py * by + pz * bz) / (bx * bx + by * by + bz * bz + 1e-9)
				t = t < 0 and 0 or (t > 1 and 1 or t)
				px, py, pz = px - bx * t, py - by * t, (pz - bz * t) * pl
				e = sqrt(px * px + py * py + pz * pz) - (f[4] + (f[5] - f[4]) * t)
			else
				local c, r = f[2], f[3]
				local px, py, pz = (x - c.X) / r.X, (y - c.Y) / r.Y, (z - c.Z) / r.Z
				local k0 = sqrt(px * px + py * py + pz * pz)
				px, py, pz = px / r.X, py / r.Y, pz / r.Z
				local k1 = sqrt(px * px + py * py + pz * pz)
				e = k1 < 1e-6 and -min(r.X, r.Y, r.Z) or k0 * (k0 - 1) / k1
			end
			if k > 0 then
				local h = k - abs(d - e)
				d = min(d, e)
				if h > 0 then d -= h * h / (4 * k) end
			else
				d = min(d, e)
			end
		end
		if piedra then
			local s, f = piedra[1], 1 / piedra[2]
			local n = abs(noise(x * f, y * f * 0.6, z * f)) * 2 - 0.5 + (abs(noise(x * f * 2.3 + 9, y * f * 1.2, z * f * 2.3)) - 0.25) * 0.9 + noise(x * f * 5, y * f * 5, z * f * 5 + 4) * 0.22
			d += n * s
		end
		if tapa then d = max(d, y - tapa) end
		return d
	end
end

-- redes de superficie: una malla lisa del campo. Devuelve posiciones, normales y triángulos
function T.triangular(l, o)
	o = o or {}
	local c = o.celda or 0.04
	local f = campo(l, o.k or 0.05, o.simetrico, o.piedra, o.tapa)
	local a, b = V(1, 1, 1) * 1e9, V(1, 1, 1) * -1e9
	for _, q in ipairs(l) do
		if q[1] == 1 then
			local r = V(1, 1, 1) * max(q[4], q[5])
			a, b = a:Min(q[2] - r):Min(q[3] - r), b:Max(q[2] + r):Max(q[3] + r)
		else a, b = a:Min(q[2] - q[3]), b:Max(q[2] + q[3]) end
	end
	if o.simetrico then local m = max(abs(a.X), abs(b.X)) a, b = V(-m, a.Y, a.Z), V(m, b.Y, b.Z) end
	local pad = (o.k or 0.05) + c * 2 + (o.piedra and o.piedra[1] or 0)
	a, b = a - V(1, 1, 1) * pad, b + V(1, 1, 1) * pad
	local nx, ny, nz = math.ceil((b.X - a.X) / c), math.ceil((b.Y - a.Y) / c), math.ceil((b.Z - a.Z) / c)
	local ax, ay, az = a.X, a.Y, a.Z
	local X, XY = nx + 1, (nx + 1) * (ny + 1)
	local g = table.create(XY * (nz + 1), 0)
	for k = 0, nz do
		for j = 0, ny do for i = 0, nx do g[k * XY + j * X + i + 1] = f(ax + i * c, ay + j * c, az + k * c) end end
		if k % 12 == 0 then task.wait() end
	end
	local function grad(x, y, z)
		local e = 0.004
		local n = V(f(x + e, y, z) - f(x - e, y, z), f(x, y + e, z) - f(x, y - e, z), f(x, y, z + e) - f(x, y, z - e)) / (2 * e)
		return n
	end
	local pos, nor, idx = {}, {}, {}
	local ES = {{0,0,0,1,0,0},{0,1,0,1,1,0},{0,0,1,1,0,1},{0,1,1,1,1,1},{0,0,0,0,1,0},{1,0,0,1,1,0},{0,0,1,0,1,1},{1,0,1,1,1,1},{0,0,0,0,0,1},{1,0,0,1,0,1},{0,1,0,0,1,1},{1,1,0,1,1,1}}
	for k = 0, nz - 1 do for j = 0, ny - 1 do for i = 0, nx - 1 do
		local s = 0
		local b0 = k * XY + j * X + i + 1
		if g[b0] < 0 then s += 1 end if g[b0 + 1] < 0 then s += 1 end
		if g[b0 + X] < 0 then s += 1 end if g[b0 + X + 1] < 0 then s += 1 end
		if g[b0 + XY] < 0 then s += 1 end if g[b0 + XY + 1] < 0 then s += 1 end
		if g[b0 + XY + X] < 0 then s += 1 end if g[b0 + XY + X + 1] < 0 then s += 1 end
		if s > 0 and s < 8 then
			local sx, sy, sz, n = 0, 0, 0, 0
			for _, e in ipairs(ES) do
				local va, vb = g[b0 + e[1] + e[2] * X + e[3] * XY], g[b0 + e[4] + e[5] * X + e[6] * XY]
				if (va < 0) ~= (vb < 0) then
					local t = va / (va - vb)
					sx += e[1] + (e[4] - e[1]) * t sy += e[2] + (e[5] - e[2]) * t sz += e[3] + (e[6] - e[3]) * t n += 1
				end
			end
			local p = V(ax + (i + sx / n) * c, ay + (j + sy / n) * c, az + (k + sz / n) * c)
			local gr = grad(p.X, p.Y, p.Z)
			for _ = 1, 2 do -- acercar el punto a la superficie exacta
				local m = gr:Dot(gr)
				if m < 1e-4 then break end
				local mv = gr * (f(p.X, p.Y, p.Z) / m)
				if mv.Magnitude > c * 0.5 then mv = mv.Unit * c * 0.5 end
				p -= mv
				gr = grad(p.X, p.Y, p.Z)
			end
			table.insert(pos, p)
			table.insert(nor, gr.Magnitude > 1e-4 and gr.Unit or V(0, 1, 0))
			idx[b0] = #pos
		end
	end end end
	local tri = {}
	local function cara(p1, p2, p3, p4, alReves)
		if not (p1 and p2 and p3 and p4) then return end
		if alReves then p2, p4 = p4, p2 end
		table.insert(tri, {p1, p2, p3}) table.insert(tri, {p1, p3, p4})
	end
	for k = 1, nz - 1 do for j = 1, ny - 1 do for i = 1, nx - 1 do
		local b0 = k * XY + j * X + i + 1
		local v = g[b0] < 0
		if v ~= (g[b0 + 1] < 0) then cara(idx[b0 - X - XY], idx[b0 - XY], idx[b0], idx[b0 - X], not v) end
		if v ~= (g[b0 + X] < 0) then cara(idx[b0 - 1 - XY], idx[b0 - 1], idx[b0], idx[b0 - XY], not v) end
		if v ~= (g[b0 + XY] < 0) then cara(idx[b0 - 1 - X], idx[b0 - X], idx[b0], idx[b0 - 1], not v) end
	end end end
	return pos, nor, tri
end

function T.malla(nombre, l, o)
	local pos, nor, tri = T.triangular(l, o)
	local a, b = pos[1], pos[1]
	for _, p in ipairs(pos) do a, b = a:Min(p), b:Max(p) end
	local centro = (a + b) / 2
	local em = AssetService:CreateEditableMesh()
	local vs, ns = {}, {}
	for i, p in ipairs(pos) do vs[i], ns[i] = em:AddVertex(p - centro), em:AddNormal(nor[i]) end
	for _, t in ipairs(tri) do
		local f = em:AddTriangle(vs[t[1]], vs[t[2]], vs[t[3]])
		em:SetFaceNormals(f, {ns[t[1]], ns[t[2]], ns[t[3]]})
	end
	local p = AssetService:CreateMeshPartAsync(Content.fromObject(em), {CollisionFidelity = Enum.CollisionFidelity.Box})
	p.Name = nombre
	p:SetAttribute("Centro", centro)
	p:SetAttribute("Rol", o and o.rol or "piel")
	return p, #tri
end
return T
