--[[
====================================================
Kamehameha / VFX.lua  (ModuleScript)
====================================================
Bloques de efectos reutilizables de nivel medio: aros de
energía REALES (círculos hechos de segmentos curvos, no
Parts cuadradas — ese era el bug de los "cuadros") y el
generador de arcos eléctricos del haz.

Usado por Beam.lua e Impact.lua.
]]

local RunService = game:GetService("RunService")
local Debris     = game:GetService("Debris")

local Utils = require(script.Parent.Utils)
local CFG   = require(script.Parent.Config)

local VFX = {}

-- ── Aros de energía reales ──────────────────────────────────────────────
-- Un Part sin Shape es un CUBO por defecto en Roblox — por eso las
-- "ondas" se veían como cuadrados. Esto arma un aro de verdad con
-- varios segmentos curvos angostos distribuidos en círculo.
function VFX.makeRingSegments(numSeg, color, parent)
	local segs = {}
	for i = 1, numSeg do
		local seg = Utils.newPart(Vector3.new(0.4, 0.4, 0.4), color, 0, nil, parent)
		segs[i] = seg
	end
	return segs
end

-- Reposiciona y reescala todos los segmentos para formar un aro de
-- radio `radius`, centrado en `centerPos`, parado en el plano
-- perpendicular a `normalDir` (la dirección "hacia adelante" del aro).
function VFX.updateRing(segs, centerPos, normalDir, radius, thickness, transparency)
	local numSeg = #segs
	local ref = math.abs(normalDir.Y) < 0.99 and Vector3.new(0,1,0) or Vector3.new(1,0,0)
	local right0 = normalDir:Cross(ref).Unit
	local up0    = normalDir:Cross(right0).Unit
	local arcLen = math.max((2 * math.pi * radius / numSeg) * 1.35, 0.05)
	for i, seg in ipairs(segs) do
		local ang = (i-1)/numSeg * math.pi * 2
		local radialDir = right0 * math.cos(ang) + up0 * math.sin(ang)
		local pos = centerPos + radialDir * radius
		seg.CFrame = CFrame.fromMatrix(pos, radialDir, normalDir)
		seg.Size   = Vector3.new(thickness, thickness, arcLen)
		if transparency then seg.Transparency = transparency end
	end
end

-- Aro que VIAJA de `origin` a `hitPos` siguiendo la dirección del haz,
-- con easing (acelera y frena) y se desvanece al llegar.
function VFX.spawnTravelingRing(folder, origin, hitPos, direction, delay, travelT)
	task.delay(delay, function()
		if not folder.Parent then return end
		local ringModel = Instance.new("Model")
		ringModel.Name = "EnergyRing"
		ringModel.Parent = folder
		local segs = VFX.makeRingSegments(14, CFG.WHITE, ringModel)
		Utils.addLight(segs[1], 6, 25, CFG.WHITE)

		local startRad = CFG.BEAM_RADIUS * 1.3
		local endRad   = CFG.BEAM_RADIUS * 1.9
		local t0 = tick()
		local conn
		conn = RunService.Heartbeat:Connect(function()
			if not ringModel.Parent then conn:Disconnect(); return end
			local el = tick() - t0
			local t  = math.clamp(el / travelT, 0, 1)
			-- ease sine in-out (acelera y frena, no velocidad constante)
			local et = -(math.cos(math.pi * t) - 1) / 2
			local pos    = origin:Lerp(hitPos, et)
			local rad    = startRad + (endRad - startRad) * et
			local transp = 0.15 + 0.70 * et
			VFX.updateRing(segs, pos, direction, rad, 0.5, transp)
			if t >= 1 then
				conn:Disconnect()
				pcall(function() ringModel:Destroy() end)
			end
		end)
		Debris:AddItem(ringModel, travelT + 0.2)
	end)
end

-- Aro que se EXPANDE en un lugar fijo (onda expansiva del impacto)
function VFX.spawnExpandingRing(folder, centerPos, normalDir, delay, maxRadius, duration, color)
	task.delay(delay, function()
		if not folder.Parent then return end
		local swModel = Instance.new("Model")
		swModel.Name = "Shockwave"
		swModel.Parent = folder
		local segs = VFX.makeRingSegments(18, color, swModel)
		Utils.addLight(segs[1], 8, 40, CFG.GLOW)

		local t0 = tick()
		local conn
		conn = RunService.Heartbeat:Connect(function()
			if not swModel.Parent then conn:Disconnect(); return end
			local el = tick() - t0
			local t  = math.clamp(el / duration, 0, 1)
			-- easing exponencial-out: arranca rápido y se frena (como una
			-- onda expansiva real perdiendo energía, no velocidad constante)
			local et = t >= 1 and 1 or 1 - 2^(-10 * t)
			local rad    = maxRadius * et
			local transp = 0.08 + 0.92 * et
			VFX.updateRing(segs, centerPos, normalDir, rad, 0.6, transp)
			if t >= 1 then
				conn:Disconnect()
				pcall(function() swModel:Destroy() end)
			end
		end)
		Debris:AddItem(swModel, duration + 0.15)
	end)
end

-- ── Arcos eléctricos ─────────────────────────────────────────────────
-- Chispazos cortos y jagged (en zigzag) que aparecen en puntos random
-- a lo largo del haz y desaparecen casi al instante. Es lo que hace
-- que un haz se sienta "energía inestable real" en vez de un tubo de
-- luz liso y perfecto.
function VFX.spawnArcLoop(folder, origin, hitPos, direction)
	task.spawn(function()
		while folder.Parent do
			task.wait(math.random(3, 7) / 100)
			if not folder.Parent then break end

			local along  = math.random()
			local center = origin:Lerp(hitPos, along)
			local ref   = math.abs(direction.Y) < 0.99 and Vector3.new(0,1,0) or Vector3.new(1,0,0)
			local right = direction:Cross(ref).Unit
			local up    = direction:Cross(right).Unit
			local ang   = math.random() * math.pi * 2
			local off   = (right*math.cos(ang) + up*math.sin(ang)) * (math.random() * CFG.BEAM_RADIUS * 1.3)

			local arcModel = Instance.new("Model")
			arcModel.Name = "Arc"
			arcModel.Parent = folder
			local numSeg = math.random(2, 3)
			local prevPos = center + off
			for s = 1, numSeg do
				local nextOff = off + Vector3.new(
					(math.random()-0.5) * CFG.BEAM_RADIUS,
					(math.random()-0.5) * CFG.BEAM_RADIUS,
					(math.random()-0.5) * 2)
				local nextPos = center + nextOff
				local seg = Utils.newPart(Vector3.new(0.12, 0.12, (nextPos-prevPos).Magnitude),
					CFG.WHITE, 0.1, nil, arcModel)
				seg.CFrame = CFrame.lookAt(prevPos, nextPos) * CFrame.new(0,0,-(nextPos-prevPos).Magnitude/2)
				prevPos = nextPos
				off = nextOff
			end
			Debris:AddItem(arcModel, 0.09)
		end
	end)
end

-- ── Arcos eléctricos SOBRE UNA ESFERA (para la carga) ───────────────────
-- Igual que spawnArcLoop pero centrado en un punto que se mueve
-- (la mano) y con radio variable (el tamaño de la esfera de ki).
function VFX.spawnOrbArcLoop(folder, getCenter, getRadius)
	task.spawn(function()
		while folder.Parent do
			task.wait(math.random(4, 9) / 100)
			if not folder.Parent then break end

			local center = getCenter()
			local radius = getRadius()
			if radius > 0.15 then
				local dir1 = Vector3.new(math.random()-0.5, math.random()-0.5, math.random()-0.5)
				if dir1.Magnitude < 0.01 then dir1 = Vector3.new(0,1,0) end
				dir1 = dir1.Unit

				local arcModel = Instance.new("Model")
				arcModel.Name = "OrbArc"
				arcModel.Parent = folder
				local numSeg = math.random(2, 3)
				local prevPos = center + dir1 * radius
				for s = 1, numSeg do
					local nd = Vector3.new(math.random()-0.5, math.random()-0.5, math.random()-0.5)
					if nd.Magnitude < 0.01 then nd = Vector3.new(0,1,0) end
					local nextPos = center + nd.Unit * radius * (0.9 + math.random()*0.4)
					local seg = Utils.newPart(Vector3.new(0.06, 0.06, (nextPos-prevPos).Magnitude),
						CFG.WHITE, 0.15, nil, arcModel)
					seg.CFrame = CFrame.lookAt(prevPos, nextPos) * CFrame.new(0,0,-(nextPos-prevPos).Magnitude/2)
					prevPos = nextPos
				end
				Debris:AddItem(arcModel, 0.08)
			end
		end
	end)
end

-- ── Roca flotante ────────────────────────────────────────────────────
-- Una roca irregular (varios cubos superpuestos con rotaciones random
-- para que no se vea como un cubo perfecto) que orbita al personaje
-- mientras carga y cae al terminar.
function VFX.spawnFloatingRock(folder, getCenter, orbitRadius, orbitSpeed, orbitPhase, height)
	local rockModel = Instance.new("Model")
	rockModel.Name = "FloatingRock"
	rockModel.Parent = folder

	local baseSize = 0.5 + math.random() * 0.6
	local numChunks = math.random(2, 3)
	local chunks = {}
	for i = 1, numChunks do
		local chunk = Instance.new("Part")
		chunk.Size = Vector3.new(
			baseSize * (0.6 + math.random()*0.5),
			baseSize * (0.6 + math.random()*0.5),
			baseSize * (0.6 + math.random()*0.5))
		chunk.Color = Color3.new(0.22 + math.random()*0.08, 0.20 + math.random()*0.08, 0.19 + math.random()*0.08)
		chunk.Material = Enum.Material.Slate
		chunk.Anchored = true
		chunk.CanCollide = false
		chunk.CastShadow = true
		chunk.Parent = rockModel
		chunks[i] = {
			part = chunk,
			offset = Vector3.new((math.random()-0.5)*baseSize*0.6, (math.random()-0.5)*baseSize*0.6, (math.random()-0.5)*baseSize*0.6),
			spin = Vector3.new(math.random()*2-1, math.random()*2-1, math.random()*2-1) * (30 + math.random()*40),
		}
	end

	local falling = false
	local fallVel = 0
	local t0 = tick()

	local function update(dt)
		local center = getCenter()
		local el = tick() - t0
		if not falling then
			local ang = orbitPhase + el * orbitSpeed
			local bob = math.noise(el * 0.8, orbitPhase, 0.0) * 0.4
			local corePos = center + Vector3.new(math.cos(ang)*orbitRadius, height + bob, math.sin(ang)*orbitRadius)
			for _, c in ipairs(chunks) do
				c.part.CFrame = CFrame.new(corePos + c.offset) * CFrame.Angles(
					math.rad(c.spin.X*el), math.rad(c.spin.Y*el), math.rad(c.spin.Z*el))
			end
		else
			fallVel = fallVel + dt * 60
			for _, c in ipairs(chunks) do
				c.part.CFrame = c.part.CFrame - Vector3.new(0, fallVel*dt, 0)
				c.part.Transparency = math.min(c.part.Transparency + dt*1.5, 1)
			end
		end
	end

	local function drop()
		falling = true
	end

	return rockModel, update, drop
end

-- ── Domo de energía expansivo (Impacto) ──────────────────────────────────
function VFX.spawnEnergyDome(folder, pos, maxRadius, duration, color)
	local dome = Instance.new("Part")
	dome.Shape = Enum.PartType.Ball
	dome.Size = Vector3.new(0.5, 0.5, 0.5)
	dome.Color = color or CFG.CYAN
	dome.Material = Enum.Material.Neon
	dome.Transparency = 0.2
	dome.Anchored = true
	dome.CanCollide = false
	dome.CastShadow = false
	dome.Position = pos
	dome.Parent = folder

	Utils.addLight(dome, 20, 60, CFG.WHITE)

	Utils.TW(dome, {
		Size = Vector3.new(maxRadius * 2, maxRadius * 2, maxRadius * 2),
		Transparency = 0.95,
	}, duration * 0.7, Utils.ES.Exponential, Utils.ED.Out)

	task.delay(duration * 0.7, function()
		if dome.Parent then
			Utils.TW(dome, {
				Size = Vector3.new(0.1, 0.1, 0.1),
				Transparency = 1,
			}, duration * 0.3, Utils.ES.Sine, Utils.ED.In)
		end
	end)

	Debris:AddItem(dome, duration + 0.1)
	return dome
end

-- ── Destello de estrella en cruz (Muzzle Blast & Peak Charge) ─────────────
function VFX.spawnFlareBurst(folder, pos, scale, duration, color)
	local flareModel = Instance.new("Model")
	flareModel.Name = "FlareBurst"
	flareModel.Parent = folder

	local colorVal = color or CFG.WHITE
	for i = 1, 4 do
		local rot = (i - 1) * (math.pi / 4)
		local p = Utils.newPart(Vector3.new(0.2, scale * 3.5, 0.2), colorVal, 0, pos, flareModel)
		p.CFrame = CFrame.new(pos) * CFrame.Angles(0, 0, rot)
		Utils.TW(p, { Size = Vector3.new(0.01, 0.01, 0.01), Transparency = 1 }, duration, Utils.ES.Quad, Utils.ED.Out)
	end
	Debris:AddItem(flareModel, duration + 0.05)
end

-- ── Esfera de aura corporal (Cubre todo el cuerpo al disparar) ────────────
-- ── Aura de Ki de personaje (Llamas de Ki ascendentes, personaje 100% visible) ──
function VFX.spawnBodyAuraSphere(folder, character, duration)
	local root = character:FindFirstChild("HumanoidRootPart")
	if not root then return end

	local auraModel = Instance.new("Model")
	auraModel.Name = "BodyAuraParticles"
	auraModel.Parent = folder

	local emitterPart = Utils.newPart(Vector3.new(2, 4, 2), CFG.CYAN, 1, root.Position, auraModel)
	local light = Utils.addLight(emitterPart, 3.5, 14, CFG.GLOW)

	-- Llamas de aura que suben envolviendo la postura del personaje
	local auraEmitter = Utils.addParticles(emitterPart, {
		Color        = Utils.CSQ(0,CFG.WHITE, 0.4,CFG.CYAN, 0.8,CFG.BLUE, 1,CFG.BLUE2),
		Size         = Utils.NSQ(0,0.2, 0.3,1.4, 0.8,0.8, 1,0),
		Transparency = Utils.NSQ(0,0.1, 0.5,0.3, 1,1),
		Lifetime     = NumberRange.new(0.4, 0.8),
		Rate         = 90,
		Speed        = NumberRange.new(4, 10),
		Acceleration = Vector3.new(0, 12, 0),
		SpreadAngle  = Vector2.new(25, 25),
		LightEmission= 1,
	})

	local t0 = tick()
	local conn
	conn = RunService.Heartbeat:Connect(function()
		if not auraModel.Parent or not root.Parent then
			conn:Disconnect()
			return
		end
		emitterPart.Position = root.Position
	end)

	task.delay(duration - 0.3, function()
		conn:Disconnect()
		auraEmitter.Enabled = false
		Utils.TW(light, { Brightness = 0, Range = 0 }, 0.3)
	end)

	Debris:AddItem(auraModel, duration + 0.1)
end

-- ── Cintas helicoidales espirales alrededor del haz (Double Energy Helix) ───
function VFX.spawnHelixBeams(folder, origin, hitPos, duration)
	local pO1 = Utils.newPart(Vector3.new(0.4,0.4,0.4), CFG.CYAN, 1, origin, folder)
	local pE1 = Utils.newPart(Vector3.new(0.4,0.4,0.4), CFG.CYAN, 1, hitPos, folder)
	local helix1 = Utils.createBeamObject(pO1, pE1, folder, CFG.USE_BEAM_TEXTURES and CFG.BEAM_MID_TEXTURE or "", 8, 6)
	helix1.Color = Utils.CSQ(0,CFG.WHITE, 0.5,CFG.CYAN, 1,CFG.BLUE)
	helix1.Width0 = CFG.BEAM_RADIUS * 0.45
	helix1.Width1 = CFG.BEAM_RADIUS * 0.45
	helix1.Segments = 30

	local pO2 = Utils.newPart(Vector3.new(0.4,0.4,0.4), CFG.WHITE, 1, origin, folder)
	local pE2 = Utils.newPart(Vector3.new(0.4,0.4,0.4), CFG.WHITE, 1, hitPos, folder)
	local helix2 = Utils.createBeamObject(pO2, pE2, folder, CFG.USE_BEAM_TEXTURES and CFG.BEAM_CORE_TEXTURE or "", -10, 6)
	helix2.Color = Utils.CSQ(0,CFG.CYAN, 0.5,CFG.WHITE, 1,CFG.CYAN)
	helix2.Width0 = CFG.BEAM_RADIUS * 0.35
	helix2.Width1 = CFG.BEAM_RADIUS * 0.35
	helix2.Segments = 30

	local t0 = tick()
	local conn
	conn = RunService.Heartbeat:Connect(function()
		if not folder.Parent then conn:Disconnect(); return end
		local el = tick() - t0
		local curveOffset = math.sin(el * (CFG.SPIRAL_SPEED or 15)) * (CFG.BEAM_RADIUS * 1.4)
		helix1.CurveSize0 = curveOffset
		helix1.CurveSize1 = -curveOffset

		helix2.CurveSize0 = -curveOffset
		helix2.CurveSize1 = curveOffset
	end)

	task.delay(duration - 0.4, function()
		conn:Disconnect()
		if helix1.Parent then Utils.TW(helix1, {Width0=0.01, Width1=0.01}, 0.35) end
		if helix2.Parent then Utils.TW(helix2, {Width0=0.01, Width1=0.01}, 0.35) end
	end)
end

-- ── Onda expansiva horizontal terrestre (AAA Ground Ring Burst) ─────────
function VFX.spawnShockwaveWave(folder, centerPos)
	local ringModel = Instance.new("Model")
	ringModel.Name = "ShockwaveWave"
	ringModel.Parent = folder
	local segs = VFX.makeRingSegments(16, CFG.CYAN, ringModel)
	local normal = Vector3.new(0, 1, 0)
	local groundPos = Vector3.new(centerPos.X, centerPos.Y - 2.5, centerPos.Z)

	local t0 = tick()
	local duration = 0.45
	local conn
	conn = RunService.Heartbeat:Connect(function()
		if not ringModel.Parent then conn:Disconnect(); return end
		local el = tick() - t0
		local t = math.clamp(el / duration, 0, 1)
		local rad = 2.0 + t * 24.0
		local transp = 0.0 + t * 1.0
		VFX.updateRing(segs, groundPos, normal, rad, 0.6 * (1 - t), transp)
		if t >= 1 then
			conn:Disconnect()
			pcall(function() ringModel:Destroy() end)
		end
	end)
end

return VFX