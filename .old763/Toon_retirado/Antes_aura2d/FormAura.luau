--[[
====================================================
Kamehameha / FormAura.lua  (ModuleScript)
====================================================
Aura PERMANENTE de transformacion (SSJ / Kaioken).
Usa efectos nativos de Roblox (Fire, Sparkles, ParticleEmitter sin textura
external, partes neon animadas) — funciona sin IDs de asset externos.

  local stop = FormAura.Start(char, root, "ssj" | "kaioken")
  stop()   -- apaga con fundido

Capas:
  1. Fire  grande en el torso  -> llamas reales que suben
  2. Fire  en los pies         -> llamas bajas que se expanden
  3. Sparkles alrededor        -> destellos electricos
  4. Columna neon animada      -> pilar de luz latente alto
  5. Anillo de suelo pulsante  -> disco que respira bajo los pies
  6. Dos PointLights           -> uno bajo (ambiente) + uno alto (silueta)
  7. Highlight de cuerpo       -> contorno de color brillante
  8. Rayos periodicos          -> relámpagos cada cierto tiempo
]]

local RunService = game:GetService("RunService")
local Debris     = game:GetService("Debris")

local Utils  = require(script.Parent.Utils)
local VFX    = require(script.Parent.VFX)
local Extras = require(script.Parent.Extras)
local CFG    = require(script.Parent.Config)

local TW, ES, ED = Utils.TW, Utils.ES, Utils.ED
local Color3, useForm = require(script.Parent.Palette).Scoped() -- los dorados salen del color de la forma


local FormAura = {}

local function preset(kind)
	return {
		main = CFG.GOLD or Color3.fromRGB(255, 221, 80),
		hot = CFG.WHITE or Color3.fromRGB(255, 255, 255),
		fireSize = 14,
		fireHeat = 9,
		fireSize2 = 10,
		pillarT = 0.993,
		pillarAmp = 0.004,
		shells = false,
		soft = true,
		tongues = true, -- (activa streaks + rayos dorados; las cuñas se crean solo si tongueWedges)
		tongueWedges = false,
		beatHz = (kind == "kaioken") and 2.2 or 0.75, -- el Kaioken late como un corazón acelerado
		lightLo = 0.12,
		lightHi = 0.28,
		pillarH = 34,
		pillarR = 1.3,
		boltLo = 1.2,
		boltHi = 2.6,
		ringOuter = 8,
		groundPulse = false,
		highlightFill = 0.93,
	}
end

local AURA_LOOP_SSJ = "rbxassetid://96091205570526" -- zumbido del aura en bucle

function FormAura.Start(char, root, kind)
	local form = useForm(char)
	local p = preset(kind)
	if kind ~= "kaioken" then p.main = form.main end
	local alive = true

	local folder = Instance.new("Folder")
	folder.Name = "FormAuraFX_" .. char.Name
	folder.Parent = workspace -- fuera del personaje para que el Highlight no dibuje contornos sobre las capas del aura

	local torso = char:FindFirstChild("UpperTorso") or char:FindFirstChild("Torso") or root
	local feet = char:FindFirstChild("LowerTorso") or root

	-- 1. Fuego principal en el torso (llamas volumétricas reales)
	local fire1 = Instance.new("Fire")
	fire1.Color = p.soft and Color3.fromRGB(255, 232, 60) or p.main
	fire1.SecondaryColor = p.soft and Color3.fromRGB(255, 160, 0) or p.hot
	fire1.Size = p.fireSize
	fire1.Heat = p.fireHeat
	fire1.Parent = torso

	-- 2. Fuego secundario en piernas / base
	local fire2 = Instance.new("Fire")
	fire2.Color = p.soft and Color3.fromRGB(255, 225, 40) or p.hot
	fire2.SecondaryColor = p.soft and Color3.fromRGB(255, 150, 0) or p.main
	fire2.Size = p.fireSize2
	fire2.Heat = math.max(p.fireHeat - 2, 2)
	fire2.Parent = feet
	if p.noFire then fire1.Enabled = false; fire2.Enabled = false end

	-- SSJ: fuego tambien en brazos y piernas para que la llama sea ancha y envuelva todo el cuerpo
	local extraFires = {}
	if p.soft then
		for _, nm in ipairs({"Left Arm", "Right Arm", "Left Leg", "Right Leg"}) do
			local lb = char:FindFirstChild(nm)
			if lb then
				local f = Instance.new("Fire")
				f.Color = Color3.fromRGB(255, 232, 60)
				f.SecondaryColor = Color3.fromRGB(255, 160, 0)
				f.Size = 8
				f.Heat = 7
				f.Parent = lb
				table.insert(extraFires, f)
			end
		end
	end

	-- 3. Destellos eléctricos de alta energía
	local sparks = Instance.new("Sparkles")
	sparks.Color = p.main
	sparks.SparkleColor = p.main
	sparks.Enabled = not p.soft
	sparks.Parent = torso

	-- 3b. Llamaradas de ki ascendentes (efecto Dragon Ball continuo)
	local flareEmitter = Utils.addParticles(root, {
		Texture = "rbxasset://textures/particles/smoke_main.dds",
		Color = (kind == "kaioken") and Utils.CSQ(0, p.hot, 0.35, p.main, 1, p.main) or Utils.CSQ(0, Color3.fromRGB(255, 238, 160), 0.5, Color3.fromRGB(255, 200, 45), 1, Color3.fromRGB(255, 160, 25)),
		Size = Utils.NSQ(0, 1.8, 0.45, 3.4, 1, 0.6),
		Transparency = Utils.NSQ(0, 0.3, 0.6, 0.65, 1, 1),
		Lifetime = NumberRange.new(0.35, 0.65),
		Speed = NumberRange.new(16, 26),
		EmissionDirection = Enum.NormalId.Top,
		SpreadAngle = Vector2.new(8, 8),
		LockedToPart = true,
		Rate = 0 -- lo sustituyen las llamas dibujadas,
	})
	flareEmitter.Name = "FormAuraFlames"

	-- 4. Columna / Pilar Neon vertical
	local pillar = Instance.new("Part")
	pillar.Name = "FormPillar"
	pillar.Shape = Enum.PartType.Cylinder
	pillar.Material = Enum.Material.Neon
	pillar.Color = p.main
	pillar.Transparency = p.soft and 1 or 0.9
	pillar.Size = Vector3.new(p.pillarH, p.pillarR * 2, p.pillarR * 2)
	pillar.CanCollide, pillar.CanQuery, pillar.CanTouch = false, false, false
	pillar.Massless, pillar.CastShadow = true, false
	pillar.CFrame = root.CFrame * CFrame.new(0, p.pillarH * 0.5 - 2, 0) * CFrame.Angles(0, 0, math.pi / 2)
	local pw = Instance.new("WeldConstraint")
	pw.Part0, pw.Part1 = root, pillar
	pw.Parent = pillar
	pillar.Parent = folder

	-- 5. Anillos de energía en el suelo
	local ringA = Instance.new("Part")
	ringA.Name = "FormRingA"
	ringA.Shape = Enum.PartType.Cylinder
	ringA.Material = Enum.Material.Neon
	ringA.Color = p.main
	ringA.Transparency = 1
	ringA.Size = Vector3.new(0.14, p.ringOuter * 2, p.ringOuter * 2)
	ringA.CanCollide, ringA.CanQuery, ringA.CanTouch, ringA.Massless, ringA.CastShadow = false, false, false, true, false
	ringA.CFrame = root.CFrame * CFrame.new(0, -2.9, 0) * CFrame.Angles(0, 0, math.pi / 2)
	local raw = Instance.new("WeldConstraint")
	raw.Part0, raw.Part1 = root, ringA
	raw.Parent = ringA
	ringA.Parent = folder

	local ringB = Instance.new("Part")
	ringB.Name = "FormRingB"
	ringB.Shape = Enum.PartType.Cylinder
	ringB.Material = Enum.Material.Neon
	ringB.Color = p.hot
	ringB.Transparency = 1
	ringB.Size = Vector3.new(0.18, p.ringOuter * 1.1, p.ringOuter * 1.1)
	ringB.CanCollide, ringB.CanQuery, ringB.CanTouch, ringB.Massless, ringB.CastShadow = false, false, false, true, false
	ringB.CFrame = root.CFrame * CFrame.new(0, -2.85, 0) * CFrame.Angles(0, 0, math.pi / 2)
	local rbw = Instance.new("WeldConstraint")
	rbw.Part0, rbw.Part1 = root, ringB
	rbw.Parent = ringB
	ringB.Parent = folder

	-- 5b. SSJ: siluetas de aura que envuelven cada miembro (capas neon translucidas que laten) + llamas por todo el cuerpo
	local shells, bodyEmitters = {}, {}
	if p.shells then
		for _, nm in ipairs({"Head", "Torso", "Left Arm", "Right Arm", "Left Leg", "Right Leg"}) do
			local lb = char:FindFirstChild(nm)
			if lb and lb:IsA("BasePart") then
				-- la cabeza no lleva capas (taparian la cara en los primeros planos); solo llamas
				for layer = 1, (nm == "Head") and 0 or 2 do
					local s = Instance.new("Part")
					s.Name = "FormShell" .. layer
					s.Material = Enum.Material.Neon
					s.Color = p.main
					s.Transparency = (layer == 1) and 0.86 or 0.94
					s.CanCollide, s.CanQuery, s.CanTouch, s.Massless, s.CastShadow = false, false, false, true, false
					local mult = (layer == 1) and 1.22 or 1.55
					s.Size = lb.Size * mult
					s.CFrame = lb.CFrame
					local sw = Instance.new("WeldConstraint")
					sw.Part0, sw.Part1 = lb, s
					sw.Parent = s
					s.Parent = folder
					table.insert(shells, {part = s, lb = lb, mult = mult, t0 = s.Transparency, seed = math.random() * 6.28})
				end
				-- llamas ascendentes que nacen del volumen de cada miembro
				local em = Utils.addParticles(lb, {
					Texture = "rbxasset://textures/particles/fire_main.dds",
					Color = Utils.CSQ(0, Color3.fromRGB(255, 225, 130), 0.4, Color3.fromRGB(255, 185, 45), 1, Color3.fromRGB(240, 140, 25)),
					Size = Utils.NSQ(0, 2.0, 0.4, 2.8, 1, 0.3),
					Transparency = Utils.NSQ(0, 0.55, 0.5, 0.65, 1, 1),
					Lifetime = NumberRange.new(0.8, 1.3),
					Speed = NumberRange.new(4, 8),
					EmissionDirection = Enum.NormalId.Top,
					SpreadAngle = Vector2.new(8, 8),
					Rate = ((nm == "Torso") and 30 or ((nm == "Head") and 4 or 14)) * (CFG.PART_MULT or 1),
				})
				em.Name = "FormBodyFlame"
				em.Shape = Enum.ParticleEmitterShape.Box
				em.ShapeStyle = Enum.ParticleEmitterShapeStyle.Volume
				em.LightEmission = 0.8
				em.Acceleration = Vector3.new(0, 18, 0)
				table.insert(bodyEmitters, em)
			end
		end
		-- chispas doradas que saltan del pelo
		local head = char:FindFirstChild("Head")
		if head then
			local hs = Utils.addParticles(head, {
				Texture = CFG.PARTICLE_SPARK_TEXTURE or "rbxasset://textures/particles/sparkles_main.dds",
				Color = Utils.CSQ(0, p.hot, 1, p.main),
				Size = Utils.NSQ(0, 0.45, 1, 0),
				Transparency = Utils.NSQ(0, 0, 1, 1),
				Lifetime = NumberRange.new(0.4, 0.9),
				Speed = NumberRange.new(6, 14),
				EmissionDirection = Enum.NormalId.Top,
				SpreadAngle = Vector2.new(35, 35),
				Rate = 30 * (CFG.PART_MULT or 1),
			})
			hs.Name = "FormHairSparks"
			hs.LightEmission = 1
			table.insert(bodyEmitters, hs)
		end
	end

	-- 5c. SSJ: lenguas de fuego dorado (como el aura de Goku): cuñas delgadas que rodean el cuerpo, suben y titilan,
	-- mas rayas de energia que ascienden por todo el volumen del cuerpo
	local tongues = {}
	if p.tongues then
		local N = p.tongueWedges and 16 or 0
		for i = 1, N do
			local tg = {}
			tg.ang = (i / N) * math.pi * 2 + (math.random() - 0.5) * 0.3
			tg.r = 1.5 + math.random() * 1.0
			tg.h = 4.5 + math.random() * 5.5
			tg.seed = math.random() * 20
			local w = Instance.new("WedgePart")
			w.Name = "FormTongue"
			w.Material = Enum.Material.Neon
			w.Color = (i % 4 == 0) and Color3.fromRGB(255, 244, 170) or Color3.fromRGB(255, 196, 40)
			w.Transparency = 0.45
			w.CanCollide, w.CanQuery, w.CanTouch, w.Massless, w.CastShadow = false, false, false, true, false
			w.Size = Vector3.new(0.3, tg.h, 1.4)
			local wd = Instance.new("Weld")
			wd.Part0, wd.Part1 = root, w
			wd.C0 = CFrame.new(math.cos(tg.ang) * tg.r, -2.6 + tg.h * 0.5, math.sin(tg.ang) * tg.r)
			wd.Parent = w
			w.Parent = folder
			tg.w, tg.wd = w, wd
			table.insert(tongues, tg)
		end

		local ep = Instance.new("Part")
		ep.Name = "FormAuraEmitterBox"
		ep.Size = Vector3.new(3.4, 5.4, 3.4)
		ep.Transparency = 1
		ep.CanCollide, ep.CanQuery, ep.CanTouch, ep.Massless, ep.CastShadow = false, false, false, true, false
		ep.CFrame = root.CFrame * CFrame.new(0, -0.2, 0)
		local epw = Instance.new("WeldConstraint")
		epw.Part0, epw.Part1 = root, ep
		epw.Parent = ep
		ep.Parent = folder

		local streaks = Utils.addParticles(ep, {
			Texture = "rbxasset://textures/particles/sparkles_main.dds",
			Color = Utils.CSQ(0, Color3.fromRGB(255, 250, 200), 0.5, Color3.fromRGB(255, 205, 50), 1, Color3.fromRGB(255, 170, 20)),
			Size = Utils.NSQ(0, 0.5, 0.3, 1.1, 1, 0),
			Transparency = Utils.NSQ(0, 0.1, 0.7, 0.3, 1, 1),
			Lifetime = NumberRange.new(0.45, 0.8),
			Speed = NumberRange.new(9, 17),
			EmissionDirection = Enum.NormalId.Top,
			SpreadAngle = Vector2.new(4, 4),
			Orientation = Enum.ParticleOrientation.VelocityParallel,
			Squash = Utils.NSQ(0, -2.6, 1, -2.6),
			Rate = 24 * (CFG.PART_MULT or 1),
		})
		streaks.Name = "FormAuraStreaks"
		streaks.LockedToPart = true
		streaks.Shape = Enum.ParticleEmitterShape.Box
		streaks.ShapeStyle = Enum.ParticleEmitterShapeStyle.Volume
		streaks.LightEmission = 0.6
		table.insert(bodyEmitters, streaks)

		-- humo dorado suave que sube lento alrededor del cuerpo (le da volumen al aura)
		local wisps = Utils.addParticles(ep, {
			Texture = "rbxasset://textures/particles/smoke_main.dds",
			Color = Utils.CSQ(0, Color3.fromRGB(255, 215, 110), 1, Color3.fromRGB(255, 170, 40)),
			Size = Utils.NSQ(0, 2.0, 0.5, 3.6, 1, 4.5),
			Transparency = Utils.NSQ(0, 0.9, 0.4, 0.75, 1, 1),
			Lifetime = NumberRange.new(1.3, 2.0),
			Speed = NumberRange.new(3, 6),
			Rate = 14 * (CFG.PART_MULT or 1),
			SpreadAngle = Vector2.new(10, 10),
			EmissionDirection = Enum.NormalId.Top,
		})
		wisps.Name = "FormAuraWisps"
		wisps.LockedToPart = true
		wisps.Shape = Enum.ParticleEmitterShape.Box
		wisps.ShapeStyle = Enum.ParticleEmitterShapeStyle.Volume
		wisps.LightEmission = 0.45
		wisps.Acceleration = Vector3.new(0, 5, 0)
		wisps.Rotation = NumberRange.new(0, 360)
		wisps.RotSpeed = NumberRange.new(-30, 30)
		table.insert(bodyEmitters, wisps)

		-- AURA EN FORMA DE HUEVO (como el aura de Goku): lenguas de fuego que nacen de la superficie de un ovalo
		-- alrededor del cuerpo y suben; juntas dibujan una llama amarilla alta con puntas
		local egg = Instance.new("Part")
		egg.Name = "FormAuraEgg"
		egg.Size = Vector3.new(4.4, 6.4, 4.4)
		egg.Transparency = 1
		egg.CanCollide, egg.CanQuery, egg.CanTouch, egg.Massless, egg.CastShadow = false, false, false, true, false
		egg.CFrame = root.CFrame * CFrame.new(0, 0.2, 0)
		local eggW = Instance.new("WeldConstraint")
		eggW.Part0, eggW.Part1 = root, egg
		eggW.Parent = egg
		egg.Parent = folder

		local licks = Utils.addParticles(egg, {
			Texture = "rbxasset://textures/particles/fire_main.dds",
			Color = Utils.CSQ(0, Color3.fromRGB(255, 238, 120), 0.5, Color3.fromRGB(255, 214, 20), 1, Color3.fromRGB(255, 170, 10)),
			Size = Utils.NSQ(0, 1.7, 0.35, 2.6, 1, 0),
			Transparency = Utils.NSQ(0, 0.45, 0.6, 0.45, 1, 1),
			Lifetime = NumberRange.new(0.45, 0.8),
			Speed = NumberRange.new(0.5, 2.5),
			Rate = 110 * (CFG.PART_MULT or 1),
			SpreadAngle = Vector2.new(0, 0),
		})
		licks.Name = "FormAuraLicks"
		licks.Shape = Enum.ParticleEmitterShape.Sphere
		licks.ShapeStyle = Enum.ParticleEmitterShapeStyle.Surface
		licks.ShapeInOut = Enum.ParticleEmitterShapeInOut.Outward
		licks.Orientation = Enum.ParticleOrientation.VelocityParallel
		licks.Acceleration = Vector3.new(0, 24, 0)
		licks.LightEmission = 0.5
		licks.Rotation = NumberRange.new(0, 0)
		table.insert(bodyEmitters, licks)

		-- brillo interior: llamas grandes y muy suaves que dan cuerpo al huevo
		local core = Utils.addParticles(egg, {
			Texture = "rbxasset://textures/particles/fire_main.dds",
			Color = Utils.CSQ(0, Color3.fromRGB(255, 245, 170), 1, Color3.fromRGB(255, 205, 40)),
			Size = Utils.NSQ(0, 4.5, 0.5, 6.5, 1, 3.5),
			Transparency = Utils.NSQ(0, 0.85, 0.5, 0.78, 1, 1),
			Lifetime = NumberRange.new(0.5, 0.8),
			Speed = NumberRange.new(2, 4),
			Rate = 12 * (CFG.PART_MULT or 1),
			SpreadAngle = Vector2.new(6, 6),
			EmissionDirection = Enum.NormalId.Top,
		})
		core.Name = "FormAuraCore"
		core.Shape = Enum.ParticleEmitterShape.Box
		core.ShapeStyle = Enum.ParticleEmitterShapeStyle.Volume
		core.LightEmission = 0.35
		table.insert(bodyEmitters, core)

		-- motas doradas que flotan
		local motes = Utils.addParticles(ep, {
			Texture = "rbxasset://textures/particles/sparkles_main.dds",
			Color = Utils.CSQ(0, Color3.fromRGB(255, 235, 150), 1, Color3.fromRGB(255, 190, 50)),
			Size = Utils.NSQ(0, 0.35, 0.5, 0.5, 1, 0),
			Transparency = Utils.NSQ(0, 0.2, 0.7, 0.3, 1, 1),
			Lifetime = NumberRange.new(1.2, 2.2),
			Speed = NumberRange.new(1.5, 4),
			Rate = 22 * (CFG.PART_MULT or 1),
			SpreadAngle = Vector2.new(180, 180),
			EmissionDirection = Enum.NormalId.Top,
		})
		motes.Name = "FormAuraMotes"
		motes.LockedToPart = true
		motes.Shape = Enum.ParticleEmitterShape.Box
		motes.ShapeStyle = Enum.ParticleEmitterShapeStyle.Volume
		motes.LightEmission = 0.8
		motes.Acceleration = Vector3.new(0, 3, 0)
		table.insert(bodyEmitters, motes)
	end

	-- 5d. SSJ: dos "alas" de llamas plumosas a los lados del cuerpo (sprites 2D en espacio 3D, como el video)
	local beamSet, spikes, lastDim = {}, {}, 1
	local flameEms = {}
	local tufts = {}
	local lastDimAll = 1
	local eyeGui -- (ojos turquesa SSJ: dos discos pegados delante de los ojos de la cara)
	if p.soft then
		local head = char:FindFirstChild("Head")
		if false and head then
			eyeGui = Instance.new("Folder")
			eyeGui.Name = "SSJEyes"
			for _, sx in ipairs({-0.25, 0.25}) do
				local function disc(size, thick, color, zoff, neon)
					local d = Instance.new("Part")
					d.Shape = Enum.PartType.Cylinder
					d.Size = Vector3.new(thick, size, size) -- el eje del cilindro es X
					d.Color = color
					d.Material = neon and Enum.Material.Neon or Enum.Material.SmoothPlastic
					d.CanCollide, d.CanQuery, d.CanTouch, d.Massless, d.CastShadow = false, false, false, true, false
					d.CFrame = head.CFrame * CFrame.new(sx, 0.145, zoff) * CFrame.Angles(0, math.rad(90), 0)
					local w = Instance.new("WeldConstraint")
					w.Part0, w.Part1 = head, d
					w.Parent = d
					d.Parent = eyeGui
					return d
				end
				local iris = disc(0.14, 0.02, Color3.fromRGB(255, 255, 255), -0.635, true)
				local pupil = disc(0.06, 0.02, Color3.fromRGB(10, 70, 70), -0.642, false)
				-- estalla en blanco y se asienta en turquesa
				TW(iris, {Color = Color3.fromRGB(20, 150, 130)}, 0.8, ES.Quad, ED.Out)
			end
			eyeGui.Parent = head
		end
	end
	if p.soft then
		for _, em in ipairs(bodyEmitters) do
			if em.Name == "FormAuraStreaks" or em.Name == "FormAuraLicks" or em.Name == "FormAuraCore" or em.Name == "FormAuraWisps" then em.Rate = 0 end
		end
		local ATLAS = "rbxassetid://112019948501755" -- llamas de contorno con la base difuminada; la original es 100742153418449
		local gradC = ColorSequence.new({
			ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 150, 0)),
			ColorSequenceKeypoint.new(0.4, Color3.fromRGB(255, 205, 10)),
			ColorSequenceKeypoint.new(1, Color3.fromRGB(255, 240, 80)),
		})
		local function wing(name, lx, ly, lz, tilt, sx, sy, sz, o)
			local pt = Instance.new("Part")
			pt.Name = name
			pt.Size = Vector3.new(sx, sy, sz)
			pt.Transparency = 1
			pt.CanCollide, pt.CanQuery, pt.CanTouch, pt.Massless, pt.CastShadow = false, false, false, true, false
			pt.CFrame = root.CFrame * CFrame.new(lx, ly, lz) * CFrame.Angles(0, 0, tilt)
			local w = Instance.new("WeldConstraint")
			w.Part0, w.Part1 = root, pt
			w.Parent = pt
			pt.Parent = folder
			local e = Instance.new("ParticleEmitter")
			e.Name = name .. "Em"
			e.Texture = ATLAS
			e.FlipbookLayout = Enum.ParticleFlipbookLayout.Grid2x2
			e.FlipbookMode = Enum.ParticleFlipbookMode.Random
			e.Shape = Enum.ParticleEmitterShape.Box
			e.ShapeStyle = Enum.ParticleEmitterShapeStyle.Volume
			e.EmissionDirection = Enum.NormalId.Top
			e.Orientation = Enum.ParticleOrientation.VelocityParallel
			e.Rotation = NumberRange.new(-90) -- las llamas del atlas apuntan hacia arriba; sin esto salen tumbadas
			e.Lifetime = NumberRange.new(o.l0, o.l1)
			e.Speed = NumberRange.new(o.s0, o.s1)
			e.SpreadAngle = Vector2.new(o.spread, o.spread)
			e.Acceleration = Vector3.new(0, o.acc, 0)
			e.Drag = 0.6
			e.Size = NumberSequence.new({NumberSequenceKeypoint.new(0, o.z0 * form.size), NumberSequenceKeypoint.new(0.4, o.z1 * form.size), NumberSequenceKeypoint.new(1, o.z2 * form.size)})
			e.Transparency = NumberSequence.new({NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.15, o.t or 0.55), NumberSequenceKeypoint.new(0.6, (o.t or 0.55) + 0.15), NumberSequenceKeypoint.new(1, 1)})
			e.Color = o.col or gradC
			e.LightEmission = 0.05 -- mas alto quema el centro a amarillo plano y se come el pelo
			e.LightInfluence = 0.15
			local rate = o.rate * (CFG.PART_MULT or 1) -- respeta la calidad grafica
			e.Rate = rate
			e.LockedToPart = true
			e.ZOffset = o.zoff or -2.5 -- detras del cuerpo: el aura lo rodea sin tapar la cara ni la ropa
			e.Parent = pt
			e:SetAttribute("FlameWing", true)
			table.insert(flameEms, {e = e, rate = rate, acc = o.acc, burst = o.burst})
			table.insert(bodyEmitters, e)
		end
		-- CAPAS (de atras hacia delante). Lado derecho: tilt < 0 abre hacia fuera, tilt > 0 cierra hacia el centro.
		local function grad(c0, c1, c2)
			return ColorSequence.new({ColorSequenceKeypoint.new(0, c0), ColorSequenceKeypoint.new(0.45, c1), ColorSequenceKeypoint.new(1, c2)})
		end
		local RIM  = grad(Color3.fromRGB(255, 95, 0), Color3.fromRGB(255, 135, 0), Color3.fromRGB(255, 170, 30))
		local GOLDC = grad(Color3.fromRGB(255, 165, 0), Color3.fromRGB(255, 200, 20), Color3.fromRGB(255, 225, 90))
		local PALE = grad(Color3.fromRGB(255, 225, 120), Color3.fromRGB(255, 240, 170), Color3.fromRGB(255, 250, 220))
		-- 1) borde naranja: el mas grande y el mas al fondo; dibuja la silueta
		local rim = {l0 = 0.7, l1 = 1.1, s0 = 6, s1 = 9, spread = 6, acc = 4, z0 = 4.2, z1 = 7.8, z2 = 1.4, rate = 6, zoff = -4, col = RIM, t = 0.45}
		wing("FlameRimR", 1.7, -0.1, 0.3, 0.12, 1.2, 2.2, 1.6, rim)
		wing("FlameRimL", -1.7, -0.1, 0.3, -0.12, 1.2, 2.2, 1.6, rim)
		-- 2) cuerpo dorado
		local body = {l0 = 0.55, l1 = 0.95, s0 = 6, s1 = 9.5, spread = 7, acc = 4, z0 = 3.4, z1 = 6.0, z2 = 1.0, rate = 5, zoff = -3, col = GOLDC, t = 0.6}
		wing("FlameWingR", 1.15, -0.4, 0.2, 0.08, 1.4, 2.8, 1.6, body)
		wing("FlameWingL", -1.15, -0.4, 0.2, -0.08, 1.4, 2.8, 1.6, body)
		-- 3) punta alta: las llamas se juntan sobre la cabeza
		wing("FlameTip", 0, 1.6, 0.4, 0, 1.6, 1.4, 1.2, {l0 = 0.6, l1 = 1.0, s0 = 9, s1 = 13, spread = 5, acc = 5, z0 = 4.0, z1 = 6.4, z2 = 0.8, rate = 5, zoff = -3.5, col = GOLDC, t = 0.5, burst = 2})
		-- 4) nucleo palido, justo detras del cuerpo
		wing("FlameCore", 0, -0.8, 0.5, 0, 1.8, 2.6, 1.0, {l0 = 0.4, l1 = 0.7, s0 = 6, s1 = 9, spread = 5, acc = 4, z0 = 2.6, z1 = 3.8, z2 = 0.6, rate = 3, zoff = -2, col = PALE, t = 0.75})
		-- 5) lenguas finas en los pies, por delante: el cuerpo queda DENTRO del aura
		local foot = {l0 = 0.3, l1 = 0.5, s0 = 4, s1 = 7, spread = 14, acc = 3, z0 = 1.4, z1 = 2.1, z2 = 0.3, rate = 6, zoff = 1, col = GOLDC, t = 0.6}
		wing("FlameFootR", 1.3, -2.6, -0.3, -0.15, 1.2, 0.4, 2.0, foot)
		wing("FlameFootL", -1.3, -2.6, -0.3, 0.15, 1.2, 0.4, 2.0, foot)

		-- 6) volumen: resplandor, polvo que levanta el ki, brasas y calor
		do
			local q = CFG.PART_MULT or 1
			local pale = p.main:Lerp(CFG.WHITE, 0.55)
			local function layer(name, cf, size, props)
				local pt = Instance.new("Part")
				pt.Name, pt.Size, pt.Transparency = name, size, 1
				pt.CanCollide, pt.CanQuery, pt.CanTouch, pt.Massless, pt.CastShadow = false, false, false, true, false
				pt.CFrame = root.CFrame * cf
				local w = Instance.new("WeldConstraint")
				w.Part0, w.Part1 = root, pt
				w.Parent = pt
				pt.Parent = folder
				local e = Utils.addParticles(pt, props)
				e.Name = name .. "Em"
				table.insert(bodyEmitters, e)
				return e
			end
			layer("AuraResplandor", CFrame.new(0, 0.4, 0.6), Vector3.new(0.4, 0.4, 0.4), {
				Texture = CFG.PARTICLE_FLARE_TEXTURE or "rbxasset://textures/particles/sparkles_main.dds", Color = ColorSequence.new(p.main),
				Size = Utils.NSQ(0, 11 * form.size, 0.5, 13 * form.size, 1, 11 * form.size), Transparency = Utils.NSQ(0, 1, 0.5, 0.93, 1, 1),
				Lifetime = NumberRange.new(0.9, 1.3), Speed = NumberRange.new(0), Rate = 3, LockedToPart = true,
				LightEmission = 1, LightInfluence = 0, ZOffset = -5, Rotation = NumberRange.new(0, 360),
			})
			layer("AuraPolvo", CFrame.new(0, -2.8, 0), Vector3.new(4, 0.2, 4), {
				Texture = "rbxasset://textures/particles/smoke_main.dds", Color = ColorSequence.new(Color3.fromRGB(150, 146, 140)),
				Size = Utils.NSQ(0, 0.8, 1, 4.5), Transparency = Utils.NSQ(0, 1, 0.2, 0.8, 0.6, 0.9, 1, 1),
				Lifetime = NumberRange.new(0.9, 1.5), Speed = NumberRange.new(7, 12), Drag = 2.5, Rate = 9 * q,
				Shape = Enum.ParticleEmitterShape.Cylinder, ShapeStyle = Enum.ParticleEmitterShapeStyle.Surface, ShapeInOut = Enum.ParticleEmitterShapeInOut.Outward,
				Rotation = NumberRange.new(0, 360), RotSpeed = NumberRange.new(-40, 40), LightEmission = 0, LightInfluence = 1,
			})
			layer("AuraBrasas", CFrame.new(0, -1.6, 0), Vector3.new(6, 2, 6), {
				Texture = CFG.PARTICLE_SPARK_TEXTURE or "rbxasset://textures/particles/sparkles_main.dds", Color = ColorSequence.new(pale, p.main),
				Size = Utils.NSQ(0, 0, 0.15, 0.24, 1, 0), Transparency = Utils.NSQ(0, 0, 0.7, 0.2, 1, 1),
				Lifetime = NumberRange.new(1, 2), Speed = NumberRange.new(5, 12), Drag = 0.8, Rate = 16 * q,
				EmissionDirection = Enum.NormalId.Top, SpreadAngle = Vector2.new(16, 16), Orientation = Enum.ParticleOrientation.VelocityParallel,
				Squash = Utils.NSQ(0, -1.5, 1, -1.5), Acceleration = Vector3.new(0, 5, 0), LightEmission = 1, LightInfluence = 0,
			})
		end

		-- rayos finos pegados al cuerpo (textura de rayo de ForgeGUI)
		if CFG.BOLT_TEXTURE and CFG.BOLT_TEXTURE ~= "" then
			local arcs = Instance.new("ParticleEmitter")
			arcs.Name = "FormAuraArcs"
			arcs.Texture = CFG.BOLT_TEXTURE
			arcs.Color = ColorSequence.new(form.arc)
			arcs.LightEmission = 1
			arcs.LightInfluence = 0
			arcs.Size = NumberSequence.new({NumberSequenceKeypoint.new(0, 1.6), NumberSequenceKeypoint.new(1, 2.6)})
			arcs.Transparency = NumberSequence.new({NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(0.4, 0.5), NumberSequenceKeypoint.new(0.6, 0.05), NumberSequenceKeypoint.new(1, 1)})
			arcs.Lifetime = NumberRange.new(0.1, 0.2)
			arcs.Speed = NumberRange.new(0)
			arcs.Rotation = NumberRange.new(0, 360)
			arcs.Rate = form.arcRate * (CFG.PART_MULT or 1)
			arcs.LockedToPart = true
			arcs.Shape = Enum.ParticleEmitterShape.Box
			arcs.ShapeStyle = Enum.ParticleEmitterShapeStyle.Surface
			arcs.ZOffset = 1
			arcs.Parent = folder:FindFirstChild("FormAuraEmitterBox") or root
			table.insert(bodyEmitters, arcs)
		end
	end

	if not p.soft then TW(ringA, {Transparency = 0.9}, 1.1, ES.Quad, ED.Out) end
	if not p.soft then TW(ringB, {Transparency = 0.94}, 1.1, ES.Quad, ED.Out) end

	-- 6. Luces dinámicas
	local lightLow = Instance.new("PointLight")
	lightLow.Name = "FormAuraLightLow"
	lightLow.Color = p.main
	lightLow.Range = 32
	lightLow.Brightness = p.lightLo
	lightLow.Parent = root

	local lightHigh = Instance.new("PointLight")
	lightHigh.Name = "FormAuraLightHigh"
	lightHigh.Color = p.hot
	lightHigh.Range = 20
	lightHigh.Brightness = p.lightLo * 0.6
	lightHigh.Parent = torso

	-- 6b. Zumbido del aura en bucle (solo SSJ, audio del usuario); se funde al entrar y al salir
	local auraSnd
	if kind ~= "kaioken" then
		auraSnd = Instance.new("Sound")
		auraSnd.Name = "FormAuraLoop"
		auraSnd.SoundId = AURA_LOOP_SSJ
		auraSnd.Looped = true
		auraSnd.Volume = 0
		auraSnd.RollOffMaxDistance = 120
		auraSnd.Parent = root
		auraSnd:Play()
		TW(auraSnd, {Volume = 0.55}, 1.2, ES.Quad, ED.Out)
	end

	-- 7. Contorno corporal (Highlight)
	local hl = Instance.new("Highlight")
	hl.Name = "FormAuraHL"
	hl.FillColor = p.main
	hl.OutlineColor = p.soft and Color3.fromRGB(255, 222, 110) or p.hot
	if p.soft then hl.FillColor = Color3.fromRGB(255, 180, 40) end
	hl.FillTransparency = p.highlightFill
	hl.OutlineTransparency = p.soft and 0.75 or 0.7
	hl.DepthMode = Enum.HighlightDepthMode.Occluded
	hl.Parent = char

	-- 8. Animación en Heartbeat (respiración y pulso)
	local hum = char:FindFirstChildOfClass("Humanoid")
	local chargeK, lastChargeK = 1, 1
	local flameLean, nextPulse, pulseK = Vector3.zero, 0.6, 0
	local t0 = tick()
	local conn
	conn = RunService.Heartbeat:Connect(function(dt)
		if not alive then return end
		local f60 = math.min(dt, 0.1) * 60 -- suavizados iguales a 30, 60 o 144 FPS
		if not char.Parent or not root.Parent then
			alive = false
			if conn then conn:Disconnect() end
			folder:Destroy()
			return
		end
		local t = tick() - t0
		local k = 0.5 + 0.5 * math.sin(t * p.beatHz * math.pi * 2)
		if kind == "kaioken" then k = k * k end

		-- Primer plano de la cara en la cinematica: se atenua la luz y el relleno para que la cara no se queme a blanco
		local dim = char:GetAttribute("AuraDim") and 0.12 or 1
		hl.FillTransparency = 1 - (1 - p.highlightFill) * dim
		if p.soft then hl.OutlineTransparency = 1 - (0.2 + 0.12 * k) * dim end

		-- Al correr o volar, las llamas se inclinan hacia atras; cada poco sale un pulso de energia hacia arriba
		if p.soft then
			local v = root.AssemblyLinearVelocity
			local want = Vector3.new(v.X, 0, v.Z) * -1.5
			if want.Magnitude > 32 then want = want.Unit * 32 end
			flameLean = flameLean:Lerp(want, 1 - 0.88 ^ f60)
			local pulse = dim >= 1 and t >= nextPulse
			if pulse then nextPulse = t + 1.3 + math.random() * 0.9; pulseK = 1 end
			pulseK = pulseK * 0.93 ^ f60
			for _, fe in ipairs(flameEms) do
				if fe.e.Parent then
					fe.e.Acceleration = Vector3.new(flameLean.X, fe.acc or 3, flameLean.Z)
					if pulse and fe.burst then fe.e:Emit(fe.burst) end
				end
			end
		end

		-- Latido de luces
		lightLow.Brightness = (p.lightLo + (p.lightHi - p.lightLo) * k + (p.soft and 0.25 or 0.8) * pulseK) * dim * (1 + 2.6 * (game:GetService("Lighting"):GetAttribute("Noche") or 0)) -- de noche el aura ilumina alrededor
		lightHigh.Brightness = (p.lightLo * 0.6 + (p.lightHi * 0.35) * k) * dim

		-- Pilar vertical que respira
		if pillar.Parent then
			local rr = p.pillarR * (1 + 0.3 * k)
			pillar.Size = Vector3.new(p.pillarH, rr * 2, rr * 2)
			pillar.Transparency = p.soft and 1 or ((p.pillarT or 0.92) - (p.pillarAmp or 0.07) * k)
		end

		-- Fuego grande (objetos Fire): fuera durante el primer plano para no tapar la cara
		do
			local on = dim >= 1 and not p.soft
			if fire1.Parent then fire1.Enabled = on end
			if fire2.Parent then fire2.Enabled = on end
			for _, f in ipairs(extraFires) do if f.Parent then f.Enabled = on end end
		end
		-- Llamas 2D: crecen/encogen, se mecen, parpadean de textura; fuera en el primer plano de la cara
		if #tufts > 0 then
			local show = dim >= 1
			for _, f in ipairs(tufts) do
				if f.b.Parent then
					f.b.Enabled = show
					if show then
						local n1 = math.noise(t * 2.2, f.seed, 0)
						local n2 = math.noise(t * 3.4, f.seed, 7)
						local n3 = math.noise(t * 5.0, f.seed, 3)
						local H = f.h * (0.80 + 0.38 * (0.5 + n1) + 0.10 * k)
						f.a1.Position = Vector3.new(f.x + f.lean * H * 0.12 + n2 * 0.9, -3.0 + H, f.z)
						local W = f.w * (0.88 + 0.28 * (0.5 + n3))
						f.b.Width0, f.b.Width1 = W, W * (0.85 + 0.2 * (0.5 + n2))
						if t >= f.next then
							f.next = t + 0.07 + math.abs(n3) * 0.12
							f.tex = f.tex % 3 + 1
							f.b.Texture = f.TEX[f.tex]
						end
					end
				end
			end
		end

		-- TODAS las particulas del aura (chispas, motas, estelas, llamas) se apagan en el primer plano: si no, banan la cara
		if dim ~= (lastDimAll or 1) then
			lastDimAll = dim
			for _, em in ipairs(folder:GetDescendants()) do
				if em:IsA("ParticleEmitter") then
					em.Enabled = (dim >= 1)
					if dim < 1 then em:Clear() end
				end
			end
		end
		-- carga de ki: el aura crece (mas grande y mas densa) y al soltar vuelve suave a su tamano normal
		do
			local target = char:GetAttribute("KiCharging") and 1.8 or 1
			chargeK += (target - chargeK) * (1 - 0.93 ^ f60)
			if math.abs(chargeK - lastChargeK) > 0.008 then
				lastChargeK = chargeK
				for _, fe in ipairs(flameEms) do
					if fe.e.Parent then
						fe.base = fe.base or fe.e.Size
						local kps = {}
						for i, kp in ipairs(fe.base.Keypoints) do
							kps[i] = NumberSequenceKeypoint.new(kp.Time, kp.Value * chargeK, kp.Envelope)
						end
						fe.e.Size = NumberSequence.new(kps)
						fe.e.Rate = fe.rate * (dim < 1 and 0 or 1) * (1 + (chargeK - 1) * 0.9)
					end
				end
				if hl.Parent then hl.OutlineTransparency = (p.soft and (1 - (0.2 + 0.12 * k) * dim) or hl.OutlineTransparency) end
			end
		end
		-- Llamas de particulas: se atenuan en el primer plano de la cara
		if #flameEms > 0 and math.abs(dim - lastDim) > 0.02 then
			lastDim = dim
			for _, f in ipairs(flameEms) do
				if f.e.Parent then f.e.Rate = f.rate * (dim < 1 and 0 or 1) * (1 + (chargeK - 1) * 0.9) end
			end
		end

		-- Puntas de fuego (Beams): crecen, se encogen y se mecen; en el primer plano de la cara se desvanecen
		if #spikes > 0 then
			for _, s in ipairs(spikes) do
				local n1 = math.noise(t * 2.6, s.seed, 0)
				local n2 = math.noise(t * 4.1, s.seed, 9)
				local n3 = math.noise(t * 3.3, s.seed, 4)
				local L = s.len * (0.75 + 0.7 * (0.5 + n1) + 0.15 * k)
				s.a1.Position = Vector3.new(s.base.X * (1 - s.lean) + n2 * 0.9, math.min(s.base.Y + L, s.maxY), s.base.Z * (1 - s.lean) + n3 * 0.9)
			end
			if math.abs(dim - lastDim) > 0.02 then
				lastDim = dim
				for _, e in ipairs(beamSet) do
					e.b.Transparency = NumberSequence.new(1 - (1 - e.t0) * dim, 1 - (1 - e.t1) * dim)
				end
			end
		end

		-- Lenguas de fuego: crecen y se encogen al azar, titilan en transparencia
		for _, tg in ipairs(tongues) do
			if tg.w.Parent then
				local n1 = math.noise(t * 2.4, tg.seed, 0)
				local n2 = math.noise(t * 6.0, tg.seed, 3)
				local h = math.max(tg.h * (0.85 + 0.9 * n1 + 0.25 * k), 0.8)
				tg.w.Size = Vector3.new(0.3, h, 1.0 + 1.1 * (0.5 + n2))
				tg.wd.C0 = CFrame.new(math.cos(tg.ang) * tg.r, -2.6 + h * 0.5, math.sin(tg.ang) * tg.r) * CFrame.Angles(0, -tg.ang, 0)
				tg.w.Transparency = math.clamp(0.42 + 0.35 * (0.5 - n2) + ((dim < 1) and 0.55 or 0), 0.2, 1)
			end
		end

		-- Siluetas de aura: respiran lento y titilan rapido como llama
		for _, s in ipairs(shells) do
			if s.part.Parent and s.lb.Parent then
				local f = s.mult * (1 + 0.10 * k + 0.05 * math.sin(t * 23 + s.seed))
				s.part.Size = s.lb.Size * f
				s.part.Transparency = math.clamp(s.t0 + 0.07 * (1 - k) + 0.04 * math.sin(t * 31 + s.seed), 0, 1)
			end
		end

		-- Anillos de suelo
		local grounded = hum and hum.FloorMaterial ~= Enum.Material.Air
		local fadeIn = math.clamp(t / 1.1, 0, 1)
		if ringA.Parent then
			local ro = (p.ringOuter + 2.5 * k) * fadeIn
			ringA.Size = Vector3.new(0.14, ro * 2, ro * 2)
			ringA.Transparency = (grounded and not p.soft) and (0.82 - 0.14 * k) or 1
		end
		if ringB.Parent then
			local ri = (p.ringOuter * 0.6 + 1.8 * k) * fadeIn
			ringB.Size = Vector3.new(0.18, ri * 2, ri * 2)
			ringB.Transparency = (grounded and not p.soft) and (0.9 - 0.12 * k) or 1
		end
	end)

	-- 9. Rayos y ondas expansivas en el suelo
	if not p.soft then task.spawn(function() -- en SSJ los sustituyen los rayos finos
		local lastPulse = tick()
		task.wait(0.8)
		while alive and char.Parent and root.Parent do
			task.wait(p.boltLo + math.random() * (p.boltHi - p.boltLo))
			if not (alive and root.Parent) then break end
			local bf = Instance.new("Folder")
			bf.Name = "FormBolt"
			bf.Parent = workspace
			Debris:AddItem(bf, 1.5)
			if p.tongues then
				Extras.lightningBolts(bf, root.Position, math.random(1, 2), 9, Color3.fromRGB(255, 225, 90), Color3.fromRGB(255, 255, 230))
			else
				Extras.lightningBolts(bf, root.Position, math.random(1, 3), 10)
			end
			if p.groundPulse and tick() - lastPulse > 3.5 then
				local hm = char:FindFirstChildOfClass("Humanoid")
				if hm and hm.FloorMaterial ~= Enum.Material.Air then
					lastPulse = tick()
					VFX.spawnExpandingRing(bf, root.Position - Vector3.new(0, 2.8, 0), Vector3.new(0, 1, 0), 0, 16, 0.6, p.main)
				end
			end
		end
	end) end

	-- 10. Apagado suave
	local function stop()
		if not alive then return end
		alive = false
		if conn then conn:Disconnect(); conn = nil end

		task.spawn(function()
			for i = 1, 10 do
				if fire1.Parent then fire1.Size = p.fireSize * (1 - i / 10) end
				if fire2.Parent then fire2.Size = p.fireSize2 * (1 - i / 10) end
				for _, e in ipairs(beamSet) do
					if e.b.Parent then e.b.Transparency = NumberSequence.new(1 - (1 - e.t0) * (1 - i / 10), 1 - (1 - e.t1) * (1 - i / 10)) end
				end
				task.wait(0.04)
			end
			if fire1.Parent then fire1:Destroy() end
			if fire2.Parent then fire2:Destroy() end
			for _, f in ipairs(extraFires) do if f.Parent then f:Destroy() end end
			if sparks.Parent then sparks:Destroy() end
			if flareEmitter.Parent then flareEmitter.Enabled = false; Debris:AddItem(flareEmitter, 0.8) end
		end)

		if auraSnd and auraSnd.Parent then
			TW(auraSnd, {Volume = 0}, 0.6, ES.Quad, ED.In)
			Debris:AddItem(auraSnd, 0.8)
		end
		TW(lightLow, {Brightness = 0}, 0.5, ES.Quad, ED.In)
		TW(lightHigh, {Brightness = 0}, 0.5, ES.Quad, ED.In)
		Debris:AddItem(lightLow, 0.7)
		Debris:AddItem(lightHigh, 0.7)

		for _, s in ipairs(shells) do
			if s.part.Parent then TW(s.part, {Transparency = 1}, 0.5, ES.Quad, ED.In) end
		end
		for _, tg in ipairs(tongues) do
			if tg.w.Parent then TW(tg.w, {Transparency = 1}, 0.5, ES.Quad, ED.In) end
		end
		for _, em in ipairs(bodyEmitters) do
			if em.Parent then em.Enabled = false; Debris:AddItem(em, 1.4) end -- la llama mas larga vive 1.1 s
		end
		if pillar.Parent then TW(pillar, {Transparency = 1}, 0.5, ES.Quad, ED.In) end
		if ringA.Parent then TW(ringA, {Transparency = 1}, 0.5, ES.Quad, ED.In) end
		if ringB.Parent then TW(ringB, {Transparency = 1}, 0.5, ES.Quad, ED.In) end

		if hl.Parent then TW(hl, {FillTransparency = 1, OutlineTransparency = 1}, 0.5) end
		Debris:AddItem(hl, 0.8)
		Debris:AddItem(folder, 1.5)
		if eyeGui and eyeGui.Parent then Debris:AddItem(eyeGui, 0.4) end
	end

	return stop
end

return FormAura