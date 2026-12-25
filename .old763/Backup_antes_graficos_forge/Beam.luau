--[[
====================================================
Kamehameha / Beam.lua  (ModuleScript)
====================================================
El haz estilo DBZ Goku Edition Canon:
- 5 capas concéntricas con contraste real de color (evita el efecto blanco quemado):
  1. Haz_Core (Blanco nuclear nítido, LightEmission 1.0, ancho 2.4)
  2. Haz_Inner (Cian eléctrico brillante, LightEmission 0.5, ancho 5.2)
  3. Haz_Mid (Azul eléctrico DBZ, LightEmission 0.2, ancho 9.5)
  4. Haz_Outer (Azul profundo DBZ, LightEmission 0.05, ancho 15.0)
  5. Haz_Glow (Halo índigo envolvente, LightEmission 0.0, ancho 21.0)
- Ráfaga 3D de partículas de plasma que fluyen a 140 studs/s.
- Onda expansiva terrestre en los pies del lanzador (ShockwaveWave).
- Espiral doble helicoidal de energía (Helix Beams).
- Aros de energía viajando desde las manos hacia el objetivo (Traveling Rings).
- Muzzle flash controlado en las manos (no ciega la pantalla).
]]

local RunService = game:GetService("RunService")
local Workspace   = game:GetService("Workspace")

local Utils = require(script.Parent.Utils)
local VFX   = require(script.Parent.VFX)
local Extras = require(script.Parent.Extras)
local CFG   = require(script.Parent.Config)

local newPart, newBall, addLight, addParticles, createBeamObject, CSQ, NSQ, TW, ES, ED =
	Utils.newPart, Utils.newBall, Utils.addLight, Utils.addParticles, Utils.createBeamObject,
	Utils.CSQ, Utils.NSQ, Utils.TW, Utils.ES, Utils.ED

local Beam = {}

function Beam.Play(origin, hitPos, onHit, character, power)
	power = power or 1
	local DUR = CFG.beamDuration(power)       -- los disparos flojos duran menos...
	local WM  = 0.55 + 0.45 * power           -- ...y son más delgados
	Extras.setPower(power)
	local folder = Instance.new("Folder")
	folder.Name  = "KiBeam"
	folder.Parent = Workspace

	local mult = CFG.LOW_END and 0.35 or 1.0
	-- El haz nace en el punto medio de las dos manos (donde estaba la esfera)
	local base = origin
	if character then base = Utils.getHandPos(character) end
	local direction = (hitPos - base).Unit
	local handPos = base + direction * 1.4

	-- Aura corporal envolvente durante el disparo
	if character and CFG.BODY_AURA_SPHERE_ENABLED then
		VFX.spawnBodyAuraSphere(folder, character, DUR)
	end

	-- Onda expansiva terrestre al momento del lanzamiento
	VFX.spawnShockwaveWave(folder, handPos)

	-- Estallido de lanzamiento: anillos hacia adelante, onda de aire,
	-- grietas en el suelo y cabeza de energía que viaja con el haz
	Extras.launchBurst(folder, handPos, direction)
	Extras.groundCracks(folder, Vector3.new(origin.X, origin.Y - 2.8, origin.Z), 24, 14)
	Extras.beamHead(folder, handPos, hitPos, 0.28, DUR, 1.4 * WM)
	Extras.beamSparks(folder, handPos, hitPos, DUR)
	-- Volumen real del haz: tubo 3D sólido + bandas que viajan + hilos ondulantes
	Extras.beamTube(folder, handPos, hitPos, DUR)
	Extras.beamStreaks(folder, handPos, hitPos, DUR)
	-- Surco de polvo y rocas siguiendo el avance del haz por el suelo
	Extras.beamGroundTrail(folder, handPos, hitPos, 0.28, {folder, character})
	-- Resplandor en mano y punta + destrucción continua donde pega el haz
	Extras.beamFlares(folder, handPos, hitPos, DUR)
	Extras.skidDust(folder, base, -direction, {folder, character})
	Extras.beamImpactLoop(folder, hitPos, DUR)

	-- Cintas helicoidales espirales
	if CFG.HELIX_BEAMS_ENABLED then
		VFX.spawnHelixBeams(folder, handPos, hitPos, DUR)
	end

	-- Soporte para Mesh 3D personalizado desde Blender (si está activo)
	if CFG.USE_CUSTOM_MESH and CFG.CUSTOM_MESH_ID ~= "" then
		local beamDist = (hitPos - handPos).Magnitude
		local meshPart = newPart(Vector3.new(CFG.BEAM_RADIUS * 2, CFG.BEAM_RADIUS * 2, beamDist), CFG.WHITE, 0, handPos, folder)
		meshPart.Material = Enum.Material.Neon
		meshPart.CFrame = CFrame.lookAt(handPos, hitPos) * CFrame.new(0, 0, -beamDist * 0.5)

		local specMesh = Instance.new("SpecialMesh")
		specMesh.MeshType = Enum.MeshType.FileMesh
		specMesh.MeshId = CFG.CUSTOM_MESH_ID
		specMesh.Scale = Vector3.new(CFG.BEAM_RADIUS, CFG.BEAM_RADIUS, beamDist)
		specMesh.Parent = meshPart
	end

	-- ── 5 Capas de Haz con Contraste Canon DBZ ──
	local BW = (CFG.BEAM_WIDTH_SCALE or 1.35) * WM
	local baseCoreWidth  = 2.4 * BW
	local baseInnerWidth = 5.2 * BW
	local baseMidWidth   = 7.0 * BW
	local baseOuterWidth = 9.5 * BW
	local baseGlowWidth  = 12.5 * BW

	local partOrigin = newPart(Vector3.new(0.5,0.5,0.5), CFG.WHITE, 1, handPos, folder)
	partOrigin.CFrame = CFrame.lookAt(handPos, hitPos)

	local partEnd    = newPart(Vector3.new(0.5,0.5,0.5), CFG.WHITE, 1, hitPos, folder)
	partEnd.CFrame = CFrame.lookAt(hitPos, hitPos + direction)

	-- ── Ráfaga 3D de Plasma en movimiento a lo largo del haz (Volumen 3D) ──
	local streamEmitter = addParticles(partOrigin, {
		Color        = CSQ(0,CFG.WHITE, 0.25,CFG.CYAN, 0.70,CFG.BLUE, 1,CFG.BLUE2),
		Size         = NSQ(0,2.5, 0.3,5.0, 0.8,3.8, 1,0),
		Transparency = NSQ(0,0.0, 0.3,0.18, 0.8,0.45, 1,1),
		Lifetime     = NumberRange.new(0.3, 0.55),
		Rate         = 140 * mult,
		Speed        = NumberRange.new(120, 180),
		SpreadAngle  = Vector2.new(3, 3),
		LightEmission= 0.6,
		Orientation  = Enum.ParticleOrientation.VelocityParallel,
		EmissionDirection = Enum.NormalId.Front, -- a lo largo del haz (antes salía de costado)
		Texture      = CFG.PARTICLE_FLARE_TEXTURE or "rbxassetid://258122325",
	})

	-- 1. Núcleo central blanco puro (Haz_Core) — Nítido y fino
	local beamCore = createBeamObject(partOrigin, partEnd, folder, CFG.USE_BEAM_TEXTURES and CFG.BEAM_CORE_TEXTURE or "", 6, 8)
	beamCore.Color         = CSQ(0,CFG.WHITE, 0.5,CFG.WHITE, 1,CFG.WHITE)
	beamCore.Width0        = baseCoreWidth
	beamCore.Width1        = baseCoreWidth
	beamCore.LightEmission = 1.0

	-- 2. Capa intermedia blanco/cian (Haz_Inner)
	local partO_Inn = newPart(Vector3.new(0.5,0.5,0.5), CFG.WHITE, 1, handPos, folder)
	partO_Inn.CFrame = partOrigin.CFrame
	local partE_Inn = newPart(Vector3.new(0.5,0.5,0.5), CFG.WHITE, 1, hitPos, folder)
	partE_Inn.CFrame = partEnd.CFrame
	local beamInner = createBeamObject(partO_Inn, partE_Inn, folder, CFG.USE_BEAM_TEXTURES and CFG.BEAM_CORE_TEXTURE or "", 5, 10)
	beamInner.Color        = CSQ(0,CFG.WHITE, 0.35,CFG.CYAN, 1,CFG.CYAN)
	beamInner.Width0       = baseInnerWidth
	beamInner.Width1       = baseInnerWidth
	beamInner.LightEmission= 0.9
	beamInner.Transparency = NSQ(0,0.08, 0.5,0.05, 1,0.08)

	-- 3. Cuerpo de plasma cian/azul (Haz_Mid) — Contraste rico sin quemar a blanco
	local partO2 = newPart(Vector3.new(0.5,0.5,0.5), CFG.CYAN, 1, handPos, folder)
	partO2.CFrame = partOrigin.CFrame
	local partE2 = newPart(Vector3.new(0.5,0.5,0.5), CFG.CYAN, 1, hitPos, folder)
	partE2.CFrame = partEnd.CFrame
	local beamMid = createBeamObject(partO2, partE2, folder, CFG.USE_BEAM_TEXTURES and CFG.BEAM_MID_TEXTURE or "", 4, 12)
	beamMid.Color         = CSQ(0,Color3.fromRGB(150,235,255), 1,Color3.fromRGB(60,190,255))
	beamMid.Width0        = baseMidWidth
	beamMid.Width1        = baseMidWidth
	beamMid.LightEmission = 0.9
	beamMid.Transparency  = NSQ(0,0.30, 0.5,0.22, 1,0.30)

	-- 4. Resplandor exterior azul DBZ (Haz_Outer) — Color azul profundo visible
	local partO3 = newPart(Vector3.new(0.5,0.5,0.5), CFG.BLUE, 1, handPos, folder)
	partO3.CFrame = partOrigin.CFrame
	local partE3 = newPart(Vector3.new(0.5,0.5,0.5), CFG.BLUE, 1, hitPos, folder)
	partE3.CFrame = partEnd.CFrame
	local beamOuter = createBeamObject(partO3, partE3, folder, CFG.USE_BEAM_TEXTURES and CFG.BEAM_OUTER_TEXTURE or "", 2.5, 16)
	beamOuter.Color        = CSQ(0,Color3.fromRGB(70,175,255), 1,Color3.fromRGB(40,140,255))
	beamOuter.Width0       = baseOuterWidth
	beamOuter.Width1       = baseOuterWidth
	beamOuter.LightEmission= 0.85
	beamOuter.Transparency = NSQ(0,0.68, 0.5,0.62, 1,0.68)

	-- 5. Halo difuso exterior (Haz_Glow) — Azul índigo envolvente
	local partO4 = newPart(Vector3.new(0.5,0.5,0.5), CFG.BLUE2, 1, handPos, folder)
	partO4.CFrame = partOrigin.CFrame
	local partE4 = newPart(Vector3.new(0.5,0.5,0.5), CFG.BLUE2, 1, hitPos, folder)
	partE4.CFrame = partEnd.CFrame
	local beamGlow = createBeamObject(partO4, partE4, folder, CFG.USE_BEAM_TEXTURES and CFG.BEAM_OUTER_TEXTURE or "", 1.8, 20)
	beamGlow.Color        = CSQ(0,Color3.fromRGB(90,170,255), 1,Color3.fromRGB(60,130,255))
	beamGlow.Width0       = baseGlowWidth
	beamGlow.Width1       = baseGlowWidth
	beamGlow.LightEmission= 0.9
	beamGlow.Transparency = NSQ(0,0.9, 0.5,0.86, 1,0.9)

	-- Capas extra de transición: suavizan el borde del haz (de blanco a azul claro, cada vez más transparentes)
	local extraLayers = {}
	do
		local defs = {
			{w = 3.2,  col = Color3.fromRGB(235,252,255), tr = 0.10, em = 1.0},
			{w = 5.0,  col = Color3.fromRGB(170,240,255), tr = 0.30, em = 0.9},
			{w = 8.0,  col = Color3.fromRGB(110,205,255), tr = 0.58, em = 0.8},
			{w = 11.0, col = Color3.fromRGB(80,170,255),  tr = 0.78, em = 0.7},
			{w = 15.0, col = Color3.fromRGB(100,160,255), tr = 0.92, em = 0.6},
		}
		for _, d in ipairs(defs) do
			local b = Instance.new("Beam")
			b.Attachment0    = beamCore.Attachment0
			b.Attachment1    = beamCore.Attachment1
			b.FaceCamera     = true
			b.LightEmission  = d.em
			b.LightInfluence = 0
			b.Segments       = 20
			b.Color          = ColorSequence.new(d.col)
			b.Transparency   = NumberSequence.new(d.tr)
			b.Width0         = d.w * BW
			b.Width1         = d.w * BW
			b.Parent         = folder
			extraLayers[#extraLayers + 1] = {beam = b, w = d.w * BW}
		end
	end

	-- Muzzle flash en las manos (Luz controlada para no quemar al personaje)
	local muzzleCore = newBall(1.0, CFG.WHITE, 0.35, handPos, folder)
	local muzzleGlow = newBall(1.8, CFG.CYAN, 0.6, handPos, folder)
	addLight(muzzleCore, 1.2, 12, CFG.GLOW)
	VFX.spawnFlareBurst(folder, handPos, 2.6, 0.4, CFG.CYAN)
	addParticles(muzzleCore, {
		Color        = CSQ(0,CFG.WHITE, 0.3,CFG.CYAN, 0.7,CFG.BLUE, 1,CFG.BLUE2),
		Size         = NSQ(0,0.9, 0.3,0.5, 0.7,0.25, 1,0),
		Transparency = NSQ(0,0.05, 0.5,0.3, 1,1),
		Lifetime     = NumberRange.new(0.18, 0.50),
		Rate         = 85 * mult,
		Speed        = NumberRange.new(6, 22),
		SpreadAngle  = Vector2.new(75, 75),
		LightEmission= 0.6,
	})

	local midPos   = origin + direction * ((hitPos-origin).Magnitude * 0.5)
	local midLight = newPart(Vector3.new(0.5,0.5,0.5), CFG.CYAN, 1, midPos, folder)
	addLight(midLight, 2.5, 40, CFG.GLOW)

	-- Punto de impacto anticipado con luz y partículas
	local impPart = newBall(CFG.BEAM_RADIUS, CFG.WHITE, 0.2, hitPos, folder)
	addLight(impPart, 4, 28, CFG.GLOW)
	addParticles(impPart, {
		Color        = CSQ(0,CFG.WHITE, 0.4,CFG.CYAN, 1,CFG.BLUE),
		Size         = NSQ(0,1.2, 0.4,0.6, 1,0),
		Transparency = NSQ(0,0.1, 0.5,0.4, 1,1),
		Lifetime     = NumberRange.new(0.2, 0.6),
		Rate         = 60 * mult,
		Speed        = NumberRange.new(8, 25),
		SpreadAngle  = Vector2.new(0, 360),
		LightEmission= 0.8,
	})

	-- Anillos de energía viajando a lo largo del rayo
	local NUM_R   = CFG.LOW_END and 4 or 8
	local ringInt = DUR / NUM_R
	local travelT = DUR * 0.45
	for i = 0, NUM_R-1 do
		VFX.spawnTravelingRing(folder, handPos, hitPos, direction, i * ringInt, travelT)
	end

	-- El haz CRECE desde las manos hasta el objetivo (no aparece de golpe)
	do
		local growEnds = {partEnd, partE_Inn, partE2, partE3, partE4}
		for _, e in ipairs(growEnds) do e.Position = handPos end
		local growT0 = tick()
		local growConn
		growConn = RunService.Heartbeat:Connect(function()
			local t = math.clamp((tick() - growT0) / 0.28, 0, 1)
			local et = 1 - (1 - t) ^ 3
			local p = handPos:Lerp(hitPos, et)
			for _, e in ipairs(growEnds) do
				if e.Parent then e.Position = p end
			end
			if t >= 1 then growConn:Disconnect() end
		end)
	end

	-- Bucle Heartbeat: pulsación orgánica viva en todas las capas
	local pulseT = 0
	local pConn
	pConn = RunService.Heartbeat:Connect(function(dt)
		pulseT = pulseT + dt
		-- El haz se HINCHA al salir: arranca fino, se pasa un poco y se asienta
		local sw = math.clamp(pulseT / 0.35, 0, 1)
		local swell = 0.35 + 0.65 * (1 + 2.7 * (sw - 1) ^ 3 + 1.7 * (sw - 1) ^ 2)
		if not (folder and folder.Parent) then
			if pConn then pConn:Disconnect() end
			return
		end

		local p = (math.noise(pulseT * 9.5, 1.0, 0.0) * 0.7
			+ math.noise(pulseT * 22, 4.0, 0.0) * 0.3) * 0.08

		if beamCore.Parent then
			beamCore.Width0 = baseCoreWidth * swell * (1 + p)
			beamCore.Width1 = baseCoreWidth * swell * (1 + p)
		end
		if beamInner.Parent then
			beamInner.Width0 = baseInnerWidth * swell * (1 + p*0.8)
			beamInner.Width1 = baseInnerWidth * swell * (1 + p*0.8)
		end
		if beamMid.Parent then
			beamMid.Width0 = baseMidWidth * swell * (1 + p*0.65)
			beamMid.Width1 = baseMidWidth * swell * (1 + p*0.65)
		end
		if beamOuter.Parent then
			beamOuter.Width0 = baseOuterWidth * swell * (1 + p*0.45)
			beamOuter.Width1 = baseOuterWidth * swell * (1 + p*0.45)
			local wob = math.noise(pulseT * 2.8, 8.0, 0.0) * 3.0
			beamOuter.CurveSize0 = wob
			beamOuter.CurveSize1 = -wob
		end
		if beamGlow.Parent then
			beamGlow.Width0 = baseGlowWidth * swell * (1 + p*0.30)
			beamGlow.Width1 = baseGlowWidth * swell * (1 + p*0.30)
		end
		for i, L in ipairs(extraLayers) do
			if L.beam.Parent then
				local wv = L.w * swell * (1 + p * (0.9 - i * 0.12))
				L.beam.Width0 = wv
				L.beam.Width1 = wv
			end
		end
	end)

	VFX.spawnArcLoop(folder, handPos, hitPos, direction)

	-- Fase de disipación previa al impacto
	task.delay(DUR - 0.40, function()
		pConn:Disconnect()
		if beamCore.Parent  then TW(beamCore,  {Width0=0.01,Width1=0.01}, 0.28, ES.Sine, ED.In) end
		if beamInner.Parent then TW(beamInner, {Width0=0.01,Width1=0.01}, 0.32, ES.Sine, ED.In) end
		if beamMid.Parent   then TW(beamMid,   {Width0=0.01,Width1=0.01}, 0.36, ES.Sine, ED.In) end
		if beamOuter.Parent then TW(beamOuter, {Width0=0.01,Width1=0.01}, 0.40, ES.Sine, ED.In) end
		if beamGlow.Parent  then TW(beamGlow,  {Width0=0.01,Width1=0.01}, 0.42, ES.Sine, ED.In) end
		for _, L in ipairs(extraLayers) do
			if L.beam.Parent then TW(L.beam, {Width0=0.01,Width1=0.01}, 0.34, ES.Sine, ED.In) end
		end
		if muzzleCore.Parent then TW(muzzleCore, {Transparency=1, Size=Vector3.new(0.01,0.01,0.01)}, 0.2) end
		if muzzleGlow.Parent then TW(muzzleGlow, {Transparency=1, Size=Vector3.new(0.01,0.01,0.01)}, 0.25) end
	end)

	task.delay(DUR, function()
		pcall(function() folder:Destroy() end)
		if onHit then task.spawn(function() onHit(hitPos) end) end
	end)

	return folder
end

return Beam
