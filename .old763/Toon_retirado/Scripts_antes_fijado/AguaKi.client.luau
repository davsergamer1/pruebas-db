--[[
AguaKi (LocalScript)
El agua reacciona al ki. Solo es imagen y sonido: no toca el daño ni a nadie.

  · Un rayo que pasa rozando el agua la abre en dos: paredes de agua, espuma y olas que se separan.
  · Un ataque que cae en el agua levanta una columna con su ola, su lluvia y su vapor.
  · Cargar ki o una técnica cerca del agua la hunde, la hace girar y levanta gotas.
  · Volar bajo deja una estela de espuma con alas de agua. Entrar o salir del agua salpica.
  · La Genki Dama en el agua levanta un maremoto.

Para quitarlo, pon ACTIVO = false.
]]
local ACTIVO = true
local LEJOS = 420     -- más lejos que esto de la cámara no se dibuja nada
local VUELO = 38      -- altura hasta la que el vuelo marca el agua
local CARGA = 34      -- altura hasta la que se nota una carga de ki
if not ACTIVO then return end

local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Debris = game:GetService("Debris")
local TweenService = game:GetService("TweenService")
local CFG = require(RS:WaitForChild("KamehamehaConfig"))
local remotes = RS:WaitForChild("KamehamehaRemotes")
local mult = CFG.MULT -- sigue al modo de gráficos
local SMOKE = "rbxasset://textures/particles/smoke_main.dds"
local RING = CFG.TEX and CFG.TEX.RING
local WHITE, BLUE = Color3.fromRGB(245, 252, 255), Color3.fromRGB(150, 214, 250)
local UP = Vector3.yAxis
local BOX, VOLUME = Enum.ParticleEmitterShape.Box, Enum.ParticleEmitterShapeStyle.Volume

-- el mar de cerca es agua del terreno; el del horizonte son piezas llamadas "Mar"
local ray = RaycastParams.new()
ray.FilterType = Enum.RaycastFilterType.Include
ray.FilterDescendantsInstances = {workspace.Terrain}
ray.IgnoreWater = false
task.spawn(function()
	local mapa = workspace:WaitForChild("Mapa", 60)
	local oceano = mapa and mapa:WaitForChild("Oceano", 60)
	if oceano then ray.FilterDescendantsInstances = {workspace.Terrain, oceano} end
end)

local function K(...)
	local v, out = {...}, {}
	for i = 1, #v, 2 do out[#out + 1] = NumberSequenceKeypoint.new(v[i], v[i + 1]) end
	return NumberSequence.new(out)
end
local function waterUnder(p, reach)
	local hit = workspace:Raycast(p + Vector3.new(0, 1.5, 0), Vector3.new(0, -reach - 1.5, 0), ray)
	return hit and (hit.Material == Enum.Material.Water or hit.Instance.Name == "Mar") and hit.Position or nil
end
local function near(p, d)
	local cam = workspace.CurrentCamera
	return cam ~= nil and (cam.CFrame.Position - p).Magnitude < (d or LEJOS)
end
local function kiColor(char)
	local c = char and char:GetAttribute("KiColor")
	return typeof(c) == "Color3" and c or CFG.CYAN
end
local function holder(cf, life, size)
	local p = Instance.new("Part")
	p.Name, p.Size, p.Transparency, p.CFrame = "AguaFX", size or Vector3.new(2, 0.2, 2), 1, cf
	p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = true, false, false, false, false
	p.Parent = workspace
	if life then Debris:AddItem(p, life) end
	return p
end
local function emitter(p, props)
	local e = Instance.new("ParticleEmitter")
	e.Texture, e.Color, e.LightEmission, e.LightInfluence, e.Rate = SMOKE, ColorSequence.new(WHITE, BLUE), 0.25, 0.7, 0
	e.Rotation = NumberRange.new(0, 360)
	e.EmissionDirection = Enum.NormalId.Top
	e.ZOffset = 4 -- por delante de la superficie: si no, el agua corta la nube en línea recta
	for k, v in pairs(props) do e[k] = v end
	e.Parent = p
	return e
end
local function burst(p, n, props) emitter(p, props):Emit(math.max(1, math.floor(n * mult))) end
-- gotas alargadas en la dirección en que vuelan
local function streak(props)
	props.Orientation, props.Squash = Enum.ParticleOrientation.VelocityParallel, K(0, -1.6, 1, -0.6)
	props.Rotation, props.LightEmission = NumberRange.new(0), 0.5
	return props
end
local function tween(o, t, props, style, dir)
	TweenService:Create(o, TweenInfo.new(t, style or Enum.EasingStyle.Quad, dir or Enum.EasingDirection.Out), props):Play()
end

local function ripple(pos, size, time, color, alpha)
	if not RING then return end
	local p = holder(CFrame.new(pos + Vector3.new(0, 0.2, 0)), time + 0.1, Vector3.new(size * 0.2, 0.05, size * 0.2))
	local d = Instance.new("Decal")
	d.Texture, d.Face, d.Color3, d.Transparency = RING, Enum.NormalId.Top, color or WHITE, alpha or 0.15
	d.Parent = p
	tween(p, time, {Size = Vector3.new(size, 0.05, size)})
	tween(d, time, {Transparency = 1}, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
end

-- Chapuzón: suena desde el agua, más grave cuanto más grande
local function splash(p, k, vol)
	local a = Instance.new("AudioPlayer")
	a.Asset, a.Volume, a.PlaybackSpeed = "rbxasset://sounds/impact_water.mp3", (0.5 + 0.6 * k) * (vol or 1), (1.15 - 0.45 * k) * (0.94 + math.random() * 0.12)
	a.Parent = p
	local e = Instance.new("AudioEmitter")
	e:SetDistanceAttenuation({[0] = 1, [25] = 0.9, [120] = 0.45, [320] = 0})
	e.Parent = p
	local w = Instance.new("Wire")
	w.SourceInstance, w.TargetInstance = a, e
	w.Parent = p
	a:Play()
end

-- corona de bocas que echan agua hacia arriba y hacia fuera (lean: grados respecto a la vertical)
local function crown(p, n, r, lean, make)
	local list = {}
	for i = 1, n do
		local at = Instance.new("Attachment")
		local spin = CFrame.Angles(0, (i + math.random() * 0.8 - 0.4) / n * math.pi * 2, 0) -- desiguales: si no, se ven bolas en fila
		at.CFrame = spin * CFrame.new(0, 0, -r) * CFrame.Angles(-math.rad(lean), 0, 0)
		at.Parent = p
		list[i] = {at = at, spin = spin, e = make(at)}
	end
	return list
end
-- Muro de agua redondo que corre hacia fuera
local function wall(pos, r0, r1, time, high)
	local p = holder(CFrame.new(pos), time + 2)
	local n = CFG.LOW_END and 10 or math.clamp(math.floor(r1 * 0.8), 16, 34)
	local each = math.clamp(r1 * 6 / n, 1, 3) / 2 -- con el aro grande, bocas más anchas
	local a = crown(p, n, r0, 28, function(at)
		return emitter(at, {Size = K(0, high * 0.12, 0.5, high * 0.34 * each, 1, high * 0.5 * each), Transparency = K(0, 0.2, 0.5, 0.45, 1, 1), Lifetime = NumberRange.new(0.6, 1.1),
			Speed = NumberRange.new(high * 0.8, high * 1.7), Acceleration = Vector3.new(0, -high * 1.9, 0), SpreadAngle = Vector2.new(26, 26), Rate = 17 * mult, ZOffset = high * 0.45, RotSpeed = NumberRange.new(-50, 50)})
	end)
	local b = crown(p, n, r0, 22, function(at)
		return emitter(at, streak({Size = K(0, 0.5 + high * 0.02, 1, 0.2), Transparency = K(0, 0.05, 0.8, 0.2, 1, 1), Lifetime = NumberRange.new(0.6, 1.2),
			Speed = NumberRange.new(high * 1.1, high * 2.2), Acceleration = Vector3.new(0, -high * 2.4, 0), SpreadAngle = Vector2.new(18, 18), Rate = 16 * mult}))
	end)
	for _, l in ipairs({a, b}) do
		for _, c in ipairs(l) do tween(c.at, time, {Position = (c.spin * CFrame.new(0, 0, -r1 * (0.86 + math.random() * 0.22))).Position}) end
	end
	task.delay(time * 0.85, function()
		for _, l in ipairs({a, b}) do for _, c in ipairs(l) do c.e.Enabled = false end end
	end)
end

-- Columna donde el ki golpea el agua (k: 0 a 1; por encima de 1, la Genki Dama)
local function geyser(pos, k, color)
	if not near(pos) then return end
	color = color or CFG.CYAN
	local p = holder(CFrame.new(pos), 7, Vector3.new(2 + 5 * k, 0.2, 2 + 5 * k))
	local h = 34 + 62 * k
	splash(p, math.min(k, 1))
	-- el tronco de la columna, iluminado por el ki desde abajo
	local lit = ColorSequence.new({ColorSequenceKeypoint.new(0, WHITE:Lerp(color, 0.55)), ColorSequenceKeypoint.new(0.35, WHITE), ColorSequenceKeypoint.new(1, BLUE)})
	burst(p, 30 + 34 * k, {Color = lit, Size = K(0, 2 + 3 * k, 0.5, 5 + 7 * k, 1, 7 + 10 * k), Transparency = K(0, 0.05, 0.6, 0.35, 1, 1), Lifetime = NumberRange.new(0.8, 1.7),
		Speed = NumberRange.new(h * 0.35, h * 1.05), Acceleration = Vector3.new(0, -62, 0), SpreadAngle = Vector2.new(6, 6), RotSpeed = NumberRange.new(-60, 60)})
	-- la corona que se abre
	burst(p, 24 + 30 * k, {Size = K(0, 1.2 + k, 1, 4 + 6 * k), Transparency = K(0, 0.15, 0.7, 0.5, 1, 1), Lifetime = NumberRange.new(0.6, 1.2),
		Speed = NumberRange.new(h * 0.35, h * 0.65), Acceleration = Vector3.new(0, -70, 0), SpreadAngle = Vector2.new(44, 44)})
	burst(p, 50 + 80 * k, streak({Size = K(0, 0.7 + 0.5 * k, 1, 0.25), Transparency = K(0, 0, 0.8, 0.1, 1, 1), Lifetime = NumberRange.new(0.9, 2), Speed = NumberRange.new(h * 0.45, h * 1.1),
		Acceleration = Vector3.new(0, -72, 0), SpreadAngle = Vector2.new(34, 34)}))
	local light = Instance.new("PointLight")
	light.Color, light.Range, light.Brightness = color, math.min(20 + 40 * k, 60), 2 + 2 * k
	light.Parent = p
	tween(light, 1.1, {Brightness = 0})
	for i = 0, 3 do
		task.delay(i * 0.17, ripple, pos, (16 + 40 * k) * (1 + i * 0.4), 1 + i * 0.25, i == 0 and color:Lerp(WHITE, 0.5) or WHITE, 0.1 + i * 0.1)
	end
	if k < 0.3 then return end
	wall(pos, 2 + 3 * k, 14 + 26 * k, 0.9 + 0.3 * k, 10 + 14 * k)
	-- lo que subió vuelve a caer como lluvia y queda vapor
	local top = holder(CFrame.new(pos + Vector3.new(0, h * 0.42, 0)), 5, Vector3.new(16 + 30 * k, 1, 16 + 30 * k))
	local rain = emitter(top, streak({Size = K(0, 0.34, 1, 0.34), Transparency = K(0, 1, 0.15, 0.25, 0.9, 0.3, 1, 1), Lifetime = NumberRange.new(0.6, 1.0), Speed = NumberRange.new(14, 30),
		EmissionDirection = Enum.NormalId.Bottom, Acceleration = Vector3.new(0, -60, 0), SpreadAngle = Vector2.new(4, 4), Shape = BOX, ShapeStyle = VOLUME, Enabled = false, Rate = (80 + 110 * k) * mult}))
	task.delay(0.8, function() rain.Enabled = true end)
	task.delay(2 + 0.8 * k, function()
		rain.Enabled = false
		if p.Parent then splash(p, 0.2, 0.35) end
	end)
	burst(p, 10 + 8 * k, {Size = K(0, 5 + 6 * k, 1, 14 + 16 * k), Transparency = K(0, 1, 0.2, 0.72, 0.6, 0.82, 1, 1), Lifetime = NumberRange.new(2.6, 4.4), Speed = NumberRange.new(4, 12 + 8 * k),
		Drag = 1.2, Acceleration = Vector3.new(0, 2.5, 0), SpreadAngle = Vector2.new(75, 75), RotSpeed = NumberRange.new(-12, 12), LightEmission = 0.1})
end

-- cinta tumbada sobre el agua entre dos puntos (espuma, brillo del ki, olas)
local function ribbon(part, side, w, color, alpha, glow)
	local a0, a1 = Instance.new("Attachment"), Instance.new("Attachment")
	local half = Vector3.new(part.Size.X / 2, 0, 0)
	-- el eje Y del enganche mira arriba: con FaceCamera apagado la cinta queda plana
	a0.CFrame = CFrame.new(-half + Vector3.new(0, 0, side)) * CFrame.Angles(math.rad(90), 0, 0)
	a1.CFrame = CFrame.new(half + Vector3.new(0, 0, side)) * CFrame.Angles(math.rad(90), 0, 0)
	a0.Parent, a1.Parent = part, part
	local b = Instance.new("Beam")
	b.Attachment0, b.Attachment1, b.FaceCamera, b.Segments = a0, a1, false, 12
	b.Texture, b.TextureMode, b.TextureLength, b.TextureSpeed = CFG.TEX.COLUMN, Enum.TextureMode.Stretch, 1, 0
	b.Color, b.LightEmission, b.LightInfluence = ColorSequence.new(color), glow, glow > 0.5 and 0 or 0.7
	b.Transparency, b.Width0, b.Width1 = K(0, 1, 0.08, alpha, 0.9, alpha, 1, 1), w, w
	b.Parent = part
	return b, a0, a1
end
local function fadeRibbon(b, from, time)
	local v = Instance.new("NumberValue")
	v.Value = from
	v.Changed:Connect(function(x) b.Transparency = K(0, 1, 0.08, x, 0.9, x, 1, 1) end)
	v.Parent = b
	tween(v, time, {Value = 1})
end

-- El rayo abre el agua en dos mientras dura
local function trench(a, b, k, dur, color)
	local d = b - a
	local len = d.Magnitude
	if len < 6 then return end
	local dir = d.Unit
	local side = dir:Cross(UP)
	if side.Magnitude < 0.3 then return end -- casi vertical
	side = side.Unit
	local step = math.max(7, len / (CFG.LOW_END and 10 or 22))
	local first, last
	for s = step * 0.5, len, step do
		local w = waterUnder(a + dir * s, 26 + 14 * k)
		if w then
			first, last = first or w, w
			local close = 1 - math.clamp((a + dir * s - w).Y / (40 + 14 * k), 0, 0.5) -- cuanto más cerca pasa, más levanta
			task.delay(s / len * 0.16, function()
				for _, sg in ipairs({-1, 1}) do
					local up = (UP + side * sg * 0.5).Unit
					local p = holder(CFrame.fromMatrix(w + side * sg * (2 + 3.5 * k), dir, up), dur + 1.6, Vector3.new(step, 0.2, 0.8))
					local high = (18 + 30 * k) * close
					local mist = emitter(p, {Size = K(0, 1 + 1.2 * k, 1, 4 + 4 * k), Transparency = K(0, 0.2, 0.6, 0.5, 1, 1), Lifetime = NumberRange.new(0.5, 0.95),
						Speed = NumberRange.new(high * 0.6, high * 1.1), Acceleration = Vector3.new(0, -56, 0), SpreadAngle = Vector2.new(9, 9),
						Color = ColorSequence.new(WHITE:Lerp(color, 0.35), BLUE), Shape = BOX, ShapeStyle = VOLUME, Rate = (18 + 14 * k) * mult})
					local drops = emitter(p, streak({Size = K(0, 0.5 + 0.35 * k, 1, 0.2), Transparency = K(0, 0.05, 0.8, 0.15, 1, 1), Lifetime = NumberRange.new(0.5, 1.1),
						Speed = NumberRange.new(high * 0.9, high * 1.6), Acceleration = Vector3.new(0, -66, 0), SpreadAngle = Vector2.new(14, 14), Shape = BOX, ShapeStyle = VOLUME, Rate = (16 + 14 * k) * mult}))
					task.delay(dur, function() mist.Enabled, drops.Enabled = false, false end)
				end
			end)
		end
	end
	if not first or (last - first).Magnitude < 4 then return end
	-- surco: brillo del ki dentro, espuma a los lados y dos olas que se apartan
	local mid = (first + last) / 2
	local flat = Vector3.new(last.X - first.X, 0, last.Z - first.Z)
	local surf = holder(CFrame.fromMatrix(mid + Vector3.new(0, 0.25, 0), flat.Unit, UP), dur + 3.6, Vector3.new(flat.Magnitude + step, 0.05, 1))
	local glow = ribbon(surf, 0, 7 + 9 * k, color, 0.25, 1)
	task.delay(dur, fadeRibbon, glow, 0.25, 0.5)
	for _, sg in ipairs({-1, 1}) do
		local foam, f0, f1 = ribbon(surf, sg * (3 + 3 * k), 5 + 5 * k, WHITE, 0, 0.45)
		local out = sg * (16 + 26 * k)
		for _, at in ipairs({f0, f1}) do tween(at, dur + 2.6, {Position = Vector3.new(at.Position.X, 0, out)}) end
		tween(foam, dur + 2.6, {Width0 = 10 + 12 * k, Width1 = 10 + 12 * k})
		task.delay(dur, fadeRibbon, foam, 0, 2.6)
	end
	task.delay(dur * 0.7, function() -- vapor que queda flotando
		if not surf.Parent then return end
		burst(surf, math.clamp(flat.Magnitude / 9, 4, 22), {Size = K(0, 5 + 3 * k, 1, 12 + 8 * k), Transparency = K(0, 1, 0.25, 0.74, 0.6, 0.84, 1, 1), Lifetime = NumberRange.new(1.8, 2.8), Speed = NumberRange.new(2, 5),
			Drag = 1, Acceleration = Vector3.new(0, 2, 0), SpreadAngle = Vector2.new(40, 40), Shape = BOX, ShapeStyle = VOLUME, LightEmission = 0.1})
	end)
end

local function beam(char, a, b, k, dur, color)
	if typeof(a) ~= "Vector3" or typeof(b) ~= "Vector3" then return end
	if not near(a) and not near(b) then return end
	color = color or kiColor(char)
	local from = waterUnder(a, CARGA)
	if from and k > 0.2 then -- el disparo empuja el agua bajo los pies
		ripple(from, 30 + 50 * k, 0.9, WHITE, 0.05)
		wall(from, 3, 12 + 20 * k, 0.6, 8 + 10 * k)
		splash(holder(CFrame.new(from), 3), k * 0.8, 0.7)
	end
	trench(a, b, k, dur, color)
	local w = waterUnder(b, 3)
	if w then
		task.delay(0.16, geyser, w, k, color)
		if k > 0.5 and dur > 0.6 then task.delay(dur * 0.75, geyser, w, k * 0.6, color) end -- el rayo sigue empujando
	end
end

-- ═════ Maremoto de la Genki Dama ═════
local function tidal(pos, k, color)
	if not near(pos, 700) then return end
	geyser(pos, 0.9 + 0.7 * k, color)
	local R = CFG.genkiRadius(k)
	wall(pos, 8, R * 1.5, 1.7, 16 + 26 * k)
	task.delay(0.35, wall, pos, 6, R * 1.1, 1.5, 12 + 16 * k)
	for i = 0, 5 do task.delay(0.1 + i * 0.28, ripple, pos, R * (1.4 + i * 0.5), 1.8 + i * 0.2, i % 2 == 0 and WHITE or color:Lerp(WHITE, 0.4), 0.05) end
	-- mar de espuma que tarda en calmarse
	local foam = holder(CFrame.new(pos), 7, Vector3.new(R * 1.5, 0.3, R * 1.5))
	local e = emitter(foam, {Size = K(0, 3, 0.4, 8 + 6 * k, 1, 10 + 8 * k), Transparency = K(0, 1, 0.2, 0.5, 0.6, 0.7, 1, 1), Lifetime = NumberRange.new(1.4, 2.4), Speed = NumberRange.new(1, 5),
		SpreadAngle = Vector2.new(60, 60), Shape = BOX, ShapeStyle = VOLUME, Rate = (22 + 30 * k) * mult})
	task.delay(3.4, function() e.Enabled = false end)
end

-- ═════ Cargar ki cerca del agua ═════
local charging = {} -- [personaje] = {t0, dura, fuerza}
local rigs = {}     -- [personaje] = {...}

local function buildCharge(color, k)
	local p = holder(CFrame.new(), nil, Vector3.new(16, 0.2, 16))
	local r = {part = p, wave = 0, turn = 0, k = k, list = {}}
	local function add(props)
		local e = emitter(p, props)
		r.list[e] = props.Rate
		e.Rate = 0
		return e
	end
	-- gotas que se despegan del agua y flotan hacia el guerrero
	r.drops = add({Texture = CFG.PARTICLE_SPARK_TEXTURE, Color = ColorSequence.new(WHITE, color:Lerp(WHITE, 0.35)), Size = K(0, 0, 0.15, 0.55, 0.8, 0.4, 1, 0), Transparency = K(0, 0.1, 0.8, 0.2, 1, 1),
		Lifetime = NumberRange.new(1.1, 2), Speed = NumberRange.new(4, 11), Acceleration = Vector3.new(0, 5, 0), SpreadAngle = Vector2.new(8, 8), LightEmission = 0.8, Shape = BOX, ShapeStyle = VOLUME, Rate = 40})
	-- agua que salta alrededor, empujada hacia fuera
	r.push, r.jets = {}, {}
	r.crown = crown(p, CFG.LOW_END and 8 or 14, 6, 38, function(at)
		local mist = emitter(at, {Size = K(0, 0.9, 1, 6), Transparency = K(0, 0.35, 0.4, 0.65, 1, 1), Lifetime = NumberRange.new(0.5, 0.9), Acceleration = Vector3.new(0, -34, 0), SpreadAngle = Vector2.new(16, 16)})
		local jet = emitter(at, streak({Size = K(0, 0.5, 1, 0.18), Transparency = K(0, 0.05, 0.8, 0.2, 1, 1), Lifetime = NumberRange.new(0.5, 0.9), Acceleration = Vector3.new(0, -46, 0), SpreadAngle = Vector2.new(18, 18)}))
		r.push[#r.push + 1], r.jets[#r.jets + 1] = mist, jet
		r.list[mist], r.list[jet] = 11, 9
		return mist
	end)
	-- el ki ilumina el agua desde abajo: mancha de luz que gira
	r.rings = {}
	for i = 1, 2 do
		local d = holder(CFrame.new(), nil, Vector3.new(1, 0.05, 1))
		local img = Instance.new("Decal")
		img.Texture, img.Face, img.Color3, img.Transparency = SMOKE, Enum.NormalId.Top, i == 1 and color or color:Lerp(WHITE, 0.6), 1
		img.Parent = d
		r.rings[i] = {part = d, img = img}
	end
	local l = Instance.new("PointLight")
	l.Color, l.Range, l.Brightness = color, 26, 0
	l.Parent = p
	r.light = l
	return r
end
local function dropCharge(char)
	local r = rigs[char]
	rigs[char] = nil
	if not r then return end
	for e in pairs(r.list) do e.Enabled = false end
	tween(r.light, 0.4, {Brightness = 0})
	for _, g in ipairs(r.rings) do
		tween(g.img, 0.5, {Transparency = 1})
		Debris:AddItem(g.part, 0.6)
	end
	Debris:AddItem(r.part, 2.2)
end
local function stepCharge(char, root, now, dt)
	local c = charging[char]
	if c and now - c.t0 > c.dura + 6 then charging[char], c = nil, nil end
	if not c and char:GetAttribute("KiCharging") then c = {t0 = now, dura = 3, fuerza = 0.45, ki = true} charging[char] = c end
	if c and c.ki and not char:GetAttribute("KiCharging") then charging[char], c = nil, nil end
	if c and c.ki then c.t0 = math.max(c.t0, now - 6) end -- mientras siga cargando no caduca
	local w = c and near(root.Position) and waterUnder(root.Position, CARGA)
	if not w then dropCharge(char) return end
	local r = rigs[char]
	if not r then
		r = buildCharge(kiColor(char), c.fuerza)
		rigs[char] = r
	end
	local t = math.clamp((now - c.t0) / c.dura, 0, 1)
	local high = 1 - math.clamp((root.Position.Y - w.Y - 4) / CARGA, 0, 0.4)
	local f = (0.35 + 0.65 * t) * high * (0.55 + 0.75 * c.fuerza)
	local size = 9 + 26 * f
	r.part.Size = Vector3.new(size, 0.2, size)
	r.part.CFrame = CFrame.new(w + Vector3.new(0, 0.2, 0))
	for e, rate in pairs(r.list) do e.Rate = rate * (0.4 + 1.3 * f) * mult end
	for i, c in ipairs(r.crown) do
		c.at.Position = (c.spin * CFrame.new(0, 0, -size * 0.45)).Position
		r.push[i].Speed, r.jets[i].Speed = NumberRange.new(9 + 12 * f, 16 + 22 * f), NumberRange.new(13 + 18 * f, 22 + 36 * f)
	end
	r.light.Brightness, r.light.Range = 1 + 2.4 * f, 18 + 26 * f
	r.turn += dt * (1.6 + 4 * f)
	for i, g in ipairs(r.rings) do
		local s = size * (i == 1 and 2.4 or 1.3) * (1 + 0.04 * math.sin(now * 9 + i))
		g.part.Size = Vector3.new(s, 0.05, s)
		g.part.CFrame = CFrame.new(w + Vector3.new(0, 0.2 + i * 0.05, 0)) * CFrame.Angles(0, r.turn * (i == 1 and 1 or 1.4), 0)
		g.img.Transparency = i == 1 and 0.5 - 0.2 * f or 0.6 - 0.3 * f
	end
	if now - r.wave > 0.95 - 0.4 * f then
		r.wave = now
		ripple(w, size * 2.8 + 12 * f, 1.5, WHITE, 0.62)
	end
end

-- ═════ Volar a ras del agua ═════
local wakes, under = {}, {}
local function buildWake()
	local p = holder(CFrame.new(), nil, Vector3.new(1, 0.2, 1))
	p.Name = "EstelaAgua"
	local w = {part = p, wings = {}, trails = {}, points = {}}
	for _, sg in ipairs({-1, 1}) do -- las dos alas de agua
		local at = Instance.new("Attachment")
		at.CFrame = CFrame.new(sg * 2.6, 0, 1) * CFrame.Angles(0, 0, math.rad(-sg * 40))
		at.Parent = p
		w.points[at] = at.Position
		w.wings[#w.wings + 1] = {
			mist = emitter(at, {Size = K(0, 1.2, 1, 7.5), Transparency = K(0, 0.15, 0.5, 0.45, 1, 1), Lifetime = NumberRange.new(0.6, 1.1), Acceleration = Vector3.new(0, -44, 0), SpreadAngle = Vector2.new(12, 12), Enabled = false}),
			drops = emitter(at, streak({Size = K(0, 0.8, 1, 0.25), Transparency = K(0, 0.05, 0.8, 0.15, 1, 1), Lifetime = NumberRange.new(0.6, 1.2), Acceleration = Vector3.new(0, -52, 0), SpreadAngle = Vector2.new(16, 16), Enabled = false})),
		}
	end
	-- espuma tendida sobre el agua: una ancha en el centro y dos líneas que se abren
	for _, x in ipairs({{-2.4, 2.4, 0.35, 1.5}, {-4.4, -2.6, 0.2, 1.1}, {2.6, 4.4, 0.2, 1.1}}) do
		local a0, a1 = Instance.new("Attachment"), Instance.new("Attachment")
		a0.Position, a1.Position = Vector3.new(x[1], 0.1, 0), Vector3.new(x[2], 0.1, 0)
		a0.Parent, a1.Parent = p, p
		w.points[a0], w.points[a1] = a0.Position, a1.Position
		local t = Instance.new("Trail")
		t.Attachment0, t.Attachment1, t.FaceCamera, t.Lifetime, t.MinLength, t.Enabled = a0, a1, false, x[4], 0.6, false
		t.Color, t.LightEmission, t.LightInfluence = ColorSequence.new(WHITE), 0.2, 0.7
		t.Transparency, t.WidthScale = K(0, 1, 0.06, x[3], 0.5, 0.6, 1, 1), K(0, 0.5, 1, 1)
		t.Texture, t.TextureMode = CFG.TEX.COLUMN, Enum.TextureMode.Stretch
		t.Parent = p
		w.trails[#w.trails + 1] = t
	end
	return w
end
local function wakeOn(w, on)
	for _, g in ipairs(w.wings) do g.mist.Enabled, g.drops.Enabled = on, on end
	for _, t in ipairs(w.trails) do t.Enabled = on end
end
local function stepFlight(char, root, now)
	local v = root.AssemblyLinearVelocity
	local flat = Vector3.new(v.X, 0, v.Z)
	local speed = flat.Magnitude
	local pos = root.Position
	local w = wakes[char]
	local hit = (speed > 30 or under[char]) and near(pos) and waterUnder(pos, VUELO)
	local fast = hit and speed > 30 and char:GetAttribute("Flying") == true
	if fast then
		if not w then
			w = buildWake()
			wakes[char] = w
		end
		local h = 1 - math.clamp((pos.Y - hit.Y - 3) / VUELO, 0, 0.6) -- cuanto más bajo, más agua
		local f = math.clamp((speed - 30) / 110, 0, 1)
		local up = math.max(pos.Y - hit.Y - 5, 0)
		-- volando alto, la ola va más ancha y por delante: así la ve también quien vuela
		local at = hit + Vector3.new(0, 0.15, 0) + flat * 0.05 + flat.Unit * up * 2
		if not waterUnder(at + Vector3.new(0, 3, 0), 6) then at = hit + Vector3.new(0, 0.15, 0) end
		local wide = 1 + up / 9 + f * 0.6
		for point, base in pairs(w.points) do point.Position = Vector3.new(base.X * wide, base.Y, base.Z) end
		if not w.on then -- primero se coloca y luego se enciende: si no, la estela cruza el mapa
			w.part.CFrame = CFrame.lookAt(at, at + flat)
			for _, t in ipairs(w.trails) do t:Clear() end
			wakeOn(w, true)
			w.on = true
			ripple(hit, 16 + 14 * f, 0.8, WHITE, 0.2)
		end
		w.part.CFrame = CFrame.lookAt(at, at + flat)
		local high = (20 + 36 * f) * h
		for _, g in ipairs(w.wings) do
			g.mist.Speed, g.drops.Speed = NumberRange.new(high * 0.6, high), NumberRange.new(high * 0.8, high * 1.5)
			g.mist.Rate, g.drops.Rate = (46 + 60 * f) * h * mult, (40 + 70 * f) * h * mult
		end
	elseif w and w.on then
		w.on = false
		wakeOn(w, false)
	end
	-- entrar y salir del agua a velocidad
	local head = workspace:Raycast(pos + Vector3.new(0, 14, 0), Vector3.new(0, -14, 0), ray)
	local inside = head ~= nil and (head.Material == Enum.Material.Water or head.Instance.Name == "Mar")
	if under[char] ~= nil and inside ~= under[char] and math.abs(v.Y) + speed * 0.5 > 34 and near(pos) then
		local top = inside and head.Position or waterUnder(pos, 14)
		if top then geyser(top, math.clamp((v.Magnitude - 40) / 400, 0, 0.28), kiColor(char)) end
	end
	under[char] = inside
end

local function forget(char)
	dropCharge(char)
	charging[char], under[char] = nil, nil
	local w = wakes[char]
	wakes[char] = nil
	if w then
		wakeOn(w, false)
		Debris:AddItem(w.part, 2)
	end
end
RunService.Heartbeat:Connect(function(dt)
	local now = os.clock()
	for _, plr in ipairs(Players:GetPlayers()) do
		local char = plr.Character
		local root = char and char:FindFirstChild("HumanoidRootPart")
		if root then
			stepCharge(char, root, now, dt)
			stepFlight(char, root, now)
		end
	end
	for _, set in ipairs({rigs, wakes, charging, under}) do
		for char in pairs(set) do
			if not char:IsDescendantOf(workspace) or not char:FindFirstChild("HumanoidRootPart") then forget(char) end
		end
	end
end)

-- ═════ Avisos del servidor ═════
local function num(v, default) return math.clamp(tonumber(v) or default, 0, 1) end
local function on(name, fn)
	task.spawn(function()
		local r = remotes:WaitForChild(name, 60)
		if r then r.OnClientEvent:Connect(fn) end
	end)
end
local function starts(name, dura, fuerza)
	on(name, function(char) if typeof(char) == "Instance" then charging[char] = {t0 = os.clock(), dura = dura, fuerza = fuerza} end end)
end
local function stops(char) if typeof(char) == "Instance" then charging[char] = nil end end
starts("StartCharge", CFG.CHARGE_TIME or 3, 0.8)
starts("GenkiCharge", CFG.GENKI_CHARGE_TIME or 7, 1.3)
starts("FinalFlashCharge", 3, 0.9)
on("CancelCharge", stops)
on("FireBeam", function(char, a, b, power)
	stops(char)
	beam(char, a, b, num(power, 0.5), CFG.beamDuration(num(power, 0.5))) -- lo que dura el rayo de verdad
end)
on("FinalFlashFire", function(char, a, b, power, dur)
	stops(char)
	beam(char, a, b, num(power, 0.8), math.min(tonumber(dur) or 1, 2), CFG.GOLD)
end)
on("KiBlastFx", function(char, a, b, travel)
	if typeof(b) ~= "Vector3" then return end
	local w = waterUnder(b, 3)
	if w then task.delay(tonumber(travel) or 0.2, geyser, w, 0, kiColor(char)) end
end)
on("GenkiThrow", function(char, a, b, power, travel)
	stops(char)
	if typeof(b) ~= "Vector3" then return end
	local w = waterUnder(b, 8)
	if w then task.delay((tonumber(travel) or 1) + 0.18, tidal, w, num(power, 0.5), kiColor(char)) end
end)
local SKILLS = {masenko = 0.35, galick_gun = 0.6, death_beam = 0, big_bang = 0.7}
on("SkillFx", function(char, id, a, b)
	local k = SKILLS[id]
	if k then beam(char, a, b, k, id == "death_beam" and 0.2 or 0.8, id == "galick_gun" and Color3.fromRGB(190, 110, 255) or nil) end
end)
