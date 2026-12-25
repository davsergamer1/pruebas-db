--[[
====================================================
Kamehameha / MenuStage.lua  (ModuleScript)
====================================================
El escenario 3D del menú: una plataforma de piedra sobre las nubes, con un sol
enorme detrás, donde se ve a tu personaje con su aura. Solo existe en tu
pantalla (se crea en el cliente, muy por encima del mapa) y solo mientras el
menú está abierto.

  Stage.Open(char) / Stage.Close()
  Stage.View(nombre)            mueve la cámara al plano de esa página (ver SHOTS)
  Stage.SetFrame(nombre, x, y, alto)   en qué parte de la pantalla (0..1) va el personaje
  Stage.Tint(color)             color del sol, el aura y las luces
  Stage.Burst(color, fuerza)    estallido de ki
  Stage.Spend(id, color)        la esfera de esa estadística entra en el cuerpo
  Stage.SetStats(stats)         tamaño de las esferas de estadísticas
  Stage.Swing(grados)           giro breve de la cámara (al cambiar de categoría)
  Stage.Levitate(bool)          el personaje flota (transformaciones)
  Stage.Form(id)                el personaje se ve transformado (nil = normal)
  Stage.Drag(dx) / Stage.dragging   girar al personaje
  Stage.Sound(nombre, tono)     sonidos del menú

La cámara va con muelles: cada valor persigue al suyo y nunca salta. Con
"reducir movimiento" activado en Roblox va directa, sin balanceos.
]]

local RunService   = game:GetService("RunService")
local GuiService   = game:GetService("GuiService")
local SoundService = game:GetService("SoundService")
local UserInputService = game:GetService("UserInputService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local CFG    = require(script.Parent.Config)
local Utils  = require(script.Parent.Utils)
local SkillIcons = require(script.Parent.SkillIcons)
local Animador = require(ReplicatedStorage:WaitForChild("AnimadorGuerrero"))
local Skills = require(ReplicatedStorage:WaitForChild("SkillsConfig"))
local NSQ, CSQ, TW, ES, ED = Utils.NSQ, Utils.CSQ, Utils.TW, Utils.ES, Utils.ED

local Stage = {dragging = false, isOpen = false}

local ORIGIN = Vector3.new(0, 3000, 0)
local ATLAS  = "rbxassetid://100742153418449" -- llamas de contorno, las del SSJ
local FLARE  = CFG.PARTICLE_FLARE_TEXTURE
local SPARK  = "rbxasset://textures/particles/sparkles_main.dds"
local SMOKE  = "rbxasset://textures/particles/smoke_main.dds"
local WHITE  = Color3.new(1, 1, 1)
local FONDO  = "rbxassetid://74259913304133"
local STEP   = "KamehamehaMenuStage"

-- Planos de cámara. yaw/pitch en grados (yaw > 0: la cámara se va hacia la derecha del personaje),
-- y = altura a la que mira, span = trozo del cuerpo (en studs) que debe caber en el hueco.
local SHOTS = {
	tecnicas     = {yaw = 10,  pitch = 2,  y = 3.0, span = 6.8, fov = 34},
	estadisticas = {yaw = -20, pitch = -5, y = 3.0, span = 8.4, fov = 42},
	controles    = {yaw = 34,  pitch = 12, y = 3.4, span = 9,   fov = 38},
	progreso     = {yaw = -38, pitch = 16, y = 3.2, span = 11,  fov = 44},
}
local frames = {}
for name in pairs(SHOTS) do frames[name] = {0.5, 0.5, 0.75} end

-- ═════ Muelles ═════
local function spring(x, freq, damp) return {x = x, v = 0, goal = x, f = freq or 2.4, d = damp or 0.8} end
local function stepSpring(s, dt)
	local w = s.f * 2 * math.pi * 0.5
	local n = math.max(1, math.ceil(dt / 0.008)) -- pasos pequeños: estable aunque el juego vaya a tirones
	local h = dt / n
	for _ = 1, n do
		s.v += ((s.goal - s.x) * w * w - 2 * s.d * w * s.v) * h
		s.x += s.v * h
	end
	return s.x
end
local cam = {
	yaw = spring(0, 1.5, 0.82), pitch = spring(0, 1.5, 0.9), dist = spring(14, 1.6, 0.86), y = spring(3, 1.7, 0.95),
	fov = spring(34, 1.7, 0.9), cx = spring(0.5, 1.8, 0.92), cy = spring(0.5, 1.8, 0.92), roll = spring(0, 2.2, 0.5),
}
local mx, my = 0, 0 -- puntero, suavizado: la escena se inclina un poco hacia él

-- ═════ Construcción (una sola vez) ═════
local folder, backdrop, ringNeon, rim, auraPart, sunParts, rayHolder
local chunks, balls, orbs, auraEmitters, bursts = {}, {}, {}, {}, {}
local color, colorGoal = Color3.fromRGB(255, 196, 64), Color3.fromRGB(255, 196, 64)

local function part(props, parent)
	local p = Instance.new("Part")
	p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = true, false, false, false, false
	p.TopSurface, p.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
	for k, v in pairs(props) do p[k] = v end
	p.Parent = parent or folder
	return p
end
local ROCK = ReplicatedStorage:WaitForChild("RocaFX")
local function rock(size, cf, col) -- roca con relieve de verdad
	local p = ROCK:Clone()
	p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = true, false, false, false, false
	p.Material, p.Color, p.Size, p.CFrame = Enum.Material.Rock, col, size, cf or CFrame.new()
	p.Parent = folder
	return p
end
local function disc(d, h, top, col, mat) -- cilindro tumbado con la cara de arriba a la altura `top`
	return part({Shape = Enum.PartType.Cylinder, Size = Vector3.new(h, d, d), Color = col, Material = mat or Enum.Material.Slate,
		CFrame = CFrame.new(ORIGIN + Vector3.new(0, top - h / 2, 0)) * CFrame.Angles(0, 0, math.rad(90))})
end
local function new(class, props, parent)
	local o = Instance.new(class)
	for k, v in pairs(props) do o[k] = v end
	o.Parent = parent
	return o
end

local function buildBackdrop()
	backdrop = part({Name = "Cielo", Size = Vector3.new(760, 400, 1), Color = Color3.fromRGB(20, 26, 38), Material = Enum.Material.SmoothPlastic})
	local g = new("SurfaceGui", {Face = Enum.NormalId.Front, SizingMode = Enum.SurfaceGuiSizingMode.FixedSize, CanvasSize = Vector2.new(1920, 845), LightInfluence = 0,
		Brightness = 1, ClipsDescendants = true, MaxDistance = 0}, backdrop)
	local sky = new("Frame", {Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.fromRGB(58, 34, 34), BorderSizePixel = 0, ClipsDescendants = true}, g)
	new("ImageLabel", {Name = "Atardecer", Image = FONDO, BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), ImageColor3 = Color3.fromRGB(214, 200, 206)}, sky) -- foto del propio mundo
	local center = UDim2.fromScale(0.5, 0.52)
	rayHolder = new("Frame", {AnchorPoint = Vector2.new(0.5, 0.5), Position = center, Size = UDim2.fromOffset(10, 10), BackgroundTransparency = 1}, sky)
	local rays = {}
	for i = 1, 0 do -- sin rayos de colores: atardecer limpio
		local r = new("Frame", {AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset((i % 3 == 0) and 92 or 46, 1700),
			Rotation = i * 20 + (i % 2) * 5, BackgroundColor3 = color, BorderSizePixel = 0}, rayHolder)
		new("UIGradient", {Rotation = 90, Transparency = NSQ(0, 1, 0.28, 0.95, 0.5, 0.6, 0.72, 0.95, 1, 1)}, r)
		rays[i] = r
	end
	local function circle(d, tr, z)
		local c = new("Frame", {AnchorPoint = Vector2.new(0.5, 0.5), Position = center, Size = UDim2.fromOffset(d, d), BackgroundColor3 = color, BackgroundTransparency = tr, BorderSizePixel = 0, ZIndex = z}, sky)
		new("UICorner", {CornerRadius = UDim.new(0.5, 0)}, c)
		return c
	end
	sunParts = {rays = rays, halo2 = circle(380, 1, 2), halo1 = circle(250, 1, 3), core = circle(150, 1, 4), soft = {}}
	-- el sol ya está en la foto: aquí no se dibuja ningún disco
	new("UIGradient", {Rotation = 90, Color = ColorSequence.new(WHITE, Color3.fromRGB(255, 176, 120))}, sunParts.core)
end

local function buildWorld()
	-- montañas en silueta, alrededor: al girar la cámara pasan por delante del sol
	local rng = Random.new(11)
	-- mar de nubes
	local clouds = part({Transparency = 1, Size = Vector3.new(220, 1, 220), CFrame = CFrame.new(ORIGIN - Vector3.new(0, 26, 0))})
	Utils.addParticles(clouds, {Name = "Nubes", Texture = SMOKE, Color = CSQ(0, Color3.fromRGB(226, 206, 190), 1, Color3.fromRGB(150, 148, 160)), LightEmission = 0.15, LightInfluence = 0,
		Size = NSQ(0, 26, 1, 46), Transparency = NSQ(0, 1, 0.25, 0.78, 0.75, 0.78, 1, 1), Lifetime = NumberRange.new(12, 18), Rate = 7 * CFG.PART_MULT,
		Speed = NumberRange.new(0.5, 1.5), Rotation = NumberRange.new(0, 360), RotSpeed = NumberRange.new(-4, 4), SpreadAngle = Vector2.new(180, 180)})

	-- la plataforma
	local stone, dark = Color3.fromRGB(196, 176, 158), Color3.fromRGB(116, 92, 88)
	disc(22, 1.6, 0, dark).CastShadow = true
	disc(22.8, 0.7, -0.35, Color3.fromRGB(214, 142, 46), Enum.Material.Metal)
	disc(20.6, 0.1, 0.03, stone, Enum.Material.Limestone)
	ringNeon = {disc(15.4, 0.1, 0.05, color, Enum.Material.Neon), disc(8.6, 0.1, 0.09, color, Enum.Material.Neon)}
	disc(14.9, 0.1, 0.07, stone:Lerp(dark, 0.25), Enum.Material.Limestone)
	disc(8.2, 0.1, 0.11, stone, Enum.Material.Limestone)
	for i = 0, 7 do -- losas en los ocho puntos cardinales
		local a = i / 8 * math.pi * 2
		part({Size = Vector3.new(0.5, 0.06, 2.4), Color = Color3.fromRGB(214, 142, 46), Material = Enum.Material.Metal,
			CFrame = CFrame.new(ORIGIN + Vector3.new(0, 0.09, 0)) * CFrame.Angles(0, a, 0) * CFrame.new(0, 0, -5.8)})
	end
	for i, d in ipairs({{17, 3.4}, {12, 4.4}, {6.5, 5}}) do
		disc(d[1], d[2], -1.3 - (i - 1) * 3.2, dark:Lerp(Color3.fromRGB(70, 34, 44), i / 4))
	end
	for i = 1, 14 do -- rocas que flotan (a los lados y detrás: por delante taparían la cámara)
		local a, r = math.rad(-105 + (i - 1) / 13 * 210) + rng:NextNumber(-0.1, 0.1), rng:NextNumber(12.5, 20)
		local s = rng:NextNumber(0.6, 2.6)
		local p = rock(Vector3.new(s, s * rng:NextNumber(0.6, 1), s * rng:NextNumber(0.7, 1.2)), nil, dark:Lerp(stone, rng:NextNumber(0, 0.5)))
		chunks[i] = {p = p, base = ORIGIN + Vector3.new(math.sin(a) * r, rng:NextNumber(-3, 6), math.cos(a) * r), rot = Vector3.new(rng:NextNumber(-1, 1), rng:NextNumber(-1, 1), rng:NextNumber(-1, 1)), ph = rng:NextNumber(0, 6)}
	end

	-- las siete esferas, en corona detrás de tu espalda
	for i = 1, 7 do
		local p = part({Transparency = 1, Size = Vector3.one * 0.2})
		local b = new("BillboardGui", {Size = UDim2.fromScale(0.55, 0.55), LightInfluence = 0, Brightness = 1.05}, p)
		SkillIcons.ball(b, i)
		balls[i] = {gui = b, p = p, a = (i - 1) / 7 * math.pi * 2, ph = i * 0.9}
	end
	-- una esfera de energía por estadística: crece con los puntos que le pones
	for i, id in ipairs(Skills.statOrder) do
		local c = Skills.stats[id].color
		local p = part({Name = id, Size = Vector3.one * 0.1, Transparency = 1})
		local face = new("BillboardGui", {Size = UDim2.fromScale(1, 1), LightInfluence = 0, Brightness = 1.4}, p) -- en 2D: así el color es exacto
		local dot = new("Frame", {Size = UDim2.fromScale(1, 1), BackgroundColor3 = WHITE, BorderSizePixel = 0}, face)
		new("UICorner", {CornerRadius = UDim.new(0.5, 0)}, dot)
		new("UIGradient", {Rotation = 60, Color = ColorSequence.new({ColorSequenceKeypoint.new(0, c:Lerp(WHITE, 0.75)), ColorSequenceKeypoint.new(0.5, c), ColorSequenceKeypoint.new(1, c:Lerp(Color3.new(0, 0, 0), 0.35))})}, dot)
		local glow = Utils.addParticles(p, {Texture = FLARE, Color = ColorSequence.new(c), Size = NSQ(0, 1.6, 1, 0.4), Transparency = NSQ(0, 0.4, 1, 1), Lifetime = NumberRange.new(0.3, 0.5), Rate = 12,
			Speed = NumberRange.new(0), LockedToPart = true, Enabled = false})
		local a0, a1 = new("Attachment", {Position = Vector3.new(0, 0.16, 0)}, p), new("Attachment", {Position = Vector3.new(0, -0.16, 0)}, p)
		local trail = new("Trail", {Attachment0 = a0, Attachment1 = a1, Color = ColorSequence.new(c), Transparency = NSQ(0, 0.25, 1, 1), Lifetime = 0.55, LightEmission = 1, LightInfluence = 0, WidthScale = NSQ(0, 1, 1, 0), Enabled = false}, p)
		orbs[id] = {face = face, p = p, i = i, glow = glow, trail = trail, size = 0.5, k = 0}
	end

	-- luz de frente (la del mapa no cuenta: ver LUZ)
	local keyPart = part({Transparency = 1, Size = Vector3.one * 0.2, CFrame = CFrame.lookAt(ORIGIN + Vector3.new(-2.6, 5.4, -8), ORIGIN + Vector3.new(0, 3.2, 0))})
	local key = new("PointLight", {Color = Color3.fromRGB(255, 238, 214), Range = 26, Shadows = false}, keyPart)
	key.Brightness = 0.35
	-- al volver a mostrar el escenario la luz antigua no se dibuja: se crea otra
	local function nudge()
		if not keyPart:IsDescendantOf(workspace) then return end
		task.delay(0.5, function()
			if not keyPart:IsDescendantOf(workspace) then return end
			key:Destroy()
			key = new("PointLight", {Color = Color3.fromRGB(255, 238, 214), Range = 26, Shadows = false, Brightness = 0.35}, keyPart)
		end)
	end
	keyPart.AncestryChanged:Connect(nudge)
	nudge()

	-- contraluz: solo se enciende con los estallidos (fijo, quemaba los colores del personaje)
	rim = {}
	for i, x in ipairs({-5, 5}) do
		local p = part({Transparency = 1, Size = Vector3.one * 0.2, CFrame = CFrame.lookAt(ORIGIN + Vector3.new(x, 5.5, 6.5), ORIGIN + Vector3.new(0, 3, 0))})
		rim[i] = new("SpotLight", {Color = color, Range = 24, Angle = 60, Brightness = 0, Face = Enum.NormalId.Front}, p)
	end
end

-- ═════ Aura y partículas ═════
local function buildAura()
	auraPart = part({Transparency = 1, Size = Vector3.new(3, 5, 2), Position = ORIGIN + Vector3.new(0, 3, 0)})
	local function flame(x, y, z, tilt, size, o)
		local a = part({Transparency = 1, Size = size, CFrame = CFrame.new(ORIGIN + Vector3.new(x, y + 3, z)) * CFrame.Angles(0, 0, tilt)})
		local e = Utils.addParticles(a, {Texture = ATLAS, FlipbookLayout = Enum.ParticleFlipbookLayout.Grid2x2, FlipbookMode = Enum.ParticleFlipbookMode.Random,
			Shape = Enum.ParticleEmitterShape.Box, ShapeStyle = Enum.ParticleEmitterShapeStyle.Volume, EmissionDirection = Enum.NormalId.Top, Orientation = Enum.ParticleOrientation.VelocityParallel,
			Rotation = NumberRange.new(-90), Lifetime = NumberRange.new(o.l0, o.l1), Speed = NumberRange.new(o.s0, o.s1), SpreadAngle = Vector2.new(6, 6), Acceleration = Vector3.new(0, 5, 0), Drag = 0.6,
			Size = NSQ(0, o.z * 0.55, 0.4, o.z, 1, o.z * 0.15), Transparency = NSQ(0, 1, 0.15, o.t, 0.6, o.t + 0.15, 1, 1), LightEmission = 0.3, LightInfluence = 0, ZOffset = o.zo, Rate = o.rate * CFG.PART_MULT})
		table.insert(auraEmitters, {e = e, kind = o.kind, part = a, base = a.CFrame, rate = e.Rate})
	end
	local body = {kind = "body", rate = 6, l0 = 0.5, l1 = 0.85, s0 = 6, s1 = 10, z = 6.2, t = 0.74, zo = -3}
	flame(1.4, -0.6, 0.5, 0.1, Vector3.new(1.3, 2.6, 1.4), body)
	flame(-1.4, -0.6, 0.5, -0.1, Vector3.new(1.3, 2.6, 1.4), body)
	flame(0, 1.4, 0.6, 0, Vector3.new(1.6, 1.4, 1.2), {kind = "rim", rate = 6, l0 = 0.5, l1 = 0.9, s0 = 8, s1 = 13, z = 6.8, t = 0.72, zo = -4})
	flame(0, -2.7, 0, 0, Vector3.new(3.4, 0.3, 2.4), {kind = "pale", rate = 10, l0 = 0.25, l1 = 0.45, s0 = 4, s1 = 8, z = 1.9, t = 0.5, zo = 0.5})
	local function extra(kind, props, p)
		props.Rate = (props.Rate or 0) * CFG.PART_MULT
		local e = Utils.addParticles(p or auraPart, props)
		table.insert(auraEmitters, {e = e, kind = kind, rate = props.Rate})
		return e
	end
	local floor = part({Transparency = 1, Size = Vector3.new(15, 0.2, 15), Position = ORIGIN + Vector3.new(0, 0.2, 0)})
	-- chispas que suben de toda la plataforma
	extra("pale", {Texture = SPARK, Size = NSQ(0, 0, 0.2, 0.32, 1, 0), Transparency = NSQ(0, 0, 0.7, 0.2, 1, 1), Lifetime = NumberRange.new(2, 3.6), Speed = NumberRange.new(1.5, 4), Rate = 20,
		EmissionDirection = Enum.NormalId.Top, SpreadAngle = Vector2.new(12, 12), Orientation = Enum.ParticleOrientation.VelocityParallel, Squash = NSQ(0, -2, 1, -2)}, floor)
	extra("bolt", {Texture = CFG.BOLT_TEXTURE, Size = NSQ(0, 1.3, 1, 2.4), Transparency = NSQ(0, 0, 0.4, 0.5, 0.6, 0.05, 1, 1), Lifetime = NumberRange.new(0.08, 0.18), Speed = NumberRange.new(0), Rate = 2.5,
		Rotation = NumberRange.new(0, 360), Shape = Enum.ParticleEmitterShape.Box, ShapeStyle = Enum.ParticleEmitterShapeStyle.Surface, ZOffset = 1})
	-- estallidos: solo salen con Emit
	bursts.spark = extra("pale", {Texture = SPARK, Size = NSQ(0, 0.7, 1, 0), Transparency = NSQ(0, 0, 0.6, 0.2, 1, 1), Lifetime = NumberRange.new(0.5, 1), Speed = NumberRange.new(14, 30), Drag = 4, SpreadAngle = Vector2.new(180, 180),
		Orientation = Enum.ParticleOrientation.VelocityParallel, Squash = NSQ(0, -3, 1, -1)})
	bursts.dust = extra("dust", {Texture = SMOKE, Size = NSQ(0, 1, 1, 5), Transparency = NSQ(0, 0.55, 0.5, 0.8, 1, 1), Lifetime = NumberRange.new(0.6, 1), Speed = NumberRange.new(16, 26), Drag = 3, LightEmission = 0.1,
		Shape = Enum.ParticleEmitterShape.Disc, ShapeStyle = Enum.ParticleEmitterShapeStyle.Surface, ShapeInOut = Enum.ParticleEmitterShapeInOut.Outward, Rotation = NumberRange.new(0, 360)},
		part({Transparency = 1, Size = Vector3.new(3, 0.2, 3), Position = ORIGIN + Vector3.new(0, 0.4, 0)}))
	bursts.flare = extra("pale", {Texture = FLARE, Size = NSQ(0, 3, 0.3, 11, 1, 6), Transparency = NSQ(0, 0.25, 1, 1), Lifetime = NumberRange.new(0.35), Speed = NumberRange.new(0), ZOffset = -2})
end

local function paintAura(c)
	local h, s = c:ToHSV()
	local deep, pale = Color3.fromHSV((h + 0.06) % 1, math.min(s + 0.25, 1), 1), c:Lerp(WHITE, 0.7)
	local seq = {body = CSQ(0, c, 1, pale), rim = CSQ(0, deep, 1, c), pale = CSQ(0, pale, 1, c), bolt = ColorSequence.new(c:Lerp(WHITE, 0.6)), dust = ColorSequence.new(Color3.fromRGB(235, 205, 180))}
	for _, a in ipairs(auraEmitters) do a.e.Color = seq[a.kind] end
end

local function build()
	folder = new("Folder", {Name = "KamehamehaMenuStage"}, nil)
	buildBackdrop()
	buildWorld()
	buildAura()
	paintAura(color)
end

-- ═════ Tu personaje ═════
local avatar, turn, turnV, baseY = nil, 0, 0, 3
local anima -- el que lo mueve (AnimadorGuerrero)
local posar -- pone la pose de la página abierta
local lift = spring(0, 1.4, 0.6)
local HAIR_FORMS = {ssj = true, ssj2 = true, ssj3 = true, ssg = true, ssb = true, ui = true} -- el Kaioken no cambia el pelo
local form, wornForm, hairStore = nil, nil, {}
local ownForm, known = nil, true -- forma que llevas puesta de verdad y si se conoce tu pelo original
local function dress(pop)
	local want = form or ownForm -- sin nada que enseñar, se te ve como vas
	if not avatar or not known or wornForm == want then return end
	wornForm = want
	local dueno = game:GetService("Players").LocalPlayer.Character
	avatar:SetAttribute("RazaSinPelo", dueno and dueno:GetAttribute("RazaSinPelo"))
	avatar:SetAttribute("PeloFamilia", dueno and dueno:GetAttribute("PeloFamilia"))
	require(script.Parent.Aura).Dress(avatar, want and HAIR_FORMS[want] and want or nil, hairStore, pop)
end
local function buildAvatar(char)
	if anima then anima.parar() anima = nil end
	if avatar then avatar:Destroy() avatar = nil end
	if not char or not char:FindFirstChild("HumanoidRootPart") then return end
	local was = char.Archivable
	char.Archivable = true
	local m = char:Clone()
	char.Archivable = was
	if not m then return end
	for _, d in ipairs(m:GetDescendants()) do -- la copia puede pillar el pelo a medio mover
		if d:IsA("BasePart") and d:GetAttribute("Tam") then d.Size = d:GetAttribute("Tam") end
		if d:IsA("Motor6D") and d.Name == "Fisica" then d.Transform = CFrame.new() end
	end
	wornForm, hairStore = nil, {}
	ownForm = char:GetAttribute("SSJ") == true and (char:GetAttribute("Form") or "ssj") or nil
	known = ownForm == nil or require(script.Parent.Aura).Adopt(m, char, hairStore)
	for k in pairs(m:GetAttributes()) do m:SetAttribute(k, nil) end
	for _, d in ipairs(m:GetDescendants()) do
		if d:IsA("LuaSourceContainer") or d:IsA("Sound") or d:IsA("ParticleEmitter") or d:IsA("Trail") or d:IsA("Beam") or d:IsA("Light") or d:IsA("BillboardGui") or d:IsA("Highlight") or d:IsA("ForceField")
			or d:IsA("Constraint") and not d:IsA("AnimationConstraint") and not d:IsA("BallSocketConstraint") then
			d:Destroy()
		elseif d:IsA("BasePart") then
			d.CanCollide, d.CanQuery, d.CanTouch, d.LocalTransparencyModifier = false, false, false, 0
			d.AssemblyLinearVelocity = Vector3.zero
		end
	end
	local root, hum = m:FindFirstChild("HumanoidRootPart"), m:FindFirstChildOfClass("Humanoid")
	if not root or not hum then m:Destroy() return end
	hum.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
	hum.HealthDisplayType = Enum.HumanoidHealthDisplayType.AlwaysOff
	hum.EvaluateStateMachine = false
	root.Anchored = true
	m.PrimaryPart = root
	m.Name = "Personaje"
	baseY = (hum.RigType == Enum.HumanoidRigType.R6) and root.Size.Y / 2 + (m:FindFirstChild("Left Leg") and m["Left Leg"].Size.Y or 2) + hum.HipHeight or hum.HipHeight + root.Size.Y / 2
	m.Parent = folder
	avatar, turn, turnV = m, 0, 0
	local animator = hum:FindFirstChildOfClass("Animator") or new("Animator", {}, hum)
	for _, t in ipairs(animator:GetPlayingAnimationTracks()) do t:Stop(0) end
	if hum.RigType == Enum.HumanoidRigType.R6 then
		anima = Animador.nuevo(m, {pose = "cayendo", golpe = function(k) cam.fov.v += 14 * k end})
		posar()
		dress(false)
		return
	end
	local anim = Instance.new("Animation")
	anim.AnimationId = (hum.RigType == Enum.HumanoidRigType.R6) and "rbxassetid://180435571" or "rbxassetid://507766388"
	pcall(function()
		local track = animator:LoadAnimation(anim)
		track.Looped = true
		track:Play(0)
	end)
	dress(false)
end

-- ═════ Sonidos ═════
local SOUNDS = {
	hover = {"clickfast.wav", 0.12, 1.5}, select = {"switch.wav", 0.25, 1.15}, page = {"swoosh.wav", 0.35, 0.9}, open = {"swordlunge.wav", 0.3, 0.7}, close = {"swoosh.wav", 0.3, 0.7},
	equip = {"unsheath.wav", 0.3, 1.25}, remove = {"snap.mp3", 0.3, 0.8}, spend = {"electronicpingshort.wav", 0.28, 1}, deny = {"button.wav", 0.2, 0.7}, burst = {"impact_explosion_03.mp3", 0.16, 1.5},
}
local pool = {}
function Stage.Sound(name, pitch)
	local d = SOUNDS[name]
	if not d then return end
	local s = pool[name]
	if not s then
		s = new("Sound", {Name = "Menu_" .. name, SoundId = "rbxasset://sounds/" .. d[1], Volume = d[2]}, SoundService)
		pool[name] = s
	end
	s.PlaybackSpeed = d[3] * (pitch or 1)
	s.TimePosition = 0
	s:Play()
end

-- ═════ Órdenes ═════
local view, statsOn, levitate, flash = "tecnicas", false, false, 0
local calm = false

function posar(prisa)
	if not anima then return end
	local pose = levitate and "flota" or (view == "estadisticas" and "erguido" or "guardia")
	anima.grupo = not levitate and (view == "estadisticas" and "personaje" or view == "tecnicas" and "inicio") or nil
	anima.poner(pose, prisa)
end
local function aim(name, now)
	local s, f = SHOTS[name], frames[name]
	local vis = s.span / math.max(f[3], 0.1) -- studs de alto que se ven en toda la pantalla
	-- si el personaje va en la parte alta (pantalla vertical), la cámara sube para que el suelo no lo tape
	local goals = {yaw = s.yaw, pitch = s.pitch + math.max(0.45 - f[2], 0) * 70, y = s.y, fov = s.fov, cx = f[1], cy = f[2], dist = vis / (2 * math.tan(math.rad(s.fov) / 2)), roll = 0}
	for k, v in pairs(goals) do
		cam[k].goal = v
		if now or calm then cam[k].x, cam[k].v = v, 0 end
	end
end
function Stage.SetFrame(name, x, y, h)
	frames[name] = {x, y, h}
	if name == view then aim(view) end
end
function Stage.View(name)
	if not SHOTS[name] then return end
	local changed = view ~= name
	view, statsOn = name, name == "estadisticas"
	aim(name)
	if changed then posar() end
	if changed and Stage.isOpen and not calm then cam.roll.v += (cam.yaw.goal > cam.yaw.x) and 14 or -14 end
	for _, o in pairs(orbs) do o.glow.Enabled, o.trail.Enabled = statsOn, statsOn end
	for _, b in ipairs(balls) do b.gui.Enabled = name == "tecnicas" or statsOn end -- detrás de los tableros solo estorban
end
function Stage.Tint(c)
	colorGoal = c
	if folder then paintAura(c) end
end
function Stage.Swing(deg) if not calm then cam.yaw.v += deg * 6 cam.dist.v += 6 end end
function Stage.Form(id)
	if id == form then return end
	form = id
	if not Stage.isOpen then return end
	dress(true)
	if id and HAIR_FORMS[id] and known then
		Stage.Burst(nil, 0.7)
		if anima then anima.hacer("poder") end
	end
end
function Stage.Levitate(on)
	if levitate ~= on then levitate = on posar() end
end
function Stage.Drag(dx) turnV = dx * 0.7 turn += dx * 0.012 end
function Stage.Zoom(d) cam.dist.v += d end
local lastStats = {}
function Stage.SetStats(stats)
	lastStats = stats
	for id, o in pairs(orbs) do o.size = 0.26 + 0.3 * math.sqrt((stats[id] or 0) / Skills.STAT_MAX) end
end

function Stage.Burst(c, k)
	if not Stage.isOpen then return end
	c, k = c or colorGoal, k or 1
	local at = ORIGIN + Vector3.new(0, 3 + lift.x, 0)
	local function shell(r0, r1, t, mat)
		local b = part({Shape = Enum.PartType.Ball, Size = Vector3.one * r0, Color = c, Material = mat, Transparency = 0.1, Position = at})
		TW(b, {Size = Vector3.one * r1}, t, ES.Quart, ED.Out)
		TW(b, {Transparency = 1}, t, ES.Quad, ED.In)
		task.delay(t, b.Destroy, b)
	end
	shell(2, 9 + 7 * k, 0.5, Enum.Material.ForceField)
	local wave = disc(3, 0.08, 0.16, c, Enum.Material.Neon) -- onda por el suelo
	wave.Transparency = 0.35
	TW(wave, {Size = Vector3.new(0.08, 20, 20), Transparency = 1}, 0.5, ES.Quart, ED.Out)
	task.delay(0.5, wave.Destroy, wave)
	bursts.spark:Emit(math.floor(26 * k))
	bursts.dust:Emit(math.floor(12 * k))
	bursts.flare:Emit(1)
	flash = math.max(flash, k)
	if not calm then
		cam.dist.v -= 16 * k
		cam.fov.v += 26 * k
		cam.roll.v += (math.random() < 0.5 and -9 or 9) * k
	end
end

function Stage.Spend(id, c)
	local o = orbs[id]
	if not Stage.isOpen or not o then return end
	if anima then anima.hacer("poder") end
	local from = o.p.Position
	local b = part({Shape = Enum.PartType.Ball, Size = Vector3.one * 0.55, Color = c:Lerp(WHITE, 0.4), Material = Enum.Material.Neon, Position = from})
	local a0, a1 = new("Attachment", {Position = Vector3.new(0, 0.28, 0)}, b), new("Attachment", {Position = Vector3.new(0, -0.28, 0)}, b)
	new("Trail", {Attachment0 = a0, Attachment1 = a1, Color = ColorSequence.new(c), Transparency = NSQ(0, 0, 1, 1), Lifetime = 0.3, LightEmission = 1, LightInfluence = 0, FaceCamera = true, WidthScale = NSQ(0, 1, 1, 0)}, b)
	local mid = from + Vector3.new(math.random(-2, 2), 3.5, math.random(-1, 1))
	local t0, T = os.clock(), 0.3
	local conn
	conn = RunService.RenderStepped:Connect(function()
		local t = math.min((os.clock() - t0) / T, 1)
		local to = ORIGIN + Vector3.new(0, 3.2 + lift.x, 0)
		if b.Parent then b.Position = from:Lerp(mid, t):Lerp(mid:Lerp(to, t), t) end
		if t >= 1 then
			conn:Disconnect()
			b.Transparency = 1
			task.delay(0.35, b.Destroy, b)
			Stage.Burst(c, 0.45)
		end
	end)
end

-- ═════ Cada fotograma ═════
local shown = 0
local function step(dt)
	dt = math.min(dt, 0.1)
	local t = os.clock()
	local camera = workspace.CurrentCamera
	if not camera then return end
	if camera.CameraType ~= Enum.CameraType.Scriptable then camera.CameraType = Enum.CameraType.Scriptable end
	shown += dt

	-- cámara
	for _, s in pairs(cam) do stepSpring(s, dt) end
	local vp = camera.ViewportSize
	local tx, ty = 0, 0
	if not calm and UserInputService.PreferredInput == Enum.PreferredInput.KeyboardAndMouse then
		local m = UserInputService:GetMouseLocation()
		tx, ty = math.clamp(m.X / math.max(vp.X, 1) * 2 - 1, -1, 1), math.clamp(m.Y / math.max(vp.Y, 1) * 2 - 1, -1, 1)
	end
	local a = 1 - math.exp(-5 * dt)
	mx += (tx - mx) * a
	my += (ty - my) * a
	local sway = calm and 0 or 1
	local yaw = math.rad(cam.yaw.x + mx * 5 + math.sin(t * 0.35) * 1.6 * sway)
	local pitch = math.rad(cam.pitch.x + my * 3 + math.sin(t * 0.27 + 1) * 0.8 * sway)
	local dist, fov = math.clamp(cam.dist.x, 5, 60), math.clamp(cam.fov.x, 20, 90)
	local look = ORIGIN + Vector3.new(0, cam.y.x + lift.x * 0.8, 0)
	-- la cámara mira al personaje desde delante (el personaje mira hacia -Z)
	local dir = Vector3.new(-math.sin(yaw) * math.cos(pitch), math.sin(pitch), -math.cos(yaw) * math.cos(pitch))
	local visH = 2 * dist * math.tan(math.rad(fov) / 2)
	local visW = visH * vp.X / math.max(vp.Y, 1)
	local pos = look + dir * dist
	if pos.Y < ORIGIN.Y + 0.7 then pos = Vector3.new(pos.X, ORIGIN.Y + 0.7, pos.Z) end -- nunca por debajo del suelo
	local cf = CFrame.lookAt(pos, look) * CFrame.new(-(cam.cx.x - 0.5) * visW, (cam.cy.x - 0.5) * visH, 0) * CFrame.Angles(0, 0, math.rad(cam.roll.x))
	camera.FieldOfView = fov
	camera.CFrame = cf
	camera.Focus = CFrame.new(look)

	-- el cielo acompaña a medias: el sol se desplaza despacio y nunca se ve el borde
	local far = 190
	local needH = 2 * far * math.tan(math.rad(fov) / 2)
	local needW = needH * vp.X / math.max(vp.Y, 1)
	local bh = math.max(needH, needW * 845 / 1920) * 1.26 -- sobra un margen para poder desplazarla
	local bw = bh * 1920 / 845
	local roomX, roomY = (bw - needW) / 2 * 0.92, (bh - needH) / 2 * 0.92
	if math.abs(backdrop.Size.Y - bh) > 0.5 then backdrop.Size = Vector3.new(bw, bh, 1) end
	-- el sol de la foto (a un 42 % del ancho) queda detrás del personaje y se corre al girar
	local sx = (cam.cx.x - 0.5) * needW + bw * 0.077 - math.deg(yaw) * 1.1
	backdrop.CFrame = cf * CFrame.new(math.clamp(sx, -roomX, roomX), math.clamp(math.deg(pitch) * 1.6 + 6, -roomY, roomY), -far) * CFrame.Angles(0, math.pi, 0)
	if not calm then rayHolder.Rotation = (t * 4) % 360 end

	-- color
	local ca = 1 - math.exp(-6 * dt)
	color = color:Lerp(colorGoal, ca)
	flash = math.max(flash - dt * 2.4, 0)
	local hot = color:Lerp(WHITE, math.min(flash * 0.7, 0.8))
	sunParts.core.BackgroundColor3 = color:Lerp(Color3.fromRGB(255, 240, 200), 0.35)
	sunParts.halo1.BackgroundColor3, sunParts.halo2.BackgroundColor3 = color, color
	for _, c in ipairs(sunParts.soft) do c.BackgroundColor3 = color end
	local pulse = 1 + (calm and 0 or 0.025 * math.sin(t * 1.7)) + flash * 0.12
	sunParts.halo1.Size, sunParts.halo2.Size = UDim2.fromOffset(290 * pulse, 290 * pulse), UDim2.fromOffset(400 * pulse, 400 * pulse)
	for i, r in ipairs(sunParts.rays) do r.BackgroundColor3 = (i % 2 == 0) and color or Color3.fromRGB(255, 190, 90) end
	for _, n in ipairs(ringNeon) do n.Color = hot end
	for _, l in ipairs(rim) do l.Color, l.Brightness = color, 1.2 + 1.6 * flash end

	-- personaje
	lift.goal = levitate and 0.9 or 0
	stepSpring(lift, dt)
	local bob = lift.x > 0.05 and math.sin(t * 1.8) * 0.12 * math.min(lift.x, 1) or 0
	if not Stage.dragging then
		turn += turnV * dt
		turnV *= math.exp(-3 * dt)
		if math.abs(turnV) < 0.05 then turn += -math.atan2(math.sin(turn), math.cos(turn)) * (1 - math.exp(-1.2 * dt)) end -- vuelve a mirarte despacio
	end
	local h = lift.x + bob
	local apoyo = 0
	if anima then
		anima.miraX, anima.miraY = mx * 24, my * 12
		apoyo = anima.mover(dt, t)
	end
	if avatar then avatar:PivotTo(CFrame.new(ORIGIN + Vector3.new(0, baseY + 0.11 + h + apoyo, 0)) * CFrame.Angles(0, turn + yaw * 0.35, 0)) end
	auraPart.Position = ORIGIN + Vector3.new(0, 3 + h, 0)
	local boost = (levitate and 1.5 or 1) + flash * 2
	for _, e in ipairs(auraEmitters) do
		if e.base then
			e.part.CFrame = e.base + Vector3.new(0, h, 0)
			e.e.Rate = e.rate * boost
		end
	end

	-- decorado
	for _, c in ipairs(chunks) do
		c.p.CFrame = CFrame.new(c.base + Vector3.new(0, math.sin(t * 0.6 + c.ph) * 0.8, 0)) * CFrame.Angles(c.rot.X * t * 0.2 + c.ph, c.rot.Y * t * 0.25, c.rot.Z * t * 0.2)
	end
	for i, b in ipairs(balls) do
		local an = b.a + t * 0.16
		local inA = math.clamp((shown - 0.3 - i * 0.06) / 0.55, 0, 1) -- al abrir se despliegan desde el cuerpo
		local r = 1 - (1 - inA) ^ 3
		local side, behind = Vector3.new(math.cos(yaw), 0, -math.sin(yaw)), Vector3.new(math.sin(yaw), 0, math.cos(yaw))
		b.p.Position = ORIGIN + Vector3.new(0, 4.1 + h + math.sin(an) * 3 * r, 0) + side * math.cos(an) * 3.7 * r + behind * 2.6
	end
	for _, o in pairs(orbs) do
		o.k += ((statsOn and 1 or 0) - o.k) * (1 - math.exp(-6 * dt))
		local an = t * 0.55 + o.i * math.pi / 2
		local r = 3.3 + (1 - o.k) * 5
		o.p.Position = ORIGIN + Vector3.new(math.sin(an) * r, 2.7 + h + math.cos(an) * 1.7 + math.sin(t * 1.3 + o.i * 2) * 0.25, math.cos(an) * r) -- órbita inclinada: por delante pasan bajas
		local d = o.size * o.k * (1 + 0.06 * math.sin(t * 5 + o.i))
		o.face.Size, o.face.Enabled = UDim2.fromScale(d, d), o.k > 0.03
	end
end

-- ═════ Abrir / cerrar ═════
local saved, grade
-- El menú tiene su propia luz, igual a cualquier hora: con la del mapa el sol y el foco se sumaban y el pelo de las transformaciones se quemaba
local Lighting = game:GetService("Lighting")
local LUZ = {ClockTime = 14.2, Brightness = 1.1, ExposureCompensation = -0.12, Ambient = Color3.fromRGB(96, 90, 90), OutdoorAmbient = Color3.fromRGB(118, 110, 108),
	EnvironmentDiffuseScale = 0.35, EnvironmentSpecularScale = 0.5}
local luzMapa = nil
local STEP_LUZ = "KamehamehaMenuLuz"
local function ponerLuz()
	for k, v in pairs(LUZ) do if Lighting[k] ~= v then Lighting[k] = v end end
end
function Stage.Open(char)
	if Stage.isOpen then return end
	local camera = workspace.CurrentCamera
	if not folder then build() end
	calm = GuiService.ReducedMotionEnabled
	Stage.isOpen, shown, flash = true, 0, 0
	Stage.dragging = false
	saved = {cf = camera.CFrame, fov = camera.FieldOfView}
	grade = grade or new("ColorCorrectionEffect", {Name = "KamehamehaMenuColor", Brightness = -0.04, Contrast = 0.1, Saturation = 0.08}, nil)
	grade.Parent = Lighting
	luzMapa = {}
	for k in pairs(LUZ) do luzMapa[k] = Lighting[k] end
	ponerLuz()
	RunService:BindToRenderStep(STEP_LUZ, Enum.RenderPriority.Last.Value, ponerLuz) -- el cielo del mapa y las escenas también la mueven
	folder.Parent = workspace
	Stage.View(view)
	Stage.SetStats(lastStats)
	buildAvatar(char)
	paintAura(colorGoal)
	color = colorGoal
	aim(view, true)
	if not calm then -- la cámara llega volando desde lejos
		cam.yaw.x, cam.pitch.x, cam.dist.x, cam.fov.x = cam.yaw.goal + 62, 24, cam.dist.goal * 2.3, cam.fov.goal + 22
		lift.x, lift.v = 5, -4 -- y el personaje aterriza
		if anima then anima.poner("cayendo") end
		task.delay(0.42, function()
			if not Stage.isOpen then return end
			Stage.Burst(nil, 0.8)
			if not anima then return end
			anima.poner("aterriza", 2.4)
			task.delay(0.4, function() if Stage.isOpen and anima and anima.base == "aterriza" then posar(0.9) end end)
		end)
	end
	RunService:BindToRenderStep(STEP, Enum.RenderPriority.Camera.Value + 5, step)
	step(0)
end
function Stage.Close()
	if not Stage.isOpen then return end
	Stage.isOpen = false
	RunService:UnbindFromRenderStep(STEP)
	RunService:UnbindFromRenderStep(STEP_LUZ)
	for k, v in pairs(luzMapa) do Lighting[k] = v end
	local camera = workspace.CurrentCamera
	if camera and saved then
		camera.FieldOfView = saved.fov
		camera.CFrame = saved.cf -- Roblox sigue desde esta dirección
		camera.CameraType = Enum.CameraType.Custom
	end
	if anima then anima.parar() anima = nil end
	if avatar then avatar:Destroy() avatar = nil end
	folder.Parent, grade.Parent = nil, nil
end
Stage.Refresh = function(char) if Stage.isOpen then buildAvatar(char) end end

return Stage
