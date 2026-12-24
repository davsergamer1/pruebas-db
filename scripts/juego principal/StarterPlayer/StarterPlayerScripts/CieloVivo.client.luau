--[[
CieloVivo (LocalScript)
El cielo cambia poco a poco: tarde -> atardecer dorado -> noche estrellada -> amanecer.
La hora sale del reloj del servidor, así que todos ven el mismo cielo. Solo es imagen.
La vuelta entera dura CICLO_CIELO minutos (KamehamehaConfig). Con ACTIVO = false se queda la tarde de siempre.
Se aparta solo durante las escenas (transformación, dragón) y luego vuelve suavemente.
Para mirar un momento concreto en Studio: Lighting:SetAttribute("ProbarCielo", 0.7)  (0 a 1; nil = normal)
]]
local ACTIVO = true

local Lighting = game:GetService("Lighting")
local RunService = game:GetService("RunService")
if not ACTIVO then return end
local CFG = require(game:GetService("ReplicatedStorage"):WaitForChild("KamehamehaConfig"))
local CICLO = CFG.CICLO_CIELO or 14
local mult = CFG.MULT -- sigue al modo de gráficos
local atm = Lighting:WaitForChild("Atmosphere")
local clouds = workspace.Terrain:FindFirstChildOfClass("Clouds")
local cover0 = clouds and clouds.Cover or 0.5
local rgb = Color3.fromRGB

local grade = Instance.new("ColorCorrectionEffect")
grade.Name = "CieloVivo"
grade.Parent = Lighting

-- at: momento de la vuelta (0-1) · clock pasa de 24 para no dar marcha atrás
local KEYS = {
	{at = 0.00, clock = 13.6, bright = 2.9, out = rgb(138, 132, 126), amb = rgb(100, 96, 94),  air = rgb(196, 220, 240), decay = rgb(200, 205, 215), haze = 0.9, tint = rgb(255, 255, 255), cloud = rgb(255, 250, 244), night = 0},
	{at = 0.52, clock = 16.2, bright = 2.9, out = rgb(138, 132, 126), amb = rgb(100, 96, 94),  air = rgb(196, 220, 240), decay = rgb(200, 205, 215), haze = 0.9, tint = rgb(255, 255, 255), cloud = rgb(255, 250, 244), night = 0},
	{at = 0.61, clock = 17.45, bright = 2.3, out = rgb(160, 130, 132), amb = rgb(114, 96, 102),  air = rgb(255, 196, 140), decay = rgb(255, 132, 84),  haze = 1.7, tint = rgb(255, 240, 222), cloud = rgb(255, 204, 168), night = 0.35},
	{at = 0.66, clock = 18.1, bright = 2.1, out = rgb(156, 126, 160), amb = rgb(106, 90, 118),   air = rgb(214, 132, 140), decay = rgb(140, 74, 118),  haze = 1.7, tint = rgb(255, 232, 232), cloud = rgb(230, 150, 160), night = 0.8},
	{at = 0.71, clock = 19.6, bright = 2, out = rgb(132, 146, 190), amb = rgb(98, 106, 146),   air = rgb(54, 72, 116),   decay = rgb(24, 32, 62),    haze = 1.0, tint = rgb(226, 234, 255), cloud = rgb(120, 136, 186), night = 1},
	{at = 0.87, clock = 28.4, bright = 2, out = rgb(132, 146, 190), amb = rgb(98, 106, 146),   air = rgb(54, 72, 116),   decay = rgb(24, 32, 62),    haze = 1.0, tint = rgb(226, 234, 255), cloud = rgb(120, 136, 186), night = 1},
	{at = 0.92, clock = 30.3, bright = 1.8, out = rgb(120, 108, 140), amb = rgb(86, 80, 104),  air = rgb(250, 186, 176), decay = rgb(255, 160, 130), haze = 1.5, tint = rgb(255, 240, 236), cloud = rgb(255, 206, 196), night = 0.5},
	{at = 0.96, clock = 32.2, bright = 2.2, out = rgb(110, 110, 132), amb = rgb(80, 78, 94),   air = rgb(214, 218, 232), decay = rgb(222, 204, 200), haze = 1.1, tint = rgb(255, 250, 244), cloud = rgb(255, 240, 230), night = 0.05},
	{at = 1.00, clock = 37.6, bright = 2.9, out = rgb(138, 132, 126), amb = rgb(100, 96, 94),  air = rgb(196, 220, 240), decay = rgb(200, 205, 215), haze = 0.9, tint = rgb(255, 255, 255), cloud = rgb(255, 250, 244), night = 0},
}
local function sample(x)
	local a, b = KEYS[1], KEYS[2]
	for i = 1, #KEYS - 1 do
		if x >= KEYS[i].at then a, b = KEYS[i], KEYS[i + 1] end
	end
	local k = math.clamp((x - a.at) / (b.at - a.at), 0, 1)
	local out = {}
	for n, v in pairs(a) do
		out[n] = type(v) == "number" and v + (b[n] - v) * k or v:Lerp(b[n], k)
	end
	return out
end

-- ═════ Faroles: de noche alumbran más ═════
local lamps = {}
local function addLamp(l)
	if not l:IsA("PointLight") or lamps[l] then return end
	lamps[l] = {l.Brightness, l.Range}
	local at = l.Parent
	if at:IsA("Attachment") and at:FindFirstAncestor("Farola") then -- globo encendido por encima del cristal
		local g = Instance.new("Part")
		g.Name, g.Shape, g.Material, g.Color = "Globo", Enum.PartType.Ball, Enum.Material.Neon, rgb(205, 122, 56)
		g.Size, g.Position, g.Transparency = Vector3.one * 3.62, at.WorldPosition - Vector3.new(0, 0.55, 0), 1
		g.Anchored, g.CanCollide, g.CanQuery, g.CanTouch, g.CastShadow = true, false, false, false, false
		g.Parent = workspace
		lamps[l][3] = g
	end
end
local map = workspace:WaitForChild("Mapa")
for _, d in ipairs(map:GetDescendants()) do addLamp(d) end
map.DescendantAdded:Connect(addLamp)
map.DescendantRemoving:Connect(function(d) if lamps[d] and lamps[d][3] then lamps[d][3]:Destroy() end lamps[d] = nil end)

-- Ventanas de las casas (Mapa.Ventanas): se encienden una a una al anochecer, cada una a su "Orden"
local windows = map:WaitForChild("Ventanas", 20)
local function lightWindows(night)
	if not windows then return end
	for _, w in ipairs(windows:GetChildren()) do
		local on = math.clamp((night - (w:GetAttribute("Orden") or 0.5)) / 0.08, 0, 1)
		local tr = 1 - 0.96 * on
		if math.abs(w.Transparency - tr) > 0.01 then w.Transparency = tr end
	end
end

-- ═════ Luciérnagas en la pradera ═════
local swarm = Instance.new("Part")
swarm.Name, swarm.Size, swarm.Transparency = "Luciernagas", Vector3.new(90, 9, 90), 1
swarm.Anchored, swarm.CanCollide, swarm.CanQuery, swarm.CanTouch, swarm.CastShadow = true, false, false, false, false
local flies = Instance.new("ParticleEmitter")
flies.Texture = "rbxasset://textures/particles/sparkles_main.dds"
flies.Shape, flies.ShapeStyle = Enum.ParticleEmitterShape.Box, Enum.ParticleEmitterShapeStyle.Volume
flies.Color = ColorSequence.new(rgb(226, 255, 130), rgb(255, 226, 110))
flies.Size = NumberSequence.new({NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(0.2, 0.55), NumberSequenceKeypoint.new(0.5, 0.2), NumberSequenceKeypoint.new(0.75, 0.55), NumberSequenceKeypoint.new(1, 0)})
flies.Lifetime, flies.Speed, flies.SpreadAngle = NumberRange.new(3.5, 6), NumberRange.new(0.6, 2), Vector2.new(180, 180)
flies.LightEmission, flies.LightInfluence, flies.Rate = 1, 0, 0
flies.Parent = swarm
swarm.Parent = workspace

-- ═════ Luz de luna sobre tu personaje: de noche se te distingue siempre (solo la ves tú) ═════
local moon = Instance.new("Part")
moon.Name, moon.Size, moon.Transparency = "LuzLuna", Vector3.one, 1
moon.Anchored, moon.CanCollide, moon.CanQuery, moon.CanTouch, moon.CastShadow = true, false, false, false, false
local moonLight = Instance.new("PointLight")
moonLight.Color, moonLight.Range, moonLight.Brightness = rgb(190, 208, 255), 13, 0
moonLight.Parent = moon
moon.Parent = workspace
local player = game:GetService("Players").LocalPlayer
RunService.Heartbeat:Connect(function()
	local cam, root = workspace.CurrentCamera, player.Character and player.Character:FindFirstChild("HumanoidRootPart")
	local n = Lighting:GetAttribute("Noche") or 0
	moonLight.Enabled = root ~= nil and n > 0.05
	if not moonLight.Enabled or not cam then return end
	local d = cam.CFrame.Position - root.Position
	moon.Position = root.Position + (d.Magnitude > 0.1 and d.Unit or Vector3.yAxis) * math.min(d.Magnitude, 7) + Vector3.new(0, 3.5, 0)
	moonLight.Brightness = 0.9 * n
end)

-- ═════ Estrellas fugaces ═════
local function shootingStar(cam)
	local a = math.random() * math.pi * 2
	local from = cam.CFrame.Position + Vector3.new(math.cos(a) * 900, math.random(420, 620), math.sin(a) * 900)
	local side = Vector3.new(-math.sin(a), 0, math.cos(a)) * (math.random() < 0.5 and -1 or 1)
	local to = from + side * math.random(420, 640) - Vector3.new(0, math.random(140, 240), 0)
	local p = Instance.new("Part")
	p.Name, p.Size, p.Transparency, p.Position = "EstrellaFugaz", Vector3.one, 1, from
	p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch = true, false, false, false
	local a0, a1 = Instance.new("Attachment"), Instance.new("Attachment")
	a0.Position, a1.Position = Vector3.new(0, 2.6, 0), Vector3.new(0, -2.6, 0)
	a0.Parent, a1.Parent = p, p
	local t = Instance.new("Trail")
	t.Attachment0, t.Attachment1, t.Lifetime, t.FaceCamera = a0, a1, 0.45, true
	t.LightEmission, t.LightInfluence = 1, 0
	t.Color = ColorSequence.new(rgb(255, 255, 255), rgb(150, 200, 255))
	t.Transparency = NumberSequence.new(0, 1)
	t.WidthScale = NumberSequence.new(1, 0)
	t.Parent = p
	p.Parent = workspace
	local tw = game:GetService("TweenService"):Create(p, TweenInfo.new(0.9, Enum.EasingStyle.Sine, Enum.EasingDirection.In), {Position = to})
	tw:Play()
	game:GetService("Debris"):AddItem(p, 1.6)
end
local nextStar = 0

local first = true
local acc = 0
RunService.Heartbeat:Connect(function(dt)
	acc += dt
	if acc < 0.1 then return end
	local step = acc
	acc = 0
	local cam = workspace.CurrentCamera
	if not cam or cam.CameraType ~= Enum.CameraType.Custom or Lighting:GetAttribute("CieloOcupado") then return end
	local try = Lighting:GetAttribute("ProbarCielo")
	local v = sample(type(try) == "number" and try % 1 or workspace:GetServerTimeNow() / (CICLO * 60) % 1)
	-- lluvia (0 a 1, la pone el script Clima): el cielo se cierra y se vuelve gris
	local w = Lighting:GetAttribute("Lluvia") or 0
	if w > 0 then
		local grey = rgb(150, 162, 180):Lerp(rgb(34, 42, 62), v.night)
		v.bright *= 1 - 0.42 * w
		v.air, v.decay = v.air:Lerp(grey, 0.85 * w), v.decay:Lerp(grey, 0.85 * w)
		v.cloud = v.cloud:Lerp(rgb(118, 126, 142):Lerp(rgb(62, 70, 96), v.night), 0.9 * w)
		v.tint = v.tint:Lerp(rgb(224, 233, 246), 0.8 * w)
		v.haze += 1.2 * w
	end
	-- alguien cerca se transforma: tormenta que se apaga con la distancia (la pone Kamehameha.Transform)
	local tor = Lighting:GetAttribute("TormentaSSJ") or 0
	if tor > 0 then
		local oro = Lighting:GetAttribute("TormentaOro") or 0
		v.bright *= 1 - (0.62 - 0.35 * v.night) * tor
		v.out = v.out:Lerp(Color3.new(0.3, 0.34, 0.46):Lerp(Color3.new(0.5, 0.42, 0.28), oro), 0.75 * tor)
		v.cloud = v.cloud:Lerp(Color3.new(0.2, 0.23, 0.32):Lerp(Color3.new(0.5, 0.4, 0.22), oro), 0.95 * tor)
		w = math.max(w, tor)
	end
	local k = first and 1 or math.min(1, step * 1.4) -- se acerca sin saltos
	first = false
	local gap = (v.clock % 24 - Lighting.ClockTime + 12) % 24 - 12
	Lighting.ClockTime = (Lighting.ClockTime + gap * k) % 24
	Lighting.Brightness += (v.bright - Lighting.Brightness) * k
	-- de noche el rebote del cielo es casi negro: manda la luz ambiente y se abre un poco la exposición, para que se pueda pelear
	Lighting.EnvironmentDiffuseScale += ((CFG.DIFUSA or 0.45) * (1 - 0.8 * v.night) - Lighting.EnvironmentDiffuseScale) * k
	Lighting.ExposureCompensation += (0.45 * v.night - Lighting.ExposureCompensation) * k
	Lighting.OutdoorAmbient = Lighting.OutdoorAmbient:Lerp(v.out, k)
	Lighting.Ambient = Lighting.Ambient:Lerp(v.amb, k)
	atm.Color = atm.Color:Lerp(v.air, k)
	atm.Decay = atm.Decay:Lerp(v.decay, k)
	atm.Haze += (v.haze - atm.Haze) * k
	grade.TintColor = grade.TintColor:Lerp(v.tint, k)
	Lighting:SetAttribute("Noche", (Lighting:GetAttribute("Noche") or 0) + (v.night - (Lighting:GetAttribute("Noche") or 0)) * k) -- las auras alumbran más de noche
	if clouds then
		clouds.Color = clouds.Color:Lerp(v.cloud, k)
		clouds.Cover += (cover0 + (0.94 - cover0) * w - clouds.Cover) * k
	end
	for l, base in pairs(lamps) do
		l.Brightness = base[1] * (1 + 1.3 * v.night)
		l.Range = base[2] * (1 + 0.6 * v.night)
		if base[3] then base[3].Transparency = 1 - 0.6 * v.night end
	end
	lightWindows(Lighting:GetAttribute("Noche"))
	if v.night > 0.9 and os.clock() > nextStar then
		if nextStar > 0 then shootingStar(cam) end
		nextStar = os.clock() + math.random(5, 14)
	end
	local p = cam.CFrame.Position
	swarm.Position = Vector3.new(p.X, 5, p.Z) + cam.CFrame.LookVector * Vector3.new(30, 0, 30)
	local meadow = p.Y < 70 and (p.X * p.X + p.Z * p.Z < 560 ^ 2 or (p.X + 100) ^ 2 + (p.Z - 1310) ^ 2 < 300 ^ 2)
	flies.Rate = meadow and v.night > 0.6 and 26 * mult or 0
end)
