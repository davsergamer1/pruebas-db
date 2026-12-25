--[[
====================================================
Kamehameha / MeleeFX.lua  (ModuleScript)
====================================================
Efectos del cuerpo a cuerpo (solo presenta; el daño lo decide el servidor):

  MeleeFX.color(char)                 color de la energía según la forma
  MeleeFX.swing(char, n)              estela del puño / pie + sonido al aire
  MeleeFX.hit(pos, dir, heavy, color) destello, chispas y onda al conectar
  MeleeFX.block(pos, dir, perfect)    chispa contra la guardia
  MeleeFX.chargeFist(char) -> stop()  brillo en el puño mientras mantienes el ataque
]]

local Debris = game:GetService("Debris")
local Skills = require(game:GetService("ReplicatedStorage"):WaitForChild("SkillsConfig"))
local CFG    = require(script.Parent.Config)
local Utils  = require(script.Parent.Utils)
local Extras = require(script.Parent.Extras)
local Epico = require(script.Parent.Epico)
local Sounds = require(script.Parent.Sounds)

local NSQ, CSQ, TW, ES, ED = Utils.NSQ, Utils.CSQ, Utils.TW, Utils.ES, Utils.ED
local mult = CFG.MULT -- sigue al modo de gráficos
local FLARE = CFG.PARTICLE_FLARE_TEXTURE or ""
local SPARK = "rbxasset://textures/particles/sparkles_main.dds"

local FX = {}

function FX.color(char)
	if char and char:GetAttribute("SSJ") then return Skills.formInfo(char:GetAttribute("Form") or "ssj", CFG).color or CFG.GOLD end
	if char and char:GetAttribute("Kaioken") then return CFG.CRIMSON or Color3.fromRGB(255, 35, 45) end
	return CFG.CYAN
end

-- Miembro que golpea en cada paso de la cadena (R6 / R15)
local function limbOf(char, n)
	if n == 2 or (n == 4 and char:FindFirstChild("Left Arm")) then return char:FindFirstChild("Left Arm") or char:FindFirstChild("LeftHand") end
	if n == 3 then return char:FindFirstChild("Right Leg") or char:FindFirstChild("RightFoot") end
	return char:FindFirstChild("Right Arm") or char:FindFirstChild("RightHand")
end

function FX.swing(char, n)
	local limb = limbOf(char, n)
	if not limb then return end
	local big = n >= #Skills.melee.damage
	local tip = -limb.Size.Y / 2
	local a0, a1 = Instance.new("Attachment"), Instance.new("Attachment")
	a0.Position, a1.Position = Vector3.new(0, tip - 0.1, 0), Vector3.new(0, tip + (big and 1.5 or 0.9), 0)
	a0.Parent, a1.Parent = limb, limb
	local tr = Instance.new("Trail")
	tr.Attachment0, tr.Attachment1 = a0, a1
	tr.Color = ColorSequence.new(CFG.WHITE, FX.color(char))
	tr.Transparency = NSQ(0, 0.25, 1, 1)
	tr.Lifetime = big and 0.22 or 0.15
	tr.LightEmission, tr.LightInfluence = 1, 0
	tr.MinLength = 0.05
	tr.Parent = limb
	task.delay(big and 0.3 or 0.2, function() tr.Enabled = false end)
	for _, o in ipairs({tr, a0, a1}) do Debris:AddItem(o, 0.7) end
	Sounds.playAt(limb.Position, CFG.SOUND_SWING, big and 0.7 or 0.45, big and 0.85 or 1.15)
end

-- Emisor de un solo disparo en un punto
local function burst(folder, cf, props, count)
	local p = Utils.newPart(Vector3.new(0.2, 0.2, 0.2), CFG.WHITE, 1, nil, folder)
	p.CFrame = cf
	p.CanQuery, p.CanTouch = false, false
	props.Rate = 0
	Utils.addParticles(p, props):Emit(math.max(1, math.floor(count * mult)))
	return p
end

-- Onda plana de aire, de cara a la dirección del golpe
local function airRing(folder, pos, dir, r, t, color)
	local p, faces = Utils.sheet(CFG.TEX.RING, pos, dir, 0.8, color, folder, 1.8)
	TW(p, {Size = Vector3.new(r * 2, 0.05, r * 2)}, t, ES.Quart, ED.Out)
	for _, d in ipairs(faces) do TW(d, {Transparency = 1}, t, ES.Quad, ED.In) end
end

local function newFolder(name, life)
	local f = Instance.new("Folder")
	f.Name = name
	f.Parent = workspace
	Debris:AddItem(f, life)
	return f
end

function FX.hit(pos, dir, heavy, color)
	local folder = newFolder("MeleeHit", 2.6)
	local cf = CFrame.lookAt(pos, pos + dir)
	local s = heavy and 1.9 or 1
	-- estrella de impacto
	local star = burst(folder, cf, {
		Texture = FLARE, Color = CSQ(0, CFG.WHITE, 1, color), Size = NSQ(0, 2.2 * s, 0.25, 4.4 * s, 1, 0),
		Transparency = NSQ(0, 0, 0.5, 0.15, 1, 1), Lifetime = NumberRange.new(0.14, 0.2), Speed = NumberRange.new(0),
		Rotation = NumberRange.new(0, 360), ZOffset = 1.5,
	}, 1)
	-- estallido breve y translúcido (sin contorno de cómic)
	for i, c in ipairs({color}) do
		Debris:AddItem(burst(folder, cf, {
			Texture = CFG.TEX.HITS, FlipbookLayout = Enum.ParticleFlipbookLayout.Grid2x2, FlipbookMode = Enum.ParticleFlipbookMode.Random,
			Color = ColorSequence.new(c), Size = NSQ(0, 3 * s, 0.35, (i == 1 and 7.5 or 5.4) * s, 1, (i == 1 and 8.2 or 5.8) * s),
			Transparency = NSQ(0, 0.45, 0.4, 0.7, 1, 1), Lifetime = NumberRange.new(heavy and 0.16 or 0.1), Speed = NumberRange.new(0),
			Rotation = NumberRange.new(0, 360), LightEmission = 0.7, ZOffset = 1 + i * 0.4,
		}, 1), 0.4)
	end
	Epico.rayos(folder, pos, 8 * s, color, heavy and 0.24 or 0.15)
	if heavy then -- el último golpe de la cadena revienta el aire
		Epico.onda(folder, pos, 9, CFG.WHITE, 0.36)
		Epico.impacto(pos, 45)
	end
	Utils.addLight(star, heavy and 4 or 2, heavy and 18 or 10, color)
	Debris:AddItem(star, 0.22)
	-- rayas que salen despedidas
	burst(folder, cf, {
		Texture = SPARK, Color = CSQ(0, CFG.WHITE, 0.4, color, 1, color), Size = NSQ(0, 0.3 * s, 1, 0), Acceleration = Vector3.new(0, -45, 0),
		Transparency = NSQ(0, 0, 0.6, 0.15, 1, 1), Lifetime = NumberRange.new(0.2, 0.55), Speed = NumberRange.new(22 * s, 50 * s), Drag = 4,
		SpreadAngle = Vector2.new(75, 75), EmissionDirection = Enum.NormalId.Front,
		Orientation = Enum.ParticleOrientation.VelocityParallel, Squash = NSQ(0, -2.4, 1, -1.4),
	}, heavy and 34 or 16)
	airRing(folder, pos, dir, heavy and 6 or 2, heavy and 0.3 or 0.16, CFG.WHITE)
	do -- polvo
		if heavy then task.delay(0.05, function() if folder.Parent then airRing(folder, pos + dir * 2.5, dir, 4.5, 0.34, color) end end) end
		burst(folder, cf, {
			Texture = CFG.TEX.SMOKE, FlipbookLayout = Enum.ParticleFlipbookLayout.Grid2x2, FlipbookMode = Enum.ParticleFlipbookMode.Random,
			Color = ColorSequence.new(Color3.fromRGB(176, 164, 148)),
			Size = NSQ(0, 0.8 * s, 1, 2.6 * s), Transparency = NSQ(0, 0.6, 1, 1), Lifetime = NumberRange.new(0.4, 0.95),
			Speed = NumberRange.new(10, 26), Drag = 4, SpreadAngle = Vector2.new(40, 40), EmissionDirection = Enum.NormalId.Front,
			Rotation = NumberRange.new(0, 360), LightEmission = 0, LightInfluence = 1,
		}, heavy and 16 or 5)
	end
	Sounds.playAt(pos, heavy and CFG.SOUND_HIT_HEAVY or CFG.SOUND_HIT, heavy and 1.1 or 0.8, 1)
end

function FX.block(pos, dir, perfect)
	local folder = newFolder("GuardHit", 1.2)
	local color = perfect and CFG.GOLD or Color3.fromRGB(120, 200, 255)
	local cf = CFrame.lookAt(pos, pos + dir)
	Debris:AddItem(burst(folder, cf, {
		Texture = FLARE, Color = CSQ(0, CFG.WHITE, 1, color), Size = NSQ(0, 1.4, 0.3, perfect and 6 or 2.8, 1, 0),
		Transparency = NSQ(0, 0.05, 1, 1), Lifetime = NumberRange.new(0.16, 0.22), Speed = NumberRange.new(0),
		Rotation = NumberRange.new(0, 360), ZOffset = 1.5,
	}, 1), 0.3)
	burst(folder, cf, {
		Texture = SPARK, Color = CSQ(0, CFG.WHITE, 1, color), Size = NSQ(0, 0.4, 1, 0), Transparency = NSQ(0, 0, 1, 1),
		Lifetime = NumberRange.new(0.15, 0.35), Speed = NumberRange.new(14, 30), Drag = 4, SpreadAngle = Vector2.new(80, 80),
		EmissionDirection = Enum.NormalId.Front,
	}, perfect and 26 or 10)
	airRing(folder, pos, dir, perfect and 6 or 3, 0.25, color)
	Sounds.playAt(pos, CFG.SOUND_HIT, perfect and 1 or 0.6, perfect and 1.7 or 1.4)
end

-- Brillo que crece en el puño; destella cuando el golpe cargado ya está listo
function FX.chargeFist(char)
	local limb = limbOf(char, 1)
	if not limb then return function() end end
	local color = FX.color(char)
	local at = Instance.new("Attachment")
	at.Position = Vector3.new(0, -limb.Size.Y / 2, 0)
	at.Parent = limb
	local e = Utils.addParticles(at, {
		Texture = FLARE, Color = CSQ(0, CFG.WHITE, 1, color), Size = NSQ(0, 0.4, 1, 1.6), Transparency = NSQ(0, 0.3, 1, 1),
		Lifetime = NumberRange.new(0.12, 0.2), Speed = NumberRange.new(0), Rotation = NumberRange.new(0, 360),
		LockedToPart = true, Rate = 30 * mult, ZOffset = 0.5,
	})
	local alive = true
	task.delay(Skills.melee.chargeTime, function()
		if not alive or not at.Parent then return end
		e.Size = NSQ(0, 1.2, 1, 3)
		e:Emit(3)
	end)
	return function()
		if not alive then return end
		alive = false
		e.Enabled = false
		Debris:AddItem(at, 0.4)
	end
end

return FX
