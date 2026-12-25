--[[
====================================================
Kamehameha / Charge.lua  (ModuleScript)
====================================================
Animación de carga estilo DBZ Goku Edition:
- Esfera de Ki multicapa (núcleo blanco puro + plasma cian + halos de resonancia).
- 24 rayos 3D de estrella distribuidos esféricamente (horizontales, inclinados y diagonales).
- Compresión de energía previa al disparo y flash cegador.
- Partículas de absorción hacia el núcleo.
- 3 orbitadores de plasma con estelas (trails).
- Rocas flotantes que se elevan y caen con física simulada.
- Polvo terrestre y aura corporal envolvente.
]]

local RunService = game:GetService("RunService")
local Workspace   = game:GetService("Workspace")
local Debris      = game:GetService("Debris")

local Utils = require(script.Parent.Utils)
local VFX   = require(script.Parent.VFX)
local Extras = require(script.Parent.Extras)
local CFG   = require(script.Parent.Config)

local newPart, newBall, addLight, addParticles, CSQ, NSQ, getHandPos =
	Utils.newPart, Utils.newBall, Utils.addLight, Utils.addParticles,
	Utils.CSQ, Utils.NSQ, Utils.getHandPos

local Charge = {}

-- Sílabas KA - ME - HA - ME: pulsos de energía en estos puntos de la carga (0..1).
-- (El "HAAA!" final es el disparo.)
local BEATS = CFG.CHARGE_BEATS or {0.12, 0.34, 0.56, 0.78} -- momentos (0-1 de la carga) de KA, ME, HA, ME
local onBeatHook
function Charge.SetBeatHandler(fn) onBeatHook = fn end
local onMaxHook
function Charge.SetMaxHandler(fn) onMaxHook = fn end
local onTierHook
function Charge.SetTierHandler(fn) onTierHook = fn end -- fn(character, nivel 1..3) al pasar 25 / 50 / 75 %

-- 24 rayos 3D canon DBZ (distribución esférica: horizontales, inclinados y diagonales)
local RAY_CONFIGS = {
	-- Elevación (deg), Azimut (deg), Longitud Relativa, Grosor Relativo, Es Principal
	{  0,   0, 1.20, 1.2, true},
	{  0,  45, 0.85, 0.9, false},
	{  0,  90, 1.15, 1.1, true},
	{  0, 135, 0.80, 0.9, false},
	{  0, 180, 1.20, 1.2, true},
	{  0, 225, 0.82, 0.9, false},
	{  0, 270, 1.10, 1.1, true},
	{  0, 315, 0.78, 0.8, false},

	{ 22,  18, 0.95, 1.0, false},
	{ 45,  72, 0.80, 1.1, true},
	{ 15, 148, 0.90, 0.9, false},
	{ 60, 220, 0.65, 0.8, false},
	{ 35, 295, 0.85, 1.0, true},
	{ 78, 105, 0.55, 0.7, false},
	{ 28, 255, 0.75, 0.9, false},

	{-20,  52, 0.90, 1.0, false},
	{-42, 118, 0.72, 1.1, true},
	{-28, 188, 0.85, 0.9, false},
	{-58, 262, 0.60, 0.8, false},
	{-32, 332, 0.88, 1.0, true},

	{ 10,  65, 0.70, 0.8, true},
	{-15, 185, 0.65, 0.8, false},
	{ 68,  38, 0.50, 0.7, false},
	{-65, 268, 0.45, 0.6, false},
}

function Charge.Play(character, onFinish)
	local root = character:FindFirstChild("HumanoidRootPart")
	if not root then return end

	local folder = Instance.new("Folder")
	folder.Name  = "KiCharge"
	folder.Parent = Workspace

	local mult = CFG.LOW_END and 0.35 or CFG.PART_MULT
	local p0   = getHandPos(character)

	-- ── Esfera de Ki Multicapa ──
	local orb         = newBall(0.05, CFG.WHITE, 0, p0, folder)    -- Núcleo brillante
	local innerPlasma = newBall(0.07, CFG.CYAN,  0.22, p0, folder)  -- Plasma interno
	local halo        = newBall(0.10, CFG.BLUE,  0.50, p0, folder)  -- Halo medio
	local halo2       = newBall(0.16, CFG.GLOW,  0.78, p0, folder)  -- Resplandor externo
	local orbL        = addLight(orb, 0, 10, CFG.GLOW)

	-- Destello suave interno que gira (le da volumen a la esfera)
	local coreFlare = addParticles(orb, {
		Color        = CSQ(0,CFG.WHITE, 0.5,CFG.CYAN, 1,CFG.BLUE),
		Size         = NSQ(0,1, 1,1),
		Transparency = NSQ(0,0.55, 0.5,0.7, 1,1),
		Lifetime     = NumberRange.new(0.25, 0.25),
		Rate         = 14,
		Speed        = NumberRange.new(0, 0),
		RotSpeed     = NumberRange.new(-120, 120),
		LightEmission= 1,
		Texture      = CFG.PARTICLE_FLARE_TEXTURE or "rbxassetid://258122325",
	})

	-- Destello en cada mano + hilo de energía mano -> esfera
	local handGlows = {}
	for _, hp in ipairs({
		character:FindFirstChild("RightHand") or character:FindFirstChild("Right Arm"),
		character:FindFirstChild("LeftHand")  or character:FindFirstChild("Left Arm"),
		}) do
		local g = newBall(0.25, CFG.CYAN, 0.45, Utils.handPoint(hp), folder)
		addLight(g, 2, 9, CFG.GLOW)
		local aH = Instance.new("Attachment"); aH.Parent = g
		local aO = Instance.new("Attachment"); aO.Parent = orb
		local w = Instance.new("Beam")
		w.Attachment0    = aH
		w.Attachment1    = aO
		w.Color          = CSQ(0,CFG.WHITE, 0.5,CFG.CYAN, 1,CFG.BLUE)
		w.Transparency   = NSQ(0,0.25, 1,0.55)
		w.LightEmission  = 1
		w.LightInfluence = 0
		w.FaceCamera     = true
		w.Segments       = 12
		w.Width0         = 0.2
		w.Width1         = 0.05
		w.Parent         = folder
		handGlows[#handGlows+1] = {part = g, src = hp, beam = w}
	end

	-- Hilo de energía entre palmas si el rig es R15
	local handTether
	do
		local leftHand  = character:FindFirstChild("LeftHand")
		local rightHand = character:FindFirstChild("RightHand")
		if leftHand and rightHand then
			local aR = Instance.new("Attachment"); aR.Parent = rightHand
			local aL = Instance.new("Attachment"); aL.Parent = leftHand
			handTether = Instance.new("Beam")
			handTether.Attachment0    = aR
			handTether.Attachment1    = aL
			handTether.Width0         = 0.04
			handTether.Width1         = 0.04
			handTether.Color          = CSQ(0,CFG.WHITE, 0.5,CFG.CYAN, 1,CFG.BLUE)
			handTether.Transparency   = NSQ(0,1, 1,1)
			handTether.LightEmission  = 1
			handTether.LightInfluence = 0
			handTether.FaceCamera     = true
			handTether.Parent         = rightHand
			Debris:AddItem(aR, CFG.CHARGE_TIME + 1)
			Debris:AddItem(aL, CFG.CHARGE_TIME + 1)
			Debris:AddItem(handTether, CFG.CHARGE_TIME + 1)
		end
	end

	-- Polvo y ki que se desprenden del suelo bajo los pies
	local hum = character:FindFirstChildOfClass("Humanoid")
	-- Altura del suelo: raycast hacia abajo (R6 tiene HipHeight 0 y la fórmula fallaba)
	local rp = RaycastParams.new()
	rp.FilterType = Enum.RaycastFilterType.Exclude
	rp.FilterDescendantsInstances = {character, folder}
	local groundHit = Workspace:Raycast(root.Position, Vector3.new(0, -15, 0), rp)
	local footY = groundHit and groundHit.Position.Y
		or (root.Position.Y - ((hum and hum.HipHeight or 2) + (root.Size.Y/2)))
	local footPart = newPart(Vector3.new(0.1,0.1,0.1), CFG.CYAN, 1,
		Vector3.new(root.Position.X, footY, root.Position.Z), folder)
	local dustEmitter = addParticles(footPart, {
		Color        = CSQ(0,CFG.WHITE, 0.4,CFG.CYAN, 1,CFG.BLUE),
		Size         = NSQ(0,0.08, 0.4,0.45, 1,0),
		Transparency = NSQ(0,0.30, 0.6,0.40, 1,1),
		Lifetime     = NumberRange.new(0.6, 1.2),
		Rate         = 0,
		Speed        = NumberRange.new(2, 5),
		Acceleration = Vector3.new(0, 8, 0),
		SpreadAngle  = Vector2.new(40, 40),
		Shape        = Enum.ParticleEmitterShape.Disc,
		ShapeStyle   = Enum.ParticleEmitterShapeStyle.Surface,
		ShapeInOut   = Enum.ParticleEmitterShapeInOut.Outward,
	})

	-- Aura del personaje envolvente
	local auraPart = newPart(Vector3.new(2.2,2.2,2.2), CFG.CYAN, 1, root.Position, folder)
	local auraEmitter = addParticles(auraPart, {
		Color        = CSQ(0,CFG.WHITE, 0.3,CFG.CYAN, 0.7,CFG.BLUE, 1,CFG.BLUE2),
		Size         = NSQ(0,0.06, 0.5,1.5, 1,0),
		Transparency = NSQ(0,0.50, 0.5,0.60, 1,1),
		Lifetime     = NumberRange.new(0.6, 1.2),
		Rate         = 0,
		Speed        = NumberRange.new(2, 5),
		Acceleration = Vector3.new(0, 6, 0),
		SpreadAngle  = Vector2.new(180, 180),
		Shape        = Enum.ParticleEmitterShape.Cylinder,
		LightEmission= 1,
	})

	-- Orbitadores con trail
	local orbiterDefs = {
		{radius = 5.0, speed = 2.2, color = CFG.CYAN,  phase = 0},
		{radius = 4.2, speed = -2.8, color = CFG.WHITE, phase = math.pi * 0.66},
		{radius = 6.4, speed = 1.6, color = CFG.BLUE,  phase = math.pi * 1.33},
	}
	local orbiters = {}
	for _, def in ipairs(orbiterDefs) do
		local o = newBall(0.12, def.color, 0.15, p0, folder)
		local a0 = Instance.new("Attachment"); a0.Position = Vector3.new(0, 0.2, 0); a0.Parent = o
		local a1 = Instance.new("Attachment"); a1.Position = Vector3.new(0, -0.2, 0); a1.Parent = o
		local trail = Instance.new("Trail")
		trail.Attachment0   = a0
		trail.Attachment1   = a1
		trail.Color         = CSQ(0,CFG.WHITE, 0.5,def.color, 1,CFG.BLUE)
		trail.Transparency  = NSQ(0,0.15, 1,1)
		trail.Lifetime      = 0.35
		trail.WidthScale    = NSQ(0,1, 1,0)
		trail.LightEmission = 1
		trail.Parent        = o
		def.part = o
		orbiters[#orbiters+1] = def
	end

	-- Partículas de absorción hacia el centro del Ki
	local absorb = newBall(4.5, CFG.CYAN, 1, p0, folder)
	addParticles(absorb, {
		Color        = CSQ(0,CFG.CYAN, 1,CFG.WHITE),
		Size         = NSQ(0,0.22, 1,0.02),
		Transparency = NSQ(0,0.4, 0.8,0.1, 1,1),
		Lifetime     = NumberRange.new(0.5, 0.5),
		Rate         = 30 * mult,
		Speed        = NumberRange.new(6, 10),
		Shape        = Enum.ParticleEmitterShape.Sphere,
		ShapeStyle   = Enum.ParticleEmitterShapeStyle.Surface,
		ShapeInOut   = Enum.ParticleEmitterShapeInOut.Inward,
		SpreadAngle  = Vector2.new(180, 180),
		LightEmission= 1,
	})

	-- Rocas flotantes que se elevan
	local NUM_ROCKS = CFG.LOW_END and 4 or 8
	local rocks = {}
	local function getP() return getHandPos(character) end
	for i = 1, NUM_ROCKS do
		local _, update, drop = VFX.spawnFloatingRock(
			folder, getP,
			1.3 + math.random()*1.2,
			(math.random() < 0.5 and 1 or -1) * (0.6 + math.random()*0.8),
			(i / NUM_ROCKS) * math.pi * 2,
			1.5 + math.random()*2.8)
		rocks[i] = {update = update, drop = drop}
	end

	VFX.spawnOrbArcLoop(folder, getP, function() return orb.Size.X / 2 end)

	-- Espiral de ki que se absorbe hacia la esfera + grietas en el suelo
	Extras.chargeSwirl(folder, getP)
	Extras.chargeGroundRing(folder, root, footY)
	Extras.chargeWind(folder, root, footY)
	task.delay(0.5, function()
		if folder.Parent then Extras.groundCracks(folder, Vector3.new(root.Position.X, footY, root.Position.Z), 8, 8) end
	end)
	task.delay(1.8, function()
		if folder.Parent then Extras.groundCracks(folder, Vector3.new(root.Position.X, footY, root.Position.Z), 14, 12) end
	end)

	-- ── 24 Rayos 3D de Estrella estilo DBZ ──
	local rays = {}
	for i, cfg in ipairs(RAY_CONFIGS) do
		local elvDeg, azmDeg, lenM, widM, isMain = cfg[1], cfg[2], cfg[3], cfg[4], cfg[5]
		local col = isMain and CFG.WHITE or CFG.CYAN
		local r = newPart(Vector3.new(0.06, 0.06, 0.01), col, 0.05, nil, folder)
		if isMain then addLight(r, 0.4, 8, CFG.GLOW) end
		rays[i] = {
			part = r,
			angle = math.rad(azmDeg),
			elev = math.rad(elvDeg),
			isMain = isMain,
			lenM = lenM,
			widthM = widM,
			freq = 2.2 + (i % 6) * 0.4,
		}
	end

	local t0   = tick()
	local done = false
	local kick, beatIdx, tierIdx = 0, 1, 1
	local conn

	local lastPos, lastOrbR = getHandPos(character), 0.1
	local maxReached = false

	-- Cierra la carga (disparo): destello final, rocas que caen y apagado del núcleo.
	-- Se llama sola al llegar al 100% de "carga completa" no: ahora la llama Main
	-- cuando el servidor confirma el disparo (a cualquier nivel de carga).
	local finish
	finish = function()
		if done then return end
		done = true
		if conn then conn:Disconnect() end
		local pos, orbR = lastPos, lastOrbR
		VFX.spawnFlareBurst(folder, pos, orbR * 5.0, 0.45, CFG.WHITE)
		Extras.lightningBolts(folder, pos, 8, 9)
		VFX.spawnExpandingRing(folder, footPart.Position, Vector3.new(0,1,0), 0, 16, 0.55, CFG.CYAN)
		for _, rk in ipairs(rocks) do rk.drop() end
		local fallT0 = tick()
		local fallConn
		fallConn = RunService.Heartbeat:Connect(function(fdt)
			for _, rk in ipairs(rocks) do rk.update(fdt) end
			if tick() - fallT0 > 1.2 then fallConn:Disconnect() end
		end)
		-- A los 0.25 s se apaga el "núcleo" (esfera, rayos, órbitas, luces);
		-- el resto (destello final, aro, rocas cayendo) sigue hasta que Main
		-- destruya la carpeta.
		task.delay(0.25, function()
			if not folder.Parent then return end
			for _, pt in ipairs({orb, innerPlasma, halo, halo2}) do pt.Transparency = 1 end
			for _, rd in ipairs(rays) do rd.part.Transparency = 1 end
			for _, def in ipairs(orbiters) do def.part.Transparency = 1 end
			for _, hg in ipairs(handGlows) do hg.part.Transparency = 1 end
			for _, d in ipairs(folder:GetDescendants()) do
				if d:IsA("PointLight") or d:IsA("Trail") or d:IsA("ParticleEmitter") or d:IsA("Beam") then
					d.Enabled = false
				end
			end
		end)
		if onFinish then task.spawn(function() onFinish(folder, pos) end) end
	end

	conn = RunService.Heartbeat:Connect(function(dt)
		if done then return end
		if not character.Parent then
			done = true; conn:Disconnect(); pcall(function() folder:Destroy() end)
			return
		end
		local el = tick() - t0
		local t  = math.min(el / CFG.CHARGE_TIME, 1)
		local tp = t ^ 0.65

		local pos = getHandPos(character)

		-- Cambio de nivel de potencia (25 / 50 / 75 %): onda y destello cada vez más grandes
		if tierIdx <= 3 and t >= tierIdx * 0.25 then
			local ti = tierIdx
			tierIdx = tierIdx + 1
			VFX.spawnFlareBurst(folder, pos, 2 + ti * 0.5, 0.35, ti == 3 and CFG.WHITE or CFG.CYAN)
			VFX.spawnExpandingRing(folder, pos, Vector3.new(0, 1, 0), 0, 8 + ti * 5, 0.55, CFG.GLOW)
			if onTierHook then task.spawn(onTierHook, character, ti) end
		end

		-- Pulso de sílaba: destello, aro frontal, rayos y "golpe" de la esfera
		if beatIdx <= #BEATS and t >= BEATS[beatIdx] then
			local bi = beatIdx
			beatIdx = beatIdx + 1
			kick = 1
			VFX.spawnFlareBurst(folder, pos, 1.2 + bi * 0.25, 0.25, CFG.WHITE)
			VFX.spawnExpandingRing(folder, pos, root.CFrame.LookVector, 0, 5 + bi * 2.5, 0.4, CFG.CYAN)
			Extras.lightningBolts(folder, pos, 3 + bi, 5 + bi)
			if onBeatHook then task.spawn(onBeatHook, character, bi) end
		end
		kick = math.max(0, kick - dt * 3.5)

		-- Respiración orgánica multicapa con math.noise
		local pMg = 0.12 + t * 0.12
		local n1  = math.noise(el * 3.4, 0.0, 0.0)
		local n2  = math.noise(el * 7.5, 5.5, 0.0) * 0.5
		local pls = (n1 + n2) * pMg * t
		local orbR = (0.06 + (CFG.KI_RADIUS_MAX - 0.06) * tp) * (1 + pls)
		orbR = orbR * (1 + 0.3 * kick)

		orb.Size         = Vector3.new(orbR*2, orbR*2, orbR*2)
		local plasR = orbR * (1.35 + math.noise(el*2.2, 20.0, 0.0)*0.12)
		local haloR = orbR * (2.10 + math.noise(el*1.7, 40.0, 0.0)*0.20)
		local halo2R= orbR * (2.70 + math.noise(el*1.2, 60.0, 0.0)*0.28)
		innerPlasma.Size = Vector3.new(plasR, plasR, plasR)
		halo.Size        = Vector3.new(haloR, haloR, haloR)
		halo2.Size       = Vector3.new(halo2R, halo2R, halo2R)

		coreFlare.Size = NSQ(0, orbR*4.2, 1, orbR*5.2)
		for gi, hg in ipairs(handGlows) do
			if hg.src.Parent then
				hg.part.Position = Utils.handPoint(hg.src)
				local gs = 0.45 + tp * 0.9
				hg.part.Size = Vector3.new(gs, gs, gs)
				hg.beam.Width0 = 0.18 + tp * 0.7
				hg.beam.Width1 = 0.05 + tp * 0.25
				hg.beam.CurveSize0 = math.noise(el * 5, gi * 7.0, 0) * 1.4
				hg.beam.CurveSize1 = math.noise(el * 5, gi * 7.0 + 3, 0) * 0.8
			end
		end
		orb.Position         = pos
		innerPlasma.Position = pos
		halo.Position        = pos
		halo2.Position       = pos
		absorb.Position      = pos
		absorb.Size          = Vector3.new(orbR*8, orbR*8, orbR*8)

		for i, def in ipairs(orbiters) do
			local wob    = 1 + math.noise(el * 1.4, i*11.0, 0.0) * 0.30
			local ang    = def.phase + el * def.speed
			def.part.Size = Vector3.new(orbR*0.28, orbR*0.28, orbR*0.28)
			def.part.Position = pos + Vector3.new(
				math.cos(ang) * (1.0 + orbR * def.radius * 0.5),
				math.noise(el * 1.1, i*22.0, 0.0) * orbR * 1.4,
				math.sin(ang) * (1.0 + orbR * def.radius * 0.5))
		end

		orbL.Brightness = 0.8 + tp * 2.0
		orbL.Range      = 5 + tp * 8

		if handTether then
			local w = 0.03 + tp * 0.20
			handTether.Width0 = w
			handTether.Width1 = w
			handTether.Transparency = NSQ(0, 1 - tp*0.80, 1, 1 - tp*0.80)
		end

		footPart.Position = Vector3.new(root.Position.X, footY, root.Position.Z)
		dustEmitter.Rate  = 18 * mult * t

		auraPart.Position = root.Position
		auraEmitter.Rate  = 30 * mult * t

		for _, rk in ipairs(rocks) do rk.update(dt) end

		-- Actualización de los 24 rayos 3D
		for i, rd in ipairs(rays) do
			local seed = i * 19.3
			local angN = math.noise(el * rd.freq * 0.38, seed, 0.0) * 0.45
			local elvN = math.noise(el * rd.freq * 0.30, seed + 3.1, 0.0) * 0.22
			local lenN = math.noise(el * rd.freq * 0.55, seed + 6.2, 0.0)

			local ang = rd.angle + el*(0.58 + i*0.06) + angN
			local elv = rd.elev + elvN
			local rL  = rd.lenM * CFG.RAY_LEN_MAX * tp * (1 + lenN*0.55*t)
			rL = math.max(rL, 0.05)
			local rW = rd.isMain and math.max(0.065 - tp*0.025, 0.024) or math.max(0.045 - tp*0.018, 0.018)
			rW = rW * rd.widthM * (1 + orbR * 0.6) * 0.7
			local d3 = Vector3.new(math.cos(ang)*math.cos(elv), math.sin(elv), math.sin(ang)*math.cos(elv))
			rd.part.Size   = Vector3.new(rW, rW, rL)
			rd.part.CFrame = CFrame.lookAt(pos + d3*(rL*0.5), pos)
			local flk = 0.80 + math.noise(el * 4.5, seed + 9.0, 0.0) * 0.42
			rd.part.Color = rd.isMain and Color3.new(flk, flk, 1) or Color3.new(0.35*flk+tp*0.45, 0.82*flk+tp*0.18, 1)
			rd.part.Transparency = math.max(0.15, 0.4 - tp*0.2)
		end

		lastPos, lastOrbR = pos, orbR

		-- Carga al MÁXIMO: destello y aviso. Se queda cargada (crepitando) hasta que
		-- sueltes la tecla o el servidor dispare solo.
		if t >= 1 and not maxReached then
			maxReached = true
			VFX.spawnFlareBurst(folder, pos, orbR * 4.0, 0.4, CFG.WHITE)
			VFX.spawnExpandingRing(folder, pos, root.CFrame.LookVector, 0, 14, 0.5, CFG.WHITE)
			Extras.lightningBolts(folder, pos, 10, 10)
			kick = 1.2
			if onMaxHook then task.spawn(onMaxHook, character) end
		end
		if maxReached and math.random() < dt * 6 then
			Extras.lightningBolts(folder, pos, 2, 7)
		end
	end)

	return folder, finish
end

return Charge
