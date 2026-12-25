--[[
ShenlongVuelo (ModuleScript, solo cliente): el Shenlong 3D del deseo, a escala, volando por un camino.
La cabeza va delante y el cuerpo pasa por donde pasó ella, ondulando: así serpentea de verdad. Lo usa el menú principal.
  local d = Vuelo.crear(carpeta, base, escala, puntos, parada)   puntos en el espacio de base; parada = en qué punto se planta
  d.s        por dónde va la cabeza (studs de camino); d.fin = dónde está la parada
  d.nado     0 quieto, 1 nadando con todo;  d.mira  0 mira al frente, 1 mira a la cámara;  d.boca  0 cerrada, 1 rugiendo
  d.base     brillo fijo de las escamas;  d.pulso(fuerza, tarda)  ola de luz de la cabeza a la cola
  d.mover(dt, ojo)   cada fotograma
]]
local parts = game:GetService("ReplicatedStorage"):WaitForChild("DragonDeseos")
local V, CFA = Vector3.new, CFrame.Angles
local HUESOS, SECCIONES, CUELLO = 15, 4, 6
local N = HUESOS * SECCIONES
local OLA, ALTO_OLA = 46, 4.6 -- largo y alto de cada onda, a escala 0,3
local LUZ = Color3.new(0.2, 1, 0.34)
local GIRO = CFA(0, math.pi, 0) -- así vienen orientados los huesos desde Blender
local ABIERTA = 0.42 -- la malla está esculpida con la boca abierta estos radianes

local Vuelo = {}
Vuelo.modelos = parts
function Vuelo.crear(carpeta, base, E, puntos, parada)
	-- ═════ Camino: curva suave por los puntos, medida cada poco para ir a velocidad pareja
	local P, L = {}, {0}
	local function punto(i) return puntos[math.clamp(i, 1, #puntos)] end
	local d = {s = 0, nado = 1, mira = 0, boca = 0, base = 0, fin = 0, fase = 0, abre = 0, t = 0, fuerza = 0, salida = -10, tarda = 1}
	for i = 1, #puntos - 1 do
		local a, b, c, e = punto(i - 1), punto(i), punto(i + 1), punto(i + 2)
		for k = 0, 23 do
			local u = k / 24
			P[#P + 1] = base * (0.5 * (2 * b + (c - a) * u + (2 * a - 5 * b + 4 * c - e) * u * u + (3 * b - a - 3 * c + e) * u ^ 3))
			if #P > 1 then L[#P] = L[#P - 1] + (P[#P] - P[#P - 1]).Magnitude end
		end
		if i + 1 == parada then d.fin = #P end
	end
	d.fin = L[d.fin]
	local total = L[#P]
	local function en(s)
		if s <= 0 then return P[1] + (P[1] - P[2]).Unit * -s end
		if s >= total then return P[#P] + (P[#P] - P[#P - 1]).Unit * (s - total) end
		local lo, hi = 1, #P
		while hi - lo > 1 do
			local m = (lo + hi) // 2
			if L[m] <= s then lo = m else hi = m end
		end
		return P[lo]:Lerp(P[hi], (s - L[lo]) / (L[hi] - L[lo]))
	end
	local lado = base.LookVector
	local function curva(s, cuanto) -- el camino más la ola: sube y baja, y a la vez va y viene en profundidad
		local a = (s * 2 * math.pi / OLA) - d.fase
		local f = ALTO_OLA * E / 0.3 * cuanto
		return en(s) + V(0, math.sin(a) * f, 0) + lado * math.cos(a) * f * 0.6
	end

	-- ═════ Cuerpo
	local model = Instance.new("Model")
	model.Name = "Shenlong"
	local function molde(n)
		local o = parts:WaitForChild(n):Clone()
		if o:IsA("Model") then o:ScaleTo(E) else o.Size *= E end
		for _, p in ipairs(o:IsA("Model") and o:GetDescendants() or {o}) do
			if p:IsA("BasePart") then p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = true, false, false, false, false end
		end
		o.Parent = model
		return o
	end
	local cuerpo, bigotes, patas, pieles = {}, {}, {}, {}
	for n = 1, SECCIONES do
		local p = molde("Cuerpo" .. n)
		local h = {}
		for j = 0, HUESOS do h[j] = p.Raiz["H" .. j] end
		cuerpo[n] = {p = p, h = h}
		pieles[n] = p:FindFirstChildOfClass("SurfaceAppearance")
		if pieles[n] then pieles[n].EmissiveTint = LUZ end
	end
	local cabeza, boca = molde("Cabeza"), molde("Boca")
	local quijada, crin, pielCabeza = cabeza.Craneo.Raiz.Quijada, cabeza.Craneo.Raiz.Crin, cabeza.Craneo:FindFirstChildOfClass("SurfaceAppearance")
	if pielCabeza then pielCabeza.EmissiveTint = LUZ end
	for _, o in ipairs(cabeza:GetChildren()) do if o.Name == "Ojo" then o.Material, o.Color = Enum.Material.Neon, Color3.fromRGB(226, 40, 30) end end
	for _, x in ipairs({1, -1}) do
		local p = molde("Bigote")
		local h = {}
		for j = 0, 10 do h[j] = p.Raiz["H" .. j] end
		bigotes[#bigotes + 1] = {p = p, h = h, x = x}
		for _, hueso in ipairs({6, 32}) do patas[#patas + 1] = {m = molde(x > 0 and "PataD" or "PataI"), i = hueso, x = x} end
	end
	local farol = Instance.new("Part") -- luz delante de la cara
	farol.Name, farol.Anchored, farol.CanCollide, farol.CanQuery, farol.CanTouch, farol.Transparency, farol.Size = "LuzCara", true, false, false, false, 1, Vector3.one * 0.2
	local luz = Instance.new("PointLight")
	luz.Color, luz.Range, luz.Brightness, luz.Parent = Color3.fromRGB(255, 240, 214), 90 * E, 0.6, farol
	farol.Parent = model
	model.Parent = carpeta

	local NUCA, QUIJADA, CRIN, PASO = CFrame.new(0, -1.2 * E, 13 * E), V(0, -1.2, 9.4) * E, V(0, -1.2, 11) * E, 8 * E
	local function marco(p, atras, lomo) return CFrame.fromMatrix(p, lomo:Cross(atras).Unit, lomo, atras) end
	function d.pulso(fuerza, tarda) d.salida, d.fuerza, d.tarda = d.t, fuerza or 1, tarda or 0.9 end
	function d.mover(dt, ojo)
		dt = math.min(dt, 1 / 20)
		d.t += dt
		local t = d.t
		d.fase += dt * (0.9 + 1.6 * d.nado)
		d.abre += (d.boca - d.abre) * (1 - math.exp(-8 * dt))
		-- cabeza: mira hacia donde va, y al plantarse, a ti
		local fuerza = 0.22 + 0.78 * d.nado
		local hp = curva(d.s, fuerza * 0.55)
		local va = (curva(d.s + 14 * E, fuerza * 0.55) - curva(d.s - 14 * E, fuerza * 0.55)).Unit
		local m = d.mira * d.mira * (3 - 2 * d.mira)
		hp += (base.RightVector * math.sin(t * 0.62) * 4 + V(0, math.sin(t * 1.24) * 2, 0) + lado * math.sin(t * 0.43) * 3) * E * m -- se mece en ocho
		local look = va:Lerp((ojo - hp).Unit, m).Unit
		if math.abs(look.Y) > 0.97 then look = (look + lado * 0.3).Unit end
		local h = CFrame.lookAt(hp, hp + look) * CFA(math.sin(t * 0.8) * 0.04, math.sin(t * 0.55) * 0.14 * m, math.sin(t * 0.7) * 0.06 + math.sin(d.fase) * 0.12 * d.nado)
		if d.abre > 0.5 then h *= CFA(math.noise(t * 14, 3) * 0.06, math.noise(t * 14, 8) * 0.07, math.noise(t * 11, 5) * 0.05) end
		d.cabeza = h
		cabeza:PivotTo(h)
		crin.CFrame = CFrame.new(CRIN) * CFA(math.sin(t * 2.1) * 0.04 - d.abre * 0.1, math.sin(t * 1.6) * 0.05, 0) * GIRO
		local muerde = CFrame.new(QUIJADA) * CFA(ABIERTA - (0.06 + 0.03 * math.sin(t * 1.4) + d.abre * 0.5), 0, 0)
		quijada.CFrame = muerde * GIRO
		boca:PivotTo(h * muerde * CFrame.new(-QUIJADA)) -- dientes de abajo y lengua
		farol.Position = hp + look * 30 * E + V(0, 14 * E, 0)
		-- cuerpo
		local nuca = h * NUCA
		local s1 = d.s - 13 * E
		local function cu(i) return curva(s1 - i * PASO, fuerza * (0.55 + 0.45 * math.min(1, i / 16))) end
		local jp = cu(CUELLO)
		local jt = (cu(CUELLO - 0.3) - cu(CUELLO + 0.3)).Unit
		local p0, alcance = nuca.Position, (jp - nuca.Position).Magnitude
		local c1, c2 = p0 - nuca.LookVector * alcance * 0.4, jp + jt * alcance * 0.4
		local pts, fr = {}, {}
		for i = 0, N do
			if i <= CUELLO then
				local k = i / CUELLO
				local q = 1 - k
				pts[i] = p0 * q ^ 3 + c1 * 3 * q * q * k + c2 * 3 * q * k * k + jp * k ^ 3
			else
				pts[i] = cu(i)
			end
		end
		local lomo = nuca.UpVector
		local quiero = V(0, 1, 0)
		for i = 0, N do
			local a = i == 0 and -nuca.LookVector or pts[math.min(i + 1, N)] - pts[i - 1]
			a = a.Magnitude > 0.001 and a.Unit or V(0, -1, 0)
			local prev = lomo - a * lomo:Dot(a)
			prev = prev.Magnitude > 0.01 and prev.Unit or lomo
			local w = quiero - a * quiero:Dot(a)
			lomo = prev + w * (i == 0 and 0 or 0.3) * w.Magnitude
			lomo = (lomo - a * lomo:Dot(a)).Unit
			fr[i] = marco(pts[i], a, lomo)
		end
		for k, sec in ipairs(cuerpo) do
			local o = (k - 1) * HUESOS
			local medio = fr[o + 8]
			local inv = medio:Inverse()
			sec.p.CFrame = medio
			for j = 0, HUESOS do sec.h[j].CFrame = inv * fr[o + j] * GIRO end
		end
		-- patas: volando reman; quieto cuelgan con las garras abiertas
		for _, c in ipairs(patas) do
			local mece = math.sin(t * 1.1 + c.i + c.x) * 0.14 * (1 - d.nado)
			local rema = math.sin(d.fase * 1.3 + c.i + c.x * 1.4) * 0.5 * d.nado
			c.m:PivotTo(fr[c.i] * CFrame.new(c.x * 4.6 * E, -1.6 * E, 0) * CFA(0.25 + mece - 0.8 * d.nado + rema + 0.5 * d.abre, c.x * (0.1 - 0.35 * d.abre), c.x * (0.2 + mece * 0.5 + 0.42 * d.abre)))
		end
		for _, b in ipairs(bigotes) do -- hacia delante y luego hacia atrás, ondeando
			local p = V(3.7 * b.x, -3.3, -18.9) * E
			b.p.CFrame = h
			for j = 0, 10 do
				local k = j / 10
				local e = math.min(1, k * (2.2 + 2 * d.nado))
				local dir = V(b.x * (0.95 - 0.5 * e + 0.35 * math.sin(t * 1.7 - j * 0.6 + b.x) * k), -0.05 - 0.35 * e * (1 - d.nado) + 0.5 * math.sin(t * (1.3 + 3 * d.nado) - j * 0.55) * k, -0.55 + (1.35 + 0.5 * d.nado) * e).Unit
				local der = Vector3.yAxis:Cross(dir).Unit
				b.h[j].CFrame = CFrame.fromMatrix(p, der, dir:Cross(der), dir) * GIRO
				p += dir * 6.5 * E
			end
		end
		-- escamas encendidas
		local ola = (t - d.salida) / d.tarda
		for n, piel in pairs(pieles) do piel.EmissiveStrength = 2.5 * math.max(d.base, math.exp(-((n / 4.5 - ola) / 0.3) ^ 2) * d.fuerza) end
		if pielCabeza then pielCabeza.EmissiveStrength = 1.2 * math.max(d.base, math.exp(-(ola / 0.3) ^ 2) * d.fuerza) end
	end
	function d.quitar()
		model:Destroy()
	end
	return d
end
return Vuelo
