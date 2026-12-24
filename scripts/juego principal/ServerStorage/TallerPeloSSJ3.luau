-- TallerPeloSSJ3 (solo para Studio): esculpe la melena del Super Saiyan 3 mechón a mechón. El juego no usa este módulo.
-- Espacio de la cabeza: centro (0,0,0), la cara mira a -Z, coronilla en y = 0.6. Cada mechón es una curva de 4 puntos que termina en punta.
local V, max = Vector3.new, math.max
local LADOS, ANILLOS = 10, 11
local M = {}
local function mechon(p0, p1, p2, p3, w, grueso, punta) table.insert(M, {p0, p1, p2, p3, w, grueso or 0.62, punta or 1.55}) end
local function par(p0, p1, p2, p3, w, grueso, punta) -- a los dos lados, con una pequeña diferencia para que no parezca un espejo
	for _, s in ipairs({1, -1}) do
		local function q(p, d) return V(p.X * s, p.Y + (s < 0 and d or 0), p.Z) end
		mechon(q(p0, 0), q(p1, 0.06), q(p2, -0.1), q(p3, 0.22), w * (s < 0 and 0.94 or 1), grueso, punta)
	end
end
-- nacimiento: púas que se levantan de la frente y se echan hacia atrás
mechon(V(0, 0.4, -0.4), V(0.02, 1.0, -0.52), V(0, 1.6, -0.1), V(-0.06, 2.12, 0.75), 0.31, nil, 1.1)
par(V(0.22, 0.4, -0.38), V(0.36, 1.0, -0.48), V(0.66, 1.5, -0.05), V(1.02, 1.86, 0.75), 0.31, nil, 1.1)
par(V(0.42, 0.3, -0.28), V(0.78, 0.72, -0.34), V(1.18, 0.98, 0.05), V(1.72, 1.2, 0.72), 0.3, nil, 1.1)
par(V(0.5, 0.12, -0.1), V(0.95, 0.4, -0.08), V(1.4, 0.35, 0.25), V(2.02, 0.22, 0.75), 0.3, nil, 1.1)
par(V(0.5, -0.02, 0.08), V(0.98, 0.05, 0.2), V(1.45, -0.4, 0.55), V(1.95, -0.95, 0.85), 0.31, nil, 1.2)
par(V(0.5, -0.12, 0.2), V(0.9, -0.2, 0.42), V(1.3, -1.0, 0.8), V(1.66, -1.85, 0.85), 0.34, nil, 1.3)
par(V(0.12, 0.5, -0.1), V(0.2, 1.3, -0.1), V(0.4, 1.7, 0.5), V(0.56, 1.72, 1.35), 0.34, nil, 1.1)
par(V(0.35, 0.42, 0), V(0.8, 1.0, 0), V(1.2, 1.1, 0.6), V(1.55, 0.7, 1.3), 0.36, nil, 1.1)
-- capa de arriba: cae por detrás de la coronilla
mechon(V(0, 0.5, 0), V(0, 1.25, 0.75), V(0, 0.4, 1.6), V(0.06, -1.1, 1.62), 0.5)
par(V(0.28, 0.45, 0), V(0.52, 1.1, 0.8), V(0.78, 0, 1.55), V(1.0, -1.5, 1.45), 0.48)
par(V(0.42, 0.25, 0.2), V(0.95, 0.5, 0.8), V(1.28, -0.7, 1.25), V(1.5, -2.35, 1.05), 0.45)
-- cuerpo de la melena, hasta los muslos
mechon(V(0, 0.1, 0.45), V(0, -0.3, 1.35), V(0, -2.0, 1.45), V(-0.1, -4.0, 1.12), 0.54)
par(V(0.25, 0, 0.45), V(0.46, -0.3, 1.25), V(0.62, -1.9, 1.35), V(0.56, -3.6, 1.2), 0.5)
par(V(0.38, 0, 0.4), V(0.88, -0.4, 1.05), V(1.12, -1.7, 1.15), V(1.18, -3.05, 0.98), 0.46)
par(V(0.2, 0, 0.45), V(0.3, -0.5, 1.6), V(0.34, -1.6, 1.8), V(0.3, -2.75, 1.78), 0.42)
par(V(0.3, 0, 0.4), V(0.42, -0.8, 0.85), V(0.48, -1.9, 0.9), V(0.36, -3.0, 0.86), 0.5)
-- los dos únicos mechones que caen sobre la frente
mechon(V(0.1, 0.46, -0.5), V(0.18, 0.78, -0.86), V(0.34, 0.6, -1.0), V(0.42, 0.16, -0.84), 0.13)
mechon(V(-0.08, 0.46, -0.5), V(-0.1, 0.72, -0.84), V(-0.2, 0.6, -0.96), V(-0.26, 0.3, -0.86), 0.1)

return function()
	local em = game:GetService("AssetService"):CreateEditableMesh()
	local function punto(m, t) local u = 1 - t return m[1] * u ^ 3 + m[2] * 3 * u * u * t + m[3] * 3 * u * t * t + m[4] * t ^ 3 end
	local function ancho(t, e) return t < 0.35 and 0.7 + 0.3 * math.sin(t / 0.35 * math.pi / 2) or max(0, 1 - ((t - 0.35) / 0.65) ^ e) end -- e más bajo = punta más afilada
	local a, b = V(1, 1, 1) * 1e9, V(1, 1, 1) * -1e9
	local piezas = {}
	for _, m in ipairs(M) do
		local filas = {}
		for i = 0, ANILLOS do
			local t = i / ANILLOS
			local c, tg = punto(m, t), (punto(m, math.min(t + 0.01, 1)) - punto(m, max(t - 0.01, 0))).Unit
			local fuera = V(c.X, c.Y > 0.2 and c.Y or 0, c.Z - 0.05) -- la cara ancha mira hacia fuera del cuerpo
			fuera = (fuera - tg * fuera:Dot(tg)).Unit
			local lado, r = tg:Cross(fuera), m[5] * ancho(t, m[7])
			local fila = {}
			for j = 0, LADOS - 1 do
				local g = j / LADOS * 2 * math.pi
				local s, k = math.sin(g), math.cos(g)
				local filo = k > 0 and 1 + 0.35 * k ^ 6 or 1 -- lomo marcado: es lo que dibuja la punta
				local p = c + (lado * s + fuera * k * m[6] * filo) * r
				fila[j + 1] = {p, (lado * s * m[6] + fuera * k + tg * 0.12).Unit}
				a, b = a:Min(p), b:Max(p)
			end
			filas[i + 1] = fila
		end
		table.insert(piezas, filas)
	end
	local centro, n = (a + b) / 2, 0
	for _, filas in ipairs(piezas) do
		local ids = {}
		for i, fila in ipairs(filas) do
			ids[i] = {}
			for j, q in ipairs(fila) do ids[i][j] = {em:AddVertex(q[1] - centro), em:AddNormal(q[2])} end
		end
		local function tri(x, y, z)
			local f = em:AddTriangle(x[1], y[1], z[1])
			em:SetFaceNormals(f, {x[2], y[2], z[2]})
			n += 1
		end
		for i = 1, #ids - 1 do for j = 1, LADOS do
			local k = j % LADOS + 1
			tri(ids[i][j], ids[i][k], ids[i + 1][k])
			if i < #ids - 1 then tri(ids[i][j], ids[i + 1][k], ids[i + 1][j]) end
		end end
	end
	return em, centro, b - a, n
end
