--[[
====================================================
Kamehameha / Transform.lua  (ModuleScript)  — NUEVO
====================================================
Secuencia cinematográfica de transformación (SSJ y Kaioken). La llama Aura.lua
cuando el servidor activa el atributo "SSJ" o "Kaioken" en un personaje.

  Transform.Play(char, root, kind, onFlash)
      kind     = "ssj" | "kaioken"
      onFlash  = función que se llama en el instante del destello
                 (Aura la usa para cambiar el pelo a dorado justo ahí)

Fases (SSJ ≈ 2.4 s, Kaioken ≈ 1.1 s):
  1. REUNIR   cuerpo agachado, puños apretados y temblor; rocas que se elevan,
              chispas de ki que entran al cuerpo, polvo, rayos, luz que crece,
              la cámara vibra cada vez más.
  2. DESTELLO destello blanco, pilar de luz, ondas de choque, cúpula de energía,
              escombros, grietas, grito, golpe de cámara. El pelo cambia aquí.
  3. GRITO    pose erguida con el pecho abierto y la cabeza arriba, y luego
              vuelve suave a la normalidad.

El cuerpo se anima moviendo los Motor6D (igual que Pose.lua). Los efectos de
pantalla (cámara, flash, texto) solo los ve quien se transforma.

AJUSTES RÁPIDOS (arriba del todo):
  ROLL = 1   -> si los brazos se abren HACIA ADENTRO en vez de hacia afuera, ponlo en -1.
]]

local Players    = game:GetService("Players")
local RunService = game:GetService("RunService")
local Debris     = game:GetService("Debris")

local Utils  = require(script.Parent.Utils)
local VFX    = require(script.Parent.VFX)
local Extras = require(script.Parent.Extras)
local UI     = require(script.Parent.UI)
local Camera = require(script.Parent.Camera)
local CFG    = require(script.Parent.Config)
local Poses  = require(script.Parent.Poses)
local Color3, useForm = require(script.Parent.Palette).Scoped() -- la escena toma el color de la forma

local Golpes = require(script.Parent.Golpes)
local Boca   = require(script.Parent.Pose).boca
local CLIP = 36 -- la transformación en Golpes: como la primera vez frente a Freezer (Baku > Blender > plugin)
local SACUDIDAS = {3.67, 6.3, 6.87} -- segundos en que la rabia se le escapa y el cuerpo da un tirón

local player = Players.LocalPlayer
local A, rad = CFrame.Angles, math.rad
local ES, ED, TW = Utils.ES, Utils.ED, Utils.TW
local ROLL = 1

-- CINEMATICA: true = secuencia larga sincronizada con tus audios (estallido en el seg 9.9).
-- false = version corta original (~2.2 s).
local CINEMATIC = true
-- CAMARA DE CINEMATICA (cuerpo completo, primeros planos, vista trasera). Solo la ve quien se transforma.
-- false = la camara normal del juego.
local CINEMA_CAM = true

local Transform = {}
local active = setmetatable({}, {__mode = "k"}) -- [char] = rec

local function smooth(x) x = math.clamp(x, 0, 1); return x * x * (3 - 2 * x) end

-- ───────── Parámetros por tipo ─────────
local KINDS = {
	ssj = {
		color = function() return CFG.GOLD end,
		gather = CINEMATIC and 10.05 or 1.2, hold = CINEMATIC and 10.55 or 1.0,
		rocks = CINEMATIC and 16 or 14, bolts = 3, pillar = 1.0, rings = 3,
		storm = CINEMATIC,
		shout = "¡¡HAAAAAH!!",
		shake = 0.7, fov = 14,
		-- Audios del usuario: 1) primera parte (6.03 s) termina justo en el estallido
		-- 2) parte final (grito) y 3) rayos entran en el estallido
		gatherSound = CINEMATIC and "rbxassetid://120507208164299" or "rbxassetid://103129752081716",
		gatherSoundLen = CINEMATIC and 6.03 or nil,
		gatherVolume = CINEMATIC and 1.0 or nil,
		gatherPitchStart = CINEMATIC and 1.0 or 0.85,
		gatherPitchEnd = CINEMATIC and 1.0 or 1.35,
		burstSound = CINEMATIC and "rbxassetid://97988297845269" or "rbxassetid://9126102564",
		burstVolume = CINEMATIC and 1.5 or nil,
		burstIntroSound = CINEMATIC and "rbxassetid://114824385879266" or nil,
		burstIntroVolume = CINEMATIC and 0.45 or nil,
		-- El apoyo empieza 2 s antes; el grito principal empieza 1.2 s antes del destello.
		burstIntroLead = CINEMATIC and 2.0 or 0,
		burstLead = CINEMATIC and 1.2 or 0,
		boltSound = CINEMATIC and "rbxassetid://91795568054865" or nil,
		burstPitch = 1.0,
	},
	kaioken = {
		color = function() return CFG.CRIMSON or Color3.fromRGB(255, 35, 45) end,
		gather = 0.5, hold = 0.5,
		rocks = 6, bolts = 0, pillar = 0.55, rings = 2,
		shout = "¡¡KAIO-KEN!!",
		shake = 0.45, fov = 9,
		gatherSound = "rbxassetid://103129752081716",
		gatherPitchStart = 1.05,
		gatherPitchEnd = 1.45,
		burstSound = "rbxassetid://9126102564",
		burstPitch = 1.2,
	},
}

-- Precarga de los audios de la cinematica para que el grito no llegue tarde la primera vez
task.spawn(function()
	local items = {}
	for _, id in ipairs({KINDS.ssj.gatherSound, KINDS.ssj.burstSound, KINDS.ssj.burstIntroSound, KINDS.ssj.boltSound, "rbxassetid://96091205570526"}) do
		if id then
			local s = Instance.new("Sound")
			s.SoundId = id
			table.insert(items, s)
		end
	end
	pcall(function() game:GetService("ContentProvider"):PreloadAsync(items) end)
	for _, s in ipairs(items) do s:Destroy() end
end)

-- Duraciones de la secuencia (las usa Aura.lua para sincronizar aura y bloqueo)
function Transform.Timing(kind)
	local c = KINDS[kind] or KINDS.ssj
	return c.gather, c.hold
end

-- ───────── Articulaciones (R15) ─────────
local function getMotors(character)
	local hum = character:FindFirstChildOfClass("Humanoid")
	if not (hum and hum.RigType == Enum.HumanoidRigType.R15) then return nil end
	local function joint(partName, jointName)
		local p = character:FindFirstChild(partName)
		return p and p:FindFirstChild(jointName)
	end
	local lower = character:FindFirstChild("LowerTorso")
	local root  = character:FindFirstChild("HumanoidRootPart")
	return {
		rootJoint = (lower and lower:FindFirstChild("Root")) or (root and root:FindFirstChild("RootJoint")),
		waist     = joint("UpperTorso", "Waist"),
		neck      = joint("Head", "Neck"),
		rShoulder = joint("RightUpperArm", "RightShoulder"),
		lShoulder = joint("LeftUpperArm",  "LeftShoulder"),
		rElbow    = joint("RightLowerArm", "RightElbow"),
		lElbow    = joint("LeftLowerArm",  "LeftElbow"),
		rHip      = joint("RightUpperLeg", "RightHip"),
		lHip      = joint("LeftUpperLeg",  "LeftHip"),
		rKnee     = joint("RightLowerLeg", "RightKnee"),
		lKnee     = joint("LeftLowerLeg",  "LeftKnee"),
	}
end

-- Fase 1: agachado, puños apretados a los lados, temblando. p = 0..1
local function gatherPose(p, el)
	local trem = math.noise(el * 26, 0, 0) * 0.04 * p
	local trem2 = math.noise(el * 31, 7, 0) * 0.04 * p
	return {
		rootJoint = CFrame.new(trem, -0.5 * p, 0.04 * p) * A(rad(10 * p), 0, 0),
		lHip      = A(rad(34 * p), 0, rad(-9 * p)),
		rHip      = A(rad(34 * p), 0, rad(9 * p)),
		lKnee     = A(rad(-58 * p), 0, 0),
		rKnee     = A(rad(-58 * p), 0, 0),
		waist     = A(rad(16 * p), trem2, 0),
		neck      = A(rad(8 * p), 0, 0),
		rShoulder = A(rad(-22 * p) + trem, 0, rad(-14 * p * ROLL) + trem2),
		lShoulder = A(rad(-22 * p) + trem, 0, rad(14 * p * ROLL) - trem2),
		rElbow    = A(rad(75 * p), 0, 0),
		lElbow    = A(rad(75 * p), 0, 0),
	}
end

-- Fase 3: se yergue, pecho abierto, cabeza arriba, brazos abiertos en "V"
local function screamPose(k, el)
	local shake = math.noise(el * 34, 3, 0) * 0.03 * k
	return {
		rootJoint = CFrame.new(shake, -0.1 * k, 0) * A(rad(-4 * k), 0, 0),
		lHip      = A(rad(6 * k), 0, rad(-10 * k)),
		rHip      = A(rad(6 * k), 0, rad(10 * k)),
		lKnee     = A(rad(-18 * k), 0, 0),
		rKnee     = A(rad(-18 * k), 0, 0),
		waist     = A(rad(-20 * k), 0, 0),
		neck      = A(rad(-24 * k), 0, 0),
		rShoulder = A(rad(-8 * k), 0, rad(-38 * k * ROLL)),
		lShoulder = A(rad(-8 * k), 0, rad(38 * k * ROLL)),
		rElbow    = A(rad(38 * k), 0, 0),
		lElbow    = A(rad(38 * k), 0, 0),
	}
end

-- ───────── Cuerpo R6: animación hecha en Blender ─────────
local function animateBodyR6(char, rec, cfg)
	if not cfg.gatherSoundLen then
		Poses.play(char, "potential") -- transformaciones cortas (Kaioken): se encoge y estalla
		return
	end
	local m = Poses.jointsR6(char)
	if not m then return end
	local total = cfg.gather + cfg.hold
	local t0 = tick()
	local w = 0
	local unclaim = Poses.claim(char)
	local boca, cara = Boca(char), nil
	local conn
	conn = RunService.Stepped:Connect(function(_, dt)
		local el = tick() - t0
		local prueba = workspace:GetAttribute("SSJCinemaFreeze") -- solo para pruebas: congela la escena en ese segundo
		if typeof(prueba) == "number" then el = prueba end
		local stopping = (not char.Parent) or active[char] ~= rec or el > total
		w = stopping and math.max(w - dt * 4, 0) or math.min(w + dt * 6, 1)
		if stopping and w <= 0 then
			if conn then conn:Disconnect(); conn = nil end
			unclaim()
			boca()
			return
		end
		-- dientes apretados con la rabia, grito al estallar y la boca cerrada en la calma
		local quiere = not stopping and ((el > cfg.gather - 1.1 and el < cfg.gather + 2.7 and "grito") or (el > 2.4 and el <= cfg.gather - 1.1 and "dientes")) or nil
		if quiere ~= cara then
			if cara and not quiere then boca() boca = Boca(char) end
			if quiere then boca(quiere) end
			cara = quiere
		end
		local pose = Golpes.pose(CLIP, math.clamp(el, 0, Golpes.dur(CLIP)), m, false, char:GetAttribute("Flying") == true)
		-- temblor generado por codigo: crece con la furia, da un tirón en cada sacudida, fuerte en el grito y quieto al final
		local amp
		if el < cfg.gather then
			amp = 0.004 + 0.02 * smooth((el - 1.8) / (cfg.gather - 2.5))
			for _, s in ipairs(SACUDIDAS) do
				if el > s then amp += 0.035 * math.exp(-5 * (el - s)) end
			end
		else
			amp = 0.03 * (1 - smooth((el - cfg.gather) / 3))
		end
		local idx = 0
		for name, j in pairs(m) do
			if pose[name] then
				idx += 1
				local cf = pose[name]
				if amp > 0.0005 then
					local n1 = math.noise(el * 27, idx * 3.1, 0)
					local n2 = math.noise(el * 31, idx * 5.7, 9)
					local n3 = math.noise(el * 23, idx * 2.3, 4)
					if name == "rootJoint" or name == "rHip" or name == "lHip" then n1, n2, n3 = n1 * 0.3, n2 * 0.3, n3 * 0.3 end -- los pies no patinan
					cf = cf * CFrame.Angles(n1 * amp, n2 * amp * 0.6, n3 * amp)
				end
				j.Transform = j.Transform:Lerp(cf, w)
			end
		end
	end)
end

-- IMPORTANTE: el Animator reescribe Motor6D.Transform en cada frame ANTES de
-- Stepped. Antes se hacía j.Transform:Lerp(target, alpha) partiendo de la pose
-- de la animación por defecto, así que el cuerpo solo llegaba a ~20% de la
-- pose y temblaba. Ahora guardamos nuestra propia pose (cur) y la mezclamos
-- sobre la animación con un peso (w) que entra y sale suave.
local function animateBody(char, rec, cfg)
	local m = getMotors(char)
	if not m then return animateBodyR6(char, rec, cfg) end -- R6: animacion de Blender (cinematica)
	local total = cfg.gather + cfg.hold
	local t0 = tick()
	local cur = {}
	for name in pairs(m) do cur[name] = CFrame.new() end
	local w = 0
	local unclaim = Poses.claim(char)
	local conn
	conn = RunService.Stepped:Connect(function(_, dt)
		local el = tick() - t0
		local stopping = (not char.Parent) or active[char] ~= rec or el > total
		w = stopping and math.max(w - dt * 4, 0) or math.min(w + dt * 6, 1)
		if stopping and w <= 0 then
			if conn then conn:Disconnect(); conn = nil end
			unclaim()
			return
		end
		local target, follow
		if el < cfg.gather then
			target = gatherPose(smooth(el / cfg.gather), el)
			follow = 12
		elseif el < total then
			-- golpe hacia arriba con un poco de rebote
			local k = math.clamp((el - cfg.gather) / 0.16, 0, 1)
			k = 1 + 2.2 * (k - 1) ^ 3 + 1.2 * (k - 1) ^ 2
			target = screamPose(k, el - cfg.gather)
			follow = 30
		end
		local alpha = math.clamp(dt * (follow or 8), 0, 1)
		for name, j in pairs(m) do
			if typeof(j) == "Instance" then
				if target and target[name] then
					cur[name] = cur[name]:Lerp(target[name], alpha)
				end
				j.Transform = j.Transform:Lerp(cur[name], w)
			end
		end
	end)
end

-- ───────── Efectos ─────────
local function groundPos(root, char)
	local params = RaycastParams.new()
	params.FilterDescendantsInstances = {char}
	params.FilterType = Enum.RaycastFilterType.Exclude
	local hit = workspace:Raycast(root.Position, Vector3.new(0, -12, 0), params)
	return hit and hit.Position or (root.Position - Vector3.new(0, 2.8, 0))
end

local SPARK_TEX = "rbxasset://textures/particles/sparkles_main.dds"
local FIRE_TEX  = "rbxasset://textures/particles/fire_main.dds"

local function anchoredGhost(folder, size, cf)
	local p = Instance.new("Part")
	p.Size = size
	p.Transparency = 1
	p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = true, false, false, false, false
	p.CFrame = cf
	p.Parent = folder
	return p
end

-- Pilar de luz: ya NO es un cilindro neon sólido (el "tubo").
-- Es un chorro de rayas de energía que sube + una funda ForceField
-- translúcida que se abre y se cierra muy rápido.
local function lightPillar(folder, floor, radius, height, color, life)
	local mult = CFG.PART_MULT or 1
	Extras.lightPillar(folder, floor, radius / 6, color)

	-- chorro de rayas que sube desde el suelo
	local src = anchoredGhost(folder, Vector3.new(radius * 1.4, 0.2, radius * 1.4), CFrame.new(floor + Vector3.new(0, 0.3, 0)))
	local e = Utils.addParticles(src, {
		Texture = SPARK_TEX,
		Color = Utils.CSQ(0, CFG.WHITE, 0.5, color, 1, color),
		Size = Utils.NSQ(0, 0.5, 0.2, 1.3, 1, 0),
		Transparency = Utils.NSQ(0, 0, 0.7, 0.2, 1, 1),
		Lifetime = NumberRange.new(0.35, 0.6),
		Speed = NumberRange.new(height * 0.9, height * 1.5),
		EmissionDirection = Enum.NormalId.Top,
		SpreadAngle = Vector2.new(2, 2),
		Shape = Enum.ParticleEmitterShape.Disc,
		ShapeStyle = Enum.ParticleEmitterShapeStyle.Volume,
		Orientation = Enum.ParticleOrientation.VelocityParallel,
		Squash = Utils.NSQ(0, -2.5, 1, -2.5),
		Rate = 0,
	})
	e:Emit(math.floor(70 * mult))
	e.Rate = 140 * mult
	task.delay(life * 0.4, function() if e.Parent then e.Enabled = false end end)
	Debris:AddItem(src, life + 1)
end

-- Burbuja de energía que se expande (reemplaza la cúpula neon sólida)
local function shellBurst(folder, pos, radius, dur, color)
	local b = Instance.new("Part")
	b.Shape = Enum.PartType.Ball
	b.Material = Enum.Material.ForceField
	b.Color = color
	b.Anchored, b.CanCollide, b.CanQuery, b.CanTouch, b.CastShadow = true, false, false, false, false
	b.Size = Vector3.one * 2
	b.Transparency = 0
	b.CFrame = CFrame.new(pos)
	b.Parent = folder
	TW(b, {Size = Vector3.one * radius * 2}, dur, ES.Quart, ED.Out)
	TW(b, {Transparency = 1}, dur, ES.Quad, ED.In)
	Debris:AddItem(b, dur + 0.1)
end

-- Viento de ki que sube del suelo durante la carga
local function gatherWind(folder, floor, color, dur)
	local mult = CFG.PART_MULT or 1
	local src = anchoredGhost(folder, Vector3.new(7, 0.2, 7), CFrame.new(floor + Vector3.new(0, 0.2, 0)))
	local e = Utils.addParticles(src, {
		Texture = FIRE_TEX,
		Color = Utils.CSQ(0, CFG.WHITE, 0.4, color, 1, color),
		Size = Utils.NSQ(0, 0.3, 0.4, 1.2, 1, 0),
		Transparency = Utils.NSQ(0, 1, 0.2, 0.35, 1, 1),
		Lifetime = NumberRange.new(0.5, 0.8),
		Speed = NumberRange.new(10, 18),
		Acceleration = Vector3.new(0, 16, 0),
		EmissionDirection = Enum.NormalId.Top,
		SpreadAngle = Vector2.new(4, 4),
		Shape = Enum.ParticleEmitterShape.Disc,
		ShapeStyle = Enum.ParticleEmitterShapeStyle.Volume,
		Orientation = Enum.ParticleOrientation.VelocityParallel,
		Squash = Utils.NSQ(0, -1.5, 1, -2.5),
		Rate = 10 * mult,
	})
	TW(e, {Rate = 90 * mult}, dur, ES.Quad, ED.In)
	task.delay(dur, function() if e.Parent then e.Enabled = false end end)
	Debris:AddItem(src, dur + 1)
end

-- Chispas de ki que entran al cuerpo desde fuera
local function intake(folder, root, color, life)
	local p = Instance.new("Part")
	p.Name = "TransformIntake"
	p.Size = Vector3.one * 16
	p.Transparency = 1
	p.CanCollide, p.CanQuery, p.CanTouch, p.Massless, p.CastShadow = false, false, false, true, false
	p.CFrame = root.CFrame
	local w = Instance.new("WeldConstraint")
	w.Part0, w.Part1 = root, p
	w.Parent = p
	p.Parent = folder
	local mult = CFG.PART_MULT or 1
	Utils.addParticles(p, {
		Texture = CFG.PARTICLE_SPARK_TEXTURE or "",
		Color = Utils.CSQ(0, CFG.WHITE, 1, color),
		Size = Utils.NSQ(0, 0.6, 1, 0.1),
		Transparency = Utils.NSQ(0, 1, 0.2, 0, 1, 0),
		Lifetime = NumberRange.new(0.4, 0.7),
		Speed = NumberRange.new(14, 22),
		Rate = 90 * mult,
		Shape = Enum.ParticleEmitterShape.Sphere,
		ShapeStyle = Enum.ParticleEmitterShapeStyle.Volume,
		ShapeInOut = Enum.ParticleEmitterShapeInOut.Inward,
	})
	task.delay(life, function()
		if p.Parent then
			for _, e in ipairs(p:GetChildren()) do
				if e:IsA("ParticleEmitter") then e.Enabled = false end
			end
		end
	end)
end

-- Relámpago que cae del cielo, lejos y por detrás del guerrero visto desde la cámara
local function relampago(folder, root, color)
	if not (folder.Parent and root.Parent) then return end
	local cam = workspace.CurrentCamera
	local mira = cam and cam.CFrame.LookVector or Vector3.zAxis
	local ang = math.atan2(mira.Z, mira.X) + (math.random() - 0.5) * 1.1
	local lejos = 70 + math.random() * 60
	local pie = root.Position + Vector3.new(math.cos(ang) * lejos, -4, math.sin(ang) * lejos)
	local partes = {}
	local function tramo(a, b, g)
		local t = Utils.newPart(Vector3.new(g, g, (b - a).Magnitude + g), color:Lerp(CFG.WHITE, 0.7), 0, a, folder)
		t.Material, t.CFrame, t.CastShadow, t.CanQuery = Enum.Material.Neon, CFrame.lookAt(a:Lerp(b, 0.5), b), false, false
		partes[#partes + 1] = t
	end
	local alto, n = 95, 9
	local p = pie + Vector3.new((math.random() - 0.5) * 40, alto, (math.random() - 0.5) * 40)
	for i = 1, n do
		local q = p:Lerp(pie, 1 / (n - i + 1))
		if i < n then q += Vector3.new(math.random(-7, 7), math.random(-2, 2), math.random(-7, 7)) end
		tramo(p, q, 1.1 - i * 0.07)
		if i % 3 == 2 then
			local r = q + Vector3.new(math.random(-16, 16), -math.random(7, 14), math.random(-16, 16))
			tramo(q, r, 0.4)
		end
		p = q
	end
	for _, t in ipairs(partes) do TW(t, {Transparency = 1}, 0.4, ES.Quad, ED.In) Debris:AddItem(t, 0.45) end
end

local function rocks(folder, floor, n, gather, total, frontDir)
	local mult = CFG.PART_MULT or 1
	local ground = Utils.groundColor(floor) or Color3.fromRGB(105, 98, 90)
	-- con camara de cinematica, las rocas solo salen a los lados (no delante ni detras: taparian la toma)
	local avoid = frontDir and Vector3.new(frontDir.X, 0, frontDir.Z)
	if avoid and avoid.Magnitude > 0.01 then avoid = avoid.Unit else avoid = nil end
	for _ = 1, math.max(2, math.floor(n * mult)) do
		local ang
		repeat
			ang = math.random() * math.pi * 2
		until (not avoid) or math.abs(math.cos(ang) * avoid.X + math.sin(ang) * avoid.Z) < 0.35
		local r = (avoid and 6 or 3.5) + math.random() * 7
		local base = floor + Vector3.new(math.cos(ang) * r, 0.3, math.sin(ang) * r)
		local s = 0.5 + math.random() * 1.1
		local rock = Utils.rock()
		rock.Size = Vector3.new(s, s * 0.8, s * 1.1)
		rock.Color = ground:Lerp(Color3.fromRGB(70, 62, 58), 0.2 + math.random() * 0.3)
		rock.Transparency = 1
		rock.Parent = folder
		rock.CFrame = CFrame.new(base) * CFrame.Angles(math.random() * 3, math.random() * 3, math.random() * 3)
		task.delay(math.random() * gather * 0.7, function()
			if not rock.Parent then return end
			rock.Transparency = 0
			local up = 3 + math.random() * 6
			TW(rock, {CFrame = CFrame.new(base + Vector3.new(0, up, 0)) * CFrame.Angles(math.random() * 3, math.random() * 3, math.random() * 3)}, gather * 0.9, ES.Sine, ED.Out)
		end)
		task.delay(total, function()
			if rock.Parent then
				TW(rock, {CFrame = CFrame.new(base), Transparency = 1}, 0.7, ES.Quad, ED.In)
			end
		end)
	end
end

local function spawnImpactOverlay()
	local pg = player and player:FindFirstChildOfClass("PlayerGui")
	if not pg then return end
	local overlay = Instance.new("ScreenGui")
	overlay.Name = "SSJImpactOverlay"
	overlay.ScreenInsets = Enum.ScreenInsets.None
	overlay.ResetOnSpawn = false
	overlay.DisplayOrder = 120
	overlay.Parent = pg
	local vp = workspace.CurrentCamera.ViewportSize
	local finalSize = math.max(vp.X, vp.Y) * 1.7
	for i = 1, 3 do
		local ring = Instance.new("Frame")
		ring.Name = "ImpactRing"
		ring.AnchorPoint = Vector2.new(0.5, 0.5)
		ring.Position = UDim2.new(0.5, 0, 0.48, 0)
		ring.Size = UDim2.fromOffset(18 + i * 14, 18 + i * 14)
		ring.BackgroundTransparency = 1
		ring.BorderSizePixel = 0
		ring.ZIndex = 2
		local corner = Instance.new("UICorner")
		corner.CornerRadius = UDim.new(1, 0)
		corner.Parent = ring
		local stroke = Instance.new("UIStroke")
		stroke.Color = (i == 2) and Color3.fromRGB(255, 188, 66) or Color3.fromRGB(255, 250, 220)
		stroke.Thickness = 7 - i
		stroke.Transparency = 0.08
		stroke.Parent = ring
		ring.Parent = overlay
		task.delay((i - 1) * 0.1, function()
			if not ring.Parent then return end
			TW(ring, {Size = UDim2.fromOffset(finalSize, finalSize)}, 1.05, ES.Quart, ED.Out)
			TW(stroke, {Transparency = 1, Thickness = 0.5}, 1.05, ES.Quad, ED.Out)
		end)
	end
	for i = 1, 48 do
		local ang = (i / 48) * math.pi * 2 + math.random() * 0.1
		local r0 = 45 + math.random() * 115
		local r1 = r0 + 900 + math.random() * 400
		local line = Instance.new("Frame")
		line.Name = "ImpactSpeedLine"
		line.AnchorPoint = Vector2.new(0.5, 0.5)
		line.Size = UDim2.new(0, 150 + math.random() * 220, 0, 3 + math.random() * 3)
		line.Rotation = math.deg(ang)
		line.Position = UDim2.new(0.5, math.cos(ang) * r0, 0.48, math.sin(ang) * r0)
		line.BackgroundColor3 = (i % 3 == 0) and Color3.fromRGB(255, 191, 77) or Color3.fromRGB(255, 247, 214)
		line.BackgroundTransparency = 0.08
		line.BorderSizePixel = 0
		line.ZIndex = 3
		line.Parent = overlay
		TW(line, {Position = UDim2.new(0.5, math.cos(ang) * r1, 0.48, math.sin(ang) * r1), BackgroundTransparency = 1}, 0.8, ES.Quart, ED.Out)
	end
	Debris:AddItem(overlay, 1.4)
end

local function flash(folder, char, root, floor, kind, cfg, color, isMe)
	local pos = root.Position
	-- núcleo de luz
	local core = Utils.newBall(1.2, CFG.WHITE, 0.1, pos, folder)
	Utils.addLight(core, cfg.storm and 5 or 14, 50, color) -- en la cinematica, menos luz: antes se quemaba todo a blanco
	TW(core, {Size = Vector3.one * 9, Transparency = 1}, 0.28, ES.Quad, ED.Out)
	-- pilar de luz (rayas de energía + funda translúcida, sin tubo sólido)
	lightPillar(folder, floor, (cfg.storm and 3.4 or 5) * cfg.pillar, 90 * cfg.pillar, color, cfg.storm and 0.7 or 1.3)
	-- ondas de choque en el suelo
	for i = 1, cfg.rings do
		VFX.spawnExpandingRing(folder, floor + Vector3.new(0, 0.2, 0), Vector3.new(0, 1, 0), (i - 1) * 0.1, 14 + i * 12 * cfg.pillar, 0.65, (i == 2) and CFG.WHITE or color)
	end
	-- Una segunda onda dorada, mas amplia y breve, remata la liberacion del ki.
	if cfg.storm then
		VFX.spawnExpandingRing(folder, floor + Vector3.new(0, 0.24, 0), Vector3.new(0, 1, 0), 0.24, 74 * cfg.pillar, 0.85, color)
	end
	shellBurst(folder, pos, 16 * cfg.pillar, 0.55, color)
	Extras.dustRing(folder, floor, 26 * cfg.pillar)
	Extras.debris(folder, floor, math.floor(18 * cfg.pillar), 1.2)
	-- grietas del color de la forma
	local crackF = Instance.new("Folder")
	crackF.Parent = folder
	Extras.groundCracks(crackF, floor + Vector3.new(0, 0.1, 0), 22 * cfg.pillar, 14, color)
	if cfg.bolts > 0 then Extras.lightningBolts(folder, pos, cfg.bolts * 3, 14, color, CFG.WHITE, 0.15) end
	-- Dos pulsos cortos mantienen viva el aura mientras la camara revela la forma.
	if cfg.storm then
		for _, pulse in ipairs({{0.32, 2, 8}, {1.42, 3, 10}}) do
			local delayTime, boltCount, boltLength = pulse[1], pulse[2], pulse[3]
			task.delay(delayTime, function()
				if root.Parent and folder.Parent then
					Extras.lightningBolts(folder, root.Position + Vector3.new(0, 2.4, 0), boltCount, boltLength, color, CFG.WHITE, 0.18)
				end
			end)
		end
	end

	if isMe then
		if not (CINEMA_CAM and cfg.storm) then spawnImpactOverlay() end -- la escena ya trae sus ondas
		Extras.screenFlash(CFG.WHITE, 0.24, 0.02, 0.3)
		-- con la camara de cinematica, el texto del grito sale cuando la camara pasa de espaldas (ver startCinema)
		if not (CINEMA_CAM and cfg.storm) then UI.Shout(cfg.shout, true) end
		Camera.Shake(cfg.shake, 0.5, 1.4)
		Camera.FovKick(cfg.fov, 0.6)
	end
end

-- ───────── Camara de cinematica ─────────
-- Cada toma: {desde_seg, hasta_seg, camara_inicio, camara_fin, mira_inicio, fov_inicio, fov_fin, suavizado, mira_fin_opcional}
-- Los vectores estan en {derecha, arriba, frente} respecto al personaje (frente > 0 = delante, < 0 = detras).
local SHOTS = {
	{0.0,   2.4,  {1.6, -2.0, 24.0}, {0.6, -1.8, 18.0}, {0, 1.2, 0},  42, 36},                -- general desde el suelo: él solo bajo la tormenta, la cabeza cae
	{2.4,   4.2,  {-1.4, 0.7, 10.0}, {-0.7, 0.9, 9.0},  {0, 1.45, 0}, 23, 19},                -- lente larga a la cara: los dientes apretados y la primera sacudida
	{4.2,   5.8,  {6.4, -2.3, 9.0},  {4.6, -2.1, 9.6},  {0.3, 0.1, 0}, 44, 40, nil, {0, 0.9, 0}}, -- desde el suelo: los puños tiemblan abajo y él mira de frente
	{5.8,   7.2,  {2.2, -2.1, -13.0}, {1.0, -1.9, -11.0}, {0, 2.0, 0}, 46, 43},               -- de espaldas y desde el suelo: los rayos caen delante de él
	{7.2,   8.8,  {-7.6, 0.4, 9.6}, {-5.4, -1.0, 10.0}, {0, 0, 0},  38, 31},                -- tres cuartos: se encoge y lo mete todo hacia dentro
	{8.8,   9.9,  {0.5, -0.4, 12.0}, {0, 0.2, 9.0},     {0, 0.9, 0},  34, 20, nil, {0, 1.2, 0}}, -- se acerca al grito
	{9.9,  10.85, {0, -1.9, 15.0},  {0, -0.6, 27.0},   {0, 2.4, 0},  58, 64, "out"},          -- silueta, estallido y retroceso
	{10.85, 14.4, {-6.5, -1.9, 11.0}, {4.0, 2.4, 10.5}, {0, 0.8, 0}, 44, 32, nil, {0, 1.9, 0}}, -- la grúa rodea y sube con el grito
	{14.4,  15.3, {3.4, 0.2, 9.0},  {2.8, 0.4, 8.6},   {0, 1.35, 0}, 26, 23},                 -- silencio: respira con la cabeza baja
	{15.3,  99,   {-10.2, -1.6, -18.6}, {-8.9, -1.3, -16.8}, {0, 0.9, 0}, 34, 33},           -- cierre: de espaldas en la luz dorada, mirando por encima del hombro, y el título
}

local function startCinema(char, root, rec, total)
	local cam = workspace.CurrentCamera
	if not cam then return end
	-- solo el giro horizontal: volando el cuerpo va inclinado y torcería todas las tomas
	local face = root.CFrame.LookVector * Vector3.new(1, 0, 1)
	if face.Magnitude < 0.05 then face = cam.CFrame.LookVector * Vector3.new(1, 0, 1) end
	if face.Magnitude < 0.05 then face = Vector3.new(0, 0, -1) end
	local cf0 = CFrame.lookAlong(root.Position, face.Unit)
	-- que el cuerpo no gire con la cámara (bloqueo de cámara / primera persona): saldría de espaldas
	local hum = char:FindFirstChildOfClass("Humanoid")
	local oldAutoRotate = hum and hum.AutoRotate
	if hum then hum.AutoRotate = false end
	local oldType, oldFov = cam.CameraType, cam.FieldOfView
	local name = "SSJCinema_" .. char.Name
	local t0 = tick()
	local shoutDone, titleDone, streakDone, shockwaveDone = false, false, false, false

	-- Toque de cine: barras negras, etalonaje de color y desenfoque de fondo en los primeros planos
	local Lighting = game:GetService("Lighting")
	local pg = player:FindFirstChildOfClass("PlayerGui")
	-- pantalla despejada: se esconde toda la interfaz (HUD, botones, chat, barra superior) durante la cinematica
	local hiddenGuis, coreStates = {}, {}
	if pg then
		for _, g in ipairs(pg:GetChildren()) do
			if g:IsA("LayerCollector") and g.Name ~= "KamehamehaFlash" and g.Name ~= "SSJImpactOverlay" and g.Enabled then
				g.Enabled = false
				table.insert(hiddenGuis, g)
			end
		end
	end
	pcall(function()
		local SG = game:GetService("StarterGui")
		for _, ct in ipairs(Enum.CoreGuiType:GetEnumItems()) do
			if ct ~= Enum.CoreGuiType.All then
				coreStates[ct] = SG:GetCoreGuiEnabled(ct)
			end
		end
		SG:SetCoreGuiEnabled(Enum.CoreGuiType.All, false)
	end)
	-- letreros, carteles y nombres del mundo: fuera mientras dura la escena (solo en esta pantalla)
	local maderas, nombres = {}, {}
	pcall(function()
		for _, d in ipairs(workspace:GetDescendants()) do
			if d:IsA("LayerCollector") then
				if d.Enabled and not d:IsDescendantOf(rec.folder) then
					d.Enabled = false
					table.insert(hiddenGuis, d)
				end
			elseif d:IsA("Humanoid") then
				nombres[d] = d.DisplayDistanceType
				d.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
			end
		end
		local mapa = workspace:FindFirstChild("Mapa")
		for _, poste in ipairs(mapa and mapa:GetChildren() or {}) do
			if poste.Name == "PosteDirecciones" then
				for _, d in ipairs(poste:GetDescendants()) do
					if d:IsA("BasePart") then
						d.LocalTransparencyModifier = 1
						table.insert(maderas, d)
					end
				end
			end
		end
	end)
	local bars, topBar, botBar
	if pg then
		bars = Instance.new("ScreenGui")
		bars.Name = "SSJCinemaBars"
		bars.ScreenInsets = Enum.ScreenInsets.None
		bars.ResetOnSpawn = false
		bars.DisplayOrder = 110
		topBar = Instance.new("Frame")
		topBar.BackgroundColor3 = Color3.new(0, 0, 0)
		topBar.BorderSizePixel = 0
		topBar.Size = UDim2.new(1, 0, 0, 0)
		topBar.Parent = bars
		botBar = Instance.new("Frame")
		botBar.BackgroundColor3 = Color3.new(0, 0, 0)
		botBar.BorderSizePixel = 0
		botBar.AnchorPoint = Vector2.new(0, 1)
		botBar.Position = UDim2.new(0, 0, 1, 0)
		botBar.Size = UDim2.new(1, 0, 0, 0)
		botBar.Parent = bars
		-- viñeta: bordes laterales oscuros
		for _, side in ipairs({0, 1}) do
			local vf = Instance.new("Frame")
			vf.BackgroundColor3 = Color3.new(0, 0, 0)
			vf.BorderSizePixel = 0
			vf.AnchorPoint = Vector2.new(side, 0)
			vf.Position = UDim2.new(side, 0, 0, 0)
			vf.Size = UDim2.new(0.3, 0, 1, 0)
			local vg = Instance.new("UIGradient")
			vg.Transparency = NumberSequence.new(0.3, 1)
			vg.Rotation = (side == 0) and 0 or 180
			vg.Parent = vf
			vf.Parent = bars
		end
		local fade = Instance.new("Frame")
		fade.BackgroundColor3 = Color3.new(0, 0, 0)
		fade.BorderSizePixel = 0
		fade.Size = UDim2.new(1, 0, 1, 0)
		fade.ZIndex = 100
		fade.Parent = bars
		-- ===== capa de "cine grande": grano de pelicula, bokeh flotante y fuga de luz calida =====
		bars.Parent = pg
		TW(fade, {BackgroundTransparency = 1}, 1.2, ES.Sine, ED.Out)
		Debris:AddItem(fade, 1.4)
		TW(topBar, {Size = UDim2.new(1, 0, 0.14, 0)}, 1.4, ES.Sine, ED.Out)
		TW(botBar, {Size = UDim2.new(1, 0, 0.14, 0)}, 1.4, ES.Sine, ED.Out)
	end
	local cc = Instance.new("ColorCorrectionEffect")
	cc.Name = "SSJCinemaCC"
	cc.Parent = Lighting
	local dof = Instance.new("DepthOfFieldEffect")
	dof.Name = "SSJCinemaDOF"
	dof.FarIntensity, dof.NearIntensity = 0, 0
	dof.InFocusRadius, dof.FocusDistance = 60, 30
	dof.Parent = Lighting
	local lastT = tick()
	local bloomFx
	for _, bloomName in ipairs({"KamehaBloom", "Bloom"}) do
		local candidate = Lighting:FindFirstChild(bloomName)
		if candidate and candidate:IsA("BloomEffect") then bloomFx = candidate break end
	end
	if not bloomFx then bloomFx = Lighting:FindFirstChildOfClass("BloomEffect") end
	local bloomCreated = false
	if not bloomFx then
		bloomFx = Instance.new("BloomEffect")
		bloomFx.Name = "SSJCinemaBloom"
		bloomFx.Intensity, bloomFx.Size, bloomFx.Threshold = 0, 24, 2
		bloomFx.Parent = Lighting
		bloomCreated = true
	end
	local bloomStates = {}
	for _, effect in ipairs(Lighting:GetChildren()) do
		if effect:IsA("BloomEffect") then
			table.insert(bloomStates, {effect = effect, intensity = effect.Intensity, size = effect.Size, threshold = effect.Threshold, enabled = effect.Enabled, created = bloomCreated and effect == bloomFx})
			if effect ~= bloomFx then effect.Enabled = false end
		end
	end
	local endGui, endFade
	local expOrig = Lighting.ExposureCompensation
	local noche = Lighting:GetAttribute("Noche") or 0 -- de noche el juego abre la exposición: en la escena se baja para que nada se queme
	local expEscena = expOrig - 0.45 * noche
	local atmosphere = Lighting:FindFirstChildOfClass("Atmosphere")
	local atmosphereCreated = false
	if not atmosphere then
		atmosphere = Instance.new("Atmosphere")
		atmosphere.Name = "SSJCinemaAtmosphere"
		atmosphere.Color, atmosphere.Decay = Color3.new(1, 1, 1), Color3.new(1, 1, 1)
		atmosphere.Density, atmosphere.Glare, atmosphere.Haze, atmosphere.Offset = 0, 0, 0, 0
		atmosphere.Parent = Lighting
		atmosphereCreated = true
	end
	local atmosphereOrig = {Color = atmosphere.Color, Decay = atmosphere.Decay, Density = atmosphere.Density, Glare = atmosphere.Glare, Haze = atmosphere.Haze, Offset = atmosphere.Offset}
	local sunRays = Lighting:FindFirstChildOfClass("SunRaysEffect")
	local sunRaysCreated = false
	if not sunRays then
		sunRays = Instance.new("SunRaysEffect")
		sunRays.Name = "SSJCinemaSunRays"
		sunRays.Intensity, sunRays.Spread = 0, 0.35
		sunRays.Parent = Lighting
		sunRaysCreated = true
	end
	local sunRaysOrig = {Intensity = sunRays.Intensity, Spread = sunRays.Spread, Enabled = sunRays.Enabled}

	-- vista que tenías antes de la escena (relativa al cuerpo), para devolvértela al acabar
	local viewBack = CFrame.new(root.Position):ToObjectSpace(cam.CFrame)
	local stopped = false
	local fondoDorado -- el resplandor de la toma de espaldas (se define más abajo)
	local impacto -- fotograma de impacto (se define más abajo)
	-- cielo de tormenta solo para quien se transforma; CieloVivo está en pausa durante la escena y luego lo devuelve
	local nubes = workspace.Terrain:FindFirstChildOfClass("Clouds")
	local cielo0 = {luz = Lighting.Brightness, fuera = Lighting.OutdoorAmbient, cubre = nubes and nubes.Cover, densa = nubes and nubes.Density, color = nubes and nubes.Color}
	local function tormenta(k, dorado)
		Lighting.Brightness = cielo0.luz * (1 - (0.62 - 0.35 * noche) * k)
		Lighting.OutdoorAmbient = cielo0.fuera:Lerp(Color3.new(0.3, 0.34, 0.46):Lerp(Color3.new(0.5, 0.42, 0.28), dorado), 0.75 * k)
		if nubes then
			nubes.Cover = cielo0.cubre + (0.96 - cielo0.cubre) * k
			nubes.Density = cielo0.densa + (0.95 - cielo0.densa) * k
			nubes.Color = cielo0.color:Lerp(Color3.new(0.2, 0.23, 0.32):Lerp(Color3.new(0.5, 0.4, 0.22), dorado), 0.95 * k)
		end
	end
	local function stop()
		if stopped then return end
		stopped = true
		char:SetAttribute("EnEscena", nil)
		if impacto then impacto(nil) end
		if fondoDorado then fondoDorado(nil) end
		Lighting.Brightness, Lighting.OutdoorAmbient = cielo0.luz, cielo0.fuera
		if nubes then nubes.Cover, nubes.Density, nubes.Color = cielo0.cubre, cielo0.densa, cielo0.color end
		pcall(function() RunService:UnbindFromRenderStep(name) end)
		cam.CameraType = (oldType == Enum.CameraType.Scriptable) and Enum.CameraType.Custom or oldType
		if root.Parent then cam.CFrame = CFrame.new(root.Position) * viewBack end
		cam.FieldOfView = oldFov
		if hum and hum.Parent then hum.AutoRotate = oldAutoRotate end
		pcall(function() char:SetAttribute("AuraDim", nil) end)
		for _, g in ipairs(hiddenGuis) do
			if g.Parent then g.Enabled = true end
		end
		for _, d in ipairs(maderas) do d.LocalTransparencyModifier = 0 end
		for h, tipo in pairs(nombres) do
			if h.Parent then h.DisplayDistanceType = tipo end
		end
		pcall(function()
			local SG = game:GetService("StarterGui")
			for ct, on in pairs(coreStates) do SG:SetCoreGuiEnabled(ct, on) end
		end)
		if endFade and endFade.Parent then
			TW(endFade, {BackgroundTransparency = 1}, 0.9, ES.Sine, ED.Out)
			Debris:AddItem(endGui, 1.1)
		end
		if bars then
			TW(topBar, {Size = UDim2.new(1, 0, 0, 0)}, 0.6, ES.Sine, ED.In)
			TW(botBar, {Size = UDim2.new(1, 0, 0, 0)}, 0.6, ES.Sine, ED.In)
			Debris:AddItem(bars, 0.8)
		end
		TW(cc, {Brightness = 0, Contrast = 0, Saturation = 0, TintColor = Color3.new(1, 1, 1)}, 0.8)
		Debris:AddItem(cc, 1.0)
		pcall(function() dof:Destroy() end)
		for _, state in ipairs(bloomStates) do
			local effect = state.effect
			if effect and effect.Parent then
				if state.created then
					TW(effect, {Intensity = 0}, 0.7, ES.Sine, ED.Out)
					Debris:AddItem(effect, 0.9)
				else
					if effect == bloomFx then
						TW(effect, {Intensity = state.intensity, Size = state.size, Threshold = state.threshold}, 0.8, ES.Sine, ED.Out)
					else
						effect.Intensity, effect.Size, effect.Threshold = state.intensity, state.size, state.threshold
					end
					effect.Enabled = state.enabled
				end
			end
		end
		pcall(function() Lighting.ExposureCompensation = expOrig end)
		if atmosphere and atmosphereOrig and atmosphere.Parent then
			if atmosphereCreated then
				TW(atmosphere, {Density = 0, Glare = 0, Haze = 0}, 0.8, ES.Sine, ED.Out)
				Debris:AddItem(atmosphere, 1.0)
			else
				TW(atmosphere, atmosphereOrig, 0.8, ES.Sine, ED.Out)
			end
		end
		if sunRays and sunRaysOrig and sunRays.Parent then
			if sunRaysCreated then
				TW(sunRays, {Intensity = 0}, 0.7, ES.Sine, ED.Out)
				Debris:AddItem(sunRays, 0.9)
			else
				TW(sunRays, {Intensity = sunRaysOrig.Intensity, Spread = sunRaysOrig.Spread}, 0.8, ES.Sine, ED.Out)
				sunRays.Enabled = sunRaysOrig.Enabled
			end
		end
		rec.cinemaStop = nil
	end
	rec.cinemaStop = stop
	cam.CameraType = Enum.CameraType.Scriptable
	char:SetAttribute("EnEscena", true) -- FormAura no sube su luz de noche mientras tanto
	local cameraRay = RaycastParams.new()
	cameraRay.FilterType = Enum.RaycastFilterType.Exclude
	cameraRay.FilterDescendantsInstances = {char, rec.folder}
	cameraRay.IgnoreWater = true
	local railPos, railLook, railFov, tomaAnt
	local entroDorado = false
	-- luces de escena: un contraluz frío que recorta la figura y un relleno suave de frente (solo los ve quien se transforma)
	local function foco(alcance)
		local p = anchoredGhost(rec.folder, Vector3.one * 0.2, cf0)
		local l = Instance.new("PointLight")
		l.Range, l.Brightness, l.Shadows = alcance, 0, false
		l.Parent = p
		return p, l
	end
	local contraP, contra = foco(15)
	local rellenoP, relleno = foco(18)
	-- resplandor dorado: una pared y un suelo de luz que tapan el mundo, con columnas que respiran y los bordes en verde sombra
	local luzPared, luzSuelo, columnas, centro, rayas, chispas, sombras
	local colBase, colClaro, colSombra
	local LATIDOS = {17.1, 18.1, 18.9} -- cada palabra del título
	local function latido(seg)
		local p = 0
		for _, t in ipairs(LATIDOS) do if seg > t then p += math.exp(-4.5 * (seg - t)) end end
		return math.min(p, 1)
	end
	function fondoDorado(seg)
		if not seg then
			if luzPared then luzPared:Destroy() luzSuelo:Destroy() chispas:Destroy() luzPared, luzSuelo, columnas = nil, nil, nil end
			return
		end
		local tono = useForm(char)
		if not luzPared then
			local base = tono.shift(Color3.fromRGB(206, 196, 108))
			local claro = tono.shift(Color3.fromRGB(236, 230, 164))
			local sombra = tono.shift(Color3.fromRGB(118, 120, 44))
			colBase, colClaro, colSombra = base, claro, sombra
			luzPared = anchoredGhost(rec.folder, Vector3.new(90, 44, 0.4), cf0)
			luzSuelo = anchoredGhost(rec.folder, Vector3.new(90, 0.1, 60), cf0)
			for _, p in ipairs({luzPared, luzSuelo}) do p.Transparency, p.Material, p.Color = 0, Enum.Material.Neon, base end
			local gui = Instance.new("SurfaceGui")
			gui.Face, gui.SizingMode, gui.PixelsPerStud = Enum.NormalId.Back, Enum.SurfaceGuiSizingMode.PixelsPerStud, 12
			gui.LightInfluence, gui.Brightness = 0, 1
			local function franja(x, ancho, color, fuerza, capa)
				local f = Instance.new("Frame")
				f.AnchorPoint, f.Position, f.Size = Vector2.new(0.5, 0), UDim2.fromScale(x, 0), UDim2.fromScale(ancho, 1)
				f.BackgroundColor3, f.BorderSizePixel, f.ZIndex = color, 0, capa
				local g = Instance.new("UIGradient")
				g.Transparency = NumberSequence.new({NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.3, 1 - fuerza * 0.55), NumberSequenceKeypoint.new(0.5, 1 - fuerza), NumberSequenceKeypoint.new(0.7, 1 - fuerza * 0.55), NumberSequenceKeypoint.new(1, 1)})
				g.Parent = f
				f.Parent = gui
				return f
			end
			columnas = {}
			sombras = {franja(0.26, 0.26, sombra, 0.75, 1), franja(0.74, 0.26, sombra, 0.75, 1)}
			centro = franja(0.5, 0.24, claro, 0.8, 2) -- el centro, detrás de él, es lo más claro
			for n, c in ipairs({{0.37, 0.05, 0.6}, {0.425, 0.03, 0.5}, {0.47, 0.06, 0.55}, {0.545, 0.035, 0.6}, {0.59, 0.06, 0.5}, {0.65, 0.04, 0.55}}) do
				columnas[n] = {franja(c[1], c[2], claro, c[3], 3), c[1], c[2]}
			end
			-- hebras de luz que suben por detrás de él
			rayas = {}
			for n = 1, 16 do
				local f = Instance.new("Frame")
				f.AnchorPoint, f.BorderSizePixel, f.ZIndex = Vector2.new(0.5, 0.5), 0, 4
				f.BackgroundColor3 = tono.shift(Color3.fromRGB(255, 252, 214))
				f.Size = UDim2.fromScale(0.0012 + math.random() * 0.0022, 0.1 + math.random() * 0.16)
				local g = Instance.new("UIGradient")
				g.Rotation = 90
				g.Transparency = NumberSequence.new({NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.35, 0.15), NumberSequenceKeypoint.new(1, 1)})
				g.Parent = f
				f.Parent = gui
				rayas[n] = {f, 0.31 + 0.38 * ((n - 0.5) / 16) + (math.random() - 0.5) * 0.02, 0.35 + math.random() * 0.5, math.random()}
			end
			gui.Parent = luzPared
			-- destellos que suben alrededor de la figura
			chispas = anchoredGhost(rec.folder, Vector3.new(16, 0.2, 7), CFrame.new(root.Position - Vector3.new(0, 2.8, 0)))
			local e = Instance.new("ParticleEmitter")
			e.Texture = "rbxasset://textures/particles/sparkles_main.dds"
			e.Color = ColorSequence.new(tono.shift(Color3.fromRGB(255, 250, 205)), tono.shift(Color3.fromRGB(255, 214, 80)))
			e.Size = NumberSequence.new({NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(0.2, 0.34), NumberSequenceKeypoint.new(1, 0)})
			e.Lifetime, e.Speed, e.Rate = NumberRange.new(0.9, 1.7), NumberRange.new(4, 9), 26 * (CFG.PART_MULT or 1)
			e.EmissionDirection, e.SpreadAngle = Enum.NormalId.Top, Vector2.new(6, 6)
			e.LightEmission, e.LightInfluence, e.ZOffset = 0.6, 0, 1
			e.Parent = chispas
		end
		local v = cam.CFrame.LookVector * Vector3.new(1, 0, 1)
		v = v.Magnitude > 0.1 and v.Unit or cf0.LookVector -- siempre de cara a la cámara, con el centro claro detrás de él
		luzPared.CFrame = CFrame.lookAlong(root.Position + v * 9 + Vector3.new(0, 12, 0), v)
		luzSuelo.CFrame = CFrame.lookAlong(Vector3.new(root.Position.X, root.Position.Y - 2.95, root.Position.Z) - v * 20, v)
		-- al entrar, la luz se abre desde el centro; luego late con cada palabra del título
		local abre, p = smooth((seg - 15.3) / 0.8), latido(seg)
		luzPared.Color = colSombra:Lerp(Color3.new(), 0.75):Lerp(colBase, abre):Lerp(colClaro, 0.5 * p)
		luzSuelo.Color = luzPared.Color
		centro.Size = UDim2.fromScale((0.05 + 0.19 * abre) * (1 + 0.35 * p), 1)
		centro.BackgroundColor3 = colClaro:Lerp(Color3.new(1, 1, 1), 0.6 * p)
		for _, f in ipairs(sombras) do f.BackgroundTransparency = 1 - abre end
		for _, r in ipairs(rayas) do
			r[1].Position = UDim2.fromScale(r[2], 0.78 - 0.6 * ((seg * r[3] + r[4]) % 1))
			r[1].BackgroundTransparency = 1 - abre * 0.9
		end
		for n, c in ipairs(columnas) do -- las columnas de luz ondulan como llamas lentas
			c[1].Position = UDim2.fromScale(c[2] + 0.006 * math.sin(seg * (1.1 + n * 0.23) + n * 2), 0)
			c[1].Size = UDim2.fromScale(c[3] * (1 + 0.28 * math.sin(seg * (2.1 + n * 0.37) + n)), 1)
			c[1].BackgroundTransparency = 1 - abre * abre
		end
	end
	-- fotograma de impacto: la figura en negro sobre blanco y luego en blanco sobre negro
	local telon, silueta
	function impacto(fase)
		if not fase then
			if telon then telon:Destroy() silueta:Destroy() telon, silueta = nil, nil end
			return
		end
		if not telon then
			telon = anchoredGhost(rec.folder, Vector3.new(600, 600, 1), cf0)
			telon.Transparency, telon.Material = 0, Enum.Material.Neon
			silueta = Instance.new("Highlight")
			silueta.FillTransparency, silueta.OutlineTransparency = 0, 1
			silueta.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
			silueta.Adornee = char
			silueta.Parent = rec.folder
		end
		local claro = fase == 1
		telon.Color = claro and Color3.new(1, 1, 1) or Color3.new(0, 0, 0)
		silueta.FillColor = claro and Color3.new(0, 0, 0) or Color3.new(1, 1, 1)
		local v = cam.CFrame
		telon.CFrame = CFrame.lookAlong(root.Position + v.LookVector * 14, v.LookVector)
	end
	local function world(v) return cf0:PointToWorldSpace(Vector3.new(v[1], v[2], -v[3])) end
	local function screenShockwave()
		if not bars then return end
		local vp = workspace.CurrentCamera.ViewportSize
		local finalSize = math.max(vp.X, vp.Y) * 1.7
		for i = 1, 3 do
			local ring = Instance.new("Frame")
			ring.Name = "SSJImpactRing"
			ring.AnchorPoint = Vector2.new(0.5, 0.5)
			ring.Position = UDim2.new(0.5, 0, 0.47, 0)
			ring.Size = UDim2.fromOffset(14 + (i - 1) * 18, 14 + (i - 1) * 18)
			ring.BackgroundTransparency = 1
			ring.BorderSizePixel = 0
			ring.ZIndex = 6
			local corner = Instance.new("UICorner")
			corner.CornerRadius = UDim.new(1, 0)
			corner.Parent = ring
			local stroke = Instance.new("UIStroke")
			stroke.Color = (i == 2) and Color3.fromRGB(255, 194, 64) or Color3.fromRGB(255, 250, 220)
			stroke.Thickness = 7 - i
			stroke.Transparency = 0.12
			stroke.Parent = ring
			ring.Parent = bars
			task.delay((i - 1) * 0.1, function()
				if not ring.Parent then return end
				TW(ring, {Size = UDim2.fromOffset(finalSize, finalSize)}, 1.05, ES.Quart, ED.Out)
				TW(stroke, {Transparency = 1, Thickness = 0.5}, 1.05, ES.Quad, ED.Out)
				Debris:AddItem(ring, 1.35)
			end)
		end
	end
	RunService:BindToRenderStep(name, Enum.RenderPriority.Camera.Value + 1, function(dt)
		local el = tick() - t0
		if pg then
			for _, g in ipairs(pg:GetChildren()) do
				if g:IsA("ScreenGui") and g ~= bars and g ~= endGui and g.Name ~= "KamehamehaFlash" and g.Enabled then
					g.Enabled = false
					if not table.find(hiddenGuis, g) then table.insert(hiddenGuis, g) end
				end
			end
		end
		local frozen = workspace:GetAttribute("SSJCinemaFreeze") -- solo para pruebas: congela la camara en ese segundo
		if typeof(frozen) == "number" then el = frozen end
		if el > total and root.Parent and rec.folder.Parent then -- vuelta al juego: una onda barre el suelo
			local suelo = groundPos(root, char)
			VFX.spawnExpandingRing(rec.folder, suelo + Vector3.new(0, 0.2, 0), Vector3.new(0, 1, 0), 0, 42, 0.8, useForm(char).main)
			Extras.dustRing(rec.folder, suelo, 20)
			Camera.Shake(0.5, 0.3, 1.4)
		end
		if (el > total and typeof(frozen) ~= "number") or not char.Parent or not root.Parent or active[char] ~= rec then
			stop()
			return
		end
		if pg and not endGui and typeof(frozen) ~= "number" and el > total - 0.9 then
			endGui = Instance.new("ScreenGui")
			endGui.Name = "SSJCinemaFadeOut"
			endGui.ScreenInsets = Enum.ScreenInsets.None
			endGui.ResetOnSpawn = false
			endGui.DisplayOrder = 60
			endFade = Instance.new("Frame")
			endFade.BackgroundColor3 = useForm(char).shift(Color3.fromRGB(255, 247, 205)) -- la luz lo llena todo y de ahí se vuelve al juego
			endFade.BorderSizePixel = 0
			endFade.BackgroundTransparency = 1
			endFade.Size = UDim2.new(1, 0, 1, 0)
			endFade.Parent = endGui
			endGui.Parent = pg
			TW(endFade, {BackgroundTransparency = 0}, 0.8, ES.Sine, ED.In)
		end
		local shot, idx = SHOTS[#SHOTS], #SHOTS
		for i, s in ipairs(SHOTS) do
			if el >= s[1] and el < s[2] then shot, idx = s, i break end
		end
		if idx ~= tomaAnt then railPos, railLook, railFov, tomaAnt = nil, nil, nil, idx end -- corte seco, como en el cine
		local a = math.clamp((el - shot[1]) / (math.min(shot[2], total) - shot[1]), 0, 1)
		if shot[8] == "out" then a = 1 - (1 - a) ^ 3 else a = 0.5 - 0.5 * math.cos(math.pi * a) end
		local function lerp3(p, q) return {p[1] + (q[1] - p[1]) * a, p[2] + (q[2] - p[2]) * a, p[3] + (q[3] - p[3]) * a} end
		local pos = world(lerp3(shot[3], shot[4]))
		local look = world(shot[9] and lerp3(shot[5], shot[9]) or shot[5])
		-- En los retratos aislamos al personaje; el plano de revelacion vuelve a enfocar toda la escena.
		local focusRadiusTarget, nearTarget, farTarget
		if idx == 2 then
			focusRadiusTarget, nearTarget, farTarget = 6, 0.02, 0.14
		elseif idx == 6 then
			focusRadiusTarget, nearTarget, farTarget = 12, 0.01, 0.08
		elseif idx == 8 then
			focusRadiusTarget, nearTarget, farTarget = 9, 0.015, 0.12
		elseif idx == 7 then
			focusRadiusTarget, nearTarget, farTarget = 80, 0, 0
		else
			focusRadiusTarget, nearTarget, farTarget = 24, 0, 0.035
		end
		local focusAlpha = 1 - math.exp(-5 * math.clamp(dt or (1 / 60), 0, 0.1))
		dof.FocusDistance += (math.max((look - pos).Magnitude, 1) - dof.FocusDistance) * focusAlpha
		dof.InFocusRadius += (focusRadiusTarget - dof.InFocusRadius) * focusAlpha
		dof.NearIntensity += (nearTarget - dof.NearIntensity) * focusAlpha
		dof.FarIntensity += (farTarget - dof.FarIntensity) * focusAlpha
		do
			local ang = 0
			if idx == 1 then ang = 0.16 * a
			elseif idx == 2 then ang = 0.12 * math.sin(math.pi * a)
			elseif idx == 4 then ang = 0.2 * a
			elseif idx == 5 then ang = 0.35 * (a - 0.5)
			elseif idx == 6 then ang = -0.10 * math.sin(math.pi * a)
			elseif idx == 8 then ang = -0.10 * a
			elseif idx == 9 then ang = 0.12 * a end
			if ang ~= 0 then
				local c = Vector3.new(cf0.Position.X, pos.Y, cf0.Position.Z)
				pos = c + CFrame.Angles(0, ang, 0):VectorToWorldSpace(pos - c)
			end
		end
		-- temblor de camara: sube con la tension, golpe fuerte en el estallido, calma al final
		local amp = 0.02
		if idx >= 3 and idx <= 5 then amp = 0.03 + 0.02 * math.abs(math.sin(el * 6)) end
		if idx == 6 then amp = 0.02 + 0.10 * a
		elseif idx == 7 then amp = 0.5 * (1 - a) + 0.03
		elseif idx == 8 then amp = 0.05
		elseif idx >= 10 then amp = 0.008 + 0.16 * latido(el) end
		char:SetAttribute("AuraDim", (idx == 9 or idx == 10) or nil) -- en el primer plano de la cara se atenua el aura
		-- plano final: titulo de cine en tres tiempos: "SUPER" ... "SAIYAJIN" ... y todo junto con un destello
		if idx == 10 and el >= 16.9 and not titleDone and bars then
			titleDone = true
			task.spawn(function()
				local gui = bars
				local vp = workspace.CurrentCamera.ViewportSize
				local ts = math.floor(math.min(vp.Y * 0.12, vp.X * 0.056))
				local holder = Instance.new("Frame")
				holder.BackgroundTransparency = 1
				holder.AnchorPoint = Vector2.new(0.5, 0.5)
				holder.Position = UDim2.new(0.5, 0, 0.5, 0)
				holder.Size = UDim2.new(1, 0, 0.16, 0)
				holder.ZIndex = 20
				holder.Parent = gui
				local hs = Instance.new("UIScale"); hs.Parent = holder
				local function mk(text, xa, px)
					local tl = Instance.new("TextLabel")
					tl.BackgroundTransparency = 1
					tl.AnchorPoint = Vector2.new(0.5, 0.5)
					tl.Position = UDim2.new(px, 0, 0.5, 0)
					tl.Size = UDim2.new(0.34, 0, 1, 0)
					tl.Font = Enum.Font.Oswald
					tl.Text = text
					tl.TextSize = ts
					tl.TextXAlignment = xa
					tl.TextColor3 = Color3.new(1, 1, 1)
					-- letras planas color hueso con contorno de tinta
					local gold = Instance.new("UIGradient")
					gold.Color = ColorSequence.new({
						ColorSequenceKeypoint.new(0, Color3.fromRGB(240, 232, 214)),
						
						
						ColorSequenceKeypoint.new(1, Color3.fromRGB(240, 232, 214)),
					})
					gold.Parent = tl
					local edge = Instance.new("UIStroke")
					edge.Name = "Edge"
					edge.Color = Color3.fromRGB(18, 16, 14)
					edge.Thickness = math.max(2, ts * 0.07)
					edge.LineJoinMode = Enum.LineJoinMode.Miter
					edge.Transparency = 1
					edge.Parent = tl
					tl.TextStrokeTransparency = 1
					tl.TextTransparency = 1
					tl.ZIndex = 20
					tl.Parent = holder
					local sc = Instance.new("UIScale"); sc.Scale = 1.6; sc.Parent = tl
					return tl, sc
				end
				local l1, s1 = mk("S U P E R", Enum.TextXAlignment.Center, 0.18) -- a los lados de la figura, sin taparla
				local l2, s2 = mk("S A I Y A J I N", Enum.TextXAlignment.Center, 0.82)
				local function slam(tl, sc)
					if not tl:FindFirstChild("Edge") then return end -- la cinemática se cortó (p. ej. murió)
					Extras.screenFlash(CFG.WHITE, 0.1, 0.02, 0.3)
					TW(tl, {TextTransparency = 0}, 0.18, ES.Quad, ED.Out)
					TW(tl.Edge, {Transparency = 0}, 0.18, ES.Quad, ED.Out)
					TW(sc, {Scale = 1}, 0.45, ES.Back, ED.Out)
				end
				task.wait(0.2)
				slam(l1, s1)
				task.wait(1.0)
				slam(l2, s2)
				task.wait(0.8)
				if not (l1:FindFirstChild("Edge") and l2:FindFirstChild("Edge")) then return end
				Extras.screenFlash(Color3.fromRGB(255, 225, 130), 0.16, 0.02, 0.5)
				for _, l in ipairs({l1, l2}) do
					l.Edge.Color = Color3.fromRGB(18, 16, 14)
				end
				TW(hs, {Scale = 1.14}, 0.25, ES.Quad, ED.Out)
				task.wait(0.28)
				TW(hs, {Scale = 1}, 0.6, ES.Sine, ED.InOut)
				task.wait(0.6)
				for _, l in ipairs({l1, l2}) do
					if l:FindFirstChild("Edge") then
						TW(l, {TextTransparency = 1}, 0.7, ES.Sine, ED.In)
						TW(l.Edge, {Transparency = 1}, 0.7, ES.Sine, ED.In)
					end
				end
				task.wait(0.8)
				holder:Destroy()
			end)
		end
		if el >= 10.05 and not shockwaveDone and bars then
			shockwaveDone = true
			screenShockwave()
		end
		if el >= 10.05 and not streakDone and bars then
			streakDone = true
			for i = 1, 48 do
				local ang = (i / 48) * math.pi * 2 + math.random() * 0.1
				local r0 = 45 + math.random() * 115
				local r1 = r0 + 900 + math.random() * 400
				local ln = Instance.new("Frame")
				ln.AnchorPoint = Vector2.new(0.5, 0.5)
				ln.Size = UDim2.new(0, 150 + math.random() * 220, 0, 3 + math.random() * 3)
				ln.Rotation = math.deg(ang)
				ln.Position = UDim2.new(0.5, math.cos(ang) * r0, 0.47, math.sin(ang) * r0)
				ln.BackgroundColor3 = Color3.fromRGB(255, 240, 170)
				ln.BorderSizePixel = 0
				ln.BackgroundTransparency = 0.1
				ln.ZIndex = 4
				ln.Parent = bars
				TW(ln, {Position = UDim2.new(0.5, math.cos(ang) * r1, 0.47, math.sin(ang) * r1), BackgroundTransparency = 1}, 0.55 + math.random() * 0.25, ES.Quad, ED.Out)
				Debris:AddItem(ln, 1.25)
			end
			local st = Instance.new("Frame")
			st.AnchorPoint = Vector2.new(0.5, 0.5)
			st.Position = UDim2.new(0.5, 0, 0.47, 0)
			st.Size = UDim2.new(0, 0, 0, 2)
			st.BackgroundColor3 = Color3.fromRGB(255, 236, 150)
			st.BorderSizePixel = 0
			st.BackgroundTransparency = 0.1
			st.ZIndex = 5
			local sg = Instance.new("UIGradient")
			sg.Transparency = NumberSequence.new({NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.5, 0), NumberSequenceKeypoint.new(1, 1)})
			sg.Parent = st
			st.Parent = bars
			TW(st, {Size = UDim2.new(1.3, 0, 0, 2)}, 0.25, ES.Quart, ED.Out)
			task.delay(0.35, function()
				if st.Parent then TW(st, {BackgroundTransparency = 1, Size = UDim2.new(1.3, 0, 0, 0)}, 0.3, ES.Sine, ED.In) end
			end)
			Debris:AddItem(st, 1.5)
		end
		amp *= math.clamp(shot[6] / 45, 0.4, 1.2) -- con lente larga el temblor se agranda: se compensa
		local nx = math.noise(el * 19, 11, 0) * amp
		local ny = math.noise(el * 17, 23, 0) * amp
		local shakeRoll = math.noise(el * 13, 37, 0) * amp * 0.045
		-- cariño de camara: inclinacion (plano holandes) y respiracion segun la toma, y un golpe de zoom en el estallido
		local roll, sway = 0, 0
		if idx == 2 then roll = 0.012 * math.sin(el * 2.1)
		elseif idx == 3 then roll = -0.06 * (1 - a)
		elseif idx == 4 then roll = 0.05 * (1 - a)
		elseif idx == 5 then roll = 0.07 * (a - 0.3)
		elseif idx == 6 then roll = 0.035 * math.sin(el * 6) * a
		elseif idx == 8 then roll = 0.018 * math.sin(el * 0.9)
		elseif idx == 9 then roll = -0.03 + 0.03 * a; sway = 0.06 * math.sin(el * 1.6)
		elseif idx == 10 then roll = 0.005 * math.sin(el * 0.8); sway = 0.06 * math.sin(el * 0.55) end
		if el >= 10.05 and el < 12.5 then
			Lighting.ExposureCompensation = expEscena + 0.4 * math.exp(-6 * (el - 10.05))
		elseif el < 10.05 and idx == 6 then
			Lighting.ExposureCompensation = expEscena - 0.5 * a -- justo antes: la imagen se oscurece, calma tensa
		else
			Lighting.ExposureCompensation = expEscena
		end
		if idx >= 4 and idx <= 6 and math.random() < 0.012 then cc.Brightness += 0.12 end
		local punch = 0
		if el >= 10.05 then punch = -6 * math.exp(-7.5 * (el - 10.05)) end
		if el >= 14.4 and el < 15.2 then punch = punch + 6 * math.exp(-7 * (el - 14.4)) end
		local followRate = (idx == 7) and 18 or 11
		local followAlpha = 1 - math.exp(-followRate * math.clamp(dt or (1 / 60), 0, 0.1))
		railPos = railPos and railPos:Lerp(pos, followAlpha) or pos
		railLook = railLook and railLook:Lerp(look, followAlpha) or look
		local cameraVector = railPos - railLook
		if cameraVector.Magnitude > 0.5 then
			local obstruction = workspace:Raycast(railLook, cameraVector, cameraRay)
			if obstruction then railPos = obstruction.Position + obstruction.Normal * 0.45 end
		end
		cam.CFrame = CFrame.lookAt(railPos, railLook) * CFrame.new(nx + sway, ny, 0) * CFrame.Angles(0, 0, roll + shakeRoll)
		local targetFov = shot[6] + (shot[7] - shot[6]) * a + punch
		local fovAlpha = 1 - math.exp(-14 * math.clamp(dt or (1 / 60), 0, 0.1))
		railFov = railFov and (railFov + (targetFov - railFov) * fovAlpha) or targetFov
		cam.FieldOfView = railFov

		-- etalonaje: frio y desaturado en la tension, calido y contrastado desde el estallido
		local nowT = tick()
		local a2 = math.min(1, math.min(nowT - lastT, 0.1) * 3)
		lastT = nowT
		if atmosphere and atmosphereOrig then
			local envHaze, envGlare, envDensity, envColor, envDecay
			if idx <= 6 then
				local build = math.clamp(el / 10.05, 0, 1)
				envHaze, envGlare = 0.25 + 1.05 * build, 0.04
				envDensity = atmosphereOrig.Density
				envColor = atmosphereOrig.Color:Lerp(Color3.fromRGB(132, 166, 235), 0.58)
				envDecay = atmosphereOrig.Decay:Lerp(Color3.fromRGB(65, 83, 135), 0.45)
			elseif idx == 7 then
				envHaze, envGlare = 1.45, 0.34
				envDensity = math.clamp(atmosphereOrig.Density + 0.04, 0, 1)
				envColor = Color3.fromRGB(255, 207, 124)
				envDecay = Color3.fromRGB(255, 164, 74)
			else
				local fade = (idx == 8) and 0.65 or ((idx == 9) and 0.45 or 0.28)
				envHaze, envGlare = 1.2 * fade, 0.2 * fade
				envDensity = atmosphereOrig.Density
				envColor = atmosphereOrig.Color:Lerp(Color3.fromRGB(255, 206, 130), fade)
				envDecay = atmosphereOrig.Decay:Lerp(Color3.fromRGB(255, 174, 92), fade)
			end
			atmosphere.Haze += (envHaze - atmosphere.Haze) * a2
			atmosphere.Glare += (envGlare - atmosphere.Glare) * a2
			atmosphere.Density += (envDensity - atmosphere.Density) * a2
			atmosphere.Color = atmosphere.Color:Lerp(envColor, a2)
			atmosphere.Decay = atmosphere.Decay:Lerp(envDecay, a2)
		end
		if sunRays and sunRaysOrig then
			local rayTarget = (idx == 7) and 0.17 or ((idx == 8) and 0.085 or ((idx <= 6) and 0.035 or 0.055))
			local spreadTarget = (idx == 7) and 0.2 or 0.12
			sunRays.Enabled = true
			sunRays.Intensity += (rayTarget - sunRays.Intensity) * a2
			sunRays.Spread += (spreadTarget - sunRays.Spread) * a2
		end
		local tc, ts, tt
		if idx <= 6 then
			tc, ts, tt = 0.2, (idx == 6) and -0.34 or -0.2, Color3.fromRGB(200, 218, 255)
		elseif idx == 7 then
			tc, ts, tt = 0.3, 0.18, Color3.fromRGB(255, 232, 170)
		else
			tc, ts, tt = 0.16, 0.06, Color3.fromRGB(255, 243, 214)
		end
		if idx == 10 then tc, ts, tt = 0.08, 0, Color3.fromRGB(255, 251, 226) end
		local tb = idx == 10 and -0.03 or (idx == 8) and -0.14 or ((idx >= 9) and -0.13 or 0)
		cc.Brightness += (tb - cc.Brightness) * a2
		if bloomFx then
			local build = math.clamp(el / 10.05, 0, 1)
			local bloomIntensity, bloomSize, bloomThreshold
			if idx <= 6 then
				bloomIntensity, bloomSize, bloomThreshold = 0.22 + 0.5 * build, 24 + 10 * build, 2.25 - 0.5 * build
			elseif idx == 7 then
				bloomIntensity, bloomSize, bloomThreshold = 0.6, 32, 1.7
			elseif idx == 8 then
				bloomIntensity, bloomSize, bloomThreshold = 0.72, 33, 1.4
			elseif idx == 9 then
				bloomIntensity, bloomSize, bloomThreshold = 0.56, 30, 1.6
			else
				bloomIntensity, bloomSize, bloomThreshold = 0.42, 28, 1.75
			end
			bloomFx.Enabled = true
			bloomFx.Intensity += (bloomIntensity - bloomFx.Intensity) * a2
			bloomFx.Size += (bloomSize - bloomFx.Size) * a2
			bloomFx.Threshold += (bloomThreshold - bloomFx.Threshold) * a2
		end
		cc.Contrast += (tc - cc.Contrast) * a2
		cc.Saturation += (ts - cc.Saturation) * a2
		cc.TintColor = cc.TintColor:Lerp(tt, a2)
		-- fotograma de impacto (como en el anime): un instante en blanco y negro con contraste brutal
		fondoDorado(idx == 10 and el or nil)
		if idx == 10 and not entroDorado then
			entroDorado = true
			for _, d in ipairs(rec.folder:GetDescendants()) do -- focos que quedan del estallido, dentro del cuerpo
				if d:IsA("PointLight") then d.Enabled = false end
			end
			Extras.screenFlash(useForm(char).shift(Color3.fromRGB(255, 248, 190)), 0.35, 0.02, 0.5)
		end
		impacto(el >= 9.92 and el < 10.05 and (el < 9.985 and 1 or 2) or nil)
		if (el >= 10.05 and el < 10.09) or (el >= 18.1 and el < 18.15 and typeof(frozen) ~= "number") then
			cc.Saturation = -1
			cc.Contrast = 1.1
			cc.Brightness = 0.18
			cc.TintColor = Color3.new(1, 1, 1)
		end
		-- contraluz detrás del guerrero (respecto a la cámara) y relleno junto a la cámara; los tirones lo encienden
		local haciaCam = (railPos - root.Position) * Vector3.new(1, 0, 1)
		haciaCam = haciaCam.Magnitude > 0.1 and haciaCam.Unit or face
		contraP.Position = root.Position - haciaCam * 4.5 + cam.CFrame.RightVector * 3 + Vector3.new(0, 3.5, 0)
		rellenoP.Position = root.Position + haciaCam * 6 - cam.CFrame.RightVector * 3 + Vector3.new(0, 1.5, 0)
		local tension = el < 10.05
		tormenta(smooth(el / 2) * (1 - 0.35 * smooth((el - 10.05) / 0.6)), smooth((el - 10.05) / 0.6))
		local golpe = 0
		for _, s in ipairs(SACUDIDAS) do if el > s then golpe += math.exp(-5 * (el - s)) end end
		contra.Color = tension and Color3.new(0.68, 0.8, 1) or useForm(char).main
		contra.Brightness = (tension and (1.6 + 5 * golpe) or 2.2) * (1 - 0.5 * noche)
		relleno.Color = tension and Color3.new(0.8, 0.86, 1) or Color3.new(1, 0.95, 0.82)
		relleno.Brightness = ((tension and 0.35 or idx == 9 and 0.9 or 0.35) + 0.6 * golpe) * (1 - 0.4 * noche)
		if idx == 10 then -- envuelto en luz: el resplandor le muerde los bordes y la espalda queda en penumbra
			contraP.Position = root.Position - haciaCam * 4 + Vector3.new(0, 2.5, 0)
			contra.Brightness, relleno.Brightness = 0, 0 -- casi sin focos: con calidad gráfica baja (celular) atraviesan el cuerpo y lo queman
			if rec.glow and rec.glow.Parent then rec.glow.Enabled = false end
			Lighting.Brightness, Lighting.OutdoorAmbient = 0.35, Color3.new(0.62, 0.6, 0.46) -- sin sol en la espalda: nítido y más oscuro que el fondo
		end
		-- desenfoque de fondo en los primeros planos (cara)
		local closeUp = (idx == 2 or idx == 6 or idx == 9)
		dof.FocusDistance = (cam.CFrame.Position - (root.Position + Vector3.new(0, 1.5, 0))).Magnitude
		dof.InFocusRadius = closeUp and 2 or 40
		dof.FarIntensity += ((closeUp and 0.55 or 0.12) - dof.FarIntensity) * a2
	end)
end

-- Los demás también ven cerrarse el cielo, pero solo si están cerca: entera hasta 70 studs y se va apagando hasta 160.
-- Aquí solo se dice cuánto (atributos TormentaSSJ y TormentaOro); el cielo lo mueve CieloVivo.
local CERCA, LEJOS = 70, 160
local testigos = {}
local function publicarTormenta()
	local fuerza, oro = 0, 0
	for _, v in pairs(testigos) do
		if v[1] > fuerza then fuerza, oro = v[1], v[2] end
	end
	local L = game:GetService("Lighting")
	L:SetAttribute("TormentaSSJ", fuerza > 0.005 and fuerza or nil)
	L:SetAttribute("TormentaOro", fuerza > 0.005 and oro or nil)
end
local function tormentaTestigo(char, root, rec, dur, estallido)
	local t0 = os.clock()
	task.spawn(function()
		while active[char] == rec and root.Parent and os.clock() - t0 < dur do
			local el = os.clock() - t0
			local yo = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
			local d = yo and (yo.Position - root.Position).Magnitude or math.huge
			local cerca = 1 - smooth((d - CERCA) / (LEJOS - CERCA))
			local oro = smooth((el - estallido) / 0.6)
			testigos[char] = {0.85 * cerca * smooth(el / 2) * (1 - 0.35 * oro) * (1 - smooth((el - dur + 2) / 2)), oro}
			publicarTormenta()
			task.wait(0.1)
		end
		testigos[char] = nil
		publicarTormenta()
	end)
end

function Transform.Stop(char)
	local rec = active[char]
	if rec then
		active[char] = nil
		if rec.cinemaStop then pcall(rec.cinemaStop) end
		for _, snd in ipairs({rec.chargeSnd, rec.burstSnd, rec.burstIntroSnd}) do
			if snd and snd.Parent then pcall(function() snd:Stop(); snd:Destroy() end) end
		end
		if rec.glow and rec.glow.Parent then
			pcall(function() rec.glow:Destroy() end)
		end
		if rec.folder and rec.folder.Parent then
			pcall(function() rec.folder:Destroy() end)
		end
	end
end

function Transform.Play(char, root, kind, onFlash)
	local cfg = KINDS[kind] or KINDS.ssj
	local form = useForm(char)
	local color = (kind == "kaioken") and cfg.color() or form.main
	local total = cfg.gather + cfg.hold
	local isMe = (char == player.Character)
	local mult = CFG.PART_MULT or 1

	local folder = Instance.new("Folder")
	folder.Name = "TransformFX_" .. char.Name
	folder.Parent = workspace
	Debris:AddItem(folder, total + 2.5)

	local glow = Instance.new("PointLight")
	glow.Color, glow.Range, glow.Brightness = color, 6, 0
	glow.Parent = root
	TW(glow, {Range = 22, Brightness = cfg.storm and 2.5 - 1.5 * (game:GetService("Lighting"):GetAttribute("Noche") or 0) or 2.5}, cfg.gather, ES.Quad, ED.In)
	Debris:AddItem(glow, total + 0.6)

	-- Audio de carga de ki durante gather
	local chargeSnd = Instance.new("Sound")
	chargeSnd.Name = "TransformGatherSound"
	chargeSnd.SoundId = cfg.gatherSound or "rbxassetid://103129752081716"
	chargeSnd.Volume = cfg.gatherVolume or 0.25
	chargeSnd.PlaybackSpeed = cfg.gatherPitchStart or 0.85
	chargeSnd.RollOffMaxDistance = 160
	chargeSnd.Parent = root
	local playT0 = tick()

	-- Sonidos del estallido: se crean YA (sin sonar) para que carguen durante la carga
	-- y al estallar solo haya que darles Play (antes tardaban ~1 s en cargar y llegaban tarde)
	local burstSnd, burstIntroSnd, boltSnd
	if cfg.gatherSoundLen then
		burstSnd = Instance.new("Sound")
		burstSnd.Name = "TransformBurstSound"
		burstSnd.SoundId = cfg.burstSound
		burstSnd.Volume = cfg.burstVolume or 1.4
		burstSnd.PlaybackSpeed = cfg.burstPitch or 1.0
		burstSnd.RollOffMaxDistance = 260
		burstSnd.Parent = root
		Debris:AddItem(burstSnd, total + 10)
		if cfg.burstIntroSound then
			burstIntroSnd = Instance.new("Sound")
			burstIntroSnd.Name = "TransformScreamIntro"
			burstIntroSnd.SoundId = cfg.burstIntroSound
			burstIntroSnd.Volume = cfg.burstIntroVolume or 0.45
			burstIntroSnd.RollOffMaxDistance = 260
			burstIntroSnd.Parent = root
			Debris:AddItem(burstIntroSnd, total + 10)
		end
		if cfg.boltSound then
			boltSnd = Instance.new("Sound")
			boltSnd.Name = "TransformBoltSound"
			boltSnd.SoundId = cfg.boltSound
			boltSnd.Volume = 1.2
			boltSnd.RollOffMaxDistance = 260
			boltSnd.Parent = root
			Debris:AddItem(boltSnd, total + 10)
		end
	end

	-- Reproduce rayos durante la carga sin reiniciar el audio que queda reservado para el destello.
	local lastBoltSoundAt = -math.huge
	local function playBoltSound()
		if not boltSnd or not boltSnd.Parent then return end
		local now = tick()
		if now - lastBoltSoundAt < 0.7 then return end
		lastBoltSoundAt = now
		local strikeSnd = boltSnd:Clone()
		strikeSnd.Name = "TransformBoltStrike"
		strikeSnd.TimePosition = 0
		strikeSnd.Parent = root
		strikeSnd:Play()
		Debris:AddItem(strikeSnd, 7)
	end

	if cfg.gatherSoundLen then
		-- cinematica: la primera parte debe TERMINAR justo en el estallido. Se espera a que
		-- cargue, se usa su duracion real y, si llega tarde, entra ya en el punto correcto.
		task.spawn(function()
			local waited = 0
			while not chargeSnd.IsLoaded and chargeSnd.Parent and waited < 4 do
				task.wait(0.03)
				waited += 0.03
			end
			if not chargeSnd.Parent then return end
			local len = (chargeSnd.TimeLength > 0) and chargeSnd.TimeLength or cfg.gatherSoundLen
			local wait = cfg.gather - len - (tick() - playT0)
			if wait > 0 then task.wait(wait) end
			if not chargeSnd.Parent then return end
			if wait < 0 and -wait < len then chargeSnd.TimePosition = -wait end
			chargeSnd:Play()
		end)
	else
		chargeSnd:Play()
		TW(chargeSnd, {Volume = 1.25, PlaybackSpeed = cfg.gatherPitchEnd or 1.35}, cfg.gather, ES.Quad, ED.In)
	end

	local rec = {
		folder = folder,
		glow = glow,
		chargeSnd = chargeSnd,
		burstSnd = burstSnd,
		burstIntroSnd = burstIntroSnd,
		root = root,
		isMe = isMe,
		kind = kind,
	}
	active[char] = rec
	if not isMe and cfg.storm then tormentaTestigo(char, root, rec, total, cfg.gather) end

	local floor = groundPos(root, char)

	-- Camara de cinematica (solo la cinematica larga y solo para quien se transforma)
	if CINEMA_CAM and cfg.storm and isMe then
		startCinema(char, root, rec, total)
	end

	-- FASE 1: reunir
	animateBody(char, rec, cfg)
	intake(folder, root, color, cfg.gather)
	rocks(folder, floor, cfg.rocks, cfg.gather, total, (CINEMA_CAM and cfg.storm and isMe) and root.CFrame.LookVector or nil)
	Extras.dustRing(folder, floor, 14)
	gatherWind(folder, floor, color, cfg.gather)
	if cfg.bolts > 0 then
		task.delay(cfg.gather * 0.45, function()
			if root.Parent and active[char] == rec then
				Extras.lightningBolts(folder, root.Position, cfg.bolts, 9, color, CFG.WHITE)
				playBoltSound()
			end
		end)
		task.delay(cfg.gather * 0.8, function()
			if root.Parent and active[char] == rec then
				Extras.lightningBolts(folder, root.Position, cfg.bolts * 2, 12, color, CFG.WHITE)
				playBoltSound()
			end
		end)
	end
	-- Sacudidas: el cuerpo da el tirón y el suelo, el cielo y la luz responden
	if cfg.storm then
		for i, s in ipairs(SACUDIDAS) do
			task.delay(s, function()
				if not (root.Parent and folder.Parent and active[char] == rec) then return end
				useForm(char)
				relampago(folder, root, color)
				if i == 3 then return end
				Extras.lightningBolts(folder, root.Position, 2 + i, 8 + i * 2, color, CFG.WHITE)
				VFX.spawnExpandingRing(folder, floor + Vector3.new(0, 0.2, 0), Vector3.new(0, 1, 0), 0, 9 + i * 5, 0.5, color)
				playBoltSound()
				if isMe then Camera.Shake(0.35, 0.2 + 0.1 * i, 1.3) end
			end)
		end
		for i, t in ipairs({0.8, 1.7, 2.9, 5.1}) do -- el horizonte truena desde el primer plano
			task.delay(t, function()
				if not (root.Parent and folder.Parent and active[char] == rec) then return end
				useForm(char)
				relampago(folder, root, color)
				if i ~= 2 then task.wait(0.09) if folder.Parent then relampago(folder, root, color) end end
				if i == 1 then playBoltSound() end
			end)
		end
		for i, t in ipairs({0.12, 0.4, 0.8}) do -- tras el estallido, tres ondas barren el suelo y caen rayos
			task.delay(cfg.gather + t, function()
				if not (root.Parent and folder.Parent and active[char] == rec) then return end
				useForm(char)
				VFX.spawnExpandingRing(folder, floor + Vector3.new(0, 0.25, 0), Vector3.new(0, 1, 0), 0, 26 + 18 * i, 0.7 + 0.15 * i, color)
				relampago(folder, root, color)
				relampago(folder, root, color)
				if i == 1 then Extras.dustRing(folder, floor, 30) end
			end)
		end
		task.delay(8.4, function() -- hundido: el suelo se raja bajo los pies
			if root.Parent and folder.Parent and active[char] == rec then Extras.groundCracks(folder, floor + Vector3.new(0, 0.1, 0), 11, 9, color) end
		end)
	end
	-- Tormenta de rayos que crece hasta el estallido (solo cinematica)
	if cfg.storm then
		task.spawn(function()
			local t0 = tick()
			local from = cfg.gather * 0.45
			local gap = 1.6
			task.wait(from)
			while root.Parent and active[char] == rec and tick() - t0 < cfg.gather - 0.15 do
				local k = math.clamp((tick() - t0 - from) / (cfg.gather - from), 0, 1)
				useForm(char) -- puede haber otra escena de otro color a la vez
				Extras.lightningBolts(folder, root.Position, 1 + math.floor(k * 3), 8 + 6 * k, color, CFG.WHITE)
				relampago(folder, root, color)
				playBoltSound()
				task.wait(gap * (1 - 0.8 * k) + 0.15)
			end
		end)
	end
	if isMe then
		Camera.Shake(cfg.gather, 0.14 * mult + 0.05, 1.0)
	end

	-- Grito (parte final): entra burstLead s antes del destello para que el pico del HAAA caiga en el estallido
	local screamStarted, introStarted = false, false
	local function scheduleScreamLayer(sound, lead, markStarted)
		if not sound or (lead or 0) <= 0 then return end
		task.spawn(function()
			local waited = 0
			while not sound.IsLoaded and sound.Parent and waited < 4 do
				task.wait(0.03)
				waited += 0.03
			end
			local targetStart = playT0 + cfg.gather - lead
			local remaining = targetStart - tick()
			if remaining > 0 then task.wait(remaining) end
			if not (sound.Parent and active[char] == rec) then return end
			local lateBy = math.max(0, tick() - targetStart)
			local offset = lateBy * sound.PlaybackSpeed
			if offset > 0 and sound.TimeLength > 0 then
				if offset >= sound.TimeLength then return end
				sound.TimePosition = offset
			end
			markStarted()
			sound:Play()
		end)
	end
	scheduleScreamLayer(burstIntroSnd, cfg.burstIntroLead, function() introStarted = true end)
	scheduleScreamLayer(burstSnd, cfg.burstLead, function() screamStarted = true end)

	-- FASE 2: destello
	task.delay(cfg.gather, function()
		if not root.Parent or active[char] ~= rec then
			if chargeSnd and chargeSnd.Parent then pcall(function() chargeSnd:Destroy() end) end
			if burstSnd and burstSnd.Parent then pcall(function() burstSnd:Destroy() end) end
			if burstIntroSnd and burstIntroSnd.Parent then pcall(function() burstIntroSnd:Destroy() end) end
			if boltSnd and boltSnd.Parent then pcall(function() boltSnd:Destroy() end) end
			return
		end
		local attr = (kind == "kaioken") and "Kaioken" or "SSJ"
		if char:GetAttribute(attr) ~= true then
			Transform.Stop(char)
			return
		end
		if chargeSnd and chargeSnd.Parent then
			pcall(function() chargeSnd:Stop(); chargeSnd:Destroy() end)
		end

		-- Audio de estallido / explosión de ki al transformarse
		if not burstSnd then
			burstSnd = Instance.new("Sound")
			burstSnd.Name = "TransformBurstSound"
			burstSnd.SoundId = cfg.burstSound or "rbxassetid://9126102564"
			burstSnd.Volume = cfg.burstVolume or 1.4
			burstSnd.PlaybackSpeed = cfg.burstPitch or 1.0
			burstSnd.RollOffMaxDistance = 260
			burstSnd.Parent = root
		end
		if not screamStarted then burstSnd:Play() end
		Debris:AddItem(burstSnd, cfg.storm and 9 or 3.5)
		if burstIntroSnd then
			if not introStarted then burstIntroSnd:Play() end
			Debris:AddItem(burstIntroSnd, cfg.storm and 9 or 3.5)
		end

		if boltSnd then
			boltSnd:Play()
			Debris:AddItem(boltSnd, 7)
		end

		useForm(char)
		flash(folder, char, root, floor, kind, cfg, color, isMe)
		if not isMe then -- quien está cerca siente el estallido
			local d = (root.Position - workspace.CurrentCamera.CFrame.Position).Magnitude
			if d < 90 then Camera.Shake(0.5, 0.35 * (1 - d / 90), 1.4) end
		end
		if onFlash then pcall(onFlash) end
		TW(glow, {Range = 14, Brightness = 0}, 0.8, ES.Quad, ED.Out)
	end)
end

return Transform