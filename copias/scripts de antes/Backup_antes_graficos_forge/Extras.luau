--[[
====================================================
Kamehameha / Extras.lua  (ModuleScript)  — NUEVO
====================================================
Efectos nuevos que le dan el look "Kamehameha de verdad":

  Extras.screenFlash(color, peak, tIn, tOut)   flash de pantalla
  Extras.groundCracks(folder, pos, radius, n)  grietas brillantes en el suelo
  Extras.launchBurst(folder, handPos, dir)     onda + anillos al disparar
  Extras.beamHead(folder, getPos, ...)         esfera/cabeza del haz
  Extras.smokeCloud(folder, pos, scale)        hongo de humo del impacto
  Extras.debris(folder, pos, count, power)     escombros que vuelan y caen
  Extras.chargeSwirl(folder, getCenter)        espiral de ki hacia la esfera
  Extras.lightningBolts(folder, pos, n, len)   rayos ramificados
]]

local Players    = game:GetService("Players")
local RunService = game:GetService("RunService")
local Debris     = game:GetService("Debris")
local Workspace  = game:GetService("Workspace")

local Utils = require(script.Parent.Utils)
local VFX   = require(script.Parent.VFX)
local CFG   = require(script.Parent.Config)

local newPart, newBall, addLight, addParticles, CSQ, NSQ, TW, ES, ED =
	Utils.newPart, Utils.newBall, Utils.addLight, Utils.addParticles,
	Utils.CSQ, Utils.NSQ, Utils.TW, Utils.ES, Utils.ED

local Extras = {}

local mult = CFG.PART_MULT or 1

-- Potencia del disparo en curso (0.2 .. 1): escala el grosor de los efectos del haz
local widthMul = 1
function Extras.setPower(p) widthMul = 0.55 + 0.45 * (p or 1) end

-- ═════════ Flash de pantalla ═════════
local flashGui
local function getFlashFrame()
	if flashGui and flashGui.Parent then return flashGui.Frame end
	local pg = Players.LocalPlayer:WaitForChild("PlayerGui")
	flashGui = Instance.new("ScreenGui")
	flashGui.Name = "KamehamehaFlash"
	flashGui.IgnoreGuiInset = true
	flashGui.ResetOnSpawn = false
	flashGui.DisplayOrder = 100
	flashGui.Parent = pg
	local f = Instance.new("Frame")
	f.Name = "Frame"
	f.Size = UDim2.fromScale(1, 1)
	f.BackgroundColor3 = Color3.new(1, 1, 1)
	f.BackgroundTransparency = 1
	f.BorderSizePixel = 0
	f.Parent = flashGui
	return f
end

function Extras.screenFlash(color, peak, tIn, tOut)
	local f = getFlashFrame()
	f.BackgroundColor3 = color or CFG.WHITE
	f.BackgroundTransparency = 1 - (peak or 0.5)
	TW(f, {BackgroundTransparency = 1}, (tIn or 0.05) + (tOut or 0.35), ES.Quad, ED.Out)
end

-- ═════════ Grietas en el suelo ═════════
function Extras.groundCracks(folder, pos, radius, count)
	count = math.floor((count or 10) * mult)
	for i = 1, count do
		local ang = (i / count) * math.pi * 2 + math.random() * 0.4
		local len = radius * (0.5 + math.random() * 0.6)
		local dir = Vector3.new(math.cos(ang), 0, math.sin(ang))
		local prev = pos
		local segs = math.random(3, 5)
		for s = 1, segs do
			local step = len / segs
			local jag = Vector3.new(-dir.Z, 0, dir.X) * (math.random() - 0.5) * step * 0.7
			local nxt = prev + dir * step + jag
			local dist = (nxt - prev).Magnitude
			local seg = newPart(Vector3.new(0.35 * (1 - s/(segs+1)) + 0.1, 0.08, dist), CFG.CYAN, 0.1, nil, folder)
			seg.Material = Enum.Material.Neon
			seg.CFrame = CFrame.lookAt(prev, nxt) * CFrame.new(0, 0, -dist / 2)
			seg.Transparency = 1
			task.delay((s - 1) * 0.03 + i * 0.004, function()
				if seg.Parent then
					TW(seg, {Transparency = 0.05}, 0.08)
					task.delay(0.9, function()
						if seg.Parent then TW(seg, {Transparency = 1}, 0.9, ES.Sine) end
					end)
				end
			end)
			Debris:AddItem(seg, 2.3)
			prev = nxt
		end
	end
end

-- ═════════ Estallido de lanzamiento ═════════
function Extras.launchBurst(folder, handPos, dir)
	-- anillos que salen disparados hacia adelante desde las manos
	for i = 0, 2 do
		VFX.spawnTravelingRing(folder, handPos, handPos + dir * 18, dir, i * 0.05, 0.35)
	end
	-- onda de aire en el suelo
	VFX.spawnExpandingRing(folder, handPos - Vector3.new(0, 2.6, 0), Vector3.new(0, 1, 0), 0, 30, 0.5, CFG.WHITE)
	-- chispas hacia atrás
	local p = newBall(0.5, CFG.WHITE, 1, handPos, folder)
	p.CFrame = CFrame.lookAt(handPos, handPos + dir) -- "Back" = detrás del haz
	local e = addParticles(p, {
		Color = CSQ(0, CFG.WHITE, 0.4, CFG.CYAN, 1, CFG.BLUE),
		Size = NSQ(0, 1.2, 1, 0),
		Transparency = NSQ(0, 0, 1, 1),
		Lifetime = NumberRange.new(0.3, 0.8),
		Rate = 0,
		Speed = NumberRange.new(30, 80),
		SpreadAngle = Vector2.new(40, 40),
		EmissionDirection = Enum.NormalId.Back,
		LightEmission = 1,
	})
	e:Emit(math.floor(60 * mult))
	Debris:AddItem(p, 1.2)
end

-- ═════════ Cabeza del haz ═════════
-- Esfera brillante que viaja de la mano al impacto y luego se queda
-- como punto de energía en el extremo. getPos() devuelve su posición.
function Extras.beamHead(folder, startPos, endPos, growTime, duration, headScale)
	local core = newBall(2.4, CFG.WHITE, 0, startPos, folder)
	local glow = newBall(5.5, CFG.CYAN, 0.55, startPos, folder)
	addLight(core, 10, 45, CFG.GLOW)
	local pe = addParticles(core, {
		Color = CSQ(0, CFG.WHITE, 0.4, CFG.CYAN, 1, CFG.BLUE),
		Size = NSQ(0, 3, 0.5, 1.5, 1, 0),
		Transparency = NSQ(0, 0.1, 1, 1),
		Lifetime = NumberRange.new(0.25, 0.6),
		Rate = 70 * mult,
		Speed = NumberRange.new(10, 40),
		SpreadAngle = Vector2.new(180, 180),
		LightEmission = 1,
	})
	local t0 = tick()
	local conn
	conn = RunService.Heartbeat:Connect(function()
		if not core.Parent then conn:Disconnect(); return end
		local t = math.clamp((tick() - t0) / growTime, 0, 1)
		local et = 1 - (1 - t) ^ 3
		local pos = startPos:Lerp(endPos, et)
		local pulse = 1 + math.noise((tick() - t0) * 14, 2, 0) * 0.18
		core.Position = pos
		glow.Position = pos
		core.Size = Vector3.new(1, 1, 1) * 4.8 * (headScale or 1) * pulse
		glow.Size = Vector3.new(1, 1, 1) * 11 * (headScale or 1) * pulse
	end)
	task.delay(duration - 0.4, function()
		if core.Parent then
			pe.Enabled = false
			TW(core, {Transparency = 1}, 0.4)
			TW(glow, {Transparency = 1}, 0.4)
		end
	end)
	Debris:AddItem(core, duration + 0.1)
	Debris:AddItem(glow, duration + 0.1)
end

-- ═════════ Humo / hongo ═════════
function Extras.smokeCloud(folder, pos, scale)
	local p = newBall(1, CFG.WHITE, 1, pos, folder)
	local e = addParticles(p, {
		Color = CSQ(0, Color3.fromRGB(230, 245, 255), 0.4, Color3.fromRGB(110, 130, 160), 1, Color3.fromRGB(40, 45, 60)),
		Size = NSQ(0, scale * 0.6, 0.4, scale * 1.6, 1, scale * 2.6),
		Transparency = NSQ(0, 0.3, 0.6, 0.55, 1, 1),
		Lifetime = NumberRange.new(1.8, 3.2),
		Rate = 0,
		Speed = NumberRange.new(8, 26),
		Acceleration = Vector3.new(0, 7, 0),
		SpreadAngle = Vector2.new(0, 180),
		RotSpeed = NumberRange.new(-40, 40),
		LightEmission = 0.15,
		LightInfluence = 1,
		Drag = 1.4,
	})
	e:Emit(math.floor(48 * mult))
	-- tallo del hongo
	local stem = newBall(1, CFG.WHITE, 1, pos, folder)
	local e2 = addParticles(stem, {
		Color = CSQ(0, Color3.fromRGB(200, 225, 255), 1, Color3.fromRGB(60, 70, 90)),
		Size = NSQ(0, scale * 0.5, 1, scale * 1.4),
		Transparency = NSQ(0, 0.35, 0.7, 0.6, 1, 1),
		Lifetime = NumberRange.new(1.4, 2.6),
		Rate = 0,
		Speed = NumberRange.new(14, 34),
		Acceleration = Vector3.new(0, 10, 0),
		SpreadAngle = Vector2.new(8, 8),
		EmissionDirection = Enum.NormalId.Top,
		LightEmission = 0.2,
		LightInfluence = 1,
		Drag = 0.8,
	})
	e2:Emit(math.floor(30 * mult))
	Debris:AddItem(p, 4)
	Debris:AddItem(stem, 4)
end

-- ═════════ Escombros ═════════
function Extras.debris(folder, pos, count, power)
	count = math.floor((count or 24) * mult)
	for i = 1, count do
		local s = 0.6 + math.random() * 2.2
		local rock = Instance.new("Part")
		rock.Size = Vector3.new(s, s * (0.6 + math.random() * 0.5), s)
		rock.Color = Color3.new(0.2 + math.random() * 0.1, 0.19 + math.random() * 0.08, 0.18 + math.random() * 0.08)
		rock.Material = Enum.Material.Slate
		rock.CanCollide = false -- no choca: así nunca empuja al jugador
		rock.CanQuery = false
		rock.CanTouch = false
		rock.CastShadow = false
		rock.CFrame = CFrame.new(pos + Vector3.new((math.random() - 0.5) * 6, 0.5, (math.random() - 0.5) * 6))
			* CFrame.Angles(math.random() * 6, math.random() * 6, math.random() * 6)
		rock.Parent = folder
		local ang = math.random() * math.pi * 2
		local out = (0.4 + math.random()) * (power or 60)
		rock.AssemblyLinearVelocity = Vector3.new(math.cos(ang) * out, (0.6 + math.random()) * (power or 60) * 0.9, math.sin(ang) * out)
		rock.AssemblyAngularVelocity = Vector3.new(math.random() * 20 - 10, math.random() * 20 - 10, math.random() * 20 - 10)

		-- brasa brillante en la roca
		local ember = Instance.new("Attachment"); ember.Parent = rock
		local fire = Instance.new("Fire")
		fire.Heat = 0; fire.Size = s * 1.5
		fire.Color = CFG.CYAN; fire.SecondaryColor = CFG.BLUE
		fire.Parent = rock

		task.delay(1.0 + math.random() * 0.5, function()
			if rock.Parent then
				fire.Enabled = false
				TW(rock, {Transparency = 1}, 0.8)
			end
		end)
		Debris:AddItem(rock, 4)
	end
end

-- ═════════ Espiral de ki durante la carga ═════════
function Extras.chargeSwirl(folder, getCenter)
	local anchor = newPart(Vector3.new(0.2, 0.2, 0.2), CFG.CYAN, 1, getCenter(), folder)
	local e = addParticles(anchor, {
		Color = CSQ(0, CFG.WHITE, 0.4, CFG.CYAN, 1, CFG.BLUE),
		Size = NSQ(0, 0.5, 0.5, 0.3, 1, 0),
		Transparency = NSQ(0, 0.2, 0.8, 0.3, 1, 1),
		Lifetime = NumberRange.new(0.7, 1.1),
		Rate = 0,
		Speed = NumberRange.new(8, 12),
		Shape = Enum.ParticleEmitterShape.Sphere,
		ShapeStyle = Enum.ParticleEmitterShapeStyle.Surface,
		ShapeInOut = Enum.ParticleEmitterShapeInOut.Inward,
		LightEmission = 1,
	})
	local t0 = tick()
	local conn
	conn = RunService.Heartbeat:Connect(function()
		if not anchor.Parent then conn:Disconnect(); return end
		local t = math.clamp((tick() - t0) / CFG.CHARGE_TIME, 0, 1)
		anchor.Position = getCenter()
		anchor.Size = Vector3.new(1, 1, 1) * (20 - 11 * t)
		e.Rate = (25 + 90 * t) * mult
	end)
	Debris:AddItem(anchor, CFG.CHARGE_TIME + 1)
end

-- ═════════ Rayos ramificados ═════════
-- colorA/colorB (opcionales): colores alternos de los segmentos (por defecto cian/blanco)
-- life (opcional): cuánto dura cada rayo en pantalla
function Extras.lightningBolts(folder, pos, n, len, colorA, colorB, life)
	n = math.max(1, math.floor((n or 8) * mult))
	colorA = colorA or CFG.CYAN
	colorB = colorB or CFG.WHITE
	for i = 1, n do
		task.delay(math.random() * 0.25, function()
			if not folder.Parent then return end
			local dir = Vector3.new(math.random() - 0.5, math.random() * 0.6, math.random() - 0.5).Unit
			local prev = pos
			local model = Instance.new("Model"); model.Name = "Bolt"; model.Parent = folder
			local segs = math.random(4, 6)
			for s = 1, segs do
				local nxt = prev + dir * (len / segs) + Vector3.new(
					(math.random() - 0.5) * len * 0.25,
					(math.random() - 0.5) * len * 0.25,
					(math.random() - 0.5) * len * 0.25)
				local d = (nxt - prev).Magnitude
				local w = 0.11 * (1 - (s - 1) / (segs + 1)) + 0.04
				local seg = newPart(Vector3.new(w, w, d), (s % 2 == 0) and colorB or colorA, 0, nil, model)
				seg.CFrame = CFrame.lookAt(prev, nxt) * CFrame.new(0, 0, -d / 2)
				prev = nxt
			end
			Debris:AddItem(model, life or 0.12)
		end)
	end
end

-- ═════════ Aura brillante sobre el cuerpo (Highlight) ═════════
-- Contorno + relleno cian que se intensifica al cargar y da un destello
-- al disparar. Dura carga + haz y luego se desvanece.
function Extras.bodyGlow(character, chargeTime)
	local old = character:FindFirstChild("KiBodyGlow")
	if old then old:Destroy() end
	local h = Instance.new("Highlight")
	h.Name = "KiBodyGlow"
	h.Adornee = character
	h.FillColor = CFG.CYAN
	h.OutlineColor = CFG.WHITE
	h.FillTransparency = 1
	h.OutlineTransparency = 1
	h.DepthMode = Enum.HighlightDepthMode.Occluded
	h.Parent = character
	TW(h, {FillTransparency = 0.93, OutlineTransparency = 0.5}, chargeTime, ES.Quad, ED.In)
	-- seguro: si el disparo nunca llega (cancelado o rechazado) se apaga solo
	task.delay(chargeTime + (CFG.MAX_HOLD or 1.5) + 4, function()
		if h.Parent then h:Destroy() end
	end)
end

-- Al disparar: destello, y se apaga cuando termina el haz
function Extras.bodyGlowFire(character, beamDur)
	local h = character and character:FindFirstChild("KiBodyGlow")
	if not h then return end
	h.FillTransparency = 0.8
	h.OutlineTransparency = 0
	TW(h, {FillTransparency = 0.93, OutlineTransparency = 0.5}, 0.45, ES.Sine, ED.Out)
	task.delay(beamDur, function()
		if not h.Parent then return end
		TW(h, {FillTransparency = 1, OutlineTransparency = 1}, 0.6, ES.Sine, ED.Out)
		Debris:AddItem(h, 0.7)
	end)
end

function Extras.clearBodyGlow(character)
	local h = character and character:FindFirstChild("KiBodyGlow")
	if h then h:Destroy() end
	local au = character and character:FindFirstChild("HumanoidRootPart") and character.HumanoidRootPart:FindFirstChild("KiAura")
	if au then au:Destroy() end
end

-- ═════════ Llamas de aura alrededor del cuerpo (crecen con la carga) ═════════
local function auraEmitter(parent, name, color, size, speed, life, rate, spread)
	local e = Instance.new("ParticleEmitter")
	e.Name = name
	e.Texture = CFG.PARTICLE_FLARE_TEXTURE or "rbxasset://textures/particles/sparkles_main.dds"
	e.LightEmission = 1
	e.LightInfluence = 0
	e.Color = ColorSequence.new(color, CFG.CYAN)
	e.Size = NumberSequence.new({NumberSequenceKeypoint.new(0, size), NumberSequenceKeypoint.new(0.4, size * 1.2), NumberSequenceKeypoint.new(1, 0)})
	e.Transparency = NumberSequence.new({NumberSequenceKeypoint.new(0, 0.2), NumberSequenceKeypoint.new(0.7, 0.55), NumberSequenceKeypoint.new(1, 1)})
	e.Lifetime = NumberRange.new(life * 0.6, life)
	e.Speed = NumberRange.new(speed * 0.7, speed)
	e.SpreadAngle = Vector2.new(spread, spread)
	e.EmissionDirection = Enum.NormalId.Top
	e.Shape = Enum.ParticleEmitterShape.Cylinder
	e.ShapeInOut = Enum.ParticleEmitterShapeInOut.Outward
	e.ShapeStyle = Enum.ParticleEmitterShapeStyle.Surface
	e.Rate = 0
	e.Parent = parent
	e:SetAttribute("BaseRate", rate)
	return e
end

function Extras.auraFlames(character, chargeTime)
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if not root then return end
	local old = root:FindFirstChild("KiAura")
	if old then old:Destroy() end
	local at = Instance.new("Attachment")
	at.Name = "KiAura"
	at.Position = Vector3.new(0, -2.6, 0)
	at.Parent = root
	local flames = auraEmitter(at, "Flames", CFG.WHITE, 3.2, 9, 1.3, 70 * mult, 8)
	local embers = auraEmitter(at, "Embers", CFG.CYAN, 0.7, 14, 1.8, 40 * mult, 18)
	-- el ritmo de llamas sube con la carga
	TW(flames, {Rate = flames:GetAttribute("BaseRate")}, chargeTime, ES.Quad, ED.In)
	TW(embers, {Rate = embers:GetAttribute("BaseRate")}, chargeTime, ES.Quad, ED.In)
	task.delay(chargeTime + (CFG.MAX_HOLD or 1.5) + 4, function()
		if at.Parent then at:Destroy() end
	end)
end

-- Al disparar: explosión de llamas y se apagan poco a poco mientras dura el haz
function Extras.auraFire(character, beamDur)
	local root = character and character:FindFirstChild("HumanoidRootPart")
	local at = root and root:FindFirstChild("KiAura")
	if not at then return end
	for _, e in ipairs(at:GetChildren()) do
		if e:IsA("ParticleEmitter") then
			e:Emit(math.floor(40 * mult))
			e.Rate = (e:GetAttribute("BaseRate") or 40) * 1.6
			TW(e, {Rate = 0}, beamDur, ES.Quad, ED.In)
		end
	end
	task.delay(beamDur + 2, function()
		if at.Parent then at:Destroy() end
	end)
end

-- ═════════ Pilar de luz vertical en el impacto ═════════
function Extras.lightPillar(folder, pos, k)
	k = k or 1
	local function column(radius, height, color, trans, life)
		local part = Instance.new("Part")
		part.Shape = Enum.PartType.Cylinder
		part.Material = Enum.Material.Neon
		part.Color = color
		part.Anchored, part.CanCollide, part.CanQuery, part.CanTouch = true, false, false, false
		part.CastShadow = false
		part.Transparency = trans
		part.Size = Vector3.new(height, radius * 0.4, radius * 0.4)
		part.CFrame = CFrame.new(pos + Vector3.new(0, height / 2, 0)) * CFrame.Angles(0, 0, math.pi / 2)
		part.Parent = folder
		TW(part, {Size = Vector3.new(height * 1.15, radius * 2, radius * 2)}, life * 0.3, ES.Quad, ED.Out)
		task.delay(life * 0.3, function()
			if part.Parent then TW(part, {Transparency = 1, Size = Vector3.new(height * 1.3, radius * 0.3, radius * 0.3)}, life * 0.7, ES.Quad, ED.In) end
		end)
		Debris:AddItem(part, life + 0.2)
	end
	column(7 * k, 110 * k, CFG.CYAN, 0.45, 1.3)
	column(3.5 * k, 130 * k, CFG.WHITE, 0.15, 1.0)
end

-- ═════════ Rastro de energía que queda tras el haz ═════════
function Extras.beamAfterglow(from, to, power)
	power = power or 1
	local len = (to - from).Magnitude
	if len < 4 then return end
	local part = Instance.new("Part")
	part.Name = "KiAfterglow"
	part.Anchored, part.CanCollide, part.CanQuery, part.CanTouch = true, false, false, false
	part.Transparency = 1
	part.Size = Vector3.new(3 + 3 * power, 3 + 3 * power, len)
	part.CFrame = CFrame.lookAt((from + to) / 2, to)
	part.Parent = Workspace
	local e = Instance.new("ParticleEmitter")
	e.Texture = CFG.PARTICLE_FLARE_TEXTURE or "rbxasset://textures/particles/sparkles_main.dds"
	e.LightEmission = 1
	e.LightInfluence = 0
	e.Color = ColorSequence.new(CFG.WHITE, CFG.CYAN)
	e.Size = NumberSequence.new({NumberSequenceKeypoint.new(0, 1.6), NumberSequenceKeypoint.new(1, 0)})
	e.Transparency = NumberSequence.new({NumberSequenceKeypoint.new(0, 0.3), NumberSequenceKeypoint.new(1, 1)})
	e.Lifetime = NumberRange.new(1.0, 2.2)
	e.Speed = NumberRange.new(1, 4)
	e.SpreadAngle = Vector2.new(180, 180)
	e.Acceleration = Vector3.new(0, 3, 0)
	e.Shape = Enum.ParticleEmitterShape.Box
	e.ShapeStyle = Enum.ParticleEmitterShapeStyle.Volume
	e.Rate = math.clamp(len * 0.7, 20, 140) * mult
	e.Parent = part
	task.delay(1.2, function() e.Enabled = false end)
	Debris:AddItem(part, 4)
end

-- ═════════ Anillo de carga en el suelo ═════════
-- Disco luminoso bajo los pies que pulsa + aros que se expanden.
function Extras.chargeGroundRing(folder, root, footY)
	local disc = Instance.new("Part")
	disc.Shape = Enum.PartType.Cylinder
	disc.Size = Vector3.new(0.12, 2, 2)
	disc.Color = CFG.CYAN
	disc.Material = Enum.Material.Neon
	disc.Transparency = 0.7
	disc.Anchored = true
	disc.CanCollide = false
	disc.CastShadow = false
	disc.Parent = folder

	local t0 = tick()
	local conn
	conn = RunService.Heartbeat:Connect(function()
		if not disc.Parent or not root.Parent then conn:Disconnect(); return end
		local el = tick() - t0
		local t = math.clamp(el / CFG.CHARGE_TIME, 0, 1)
		local r = (2 + 4.5 * t) * (1 + math.sin(el * 5) * 0.06)
		disc.Size = Vector3.new(0.12, r * 2, r * 2)
		disc.CFrame = CFrame.new(root.Position.X, footY + 0.12, root.Position.Z) * CFrame.Angles(0, 0, math.pi / 2)
		disc.Transparency = 0.9 - 0.12 * t + math.sin(el * 7) * 0.03
	end)

	task.spawn(function()
		local interval = 0.6
		while folder.Parent and root.Parent do
			local t = math.clamp((tick() - t0) / CFG.CHARGE_TIME, 0, 1)
			VFX.spawnExpandingRing(folder, Vector3.new(root.Position.X, footY + 0.2, root.Position.Z),
				Vector3.new(0, 1, 0), 0, 5 + 4 * t, 0.7, CFG.CYAN)
			task.wait(interval - 0.25 * t)
		end
	end)
end

-- ═════════ Chispas llenando el volumen del haz ═════════
function Extras.beamSparks(folder, a, b, duration)
	local dist = (b - a).Magnitude
	local p = newPart(Vector3.new(CFG.BEAM_RADIUS * 1.6, CFG.BEAM_RADIUS * 1.6, dist), CFG.CYAN, 1, nil, folder)
	p.CFrame = CFrame.lookAt(a, b) * CFrame.new(0, 0, -dist / 2)
	local e = addParticles(p, {
		Color = CSQ(0, CFG.WHITE, 0.4, CFG.CYAN, 1, CFG.BLUE),
		Size = NSQ(0, 0.8, 0.5, 0.5, 1, 0),
		Transparency = NSQ(0, 0, 0.7, 0.3, 1, 1),
		Lifetime = NumberRange.new(0.3, 0.7),
		Rate = 0,
		Speed = NumberRange.new(0, 8),
		SpreadAngle = Vector2.new(180, 180),
		Shape = Enum.ParticleEmitterShape.Box,
		ShapeStyle = Enum.ParticleEmitterShapeStyle.Volume,
		Texture = CFG.PARTICLE_SPARK_TEXTURE or "",
		LightEmission = 1,
	})
	task.delay(0.3, function()
		if e.Parent then e.Rate = math.min(dist * 1.6, 240) * mult end
	end)
	task.delay(math.max(duration - 0.45, 0.1), function()
		if e.Parent then e.Enabled = false end
	end)
end

-- ═════════ Pulso del aura (cada sílaba) ═════════
function Extras.bodyPulse(character, level)
	local h = character and character:FindFirstChild("KiBodyGlow")
	if not h then return end
	h.FillTransparency = 0.35
	h.OutlineTransparency = 0
	TW(h, {FillTransparency = 0.8 - 0.06 * (level or 0), OutlineTransparency = 0.35 - 0.06 * (level or 0)}, 0.4, ES.Sine, ED.Out)
end

-- ═════════ Viento de ki: columna de rayas que sube del suelo ═════════
function Extras.chargeWind(folder, root, footY)
	local part = newPart(Vector3.new(8, 0.2, 8), CFG.CYAN, 1, Vector3.new(root.Position.X, footY, root.Position.Z), folder)
	local e = addParticles(part, {
		Color = CSQ(0, CFG.WHITE, 0.5, CFG.CYAN, 1, CFG.BLUE),
		Size = NSQ(0, 0.5, 0.5, 2.2, 1, 0),
		Transparency = NSQ(0, 0.4, 0.6, 0.45, 1, 1),
		Lifetime = NumberRange.new(0.6, 1.1),
		Rate = 0,
		Speed = NumberRange.new(14, 26),
		Acceleration = Vector3.new(0, 14, 0),
		SpreadAngle = Vector2.new(6, 6),
		Shape = Enum.ParticleEmitterShape.Disc,
		ShapeStyle = Enum.ParticleEmitterShapeStyle.Volume,
		Orientation = Enum.ParticleOrientation.VelocityParallel,
		Texture = CFG.PARTICLE_FLARE_TEXTURE or "",
		LightEmission = 1,
	})
	local t0 = tick()
	local conn
	conn = RunService.Heartbeat:Connect(function()
		if not part.Parent or not root.Parent then conn:Disconnect(); return end
		local t = math.clamp((tick() - t0) / CFG.CHARGE_TIME, 0, 1)
		part.Position = Vector3.new(root.Position.X, footY + 0.2, root.Position.Z)
		e.Rate = (10 + 60 * t) * mult
	end)
end

-- ═════════ Anillo de polvo que sale disparado del impacto ═════════
function Extras.dustRing(folder, pos, radius)
	local p = newPart(Vector3.new(radius * 0.6, 0.2, radius * 0.6), CFG.WHITE, 1, pos, folder)
	local e = addParticles(p, {
		Texture = "rbxasset://textures/particles/smoke_main.dds",
		Rotation = NumberRange.new(0, 360),
		Color = CSQ(0, Color3.fromRGB(215, 225, 235), 1, Color3.fromRGB(95, 100, 110)),
		Size = NSQ(0, radius * 0.25, 0.5, radius * 0.55, 1, radius * 0.8),
		Transparency = NSQ(0, 0.35, 0.6, 0.55, 1, 1),
		Lifetime = NumberRange.new(1.2, 2.4),
		Rate = 0,
		Speed = NumberRange.new(radius * 1.2, radius * 2.4),
		Drag = 3,
		Acceleration = Vector3.new(0, 4, 0),
		SpreadAngle = Vector2.new(0, 12),
		RotSpeed = NumberRange.new(-40, 40),
		Shape = Enum.ParticleEmitterShape.Disc,
		ShapeStyle = Enum.ParticleEmitterShapeStyle.Surface,
		ShapeInOut = Enum.ParticleEmitterShapeInOut.Outward,
		LightEmission = 0.1,
		LightInfluence = 1,
	})
	e:Emit(math.floor(70 * mult))
	Debris:AddItem(p, 4)
end

-- ═════════ TUBO 3D del haz (el volumen sólido del Kamehameha) ═════════
-- 3 cilindros neón concéntricos: núcleo blanco, capa cian, borde azul
-- translúcido. Crece desde las manos, se hincha con overshoot al salir,
-- late con ruido, y sobre él viajan "bulbos" de energía hacia el objetivo.
function Extras.beamTube(folder, a, b, duration)
	local BW = (CFG.BEAM_WIDTH_SCALE or 1.35) * widthMul
	local dist = (b - a).Magnitude
	local base = CFrame.lookAt(a, b)
	local GROW = 0.28
	local SPEED = 150

	local function cyl(color, transp, diam)
		local p = Instance.new("Part")
		p.Shape = Enum.PartType.Cylinder
		p.Color = color
		p.Material = Enum.Material.Neon
		p.Transparency = transp
		p.Anchored = true
		p.CanCollide = false
		p.CanTouch = false
		p.CastShadow = false
		p.Size = Vector3.new(0.1, diam, diam)
		p.Parent = folder
		return p
	end

	local layers = {
		{part = cyl(CFG.WHITE, 0.00, 2.4 * BW), diam = 2.4 * BW, noise = 0.06, seed = 1.0, c0 = CFG.WHITE, c1 = CFG.CYAN},
		{part = cyl(CFG.CYAN,  0.25, 5.4 * BW), diam = 5.4 * BW, noise = 0.08, seed = 2.0, c0 = CFG.CYAN, c1 = CFG.WHITE},
		{part = cyl(CFG.BLUE,  0.62, 9.0 * BW), diam = 9.0 * BW, noise = 0.10, seed = 3.0, c0 = CFG.BLUE, c1 = CFG.CYAN},
	}

	local bulges = {}
	local spawnT = 0
	local t0 = tick()
	local conn
	conn = RunService.Heartbeat:Connect(function(dt)
		if not folder.Parent then
			conn:Disconnect()
			return
		end
		local el = tick() - t0

		-- crecimiento desde las manos
		local g = math.clamp(el / GROW, 0, 1)
		g = 1 - (1 - g) ^ 3
		local L = math.max(dist * g, 0.1)

		-- hinchazón al salir (overshoot) y disipación final
		local sw = math.clamp(el / 0.35, 0, 1)
		local swell = 0.35 + 0.65 * (1 + 2.7 * (sw - 1) ^ 3 + 1.7 * (sw - 1) ^ 2)
		local fade = 1 - math.clamp((el - (duration - 0.4)) / 0.35, 0, 1)
		-- CLÍMAX: el haz se intensifica justo antes de terminar
		local sk = math.clamp((el - (duration - 1.1)) / 0.7, 0, 1)
		local surge = 1 + 0.28 * math.sin(sk * math.pi)

		local cf = base * CFrame.new(0, 0, -L / 2) * CFrame.Angles(0, math.pi / 2, 0)
		for _, ly in ipairs(layers) do
			local pulse = 1 + math.noise(el * 9 + ly.seed, ly.seed * 3.1, 0) * ly.noise
			local d = math.max(ly.diam * swell * pulse * fade * surge, 0.05)
			ly.part.Color = ly.c0:Lerp(ly.c1, (0.5 + 0.5 * math.noise(el * 5 + ly.seed, 9.0, 0)) * 0.35)
			ly.part.Size = Vector3.new(L, d, d)
			ly.part.CFrame = cf
		end

		-- bulbos de energía que viajan por el haz (se ve el "flujo")
		spawnT = spawnT + dt
		local interval = 0.09 / (CFG.PART_MULT or 1)
		if spawnT > interval and el > 0.1 and el < duration - 0.5 then
			spawnT = 0
			local bp = Instance.new("Part")
			bp.Shape = Enum.PartType.Ball
			bp.Color = (math.random() < 0.5) and CFG.WHITE or CFG.CYAN
			bp.Material = Enum.Material.Neon
			bp.Transparency = 0.4
			bp.Anchored = true
			bp.CanCollide = false
			bp.CanTouch = false
			bp.CastShadow = false
			local w = (6.8 + math.random() * 1.6) * BW
			bp.Size = Vector3.new(w, w, w * 0.4)
			bp.Parent = folder
			bulges[#bulges + 1] = {part = bp, born = el, w = w}
		end
		for i = #bulges, 1, -1 do
			local bu = bulges[i]
			local travelled = (el - bu.born) * SPEED
			if travelled >= L or travelled >= dist then
				bu.part:Destroy()
				table.remove(bulges, i)
			else
				bu.part.CFrame = base * CFrame.new(0, 0, -travelled)
				local k = swell * fade * surge
				bu.part.Size = Vector3.new(bu.w * k, bu.w * k, bu.w * 0.4 * k)
			end
		end
	end)
end

-- ═════════ Hilos de energía que serpentean dentro del haz ═════════
function Extras.beamStreaks(folder, a, b, duration)
	local BW = (CFG.BEAM_WIDTH_SCALE or 1.35) * widthMul
	local dir = (b - a).Unit
	local ref = math.abs(dir.Y) < 0.99 and Vector3.new(0, 1, 0) or Vector3.new(1, 0, 0)
	local right = dir:Cross(ref).Unit
	local up = dir:Cross(right).Unit
	local GROW = 0.28

	local streaks = {}
	local N = math.max(3, math.floor(5 * (CFG.PART_MULT or 1)))
	for i = 1, N do
		local ang = (i / N) * math.pi * 2
		local off = (right * math.cos(ang) + up * math.sin(ang)) * (1.6 * BW)
		local pA = newPart(Vector3.new(0.3, 0.3, 0.3), CFG.WHITE, 1, a + off, folder)
		local pB = newPart(Vector3.new(0.3, 0.3, 0.3), CFG.WHITE, 1, a + off, folder)
		local bm = Utils.createBeamObject(pA, pB, folder,
			CFG.USE_BEAM_TEXTURES and CFG.BEAM_MID_TEXTURE or "", 7 + i, 9)
		bm.Color = CSQ(0, CFG.WHITE, 0.5, CFG.CYAN, 1, CFG.WHITE)
		bm.Width0 = 0.6 * BW
		bm.Width1 = 0.6 * BW
		bm.Transparency = NSQ(0, 0.1, 0.5, 0.0, 1, 0.1)
		bm.Segments = 32
		streaks[i] = {pB = pB, beam = bm, endPos = b + off, seed = i * 7.3}
	end

	local t0 = tick()
	local conn
	conn = RunService.Heartbeat:Connect(function()
		if not folder.Parent then conn:Disconnect(); return end
		local el = tick() - t0
		local g = math.clamp(el / GROW, 0, 1)
		g = 1 - (1 - g) ^ 3
		for _, s in ipairs(streaks) do
			if s.beam.Parent then
				-- el extremo lejano viaja con el crecimiento del haz
				s.pB.Position = a + (s.endPos - a) * g
				local amp = 2.6 * BW
				local c = math.noise(el * 3.2 + s.seed, 1.0, 0) * amp
				s.beam.CurveSize0 = c
				s.beam.CurveSize1 = -c * 0.8
			end
		end
	end)

	task.delay(math.max(duration - 0.4, 0.1), function()
		conn:Disconnect()
		for _, s in ipairs(streaks) do
			if s.beam.Parent then TW(s.beam, {Width0 = 0.01, Width1 = 0.01}, 0.35) end
		end
	end)
end

-- ═════════ Surco de polvo y rocas a lo largo del camino del haz ═════════
-- Cada ~9 studs lanza un rayo al suelo; a medida que el haz avanza levanta
-- una nube de polvo y, de vez en cuando, unas rocas.
function Extras.beamGroundTrail(folder, a, b, growTime, ignore)
	local dist = (b - a).Magnitude
	if dist < 4 then return end
	local dir = (b - a).Unit
	local n = math.clamp(math.floor(dist / 9), 4, 36)
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	local ex = {}
	for _, inst in ipairs(ignore or {}) do ex[#ex + 1] = inst end
	ex[#ex + 1] = folder
	params.FilterDescendantsInstances = ex

	for i = 1, n do
		local f = i / n
		local p = a + dir * (dist * f)
		task.delay(growTime * f, function()
			if not folder.Parent then return end
			local hit = Workspace:Raycast(p + Vector3.new(0, 30, 0), Vector3.new(0, -90, 0), params)
			if not hit then return end
			local puff = newPart(Vector3.new(0.5, 0.5, 0.5), CFG.WHITE, 1, hit.Position + Vector3.new(0, 0.6, 0), folder)
			local e = addParticles(puff, {
				Color = CSQ(0, Color3.fromRGB(235, 245, 255), 1, Color3.fromRGB(110, 120, 135)),
				Size = NSQ(0, 2, 0.5, 5, 1, 7),
				Transparency = NSQ(0, 0.4, 0.6, 0.55, 1, 1),
				Lifetime = NumberRange.new(1.0, 1.9),
				Rate = 0,
				Speed = NumberRange.new(6, 16),
				Acceleration = Vector3.new(0, 4, 0),
				SpreadAngle = Vector2.new(55, 55),
				Drag = 2,
				RotSpeed = NumberRange.new(-50, 50),
				LightEmission = 0.25,
				LightInfluence = 1,
			})
			e:Emit(math.floor(10 * mult) + 2)
			Debris:AddItem(puff, 3)
			if i % 3 == 0 then
				Extras.debris(folder, hit.Position, 3, 35)
			end
		end)
	end
end

-- ═════════ Resplandor (sprites grandes) en la mano y en la punta ═════════
function Extras.beamFlares(folder, a, b, duration)
	local BW = (CFG.BEAM_WIDTH_SCALE or 1.35) * widthMul
	local function sprite(pos, size, delay)
		local p = newPart(Vector3.new(0.3, 0.3, 0.3), CFG.WHITE, 1, pos, folder)
		local e = addParticles(p, {
			Color = CSQ(0, CFG.WHITE, 0.5, CFG.CYAN, 1, CFG.BLUE),
			Size = NSQ(0, size, 1, size * 1.15),
			Transparency = NSQ(0, 0.55, 0.5, 0.65, 1, 1),
			Lifetime = NumberRange.new(0.25, 0.25),
			Rate = 0,
			Speed = NumberRange.new(0, 0),
			RotSpeed = NumberRange.new(-60, 60),
			Texture = CFG.PARTICLE_FLARE_TEXTURE or "rbxassetid://258122325",
			LightEmission = 1,
			ZOffset = 2,
		})
		task.delay(delay, function()
			if e.Parent then e.Rate = 24 * math.max(mult, 0.5) end
		end)
		task.delay(math.max(duration - 0.4, 0.1), function()
			if e.Parent then e.Enabled = false end
		end)
	end
	sprite(a, 18 * BW, 0)
	sprite(b, 26 * BW, 0.28)
end

-- ═════════ Destrucción continua en el punto donde pega el haz ═════════
-- Mientras dura el haz: fuego de ki y humo saliendo del punto de impacto,
-- aros de choque que se repiten, rocas y rayos.
function Extras.beamImpactLoop(folder, pos, duration)
	task.delay(0.28, function()
		if not folder.Parent then return end
		local anchor = newPart(Vector3.new(0.5, 0.5, 0.5), CFG.WHITE, 1, pos, folder)
		addLight(anchor, 12, 70, CFG.GLOW)

		local fireE = addParticles(anchor, {
			Color = CSQ(0, CFG.WHITE, 0.35, CFG.CYAN, 1, CFG.BLUE),
			Size = NSQ(0, 4, 0.4, 9, 1, 0),
			Transparency = NSQ(0, 0.15, 0.6, 0.4, 1, 1),
			Lifetime = NumberRange.new(0.4, 0.9),
			Rate = 90 * mult,
			Speed = NumberRange.new(20, 55),
			SpreadAngle = Vector2.new(60, 60),
			EmissionDirection = Enum.NormalId.Top,
			LightEmission = 1,
		})
		local smokeE = addParticles(anchor, {
			Color = CSQ(0, Color3.fromRGB(220, 232, 245), 1, Color3.fromRGB(70, 78, 92)),
			Size = NSQ(0, 6, 0.5, 12, 1, 16),
			Transparency = NSQ(0, 0.45, 0.6, 0.6, 1, 1),
			Lifetime = NumberRange.new(1.0, 2.0),
			Rate = 30 * mult,
			Speed = NumberRange.new(10, 25),
			Acceleration = Vector3.new(0, 6, 0),
			SpreadAngle = Vector2.new(70, 70),
			EmissionDirection = Enum.NormalId.Top,
			RotSpeed = NumberRange.new(-40, 40),
			LightEmission = 0.1,
			LightInfluence = 1,
			Drag = 1.5,
		})

		local t0 = tick()
		task.spawn(function()
			local i = 0
			while folder.Parent and tick() - t0 < duration - 0.5 do
				i = i + 1
				VFX.spawnExpandingRing(folder, pos + Vector3.new(0, 0.5, 0), Vector3.new(0, 1, 0),
					0, 12 + (i % 3) * 4, 0.45, (i % 2 == 0) and CFG.WHITE or CFG.CYAN)
				if i % 2 == 0 then Extras.debris(folder, pos, 4, 45) end
				Extras.lightningBolts(folder, pos + Vector3.new(0, 1, 0), 2, 8)
				task.wait(0.28)
			end
			if fireE.Parent then fireE.Enabled = false end
			if smokeE.Parent then smokeE.Enabled = false end
		end)
	end)
end

-- ═════════ Polvo de derrape: el cuerpo se clava al disparar ═════════
function Extras.skidDust(folder, basePos, backDir, ignore)
	local flat = Vector3.new(backDir.X, 0, backDir.Z)
	if flat.Magnitude < 0.01 then return end
	flat = flat.Unit
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	local ex = {folder}
	for _, inst in ipairs(ignore or {}) do ex[#ex + 1] = inst end
	params.FilterDescendantsInstances = ex
	local hit = Workspace:Raycast(basePos + Vector3.new(0, 4, 0), Vector3.new(0, -60, 0), params)
	if not hit then return end
	local feet = hit.Position + Vector3.new(0, 0.3, 0)
	local p = newPart(Vector3.new(3, 0.3, 3), CFG.WHITE, 1, feet, folder)
	p.CFrame = CFrame.lookAt(feet, feet + flat)
	local e = addParticles(p, {
		Color = CSQ(0, Color3.fromRGB(235, 245, 255), 1, Color3.fromRGB(110, 120, 135)),
		Size = NSQ(0, 1.5, 0.5, 4, 1, 6),
		Transparency = NSQ(0, 0.4, 0.6, 0.55, 1, 1),
		Lifetime = NumberRange.new(0.7, 1.3),
		Rate = 0,
		Speed = NumberRange.new(14, 34),
		Acceleration = Vector3.new(0, 3, 0),
		SpreadAngle = Vector2.new(30, 30),
		EmissionDirection = Enum.NormalId.Front,
		Drag = 2,
		RotSpeed = NumberRange.new(-60, 60),
		LightEmission = 0.1,
		LightInfluence = 1,
	})
	e:Emit(math.floor(40 * mult) + 8)
	e.Rate = 50 * mult
	task.delay(0.6, function() if e.Parent then e.Enabled = false end end)
	Debris:AddItem(p, 3)
end

-- ═════════ Brasas de ki que caen después de la explosión ═════════
function Extras.embers(folder, pos, radius)
	local p = newPart(Vector3.new(radius * 1.2, 0.5, radius * 1.2), CFG.WHITE, 1, pos + Vector3.new(0, 2, 0), folder)
	local e = addParticles(p, {
		Color = CSQ(0, CFG.WHITE, 0.4, CFG.CYAN, 1, CFG.BLUE),
		Size = NSQ(0, 0.7, 0.6, 0.4, 1, 0),
		Transparency = NSQ(0, 0, 0.7, 0.2, 1, 1),
		Lifetime = NumberRange.new(1.6, 3.2),
		Rate = 0,
		Speed = NumberRange.new(25, 70),
		Acceleration = Vector3.new(0, -28, 0),
		SpreadAngle = Vector2.new(50, 50),
		Shape = Enum.ParticleEmitterShape.Disc,
		ShapeStyle = Enum.ParticleEmitterShapeStyle.Volume,
		EmissionDirection = Enum.NormalId.Top,
		LightEmission = 1,
		Texture = CFG.PARTICLE_SPARK_TEXTURE or "",
	})
	e:Emit(math.floor(140 * mult))
	Debris:AddItem(p, 4)
end

return Extras
