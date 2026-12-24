--[[
====================================================
Kamehameha / Charge.lua  (ModuleScript)
====================================================
Animación de carga estilo DBZ Goku Edition:
- Esfera de Ki multicapa (núcleo blanco puro + plasma cian + halos de resonancia).
- Energía dibujada que hierve alrededor de la esfera y destellos en estrella (SpecialFX.orbSkin).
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
local SpecialFX = require(script.Parent.SpecialFX)
local CFG   = require(script.Parent.Config)

local newPart, newBall, addLight, addParticles, CSQ, NSQ, getHandPos =
	Utils.newPart, Utils.newBall, Utils.addLight, Utils.addParticles,
	Utils.CSQ, Utils.NSQ, Utils.getHandPos

-- La bola vive en el cuenco de las palmas: un poco más allá de las muñecas, siempre pegada a las dos manos
local function centro(character)
	local p = getHandPos(character)
	local a, b = character:FindFirstChild("Right Arm"), character:FindFirstChild("Left Arm")
	if not (a and b and character:FindFirstChild("CuerpoRightArm")) then return p end
	local d = -(a.CFrame.UpVector + b.CFrame.UpVector)
	return d.Magnitude > 0.1 and p + d.Unit * a.Size.Y * 0.08 or p
end

-- Los rayos de luz de Goku al cargar: cinco haces rectos, largos y finos, casi blancos con el borde azul,
-- que salen disparados de la esfera uno tras otro y giran juntos (dos más al llegar al máximo), con otros tenues detrás.
-- Donde tocan el suelo dejan una mancha de luz que barre. Al disparar se meten de golpe en la esfera.
-- Giran de cara a la cámara para leerse desde cualquier lado.
local function rayosGiratorios(folder, CFG, esc, character)
	local ancla = newPart(Vector3.one * 0.1, CFG.CYAN, 1, Vector3.zero, folder)
	ancla.CanQuery, ancla.CanTouch = false, false
	local centroA = Instance.new("Attachment")
	centroA.Parent = ancla
	local function haz(punta, textura, color, tr, emision, z)
		local b = Instance.new("Beam")
		b.Attachment0, b.Attachment1 = centroA, punta
		b.Texture, b.TextureMode, b.TextureSpeed = textura, Enum.TextureMode.Stretch, 0
		b.Color, b.Transparency = color, tr
		b.LightEmission, b.LightInfluence, b.Brightness, b.ZOffset = emision, 0, 1.5, z
		b.FaceCamera, b.Segments, b.Width0, b.Width1 = true, 10, 0, 0
		b.Parent = folder
		return b
	end
	local claro = CFG.CYAN:Lerp(CFG.WHITE, 0.82)
	-- ángulos desiguales, como en el anime: nunca una estrella perfecta
	local lista = {}
	for i, grados in ipairs({28, 112, 174, 226, 317, 70, 271}) do
		local punta = Instance.new("Attachment")
		punta.Parent = ancla
		lista[i] = {
			punta = punta, ang = math.rad(grados + math.random(-9, 9)), fondo = (math.random() - 0.5) * 0.6,
			nace = i > 5 and 0.95 or 0.03 + ((i * 2) % 5) * 0.03, ancho = 0.8 + math.random() * 0.4, s = i * 7.3,
			brillo = haz(punta, CFG.TEX.COLUMN, ColorSequence.new(CFG.CYAN, CFG.BLUE), NSQ(0, 0.35, 0.6, 0.5, 1, 1), 1, 0),
			nucleo = haz(punta, "", ColorSequence.new(CFG.WHITE, claro), NSQ(0, 0, 0.8, 0.08, 1, 1), 0.6, 0.1),
		}
	end
	-- la luz que deja cada rayo al tocar algo
	local toca = RaycastParams.new()
	toca.FilterType = Enum.RaycastFilterType.Exclude
	toca.FilterDescendantsInstances = {character, folder}
	if not CFG.LOW_END then
		for i = 1, 5 do
			local a = Instance.new("Attachment")
			a.Parent = ancla
			lista[i].toque = a
			lista[i].mancha = addParticles(a, {
				Texture = Utils.GLOW, Color = CSQ(0, CFG.WHITE, 0.4, CFG.CYAN, 1, CFG.BLUE), Size = NSQ(0, 2.4 * esc, 1, 1.2 * esc), Transparency = NSQ(0, 0.45, 0.5, 0.7, 1, 1),
				Lifetime = NumberRange.new(0.3, 0.45), Rate = 22, Speed = NumberRange.new(0.02), SpreadAngle = Vector2.zero, EmissionDirection = Enum.NormalId.Top,
				Orientation = Enum.ParticleOrientation.VelocityPerpendicular, LightEmission = 1, LightInfluence = 0, ZOffset = 0.1, Enabled = false, -- acostada sobre lo que toca
			})
		end
	end
	-- rayos tenues de fondo
	local fondo = {}
	for i = 1, CFG.LOW_END and 2 or 4 do
		local punta = Instance.new("Attachment")
		punta.Parent = ancla
		fondo[i] = {punta = punta, ang = (i + math.random() * 0.6) / 4 * math.pi * 2, s = i * 5.1,
			b = haz(punta, CFG.TEX.COLUMN, ColorSequence.new(CFG.CYAN, CFG.BLUE), NSQ(0, 0.72, 0.6, 0.82, 1, 1), 1, -0.3)}
	end
	local giro, giroFondo = math.random() * 6, 0
	local function mover(pos, t, kick, el, dt)
		giro += dt * (0.8 + 1.1 * t + 3.2 * kick) -- cada sílaba les da un acelerón
		giroFondo -= dt * (1.3 + 1.6 * t)
		local cam = Workspace.CurrentCamera
		local mira = cam and cam.CFrame.Position or pos + Vector3.zAxis
		if (mira - pos).Magnitude > 0.5 then ancla.CFrame = CFrame.lookAt(pos, mira) * CFrame.Angles(0, 0, giro) end
		for _, r in ipairs(lista) do
			local sale = math.clamp((t - r.nace) / 0.04, 0, 1)
			sale = 1 - (1 - sale) ^ 3
			r.sale = sale
			local tiembla = 1 + 0.16 * math.noise(el * 11, r.s) + 0.3 * kick
			r.punta.Position = Vector3.new(math.cos(r.ang), math.sin(r.ang), r.fondo).Unit * (22 + 20 * t) * sale * esc
			local w = (0.45 + 0.4 * t) * r.ancho * tiembla * sale * esc
			r.nucleo.Width0, r.nucleo.Width1 = w * 0.16, w
			r.brillo.Width0, r.brillo.Width1 = w * 1, w * 3.6
			if r.toque then
				local hasta = r.punta.WorldPosition - pos
				local h = sale > 0.5 and Workspace:Raycast(pos, hasta * 0.8, toca)
				if h then r.toque.WorldCFrame = CFrame.new(h.Position + h.Normal * 0.12) * CFrame.fromRotationBetweenVectors(Vector3.yAxis, h.Normal) end
				r.mancha.Enabled = h and h.Distance > 1.5 * esc or false
			end
		end
		for _, r in ipairs(fondo) do
			local sale = math.clamp((t - 0.12) / 0.15, 0, 1)
			local a = r.ang + giroFondo
			r.punta.Position = Vector3.new(math.cos(a), math.sin(a), 0.12).Unit * 34 * sale * esc
			local w = (1.5 + 2.2 * t) * (1 + 0.35 * math.noise(el * 1.7, r.s)) * sale * esc
			r.b.Width0, r.b.Width1 = w * 0.12, w
		end
	end
	local function cerrar()
		-- se meten en la esfera justo antes del golpe de los brazos
		local ES, ED = Enum.EasingStyle.Quad, Enum.EasingDirection.In
		for _, r in ipairs(lista) do
			if r.mancha then r.mancha.Enabled = false end
			Utils.TW(r.punta, {Position = r.punta.Position * 0.02}, 0.14, ES, ED)
			for _, b in ipairs({r.nucleo, r.brillo}) do Utils.TW(b, {Width0 = b.Width1 * 0.6, Width1 = 0}, 0.14, ES, ED) end
		end
		for _, r in ipairs(fondo) do Utils.TW(r.b, {Width0 = 0, Width1 = 0}, 0.12) end
	end
	return mover, cerrar
end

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

function Charge.Play(character, onFinish)
	local CFG = Utils.kiFor(character)
	local root = character:FindFirstChild("HumanoidRootPart")
	if not root then return end
	local esc = character:GetAttribute("KiEscala") or 1 -- los gigantes lanzan ki gigante

	local folder = Instance.new("Folder")
	folder.Name  = "KiCharge"
	Utils.passKi(character, folder)
	folder.Parent = Workspace

	local mult = CFG.LOW_END and 0.35 or CFG.PART_MULT
	local p0   = centro(character)

	-- ── Esfera de Ki Multicapa ──
	local orb         = newBall(0.05, CFG.WHITE, 1, p0, folder)    -- Núcleo brillante
	local innerPlasma = newBall(0.07, CFG.CYAN,  1, p0, folder)  -- Plasma interno
	local halo        = newBall(0.10, CFG.BLUE,  1, p0, folder)  -- Halo medio
	local halo2       = newBall(0.16, CFG.GLOW,  1, p0, folder)  -- Resplandor externo
	local orbFx       = Utils.energyOrb(orb, CFG.BLUE, CFG.CYAN:Lerp(CFG.WHITE, 0.4)) -- lo que se ve: la esfera dibujada
	local orbL        = addLight(orb, 0, 10, CFG.GLOW)

	-- Destello suave interno que gira (le da volumen a la esfera)
	local coreFlare = addParticles(orb, {
		Color        = CSQ(0,CFG.WHITE, 0.5,CFG.CYAN, 1,CFG.BLUE),
		Size         = NSQ(0,1, 1,1),
		Transparency = NSQ(0,0.55, 0.5,0.7, 1,1),
		Lifetime     = NumberRange.new(0.25, 0.25),
		Rate         = 14,
		Speed        = NumberRange.new(0, 0),
		LightEmission= 1,
		Texture      = Utils.GLOW or "rbxasset://textures/particles/sparkles_main.dds",
	})

	-- Destello en cada mano + hilo de energía mano -> esfera
	local handGlows = {}
	for _, hp in ipairs({
		character:FindFirstChild("RightHand") or character:FindFirstChild("Right Arm"),
		character:FindFirstChild("LeftHand")  or character:FindFirstChild("Left Arm"),
		}) do
		local g = newBall(0.25, CFG.CYAN, 1, Utils.handPoint(hp), folder) -- invisible: solo da luz y sostiene el hilo de energía
		addLight(g, 0.35, 7, CFG.GLOW)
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
	local groundHit = Workspace:Raycast(root.Position, Vector3.new(0, -15 * esc, 0), rp)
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

	-- Partículas de absorción hacia el centro del Ki
	local absorb = newBall(4.5, CFG.CYAN, 1, p0, folder)
	addParticles(absorb, {
		Color        = CSQ(0,CFG.CYAN, 1,CFG.WHITE),
		Size         = NSQ(0,0.35, 1,0.1),
		Transparency = NSQ(0,1, 0.25,0.1, 0.8,0.1, 1,1),
		Orientation  = Enum.ParticleOrientation.VelocityParallel, -- rayas rectas que se clavan en la esfera
		Squash       = NSQ(0,-2.6, 1,-1.6),
		Lifetime     = NumberRange.new(0.35, 0.5),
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
	local function getP() return centro(character) end
	for i = 1, NUM_ROCKS do
		local _, update, drop = VFX.spawnFloatingRock(
			folder, getP,
			3 + math.random()*3.4,
			(math.random() < 0.5 and 1 or -1) * 0.05,
			(i / NUM_ROCKS) * math.pi * 2,
			1.5 + math.random()*2.8)
		rocks[i] = {update = update, drop = drop}
	end

	VFX.spawnOrbArcLoop(folder, getP, function() return orb.Size.X / 2 end)

	-- Espiral de ki que se absorbe hacia la esfera + grietas en el suelo
	Extras.chargeSwirl(folder, getP)
	Extras.chargeGroundRing(folder, root, footY)
	Extras.chargeWind(folder, root, footY)
	Extras.tension(folder, character, CFG.CYAN, CFG.CHARGE_TIME * 0.25, true)
	task.delay(0.5, function()
		if folder.Parent then Extras.groundCracks(folder, Vector3.new(root.Position.X, footY, root.Position.Z), 8, 8) end
	end)
	task.delay(1.8, function()
		if folder.Parent then Extras.groundCracks(folder, Vector3.new(root.Position.X, footY, root.Position.Z), 10, 12) end
	end)

	-- Energía que hierve alrededor de la esfera y destellos de estrella (dibujados)
	local skin = SpecialFX.orbSkin(orb, Color3.fromRGB(70, 190, 255), Color3.fromRGB(30, 110, 255))

	local girarRayos, cerrarRayos = rayosGiratorios(folder, CFG, esc, character)

	local t0   = tick()
	local done = false
	local kick, beatIdx, tierIdx = 0, 1, 1
	local conn

	local lastPos, lastOrbR = centro(character), 0.1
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
		cerrarRayos()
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
			orbFx.fade(0.12)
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

		local pos = centro(character)

		-- Cambio de nivel de potencia (25 / 50 / 75 %): onda y destello cada vez más grandes
		if tierIdx <= 3 and t >= tierIdx * 0.25 then
			local ti = tierIdx
			tierIdx = tierIdx + 1
			VFX.spawnFlareBurst(folder, pos, 1.2 + ti * 0.3, 0.35, ti == 3 and CFG.WHITE or CFG.CYAN)
			VFX.spawnExpandingRing(folder, footPart.Position + Vector3.new(0, 0.2, 0), Vector3.new(0, 1, 0), 0, 8 + ti * 5, 0.55, CFG.GLOW)
			if onTierHook then task.spawn(onTierHook, character, ti) end
		end

		-- Pulso de sílaba: destello, aro frontal, rayos y "golpe" de la esfera
		if beatIdx <= #BEATS and t >= BEATS[beatIdx] then
			local bi = beatIdx
			beatIdx = beatIdx + 1
			kick = 1
			VFX.spawnFlareBurst(folder, pos, 0.8 + bi * 0.15, 0.25, CFG.WHITE)
			Extras.hitStar(folder, pos, (3 + bi) * esc, CFG.BLUE, 0.2)
			Extras.lightningBolts(folder, pos, 3 + bi, (5 + bi) * esc)
			if onBeatHook then task.spawn(onBeatHook, character, bi) end
		end
		kick = math.max(0, kick - dt * 3.5)

		-- Respiración orgánica multicapa con math.noise
		local pMg = 0.12 + t * 0.12
		local n1  = math.noise(el * 3.4, 0.0, 0.0)
		local n2  = math.noise(el * 7.5, 5.5, 0.0) * 0.5
		local pls = (n1 + n2) * pMg * t
		local orbR = (0.06 + (CFG.KI_RADIUS_MAX - 0.06) * tp) * (1 + pls) * esc
		orbR = orbR * (1 + 0.3 * kick)

		orb.Size         = Vector3.new(orbR*2, orbR*2, orbR*2)
		local plasR = orbR * (1.35 + math.noise(el*2.2, 20.0, 0.0)*0.12)
		local haloR = orbR * (2.10 + math.noise(el*1.7, 40.0, 0.0)*0.20)
		local halo2R= orbR * (2.70 + math.noise(el*1.2, 60.0, 0.0)*0.28)
		innerPlasma.Size = Vector3.new(plasR, plasR, plasR)
		orbFx.resize(orbR * 3.5)
		halo.Size        = Vector3.new(haloR, haloR, haloR)
		halo2.Size       = Vector3.new(halo2R, halo2R, halo2R)

		coreFlare.Size = NSQ(0, orbR*4.2, 1, orbR*5.2)
		for gi, hg in ipairs(handGlows) do
			if hg.src.Parent then
				hg.part.Position = Utils.handPoint(hg.src)
				local gs = (0.45 + tp * 0.9) * (esc > 1 and 0.2 or 1)
				hg.part.Size = Vector3.new(gs, gs, gs)
				hg.beam.Width0 = 0.12 + tp * 0.35
				hg.beam.Width1 = 0.04 + tp * 0.13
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

		orbL.Brightness = 0.9 + tp * 1.5 + 0.35 * math.noise(el * 9, 3.3) + 0.8 * kick
		orbL.Range      = math.min((5 + tp * 8) * esc, 60)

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

		skin(orbR * 1.5)
		girarRayos(pos, t, kick, el, dt)
		lastPos, lastOrbR = pos, orbR

		-- Carga al MÁXIMO: destello y aviso. Se queda cargada (crepitando) hasta que
		-- sueltes la tecla o el servidor dispare solo.
		if t >= 1 and not maxReached then
			maxReached = true
			VFX.spawnFlareBurst(folder, pos, orbR * 4.0, 0.4, CFG.WHITE)
			Extras.hitStar(folder, pos, 7 * esc, CFG.BLUE, 0.25)
			Extras.lightningBolts(folder, pos, 6, 8)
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
