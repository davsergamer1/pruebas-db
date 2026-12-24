-- RecetasRasgos (solo para Studio): formas de los rasgos de cada raza, para TallerMallas. Nombre: <raza>_<campo>_<opción>[_b]
-- rol = de qué color va: piel, oscuro (piel más oscura), hueso (cuernos), gema
return function(T)
	local V, sin, cos, pi = Vector3.new, math.sin, math.cos, math.pi
	local R = {}
	local function nueva(nombre, celda, rol, simetrico, k)
		local l = {}
		table.insert(R, {nombre, l, {celda = celda * 1.36, rol = rol, simetrico = simetrico, k = k}})
		return l
	end
	local l
	-- ═════ NAMEKIANO: antenas ═════
	local function antena(l, pts, r0, r1, o) T.tubo(l, pts, r0, r1, o) T.elip(l, pts[1] - V(0, 0.02, -0.03), V(0.12, 0.09, 0.12)) end
	l = nueva("namekiano_rasgo_1", 0.026, "oscuro", true)
	antena(l, {V(0.2, 0.5, -0.42), V(0.24, 0.92, -0.58), V(0.3, 1.08, -0.86), V(0.32, 0.86, -1.08)}, 0.066, 0.05, {hinchado = 0.085, anillos = 5, relieve = 0.07})
	l = nueva("namekiano_rasgo_2", 0.03, "oscuro", true) -- largas
	antena(l, {V(0.2, 0.5, -0.42), V(0.22, 1.35, -0.42), V(0.46, 1.75, -0.95), V(0.58, 1.12, -1.5)}, 0.07, 0.045, {hinchado = 0.085, anillos = 9, relieve = 0.07})
	l = nueva("namekiano_rasgo_3", 0.026, "oscuro", true) -- cortas y gruesas
	antena(l, {V(0.2, 0.5, -0.42), V(0.21, 0.72, -0.48), V(0.23, 0.82, -0.56), V(0.25, 0.86, -0.7)}, 0.088, 0.08, {hinchado = 0.11})
	l = nueva("namekiano_rasgo_4", 0.03, "oscuro", true) -- hacia atrás
	antena(l, {V(0.2, 0.5, -0.4), V(0.24, 1.15, -0.62), V(0.5, 1.5, 0.1), V(0.72, 1.05, 0.95)}, 0.075, 0.035, {anillos = 9, relieve = 0.07})
	l = nueva("namekiano_rasgo_5", 0.026, "oscuro", true) -- en espiral
	antena(l, {V(0.2, 0.5, -0.42), V(0.24, 0.85, -0.46), V(0.3, 1.0, -0.5), V(0.34, 1.05, -0.62)}, 0.064, 0.056)
	T.curva(l, function(t)
		local a, r = pi / 2 - t * pi * 3.2, 0.25 * (1 - t * 0.72)
		return V(0.34 + t * 0.12, 0.8 + sin(a) * r, -0.62 - cos(a) * r)
	end, 0.056, 0.036, 34)
	l = nueva("namekiano_rasgo_6", 0.026, "oscuro", true) -- cuatro
	antena(l, {V(0.16, 0.52, -0.42), V(0.18, 0.98, -0.55), V(0.2, 1.2, -0.85), V(0.2, 1.0, -1.12)}, 0.062, 0.046, {hinchado = 0.078})
	antena(l, {V(0.42, 0.44, -0.3), V(0.55, 0.72, -0.42), V(0.68, 0.84, -0.62), V(0.72, 0.7, -0.82)}, 0.055, 0.042, {hinchado = 0.068})
	l = nueva("namekiano_rasgo_7", 0.028, "oscuro", true) -- rectas de guerrero
	antena(l, {V(0.2, 0.48, -0.4), V(0.26, 0.9, -0.5), V(0.36, 1.25, -0.5), V(0.52, 1.72, -0.3)}, 0.1, 0.018, {anillos = 7, relieve = 0.06})
	l = nueva("namekiano_rasgo_8", 0.026, "oscuro", false) -- veterano: una partida
	antena(l, {V(0.2, 0.5, -0.42), V(0.24, 0.92, -0.58), V(0.3, 1.08, -0.86), V(0.32, 0.86, -1.08)}, 0.068, 0.05, {hinchado = 0.085, anillos = 5, relieve = 0.07})
	antena(l, {V(-0.2, 0.5, -0.42), V(-0.21, 0.62, -0.46), V(-0.22, 0.7, -0.5), V(-0.24, 0.78, -0.55)}, 0.068, 0.058)
	l = nueva("namekiano_rasgo_9", 0.028, "oscuro", true) -- con bulbo
	antena(l, {V(0.2, 0.5, -0.42), V(0.24, 1.0, -0.5), V(0.36, 1.2, -0.68), V(0.42, 1.08, -0.92)}, 0.055, 0.045)
	T.elip(l, V(0.43, 1.0, -1.0), V(0.15, 0.17, 0.17))
	-- cabezas
	l = nueva("namekiano_craneo_2", 0.05, "piel", true, 0.2) -- alta
	T.elip(l, V(0, 0.42, 0.05), V(0.6, 0.5, 0.59)) T.elip(l, V(0, 0.85, 0.14), V(0.5, 0.52, 0.5))
	l = nueva("namekiano_craneo_3", 0.036, "piel", true, 0.08) -- crestas
	T.elip(l, V(0, 0.4, 0.06), V(0.6, 0.38, 0.59))
	T.tubo(l, {V(0, 0.55, -0.44), V(0, 1.05, -0.3), V(0, 1.05, 0.6), V(0, 0.2, 0.72)}, 0.1, 0.08)
	T.tubo(l, {V(0.3, 0.52, -0.38), V(0.36, 0.95, -0.2), V(0.36, 0.95, 0.5), V(0.3, 0.2, 0.62)}, 0.075, 0.06)
	l = nueva("namekiano_craneo_4", 0.044, "piel", true, 0.1) -- sabio: frente ancha con pliegues
	T.elip(l, V(0, 0.55, 0.06), V(0.74, 0.52, 0.64))
	for i = 0, 2 do T.tubo(l, {V(0, 0.5 + i * 0.15, -0.57 + i * 0.05), V(0.25, 0.53 + i * 0.15, -0.58 + i * 0.05), V(0.45, 0.5 + i * 0.15, -0.44 + i * 0.05), V(0.6, 0.42 + i * 0.15, -0.24 + i * 0.05)}, 0.05, 0.02) end
	l = nueva("namekiano_craneo_5", 0.05, "piel", true, 0.22) -- nuca larga
	T.elip(l, V(0, 0.38, 0.1), V(0.6, 0.42, 0.58)) T.tramo(l, V(0, 0.42, 0.35), V(0, 0.62, 0.95), 0.46, 0.27)
	l = nueva("namekiano_craneo_6", 0.036, "piel", true, 0.1) -- ceño marcado
	T.elip(l, V(0, 0.42, 0.08), V(0.6, 0.36, 0.57))
	T.tubo(l, {V(0, 0.36, -0.6), V(0.18, 0.36, -0.68), V(0.42, 0.44, -0.58), V(0.62, 0.52, -0.22)}, 0.085, 0.07)
	T.tubo(l, {V(0, 0.36, -0.56), V(0, 0.8, -0.55), V(0, 0.95, -0.1), V(0, 0.7, 0.4)}, 0.09, 0.05)
	-- orejas
	local function oreja(nombre, pts, r0, pl, extra)
		local l = nueva(nombre, 0.028, "piel", true, 0.06)
		T.tubo(l, pts, r0, 0.012, {plano = pl or 2, vientre = 0.35})
		if extra then T.tubo(l, extra, r0 * 0.7, 0.012, {plano = pl or 2, vientre = 0.3}) end
		-- pabellón: el hueco de dentro, más oscuro
		local d = nueva(nombre .. "_b", 0.026, "oscuro", true, 0.04)
		local s = V(0, 0, -r0 * 0.36)
		T.tubo(d, {pts[1]:Lerp(pts[2], 0.6) + s, pts[2] + s, pts[3] + s, pts[3]:Lerp(pts[4], 0.35) + s}, r0 * 0.5, 0.012, {plano = pl or 2, vientre = 0.3})
	end
	oreja("namekiano_marca_1", {V(0.54, -0.06, 0), V(0.78, 0, 0.04), V(0.94, 0.2, 0.12), V(1.06, 0.52, 0.22)}, 0.17)
	oreja("namekiano_marca_2", {V(0.54, -0.04, 0), V(0.9, 0.06, 0.1), V(1.25, 0.32, 0.34), V(1.55, 0.78, 0.62)}, 0.18)
	oreja("namekiano_marca_3", {V(0.56, -0.02, 0), V(0.68, 0, 0), V(0.76, 0.1, 0.03), V(0.82, 0.26, 0.06)}, 0.19)
	oreja("namekiano_marca_4", {V(0.54, 0.06, 0), V(0.85, 0.12, 0.04), V(1.1, -0.05, 0.1), V(1.22, -0.42, 0.14)}, 0.17)
	oreja("namekiano_marca_5", {V(0.54, 0, 0), V(0.8, 0.1, 0.04), V(0.98, 0.34, 0.12), V(1.08, 0.7, 0.2)}, 0.16, 2, {V(0.56, -0.12, 0.02), V(0.8, -0.14, 0.08), V(0.98, -0.06, 0.16), V(1.16, 0.12, 0.26)})

	-- ═════ MAJIN: tentáculos ═════
	local function tent(l, pts, r0, r1, an) T.tubo(l, pts, r0, r1, {anillos = an, relieve = 0.035}) T.elip(l, V(pts[1].X, 0.46, pts[1].Z), V(r0 * 1.45, 0.2, r0 * 1.45)) end
	l = nueva("majin_rasgo_1", 0.05, "piel", false, 0.12)
	tent(l, {V(0, 0.42, 0.05), V(0, 1.35, 0), V(0, 1.6, 0.95), V(0, 0.55, 1.4)}, 0.36, 0.08)
	l = nueva("majin_rasgo_2", 0.045, "piel", false, 0.12)
	tent(l, {V(0, 0.42, 0.05), V(0, 0.95, 0), V(0, 1.22, 0.25), V(0, 1.02, 0.66)}, 0.36, 0.15)
	l = nueva("majin_rasgo_3", 0.055, "piel", false, 0.12)
	tent(l, {V(0, 0.42, 0), V(0, 2.0, -0.15), V(0.1, 1.9, 1.75), V(0.05, -0.7, 1.35)}, 0.37, 0.08, 7)
	l = nueva("majin_rasgo_4", 0.045, "piel", true, 0.1)
	tent(l, {V(0.28, 0.4, 0.05), V(0.36, 1.25, -0.1), V(0.85, 1.55, 0.35), V(1.15, 0.7, 0.85)}, 0.25, 0.06)
	l = nueva("majin_rasgo_5", 0.045, "piel", true, 0.1) -- corona de tres
	tent(l, {V(0, 0.42, 0), V(0, 1.2, -0.1), V(0, 1.6, 0.35), V(0, 1.35, 0.95)}, 0.27, 0.06)
	tent(l, {V(0.34, 0.38, 0.06), V(0.55, 0.95, 0), V(0.95, 1.15, 0.3), V(1.1, 0.75, 0.7)}, 0.2, 0.05)
	l = nueva("majin_rasgo_6", 0.045, "piel", false, 0.1) -- caracola
	tent(l, {V(0, 0.42, 0), V(0, 0.95, -0.05), V(0, 1.35, 0), V(0, 1.72, 0.2)}, 0.36, 0.22)
	T.curva(l, function(t)
		local a, r = pi * 0.82 - t * pi * 2.5, 0.46 * (1 - t * 0.75)
		return V(0, 1.4 + sin(a) * r, 0.52 + cos(a) * r)
	end, 0.22, 0.06, 34)
	l = nueva("majin_rasgo_7", 0.045, "piel", false, 0.12) -- al frente
	tent(l, {V(0, 0.42, 0.05), V(0, 1.4, 0.25), V(0, 1.75, -0.7), V(0, 1.02, -1.3)}, 0.35, 0.09)
	l = nueva("majin_rasgo_8", 0.05, "piel", true, 0.12) -- melena
	tent(l, {V(0, 0.42, 0.1), V(0, 1.2, 0.1), V(0, 1.3, 1.0), V(0, 0.1, 1.2)}, 0.27, 0.07)
	tent(l, {V(0.3, 0.42, 0.1), V(0.4, 1.0, 0.1), V(0.6, 1.0, 0.9), V(0.55, -0.15, 1.05)}, 0.22, 0.06)
	tent(l, {V(0.46, 0.34, 0.1), V(0.8, 0.7, 0.1), V(1.05, 0.5, 0.65), V(0.95, -0.4, 0.75)}, 0.18, 0.05)
	-- cabezas
	l = nueva("majin_craneo_2", 0.05, "piel", true, 0.25) -- en punta
	T.elip(l, V(0, 0.36, 0.04), V(0.61, 0.4, 0.6)) T.tramo(l, V(0, 0.45, 0.05), V(0, 1.0, 0.12), 0.45, 0.24)
	l = nueva("majin_craneo_3", 0.055, "piel", true, 0.2) -- redonda
	T.elip(l, V(0, 0.42, 0.12), V(0.78, 0.6, 0.72)) T.elip(l, V(0.35, -0.12, 0.2), V(0.42, 0.42, 0.44))
	l = nueva("majin_craneo_4", 0.045, "piel", true, 0.1) -- con bultos
	T.elip(l, V(0, 0.38, 0.05), V(0.61, 0.38, 0.6))
	for _, q in ipairs({{0.26, 0.72, -0.22, 0.17}, {0.5, 0.5, 0.1, 0.17}, {0.24, 0.72, 0.32, 0.18}, {0, 0.72, 0.62, 0.17}, {0.4, 0.36, 0.5, 0.17}}) do T.elip(l, V(q[1], q[2], q[3]), V(1, 1, 1) * q[4]) end
	l = nueva("majin_craneo_5", 0.045, "piel", true, 0.12) -- cresta
	T.elip(l, V(0, 0.38, 0.05), V(0.6, 0.36, 0.59))
	for i = 0, 4 do local a = i / 4 T.tramo(l, V(0, 0.55 - a * a * 0.35, -0.3 + a * 0.95), V(0, 1.0 - a * a * 0.55 + sin(a * pi) * 0.12, -0.22 + a * 1.15), 0.14, 0.05) end
	l = nueva("majin_craneo_6", 0.05, "piel", true, 0.2) -- ancha
	T.elip(l, V(0, 0.36, 0.06), V(0.6, 0.38, 0.58)) T.elip(l, V(0.32, 0.36, 0.1), V(0.42, 0.34, 0.44))
	-- detalles
	l = nueva("majin_marca_1", 0.024, "oscuro", true, 0.01) -- poros a los lados
	for i = -1, 1 do T.elip(l, V(0.6, 0.06 + i * 0.17, 0.05 + (i == 0 and -0.12 or 0.04)), V(0.045, 0.07, 0.07)) end
	l = nueva("majin_marca_2", 0.028, "piel", true, 0.06) -- orejas
	T.tubo(l, {V(0.54, 0, 0), V(0.76, 0.06, 0.02), V(0.9, 0.24, 0.08), V(0.98, 0.55, 0.16)}, 0.17, 0.02, {plano = 2, vientre = 0.4})
	l = nueva("majin_marca_3", 0.03, "piel", true, 0.05) -- aletas
	for i = -1, 1 do T.tubo(l, {V(0.55, 0.02 + i * 0.12, 0), V(0.75, 0.04 + i * 0.2, 0.08), V(0.95, 0.08 + i * 0.3, 0.22), V(1.12, 0.12 + i * 0.42, 0.42)}, 0.11, 0.02) end
	T.elip(l, V(0.76, 0.06, 0.14), V(0.26, 0.26, 0.05))
	l = nueva("majin_marca_4", 0.026, "oscuro", true, 0.03) -- púas
	for i = -1, 1 do T.tramo(l, V(0.56, 0.02 + i * 0.2, 0.06), V(0.84, 0.06 + i * 0.28, 0.2), 0.085, 0.012) end

	-- ═════ RAZA DEL FRÍO: cuernos ═════
	local function cuerno(l, pts, r0, an, r1) T.tubo(l, pts, r0, r1 or 0.014, {anillos = an or 6, relieve = 0.05}) T.elip(l, pts[1]:Lerp(pts[2], 0.12), V(1, 1, 1) * r0 * 1.2) end
	l = nueva("frio_rasgo_1", 0.032, "hueso", true)
	cuerno(l, {V(0.5, 0.25, 0), V(1.0, 0.26, 0), V(1.18, 0.68, 0), V(1.0, 1.18, -0.1)}, 0.18)
	l = nueva("frio_rasgo_2", 0.034, "hueso", true) -- largos a los lados
	cuerno(l, {V(0.5, 0.26, 0), V(1.1, 0.3, 0.05), V(1.6, 0.42, 0.05), V(2.0, 0.8, -0.05)}, 0.18, 9)
	l = nueva("frio_rasgo_3", 0.032, "hueso", true) -- al frente
	cuerno(l, {V(0.48, 0.34, 0.02), V(1.05, 0.5, 0.1), V(1.2, 0.72, -0.5), V(0.82, 0.86, -1.12)}, 0.18, 7)
	l = nueva("frio_rasgo_4", 0.034, "hueso", true) -- hacia atrás
	cuerno(l, {V(0.36, 0.44, -0.2), V(0.55, 1.05, -0.2), V(0.75, 1.15, 0.7), V(0.82, 0.8, 1.35)}, 0.17, 9)
	l = nueva("frio_rasgo_5", 0.032, "hueso", true) -- cuatro
	cuerno(l, {V(0.5, 0.36, 0), V(0.9, 0.5, 0), V(1.05, 0.9, 0), V(0.92, 1.3, -0.05)}, 0.15)
	cuerno(l, {V(0.52, -0.02, 0.05), V(0.85, -0.04, 0.05), V(1.05, 0.1, 0), V(1.18, 0.38, -0.1)}, 0.12, 5)
	l = nueva("frio_rasgo_6", 0.032, "hueso", true) -- corona de puntas
	for i = 0, 3 do local a = i * pi / 3.4 + 0.25 local s, c = sin(a), -cos(a) cuerno(l, {V(s * 0.46, 0.42, c * 0.46), V(s * 0.6, 0.62, c * 0.6), V(s * 0.68, 0.85, c * 0.68), V(s * 0.66, 1.12 - i * 0.04, c * 0.66)}, 0.105, 3) end
	l = nueva("frio_rasgo_7", 0.034, "hueso", true) -- rey: tres
	cuerno(l, {V(0, 0.52, -0.3), V(0, 0.95, -0.55), V(0, 1.4, -0.5), V(0, 1.75, -0.15)}, 0.15, 7)
	cuerno(l, {V(0.46, 0.32, 0), V(0.95, 0.4, 0.05), V(1.12, 0.85, 0.1), V(1.0, 1.35, 0.1)}, 0.16, 6)
	-- cabezas
	l = nueva("frio_craneo_2", 0.055, "piel", true, 0.25) -- alargada hacia atrás
	T.elip(l, V(0, 0.36, 0.1), V(0.6, 0.38, 0.6)) T.tramo(l, V(0, 0.42, 0.3), V(0, 0.72, 1.35), 0.44, 0.24)
	l = nueva("frio_craneo_3", 0.04, "piel", true, 0.08) -- casco con aletas
	T.elip(l, V(0, 0.38, 0.08), V(0.63, 0.4, 0.6))
	T.tubo(l, {V(0.5, 0.4, -0.3), V(0.72, 0.7, 0), V(0.72, 0.85, 0.5), V(0.6, 0.95, 1.0)}, 0.12, 0.03)
	T.tubo(l, {V(0, 0.6, -0.3), V(0, 0.92, 0), V(0, 0.95, 0.5), V(0, 0.8, 1.0)}, 0.12, 0.03)
	l = nueva("frio_craneo_4", 0.045, "piel", true, 0.1) -- mandíbula ósea
	T.elip(l, V(0, 0.38, 0.06), V(0.61, 0.36, 0.6))
	T.tubo(l, {V(0.56, 0.42, 0.05), V(0.74, 0.1, 0), V(0.7, -0.35, -0.15), V(0.34, -0.56, -0.5)}, 0.13, 0.07)
	l = nueva("frio_craneo_5", 0.05, "piel", true, 0.2) -- cúpula
	T.elip(l, V(0, 0.5, 0.08), V(0.63, 0.55, 0.62)) T.elip(l, V(0, 0.78, 0.2), V(0.5, 0.42, 0.52))
	l = nueva("frio_craneo_6", 0.045, "piel", true, 0.08) -- placas en la nuca
	T.elip(l, V(0, 0.38, 0.06), V(0.61, 0.38, 0.6))
	for i = 0, 3 do T.elip(l, V(0, 0.62 - i * 0.24, 0.42 + sin((i + 0.6) / 4 * pi) * 0.22), V(0.42 - i * 0.05, 0.13, 0.3)) end
	-- gemas: brillan aparte, rol gema
	l = nueva("frio_marca_1", 0.036, "gema", false, 0.02)
	T.elip(l, V(0, 0.52, -0.3), V(0.3, 0.22, 0.32))
	l = nueva("frio_marca_2", 0.045, "gema", false, 0.02) -- cúpula entera
	T.elip(l, V(0, 0.5, 0.02), V(0.5, 0.36, 0.56))
	l = nueva("frio_marca_3", 0.032, "gema", true, 0.01) -- tres
	T.elip(l, V(0, 0.52, -0.4), V(0.17, 0.2, 0.2)) T.elip(l, V(0.36, 0.5, -0.24), V(0.13, 0.16, 0.18))
	l = nueva("frio_marca_4", 0.03, "gema", true, 0.01) -- mejillas
	T.elip(l, V(0.56, -0.12, -0.2), V(0.1, 0.17, 0.15))
	-- diadema de placas que abraza la gema
	l = nueva("frio_marca_1_b", 0.03, "hueso", false, 0.03)
	T.curva(l, function(t) local a = t * 2 * pi return V(cos(a) * 0.31, 0.52 + sin(a) * 0.17, -0.38 - sin(a) * -0.16) end, 0.045, 0.045, 28)

	-- ═════ SAIYAJIN: cola enrollada en la cintura (espacio del torso) ═════
	l = nueva("saiyajin_rasgo_2", 0.05, "piel", false, 0.03)
	T.curva(l, function(t)
		local a = pi / 2 + t * 2 * pi * 1.12
		local c, s = cos(a), sin(a)
		local n = (math.abs(c) ^ 5 + math.abs(s) ^ 5) ^ (-1 / 5) -- vuelta casi rectangular, como el torso
		return V(c * n * 1.07, -0.82 + sin(t * 9) * 0.03 + t * 0.12, s * n * 0.6)
	end, 0.15, 0.085, 64)
	return R
end
