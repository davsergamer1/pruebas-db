--[[
AnimadorGuerrero (ModuleScript)
Mueve a un guerrero R6 anclado sin animaciones del catálogo: cada articulación es un muelle que toma impulso,
se pasa un poco y se asienta. Lo usan el menú principal, el menú de la M y el creador de personaje.

  local A = Animador.nuevo(modelo, {sonar = f(nombre), golpe = f(fuerza)})
  A.poner(pose, prisa)     pose de fondo
  A.hacer(nombre)          gesto suelto: poder, kame, victoria, combo, cuello, reto
  A.grupo                  de qué lista salen los gestos espontáneos (nil = ninguno)
  A.miraX, A.miraY         hacia dónde mira, en grados
  A.brio                   cuánto se mece (1 = normal)
  A.mover(dt, t)           en cada fotograma; devuelve cuánto subir la raíz para que los pies toquen el suelo
  A.parar()
]]
local V, CFA = Vector3.new, CFrame.Angles
local Animador = {}

local POSE = {
	guardia  = {bd = {42, 20, 0}, bi = {76, 2, 0}, torso = {9, -34, 3}, cab = {2, -4, -4}, cuerpo = {0.05, 0, 0}, pd = {0.95, 0, 0.75}, pi = {-0.7, 0, -0.7}},
	erguido  = {bd = {-8, 10, 0}, bi = {4, 7, 0}, torso = {-3, 14, -2}, cab = {-3, 2, 3}, cuerpo = {0.12, 0, 0}, pd = {0.62, 0, 0.1}, pi = {-0.75, 0, -0.18}},
	carga    = {bd = {-14, 36, 0}, bi = {-14, 36, 0}, torso = {13, 0, 0}, cab = {-6, 0, 0}, cuerpo = {0, 0, 0}, pd = {1.15, 0, 0.1}, pi = {-1.15, 0, 0.1}},
	abatido  = {bd = {10, -1, 0}, bi = {13, 0, 0}, torso = {13, 8, 3}, cab = {40, 6, 7}, cuerpo = {-0.08, 0, 0}, pd = {0.5, 0, 0.12}, pi = {-0.55, 0, -0.05}},
	agachado = {bd = {-62, 22, 0}, bi = {-55, 24, 0}, torso = {38, 6, 0}, cab = {8, 0, 0}, cuerpo = {0, 0, 0.1}, pd = {1.25, 0, 0.7}, pi = {-1.2, 0, -0.75}},
	aterriza = {bd = {30, 12, 0}, bi = {-70, 40, 0}, torso = {46, -14, 8}, cab = {16, 0, 0}, cuerpo = {0, 0, 0}, pd = {1.3, 0, 0.9}, pi = {-1.15, 0, -0.95}},
	cayendo  = {bd = {-30, 70, 0}, bi = {-20, 78, 0}, torso = {14, -10, 0}, cab = {24, 0, 0}, cuerpo = {0, 0, 0}, pd = {0.75, 0.5, 0.9}, pi = {-0.6, 0.3, -0.5}},
	vuelo    = {bd = {176, 3, 0}, bi = {-22, 14, 0}, torso = {-9, 24, 0}, cab = {-34, 0, 0}, cuerpo = {0, 0, 0}, pd = {0.5, 0, 0.75}, pi = {-0.45, 0, 0.2}},
	flota    = {bd = {-6, 26, 0}, bi = {4, 22, 0}, torso = {-4, 10, 0}, cab = {-4, 0, 0}, cuerpo = {0, 0, 0}, pd = {0.5, 0.2, 0.5}, pi = {-0.5, 0, 0.1}},
}
-- gestos: pasos {segundos, rapidez, lo que cambia de la pose, sonido, sacudida}. Entre uno y otro, el guerrero vuelve a su pose.
local GESTOS = {
	inicio = {
		{ -- directo, cruzado y patada alta
			{0.24, 1.5, {torso = {12, -58, 5}, bd = {-28, 34, 0}, bi = {60, 14, 0}, cuerpo = {0.1, 0, 0.15}}},
			{0.17, 3, {torso = {8, -66, 0}, bi = {97, -8, 0}, bd = {24, 26, 0}, cuerpo = {0, 0, -0.25}, pi = {-0.6, 0, -1.05}}, "aire", 0.12},
			{0.14, 2, {torso = {10, -30, 2}, bi = {48, 16, 0}, bd = {-20, 30, 0}, pi = {-0.6, 0, -1.05}}},
			{0.3, 3, {torso = {14, 44, -4}, bd = {99, -10, 0}, bi = {18, 34, 0}, cuerpo = {0, 0, -0.35}, pi = {-0.6, 0, -1.05}, pd = {0.9, 0, 0.95}}, "aire", 0.25},
			{0.26, 1.7, {torso = {4, -24, 6}, bd = {10, 42, 0}, bi = {52, 22, 0}, pd = {0.7, 0.5, 0.35}}},
			{0.34, 2.8, {torso = {-24, 48, -16}, bd = {-34, 46, 0}, bi = {34, 58, 0}, cab = {4, 0, 0}, pd = {0.35, 2.9, -2.1}, pi = {-0.45, 0, 0.1}}, "aire", 0.3},
			{0.3, 1.3, {torso = {10, 10, 0}, bd = {20, 30, 0}, pd = {0.8, 0.7, -0.3}}},
		},
		{ -- se suelta el cuello y los hombros
			{0.55, 0.9, {cab = {6, -4, -30}, torso = {5, -26, -4}, bd = {8, 14, 0}, bi = {26, 10, 0}}},
			{0.6, 0.9, {cab = {6, -4, 28}, torso = {5, -26, 5}, bd = {8, 14, 0}, bi = {26, 10, 0}}},
			{0.35, 1.2, {cab = {-8, 0, 0}, torso = {-7, -20, 0}, bd = {-26, 28, 0}, bi = {-22, 28, 0}}},
		},
		{ -- choca el puño y llama al rival
			{0.4, 1.4, {torso = {4, 12, 0}, bd = {96, -30, 0}, bi = {92, -28, 0}, cab = {10, 0, 0}}, "aire"},
			{0.35, 1.8, {torso = {6, -6, 0}, bd = {82, -36, 0}, bi = {80, -34, 0}, cab = {12, 0, 0}}, nil, 0.15},
			{0.5, 1.4, {torso = {2, -48, 4}, bi = {100, 0, 0}, bd = {-6, 24, 0}, cab = {-6, 0, -8}}},
			{0.2, 2.4, {torso = {2, -48, 4}, bi = {122, 0, 0}, bd = {-6, 24, 0}, cab = {-9, 0, -8}}},
			{0.2, 2.4, {torso = {2, -48, 4}, bi = {98, 0, 0}, bd = {-6, 24, 0}, cab = {-6, 0, -8}}},
			{0.3, 2.4, {torso = {2, -48, 4}, bi = {122, 0, 0}, bd = {-6, 24, 0}, cab = {-9, 0, -8}}},
		},
	},
	personaje = {
		{ -- se mira el puño
			{0.9, 0.9, {bd = {76, -18, 0}, torso = {0, 22, 2}, cab = {16, 14, 5}}},
			{0.5, 1.6, {bd = {83, -20, 0}, torso = {-3, 24, 2}, cab = {13, 14, 5}}},
		},
		{ -- cambia el peso y mira a los lados
			{0.9, 0.7, {torso = {-2, -16, 3}, cuerpo = {-0.22, 0, 0}, cab = {-2, -34, -3}}},
			{0.9, 0.7, {torso = {-2, 18, -3}, cuerpo = {0.22, 0, 0}, cab = {-2, 34, 3}}},
		},
	},
	borrar = {
		{ -- niega con la cabeza
			{0.4, 0.8, {cab = {38, -18, 4}}}, {0.4, 0.8, {cab = {38, 20, 8}}}, {0.4, 0.8, {cab = {40, -12, 5}}},
		},
	},
	retrato = { -- de cerca: solo la cabeza y los hombros
		{{0.8, 0.8, {cab = {-2, -26, -5}}}, {0.8, 0.8, {cab = {-2, 26, 5}}}},
		{{0.6, 0.9, {cab = {4, 0, -16}}}, {0.6, 0.9, {cab = {4, 0, 16}}}},
	},
}
-- gestos que se piden por su nombre
local SUELTOS = {
	poder = {
		{0.26, 1.7, {torso = {34, 0, 0}, bd = {36, -14, 0}, bi = {36, -14, 0}, cab = {20, 0, 0}, pd = {1.1, 0, 0.1}, pi = {-1.1, 0, 0.1}}},
		{0.95, 2.4, {torso = {-12, 0, 0}, bd = {-26, 46, 0}, bi = {-26, 46, 0}, cab = {-18, 0, 0}, pd = {1.2, 0, 0.1}, pi = {-1.2, 0, 0.1}}, "aire", 0.35},
	},
	kame = {
		{0.55, 1.2, {torso = {14, -52, 4}, bd = {16, -16, 0}, bi = {56, -42, 0}, cab = {0, 0, -4}, pd = {0.95, 0, 0.85}, pi = {-0.7, 0, -0.85}}},
		{0.35, 1, {torso = {20, -60, 4}, bd = {4, -18, 0}, bi = {48, -46, 0}, cab = {2, 0, -4}, pd = {0.95, 0, 0.85}, pi = {-0.7, 0, -0.85}}},
		{1.1, 3, {torso = {13, 0, 0}, bd = {94, -20, 0}, bi = {94, -20, 0}, cuerpo = {0, 0, -0.35}, pd = {0.95, 0, 1}, pi = {-0.7, 0, -1}}, "aire", 0.5},
	},
	victoria = {
		{0.3, 1.6, {torso = {16, -26, 0}, bd = {-30, 20, 0}, bi = {30, 10, 0}}},
		{1.2, 2.2, {torso = {-9, 12, -4}, bd = {174, 6, 0}, bi = {-14, 26, 0}, cab = {-14, 0, 6}, pd = {0.8, 0, 0.1}, pi = {-0.8, 0, -0.1}}, "aire", 0.3},
	},
}
SUELTOS.combo, SUELTOS.cuello, SUELTOS.reto = GESTOS.inicio[1], GESTOS.inicio[2], GESTOS.inicio[3]

local MUELLE = {torso = {9, 0.62}, cab = {10, 0.75}, bd = {7.6, 0.44}, bi = {7, 0.44}, cuerpo = {8, 0.7}, pd = {12, 0.85}, pi = {12, 0.85}} -- {rapidez, freno}
local BRAZOS = {bd = {"Right Shoulder", 1}, bi = {"Left Shoulder", -1}}

function Animador.nuevo(m, op)
	op = op or {}
	local A = {base = op.pose or "erguido", grupo = nil, miraX = 0, miraY = 0, brio = 1, vivo = true}
	local val, vel, cache = {}, {}, {}
	for id in pairs(MUELLE) do val[id], vel[id] = table.clone(POSE[A.base][id]), {0, 0, 0} end
	local cambios, rapidez, turnoGesto, proximo, ultimo, rebote = nil, 1, 0, 1e9, nil, 0
	local function J(nombre)
		local j = cache[nombre]
		if not (j and j.Parent) then j = m:FindFirstChild(nombre, true) cache[nombre] = j end
		return j
	end
	function A.poner(nombre, prisa) -- corta el gesto que hubiera
		turnoGesto += 1
		A.base, cambios, rapidez = nombre, nil, prisa or 1
		proximo = os.clock() + 1.5 + math.random()
	end
	function A.pausa() proximo = 1e9 end
	local function correr(pasos)
		turnoGesto += 1
		local mio = turnoGesto
		proximo = 1e9
		task.spawn(function()
			for _, p in ipairs(pasos) do
				if mio ~= turnoGesto or not A.vivo then return end
				cambios, rapidez = p[3], p[2]
				if p[4] and op.sonar then op.sonar(p[4]) end
				if p[5] and op.golpe then op.golpe(p[5]) end
				task.wait(p[1])
			end
			if mio ~= turnoGesto then return end
			cambios, rapidez = nil, 1
			proximo = os.clock() + 1.4 + math.random() * 2
		end)
	end
	function A.hacer(nombre) correr(SUELTOS[nombre]) end
	function A.parar() A.vivo = false turnoGesto += 1 end
	local function espontaneo()
		local g = GESTOS[A.grupo]
		if not g then proximo = os.clock() + 1 return end
		local i = ultimo and math.random(#g) or 1 -- el primero es siempre el de estreno
		if #g > 1 and i == ultimo then i = i % #g + 1 end
		ultimo = i
		correr(g[math.min(i, #g)])
	end
	-- vida propia de cada pose: suma de ondas que no coinciden, para que nunca se repita igual
	local function vida(id, k, t)
		local fuerza = (A.base == "carga" and 0.6 or A.base == "abatido" and 0.8 or 1) * A.brio
		local a = math.sin(t * 1.7) -- respiración
		local b = math.sin(t * 0.83 + 1.3) * 0.6 + math.sin(t * 1.37) * 0.4 -- cambio de peso
		if A.base == "carga" then a += math.sin(t * 47) * 0.35 end -- tiembla de la fuerza
		local g = A.base == "guardia" and 1 or 0 -- en guardia se mece adelante y atrás y da pasitos
		local c = math.sin(t * 2.3)
		if id == "torso" then return ({a * 1.8 - g * c * 4, b * 5 + g * math.sin(t * 2.3 - 0.6) * 9, b * 2 + g * math.sin(t * 1.15) * 3.5})[k] * fuerza end
		if id == "cuerpo" then return ({b * 0.16 + g * math.sin(t * 1.15) * 0.16, 0, math.sin(t * 1.1) * 0.05 - g * c * 0.2})[k] * fuerza end
		if (id == "pd" or id == "pi") and g == 1 and not cambios then
			local q = math.sin(t * 1.15 + (id == "pd" and 0 or 1.2))
			return ({0, 0, (q > 0 and 1 or -1) * math.min(math.abs(q) * 5, 1) * 0.17})[k]
		end
		if id == "cab" then return ({math.sin(t * 1.7 - 0.7) * 1.4, math.sin(t * 0.61) * 3, b * -1.6})[k] end
		local s = id == "bd" and 0 or 1.1
		if id == "bd" or id == "bi" then return ({math.sin(t * 1.7 - 0.9 - s) * 4 + b * 3 + g * math.sin(t * 4.6 - 1 - s) * 7, math.sin(t * 1.7 - 0.5 - s) * 2.5 + g * math.cos(t * 2.3 - s) * 5, 0})[k] * fuerza end
		return 0
	end
	local function pierna(nombre, malla, lado, pie, tf) -- orienta la pierna hacia donde pisa; devuelve la altura real de la suela
		local j, p = J(nombre), m:FindFirstChild(malla)
		if not (j and p and j:IsA("Motor6D")) then return nil end
		local c0, c1 = j.C0.Position, j.C1.Position
		local largo = p.Size.Y / 2 + c1.Y
		local suelo = c0.Y - largo
		local cadera = tf * c0
		local w = tf:VectorToObjectSpace(V(pie[1] * math.abs(c0.X), suelo + pie[2], pie[3]) - cadera) + V(c1.X, 0, 0)
		local f, a = math.atan2(-w.Z, -w.Y), math.atan2(w.X * lado, math.sqrt(w.Y * w.Y + w.Z * w.Z))
		j.Transform = CFA(0, 0, f * lado) * CFA(-a, 0, 0)
		if pie[2] > 0.25 then return nil end -- pie en el aire: no cuenta para apoyar
		return suelo - (cadera.Y + tf:VectorToWorldSpace(w.Unit * largo).Y)
	end
	function A.mover(dt, t)
		if A.grupo and os.clock() > proximo then espontaneo() end
		local pose = POSE[A.base]
		local pasos = math.clamp(math.ceil(dt * 120), 1, 12)
		local h = math.min(dt, 0.1) / pasos
		for id, mu in pairs(MUELLE) do
			local meta, v, u = cambios and cambios[id] or pose[id], val[id], vel[id]
			local w = mu[1] * rapidez
			for k = 1, 3 do
				local q = meta[k] + vida(id, k, t)
				for _ = 1, pasos do
					u[k] += ((q - v[k]) * w * w - 2 * mu[2] * w * u[k]) * h
					v[k] += u[k] * h
				end
			end
		end
		local rj = J("RootJoint")
		if not rj then return 0 end
		local rad = math.rad
		local T, C, P = val.torso, val.cab, val.cuerpo
		rj.Transform = CFrame.new(-P[1], P[3], 0) * CFA(0, 0, rad(T[2])) * CFA(rad(T[1]), 0, 0) * CFA(0, rad(T[3]), 0)
		local tf = rj.C0 * rj.Transform * rj.C1:Inverse()
		-- la cabeza mira a su sitio aunque el torso gire
		local cuello = J("Neck")
		if cuello then
			local g = math.clamp(C[2] + A.miraX - T[2], -72, 72)
			cuello.Transform = CFA(0, 0, rad(g)) * CFA(rad(math.clamp(C[1] + A.miraY - T[1] * 0.85, -42, 42)), 0, 0) * CFA(0, rad(C[3] - T[3]), 0)
		end
		for id, a in pairs(BRAZOS) do
			local j, v = J(a[1]), val[id]
			if j then j.Transform = CFA(0, 0, rad(v[1]) * a[2]) * CFA(-rad(v[2]), 0, 0) * CFA(0, rad(v[3]) * a[2], 0) end
		end
		local s1 = pierna("Right Hip", "Right Leg", 1, val.pd, tf)
		local s2 = pierna("Left Hip", "Left Leg", -1, val.pi, tf)
		-- en guardia, botecitos de luchador
		local bota = A.base == "guardia" and not cambios and math.abs(math.sin(t * 4.6)) * 0.13 * A.brio or 0
		rebote += (bota - rebote) * math.min(dt * 14, 1)
		if not s1 and not s2 then return rebote end
		return math.max(s1 or -9, s2 or -9, -1.5) + rebote
	end
	return A
end

return Animador
