--[[
FisicaPersonaje (LocalScript): pelo y cola con movimiento, solo visual y solo en cada cliente.
Personaje.vestir marca al personaje con la etiqueta "ConFisica" y une pelo y cola con Motor6D "Fisica"; aquí se mueve su Transform.
  Cola: cadena de puntos con muelle, tramo a tramo.   Pelo: muelle para el peinado entero (se inclina, ondea y se eriza).
  Viento: cargar ki, transformación, vuelo y velocidad. Atributos que pone Aura en el personaje:
    PeloViento (0..1.5) viento extra   ·   PeloAlza (0..1) cuánto se eriza el pelo hacia arriba
Coste: solo personajes a menos de ALCANCE studs y como mucho MAXIMO a la vez.
]]
local Collection = game:GetService("CollectionService")
local RunService = game:GetService("RunService")

local PELO_SE_MUEVE = false -- el usuario lo quiso quieto (no se veía natural); true lo vuelve a mover. La cola no depende de esto
local ALCANCE, MAXIMO = 130, 8
local V, CF = Vector3.new, CFrame.new
local ARRIBA = V(0, 1, 0)
local noise = math.noise
local DOBLEZ = 0.38 -- radianes máximos entre dos tramos de cola

local vivos = {} -- [personaje] = estado

local function quitar(char)
	vivos[char] = nil
end

local function prepararCola(e, cola)
	e.cola, e.p, e.v, e.reposo, e.bolas, e.tubos, e.largo = cola, nil, {}, {}, {}, {}, {}
	if not cola then return end
	local n = cola:GetAttribute("Tramos") or 0
	for i = 0, n do
		local b = cola:FindFirstChild("B" .. i)
		local m = b and b:FindFirstChild("Fisica")
		local c = cola:FindFirstChild("C" .. i)
		local mc = c and c:FindFirstChild("Fisica")
		if not m or (i < n and not mc) then e.cola = nil return end -- aún se está cargando
		e.base = m.Part0
		e.reposo[i], e.bolas[i], e.tubos[i] = m.C0.Position, {m, m.C0:Inverse()}, mc and {mc, mc.C0:Inverse()}
	end
	for i = 1, n do e.largo[i] = (e.reposo[i] - e.reposo[i - 1]).Magnitude end
	e.n = n
end

local function moverCola(e, dt, t, viento, vel)
	local base = e.base
	if not (base and base.Parent) then e.cola = nil return end
	local cf, n = base.CFrame, e.n
	local tras = base.Size.Z / 2 + 0.12 -- la espalda: depende de lo ancho que sea el cuerpo
	local p = e.p
	if not p or (p[0] - cf * e.reposo[0]).Magnitude > 12 then -- primera vez o teletransporte
		p = {}
		for i = 0, n do p[i], e.v[i] = cf * e.reposo[i], vel end
		e.p = p
	end
	p[0] = cf * e.reposo[0]
	local rapido = math.min(vel.Magnitude / 80, 1)
	local estela = rapido > 0.08 and -vel.Unit or Vector3.zero
	local der, arr = cf.RightVector, cf.UpVector
	local previa = cf:VectorToWorldSpace((e.reposo[1] - e.reposo[0]).Unit)
	for i = 1, n do
		local f = i / n
		-- a dónde quiere ir: su curva de reposo con un vaivén que recorre la cola
		local meta = cf * e.reposo[i]
			+ der * (math.sin(t * (1.7 + viento * 2.2) - i * 0.5) * 0.36 * f * (1 + viento))
			+ arr * ((math.sin(t * 1.2 - i * 0.42) * 0.2 + viento * 0.75) * f)
		if viento > 0.05 then
			meta += V(noise(t * 3.6, i * 0.16, 1), noise(t * 3.6, i * 0.16, 7), noise(t * 3.6, i * 0.16, 13)) * (0.8 * viento * f)
		end
		if rapido > 0.08 then meta = meta:Lerp(p[i - 1] + estela * e.largo[i], 0.8 * rapido) end
		local k = 240 - 160 * f
		local v = e.v[i] + ((meta - p[i]) * k - (e.v[i] - vel * 0.92) * (0.85 * math.sqrt(k))) * dt
		local nuevo = p[i] + v * dt
		-- los tramos no se estiran y la cola no atraviesa las piernas
		local d = nuevo - p[i - 1]
		d = d.Magnitude > 1e-4 and d.Unit or previa
		-- cada tramo se dobla poco respecto al anterior: curva continua, sin codos
		local ang = math.acos(math.clamp(d:Dot(previa), -1, 1))
		if ang > DOBLEZ then
			local lado = d - previa * d:Dot(previa)
			lado = lado.Magnitude > 1e-3 and lado.Unit or arr
			d = previa * math.cos(DOBLEZ) + lado * math.sin(DOBLEZ)
		end
		nuevo = p[i - 1] + d * e.largo[i]
		local loc = cf:PointToObjectSpace(nuevo)
		if loc.Z < tras then
			nuevo = cf * V(loc.X, loc.Y, tras)
			d = (nuevo - p[i - 1]).Unit
		end
		previa = d
		v = (nuevo - p[i]) / dt
		if v.Magnitude > 260 then v = v.Unit * 260 end
		p[i], e.v[i] = nuevo, v
	end
	local ant = e.reposo[0]
	for i = 0, n do
		local a = i == 0 and ant or cf:PointToObjectSpace(p[i])
		local b = e.bolas[i]
		b[1].Transform = b[2] * CF(a)
		local tubo = i > 0 and e.tubos[i - 1]
		if tubo and (a - ant).Magnitude > 1e-3 then
			tubo[1].Transform = tubo[2] * CFrame.lookAt((a + ant) / 2, a) * CFrame.Angles(0, math.pi / 2, 0)
		end
		ant = a
	end
end

-- melena visible en este momento: la de la transformación o la propia
local function melena(char)
	local fx = char:FindFirstChild("SSJHairFX") or char:FindFirstChild("PeloForma")
	if fx and fx.Transparency < 0.5 then return fx end
	local acc = char:FindFirstChild("HairPersonaje")
	local h = acc and acc:FindFirstChild("Handle")
	return h and h.Transparency < 0.5 and h or nil
end

-- devuelve el pelo a su medida y a su sitio. Hay que hacerlo siempre que se deje de mover:
-- si se quedaba estirado al esconderse, al volver salía descuadrado (y en las copias del menú también)
local function reposar(h)
	if not (h and h.Parent) then return end
	local tam, motor = h:GetAttribute("Tam"), h:FindFirstChild("Fisica")
	if tam then h.Size = tam end
	if motor then motor.Transform = CF() end
end

local function prepararPelo(e, h)
	if e.pelo ~= h then reposar(e.pelo) end
	reposar(h)
	e.pelo, e.q = h, nil
	e.motor = h and h:FindFirstChild("Fisica")
	e.tam = h and h:GetAttribute("Tam")
	if not (e.motor and e.tam) then e.motor = nil return end
	e.c0, e.c0i = e.motor.C0, e.motor.C0:Inverse()
	-- qué eje de la malla mira hacia arriba (hay mallas tumbadas)
	local up = e.c0.Rotation:Inverse() * ARRIBA
	e.ejeY = V(math.round(math.abs(up.X)), math.round(math.abs(up.Y)), math.round(math.abs(up.Z)))
	e.escala = 1
end

local function moverPelo(e, dt, t, viento, vel, alza)
	local cab = e.cabeza
	local cf = cab.CFrame
	-- punto de la coronilla que persigue a la cabeza con un muelle: de su retraso sale la inclinación
	local meta = cf * V(0, 1.2, 0.3)
	if not e.q or (e.q - meta).Magnitude > 8 then e.q, e.qv = meta, vel end
	e.qv += ((meta - e.q) * 190 - (e.qv - vel * 0.97) * 13) * dt
	e.q += e.qv * dt
	local loc = cf:VectorToObjectSpace(e.q - meta)
	local aire = cf:VectorToObjectSpace(vel) / 90
	local ax = math.clamp(loc.Z * 0.5 - aire.Z * 0.1, -0.05, 0.12) + noise(t * 5.5, 3, 0) * 0.05 * viento
	local az = math.clamp(-loc.X * 0.5 + aire.X * 0.08, -0.08, 0.08) + noise(t * 4.7, 9, 0) * 0.045 * viento
	-- erizado: muelle con rebote; el viento lo hace latir
	e.a, e.av = e.a or 0, e.av or 0
	e.av += ((alza - e.a) * 420 - e.av * 17) * dt
	e.a += e.av * dt
	local escala = 1 + 0.16 * math.clamp(e.a, -0.2, 1.4) + (0.03 + 0.06 * noise(t * 8, 5, 0)) * math.min(viento, 1.2)
	local pos = e.c0.Position
	-- crece desde la coronilla: la raíz no se despega del cráneo ni el flequillo baja a los ojos
	local raizY = cab.Size.Y * 0.35
	local nuevo = CFrame.Angles(math.max(ax, -0.07), 0, az) * CF(pos.X, raizY + (pos.Y - raizY) * escala, pos.Z) * e.c0.Rotation
	e.motor.Transform = e.c0i * nuevo
	-- cambiar el tamaño de una malla es lo más caro de aquí: 20 veces por segundo como mucho, salvo tirones grandes
	local dif = math.abs(escala - e.escala)
	if dif > 0.05 or (dif > 0.012 and t > (e.sigTam or 0)) then
		e.escala, e.sigTam = escala, t + 0.05
		e.pelo.Size = e.tam * (Vector3.one + e.ejeY * (escala - 1))
	end
end

local function montar(char)
	if vivos[char] or not char:IsDescendantOf(workspace) then return end
	local cab = char:FindFirstChild("Head") or char:WaitForChild("Head", 5)
	if not cab or cab.Anchored or vivos[char] then return end -- copias quietas (siluetas, retratos): nada que mover
	vivos[char] = {char = char, cabeza = cab, sig = 0, viento = 0, desfase = math.random() * 50}
end
Collection:GetInstanceAddedSignal("ConFisica"):Connect(montar)
Collection:GetInstanceRemovedSignal("ConFisica"):Connect(quitar)
for _, c in ipairs(Collection:GetTagged("ConFisica")) do task.spawn(montar, c) end

local orden = {}
RunService.PreSimulation:Connect(function(dtReal)
	local dt = math.clamp(dtReal, 1 / 240, 1 / 30)
	local ojo = workspace.CurrentCamera.CFrame.Position
	local ahora = os.clock()
	table.clear(orden)
	for char, e in pairs(vivos) do
		if not char.Parent or not e.cabeza.Parent then
			quitar(char)
		else
			e.dist = (e.cabeza.Position - ojo).Magnitude
			if e.dist < ALCANCE then
				orden[#orden + 1] = e
			elseif e.pelo or e.p then
				reposar(e.pelo)
				e.pelo, e.motor, e.p, e.q = nil, nil, nil, nil
			end
		end
	end
	if #orden > MAXIMO then table.sort(orden, function(a, b) return a.dist < b.dist end) end
	for i = MAXIMO + 1, #orden do -- los que no caben, con el pelo quieto en su sitio
		local e = orden[i]
		if e.pelo then reposar(e.pelo) e.pelo, e.motor = nil, nil end
	end
	for i = 1, math.min(#orden, MAXIMO) do
		local e = orden[i]
		local char, t = e.char, ahora + e.desfase
		local raiz = char:FindFirstChild("HumanoidRootPart")
		local vel = raiz and not raiz.Anchored and raiz.AssemblyLinearVelocity or Vector3.zero
		if vel.Magnitude > 250 then vel = vel.Unit * 250 end
		local quiere = char:GetAttribute("PeloViento")
			or char:GetAttribute("KiCharging") and 1
			or char:GetAttribute("Kaioken") and 0.55
			or char:GetAttribute("SSJ") and 0.4
			or char:GetAttribute("Flying") and 0.25 or 0
		quiere += math.min(vel.Magnitude / 220, 0.4)
		e.viento += (quiere - e.viento) * (1 - math.exp(-5 * dt))
		if ahora > e.sig then -- piezas nuevas (se ha vestido otra vez, o acaba de cargar)
			e.sig = ahora + 0.4
			local rasgos = char:FindFirstChild("RasgosRaza")
			local cola = rasgos and rasgos:FindFirstChild("Cola")
			if cola ~= e.cola then prepararCola(e, cola) end
		end
		local h = PELO_SE_MUEVE and melena(char) or nil
		if h ~= e.pelo or (h and not e.motor) then prepararPelo(e, h) end
		if e.cola then moverCola(e, dt, t, e.viento, vel) end
		if e.motor then
			moverPelo(e, dt, t, e.viento, vel, char:GetAttribute("PeloAlza") or 0)
		end
	end
end)
