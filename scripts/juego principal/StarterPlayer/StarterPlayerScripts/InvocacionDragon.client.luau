--[[
InvocacionDragon (LocalScript)
La aparición de Shenlong, que ven todos los del servidor:
  ven      -> se hace de noche, las siete esferas laten en el altar, sale una serpiente de luz, se vuelve carne, abre los ojos y ruge
  elige    -> (solo quien invoca) tarjetas con los tres deseos
  concede  -> los ojos arden, el dragón se deshace en luz, las esferas salen volando y vuelve el día
El cuerpo son cuatro mallas con huesos (DragonDeseos.Cuerpo1-4) que siguen una curva calculada en cada fotograma: por eso ondula sin costuras.
Las mallas y texturas se esculpen con ServerStorage.TallerDragon. Solo es imagen y sonido: el deseo lo da el servidor (EsferasDragon).
]]
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Lighting = game:GetService("Lighting")
local TS = game:GetService("TweenService")
local UIS = game:GetService("UserInputService")
local GuiService = game:GetService("GuiService")
local player = Players.LocalPlayer
local remotes = RS:WaitForChild("KamehamehaRemotes")
local show, wish = remotes:WaitForChild("DragonShow"), remotes:WaitForChild("Deseo")
local parts = RS:WaitForChild("DragonDeseos")
local altar = workspace:WaitForChild("Mapa"):WaitForChild("AltarEsferas", 1e6)
local CFG = require(RS:WaitForChild("KamehamehaConfig"))
local mult = CFG.MULT -- sigue al modo de gráficos

local SUBIDA = 17 -- igual que en EsferasDragon
-- guion de la escena (segundos)
local T_LUZ, T_NACE, T_CARNE, T_OJOS, T_RUGE, T_FIN = 3.2, 3.7, 10.9, 13.4, 14.7, 16.9
local BASE = Vector3.new(altar:GetPivot().Position.X, 4.2, altar:GetPivot().Position.Z)
local FRONT = (Vector3.new(0, 0, 0) - Vector3.new(BASE.X, 0, BASE.Z)).Unit -- mira hacia la plaza de salida
local RIGHT = FRONT:Cross(Vector3.yAxis)
local ALTO = 128
local ORO = Color3.fromRGB(255, 205, 96)
-- despedida (segundos desde que se concede): despega, llegan las esferas, estallan hacia los siete lados
local F_VUELA, F_CIELO, F_LLEGAN, F_ESTALLA, F_SUELO = 1.55, 3.5, 4.75, 5.4, 6.3
local LEJOS = 430 -- cuánto vuela antes de deshacerse
local function alcanza(ext) return (-45 + math.sqrt(2025 + 320 * ext)) / 160 end -- cuándo ha volado «ext» studs (45v + 80v²)
local INK, CREAM, ORANGE = Color3.fromRGB(8, 9, 12), Color3.fromRGB(240, 238, 230), Color3.fromRGB(255, 124, 28)
local TITLE = Font.new("rbxasset://fonts/families/Oswald.json", Enum.FontWeight.Bold)
local BODY  = Font.new("rbxasset://fonts/families/TitilliumWeb.json", Enum.FontWeight.Bold)
local C = Vector2.new(0.5, 0.5)

local function make(class, props, parent)
	local o = Instance.new(class)
	for k, v in pairs(props) do o[k] = v end
	o.Parent = parent
	return o
end
local function tween(o, t, goal, style, dir)
	local tw = TS:Create(o, TweenInfo.new(t, style or Enum.EasingStyle.Quad, dir or Enum.EasingDirection.Out), goal)
	tw:Play()
	return tw
end
local function part(props, parent)
	local p = Instance.new("Part")
	p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = true, false, false, false, false
	p.TopSurface, p.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
	for k, v in pairs(props) do p[k] = v end
	p.Parent = parent
	return p
end
local THUNDER, BOOM = "rbxassetid://93403424380357", "rbxassetid://1843027304" -- los dos pegan al instante: lo que se ve y lo que se oye van juntos
local GANANCIA = {[THUNDER] = 0.7, [BOOM] = 0.6} -- suenan fuerte de por sí
local function sound(id, volume, speed, life, desde) -- desde: segundo del audio en que empieza (para saltarse lo flojo)
	local s = make("Sound", {SoundId = id, Volume = volume * (GANANCIA[id] or 1), PlaybackSpeed = speed or 1, TimePosition = desde or 0}, workspace)
	s:Play()
	task.delay(life or 12, s.Destroy, s)
	return s
end
local tiembla = 0 -- sacudida de la cámara, se apaga sola
local PULSO, LLAMADA, MARCHA = "rbxassetid://9117957020", "rbxassetid://136991844735806", "rbxassetid://95352375046973" -- latido de las esferas, la columna de luz, Shenlong se va
local VOZ_DESEO, VOZ_CONCEDIDO = "rbxassetid://131794989000927", "rbxassetid://74373500331650" -- «I shall grant you any one wish» y «I have granted your wish»
local LATIDO = 1.91 -- velocidad a la que el sonido late a la vez que el brillo de las esferas
local RUGIDO = "rbxassetid://83330976460456" -- 4,3 s: arranca en 0,5 y tiene una segunda ola, más fuerte, en 2,4
local GOLPE_PULSO = 0.6 -- desde aquí el latido suena casi de golpe
-- fuerza de la voz cada 0,05 s, medida en los propios audios: la boca se abre con cada sílaba
local SILABAS = {
	[VOZ_DESEO] = {0, 21, 19, 12, 6, 13, 9, 30, 23, 4, 5, 8, 29, 23, 23, 12, 4, 6, 9, 16, 15, 14, 21, 5, 21, 23, 20, 8, 16, 27, 16, 12, 6, 7, 14, 33, 21, 22, 11, 6, 8, 8, 6, 6, 17, 25, 14, 7, 3, 4, 6, 4, 4, 3, 2, 2, 2, 1, 1, 0},
	[VOZ_CONCEDIDO] = {0, 25, 26, 16, 10, 26, 23, 6, 6, 4, 6, 36, 23, 33, 25, 17, 9, 10, 10, 10, 23, 3, 4, 8, 22, 19, 24, 27, 20, 12, 5, 6, 19, 15, 12, 5, 2, 5, 5, 6, 5, 5, 4, 2, 1, 1, 1, 1, 0},
}
local function silaba(voz) -- 0 cerrada, 1 abierta del todo; mira un pelín adelante porque la mandíbula tarda en llegar
	local l, x = SILABAS[voz.SoundId], (voz.TimePosition + 0.06) / 0.05
	local i = math.floor(x)
	local a, b = l[i + 1] or 0, l[i + 2] or 0
	return math.min(1, (a + (b - a) * (x - i)) / 26)
end
local function rugir(s, volumen, velocidad, desde)
	if s.rugido then s.rugido:Destroy() end
	s.rugido = make("Sound", {Name = "Rugido", SoundId = RUGIDO, Volume = volumen, PlaybackSpeed = velocidad, TimePosition = desde}, s.folder)
	make("ReverbSoundEffect", {DecayTime = 3.2, Density = 1, Diffusion = 1, DryLevel = 0, WetLevel = -8}, s.rugido)
	s.rugido:Play()
end
local DICE = 2 -- lo que tarda en decir que el deseo está concedido, antes de irse
local function hablar(s, id) -- la voz, con el eco del cielo; su volumen mueve la boca
	if s.voz then s.voz:Destroy() end
	s.voz = make("Sound", {Name = "VozShenlong", SoundId = id, Volume = 1.6}, s.folder)
	make("ReverbSoundEffect", {DecayTime = 2.6, Density = 1, Diffusion = 1, DryLevel = 0, WetLevel = -13}, s.voz)
	s.voz:Play()
	if s.coro then tween(s.coro, 0.3, {Volume = 0.12}) end
end

-- ═════ La curva del cuerpo: u = 0 en el altar, u = 1 en la cabeza ═════
local nado = 0 -- cuánto culebrea: 1 volando, casi nada en reposo
local function curve(u, t)
	local swell = math.sin(math.pi * math.min(u, 1)) ^ 0.8
	local a = u * math.pi * 2 * 1.55 + math.sin(t * 0.3) * 0.32 -- las vueltas giran despacio
	local onda = t * 2.5 + u * 27 -- ola que baja de la cabeza a la cola
	local fuerza = nado * math.min(1, u * 5)
	local reach = math.max(0, (u - 0.78) / 0.22) ^ 2 -- al final el cuello se echa hacia delante
	local side = math.sin(a) * 60 * swell + math.sin(t * 0.8 + u * 7) * 3.4 * u + math.sin(onda) * 5.5 * fuerza
	local depth = -math.cos(a) * 34 * swell + reach * 26
	local y = ALTO * u - reach * 14 + math.sin(t * 0.7 + u * 6) * 2.6 * u + math.cos(onda * 0.9) * 2.6 * fuerza
	return BASE + RIGHT * side + FRONT * depth + Vector3.new(0, y, 0)
end
local SAMPLES = 220
local lengths, TOTAL = {0}, 0
do
	local last = curve(0, 0)
	for i = 1, SAMPLES do
		local p = curve(i / SAMPLES, 0)
		TOTAL += (p - last).Magnitude
		lengths[i + 1] = TOTAL
		last = p
	end
end
local function uAt(s) -- de distancia recorrida a u
	if s <= 0 then return 0 end
	if s >= TOTAL then return 1 end
	local lo, hi = 1, SAMPLES + 1
	while hi - lo > 1 do
		local mid = (lo + hi) // 2
		if lengths[mid] <= s then lo = mid else hi = mid end
	end
	return (lo - 1 + (s - lengths[lo]) / (lengths[hi] - lengths[lo])) / SAMPLES
end
local function enCurva(s, t) -- lo que aún no ha salido espera bajo el altar
	if s < 0 then return BASE + Vector3.new(0, s, 0) end
	if s > TOTAL then -- más allá de su sitio: sale volando hacia el cielo
		local q, R = s - TOTAL, 90
		if q > LEJOS then q = LEJOS + (q - LEJOS) * 0.02 end -- lo que llega a la estrella se queda dentro: el cuerpo entra en ella
		local th = math.min(q / R, 1.05)
		local recto = q - th * R
		return curve(1, t) + FRONT * (R * math.sin(th) + recto * math.cos(th)) + Vector3.yAxis * (R * (1 - math.cos(th)) + recto * math.sin(th))
	end
	return curve(uAt(s), t)
end

-- ═════ Dragón ═════
local PASO, HUESOS, SECCIONES = 8, 15, 4 -- studs entre huesos, tramos por malla, mallas
local NUCA = CFrame.new(0, -1.2, 13) -- dónde empieza el cuerpo respecto a la cabeza
local QUIJADA = Vector3.new(0, -2.4, 2)
local CUELLO = 8 -- huesos que unen la cabeza con la curva
local ESCAMAS = game:GetService("MaterialService"):WaitForChild("EscamasDragon") -- solo lo usa Shenlong
local function buildDragon(folder)
	local model = make("Model", {Name = "Shenlong"}, folder)
	local d = {model = model, cuerpo = {}, patas = {}, bigotes = {}, boca = 0, lanza = 0, vl = 0, meta = 0, vuela = 0, abre = 0, tAntes = 0, partes = {}}
	for n = 1, SECCIONES do
		local p = parts["Cuerpo" .. n]:Clone()
		local h = {}
		for j = 0, HUESOS do h[j] = p["H" .. j] end
		p.Parent = model
		d.cuerpo[n] = {p = p, h = h}
	end
	d.head, d.jaw = parts.Cabeza:Clone(), parts.Boca:Clone()
	d.head.Parent, d.jaw.Parent = model, model
	d.melena, d.melena0 = d.head.Melena, CFrame.new(parts.Cabeza.Melena:GetAttribute("Centro"))
	d.ojos = {}
	for _, p in ipairs(d.head:GetChildren()) do
		if p.Name == "Ojo" then
			d.ojos[#d.ojos + 1] = p
			make("PointLight", {Name = "Brasa", Color = Color3.fromRGB(255, 40, 20), Range = 16, Brightness = 0, Shadows = false}, p)
		end
	end
	d.parpados, d.cerrado = {}, 1
	for _, x in ipairs({1, -1}) do
		d.parpados[#d.parpados + 1] = {x = x, p = part({Name = "Parpado", Shape = Enum.PartType.Ball, Size = Vector3.one * 3.3, Color = Color3.fromRGB(22, 58, 28), Material = Enum.Material.Leather, MaterialVariant = "EscamasDragon"}, model)}
	end
	for _, x in ipairs({1, -1}) do
		local p = parts.Bigote:Clone()
		local h = {}
		for j = 0, 10 do h[j] = p["H" .. j] end
		p.Parent = model
		d.bigotes[#d.bigotes + 1] = {p = p, h = h, x = x}
		for _, hueso in ipairs({5, 33}) do
			local pata = parts[x > 0 and "PataD" or "PataI"]:Clone()
			if hueso > 20 then pata:ScaleTo(0.85) end
			pata.Parent = model
			d.patas[#d.patas + 1] = {m = pata, i = hueso, x = x}
		end
	end
	-- vaho de la nariz
	d.vaho = {}
	for _, x in ipairs({1, -1}) do
		local a = make("Attachment", {CFrame = CFrame.lookAlong(Vector3.new(2.8 * x, 2.6, -22) - parts.Cabeza.Craneo:GetAttribute("Centro"), Vector3.new(0.4 * x, -0.35, -1))}, d.head.Craneo)
		d.vaho[#d.vaho + 1] = make("ParticleEmitter", {Enabled = false, Texture = "rbxasset://textures/particles/smoke_main.dds", Color = ColorSequence.new(Color3.fromRGB(214, 224, 216)), LightInfluence = 1, EmissionDirection = Enum.NormalId.Front,
			Size = NumberSequence.new(0.8, 6), Transparency = NumberSequence.new({NumberSequenceKeypoint.new(0, 0.86), NumberSequenceKeypoint.new(1, 1)}), Lifetime = NumberRange.new(0.9, 1.6), Speed = NumberRange.new(10, 18), Drag = 2, SpreadAngle = Vector2.new(10, 10),
			Rotation = NumberRange.new(0, 360), Rate = 16 * mult}, a)
	end
	d.lamp = part({Name = "LuzCara", Size = Vector3.one * 0.2, Transparency = 1}, folder) -- luz delante de la cara
	d.lampLuz = make("PointLight", {Color = Color3.fromRGB(255, 232, 196), Range = 60, Brightness = 1.6, Shadows = false}, d.lamp)
	d.contra = part({Name = "Contraluz", Size = Vector3.one * 0.2, Transparency = 1}, folder)
	make("PointLight", {Color = Color3.fromRGB(150, 196, 255), Range = 60, Brightness = 2.2, Shadows = false}, d.contra)
	d.luces = {}
	for i = 8, 48, 8 do
		local p = part({Name = "LuzCuerpo", Size = Vector3.one * 0.2, Transparency = 1}, folder)
		make("PointLight", {Color = Color3.fromRGB(206, 226, 235), Range = 44, Brightness = 1.1, Shadows = false}, p)
		d.luces[#d.luces + 1] = {p = p, i = i}
	end
	-- mientras es luz: silueta de oro y chispas que va dejando la cabeza
	d.brillo = make("Highlight", {FillColor = Color3.fromRGB(255, 212, 120), FillTransparency = 0.74, OutlineColor = Color3.fromRGB(255, 244, 214), OutlineTransparency = 0.6, DepthMode = Enum.HighlightDepthMode.Occluded, Adornee = model}, model)
	d.estela = make("ParticleEmitter", {Texture = "rbxasset://textures/particles/sparkles_main.dds", Color = ColorSequence.new(Color3.fromRGB(255, 246, 214), ORO), LightEmission = 1, LightInfluence = 0,
		Size = NumberSequence.new({NumberSequenceKeypoint.new(0, 3.4), NumberSequenceKeypoint.new(1, 0)}), Lifetime = NumberRange.new(0.8, 1.7), Speed = NumberRange.new(4, 20), SpreadAngle = Vector2.new(180, 180), Rate = 130 * mult}, d.lamp)
	d.sol = make("PointLight", {Color = ORO, Range = 60, Brightness = 5, Shadows = false}, d.contra)
	d.suaves = {}
	for _, p in ipairs(model:GetDescendants()) do
		if p:IsA("BasePart") then
			d.partes[#d.partes + 1] = p
			if p:IsA("MeshPart") and p.MaterialVariant ~= "EscamasDragon" and not p:FindFirstChildOfClass("SurfaceAppearance") then d.suaves[#d.suaves + 1] = {p = p, c = p.Color, m = p.Material, v = p.MaterialVariant} end
		end
	end
	ESCAMAS.EmissiveStrength = 0
	-- jirones de tormenta que se quedan enganchados detrás del cuerpo
	d.jirones = {}
	for _, l in ipairs(d.luces) do
		local nube = part({Name = "Nube", Size = Vector3.new(34, 10, 14), Transparency = 1}, folder)
		d.jirones[#d.jirones + 1] = {p = nube, i = l.i, e = make("ParticleEmitter", {Enabled = false, Texture = "rbxasset://textures/particles/smoke_main.dds", Color = ColorSequence.new(Color3.fromRGB(104, 118, 158), Color3.fromRGB(52, 60, 92)), LightInfluence = 0,
			Size = NumberSequence.new(20, 46), Transparency = NumberSequence.new({NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.3, 0.5), NumberSequenceKeypoint.new(0.7, 0.58), NumberSequenceKeypoint.new(1, 1)}),
			Lifetime = NumberRange.new(5, 8), Speed = NumberRange.new(2, 6), SpreadAngle = Vector2.new(180, 30), Rotation = NumberRange.new(0, 360), RotSpeed = NumberRange.new(-10, 10), Rate = 1.6 * mult, ZOffset = -6}, nube)}
	end
	return d
end

-- Energía: las escamas se encienden por dentro (mapa de luz), de la cabeza a la cola. nivel 0 = carne, 1 = pura luz
local function energia(d, nivel, dura)
	d.nivel = nivel
	-- la luz se multiplica por el verde de la escama: con este tinte sale oro
	ESCAMAS.EmissiveTint = Color3.new(1, 0.11, 0.02)
	for _, c in ipairs(d.cuerpo) do c.p.SurfaceAppearance.EmissiveTint = Color3.new(1, 0.08, 0.02) end
	tween(ESCAMAS, dura, {EmissiveStrength = nivel * 60}, Enum.EasingStyle.Sine)
	for n, c in ipairs(d.cuerpo) do
		task.delay((n - 1) * dura * 0.22, function() if d.nivel == nivel and c.p.Parent then tween(c.p.SurfaceAppearance, dura, {EmissiveStrength = nivel * 100}, Enum.EasingStyle.Sine) end end)
	end
	for _, o in ipairs(d.suaves) do -- crin, cuernos, bigotes, garras: no llevan mapa, se tiñen
		if nivel > 0.5 then o.p.Material, o.p.MaterialVariant = Enum.Material.Neon, "" end
		tween(o.p, dura, {Color = nivel > 0.5 and Color3.fromRGB(255, 176, 84) or o.c}, Enum.EasingStyle.Sine)
		if nivel <= 0.5 then o.p.Material, o.p.MaterialVariant = o.m, o.v end
	end
end
local function marco(p, atras, lomo) -- eje Z hacia la cola, Y hacia el lomo
	return CFrame.fromMatrix(p, lomo:Cross(atras).Unit, lomo, atras)
end
local function poseDragon(d, s, t)
	local dt = math.clamp(t - d.tAntes, 0, 1 / 20)
	d.tAntes = t
	for _ = 1, 2 do -- muelle del cuello: coge impulso, se lanza y rebota
		d.vl += ((d.meta - d.lanza) * 75 - d.vl * 10) * dt / 2
		d.lanza += d.vl * dt / 2
	end
	local suelta = 1 - math.exp(-2.6 * dt)
	d.vuela += ((d.enVuelo and 1 or 0) - d.vuela) * suelta
	d.abre += (d.boca - d.abre) * (1 - math.exp(-7 * dt))
	nado = 0.14 + 0.86 * d.vuela
	-- cabeza
	local u = uAt(s)
	local hp = enCurva(s, t)
	local sale = math.clamp((s - TOTAL) / 45, 0, 1)
	local ahead = (u < 0.9 or sale > 0) and (enCurva(s + 9, t) - hp).Unit or FRONT
	local calm = math.clamp((u - 0.8) / 0.2, 0, 1) * (1 - sale)
	calm = calm * calm * (3 - 2 * calm)
	hp += (RIGHT * math.sin(t * 0.62) * 6 + Vector3.yAxis * math.sin(t * 1.24) * 2.4 + FRONT * math.sin(t * 0.43) * 3.5) * calm -- se mece en ocho
	local look = ahead:Lerp((FRONT - Vector3.yAxis * (0.62 - 0.4 * d.boca)).Unit, calm).Unit
	if math.abs(look.Y) > 0.97 then look = (look + FRONT * 0.3).Unit end
	d.baseCF = CFrame.lookAt(hp, hp + look) -- sin impulso ni temblor: la cámara se guía por esta
	hp += look * d.lanza + Vector3.yAxis * math.max(0, -d.lanza) * 0.35
	local h = CFrame.lookAt(hp, hp + look) * CFrame.Angles(math.sin(t * 0.8) * 0.04 - math.clamp(d.lanza, -14, 9) * 0.021, math.sin(t * 0.55) * 0.12 * calm, math.sin(t * 0.7) * 0.05 - math.cos(t * 0.62) * 0.1 * calm)
	if d.boca > 0.5 then h *= CFrame.Angles(math.noise(t * 14, 3) * 0.06, math.noise(t * 14, 8) * 0.07, math.noise(t * 11, 5) * 0.05) end
	d.headCF = h
	d.head:PivotTo(h)
	d.melena.CFrame = h * CFrame.new(0, 0, 7) * CFrame.Angles(math.sin(t * 2.1) * 0.035 - d.abre * 0.1 + math.noise(t * 9, 2) * 0.09 * d.abre, math.sin(t * 1.6) * 0.045, 0) * CFrame.new(0, 0, -7) * d.melena0 -- la crin reacciona
	local cierra = (not d.despierto or t % 4.3 < 0.13) and 1 or 0 -- duerme hasta que abre los ojos; luego parpadea
	d.cerrado += (cierra - d.cerrado) * (1 - math.exp(-(d.despierto and t % 4.3 < 0.4 and 30 or 6) * dt))
	for _, o in ipairs(d.parpados) do
		local ab = 1 - d.cerrado -- al abrir se recoge hacia dentro, bajo la ceja
		o.p.Size = Vector3.one * (3.3 - 1.1 * ab)
		o.p.CFrame = h * CFrame.new((4.12 - 1.1 * ab) * o.x, 3.9 + 1.7 * ab, -4.55 + 1.2 * ab)
		o.p.Transparency = (d.oculta or d.cerrado < 0.06) and 1 or 0
	end
	d.jaw:PivotTo(h * CFrame.new(QUIJADA) * CFrame.Angles(-(0.05 + 0.025 * math.sin(t * 1.4) + d.boca * 0.62), 0, 0) * CFrame.new(-QUIJADA))
	d.lamp.Position = hp + look * 34 + Vector3.new(0, 10, 0) + h.RightVector * 14
	d.contra.Position = hp - look * 6 + Vector3.new(0, 20, 0) - h.RightVector * 16

	-- cuerpo: puntos, y luego un lomo que no da vueltas bruscas
	local nuca = h * NUCA
	local n = HUESOS * SECCIONES
	local pts, fr = {}, {}
	local s1 = s - 13
	local jp, jt = enCurva(s1 - CUELLO * PASO, t), nil
	jt = (enCurva(s1 - CUELLO * PASO + 2, t) - enCurva(s1 - CUELLO * PASO - 2, t)).Unit
	local p0, alcance = nuca.Position, (jp - nuca.Position).Magnitude
	local c1, c2 = p0 - nuca.LookVector * alcance * 0.4, jp + jt * alcance * 0.4
	for i = 0, n do
		if i <= CUELLO then
			local k = i / CUELLO
			local q = 1 - k
			pts[i] = p0 * q ^ 3 + c1 * 3 * q * q * k + c2 * 3 * q * k * k + jp * k ^ 3
		else
			pts[i] = enCurva(s1 - i * PASO, t)
		end
	end
	local lomo = nuca.UpVector
	local quiero = (Vector3.yAxis * 0.95 - FRONT * 0.35).Unit
	for i = 0, n do
		local a = i == 0 and nuca.LookVector * -1 or ((pts[math.min(i + 1, n)] - pts[i - 1]))
		a = a.Magnitude > 0.01 and a.Unit or Vector3.yAxis * -1
		local prev = lomo - a * lomo:Dot(a)
		prev = prev.Magnitude > 0.01 and prev.Unit or lomo
		local w = quiero - a * quiero:Dot(a)
		lomo = prev + w * (i == 0 and 0 or 0.35) * w.Magnitude
		lomo = (lomo - a * lomo:Dot(a)).Unit
		fr[i] = marco(pts[i], a, lomo)
	end
	d.fr = fr
	for k, sec in ipairs(d.cuerpo) do
		local o = (k - 1) * HUESOS
		local medio = fr[o + 8]
		local inv = medio:Inverse()
		sec.p.CFrame = medio
		for j = 0, HUESOS do sec.h[j].CFrame = inv * fr[o + j] end
	end
	for _, j in ipairs(d.jirones) do j.p.Position = fr[j.i].Position - FRONT * 24 + Vector3.new(0, 4, 0) end
	for _, l in ipairs(d.luces) do l.p.Position = fr[l.i].Position + FRONT * 17 + Vector3.new(0, 6, 0) end
	for _, c in ipairs(d.patas) do
		local f = fr[c.i]
		local mece = math.sin(t * 1.1 + c.i + c.x) * 0.14 * (1 - d.vuela)
		local brazada = math.sin(t * 3.2 + c.i + c.x * 1.4) * 0.42 * d.vuela -- volando las recoge y rema; al rugir las abre
		c.m:PivotTo(f * CFrame.new(c.x * 4.6, -1.6, 0) * CFrame.Angles(0.25 + mece - 1.25 * d.vuela + brazada + 0.55 * d.abre, c.x * (0.1 - 0.35 * d.abre), c.x * (0.12 + mece * 0.5 + 0.42 * d.abre)))
	end
	-- bigotes: salen hacia delante y se doblan hacia atrás, ondeando
	for _, b in ipairs(d.bigotes) do
		local p = Vector3.new(3.1 * b.x, 0.2, -20.4)
		local medio = h
		b.p.CFrame = medio
		for j = 0, 10 do
			local k = j / 10
			local e = math.min(1, k * 2.2)
			local dir = Vector3.new(b.x * (0.95 - 0.5 * e + 0.35 * math.sin(t * 1.7 - j * 0.6 + b.x) * k), -0.05 - 0.35 * e + 0.5 * math.sin(t * 1.3 - j * 0.55) * k, -0.55 + 1.35 * e).Unit
			local der = Vector3.yAxis:Cross(dir).Unit
			b.h[j].CFrame = CFrame.fromMatrix(p, der, dir:Cross(der), dir)
			p += dir * 4
		end
	end
end

-- estrellas de una esfera (i = 7 es la del centro: la de cuatro)
local STARS = {1, 2, 3, 5, 6, 7, 4}
local function starFace(ball, i)
	local n = STARS[i]
	local bb = make("BillboardGui", {Size = UDim2.fromScale(1.9, 1.9), StudsOffset = Vector3.new(0, 0, 1.05), LightInfluence = 0}, ball)
	local ring = n >= 6 and n - 1 or n
	local size = n == 1 and 0.46 or (n <= 3 and 0.34 or 0.27)
	local rad = n == 1 and 0 or (n <= 3 and 0.19 or 0.25)
	for k = 0, ring - 1 + (n >= 6 and 1 or 0) do
		local a = -math.pi / 2 + k / ring * math.pi * 2 + ((n == 2 and math.pi / 2) or (n == 4 and math.pi / 4) or 0)
		local d = k == ring and 0 or rad
		make("TextLabel", {AnchorPoint = C, Position = UDim2.fromScale(0.5 + math.cos(a) * d, 0.5 + math.sin(a) * d), Size = UDim2.fromScale(size, size), BackgroundTransparency = 1, Text = "★", TextScaled = true,
			Font = Enum.Font.GothamBold, TextColor3 = Color3.fromRGB(150, 14, 10)}, bb)
	end
end

-- ═════ Cielo ═════
local sky -- valores de día, para devolverlos
local tint
local function night(on)
	if on then
		if sky then return end
		Lighting:SetAttribute("CieloOcupado", true) -- CieloVivo se aparta
		local atm = Lighting:FindFirstChildOfClass("Atmosphere")
		sky = {clock = Lighting.ClockTime, bright = Lighting.Brightness, out = Lighting.OutdoorAmbient, amb = Lighting.Ambient, atm = atm, density = atm and atm.Density, color = atm and atm.Color, decay = atm and atm.Decay}
		tint = make("ColorCorrectionEffect", {Name = "CieloDragon"}, Lighting)
		tween(Lighting, 2.4, {ClockTime = sky.clock > 12 and 23.9 or 0, Brightness = 2, OutdoorAmbient = Color3.fromRGB(150, 164, 196), Ambient = Color3.fromRGB(128, 138, 168)}, Enum.EasingStyle.Sine)
		if atm then tween(atm, 2.4, {Color = Color3.fromRGB(38, 52, 78), Decay = Color3.fromRGB(18, 24, 44)}) end
		tween(tint, 2.4, {TintColor = Color3.fromRGB(222, 232, 255), Contrast = -0.06})
	elseif sky then
		local s = sky
		sky = nil
		tween(Lighting, 2.6, {ClockTime = s.clock, Brightness = s.bright, OutdoorAmbient = s.out, Ambient = s.amb}, Enum.EasingStyle.Sine)
		if s.atm then tween(s.atm, 2.6, {Color = s.color, Decay = s.decay}) end
		local tt = tint
		tween(tt, 2.6, {TintColor = Color3.new(1, 1, 1), Contrast = 0})
		task.delay(2.7, function() tt:Destroy() if not sky then Lighting:SetAttribute("CieloOcupado", nil) end end)
	end
end

local function flash(strength)
	if not tint or not tint.Parent then return end
	if GuiService.ReducedMotionEnabled then strength *= 0.25 end
	tint.Brightness = strength
	tween(tint, 0.45, {Brightness = 0})
end
-- rayo que cae del cielo al altar o a su alrededor
local function bolt(folder, to, fuerza, grueso)
	grueso = grueso or 1
	local function tramo(p, q, g)
		local len = (q - p).Magnitude
		local cf = CFrame.lookAt((p + q) / 2, q)
		for _, c in ipairs({{g, Color3.fromRGB(244, 248, 255), 0}, {g * 3.6, Color3.fromRGB(120, 164, 255), 0.72}}) do -- alma blanca y halo azul
			local seg = part({Size = Vector3.new(c[1], c[1], len + g * 0.4), Color = c[2], Material = Enum.Material.Neon, Transparency = c[3], CFrame = cf}, folder)
			tween(seg, 0.4, {Transparency = 1, Size = Vector3.new(0.1, 0.1, len)}, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
			task.delay(0.45, seg.Destroy, seg)
		end
	end
	local function lado(a) return Vector3.new(math.random(-100, 100), 0, math.random(-100, 100)) / 100 * a end
	local from = to + Vector3.new(math.random(-40, 40), 190, math.random(-40, 40))
	local last, n = from, 11
	for i = 1, n do
		local p = from:Lerp(to, i / n) + (i < n and lado(11) or Vector3.zero)
		tramo(last, p, 0.9 * grueso)
		if i == 3 or i == 5 or i == 8 then -- rama que se pierde en el aire
			local q = p
			local hacia = lado(1)
			for k = 1, 3 do
				local z = q + hacia * 15 + lado(6) - Vector3.new(0, 11, 0)
				tramo(q, z, (0.55 - k * 0.12) * grueso)
				q = z
			end
		end
		last = p
	end
	flash(fuerza or 0.28)
end

-- ═════ Cámara de quien invoca ═════
local camConn
local savedCam -- dónde estaba la cámara respecto al personaje, para devolverla igual
local hidden = {} -- interfaz que se quitó durante la escena
local KEEP = {DeseosDragon = true, BandasCine = true, KamehamehaMenuWipe = true}
local function releaseCamera()
	if not camConn then return end
	camConn:Disconnect()
	camConn = nil
	local bands = player.PlayerGui:FindFirstChild("BandasCine")
	if bands then
		for _, f in ipairs(bands:GetChildren()) do if f:IsA("Frame") then tween(f, 0.5, {Size = UDim2.fromScale(1, 0)}) end end
		task.delay(0.55, bands.Destroy, bands)
	end
	player:SetAttribute("EnEscena", nil)
	local cam = workspace.CurrentCamera
	local char = player.Character
	local root = char and char:FindFirstChild("HumanoidRootPart")
	if root and savedCam then
		cam.CFrame = savedCam + root.Position
		cam.Focus = CFrame.new(root.Position)
	end
	cam.CameraType = Enum.CameraType.Custom
	cam.FieldOfView = 70
	for _, g in ipairs(hidden) do if g.Parent then g.Enabled = true end end
	table.clear(hidden)
end
local function takeCamera(state)
	releaseCamera()
	local char = player.Character
	local root = char and char:FindFirstChild("HumanoidRootPart")
	player:SetAttribute("EnEscena", true) -- Controls no lanza técnicas mientras tanto
	savedCam = root and workspace.CurrentCamera.CFrame - root.Position or nil
	for _, g in ipairs(player.PlayerGui:GetChildren()) do
		if g:IsA("ScreenGui") and g.Enabled and not KEEP[g.Name] then g.Enabled = false table.insert(hidden, g) end
	end
	local bands = make("ScreenGui", {Name = "BandasCine", ResetOnSpawn = false, ScreenInsets = Enum.ScreenInsets.None, DisplayOrder = 40}, player.PlayerGui)
	for _, y in ipairs({0, 1}) do
		local f = make("Frame", {AnchorPoint = Vector2.new(0, y), Position = UDim2.fromScale(0, y), Size = UDim2.fromScale(1, 0), BackgroundColor3 = Color3.new(), BorderSizePixel = 0}, bands)
		tween(f, 0.8, {Size = UDim2.fromScale(1, 0.09)})
	end
	local limit = os.clock() + 75 -- pase lo que pase, la cámara vuelve
	local UP = Vector3.yAxis
	local function suave(x) x = math.clamp(x, 0, 1) return x * x * (3 - 2 * x) end
	local function plaza(p, y) -- que la cámara nunca quede bajo el suelo
		local h = workspace:Raycast(Vector3.new(p.X, 90, p.Z), Vector3.new(0, -140, 0), state.rayos)
		return h and Vector3.new(p.X, math.max(p.Y, h.Position.Y + (y or 2.5)), p.Z) or p
	end
	state.rayos = RaycastParams.new()
	state.rayos.FilterDescendantsInstances = {state.folder}
	state.rayos.FilterType = Enum.RaycastFilterType.Exclude
	local antes = os.clock()
	camConn = RunService.RenderStepped:Connect(function()
		local cam = workspace.CurrentCamera
		local t = os.clock() - state.t0
		local dt = os.clock() - antes
		antes = os.clock()
		if os.clock() > limit then releaseCamera() return end
		cam.CameraType = Enum.CameraType.Scriptable
		local d = state.dragon
		local h = d and d.headCF and d.baseCF
		local ojo, foco, fov, giro = nil, nil, 60, 0
		local function entero(k) -- el dragón de cuerpo entero, desde abajo
			return plaza(BASE + FRONT * (168 - 8 * k) + RIGHT * (20 * math.sin(t * 0.12)) + UP * (10 + 2 * math.sin(t * 0.3)), 5), BASE + UP * 66, 62
		end
		if state.fin then -- despedida
			local e = os.clock() - state.fin
			if e < 1.75 and h then -- los ojos arden, coge aire y ruge
				local q = suave(e / 1.75)
				ojo, foco, fov = h * Vector3.new(19 - 5 * q, 5 - 9 * q, -50 - 14 * q), h * Vector3.new(0, 1, -5), 46 + 8 * q
				state.foco = h.Position
			elseif e < F_CIELO and h then -- despega por encima de las nubes, visto desde el suelo
				local q = (e - 1.75) / (F_CIELO - 1.75)
				ojo = plaza(BASE - FRONT * (84 - 8 * q) + RIGHT * 26 + UP * 5, 4)
				state.foco = state.foco:Lerp(d.headCF.Position, 0.12)
				foco, fov, giro = BASE + UP * 60 + (state.foco - BASE - UP * 60) * 0.8, 80 - 16 * q, -5 + 8 * q
			elseif e < F_SUELO and state.meta then -- arriba: el dragón se deshace en una estrella y las esferas dan vueltas
				local m, q = state.meta, (e - F_CIELO) / (F_SUELO - F_CIELO)
				local golpe = suave((e - F_ESTALLA) / 0.5)
				ojo = m + RIGHT * (112 - 26 * q + 40 * golpe) - UP * (26 - 8 * q) + FRONT * (34 - 50 * q)
				foco, fov, giro = m - (FRONT * 0.5 + UP * 0.87) * 26 * (1 - suave(q * 1.3)), 64 - 12 * q + 26 * golpe, 6 - 9 * q
			else -- desde el suelo: siete estelas cruzan el cielo sobre el guerrero
				local q = suave((e - F_SUELO) / 1.6)
				local yo = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
				local p = yo and yo.Position or BASE + UP * 3
				ojo = plaza(p - FRONT * (9 + 2 * q) - RIGHT * 2.5 - UP * 1.6, 1.1)
				foco, fov = ojo + FRONT * 80 + UP * (60 - 20 * q), 88 - 6 * q
			end
		elseif t < T_LUZ or not h then -- 1: las esferas despiertan una a una
			local q = suave(t / T_LUZ)
			local a = 1.5 - 1.25 * q
			ojo = BASE + (FRONT * math.cos(a) + RIGHT * math.sin(a)) * (15 - 4.5 * q) + UP * (2.2 + 2.2 * q)
			foco, fov, giro = BASE + UP * (0.6 + 1.2 * q), 48 + 10 * q, 4 - 4 * q
		elseif t < 5.1 then -- 2: la columna sube al cielo y la vista va con ella
			local q = suave((t - T_LUZ) / 1.7)
			ojo, foco, fov = plaza(BASE + FRONT * (30 + 10 * q) + RIGHT * 16 + UP * 3), BASE + UP * (6 + 74 * q), 74
		elseif t < 7.2 then -- 3: volando pegados a la serpiente de luz
			local q = (t - 5.1) / 2.1
			local a = h.LookVector
			local lado = a:Cross(UP)
			lado = lado.Magnitude > 0.1 and lado.Unit or RIGHT
			ojo, foco, fov, giro = h.Position - a * (46 - 14 * q) + lado * (26 - 40 * q) + UP * (12 - 4 * q), h.Position + a * 12, 72, -10 + 18 * q
		elseif t < 8.9 and player.Character and player.Character:FindFirstChild("HumanoidRootPart") then -- 3b: detrás del guerrero, pequeño ante el dragón
			local q = (t - 7.2) / 1.7
			local yo = player.Character.HumanoidRootPart.Position
			local v = Vector3.new(yo.X - BASE.X, 0, yo.Z - BASE.Z)
			v = v.Magnitude > 1 and v.Unit or -FRONT
			ojo = plaza(yo + v * (15 - 3 * q) + v:Cross(UP) * 3.4 - UP * 1.4, 1.2)
			state.foco = (state.foco or h.Position):Lerp(h.Position, 0.06)
			foco, fov, giro = BASE + UP * 13 + (state.foco - BASE) * 0.1, 92 - 6 * q, 3 - 5 * q
		elseif t < T_CARNE - 0.1 then -- 4: se enrosca entre los rayos, visto desde el suelo
			local q = (t - 8.9) / (T_CARNE - 9)
			ojo, foco, fov = plaza(BASE + FRONT * 104 + RIGHT * (-44 + 10 * q) + UP * 3), BASE + UP * (56 + 14 * q), 78 - 4 * q
		elseif t < T_OJOS - 0.6 and d.fr then -- 5: las escamas pasan rozando la cámara
			local q = (t - T_CARNE) / (T_OJOS - 0.6 - T_CARNE)
			local i = 30 - 20 * suave(q)
			local a = math.floor(i)
			local f = d.fr[a]:Lerp(d.fr[a + 1], i - a)
			ojo, foco, fov, giro = f.Position + FRONT * (23 - 3 * q) + UP * 5 + f.LookVector * -10, f.Position + f.LookVector * 14, 58, 7 - 10 * q
		elseif t < T_RUGE then -- 6: a oscuras, muy cerca; los ojos se encienden
			local q = suave((t - T_OJOS + 0.6) / (T_RUGE - T_OJOS + 0.6))
			ojo, foco, fov = h * Vector3.new(-15 + 3 * q, 5.5, -28 + 4 * q), h * Vector3.new(-1, 3.4, -6), 42 - 6 * q
		elseif t < T_FIN - 0.1 then -- 7: el rugido, de frente
			local q = (t - T_RUGE) / (T_FIN - T_RUGE)
			ojo, foco, fov, giro = h * Vector3.new(27 - 5 * q, 9, -44 - 14 * q), h * Vector3.new(0, 0, -7), 50 + 8 * q, -5
		else -- 8: entero, mientras se elige el deseo
			local q = suave((t - T_FIN + 0.1) / 2.6)
			ojo, foco, fov = entero(0)
			local c = suave((t - T_FIN - 3.4) / 6) -- luego se acerca despacio a la cara
			ojo, foco, fov = ojo:Lerp(BASE + FRONT * 118 - RIGHT * 34 + UP * 72, c), foco:Lerp(BASE + FRONT * 10 + UP * 92, c), fov - 6 * c
			local ho, hf = h * Vector3.new(22, 9, -58), h * Vector3.new(0, 0, -7)
			ojo, foco, fov, giro = ho:Lerp(ojo, q), hf:Lerp(foco, q), 58 + (fov - 58) * q, -5 * (1 - q)
		end
		tiembla *= math.exp(-2.4 * dt)
		local j = GuiService.ReducedMotionEnabled and 0 or 0.0035 + tiembla * 0.03
		cam.FieldOfView = fov
		cam.CFrame = CFrame.lookAt(ojo, foco) * CFrame.Angles(math.noise(t * (1 + tiembla * 9), 1) * j, math.noise(t * (1 + tiembla * 9), 7) * j, math.rad(giro) + math.noise(t * 6, 4) * j * 0.5)
	end)
end

-- ═════ Tarjetas de deseos ═════
local OPTIONS = {
	{id = "poder", title = "Más poder", desc = "Sube un nivel ahora mismo", color = Color3.fromRGB(255, 124, 28)},
	{id = "vida", title = "Vitalidad", desc = "Cura la vida y el ki de todos", color = Color3.fromRGB(46, 178, 82)},
	{id = "ki", title = "Ki infinito", desc = "Tu ki no se gasta en 60 segundos", color = Color3.fromRGB(40, 140, 230)},
}
local panel
local function closePanel()
	if panel then panel:Destroy() panel = nil end
end
local function openPanel(seconds)
	closePanel()
	panel = make("ScreenGui", {Name = "DeseosDragon", ResetOnSpawn = false, DisplayOrder = 60, ZIndexBehavior = Enum.ZIndexBehavior.Sibling}, player.PlayerGui)
	local mine = panel
	local root = make("Frame", {AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -22), Size = UDim2.fromOffset(780, 196), BackgroundTransparency = 1}, panel)
	local fit = make("UIScale", {}, root)
	local function resize()
		local v = workspace.CurrentCamera.ViewportSize
		fit.Scale = math.clamp(math.min((v.X - 40) / 780, v.Y / 560), 0.42, 1.15)
	end
	resize()
	local sizeConn = workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(resize)
	panel.Destroying:Connect(function() sizeConn:Disconnect() end)
	local line = make("TextLabel", {AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromScale(0.5, 0), Size = UDim2.fromOffset(780, 44), BackgroundTransparency = 1, FontFace = TITLE, TextSize = 38, TextColor3 = CREAM,
		Text = "Soy Shenlong. Dime tu deseo y lo haré realidad."}, root)
	make("UIStroke", {Color = INK, Thickness = 1.8}, line)
	local sent = false
	local cards = {}
	local function choose(i)
		if sent then return end
		sent = true
		wish:FireServer(OPTIONS[i].id)
		for j, c in ipairs(cards) do
			tween(c.scale, 0.25, {Scale = j == i and 1.08 or 0.85}, Enum.EasingStyle.Back)
			if j ~= i then tween(c.card, 0.25, {GroupTransparency = 0.7}) end
		end
		task.delay(0.7, function() if panel == mine then closePanel() end end)
	end
	for i, o in ipairs(OPTIONS) do
		local holder = make("Frame", {Position = UDim2.fromOffset((i - 1) * 264, 58), Size = UDim2.fromOffset(252, 134), BackgroundTransparency = 1}, root)
		local card = make("CanvasGroup", {AnchorPoint = C, Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.fromRGB(18, 21, 28), BorderSizePixel = 0}, holder)
		make("UIStroke", {Color = INK, Thickness = 2}, card)
		local scale = make("UIScale", {Scale = 0.4}, card)
		make("Frame", {Size = UDim2.new(1, 0, 0, 58), BackgroundColor3 = o.color:Lerp(INK, 0.4), BorderSizePixel = 0}, card)
		local tl = make("TextLabel", {Position = UDim2.fromOffset(16, 0), Size = UDim2.new(1, -32, 0, 58), BackgroundTransparency = 1, FontFace = TITLE, TextSize = 34, TextColor3 = Color3.new(1, 1, 1), Text = o.title,
			TextXAlignment = Enum.TextXAlignment.Left}, card)
		make("UIStroke", {Color = INK, Thickness = 1.35}, tl)
		make("TextLabel", {Position = UDim2.fromOffset(16, 64), Size = UDim2.new(1, -32, 0, 62), BackgroundTransparency = 1, FontFace = BODY, TextSize = 20, TextColor3 = CREAM, Text = o.desc, TextWrapped = true,
			TextXAlignment = Enum.TextXAlignment.Left}, card)
		local hit = make("TextButton", {Name = "Deseo_" .. o.id, Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Text = "", ZIndex = 5}, holder)
		cards[i] = {card = card, scale = scale}
		hit.Activated:Connect(function() choose(i) end)
		hit.MouseEnter:Connect(function() if not sent then tween(scale, 0.12, {Scale = 1.05}) end end)
		hit.MouseLeave:Connect(function() if not sent then tween(scale, 0.12, {Scale = 1}) end end)
		task.delay(0.1 * i, function() if card.Parent then tween(scale, 0.3, {Scale = 1}, Enum.EasingStyle.Back) end end)
		if i == 1 and UIS.PreferredInput == Enum.PreferredInput.Gamepad then GuiService.SelectedObject = hit end
	end
	local keys = {[Enum.KeyCode.One] = 1, [Enum.KeyCode.Two] = 2, [Enum.KeyCode.Three] = 3}
	local keyConn = UIS.InputBegan:Connect(function(input) if keys[input.KeyCode] then choose(keys[input.KeyCode]) end end)
	panel.Destroying:Connect(function() keyConn:Disconnect() end)
	task.spawn(function()
		local stop = os.clock() + seconds
		while panel == mine and not sent do
			local left = math.ceil(stop - os.clock())
			if left <= 10 then line.Text = "Dime tu deseo… " .. math.max(left, 0) end
			if left <= 0 then closePanel() break end
			task.wait(0.2)
		end
	end)
end

-- ═════ La escena ═════
local scene
local function clear(s)
	if s.conn then s.conn:Disconnect() end
	s.folder:Destroy()
	if scene == s then scene = nil end
end

local calma -- viento de siempre, para devolverlo al final
local function viento(on)
	if on and not calma then
		calma = workspace.GlobalWind
		workspace.GlobalWind = FRONT * 38
	elseif not on and calma then
		workspace.GlobalWind, calma = calma, nil
	end
end
-- las voces y los golpes se quedan cargados: la primera vez que suena un audio nuevo tarda un tercio de segundo en salir
local banco = make("Folder", {Name = "BancoShenlong"}, game:GetService("SoundService"))
for _, id in ipairs({PULSO, LLAMADA, MARCHA, VOZ_DESEO, VOZ_CONCEDIDO, RUGIDO, THUNDER, BOOM}) do make("Sound", {SoundId = id, Volume = 0}, banco) end
local function calentar() for _, o in ipairs(banco:GetChildren()) do o:Play() end end -- mudos: solo para que estén a punto
local function start(who)
	calentar()
	if scene then clear(scene) end
	local folder = make("Folder", {Name = "DragonDeLosDeseos"}, workspace)
	local s = {folder = folder, t0 = os.clock(), who = who}
	scene = s
	night(true)
	sound(THUNDER, 0.5, 0.9, 16)
	tiembla = 0
	s.dragon = buildDragon(folder) -- desde ya, bajo el altar: así sus texturas están listas al salir
	poseDragon(s.dragon, -40, 0)
	do -- escondido bajo el mapa hasta que nace (los modelos, por su pivote: así vuelven enteros)
		local d, abajo = s.dragon, Vector3.new(0, 400, 0)
		for _, m in ipairs({d.head, d.jaw}) do m:PivotTo(m:GetPivot() - abajo) end
		for _, c in ipairs(d.patas) do c.m:PivotTo(c.m:GetPivot() - abajo) end
		for _, c in ipairs(d.cuerpo) do c.p.CFrame -= abajo end
		for _, c in ipairs(d.bigotes) do c.p.CFrame -= abajo end
		d.lamp.Position -= abajo
		d.contra.Position -= abajo
	end
	s.dragon.estela.Enabled = false
	task.spawn(function() pcall(function() game:GetService("ContentProvider"):PreloadAsync({s.dragon.model}) end) end)
	s.dragon.headCF = nil
	energia(s.dragon, 1, 0.05)
	if who == player then takeCamera(s) end

	-- las siete esferas en sus huecos
	s.balls = {}
	for i = 1, 7 do
		local a = i / 7 * math.pi * 2
		local p = i == 7 and Vector3.zero or Vector3.new(math.cos(i / 6 * math.pi * 2), 0, math.sin(i / 6 * math.pi * 2)) * 3.7
		local b = part({Shape = Enum.PartType.Ball, Size = Vector3.one * 1.9, Color = Color3.fromRGB(236, 118, 14), Material = Enum.Material.Glass, Transparency = 0.1, Reflectance = 0.2, Position = BASE + p + Vector3.new(0, 7, 0)}, folder)
		starFace(b, i)
		tween(b, 0.5 + i * 0.09, {Position = BASE + p + Vector3.new(0, 0.7, 0)}, Enum.EasingStyle.Bounce)
		s.balls[i] = b
	end
	-- columna de luz
	local pillar = part({Shape = Enum.PartType.Cylinder, Size = Vector3.new(1, 0.5, 0.5), Color = Color3.fromRGB(255, 240, 200), Material = Enum.Material.Neon, Transparency = 0.2,
		CFrame = CFrame.new(BASE) * CFrame.Angles(0, 0, math.rad(90))}, folder)
	local halo = part({Shape = Enum.PartType.Cylinder, Size = Vector3.new(1, 0.5, 0.5), Color = Color3.fromRGB(255, 222, 160), Material = Enum.Material.Neon, Transparency = 0.86,
		CFrame = CFrame.new(BASE) * CFrame.Angles(0, 0, math.rad(90))}, folder)
	s.pillar, s.halo = pillar, halo
	make("PointLight", {Color = Color3.fromRGB(255, 220, 120), Range = 46, Brightness = 0.9}, s.balls[7])
	local sparks = make("ParticleEmitter", {Texture = "rbxasset://textures/particles/sparkles_main.dds", Color = ColorSequence.new(Color3.fromRGB(255, 246, 200), Color3.fromRGB(255, 190, 60)),
		Size = NumberSequence.new({NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(0.2, 1.6), NumberSequenceKeypoint.new(1, 0)}), Lifetime = NumberRange.new(1.4, 2.6), Speed = NumberRange.new(18, 40),
		EmissionDirection = Enum.NormalId.Top, SpreadAngle = Vector2.new(24, 24), Rate = 40 * mult, LightEmission = 1}, part({Size = Vector3.new(10, 1, 10), Transparency = 1, Position = BASE}, folder))
	s.sparks = sparks

	local function step(at, fn) task.delay(at, function() if scene == s and not s.leaving then fn() end end) end
	for i = 1, 7 do -- cada esfera despierta con un latido
		step(0.7 + i * 0.3, function()
			s.balls[i]:SetAttribute("Viva", true)
			local aro = part({Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.12, 2, 2), Color = ORO, Material = Enum.Material.Neon, Transparency = 0.35, CFrame = CFrame.new(s.balls[i].Position - Vector3.new(0, 0.75, 0)) * CFrame.Angles(0, 0, math.rad(90))}, folder)
			tween(aro, 0.6, {Size = Vector3.new(0.05, 11, 11), Transparency = 1})
			task.delay(0.65, aro.Destroy, aro)
			tiembla = math.max(tiembla, 0.15 + i * 0.05)
			sound(BOOM, 0.16 + i * 0.03, 1.5 - i * 0.07, 4)
			sound(PULSO, 0.9, 1.7 + i * 0.1, 3, GOLPE_PULSO) -- cada una, un poco más aguda
		end)
	end
	step(3.56, function() -- y ya no dejan de latir juntas
		s.coro = make("Sound", {Name = "CoroEsferas", SoundId = PULSO, Looped = true, Volume = 0.75, PlaybackSpeed = LATIDO}, folder)
		s.coro:Play()
	end)
	step(T_LUZ, function()
		sound(LLAMADA, 0.8, 1, 6)
		viento(true)
		local h = 420
		local up = CFrame.new(BASE + Vector3.new(0, h / 2, 0)) * CFrame.Angles(0, 0, math.rad(90))
		tween(pillar, 0.4, {Size = Vector3.new(h, 6, 6), CFrame = up}, Enum.EasingStyle.Quart)
		tween(halo, 0.5, {Size = Vector3.new(h, 14, 14), CFrame = up}, Enum.EasingStyle.Quart)
		flash(0.5)
		tiembla = 1
		sound(BOOM, 0.8, 0.7)
	end)
	for i, at in ipairs({3.4, 4.3, 5.6, 6.7, 7.6, 8.2, 8.8, 9.5, 10.1, 10.7}) do
		step(at, function()
			local a = i * 2.3
			bolt(folder, BASE + Vector3.new(math.cos(a) * (34 + i * 6), -4, math.sin(a) * (34 + i * 6)))
			sound(THUNDER, 0.3 + (i % 3) * 0.08, 0.85 + (i * 0.37 % 1) * 0.4, 7) -- cada rayo con su trueno
		end)
	end
	step(T_LUZ, function() -- niebla de mar alrededor del altar
		local fog = make("ParticleEmitter", {Texture = "rbxasset://textures/particles/smoke_main.dds", Color = ColorSequence.new(Color3.fromRGB(150, 176, 214)), LightInfluence = 0.6,
			Size = NumberSequence.new(10, 26), Transparency = NumberSequence.new({NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.25, 0.82), NumberSequenceKeypoint.new(1, 1)}),
			Lifetime = NumberRange.new(4, 6), Speed = NumberRange.new(6, 12), SpreadAngle = Vector2.new(180, 8), Rotation = NumberRange.new(0, 360), RotSpeed = NumberRange.new(-12, 12), Rate = 14 * mult},
			part({Size = Vector3.new(44, 1, 44), Transparency = 1, Position = BASE}, folder))
		task.delay(7, function() fog.Enabled = false end)
	end)
	step(0.6, function() -- nubes de tormenta que giran sobre el altar, con relámpagos dentro
		local storm = part({Size = Vector3.new(250, 8, 250), Transparency = 1, Position = BASE + Vector3.new(0, ALTO + 46, 0)}, folder)
		s.storm = make("ParticleEmitter", {LockedToPart = true, Texture = "rbxasset://textures/particles/smoke_main.dds", Color = ColorSequence.new(Color3.fromRGB(58, 66, 88), Color3.fromRGB(30, 34, 50)), LightInfluence = 0.4,
			Size = NumberSequence.new(44, 80), Transparency = NumberSequence.new({NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.2, 0.45), NumberSequenceKeypoint.new(0.75, 0.5), NumberSequenceKeypoint.new(1, 1)}),
			Lifetime = NumberRange.new(9, 13), Speed = NumberRange.new(1, 4), SpreadAngle = Vector2.new(180, 180), Rotation = NumberRange.new(0, 360), RotSpeed = NumberRange.new(-8, 8), Rate = 9 * mult}, storm)
		task.spawn(function()
			while storm.Parent and not s.leaving do
				task.wait(0.8 + math.random() * 2.4)
				if not storm.Parent or s.leaving then break end
				local a = math.random() * math.pi * 2
				local spark = part({Size = Vector3.one, Transparency = 1, Position = BASE + Vector3.new(math.cos(a) * 80, ALTO + 34, math.sin(a) * 80)}, folder)
				local l = make("PointLight", {Color = Color3.fromRGB(170, 200, 255), Range = 60, Brightness = GuiService.ReducedMotionEnabled and 1 or 5, Shadows = false}, spark)
				tween(l, 0.4, {Brightness = 0})
				task.delay(0.5, spark.Destroy, spark)
				if os.clock() - s.t0 > T_FIN + 1 and math.random() < 0.6 then
					bolt(folder, BASE - FRONT * math.random(170, 260) + RIGHT * math.random(-190, 190), 0.07, 1.7)
					task.delay(0.35, sound, THUNDER, 0.13, 0.6 + math.random() * 0.2, 10) -- lejos: llega después y apagado
				end
			end
		end)
	end)
	step(T_NACE, function() -- sale de golpe: el aire barre el suelo
		s.born = os.clock()
		s.dragon.estela.Enabled = true
		s.dragon.enVuelo = true
		for _, j in ipairs(s.dragon.jirones) do j.e.Enabled = true end
		tiembla = 1.5
		local suelo = make("ParticleEmitter", {Enabled = false, Texture = "rbxasset://textures/particles/smoke_main.dds", Color = ColorSequence.new(Color3.fromRGB(206, 196, 170)), LightInfluence = 0.8, Drag = 2.4,
			Size = NumberSequence.new(3, 20), Transparency = NumberSequence.new({NumberSequenceKeypoint.new(0, 0.5), NumberSequenceKeypoint.new(1, 1)}), Lifetime = NumberRange.new(1.2, 2.2), Speed = NumberRange.new(50, 85),
			EmissionDirection = Enum.NormalId.Front, SpreadAngle = Vector2.new(180, 5), Rotation = NumberRange.new(0, 360), RotSpeed = NumberRange.new(-40, 40)}, part({Size = Vector3.new(8, 1, 8), Transparency = 1, Position = BASE}, folder))
		suelo:Emit(math.floor(46 * mult))
	end)
	step(T_CARNE + 0.9, function() s.dragon.enVuelo = false end)
	step(T_CARNE - 0.15, function() -- destello: la luz se vuelve carne
		flash(0.75)
		tiembla = 1
		sound(BOOM, 0.9, 0.6)
		local d = s.dragon
		tween(d.brillo, 1.3, {FillTransparency = 1, OutlineTransparency = 1}, Enum.EasingStyle.Sine)
		energia(d, 0, 0.9) -- la luz se apaga de la cabeza a la cola
		task.delay(1.35, function() d.brillo.Enabled = false end)
		tween(d.sol, 1.6, {Brightness = 0})
		d.estela:Emit(math.floor(160 * mult))
		d.estela.Enabled = false
		tween(pillar, 1.6, {Size = Vector3.new(420, 0.8, 0.8), Transparency = 0.9})
		tween(halo, 1.6, {Size = Vector3.new(420, 7, 7), Transparency = 0.96})
	end)
	step(T_OJOS - 0.6, function() tween(s.dragon.lampLuz, 0.2, {Brightness = 0.35}) end) -- la cara queda en sombra
	step(T_OJOS, function() -- abre los ojos
		s.dragon.despierto = true
		bolt(folder, BASE - FRONT * 90 + RIGHT * 50)
		for _, o in ipairs(s.dragon.ojos) do
			o.Iris.Color3 = Color3.new(9, 6, 5)
			tween(o.Iris, 0.9, {Color3 = Color3.new(2.6, 2.2, 2.2)}) -- fogonazo y se queda en brasa
			make("ParticleEmitter", {Name = "Fulgor", Texture = "rbxasset://textures/particles/sparkles_main.dds", Color = ColorSequence.new(Color3.fromRGB(255, 50, 20)), LightEmission = 1, LightInfluence = 0, LockedToPart = true, ZOffset = 1.4,
				Size = NumberSequence.new(5.5), Transparency = NumberSequence.new({NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.5, 0.82), NumberSequenceKeypoint.new(1, 1)}), Lifetime = NumberRange.new(0.8), Speed = NumberRange.new(0), Rate = 5}, make("Attachment", {}, o))
			tween(o.Brasa, 0.25, {Brightness = 4})
		end
		sound(THUNDER, 0.5, 0.7, 10)
	end)
	step(T_RUGE - 0.75, function() -- coge aire: echa la cabeza atrás
		s.boca = 0.12
		s.dragon.meta = -14
	end)
	step(T_RUGE + 1.3, function() s.dragon.meta = 3 end)
	step(T_RUGE - 0.1, function()
		s.dragon.meta = 13
		tween(s.dragon.lampLuz, 0.3, {Brightness = 1.8})
		s.boca = 1
		rugir(s, 1.5, 0.85, 2.28)
		energia(s.dragon, 0.16, 0.25)
		task.delay(1, function() if scene == s and not s.leaving then energia(s.dragon, 0, 0.9) end end)
		for _, v in ipairs(s.dragon.vaho) do v:Emit(math.floor(22 * mult)) end
	end)
	step(T_RUGE + 0.1, function() -- ruge: el aire se abre delante de la boca
		sound(BOOM, 1, 0.42)
		sound(THUNDER, 0.7, 0.55, 14)
		tiembla = 1.6
		local h = s.dragon.headCF
		for i = 0, 3 do
			task.delay(i * 0.16, function()
				if not folder.Parent then return end
				local a = make("Attachment", {CFrame = h * CFrame.new(0, -2, -24)}, workspace.Terrain)
				local onda = make("ParticleEmitter", {Enabled = false, Texture = CFG.TEX.ONDA, Color = ColorSequence.new(Color3.fromRGB(236, 244, 240)), LightEmission = 0.4, LightInfluence = 0, Orientation = Enum.ParticleOrientation.VelocityPerpendicular,
					EmissionDirection = Enum.NormalId.Front, Size = NumberSequence.new(4, 46), Transparency = NumberSequence.new({NumberSequenceKeypoint.new(0, 0.55), NumberSequenceKeypoint.new(1, 1)}), Lifetime = NumberRange.new(0.8), Speed = NumberRange.new(60), Rotation = NumberRange.new(0, 360)}, a)
				onda:Emit(1)
				task.delay(1.2, a.Destroy, a)
			end)
		end
	end)
	step(T_FIN - 0.45, function()
		s.boca = 0
		s.dragon.meta = 0
		for _, v in ipairs(s.dragon.vaho) do v.Enabled = true end
	end)
	step(T_FIN + 0.15, function() if not s.elegido then hablar(s, VOZ_DESEO) end end)
	s.conn = RunService.RenderStepped:Connect(function(dt)
		if s.storm then s.storm.Parent.CFrame *= CFrame.Angles(0, dt * 0.16, 0) end -- la tormenta da vueltas sobre el altar
		local t = os.clock() - s.t0
		if s.fin and s.moverEsferas and s.folder.Parent then s.moverEsferas(os.clock() - s.fin, dt) end
		for i, b in ipairs(s.balls) do
			-- brillan con su latido: el punto más fuerte del audio está en el 40 %
			local late = s.coro and s.coro.IsPlaying and 0.5 + 0.5 * math.cos((s.coro.TimePosition / math.max(s.coro.TimeLength, 0.1) - 0.4) * math.pi * 2) or 0.5 + 0.5 * math.sin(t * 5 + i * 0.4)
			if b.Parent then b.Color = b:GetAttribute("Viva") and Color3.fromRGB(255, 120, 10):Lerp(Color3.fromRGB(255, 226, 110), late) or Color3.fromRGB(196, 92, 14) end
		end
		if s.dragon and s.born and not s.gone then
			debug.profilebegin("Shenlong")
			local d = s.dragon
			local k = math.clamp((os.clock() - s.born) / (T_CARNE + 1.2 - T_NACE), 0, 1)
			k += math.sin(k * math.pi * 6) * 0.032 * (1 - k) -- avanza a impulsos, como nadando
			local v = s.vuela and os.clock() - s.vuela or 0
			local e = 1 - (1 - k) ^ 1.7
			local quiere = s.boca or 0
			if s.voz and s.voz.IsPlaying then quiere = math.max(quiere, 0.03 + 0.5 * silaba(s.voz)) end -- habla
			d.boca += (quiere - d.boca) * (1 - math.exp(-(s.voz and s.voz.IsPlaying and 26 or 12) * math.min(dt, 0.1)))
			poseDragon(d, TOTAL * e + 45 * v + 80 * v * v, t)
			debug.profileend()
		end
	end)
	task.delay(85, function() if scene == s then viento(false) night(false) releaseCamera() clear(s) end end) -- por si se pierde el aviso del final
end

local function finish(who, id)
	local s = scene
	closePanel()
	if not s then viento(false) night(false) releaseCamera() return end
	s.leaving = true
	s.sparks.Enabled = false
	if s.storm then s.storm.Enabled = false s.storm.TimeScale = 3 end
	flash(0.35)
	sound(BOOM, 0.6, 0.7)
	-- los ojos arden, ruge y se deshace en luz, de la cabeza a la cola
	s.fin = os.clock()
	local d = s.dragon
	if d then
		s.boca = 0.1
		d.meta = -13
		task.delay(0.05, rugir, s, 1.4, 0.95, 0) -- el rugido crece y revienta al abrir la boca
		for _, v in ipairs(d.vaho) do v.Enabled = false end
		for _, o in ipairs(d.ojos) do
			tween(o.Iris, 0.4, {Color3 = Color3.new(8, 5, 3)})
			tween(o.Brasa, 0.4, {Brightness = 8, Range = 30})
		end
		d.brillo.Enabled = true
		tween(d.brillo, 1.1, {FillTransparency = 0.7, OutlineTransparency = 0.55}, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
		energia(d, 1, 0.8)
		for _, j in ipairs(d.jirones) do j.e.Enabled = false end
		tween(d.sol, 1.1, {Brightness = 5})
		task.delay(0.6, function()
			s.boca, d.meta, tiembla = 1, 13, 1.4
			sound(BOOM, 0.9, 0.45)
		end)
		task.delay(1.55, function() -- se lanza al cielo
			s.boca, d.meta, d.enVuelo, s.vuela = 0.7, 0, true, os.clock() -- sube rugiendo
			if s.rugido then tween(s.rugido, 2.4, {Volume = 0}, Enum.EasingStyle.Quad, Enum.EasingDirection.In) end
			d.estela.Enabled = true
			tiembla = 1.2
			sound(THUNDER, 0.7, 0.8, 8)
			sound(MARCHA, 0.4, 1, 6)
		end)
	end
	local function vivo() return s.folder.Parent ~= nil end
	if s.coro then -- al subir laten cada vez más deprisa, y callan justo antes de estallar
		tween(s.coro, F_ESTALLA - 0.2, {PlaybackSpeed = 3.6, Volume = 1.1}, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
		task.delay(F_ESTALLA - 0.16, function() s.coro:Stop() end)
	end
	local meta = enCurva(TOTAL + LEJOS, os.clock() - s.t0 + F_VUELA)
	s.meta = meta
	-- se deshace al cruzar la estrella: primero la cabeza, la cola al final
	if d then
		local function apaga(cosa, ext)
			task.delay(F_VUELA + alcanza(LEJOS + ext), function()
				if not vivo() then return end
				for _, p in ipairs(cosa:IsA("BasePart") and {cosa} or cosa:GetDescendants()) do
					if p:IsA("BasePart") then tween(p, 0.22, {Transparency = 1}) end
				end
			end)
		end
		task.delay(F_VUELA + alcanza(LEJOS), function() d.oculta = true end)
		apaga(d.head, 0) apaga(d.jaw, 0)
		for _, b in ipairs(d.bigotes) do apaga(b.p, 0) end
		for _, c in ipairs(d.patas) do apaga(c.m, 8 + c.i * 8) end
		for n, c in ipairs(d.cuerpo) do apaga(c.p, 13 + 118 + (n - 1) * 120) end
		task.delay(F_VUELA + alcanza(LEJOS + 520), function() d.estela.Enabled, d.brillo.Enabled, s.gone = false, false, true end)
	end
	-- la estrella: traga luz mientras entra el dragón, encoge un instante y estalla
	local estrella = part({Name = "Estrella", Shape = Enum.PartType.Ball, Size = Vector3.one * 110, Transparency = 1, Position = meta}, s.folder)
	local chispa = "rbxasset://textures/particles/sparkles_main.dds"
	local calido = ColorSequence.new(Color3.fromRGB(255, 251, 236), ORO)
	local nucleo = make("ParticleEmitter", {Enabled = false, Texture = chispa, Color = calido, LightEmission = 1, LightInfluence = 0, Brightness = 2, LockedToPart = true, ZOffset = 14,
		Size = NumberSequence.new({NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(0.5, 58, 14), NumberSequenceKeypoint.new(1, 0)}), Lifetime = NumberRange.new(0.3, 0.45), Speed = NumberRange.new(0), Rotation = NumberRange.new(0, 360), RotSpeed = NumberRange.new(-60, 60), Rate = 16},
		make("Attachment", {}, estrella))
	local traga = make("ParticleEmitter", {Enabled = false, Texture = chispa, Color = calido, LightEmission = 1, LightInfluence = 0, Shape = Enum.ParticleEmitterShape.Sphere, ShapeInOut = Enum.ParticleEmitterShapeInOut.Inward, ShapeStyle = Enum.ParticleEmitterShapeStyle.Surface,
		Size = NumberSequence.new({NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(0.3, 3.6), NumberSequenceKeypoint.new(1, 0.4)}), Lifetime = NumberRange.new(0.6, 0.75), Speed = NumberRange.new(66, 76), Rate = 130 * mult}, estrella)
	task.delay(F_VUELA + alcanza(LEJOS) - 0.1, function()
		if not vivo() then return end
		nucleo.Enabled, traga.Enabled = true, true
		flash(0.35)
		tiembla = 0.6
		sound(BOOM, 0.5, 1.3)
	end)
	task.delay(F_LLEGAN + 0.1, function() traga.Enabled = false end)
	task.delay(F_ESTALLA - 0.16, function() nucleo.Enabled = false end) -- un respiro a oscuras antes del golpe
	-- las esferas despiertan, suben enroscándose en Shenlong y van con él hasta la estrella
	for i, b in ipairs(s.balls) do
		local a0, a1 = make("Attachment", {Position = Vector3.new(0, 0.9, 0)}, b), make("Attachment", {Position = Vector3.new(0, -0.9, 0)}, b)
		local cola = make("Trail", {Enabled = false, Attachment0 = a0, Attachment1 = a1, FaceCamera = true, Lifetime = 0.55, LightEmission = 1, LightInfluence = 0, Color = ColorSequence.new(Color3.fromRGB(255, 232, 150), Color3.fromRGB(255, 120, 16)),
			Transparency = NumberSequence.new(0.1, 1), WidthScale = NumberSequence.new(1, 0)}, b)
		s.vuelo = s.vuelo or {}
		s.vuelo[i] = {b = b, p0 = b.Position, a0 = a0, a1 = a1, cola = cola, cara = b:FindFirstChildOfClass("BillboardGui"), k = 1}
	end
	s.moverEsferas = function(e, dt)
		if e < 0.9 then return end
		local tt = os.clock() - s.t0
		for i, o in ipairs(s.vuelo) do
			local lado = i / 7 * math.pi * 2
			local pos, k
			if e < F_ESTALLA then
				local v = math.clamp((e - 0.9) / (F_LLEGAN - 0.9), 0, 1)
				local sube = enCurva(math.max(0, (TOTAL + LEJOS) * v ^ 1.9 - (i - 1) * 7 * (1 - v)), tt):Lerp(meta, math.clamp((v - 0.94) / 0.06, 0, 1))
				local junta = math.clamp((e - F_LLEGAN) / (F_ESTALLA - F_LLEGAN), 0, 1)
				local ang = lado + (e - 0.9) ^ 1.5 * 2.6 + junta * junta * 5
				local radio = (3.7 + 13 * math.min(1, v * 3)) * (1 - 0.86 * junta ^ 2)
				k = 1 + 1.7 * v - 0.8 * junta
				pos = sube + RIGHT * math.cos(ang) * radio + (Vector3.yAxis * 0.5 - FRONT * 0.866) * math.sin(ang) * radio
				local toma = math.clamp((e - 0.9) / 0.7, 0, 1) -- despegan de su hueco sin saltos
				pos = (o.p0 + Vector3.new(0, 3 * math.sin(toma * math.pi / 2), 0)):Lerp(pos, toma * toma * (3 - 2 * toma))
				o.cola.Enabled = e > 1.2
				if o.b.Material ~= Enum.Material.Neon then o.b.Material, o.b.Transparency = Enum.Material.Neon, 0 end
			else -- cada una por su lado, como un cometa que cae en el horizonte
				local w = e - F_ESTALLA
				if not o.lejos then
					o.lejos = true
					o.cola.Lifetime = 1.9
				end
				local ancho = 1.6 + 7.4 * math.clamp((w - 0.35) / 0.7, 0, 1) -- finas al salir, anchas de lejos
				o.a0.Position, o.a1.Position = Vector3.new(0, ancho, 0), Vector3.new(0, -ancho, 0)
				local out = RIGHT * math.cos(lado) + FRONT * math.sin(lado)
				pos = meta + out * (640 * (1 - math.exp(-1.35 * w))) + Vector3.yAxis * (95 * w - 74 * w * w + 14 * math.sin(i * 2.4) * w)
				k = 5.5
			end
			o.k += (k - o.k) * (1 - math.exp(-9 * dt))
			o.b.Size = Vector3.one * 1.9 * o.k
			o.b.Position = pos
			if o.cara then
				o.cara.Size = UDim2.fromScale(1.9 * o.k, 1.9 * o.k)
				o.cara.StudsOffset = Vector3.new(0, 0, 1.05 * o.k)
			end
		end
	end
	task.delay(1, function()
		if not vivo() then return end
		sound(BOOM, 0.4, 1.4)
		tween(s.pillar, 1.4, {Transparency = 1, Size = Vector3.new(420, 0.2, 0.2)})
		tween(s.halo, 1.4, {Transparency = 1, Size = Vector3.new(420, 14, 14)})
	end)
	task.delay(F_ESTALLA, function()
		if not vivo() then return end
		flash(0.45)
		tiembla = 1.6
		sound(BOOM, 1, 0.5)
		sound(THUNDER, 0.6, 1.1, 8)
		for i = 1, 7 do task.delay(i * 0.09, sound, PULSO, 0.6, 3.2 - i * 0.2, 3, GOLPE_PULSO) end -- se alejan una a una
		local aire = make("Attachment", {}, estrella)
		local function golpe(tex, n, props)
			local p = {Enabled = false, Texture = tex, Color = calido, LightEmission = 1, LightInfluence = 0, Rotation = NumberRange.new(0, 360)}
			for k, x in pairs(props) do p[k] = x end
			make("ParticleEmitter", p, aire):Emit(n)
		end
		golpe(chispa, 2, {Brightness = 1.6, Size = NumberSequence.new({NumberSequenceKeypoint.new(0, 60), NumberSequenceKeypoint.new(0.2, 190), NumberSequenceKeypoint.new(1, 0)}), Lifetime = NumberRange.new(0.7, 1), Speed = NumberRange.new(0)})
		golpe(CFG.TEX.ONDA, 2, {Size = NumberSequence.new(10, 420), Transparency = NumberSequence.new(0.25, 1), Lifetime = NumberRange.new(0.8, 1.1), Speed = NumberRange.new(0)})
		golpe(chispa, math.floor(90 * mult), {Size = NumberSequence.new({NumberSequenceKeypoint.new(0, 9), NumberSequenceKeypoint.new(1, 0)}), Lifetime = NumberRange.new(1, 2.2), Speed = NumberRange.new(60, 240), Drag = 1.4, SpreadAngle = Vector2.new(180, 180)})
	end)
	task.delay(7.1, function() viento(false) night(false) end)
	task.delay(7.9, releaseCamera)
	task.delay(9, function() clear(s) end)
end

show.OnClientEvent:Connect(function(kind, a, b)
	if kind == "ven" then start(a)
	elseif kind == "elige" then openPanel(a)
	elseif kind == "concede" then
		local s = scene
		if not s then finish(a, b) return end
		closePanel()
		s.elegido = true
		hablar(s, VOZ_CONCEDIDO)
		task.delay(DICE, function() if scene == s then finish(a, b) end end)
	end
end)

-- que la cabeza y las garras no aparezcan grises la primera vez
task.delay(8, function() pcall(function() game:GetService("ContentProvider"):PreloadAsync({parts}) end) end)
