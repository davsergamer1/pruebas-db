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
		d = smin(d, ell(x, y, z, 0, 18.7, -0.3, 8.7, 7.0, 7.7), 2.2) -- barriga redonda
		d = smin(d, ell(x, y, z, 0, 25.3, 1.2, 9.4, 6.4, 6.6), 2.0)
		d = smin(d, ell(x, y, z, 5.6, 23.4, 3.0, 4.2, 5.8, 3.8), 1.6) -- dorsales
		d = smin(d, ell(x, y, z, 3.6, 26.2, -3.3, 5.2, 3.2, 3.2), 1.5) -- pecho, de una pieza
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
	function O.craneo(x, y, z) -- alto y plano por arriba, ceño de pelo y patillas que cuelgan junto a la mandíbula
		x = abs(x)
		local d = ell(x, y, z, 0, 36.0, -0.5, 4.0, 5.2, 4.5)
		d = smin(d, ell(x, y, z, 2.0, 38.0, 1.2, 2.2, 2.6, 2.8), 1.2)
		d = smax(d, (y - 39.6 - 0.16 * (z + 0.5)) * 0.98, 0.8)
		d = smin(d, ell(x, y, z, 0, 33.2, 0.6, 4.2, 3.6, 4.0), 1.8)
		d = smax(d, -ell(x, y, z, 0, 33.4, -6.4, 3.3, 3.9, 2.5), 0.6)
		d = smin(d, ell(x, y, z, 0, 38.0, -2.7, 3.7, 1.55, 2.7), 1.2) -- frente de pelo, maciza, que baja hasta los ojos
		d = smin(d, cap(x, y, z, 0.1, 36.95, -5.5, 0.6, 2.9, 37.75, -4.1, 0.85), 1.3)
		d = smin(d, ell(x, y, z, 3.35, 35.0, -2.4, 1.35, 3.6, 2.0), 1.5)
		return smin(d, ell(x, y, z, 3.6, 31.2, -2.7, 1.9, 2.5, 2.2), 1.7) -- patilla
	end
	-- oreja puntiaguda: hoja aplastada que sale hacia arriba, afuera y atrás. Devuelve la hoja y su hueco
	local EA, EB = V(3.7, 34.3, -0.6), V(7.7, 38.7, 1.5)
	local EU = (EB - EA).Unit
	local EN = (V(0.35, 0, -1) - EU * V(0.35, 0, -1):Dot(EU)).Unit
	local EV = EU:Cross(EN)
	local EL = (EB - EA).Magnitude
	local function hoja(q, r, e, w0)
		local u, v, w = q:Dot(EU), q:Dot(EV), q:Dot(EN) - w0
		local t = clamp(u / EL, 0, 1)
		local ancho = r * (1 - t) ^ 0.8 * (0.75 + 1.1 * t) + 0.06
		local du = u - t * EL
		return (sqrt(v * v + (w * e) ^ 2 + du * du) - ancho) * 0.55
	end
	local function oreja(x, y, z)
		local q = V(x, y, z) - EA
		return hoja(q, 1.65, 2.6, 0), hoja(q - EU * 0.25, 1.2, 1.9, 0.62)
	end
	function O.cara(x, y, z)
		x = abs(x)
		local d = ell(x, y, z, 0, 35.2, -2.9, 3.35, 3.2, 2.7)
		-- hocico: hundido en el puente y respingado en la punta
		d = smin(d, cap(x, y, z, 0, 34.3, -4.5, 2.3, 0, 34.0, -8.2, 1.75), 1)
		d = smin(d, cap(x, y, z, 1.55, 33.6, -4.4, 1.5, 1.4, 33.45, -7.8, 1.3), 0.7)
		d = smin(d, cap(x, y, z, 0, 36.0, -5.2, 0.85, 0, 35.2, -6.9, 0.85), 0.8)
		d = smin(d, cap(x, y, z, 0, 35.2, -6.9, 0.85, 0, 35.45, -8.5, 0.95), 0.7)
		d = smin(d, ell(x, y, z, 0, 34.1, -8.5, 2.15, 1.35, 1.1), 0.6)
		d = smin(d, ell(x, y, z, 0, 35.55, -9.0, 1.0, 0.75, 0.75), 0.4) -- nariz
		d = smin(d, ell(x, y, z, 0.92, 35.35, -8.9, 0.62, 0.55, 0.65), 0.3)
		d = smax(d, -cap(x, y, z, 0.62, 35.1, -9.72, 0.12, 1.12, 35.42, -9.4, 0.2), 0.1)
		d = smax(d, -cap(x, y, z, 0, 34.7, -9.9, 0.1, 0, 33.4, -9.75, 0.08), 0.15) -- surco del labio
		d = smin(d, ell(x, y, z, 2.4, 34.1, -4.3, 1.3, 1.6, 1.5), 0.8)
		d = smax(d, -ell(x, y, z, 1.7, 36.0, -5.8, 1.0, 0.85, 1.0), 0.25) -- cuencas
		d = smin(d, cap(x, y, z, 0.85, 36.55, -5.7, 0.26, 2.65, 36.7, -4.75, 0.3), 0.25) -- párpado
		d = smin(d, cap(x, y, z, 0.95, 35.2, -5.95, 0.26, 2.6, 35.35, -4.95, 0.3), 0.25) -- bolsas
		d = smin(d, cap(x, y, z, 1.5, 34.55, -5.95, 0.2, 2.8, 34.75, -5.15, 0.24), 0.25)
		d -= sin(z * 4.6 + y * 1.5) * 0.06 * paso(-8.0, -7.2, z) * paso(-5.4, -6.0, z) * paso(34.3, 35, y)
		d = smax(d, z < -2.6 and 32.5 - y or -9, 0.22)
		d = smax(d, -ell(x, y, z, 0, 32.35, -5.9, 2.05, 1.35, 3.4), 0.25)
		local h, hueco = oreja(x, y, z)
		return smin(d, smax(h, -hueco, 0.12), 0.2)
	end
	function O.mandibula(x, y, z)
		x = abs(x)
		local d = cap(x, y, z, 0, 31.5, -4.2, 1.9, 0, 31.7, -7.6, 1.5)
		d = smin(d, cap(x, y, z, 1.4, 31.85, -4.2, 1.35, 1.2, 31.9, -7.4, 1.1), 0.6)
		d = smin(d, ell(x, y, z, 0, 31.2, -8.0, 1.7, 0.95, 0.9), 0.5)
		d = smin(d, cap(x, y, z, 2.6, 32.9, -2.0, 1.1, 1.9, 31.8, -5.0, 1.0), 0.9)
		d = smin(d, ell(x, y, z, 0, 30.9, -3.4, 2.4, 1.5, 2.5), 0.9)
		d = smax(d, z < -2.6 and y - 32.35 or -9, 0.22)
		d = smax(d, -ell(x, y, z, 0, 32.6, -5.45, 1.88, 1.35, 3.3), 0.22)
		return smin(d, ell(x, y, z, 0, 31.75 + 0.22 * sin((z + 8) * 0.7), -5.3, 1.35, 0.5, 2.7), 0.18) -- lengua
	end
	-- ═════ Colores ═════
	local PELO, PELO2 = C3(0.42, 0.32, 0.255), C3(0.95, 0.76, 0.52)
	local TEZ, TEZ2, ROJO, LENGUA = C3(1, 0.83, 0.64), C3(0.66, 0.46, 0.33), C3(0.46, 0.05, 0.07), C3(1, 0.38, 0.36)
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
		c = c:Lerp(TEZ2, paso(33.2, 32.6, y) * 0.4 + paso(1.15, 0.8, (V(x, y, z) - V(1.7, 36, -5.2)).Magnitude) * 0.6)
		c = c:Lerp(sombra(TEZ2, 0.7), paso(34.9, 35.3, y) * paso(-8.1, -8.6, z) * 0.85) -- nariz oscura
		c = c:Lerp(C3(0.10, 0.05, 0.05), paso(0.42, 0.2, (V(x, y, z) - V(0.88, 35.25, -9.55)).Magnitude))
		if x > 3.6 and z > -3 then
			local _, hueco = oreja(x, y, z)
			c = hueco < 0.1 and sombra(TEZ2, 0.62) or TEZ:Lerp(TEZ2, 0.2)
		end
		if (x / 2.1) ^ 2 + ((z + 5.9) / 3.45) ^ 2 < 1 and y < 33.9 and y > 32.45 and n.Y < 0.3 then return sombra(ROJO, 0.4 + 0.6 * ao) end
		return sombra(c, ao)
	end
	function O.colorMandibula(p, n, ao)
		local x, y, z = abs(p.X), p.Y, p.Z
		if (x / 1.92) ^ 2 + ((z + 5.45) / 3.35) ^ 2 < 1 and y > 31 and n.Y > -0.2 then return sombra(x < 1.4 and y > 31.7 and LENGUA or ROJO, 0.4 + 0.6 * ao) end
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
				if p and (p - c).Magnitude < 10.5 then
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
		for i = 1, 0 do -- marco de la cara (ya no hace falta)
			local g = 0.3 + i / 44 * (pi - 0.6)
			local d = V(cos(g), sin(g), 0)
			pon(V(d.X * 3.6, 36.0 + d.Y * 3.3, -3.6), (d + V(0, 0, -0.5)).Unit, d * 0.7 + V(0, 0, 0.9), 2.2, 0.42)
		end
		return l, corte, limbos
	end
	-- ═════ Dientes, ojos y cola ═════
	function O.dientes()
		local P = T.pieza()
		local arriba = {}
		local function d(ab, x, z, alto, r)
			local s, y = ab and 1 or -1, ab and 31.95 or 32.9
			P.par({V(x, y, z), V(x + 0.05, y + s * alto * 0.4, z - 0.05), V(x + 0.05, y + s * alto * 0.75, z), V(x, y + s * alto, z + 0.2)}, function(t) return r * (1 - t ^ 1.7) end,
				function(t) return C3(0.86, 0.84, 0.80):Lerp(C3(1, 1, 0.98), t) end, {lados = 7, anillos = 5, ref = V(0, 0, 1)})
			for i = #arriba + 1, #P.v do arriba[i] = not ab end
		end
		d(false, 1.68, -8.45, 1.9, 0.44) d(true, 1.34, -8.0, 1.75, 0.4)
		for i = 0, 2 do d(false, 0.22 + i * 0.44, -9.18 + i * i * 0.07, 0.95, 0.25) d(true, 0.18 + i * 0.36, -8.62 + i * i * 0.07, 0.85, 0.22) end
		for i = 0, 6 do d(false, 1.96 + i * 0.025, -7.72 + i * 0.66, 1.05 - i * 0.05, 0.31) d(true, 1.58 + i * 0.04, -7.3 + i * 0.66, 0.95 - i * 0.05, 0.29) end
		local em, c0, tam, tris = P.fin()
		return em, c0, tam, tris, arriba
	end
	function O.ojos()
		return T.volumen(function(x, y, z) return ell(abs(x), y, z, 1.72, 35.95, -5.0, 0.7, 0.52, 0.66) end, V(-3, 35, -6.6), V(3, 37.2, -4.4), 0.16, function() return C3(1, 1, 1) end)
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
		add("Craneo", function() local em, c0, _, t = T.volumen(O.craneo, V(-6.2, 28, -7.6), V(6.2, 42, 6), 0.42, O.colorPelo) O.huesos(em, c0, cab) return em, c0, t end)
		add("Cara", function() local em, c0, _, t = T.volumen(O.cara, V(-8.6, 31.2, -10.6), V(8.6, 40, 2.8), 0.27, O.colorCara) O.huesos(em, c0, cab) return em, c0, t end)
		add("Mandibula", function() local em, c0, _, t = T.volumen(O.mandibula, V(-4.8, 28.6, -9.8), V(4.8, 34.6, 0), 0.27, O.colorMandibula) O.huesos(em, c0, function() return {Mandibula = 1} end) return em, c0, t end)
		-- garganta y mejillas: une las dos mandíbulas y se estira al abrir
		add("Boca", function()
			local em, c0, _, t = T.volumen(function(x, y, z) x = abs(x) return smin(ell(x, y, z, 0, 32.4, -3.4, 2.5, 1.8, 1.9), ell(x, y, z, 2.3, 32.4, -4.0, 0.55, 1.3, 1.7), 0.4) end, V(-3.6, 30, -6), V(3.6, 34.8, -1), 0.3, function(p, n, ao)
				return abs(p.X) < 2.15 and sombra(ROJO, 0.45 + 0.55 * paso(-2.5, -4.6, p.Z)) or sombra(TEZ:Lerp(TEZ2, 0.5), ao)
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
