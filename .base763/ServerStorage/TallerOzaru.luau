--!native
--!optimize 2
-- TallerOzaru (solo para Studio): esculpe al Ozaru. El juego no usa este módulo.
-- Medidas en studs con los pies en y = 0, mirando a -Z; la derecha es +X. Todo es simétrico.
local V, C3 = Vector3.new, Color3.new
local sqrt, abs, max, min, sin, cos, pi, clamp = math.sqrt, math.abs, math.max, math.min, math.sin, math.cos, math.pi, math.clamp
local AS = game:GetService("AssetService")
return function(T) -- T = TallerDragon (volumen y tubos)
	local O = {}
	local paso = T.paso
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

	-- ═════ Huesos (posición en reposo). D = derecha, I = izquierda ═════
	local J = {Cadera = V(0, 15.5, 1.2), Pecho = V(0, 21, 1), Cabeza = V(0, 31.6, -0.6), Mandibula = V(0, 32.6, -2.2)}
	local LADO = {Hombro = V(8.4, 27.6, 0.6), Codo = V(13, 20.4, 1.6), Mano = V(16.6, 13.6, -0.6), Muslo = V(4.2, 13.8, 0.9), Rodilla = V(6.0, 7.6, -0.9), Pie = V(6.4, 2.3, 1.2)}
	for n, p in LADO do J[n .. "D"], J[n .. "I"] = p, V(-p.X, p.Y, p.Z) end
	O.J = J

	-- ═════ Cuerpo con pelo ═════
	local function torso(x, y, z)
		local d = ell(x, y, z, 0, 14.6, 1.3, 6.4, 4.4, 5.2)
		d = smin(d, ell(x, y, z, 0, 18.7, 0, 7.9, 7.0, 6.6), 2.2)
		d = smin(d, ell(x, y, z, 0, 25.3, 1.2, 9.6, 6.4, 6.4), 2.0)
		d = smin(d, ell(x, y, z, 6.0, 23.4, 2.4, 4.4, 6.0, 4.0), 1.4) -- dorsales
		for i = 0, 2 do d = smin(d, ell(x, y, z, 1.95, 21.4 - i * 2.75, -5.7 + i * 0.1, 2.3, 1.5, 1.5), 0.6) end -- abdomen
		d = smin(d, ell(x, y, z, 4.3, 26.4, -3.1, 4.9, 3.3, 3.0), 0.9) -- pechos
		d = smax(d, -cap(x, y, z, 0, 29, -7.2, 0.35, 0, 14.5, -7.5, 0.35), 0.6)
		d = smin(d, cap(x, y, z, 0, 31.4, 2.2, 3.7, 7.6, 28.9, 1.2, 3.3), 1.8) -- trapecio
		return smin(d, cap(x, y, z, 0, 28.6, 1.6, 4.3, 0, 33.2, 0.7, 3.4), 1.8)
	end
	local function brazo(x, y, z)
		local d = ell(x, y, z, 9.3, 28.0, 0.6, 4.6, 4.7, 4.6)
		d = smin(d, cap(x, y, z, 8.8, 27.2, 0.6, 3.6, 13, 20.4, 1.6, 2.9), 1.4)
		d = smin(d, ell(x, y, z, 10.7, 23.9, -1.2, 3.0, 3.5, 2.8), 0.8) -- bíceps
		d = smin(d, ell(x, y, z, 11.8, 23.9, 3.1, 2.9, 3.8, 2.7), 0.9) -- tríceps
		d = smin(d, cap(x, y, z, 13, 20.4, 1.6, 2.9, 16.7, 13.4, -0.65, 2.2), 1)
		return smin(d, ell(x, y, z, 14.3, 18.0, 0.6, 3.4, 4.0, 3.4), 1.1)
	end
	local function pierna(x, y, z)
		local d = cap(x, y, z, 4.4, 13.6, 0.9, 4.9, 6.2, 7.6, -0.9, 3.6)
		d = smin(d, ell(x, y, z, 5.4, 11.2, -2.4, 3.3, 4.0, 2.8), 0.9) -- cuádriceps
		d = smin(d, cap(x, y, z, 6.2, 7.6, -0.9, 3.3, 6.5, 1.9, 1.0, 2.6), 1)
		return smin(d, ell(x, y, z, 6.5, 5.6, 1.9, 2.9, 3.0, 2.6), 0.9)
	end
	function O.cuerpo(x, y, z)
		x = abs(x)
		local d = smin(torso(x, y, z), brazo(x, y, z), 1.5)
		return smin(d, pierna(x, y, z), 1.4)
	end
	-- ═════ Manos (puño a medio cerrar) y pies ═════
	function O.piel(x, y, z)
		x = abs(x)
		local d = smin(cap(x, y, z, 16.4, 14.2, -0.5, 1.85, 17.3, 11.6, -1.1, 1.9), ell(x, y, z, 17.7, 11.0, -1.2, 1.75, 2.1, 2.7), 0.9)
		for i = 0, 3 do
			local fz, r = -3.2 + i * 1.38, 0.86 - i * 0.03
			local e = smin(cap(x, y, z, 18.5, 10.1, fz, r, 19.0, 7.9, fz - 0.15, r * 0.95), cap(x, y, z, 19.0, 7.9, fz - 0.15, r * 0.95, 17.0, 7.1, fz - 0.1, r * 0.85), 0.25)
			d = smin(d, e, 0.45)
		end
		d = smin(d, ell(x, y, z, 17.8, 8.9, -1.2, 1.35, 1.7, 2.5), 0.4)
		d = smin(d, ell(x, y, z, 17.1, 9.4, -2.7, 1.25, 1.7, 1.4), 0.4)
		d = smin(d, smin(cap(x, y, z, 17.0, 11.6, -3.2, 0.95, 15.9, 9.4, -4.0, 0.85), cap(x, y, z, 15.9, 9.4, -4.0, 0.85, 16.6, 7.8, -3.9, 0.7), 0.3), 0.6)
		local p = smin(ell(x, y, z, 6.6, 1.5, -0.9, 2.45, 1.7, 3.9), ell(x, y, z, 6.4, 2.4, 1.3, 2.1, 2.3, 2.3), 1.2)
		for i = 0, 3 do
			local dx = 5.75 + i * 1.12
			local largo = -6.1 + abs(i - 0.7) * 0.42
			p = smin(p, smin(cap(x, y, z, dx, 1.2, -3.6, 0.8, dx + (i - 1) * 0.12, 1.35, largo + 1.1, 0.72), cap(x, y, z, dx + (i - 1) * 0.12, 1.35, largo + 1.1, 0.72, dx + (i - 1) * 0.14, 0.7, largo, 0.62), 0.25), 0.4)
		end
		p = smin(p, smin(cap(x, y, z, 5.0, 1.2, -1.6, 1.0, 3.7, 1.25, -3.9, 0.9), cap(x, y, z, 3.7, 1.25, -3.9, 0.9, 3.7, 0.8, -5.3, 0.75), 0.3), 0.5) -- el pulgar del pie, separado
		return min(d, smax(p, -y, 0.35))
	end
	-- ═════ Cabeza ═════
	-- la boca se alarga hacia delante: todo lo de dentro se calcula en corto y se estira
	local EST = 0.88
	local function chata(z) return z < -5.6 and -5.6 + (z + 5.6) / 0.62 or z end -- y el hocico, corto
	local function corta(z) return z < -2 and -2 + (z + 2) / EST or z end
	local function larga(z) return z < -2 and -2 + (z + 2) * EST or z end
	function O.craneo(x, y, z) -- cráneo bajo y echado hacia atrás, con papada de pelo a los lados de la mandíbula
		x = abs(x)
		local d = ell(x, y, z, 0, 36.0, 0.1, 4.0, 4.9, 4.7)
		d = smin(d, ell(x, y, z, 0, 33.0, 0.8, 4.8, 3.8, 4.2), 1.8)
		d = smin(d, ell(x, y, z, 0, 38.7, -1.4, 2.7, 1.9, 2.7), 1.2)
		d = smax(d, -ell(x, y, z, 1.5, 34.0, -6.6, 2.7, 4.1, 3.6), 0.5)
		d = smin(d, cap(x, y, z, 0, 37.35, -5.35, 0.3, 0, 39.4, -3.2, 1.0), 0.9) -- pico de pelo en la frente
		return smin(d, ell(x, y, z, 3.5, 32.2, -0.5, 2.5, 4.2, 3.0), 1.4) -- melena ancha a los lados
	end
	-- oreja de persona, alta y con punta. Devuelve la hoja y su hueco
	local EA, EB = V(4.1, 33.9, 0.1), V(6.3, 39.6, 1.5)
	local EU = (EB - EA).Unit
	local EN = (V(0.75, 0, -0.75) - EU * V(0.75, 0, -0.75):Dot(EU)).Unit
	local EV = EU:Cross(EN)
	local EL = (EB - EA).Magnitude
	local function hoja(q, r, e, w0)
		local u, v, w = q:Dot(EU), q:Dot(EV), q:Dot(EN) - w0
		local t = clamp(u / EL, 0, 1)
		local ancho = r * (1 - t) ^ 0.75 * (0.7 + 1.35 * t) + 0.06
		local du = u - t * EL
		return (sqrt(v * v + (w * e) ^ 2 + du * du) - ancho) * 0.55
	end
	local function oreja(x, y, z)
		local q = V(x, y, z) - EA
		local h = smin(hoja(q, 1.6, 2.4, 0), ell(x, y, z, 4.35, 33.5, -0.35, 0.6, 0.75, 0.6), 0.3) -- con lóbulo
		local hueco = hoja(q - EU * 0.35, 1.08, 1.7, 0.6)
		local a, b = EA + EU * 1.0 + EN * 0.1, EA + EU * 3.9 + EN * 0.05 + EV * 0.25
		return h, smax(hueco, -cap(x, y, z, a.X, a.Y, a.Z, 0.34, b.X, b.Y, b.Z, 0.2), 0.12) -- pliegue de dentro
	end
	function O.labio(z) return 32.5 + 1.3 * paso(-7.7, -5.1, z) - 1.25 * paso(-4.6, -3.1, z) end -- el labio sube hacia la mejilla: siempre enseña los dientes
	function O.cara(x, y, z)
		x = abs(x)
		local zr = z
		z = chata(z)
		local d = ell(x, y, z, 0, 35.2, -2.9, 3.45, 3.3, 2.7)
		-- hocico largo, en una sola curva desde la frente hasta la punta redonda
		d = smin(d, cap(x, y, z, 0, 35.1, -4.2, 1.75, 0, 35.0, -7.0, 1.7), 0.9)
		d = smin(d, cap(x, y, z, 0, 35.0, -7.0, 1.7, 0, 34.75, -9.2, 1.8), 0.8)
		d = smin(d, cap(x, y, z, 1.6, 33.8, -4.2, 1.6, 1.45, 33.75, -8.9, 1.4), 0.9)
		d = smin(d, ell(x, y, z, 0, 34.3, -9.7, 2.25, 1.6, 1.25), 0.7)
		d = smin(d, cap(x, y, z, 0.55, 36.0, -9.75, 0.42, 1.35, 35.95, -9.2, 0.42), 0.45) -- aletas de la nariz
		d = smax(d, -cap(x, y, z, 0.6, 35.75, -10.65, 0.17, 1.15, 36.15, -10.1, 0.24), 0.1)
		d = smax(d, -cap(x, y, z, 1.15, 36.15, -10.1, 0.24, 1.75, 35.7, -9.75, 0.12), 0.1) -- orificio en coma
		-- ojo hundido bajo una ceja de piel gruesa
		d = smin(d, ell(x, y, z, 2.6, 34.9, -4.0, 1.35, 1.5, 1.45), 0.7)
		d = smax(d, -ell(x, y - 0.42 * (x - 2.0), z, 2.05, 36.15, -5.7, 1.2, 0.72, 1.05), 0.2)
		local ce = y - 0.42 * (x - 2.0)
		d = smin(d, ell(x, ce, z, 1.85, 37.2, -4.6, 1.6, 0.8, 1.2), 0.75) -- ceja maciza en V
		d = smin(d, cap(x, y, z, 0.1, 36.35, -5.7, 0.45, 0.9, 36.75, -5.6, 0.5), 0.5)
		d = smin(d, cap(x, y, z, 1.1, 35.3, -5.75, 0.24, 3.0, 35.9, -4.35, 0.28), 0.22)
		-- mejilla recogida: el pliegue baja de la nariz y rodea la comisura
		d = smin(d, cap(x, y, z, 1.9, 35.1, -8.0, 0.4, 2.9, 34.9, -5.6, 0.5), 0.45)
		d = smin(d, cap(x, y, z, 2.9, 34.9, -5.6, 0.5, 3.65, 33.9, -3.7, 0.5), 0.45)
		-- arrugas del puente y pliegues en la comisura
		d -= sin(z * 3.9 + y * 1.6) * 0.07 * paso(-8.4, -7.6, z) * paso(-4.8, -5.6, z) * paso(34.9, 35.7, y)
		d = smax(d, -cap(x, y, z, 3.55, 35.0, -3.6, 0.1, 3.4, 33.0, -4.1, 0.16), 0.15)
		d = smax(d, -cap(x, y, z, 3.75, 34.7, -2.9, 0.1, 3.65, 32.9, -3.2, 0.16), 0.15)
		d = smax(d, z < -2.9 and O.labio(zr) - y or -9, 0.3)
		d = smax(d, -ell(x, y, corta(zr), 0, 32.6, -5.9, 2.1, 1.9, 3.4), 0.25)
		local h, hueco = oreja(x, y, z)
		return smin(d, smax(h, -hueco, 0.12), 0.2)
	end
	function O.mandibula(x, y, z)
		x = abs(x)
		z = corta(z)
		local d = cap(x, y, z, 0, 31.4, -4.2, 1.9, 0, 31.6, -7.6, 1.55)
		d = smin(d, cap(x, y, z, 1.45, 31.75, -4.2, 1.4, 1.35, 31.8, -7.4, 1.15), 0.6)
		d = smin(d, ell(x, y, z, 0, 31.1, -8.0, 1.95, 1.0, 0.95), 0.5)
		d = smin(d, cap(x, y, z, 2.7, 33.0, -2.0, 1.2, 2.0, 31.7, -5.0, 1.15), 0.9)
		d = smin(d, ell(x, y, z, 0, 30.8, -3.4, 2.5, 1.5, 2.5), 0.9)
		d = smax(d, y - 32.35 - 0.6 * max(z + 4.3, 0), 0.3)
		d = smax(d, -ell(x, y, z, 0, 32.6, -5.45, 1.92, 1.4, 3.3), 0.22)
		-- lengua gorda partida en dos
		return smin(d, smin(cap(x, y, z, 0.62, 32.0, -3.6, 0.82, 0.55, 31.75, -7.0, 0.62), ell(x, y, z, 0, 31.4, -5.2, 1.3, 0.45, 2.6), 0.12) * 0.95, 0.12)
	end
	-- ═════ Colores ═════
	local PELO, PELO2 = C3(0.31, 0.25, 0.225), C3(0.74, 0.59, 0.53)
	local TEZ, TEZ2, ROJO, LENGUA = C3(1, 0.79, 0.66), C3(0.60, 0.43, 0.35), C3(0.56, 0.06, 0.17), C3(1, 0.34, 0.50)
	local function sombra(c, ao) return C3(c.R * ao, c.G * ao, c.B * ao) end
	function O.colorPelo(p, n, ao)
		local m = 0.5 + 0.5 * math.noise(p.X * 0.35, p.Y * 0.35, p.Z * 0.35)
		return sombra(PELO:Lerp(PELO2, clamp(0.3 * m + 0.35 * max(n.Y, 0), 0, 1)), 0.35 + 0.65 * ao)
	end
	function O.colorPiel(p, n, ao)
		local m = 0.5 + 0.5 * math.noise(p.X * 0.5, p.Y * 0.5, p.Z * 0.5)
		local c = TEZ:Lerp(TEZ2, 0.35 * m)
		if p.Y < 1.2 or n.Y < -0.6 then c = c:Lerp(TEZ2, 0.35) end
		if p.Y < 1.75 and p.Z < -5.75 and n.Y > -0.5 then c = C3(0.09, 0.07, 0.07) end -- uñas negras
		return sombra(c, ao)
	end
	function O.colorCara(p, n, ao)
		local x, y, z = abs(p.X), p.Y, p.Z
		local c = TEZ:Lerp(TEZ2, 0.3 * (0.5 + 0.5 * math.noise(p.X * 0.7, y * 0.7, z * 0.7)))
		c = c:Lerp(TEZ2, paso(33.1, 32.6, y) * 0.4 + paso(1.15, 0.7, (V(x, y, z) - V(2.05, 36.1, -5.1)).Magnitude) * 0.8)
		c = c:Lerp(C3(0.08, 0.04, 0.04), max(paso(0.36, 0.2, (V(x, y, chata(z)) - V(0.85, 35.95, -10.3)).Magnitude), paso(0.36, 0.2, (V(x, y, chata(z)) - V(1.3, 36.0, -9.95)).Magnitude)))
		if x > 3.7 and z > -1.4 then
			local _, hueco = oreja(x, y, z)
			c = TEZ:Lerp(TEZ2, hueco < 0.1 and 0.95 or 0.2)
		end
		if (x / 2.1) ^ 2 + ((corta(z) + 5.9) / 3.45) ^ 2 < 1 and y < 34.6 and y > 32.45 and n.Y < 0.3 then return sombra(ROJO, 0.4 + 0.6 * ao) end
		return sombra(c, ao)
	end
	function O.colorMandibula(p, n, ao)
		local x, y, z = abs(p.X), p.Y, p.Z
		if (x / 1.92) ^ 2 + ((corta(z) + 5.45) / 3.35) ^ 2 < 1 and y > 31 and n.Y > -0.2 then return sombra(x < 1.45 and y > 31.75 and LENGUA or ROJO, 0.4 + 0.6 * ao) end
		return sombra(TEZ:Lerp(TEZ2, 0.25 + 0.5 * paso(31.2, 32, y)), ao)
	end
	-- ═════ Pesos: cuánto sigue cada punto a cada hueso ═════
	function O.pesos(p)
		local s = p.X >= 0 and "D" or "I"
		local x, y, z = abs(p.X), p.Y, p.Z
		local q = V(x, y, z)
		local t, a, l = torso(x, y, z), brazo(x, y, z), pierna(x, y, z)
		local wa = y < 31 and paso(-1.5, 2.2, t - a) or 0
		if x > 14 then wa = 1 end
		local wl = paso(-1.5, 2.2, t - l) * paso(16.5, 12.5, y)
		if y < 9 and x < 11.5 then wl, wa = 1, 0 end
		local w = {}
		local function mas(n, k) if k > 0.004 then w[n] = (w[n] or 0) + k end end
		local function cadena(k, a1, b1, c1, S, E, W)
			local e = paso(-2.0, 2.0, (q - E):Dot((W - S).Unit))
			local m = paso(-1.1, 1.1, (q - W):Dot((W - E).Unit))
			mas(a1 .. s, k * (1 - e)) mas(b1 .. s, k * e * (1 - m)) mas(c1 .. s, k * e * m)
		end
		cadena(wa, "Hombro", "Codo", "Mano", LADO.Hombro, LADO.Codo, LADO.Mano)
		cadena(wl * (1 - wa), "Muslo", "Rodilla", "Pie", LADO.Muslo, LADO.Rodilla, LADO.Pie)
		local r = (1 - wa) * (1 - wl)
		local h = paso(29.8, 33, y) * paso(7, 4.5, x)
		local c = paso(15.5, 22, y)
		mas("Cabeza", r * h) mas("Pecho", r * (1 - h) * c) mas("Cadera", r * (1 - h) * (1 - c))
		return w
	end
	-- pone huesos y pesos a una malla ya hecha. peso(posición, número de vértice) -> {hueso = fuerza}
	function O.huesos(em, c0, peso, sitio)
		local ids, vs = {}, em:GetVertices()
		for i, v in vs do
			local w = peso(sitio and sitio(i) or em:GetPosition(v) + c0, i)
			local l = {}
			for n, k in w do table.insert(l, {n, k}) end
			table.sort(l, function(a, b) return a[2] > b[2] end)
			local suma, bs, ks = 0, {}, {}
			for k = 1, min(4, #l) do suma += l[k][2] end
			for k = 1, min(4, #l) do
				local n = l[k][1]
				if not ids[n] then ids[n] = em:AddBone({Name = n, CFrame = CFrame.new((O.J[n] or O.C[n]) - c0), Virtual = false}) end
				bs[k], ks[k] = ids[n], l[k][2] / suma
			end
			em:SetVertexBones(v, bs) em:SetVertexBoneWeights(v, ks)
			if i % 1500 == 0 then task.wait() end
		end
	end
	-- ═════ Mechones: hojas de pelo clavadas en la superficie ═════
	-- lista = {{posición, normal, dirección, largo, ancho}}. Devuelve malla, centro y la raíz de cada vértice
	function O.mechones(lista)
		local P = T.pieza()
		local raiz, n = {}, 0
		for _, m in lista do
			local p, nor, dir, largo, ancho = m[1], m[2], m[3], m[4], m[5]
			local k = m[6] or 1
			local a, b = PELO:Lerp(PELO2, 0.1 * k), PELO:Lerp(PELO2, 0.72 * k)
			P.tubo({p - nor * 0.35, p + nor * largo * 0.13 + dir * largo * 0.25, p + nor * largo * 0.17 + dir * largo * 0.7, p + nor * largo * 0.07 + dir * largo},
				function(t) return ancho * (t < 0.3 and 0.75 + t or 1.05 * (1 - ((t - 0.3) / 0.7) ^ 1.6)) end, function(t) return a:Lerp(b, t) end, {lados = 3, anillos = 2, plano = 0.35, ref = nor})
			for i = n + 1, #P.v do raiz[i] = p P.v[i][2] = (nor + P.v[i][2] * 0.3).Unit end -- la luz le da como a la piel: se funde con el cuerpo
			n = #P.v
		end
		local em, c0, tam, tris = P.fin()
		return em, c0, tam, tris, raiz
	end
	function O.siembra(rnd)
		local l = {}
		local function sonda(sdf, o, d) -- camina desde fuera hasta la superficie
			local t = 0
			for _ = 1, 40 do local p = o + d * t local e = sdf(p.X, p.Y, p.Z) if e < 0.03 then
				local h = 0.1
				local g = V(sdf(p.X + h, p.Y, p.Z) - sdf(p.X - h, p.Y, p.Z), sdf(p.X, p.Y + h, p.Z) - sdf(p.X, p.Y - h, p.Z), sdf(p.X, p.Y, p.Z + h) - sdf(p.X, p.Y, p.Z - h))
				return p, g.Unit end t += e * 0.9 if t > 30 then return end end
		end
		local function pon(p, n, flujo, largo, ancho, k)
			local j = V(rnd:NextNumber(-1, 1), rnd:NextNumber(-1, 1), rnd:NextNumber(-1, 1)) * 0.28
			largo *= 0.68
			local d = flujo + j
			d -= n * d:Dot(n)
			if d.Magnitude < 0.05 then return end
			table.insert(l, {p, n, d.Unit, largo * rnd:NextNumber(0.75, 1.3), ancho * rnd:NextNumber(0.8, 1.2), (k or 1) * rnd:NextNumber(0.5, 1.2)})
		end
		local function tramo(A, B, n, largo, ancho, sdf, frente)
			local u = (B - A).Unit
			local e1 = u:Cross(V(0, 0, 1)).Unit
			local e2 = u:Cross(e1)
			for i = 1, n do
				local g, t = rnd:NextNumber(0, 2 * pi), (i - rnd:NextNumber()) / n
				local d = e1 * cos(g) + e2 * sin(g)
				local c = A:Lerp(B, t)
				local p, nor = sonda(sdf, c + d * 11, -d)
				if p and (p - c).Magnitude < 10.5 and not (frente and nor.Z < -0.35) then
					local corto = frente and nor.Z < -0.5 and 0.5 or 1
					pon(p, nor, u, largo * corto, ancho * (corto < 1 and 0.75 or 1))
				end
			end
		end
		local s = O.cuerpo
		for _, m in {1, -1} do
			local function M(v) return V(v.X * m, v.Y, v.Z) end
			tramo(M(V(8, 29, 0.6)), M(LADO.Codo), 170, 3.0, 0.5, s)
			tramo(M(LADO.Codo), M(V(16.3, 14.2, -0.5)), 170, 3.0, 0.48, s)
			tramo(M(V(4.6, 13, 0.9)), M(LADO.Rodilla), 120, 2.8, 0.5, s)
			tramo(M(LADO.Rodilla), M(V(6.4, 2.2, 1.2)), 120, 2.5, 0.46, s)
			for i = 0, 25 do -- puños de pelo sobre manos y pies
				local g = i / 26 * 2 * pi
				local u = (LADO.Mano - LADO.Codo).Unit
				local e1 = u:Cross(V(0, 0, 1)).Unit
				local d = e1 * cos(g) + u:Cross(e1) * sin(g)
				pon(M(LADO.Mano - u * 0.6 + d * 2.3), M(d), M(u), 3.1, 0.55)
				local e = V(cos(g), 0, sin(g))
				pon(M(V(6.4, 3.4, 0.9) + e * 2.6), M(e), V(0, -1, 0) + M(e) * 0.2, 2.5, 0.5)
			end
		end
		local limbos = #l
		tramo(V(0, 32, 1.4), V(0, 13, 1.2), 760, 3.1, 0.55, s, true)
		for i = 1, 240 do -- hombros y trapecio
			local g = rnd:NextNumber(0, 2 * pi)
			local r = rnd:NextNumber(0.3, 1)
			local x, z = cos(g) * r * 11, 0.8 + sin(g) * r * 4.4
			local p, n = sonda(s, V(x, 42, z), V(0, -1, 0))
			if p and p.Y > 26 and abs(x) > 3 then pon(p, n, V(x > 0 and 0.8 or -0.8, -0.5, 0.25), 3.1, 0.52) end
		end
		local corte = #l
		-- cabeza: melena que rodea la cara y cae hacia atrás
		local c = O.craneo
		for i = 1, 520 do
			local g, h = rnd:NextNumber(0, 2 * pi), rnd:NextNumber(-0.75, 1)
			local r = sqrt(max(0, 1 - h * h))
			local d = V(r * cos(g), h, r * sin(g))
			if not (d.Z < -0.55 and h < 0.42) then
				local p, n = sonda(c, V(0, 35.4, -0.6) + d * 11, -d)
				if p then pon(p, n, p.Z < -1.2 and p.Y < 36.5 and V(p.X * 0.1, -1, 0.15) or V(p.X * 0.12, p.Y > 37.5 and 0.15 or -0.8, 0.9), 2.5, 0.42) end
			end
		end
		for i = 1, 90 do -- cresta de púas echada hacia atrás
			local x, z = rnd:NextNumber(-3.3, 3.3), rnd:NextNumber(-4.2, 3)
			local p, n = sonda(c, V(x, 44, z), V(0, -1, 0))
			if p then table.insert(l, {p, n, (n * 0.55 + V(x * 0.06, 0.1, 1)).Unit, rnd:NextNumber(2.0, 3.3), rnd:NextNumber(0.42, 0.62), rnd:NextNumber(0.7, 1.25)}) end
		end
		for _, q in {1, -1} do for i = 0, 25 do -- pelo claro que bordea la mejilla
			local t = i / 25
			local n = V(q * 0.9, 0, -0.35).Unit
			table.insert(l, {V(q * (3.5 + 0.7 * sin(t * pi * 0.6)), 37.6 - 5.6 * t, -2.7 + 0.5 * sin(t * pi)), n, V(q * 0.25, 0.45 - 0.9 * t + rnd:NextNumber(-0.2, 0.2), 1).Unit, rnd:NextNumber(1.5, 2.5), 0.46, 1.3})
		end end
		return l, corte, limbos
	end
	-- ═════ Dientes, ojos y cola ═════
	function O.dientes()
		local P = T.pieza()
		local arriba = {}
		local function d(ab, x, z, alto, r)
			local s, y = ab and 1 or -1, ab and 31.95 or O.labio(z) + 0.4
			P.par({V(x, y, z), V(x + 0.05, y + s * alto * 0.4, z - 0.05), V(x + 0.05, y + s * alto * 0.75, z), V(x, y + s * alto, z + 0.2)}, function(t) return r * (1 - t ^ 1.7) end,
				function(t) return C3(0.86, 0.84, 0.80):Lerp(C3(1, 1, 0.98), t) end, {lados = 7, anillos = 5, ref = V(0, 0, 1)})
			for i = #arriba + 1, #P.v do arriba[i] = not ab end
		end
		d(false, 1.72, larga(-8.2), 2.0, 0.56) d(true, 1.42, larga(-7.75), 1.9, 0.5)
		for i = 0, 1 do d(false, 0.36 + i * 0.66, larga(-9.1 + i * 0.22), 1.15, 0.33) d(true, 0.3 + i * 0.56, larga(-8.55 + i * 0.2), 0.95, 0.28) end
		for i = 0, 4 do local k = i % 2 == 0 and 1.35 or 1 if i < 4 then d(false, 1.98 + i * 0.05, larga(-7.2 + i * 0.86), 1.35 * k ^ 0.6 + 0.12 * i, 0.47) end d(true, 1.62 + i * 0.06, larga(-6.75 + i * 0.86), (1.05 - i * 0.08) * k, 0.41) end
		local em, c0, tam, tris = P.fin()
		return em, c0, tam, tris, arriba
	end
	function O.ojos()
		return T.volumen(function(x, y, z) x = abs(x) return ell(x, y - 0.42 * (x - 2.0), z, 2.05, 36.2, -4.75, 1.0, 0.5, 0.62) end, V(-3.5, 35, -5.8), V(3.5, 37.6, -3.7), 0.15, function() return C3(1, 1, 1) end)
	end
	O.COLA, O.NCOLA = 30, 10
	O.C = {}
	for i = 0, O.NCOLA do O.C["C" .. i] = V(0, 0, O.COLA * i / O.NCOLA) end
	function O.cola(rnd)
		local P = T.pieza()
		local L = O.COLA
		local r = function(t) return 1.25 - 0.45 * t + 0.35 * paso(0.8, 0.93, t) - 1.1 * paso(0.95, 1, t) end
		P.tubo({V(0, 0, 0), V(0, 0, L / 3), V(0, 0, L * 2 / 3), V(0, 0, L)}, r, function() return PELO end, {lados = 9, anillos = 40, ref = V(0, 1, 0)})
		local sitio = {}
		for i = 1, #P.v do sitio[i] = P.v[i][1] end
		for i = 1, 190 do
			local t = (i - rnd:NextNumber()) / 190
			local g = rnd:NextNumber(0, 2 * pi)
			local d = V(cos(g), sin(g), 0)
			local p = V(0, 0, L * t) + d * r(t) * 0.9
			local lar = t > 0.88 and 2.6 or 1.7
			P.tubo({p, p + d * 0.5 + V(0, 0, lar * 0.3), p + d * 0.55 + V(0, 0, lar * 0.7), p + d * 0.25 + V(0, 0, lar)}, function(k) return 0.5 * (1 - k ^ 1.6) end,
				function(k) return PELO:Lerp(PELO2, 0.7 * k) end, {lados = 3, anillos = 3, plano = 0.4, ref = d})
			for k = #sitio + 1, #P.v do sitio[k] = p end
		end
		local em, c0, tam, tris = P.fin()
		return em, c0, tam, tris, sitio
	end
	function O.pesoCola(p)
		local q = clamp(p.Z / O.COLA * O.NCOLA, 0, O.NCOLA)
		local a = min(math.floor(q), O.NCOLA - 1)
		return {["C" .. a] = 1 - (q - a) + 0.001, ["C" .. a + 1] = q - a + 0.001}
	end
	-- ═════ Todas las piezas: {nombre, malla, centro, triángulos} ═════
	function O.todo(solo)
		local sal = {}
		local function add(n, f)
			if solo and not solo[n] then return end
			local t0 = os.clock()
			local em, c0, tris = f()
			table.insert(sal, {n, em, c0, tris, os.clock() - t0})
		end
		local cab = function() return {Cabeza = 1} end
		add("Cuerpo", function() local em, c0, _, t = T.volumen(O.cuerpo, V(-20, -0.5, -10), V(20, 36, 11), 0.7, O.colorPelo) O.huesos(em, c0, O.pesos) return em, c0, t end)
		add("Piel", function() local em, c0, _, t = T.volumen(O.piel, V(-21.5, -0.8, -8), V(21.5, 17, 5), 0.42, O.colorPiel) O.huesos(em, c0, O.pesos) return em, c0, t end)
		add("Craneo", function() local em, c0, _, t = T.volumen(O.craneo, V(-7, 27, -7.6), V(7, 42.4, 6.4), 0.42, O.colorPelo) O.huesos(em, c0, cab) return em, c0, t end)
		add("Cara", function() local em, c0, _, t = T.volumen(O.cara, V(-8, 31.2, -11.8), V(8, 40.6, 3), 0.27, O.colorCara) O.huesos(em, c0, cab) return em, c0, t end)
		add("Mandibula", function() local em, c0, _, t = T.volumen(O.mandibula, V(-4.8, 28.4, -11), V(4.8, 34.8, 0), 0.25, O.colorMandibula) O.huesos(em, c0, function() return {Mandibula = 1} end) return em, c0, t end)
		-- garganta y mejillas: une las dos mandíbulas y se estira al abrir
		add("Boca", function()
			local em, c0, _, t = T.volumen(function(x, y, z) x = abs(x) return smin(ell(x, y, z, 0, 32.4, -3.4, 2.5, 1.8, 1.9), ell(x, y, z, 1.9, 32.4, -3.9, 0.6, 1.3, 1.6), 0.4) end, V(-3.6, 30, -6), V(3.6, 34.8, -1), 0.3, function(p, n, ao)
				return sombra(ROJO, 0.35 + 0.5 * paso(-2.5, -4.8, p.Z))
			end)
			O.huesos(em, c0, function(p) local k = paso(31.3, 33.5, p.Y) return {Cabeza = k + 0.001, Mandibula = 1.001 - k} end)
			return em, c0, t
		end)
		add("Dientes", function() local em, c0, _, t, ar = O.dientes() O.huesos(em, c0, function(_, i) return {[ar[i] and "Cabeza" or "Mandibula"] = 1} end) return em, c0, t end)
		add("Ojos", function() local em, c0, _, t = O.ojos() O.huesos(em, c0, cab) return em, c0, t end)
		local lista, corte, limbos = O.siembra(Random.new(11))
		for k, nombre in {"PelajeA", "PelajeB", "Melena"} do add(nombre, function()
			local em, c0, _, t, raiz = O.mechones(table.move(lista, ({1, limbos + 1, corte + 1})[k], ({limbos, corte, #lista})[k], 1, {}))
			O.huesos(em, c0, function(p) if p.Y > 32.4 and abs(p.X) < 6 then return {Cabeza = 1} end return O.pesos(p) end, function(i) return raiz[i] end)
			return em, c0, t
		end) end
		add("Cola", function() local em, c0, _, t, sitio = O.cola(Random.new(5)) O.huesos(em, c0, O.pesoCola, function(i) return sitio[i] end) return em, c0, t end)
		return sal
	end
	return O
end
