--[[
====================================================
Kamehameha / Genki.lua  (ModuleScript)  — NUEVO
====================================================
Todo lo visual de la Genki Dama:

  Genki.Charge(character, chargeTime, startFrac) -> handle
      Brazos arriba, esfera gigante que crece sobre la cabeza y
      energía que llega volando desde todos lados.
  handle.throw(hitPos, travel, onHit)
      Lanza la esfera hasta hitPos en `travel` segundos y llama
      a onHit(pos) al llegar.
  handle.cancel()
      Deshace todo (si el servidor rechaza o el jugador muere).
  Genki.Explode(pos, power)
      Explosión gigante.
]]

local RunService   = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local Debris       = game:GetService("Debris")
local Workspace    = game:GetService("Workspace")

local CFG    = require(script.Parent.Config)
local VFX    = require(script.Parent.VFX)
local Extras = require(script.Parent.Extras)
local Impact = require(script.Parent.Impact)
local Poses  = require(script.Parent.Poses)
local Utils  = require(script.Parent.Utils)
local GenkiFinal = require(script.Parent.GenkiFinal)
local NSQ, CSQ = Utils.NSQ, Utils.CSQ

local Genki = {}

local A, rad = CFrame.Angles, math.rad
local mult = CFG.MULT -- sigue al modo de gráficos
local ES, ED = Enum.EasingStyle, Enum.EasingDirection

local function TW(obj, props, t, sty, dir)
	local tw = TweenService:Create(obj, TweenInfo.new(t, sty or ES.Quad, dir or ED.Out), props)
	tw:Play()
	return tw
end

local function newBall(parent, size, color, transparency)
	local p = Instance.new("Part")
	p.Shape = Enum.PartType.Ball
	p.Material = Enum.Material.Neon
	p.Color = color
	p.Transparency = transparency
	p.Size = Vector3.new(size, size, size)
	p.Anchored = true
	p.CanCollide, p.CanQuery, p.CanTouch = false, false, false
	p.CastShadow = false
	p.Parent = parent
	return p
end

local function joint(character, partName, jointName)
	local p = character:FindFirstChild(partName)
	return p and p:FindFirstChild(jointName)
end

local function getArms(character)
	return {
		rShoulder = joint(character, "RightUpperArm", "RightShoulder"),
		lShoulder = joint(character, "LeftUpperArm",  "LeftShoulder"),
		rElbow    = joint(character, "RightLowerArm", "RightElbow"),
		lElbow    = joint(character, "LeftLowerArm",  "LeftElbow"),
		waist     = joint(character, "UpperTorso", "Waist"),
		neck      = joint(character, "Head", "Neck"),
		lHip      = joint(character, "LeftUpperLeg",  "LeftHip"),
		rHip      = joint(character, "RightUpperLeg", "RightHip"),
		lKnee     = joint(character, "LeftLowerLeg",  "LeftKnee"),
		rKnee     = joint(character, "RightLowerLeg", "RightKnee"),
	}
end

local function flareEmitter(parent)
	local e = Instance.new("ParticleEmitter")
	e.Texture = CFG.PARTICLE_FLARE_TEXTURE or "rbxasset://textures/particles/sparkles_main.dds"
	e.LightEmission = 1
	e.LightInfluence = 0
	e.Parent = parent
	return e
end

function Genki.Charge(character, chargeTime, startFrac)
	local root = character:FindFirstChild("HumanoidRootPart")
	if not root then return nil end

	local folder = Instance.new("Folder")
	folder.Name = "GenkiDama_" .. character.Name
	folder.Parent = Workspace

	local halo  = newBall(folder, 1, CFG.GLOW, 1) -- solo lleva el resplandor (partículas)
	local outer = newBall(folder, 1, CFG.BLUE, 1)
	local mid   = newBall(folder, 1, CFG.CYAN, 1)
	local core  = newBall(folder, 1, CFG.WHITE, 1)
	local orbFx = Utils.energyOrb(core, Color3.fromRGB(0, 95, 255), Color3.fromRGB(150, 235, 255)) -- lo que se ve: la esfera dibujada

	local light = Instance.new("PointLight")
	light.Color = Color3.fromRGB(190, 212, 255)
	light.Range = 30
	light.Brightness = 0.8
	light.Parent = core

	-- partículas que entran hacia la esfera
	local inward = flareEmitter(outer)
	inward.Color = ColorSequence.new(CFG.WHITE, CFG.CYAN)
	inward.Size = NumberSequence.new({NumberSequenceKeypoint.new(0, 1.8), NumberSequenceKeypoint.new(1, 0)})
	inward.Transparency = NumberSequence.new({NumberSequenceKeypoint.new(0, 0.2), NumberSequenceKeypoint.new(1, 1)})
	inward.Lifetime = NumberRange.new(0.7, 1.2)
	inward.Speed = NumberRange.new(4, 9)
	inward.Shape = Enum.ParticleEmitterShape.Sphere
	inward.ShapeInOut = Enum.ParticleEmitterShapeInOut.Inward
	inward.ShapeStyle = Enum.ParticleEmitterShapeStyle.Surface
	inward.Rate = 0

	-- chispas que salen de la esfera
	local sparks = flareEmitter(core)
	sparks.Color = ColorSequence.new(CFG.WHITE, CFG.CYAN)
	sparks.Size = NumberSequence.new({NumberSequenceKeypoint.new(0, 0.9), NumberSequenceKeypoint.new(1, 0)})
	sparks.Transparency = NumberSequence.new({NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(1, 1)})
	sparks.Lifetime = NumberRange.new(0.5, 1.0)
	sparks.Speed = NumberRange.new(10, 22)
	sparks.SpreadAngle = Vector2.new(180, 180)
	sparks.Rate = 0

	-- resplandor suave alrededor (sin borde, a diferencia de una bola transparente)
	local glow = Utils.addParticles(halo, {
		Texture = "rbxasset://textures/particles/smoke_main.dds", Color = ColorSequence.new(CFG.CYAN), Transparency = NSQ(0, 1, 0.5, 0.78, 1, 1),
		Lifetime = NumberRange.new(0.6), Speed = NumberRange.new(0), Rotation = NumberRange.new(0, 360), LightEmission = 1, LockedToPart = true, ZOffset = -2, Rate = 9,
	})
	-- nubes de energía que se arremolinan por la superficie
	local swirl = Utils.addParticles(outer, {
		Texture = CFG.TEX.SMOKE, FlipbookLayout = Enum.ParticleFlipbookLayout.Grid2x2, FlipbookMode = Enum.ParticleFlipbookMode.Random,
		Color = CSQ(0, CFG.WHITE, 0.5, CFG.CYAN, 1, CFG.BLUE), Transparency = NSQ(0, 1, 0.3, 0.45, 0.7, 0.6, 1, 1), Lifetime = NumberRange.new(0.8, 1.3),
		Speed = NumberRange.new(0), Rotation = NumberRange.new(0, 360), RotSpeed = NumberRange.new(-150, 150), LightEmission = 0.55, LockedToPart = true,
		Shape = Enum.ParticleEmitterShape.Sphere, ShapeStyle = Enum.ParticleEmitterShapeStyle.Surface, Rate = 0, -- el plasma ya va dibujado en la esfera
	})
	-- dos anillos de energía que giran alrededor
	local rings = {}
	for i = 1, 2 do
		rings[i] = Utils.sheet(CFG.TEX.RING, root.Position, Vector3.yAxis, 1, i == 1 and CFG.WHITE or CFG.CYAN, folder, 1.6)
	end
	local lastR = 0

	local handle = {folder = folder, state = "CHARGE"}
	local t0 = tick() - (startFrac or 0) * chargeTime
	local hum = character:FindFirstChildOfClass("Humanoid")
	local isR6 = hum ~= nil and hum.RigType == Enum.HumanoidRigType.R6
	local arms = isR6 and Poses.jointsR6(character) or getArms(character)
	local unclaim = Poses.claim(character)
	local weight = 0
	local R = CFG.genkiSphereRadiusAt(0) -- radio real de la bola (studs)
	local streamAcc, liveStreams = 0, 0
	local throwT0, throwArgs, restoreDone

	local function setSphere(center, radius, pulse)
		local d = radius * 2 -- diámetro
		core.Size  = Vector3.one * d * 0.55 * pulse
		mid.Size   = Vector3.one * d * 0.8 * pulse
		outer.Size = Vector3.one * d
		halo.Size  = Vector3.one * d * 1.55
		orbFx.resize(d * (0.5 + 0.5 * pulse))
		local cf = CFrame.new(center)
		core.CFrame, mid.CFrame, outer.CFrame, halo.CFrame = cf, cf, cf, cf
		light.Range = 20 + radius * 4
		local now = os.clock()
		for i, ring in ipairs(rings) do
			local w = d * (1.55 + 0.25 * i)
			ring.Size = Vector3.new(w, 0.05, w)
			ring.CFrame = cf * A(rad(i == 1 and 24 or -38), now * (i == 1 and 1.6 or -1.2), 0) * A(rad(14), 0, 0)
		end
		if math.abs(radius - lastR) > 0.15 then
			lastR = radius
			glow.Size = NumberSequence.new(d * 2.3)
			swirl.Size = NSQ(0, radius * 0.3, 0.5, radius * 0.62, 1, radius * 0.5)
			swirl.ZOffset = radius * 0.3
		end
	end

	local function center(radius)
		return root.Position + Vector3.new(0, 3.2 + radius, 0)
	end

	-- energía que llega volando desde todas partes
	local function spawnStream(c)
		if liveStreams > 45 then return end
		local ang = math.random() * math.pi * 2
		local dist = R + 22 + math.random() * 30
		local h = (math.random() - 0.3) * (40 + R)
		local from = c + Vector3.new(math.cos(ang) * dist, h, math.sin(ang) * dist)
		local cam = Workspace.CurrentCamera
		if cam and (cam.CFrame.Position - from).Magnitude < 45 then return end -- pegadas a la cámara tapan la vista
		local orb = newBall(folder, (0.22 + math.random() * 0.25) * (1 + R / 26), CFG.CYAN, 1)
		orb.Position = from
		local tr0, tr1 = Instance.new("Attachment"), Instance.new("Attachment")
		tr0.Position, tr1.Position = Vector3.new(0, orb.Size.Y / 2, 0), Vector3.new(0, -orb.Size.Y / 2, 0)
		tr0.Parent, tr1.Parent = orb, orb
		local trail = Instance.new("Trail")
		trail.Attachment0, trail.Attachment1 = tr0, tr1
		trail.Lifetime = 0.6
		trail.FaceCamera = true
		trail.LightEmission, trail.LightInfluence = 1, 0
		trail.Color = ColorSequence.new(CFG.WHITE, CFG.CYAN)
		trail.Transparency = NumberSequence.new(0.2, 1)
		trail.WidthScale = NumberSequence.new(1, 0)
		trail.Parent = orb
		local dur = 0.8 + math.random() * 0.5
		liveStreams = liveStreams + 1
		TW(orb, {Position = c, Size = Vector3.one * 0.2}, dur, ES.Quad, ED.In)
		task.delay(dur, function()
			liveStreams = liveStreams - 1
			if orb.Parent then orb:Destroy() end
		end)
	end

	local conn
	local function destroyAll(delay)
		task.delay(delay or 0, function()
			if folder.Parent then folder:Destroy() end
		end)
	end

	-- pose de brazos
	-- `cur` guarda nuestra pose; se mezcla sobre la animación con `weight`
	-- (el Animator reescribe Transform cada frame, no se puede lerpear desde ahí)
	local cur = {}
	for name in pairs(arms) do cur[name] = CFrame.new() end
	local function applyPose(dt, mode, el)
		local trem = math.noise(el * 20, 3, 0) * 0.03
		local targets
		if mode == "UP" then
			targets = {
				-- signos calibrados (ver Poses.lua): hombro Z+ derecho = afuera, cintura X+ = atrás, cuello X+ = arriba
				rShoulder = A(rad(168), 0, rad(14) + trem),
				lShoulder = A(rad(168), 0, rad(-14) - trem),
				rElbow    = A(rad(12), 0, 0),
				lElbow    = A(rad(12), 0, 0),
				waist     = A(rad(10), 0, 0),
				neck      = A(rad(28), 0, 0),
				lHip      = A(rad(10), 0, rad(-6)),
				rHip      = A(rad(10), 0, rad(6)),
				lKnee     = A(rad(-18), 0, 0),
				rKnee     = A(rad(-18), 0, 0),
			}
		elseif mode == "THROW" then
			targets = {
				rShoulder = A(rad(105), 0, rad(-6)),
				lShoulder = A(rad(105), 0, rad(6)),
				rElbow    = A(rad(6), 0, 0),
				lElbow    = A(rad(6), 0, 0),
				waist     = A(rad(-24), 0, 0),
				neck      = A(rad(18), 0, 0),
				lHip      = A(rad(30), 0, rad(-6)),
				rHip      = A(rad(-18), 0, rad(6)),
				lKnee     = A(rad(-40), 0, 0),
				rKnee     = A(rad(-24), 0, 0),
			}
		end
		if targets then
			if isR6 then targets = Poses.toR6(targets, arms) end
			local a = math.clamp(dt * (mode == "THROW" and 22 or 7), 0, 1)
			for name, cf in pairs(targets) do
				if cur[name] then cur[name] = cur[name]:Lerp(cf, a) end
			end
		elseif weight <= 0.02 then -- RESTORE
			restoreDone = true
		end
		for name, j in pairs(arms) do
			j.Transform = j.Transform:Lerp(cur[name], weight)
		end
	end

	conn = RunService.Heartbeat:Connect(function(dt)
		if not character.Parent or not root.Parent then
			conn:Disconnect()
			unclaim()
			destroyAll(0)
			return
		end
		local now = tick()
		local el = now - t0

		if handle.state == "CHARGE" then
			weight = math.min(weight + dt * 4, 1)
			local t = math.clamp(el / chargeTime, 0, 1)
			R = CFG.genkiSphereRadiusAt(t)
			local pulse = 1 + 0.05 * math.sin(el * 9) + math.noise(el * 5, 1, 0) * 0.05
			local c = center(R)
			setSphere(c, R, pulse)
			inward.Rate = (20 + 60 * t) * mult
			sparks.Rate = (6 + 40 * t) * mult
			-- las partículas crecen con la bola para que no se pierdan en una esfera colosal
			local ps = 1 + R / 6
			inward.Size = NumberSequence.new({NumberSequenceKeypoint.new(0, 1.1 * ps), NumberSequenceKeypoint.new(1, 0)})
			inward.Speed = NumberRange.new(4 + R * 0.3, 9 + R * 0.6)
			sparks.Size = NumberSequence.new({NumberSequenceKeypoint.new(0, 0.9 * ps), NumberSequenceKeypoint.new(1, 0)})
			sparks.Speed = NumberRange.new(10 + R, 22 + R * 2)
			streamAcc = streamAcc + dt * (3 + 14 * t) * mult
			while streamAcc >= 1 do
				streamAcc = streamAcc - 1
				spawnStream(c)
			end
			applyPose(dt, "UP", el)
			handle.radius = R

		elseif handle.state == "THROW" then
			local a = (now - throwT0) / throwArgs.travel
			if a >= 1 then
				handle.state = "RESTORE"
				inward.Rate, sparks.Rate = 0, 0
				destroyAll(0.05)
				if throwArgs.onHit then task.spawn(throwArgs.onHit, throwArgs.hitPos) end
			else
				local p = a ^ 1.25 -- arranca lenta y acelera
				local pos = throwArgs.start:Lerp(throwArgs.hitPos, p)
				setSphere(pos, R, 1 + 0.05 * math.sin(el * 12))
				inward.Rate = 0
				sparks.Rate = 90 * mult
			end
			-- el pose de lanzamiento dura un instante y vuelve a neutro
			if now - throwT0 < 0.7 then
				applyPose(dt, "THROW", el)
			else
				weight = math.max(weight - dt * 3, 0)
				applyPose(dt, "RESTORE", el)
			end

		elseif handle.state == "RESTORE" then
			weight = math.max(weight - dt * 3, 0)
			applyPose(dt, "RESTORE", el)
			if restoreDone then
				conn:Disconnect()
				unclaim()
			end
		end
	end)

	function handle.throw(hitPos, travel, onHit)
		if handle.state ~= "CHARGE" then return end
		handle.state = "THROW"
		throwT0 = tick()
		throwArgs = {hitPos = hitPos, travel = math.max(travel, 0.3), onHit = onHit, start = center(R)}
		weight = 1
		-- estela de la bola en vuelo
		local a0, a1 = Instance.new("Attachment"), Instance.new("Attachment")
		a0.Position, a1.Position = Vector3.new(0, R, 0), Vector3.new(0, -R, 0)
		a0.Parent, a1.Parent = outer, outer
		local trail = Instance.new("Trail")
		trail.Attachment0, trail.Attachment1 = a0, a1
		trail.Lifetime = 0.9
		trail.FaceCamera = true
		trail.LightEmission, trail.LightInfluence = 1, 0
		trail.Color = ColorSequence.new(CFG.WHITE, CFG.BLUE)
		trail.Transparency = NumberSequence.new(0.3, 1)
		trail.WidthScale = NumberSequence.new(1, 0)
		trail.Parent = outer
	end

	function handle.cancel()
		if handle.state == "CANCELLED" then return end
		handle.state = "RESTORE"
		inward.Rate, sparks.Rate = 0, 0
		-- la esfera se desvanece
		glow.Enabled, swirl.Enabled = false, false
		orbFx.fade(0.4)
		for _, b in ipairs({halo, outer, mid, core}) do
			TW(b, {Transparency = 1}, 0.4)
		end
		for _, ring in ipairs(rings) do ring:Destroy() end
		table.clear(rings)
		destroyAll(0.5)
	end

	return handle
end

-- ═════ Explosión gigante ═════
local function onWater(pos)
	local rp = RaycastParams.new()
	rp.FilterType = Enum.RaycastFilterType.Include
	rp.FilterDescendantsInstances = {Workspace.Terrain, Workspace:FindFirstChild("Oceano", true)}
	local hit = Workspace:Raycast(pos + Vector3.new(0, 1.5, 0), Vector3.new(0, -10, 0), rp)
	return hit ~= nil and (hit.Material == Enum.Material.Water or hit.Instance.Name == "Mar")
end
function Genki.Explode(pos, power)
	power = power or 1
	GenkiFinal.Play(pos, power, CFG.genkiRadius(power), onWater(pos)) -- la esfera se comprime y luego revienta
	task.delay(GenkiFinal.IMPLOSION, Genki.Burst, pos, power, onWater(pos))
end
function Genki.Burst(pos, power, water)
	local folder = Instance.new("Folder")
	folder.Name = "GenkiBoom"
	folder.Parent = Workspace
	Debris:AddItem(folder, 7)

	local R = CFG.genkiRadius(power)

	local b1 = newBall(folder, 3, CFG.WHITE, 1)
	b1.Position = pos
	local boom = Utils.energyOrb(b1, Color3.fromRGB(0, 110, 255), Color3.fromRGB(170, 240, 255)) -- la esfera revienta hacia fuera
	boom.resize(6)
	task.spawn(function()
		local t0, faded = os.clock(), false
		while folder.Parent do
			local a = math.min((os.clock() - t0) / 0.9, 1)
			boom.resize(6 + (R * (water and 1.1 or 2) - 6) * (1 - (1 - a) ^ 3))
			if a > 0.3 and not faded then
				faded = true
				boom.fade(0.6)
			end
			if a >= 1 then boom.gui:Destroy() break end
			RunService.Heartbeat:Wait()
		end
	end)

	local b2 = newBall(folder, 3, CFG.CYAN, 0)
	b2.Material = Enum.Material.ForceField -- onda con borde brillante
	b2.Position = pos
	TW(b2, {Size = Vector3.one * R * 2.7, Transparency = 1}, 1.6, ES.Quad, ED.Out)

	local light = Instance.new("PointLight")
	light.Color = CFG.CYAN
	light.Range = 60
	light.Brightness = 5
	light.Parent = b1
	TW(light, {Brightness = 0, Range = 120}, 1.4)

	Extras.hitStar(folder, pos + Vector3.new(0, R * 0.2, 0), R * 2.6, CFG.CYAN, 0.45)
	for i = 1, water and 0 or 4 do
		VFX.spawnExpandingRing(folder, pos, Vector3.new(0, 1, 0), i * 0.12, R * (0.7 + 0.3 * i), 0.9, i % 2 == 0 and CFG.WHITE or CFG.CYAN)
	end
	if not water then -- en el mar no hay polvo, grietas ni rocas: lo pone AguaKi
		Extras.dustRing(folder, pos, R * 0.9)
		Extras.lightPillar(folder, pos, 1 + 2.2 * power ^ 1.5)
		Extras.smokeCloud(folder, pos, math.min(R * 0.5, 34), CFG.CYAN)
		Extras.groundCracks(folder, pos, R * 0.9, math.floor(8 + 20 * power))
		Extras.debris(folder, pos, math.floor(8 + 20 * power), 60 + 70 * power)
	end

	local cam = Workspace.CurrentCamera
	if cam and (cam.CFrame.Position - pos).Magnitude < 350 then
		Extras.screenFlash(CFG.WHITE, 0.35 + 0.3 * power, 0.04, 0.4 + 0.35 * power)
	end
	Impact.Play(pos, power, water and R * 0.5 or R) -- misma explosión base, con el radio de la Genki Dama
end

return Genki
