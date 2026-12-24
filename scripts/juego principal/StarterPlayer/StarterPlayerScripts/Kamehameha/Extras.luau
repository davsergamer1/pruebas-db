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
local Epico = require(script.Parent.Epico)

local newPart, newBall, addLight, addParticles, CSQ, NSQ, TW, ES, ED =
	Utils.newPart, Utils.newBall, Utils.addLight, Utils.addParticles,
	Utils.CSQ, Utils.NSQ, Utils.TW, Utils.ES, Utils.ED

local Extras = {}

local mult = CFG.MULT -- sigue al modo de gráficos

-- Humo dibujado: cada partícula sale con uno de los 4 dibujos
-- Humo pegado a la cámara: casi transparente y más pequeño, para que nunca tape la pantalla
local function clearNear(e, pos, reach)
	local cam = Workspace.CurrentCamera
	local d = cam and (cam.CFrame.Position - pos).Magnitude or 1e3
	local k = 1 - math.clamp((d - reach * 0.6) / (reach * 0.8 + 8), 0, 1) -- 1 = la cámara está dentro
	if k <= 0 then return e end
	local tr, sz = {}, {}
	for i, kp in ipairs(e.Transparency.Keypoints) do tr[i] = NumberSequenceKeypoint.new(kp.Time, math.max(kp.Value, 0.82 * k)) end
	for i, kp in ipairs(e.Size.Keypoints) do sz[i] = NumberSequenceKeypoint.new(kp.Time, kp.Value * (1 - 0.45 * k)) end
	e.Transparency, e.Size = NumberSequence.new(tr), NumberSequence.new(sz)
	return e
end

local function animeSmoke(e)
	e.Texture = CFG.TEX.SMOKE
	e.FlipbookLayout = Enum.ParticleFlipbookLayout.Grid2x2
	e.FlipbookMode = Enum.ParticleFlipbookMode.Random
	e.Rotation = NumberRange.new(0, 360)
	e.LightEmission = 0
	e.LightInfluence = 0.6
	e.Orientation, e.Squash = Enum.ParticleOrientation.FacingCamera, NumberSequence.new(0)
	Utils.softSmoke(e)
	return e
end
Extras.animeSmoke = animeSmoke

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
	flashGui.ScreenInsets = Enum.ScreenInsets.None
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
	f.BackgroundTransparency = 1 - (peak or 0.5) * 0.4
	TW(f, {BackgroundTransparency = 1}, (tIn or 0.05) + (tOut or 0.35), ES.Quad, ED.Out)
end

-- ═════════ Grietas en el suelo ═════════
-- ¿Cae en el agua? Ahí no hay polvo, grietas ni rocas (el agua la mueve AguaKi)
local waterRay = RaycastParams.new()
waterRay.FilterType = Enum.RaycastFilterType.Include
function Extras.overWater(pos)
	waterRay.FilterDescendantsInstances = {workspace.Terrain, workspace:FindFirstChild("Oceano", true)}
	local hit = workspace:Raycast(pos + Vector3.new(0, 1.5, 0), Vector3.new(0, -10, 0), waterRay)
	return hit ~= nil and (hit.Material == Enum.Material.Water or hit.Instance.Name == "Mar")
end

function Extras.groundCracks(folder, pos, radius, _, color)
	if Extras.overWater(pos) then return end
	local CFG = Utils.kiFor(folder)
	-- busca el suelo: la marca se pega a él con su inclinación
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	local ignore = {folder}
	for _, plr in ipairs(Players:GetPlayers()) do ignore[#ignore + 1] = plr.Character end
	ignore[#ignore + 1] = Workspace:FindFirstChild("NPCs")
	params.FilterDescendantsInstances = ignore
	local hit = Workspace:Raycast(pos + Vector3.new(0, 3, 0), Vector3.new(0, -14, 0), params)
	if not hit or hit.Material == Enum.Material.Water then return end -- en el agua no quedan grietas (ver AguaKi)
	local n = hit.Normal
	radius = Utils.fitRadius(hit.Position, n, radius, params)
	local burn, burnF = Utils.sheet(CFG.TEX.SCORCH, hit.Position + n * 0.07, n, radius * 0.5, Color3.fromRGB(52, 42, 38), folder)
	for _, d in ipairs(burnF) do d.Transparency = 0.45 end -- la tierra se tuesta, no se vuelve un disco negro
	local crack, crackF = Utils.sheet(CFG.TEX.CRACKS, hit.Position + n * 0.12, n, radius * 0.5, (color or CFG.CYAN):Lerp(CFG.WHITE, 0.15), folder, 1.1)
	burn.Name, crack.Name = "Scorch", "Cracks"
	TW(burn, {Size = Vector3.new(radius * 1.5, 0.05, radius * 1.5)}, 0.3, ES.Exponential, ED.Out)
	TW(crack, {Size = Vector3.new(radius * 1.55, 0.05, radius * 1.55)}, 0.22, ES.Exponential, ED.Out)
	task.delay(0.35, function() for _, d in ipairs(crackF) do TW(d, {Transparency = 1}, 0.9, ES.Sine) end end)
	task.delay(2.6, function() for _, d in ipairs(burnF) do TW(d, {Transparency = 1}, 1.6, ES.Sine) end end)
	Debris:AddItem(crack, 2.4)
	Debris:AddItem(burn, 4.4)
end

-- ═════════ Estallido de lanzamiento ═════════
function Extras.launchBurst(folder, handPos, dir)
	local CFG = Utils.kiFor(folder)
	-- anillos que salen disparados hacia adelante desde las manos
	for i = 0, 0 do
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
	local CFG = Utils.kiFor(folder)
	local core = newBall(1.6, CFG.WHITE, 1, startPos, folder)
	local glow = newBall(3.5, CFG.CYAN, 1, startPos, folder)
	local orbe = Utils.energyOrb(core, CFG.BLUE, CFG.CYAN) -- cabeza del rayo: un bulbo más ancho que el haz
	addLight(core, 3.5, 32, CFG.GLOW)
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
		core.Size = Vector3.new(1, 1, 1) * 3.2 * (headScale or 1) * pulse
		glow.Size = Vector3.new(1, 1, 1) * 6.5 * (headScale or 1) * pulse
		orbe.resize(8.6 * (headScale or 1) * pulse)
	end)
	task.delay(duration - 0.4, function()
		if core.Parent then
			pe.Enabled = false
			orbe.fade(0.35)
		end
	end)
	Debris:AddItem(core, duration + 0.1)
	Debris:AddItem(glow, duration + 0.1)
end

-- ═════════ Humo / hongo ═════════
-- `tint` (opcional): color del ki, que ilumina el humo recién salido; luego coge el polvo del suelo
function Extras.smokeCloud(folder, pos, scale, tint)
	if Extras.overWater(pos) then return end
	local CFG = Utils.kiFor(folder)
	local rp = RaycastParams.new()
	rp.FilterType = Enum.RaycastFilterType.Include
	rp.FilterDescendantsInstances = {Workspace.Terrain}
	local under = Workspace:Raycast(pos + Vector3.new(0, 4, 0), Vector3.new(0, -40, 0), rp)
	local dust = under and under.Material ~= Enum.Material.Water and Utils.soil(Workspace.Terrain:GetMaterialColor(under.Material)) or Color3.fromRGB(170, 164, 160)
	if under and under.Material == Enum.Material.Water then
		dust = Color3.fromRGB(206, 232, 246) -- vapor
	else
		local dh, ds, dv = dust:ToHSV()
		dust = Color3.fromHSV(dh, math.min(ds, 0.45), math.clamp(dv, 0.55, 0.8))
	end
	local lit = CFG.WHITE:Lerp(tint or CFG.WHITE, 0.45)
	local warm = Color3.fromRGB(240, 236, 232):Lerp(dust, 0.45)
	local p = newBall(1, CFG.WHITE, 1, pos, folder)
	local e = addParticles(p, {
		Color = CSQ(0, lit, 0.3, warm, 1, dust:Lerp(Color3.new(0, 0, 0), 0.2)),
		Size = NSQ(0, scale * 0.6, 0.4, scale * 1.6, 1, scale * 2.6),
		Transparency = NSQ(0, 1, 0.12, 0.3, 0.6, 0.5, 1, 1),
		Lifetime = NumberRange.new(1.4, 2.6),
		Rate = 0,
		Speed = NumberRange.new(8, 26),
		Acceleration = Vector3.new(0, 7, 0),
		SpreadAngle = Vector2.new(0, 180),
		RotSpeed = NumberRange.new(-40, 40),
		LightEmission = 0.15,
		LightInfluence = 1,
		Drag = 1.4,
	})
	clearNear(animeSmoke(e), pos, scale * 3)
	e:Emit(math.floor(12 * mult))
	-- tallo del hongo
	local stem = newBall(1, CFG.WHITE, 1, pos, folder)
	local e2 = addParticles(stem, {
		Color = CSQ(0, lit, 0.35, warm, 1, dust:Lerp(Color3.new(0, 0, 0), 0.15)),
		Size = NSQ(0, scale * 0.5, 1, scale * 1.4),
		Transparency = NSQ(0, 0, 0.6, 0.15, 1, 1),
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
	clearNear(animeSmoke(e2), pos, scale * 3)
	e2:Emit(math.floor(7 * mult))
	Debris:AddItem(p, 4)
	Debris:AddItem(stem, 4)
end

-- ═════════ Escombros ═════════
function Extras.debris(folder, pos, count, power, tint)
	if Extras.overWater(pos) then return end
	local CFG = Utils.kiFor(folder)
	count = math.floor((count or 24) * mult)
	-- las rocas salen del color del suelo que se rompe
	local rp = RaycastParams.new()
	rp.FilterType = Enum.RaycastFilterType.Include
	rp.FilterDescendantsInstances = {Workspace.Terrain}
	local under = Workspace:Raycast(pos + Vector3.new(0, 4, 0), Vector3.new(0, -40, 0), rp)
	if under and under.Material == Enum.Material.Water then return end -- del agua no saltan piedras
	local ground = under and Utils.soil(Workspace.Terrain:GetMaterialColor(under.Material)) or Color3.fromRGB(110, 104, 98)
	for i = 1, count do
		local s = 0.6 + math.random() * 2.2
		local rock = Utils.rock()
		rock.Anchored = false
		rock.Size = Vector3.new(s, s * (0.6 + math.random() * 0.5), s)
		rock.Color = ground:Lerp(Color3.new(0, 0, 0), math.random() * 0.35)
		rock.Massless = false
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

		-- estela de ki que va soltando la roca
		local fire = addParticles(rock, {
			Texture = Utils.GLOW, Color = ColorSequence.new((tint or CFG.CYAN):Lerp(CFG.WHITE, 0.4), tint or CFG.BLUE), Size = NSQ(0, s * 0.8, 1, 0), Transparency = NSQ(0, 0.65, 1, 1),
			Lifetime = NumberRange.new(0.25, 0.4), Speed = NumberRange.new(0), Rate = 26 * mult, LightEmission = 1,
		})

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
	local CFG = Utils.kiFor(folder)
	local anchor = newPart(Vector3.new(0.2, 0.2, 0.2), CFG.CYAN, 1, getCenter(), folder)
	local e = addParticles(anchor, {
		Color = CSQ(0, CFG.WHITE, 0.4, CFG.CYAN, 1, CFG.BLUE),
		Size = NSQ(0, 0.55, 1, 0.15),
		Transparency = NSQ(0, 1, 0.3, 0.1, 0.8, 0.2, 1, 1),
		Orientation = Enum.ParticleOrientation.VelocityParallel, Squash = NSQ(0, -2.8, 1, -1.8), -- líneas rectas hacia la esfera
		Texture = Utils.GLOW or "",
		Lifetime = NumberRange.new(0.5, 0.8),
		Rate = 0,
		Speed = NumberRange.new(12, 18),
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
	local CFG = Utils.kiFor(folder)
	n = math.max(1, math.ceil((n or 8) * 0.5 * mult))
	local p = newPart(Vector3.new(0.2, 0.2, 0.2), CFG.WHITE, 1, pos, folder)
	p.CanQuery, p.CanTouch = false, false
	life = life or 0.12
	local e = addParticles(p, {
		Texture = CFG.BOLT_TEXTURE, Color = ColorSequence.new((colorB or CFG.WHITE):Lerp(CFG.WHITE, 0.4), colorA or CFG.CYAN), Size = NSQ(0, len * 0.9, 1, len * 1.25), Transparency = NSQ(0, 0, 0.5, 0.25, 1, 1),
		Lifetime = NumberRange.new(life * 0.8, life * 1.5), Speed = NumberRange.new(0), Rotation = NumberRange.new(0, 360), LightEmission = 1, LightInfluence = 0, ZOffset = 1.5, Rate = 0,
	})
	for i = 1, n do task.delay((i - 1) * 0.06 + math.random() * 0.04, function() if e.Parent then e:Emit(1) end end) end
	Debris:AddItem(p, n * 0.06 + life * 1.5 + 0.2)
end

-- ═════════ Aura brillante sobre el cuerpo (Highlight) ═════════
-- Contorno + relleno cian que se intensifica al cargar y da un destello
-- al disparar. Dura carga + haz y luego se desvanece.
function Extras.bodyGlow(character, chargeTime)
	local CFG = Utils.kiFor(character)
	if character:GetAttribute("KiEscala") then return end -- en un gigante lo tapaba entero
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
	TW(h, {FillTransparency = 0.97, OutlineTransparency = 0.88}, chargeTime, ES.Quad, ED.In)
	-- seguro: si el disparo nunca llega (cancelado o rechazado) se apaga solo
	task.delay(chargeTime + (CFG.MAX_HOLD or 1.5) + 4, function()
		if h.Parent then h:Destroy() end
	end)
end

-- Al disparar: destello, y se apaga cuando termina el haz
function Extras.bodyGlowFire(character, beamDur)
	local CFG = Utils.kiFor(character)
	local h = character and character:FindFirstChild("KiBodyGlow")
	if not h then return end
	h.FillTransparency = 0.95
	h.OutlineTransparency = 0.55
	TW(h, {FillTransparency = 0.97, OutlineTransparency = 0.88}, 0.45, ES.Sine, ED.Out)
	task.delay(beamDur, function()
		if not h.Parent then return end
		TW(h, {FillTransparency = 1, OutlineTransparency = 1}, 0.6, ES.Sine, ED.Out)
		Debris:AddItem(h, 0.7)
	end)
end

function Extras.clearBodyGlow(character)
	local CFG = Utils.kiFor(character)
	local h = character and character:FindFirstChild("KiBodyGlow")
	if h then h:Destroy() end
	local au = character and character:FindFirstChild("HumanoidRootPart") and character.HumanoidRootPart:FindFirstChild("KiAura")
	if au then au:Destroy() end
end

-- ═════════ Llamas de aura alrededor del cuerpo (crecen con la carga) ═════════
local function auraEmitter(parent, name, color, size, speed, life, rate, spread)
	local e = Instance.new("ParticleEmitter")
	e.Name = name
	e.Texture = Utils.GLOW or "rbxasset://textures/particles/sparkles_main.dds"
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
	local CFG = Utils.kiFor(character)
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if not root then return end
	local old = root:FindFirstChild("KiAura")
	if old then old:Destroy() end
	local at = Instance.new("Attachment")
	at.Name = "KiAura"
	at.Position = Vector3.new(0, -2.6, 0)
	at.Parent = root
	local flames = auraEmitter(at, "Flames", CFG.CYAN, 3.4, 10, 0.9, 34 * mult, 7)
	-- llamas dibujadas, por detrás del cuerpo: el personaje se ve siempre
	flames.Texture = "rbxassetid://100742153418449"
	flames.FlipbookLayout, flames.FlipbookMode = Enum.ParticleFlipbookLayout.Grid2x2, Enum.ParticleFlipbookMode.Random
	flames.Rotation, flames.Orientation = NumberRange.new(-90), Enum.ParticleOrientation.VelocityParallel
	flames.Color = ColorSequence.new(Color3.fromRGB(40, 150, 255), Color3.fromRGB(120, 225, 255))
	flames.LightEmission, flames.ZOffset = 0.3, -2
	local embers = auraEmitter(at, "Embers", CFG.CYAN, 0.55, 16, 1.2, 34 * mult, 14)
	embers.Texture, embers.Orientation, embers.Squash = CFG.PARTICLE_SPARK_TEXTURE or "", Enum.ParticleOrientation.VelocityParallel, NSQ(0, -2.8, 1, -1.8)
	-- el ritmo de llamas sube con la carga
	TW(flames, {Rate = flames:GetAttribute("BaseRate")}, chargeTime, ES.Quad, ED.In)
	TW(embers, {Rate = embers:GetAttribute("BaseRate")}, chargeTime, ES.Quad, ED.In)
	task.delay(chargeTime + (CFG.MAX_HOLD or 1.5) + 4, function()
		if at.Parent then at:Destroy() end
	end)
end

-- Al disparar: explosión de llamas y se apagan poco a poco mientras dura el haz
function Extras.auraFire(character, beamDur)
	local CFG = Utils.kiFor(character)
	local root = character and character:FindFirstChild("HumanoidRootPart")
	local at = root and root:FindFirstChild("KiAura")
	if not at then return end
	for _, e in ipairs(at:GetChildren()) do
		if e:IsA("ParticleEmitter") then
			e:Emit(math.floor((e.Name == "Flames" and 14 or 40) * mult))
			e.Rate = (e:GetAttribute("BaseRate") or 40) * 1.6
			TW(e, {Rate = 0}, beamDur, ES.Quad, ED.In)
		end
	end
	task.delay(beamDur + 2, function()
		if at.Parent then at:Destroy() end
	end)
end

-- ═════════ Pilar de luz vertical en el impacto ═════════
-- Columna de energía: láminas con textura que suben y siempre miran a la cámara (bordes suaves, no cajas)
function Extras.lightPillar(folder, pos, k, tint)
	local CFG = Utils.kiFor(folder)
	k = k or 1
	local function column(radius, height, color, trans, life, glow)
		local base = newPart(Vector3.new(0.2, 0.2, 0.2), color, 1, pos, folder)
		base.CanQuery, base.CanTouch = false, false
		local a0, a1 = Instance.new("Attachment"), Instance.new("Attachment")
		a0.Position = Vector3.new(0, -1, 0)
		a1.Position = Vector3.new(0, height, 0)
		a0.Parent, a1.Parent = base, base
		for layer = 1, 2 do
			local b = Instance.new("Beam")
			b.Attachment0, b.Attachment1 = a0, a1
			b.FaceCamera = true
			b.Texture = glow > 0.5 and CFG.TEX.COLUMN or CFG.TEX.HAZ
			b.TextureMode = Enum.TextureMode.Wrap
			b.TextureLength = radius * (5 + layer * 2)
			b.TextureSpeed = 2 + layer
			b.Color = ColorSequence.new(color)
			b.Transparency = NSQ(0, trans, 0.55, trans + 0.1, 1, 1)
			b.LightEmission, b.LightInfluence, b.Brightness = glow, 0, glow > 0.5 and 1.6 or 1.1 -- el color va por fuera y el blanco solo en el centro
			b.Segments = 1
			b.ZOffset = layer
			b.Width0, b.Width1 = radius * 0.6, radius * 0.4
			b.Parent = base
			local w = radius * (layer == 1 and 4.4 or 2.8)
			TW(b, {Width0 = w, Width1 = w * 0.7}, life * 0.25, ES.Back, ED.Out)
			task.delay(life * 0.35, function()
				if b.Parent then TW(b, {Width0 = 0, Width1 = 0}, life * 0.65, ES.Quad, ED.In) end
			end)
		end
		Debris:AddItem(base, life + 0.2)
	end
	local h, s = (tint or CFG.CYAN):ToHSV() -- por fuera, el tono bien vivo (los pálidos se queman a blanco)
	column(7 * k, 110 * k, s > 0.08 and Color3.fromHSV(h, math.max(s, 0.8), 1) or tint, 0.2, 1.3, 0.35)
	column(2.4 * k, 130 * k, CFG.WHITE, 0.1, 1.0, 0.9)
end

-- ═════════ Rastro de energía que queda tras el haz ═════════
function Extras.beamAfterglow(from, to, power, character)
	local CFG = Utils.kiFor(character)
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
	e.Texture = Utils.GLOW or "rbxasset://textures/particles/sparkles_main.dds"
	e.LightEmission = 1
	e.LightInfluence = 0
	e.Color = ColorSequence.new(CFG.WHITE, CFG.CYAN)
	e.Size = NumberSequence.new({NumberSequenceKeypoint.new(0, 0.9), NumberSequenceKeypoint.new(1, 0)})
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
	local CFG = Utils.kiFor(folder)
	local disc, caras = Utils.sheet(Utils.GLOW, Vector3.new(root.Position.X, footY + 0.12, root.Position.Z), Vector3.yAxis, 2, CFG.CYAN, folder)

	local t0 = tick()
	local conn
	conn = RunService.Heartbeat:Connect(function()
		if not disc.Parent or not root.Parent then conn:Disconnect(); return end
		local el = tick() - t0
		local t = math.clamp(el / CFG.CHARGE_TIME, 0, 1)
		local r = (2 + 4.5 * t) * (1 + math.sin(el * 5) * 0.06)
		disc.Size = Vector3.new(r * 4, 0.05, r * 4)
		disc.Position = Vector3.new(root.Position.X, footY + 0.12, root.Position.Z)
		for _, d in ipairs(caras) do d.Transparency = 0.72 - 0.22 * t + math.sin(el * 13) * 0.05 end
	end)

	task.spawn(function()
		local interval = 1.1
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
	local CFG = Utils.kiFor(folder)
	local dist = (b - a).Magnitude
	local p = newPart(Vector3.new(CFG.BEAM_RADIUS * 1.6, CFG.BEAM_RADIUS * 1.6, dist), CFG.CYAN, 1, nil, folder)
	p.CFrame = CFrame.lookAt(a, b) * CFrame.new(0, 0, -dist / 2)
	local e = addParticles(p, {
		Color = CSQ(0, CFG.WHITE, 0.4, CFG.CYAN, 1, CFG.BLUE),
		Size = NSQ(0, 0.8, 0.5, 0.5, 1, 0),
		Transparency = NSQ(0, 0, 0.7, 0.3, 1, 1),
		Lifetime = NumberRange.new(0.3, 0.7),
		Rate = 0,
		Speed = NumberRange.new(70, 130),
		SpreadAngle = Vector2.new(3, 3),
		EmissionDirection = Enum.NormalId.Front, Orientation = Enum.ParticleOrientation.VelocityParallel, Squash = NSQ(0, -2.6, 1, -2), -- rayas que corren con el rayo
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
	local CFG = Utils.kiFor(character)
	local h = character and character:FindFirstChild("KiBodyGlow")
	if not h then return end
	h.FillTransparency = 0.78
	h.OutlineTransparency = 0.75
	TW(h, {FillTransparency = 0.93 - 0.02 * (level or 0), OutlineTransparency = 0.85 - 0.06 * (level or 0)}, 0.4, ES.Sine, ED.Out)
end

-- ═════════ Viento de ki: columna de rayas que sube del suelo ═════════
function Extras.chargeWind(folder, root, footY)
	local CFG = Utils.kiFor(folder)
	local part = newPart(Vector3.new(8, 0.2, 8), CFG.CYAN, 1, Vector3.new(root.Position.X, footY, root.Position.Z), folder)
	local e = addParticles(part, {
		Color = CSQ(0, CFG.WHITE, 0.5, CFG.CYAN, 1, CFG.BLUE),
		Size = NSQ(0, 0.3, 0.5, 0.8, 1, 0),
		Transparency = NSQ(0, 0.4, 0.6, 0.45, 1, 1),
		Lifetime = NumberRange.new(0.6, 1.1),
		Rate = 0,
		Speed = NumberRange.new(14, 26),
		Acceleration = Vector3.new(0, 14, 0),
		SpreadAngle = Vector2.new(6, 6),
		Shape = Enum.ParticleEmitterShape.Disc,
		ShapeStyle = Enum.ParticleEmitterShapeStyle.Volume,
		Orientation = Enum.ParticleOrientation.VelocityParallel,
		Squash = NSQ(0, -3, 1, -2.2), -- rayas finas que suben
		Texture = CFG.PARTICLE_SPARK_TEXTURE or "",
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
	if Extras.overWater(pos) then return end
	local CFG = Utils.kiFor(folder)
	local p = newPart(Vector3.new(0.2, 0.2, 0.2), CFG.WHITE, 1, pos, folder)
	p.CanQuery, p.CanTouch = false, false
	local tierra = (Utils.groundColor(pos) or Color3.fromRGB(140, 132, 122)):Lerp(Color3.fromRGB(150, 142, 132), 0.5)
	-- 12 bocas alrededor: el polvo corre a ras del suelo hacia afuera
	local n = CFG.LOW_END and 8 or 12
	for a = 1, n do
		local at = Instance.new("Attachment")
		at.CFrame = CFrame.Angles(0, a / n * math.pi * 2, 0) * CFrame.new(0, radius * 0.08, -radius * 0.35)
		at.Parent = p
		local e = addParticles(at, {
			Color = CSQ(0, tierra:Lerp(CFG.WHITE, 0.3), 1, tierra),
			Size = NSQ(0, radius * 0.1, 0.35, radius * 0.3, 1, radius * 0.44),
			Transparency = NSQ(0, 0.4, 0.5, 0.62, 1, 1),
			Lifetime = NumberRange.new(0.9, 1.7),
			Rate = 0,
			Speed = NumberRange.new(radius * 1.4, radius * 2.6),
			Drag = 3.2,
			Acceleration = Vector3.new(0, 3, 0),
			SpreadAngle = Vector2.new(9, 9),
			EmissionDirection = Enum.NormalId.Front,
			RotSpeed = NumberRange.new(-40, 40),
		})
		clearNear(animeSmoke(e), pos, radius * 1.6)
		e:Emit(math.max(1, math.floor(2 * mult)))
	end
	Debris:AddItem(p, 4)
end

-- ═════════ TUBO 3D del haz (el volumen sólido del Kamehameha) ═════════
-- 3 cilindros neón concéntricos: núcleo blanco, capa cian, borde azul
-- translúcido. Crece desde las manos, se hincha con overshoot al salir,
-- late con ruido, y sobre él viajan "bulbos" de energía hacia el objetivo.
function Extras.beamTube(folder, a, b, duration)
	local CFG = Utils.kiFor(folder)
	local BW = (CFG.BEAM_WIDTH_SCALE or 1.35) * widthMul
	local dist = (b - a).Magnitude
	local base = CFrame.lookAt(a, b)
	local GROW = 0.28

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
		{part = cyl(CFG.WHITE, 0.00, 3.3 * BW), diam = 3.3 * BW, noise = 0.06, seed = 1.0, c0 = CFG.WHITE, c1 = CFG.WHITE},
		{part = cyl(CFG.CYAN,  0.6, 4.2 * BW), diam = 4.2 * BW, noise = 0.08, seed = 2.0, c0 = CFG.CYAN, c1 = CFG.WHITE},
	}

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

	end)
end

-- ═════════ Hilos de energía que serpentean dentro del haz ═════════
function Extras.beamStreaks(folder, a, b, duration)
	local CFG = Utils.kiFor(folder)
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
				local amp = 0.7 * BW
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
	local CFG = Utils.kiFor(folder)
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
		if dist * f < 26 then continue end -- junto a quien dispara tapaba el rayo
		task.delay(growTime * f, function()
			if not folder.Parent then return end
			local hit = Workspace:Raycast(p + Vector3.new(0, 30, 0), Vector3.new(0, -90, 0), params)
			if not hit then return end
			local puff = newPart(Vector3.new(0.5, 0.5, 0.5), CFG.WHITE, 1, hit.Position + Vector3.new(0, 0.6, 0), folder)
			local e = addParticles(puff, {
				Color = CSQ(0, Color3.fromRGB(235, 245, 255), 1, Color3.fromRGB(110, 120, 135)),
				Size = NSQ(0, 1.4, 0.5, 3.2, 1, 4.6),
				Transparency = NSQ(0, 0.55, 0.6, 0.7, 1, 1),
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
			clearNear(animeSmoke(e), hit.Position, 8)
			e:Emit(math.floor(7 * mult) + 2)
			Debris:AddItem(puff, 3)
			if i % 3 == 0 then
				Extras.debris(folder, hit.Position, 3, 35)
			end
		end)
	end
end

-- ═════════ Resplandor (sprites grandes) en la mano y en la punta ═════════
function Extras.beamFlares(folder, a, b, duration)
	local CFG = Utils.kiFor(folder)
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
			Texture = Utils.GLOW or "rbxasset://textures/particles/sparkles_main.dds",
			LightEmission = 1,
			ZOffset = 2,
		})
		task.delay(delay, function()
			if e.Parent then e.Rate = 24 * math.max(CFG.PART_MULT, 0.5) end
		end)
		task.delay(math.max(duration - 0.4, 0.1), function()
			if e.Parent then e.Enabled = false end
		end)
	end
	sprite(a, 7 * BW * (CFG.FLARE_SCALE or 1), 0)
	sprite(b, 13 * BW * (CFG.FLARE_SCALE or 1), 0.28)
end

-- ═════════ Destrucción continua en el punto donde pega el haz ═════════
-- Mientras dura el haz: fuego de ki y humo saliendo del punto de impacto,
-- aros de choque que se repiten, rocas y rayos.
function Extras.beamImpactLoop(folder, pos, duration)
	local CFG = Utils.kiFor(folder)
	task.delay(0.28, function()
		if not folder.Parent then return end
		local anchor = newPart(Vector3.new(0.5, 0.5, 0.5), CFG.WHITE, 1, pos, folder)
		addLight(anchor, 4, 45, CFG.GLOW) -- más luz borraba el suelo y a los personajes cercanos

		local fireE = addParticles(anchor, {
			Texture = Utils.FLAMES, FlipbookLayout = Enum.ParticleFlipbookLayout.Grid2x2, FlipbookMode = Enum.ParticleFlipbookMode.Random,
			Rotation = NumberRange.new(-90), Orientation = Enum.ParticleOrientation.VelocityParallel,
			Color = CSQ(0, CFG.CYAN, 0.4, CFG.CYAN:Lerp(CFG.BLUE, 0.5), 1, CFG.BLUE),
			Size = NSQ(0, 5, 0.4, 11, 1, 3),
			Transparency = NSQ(0, 0.25, 0.6, 0.5, 1, 1),
			Lifetime = NumberRange.new(0.4, 0.9),
			Rate = 55 * mult,
			Speed = NumberRange.new(20, 55),
			SpreadAngle = Vector2.new(60, 60),
			EmissionDirection = Enum.NormalId.Top,
			LightEmission = 0.5,
		})
		local smokeE = addParticles(anchor, {
			Color = CSQ(0, Color3.fromRGB(220, 232, 245), 1, Color3.fromRGB(70, 78, 92)),
			Size = NSQ(0, 6, 0.5, 12, 1, 16),
			Transparency = NSQ(0, 0.45, 0.6, 0.6, 1, 1),
			Lifetime = NumberRange.new(1.0, 2.0),
			Rate = 13 * mult,
			Speed = NumberRange.new(10, 25),
			Acceleration = Vector3.new(0, 6, 0),
			SpreadAngle = Vector2.new(70, 70),
			EmissionDirection = Enum.NormalId.Top,
			RotSpeed = NumberRange.new(-40, 40),
			LightEmission = 0.1,
			LightInfluence = 1,
			Drag = 1.5,
		})
		clearNear(animeSmoke(smokeE), pos, 24)

		local t0 = tick()
		task.spawn(function()
			local i = 0
			while folder.Parent and tick() - t0 < duration - 0.5 do
				i = i + 1
				VFX.spawnExpandingRing(folder, pos + Vector3.new(0, 0.5, 0), Vector3.new(0, 1, 0),
					0, 12 + (i % 3) * 4, 0.45, (i % 2 == 0) and CFG.WHITE or CFG.CYAN)
				if i % 2 == 0 then Extras.debris(folder, pos, 4, 45) end
				Extras.lightningBolts(folder, pos + Vector3.new(0, 1, 0), 2, 8)
				task.wait(0.42)
			end
			if fireE.Parent then fireE.Enabled = false end
			if smokeE.Parent then smokeE.Enabled = false end
		end)
	end)
end

-- ═════════ Polvo de derrape: el cuerpo se clava al disparar ═════════
function Extras.skidDust(folder, basePos, backDir, ignore)
	local CFG = Utils.kiFor(folder)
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
	-- dos chorros hacia los lados: por el centro taparía al personaje (la cámara va detrás)
	for _, side in ipairs({-1, 1}) do
	local at = Instance.new("Attachment")
	at.CFrame = CFrame.Angles(0, math.rad(62 * side), 0) * CFrame.new(0, 0, -1.5)
	at.Parent = p
	local e = addParticles(at, {
		Color = CSQ(0, Color3.fromRGB(176, 168, 158), 1, Color3.fromRGB(120, 114, 108)),
		Size = NSQ(0, 0.8, 0.5, 2.2, 1, 3.4),
		Transparency = NSQ(0, 0.55, 0.6, 0.72, 1, 1),
		Lifetime = NumberRange.new(0.7, 1.3),
		Rate = 0,
		Speed = NumberRange.new(14, 34),
		Acceleration = Vector3.new(0, 3, 0),
		SpreadAngle = Vector2.new(14, 14),
		EmissionDirection = Enum.NormalId.Front,
		Drag = 2,
		RotSpeed = NumberRange.new(-60, 60),
		LightEmission = 0.1,
		LightInfluence = 1,
	})
	animeSmoke(e)
	e:Emit(math.floor(9 * mult) + 2)
	e.Rate = 12 * mult
	task.delay(0.6, function() if e.Parent then e.Enabled = false end end)
	end
	Debris:AddItem(p, 3)
end

-- ═════════ Brasas de ki que caen después de la explosión ═════════
function Extras.embers(folder, pos, radius)
	local CFG = Utils.kiFor(folder)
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

-- Estallido dibujado (estrella de golpe): relleno de color y centro blanco
function Extras.hitStar(folder, pos, size, color, life)
	local CFG = Utils.kiFor(folder)
	local p = newPart(Vector3.new(0.2, 0.2, 0.2), color, 1, pos, folder)
	p.CanQuery, p.CanTouch = false, false
	life = life or 0.2
	-- resplandor suave: color por fuera y blanco en el centro
	for i, c in ipairs({color, CFG.WHITE}) do
		local k = math.min(size, 16 + size * 0.25) * (i == 1 and 0.95 or 0.42) -- los grandes no lavan la escena: ahí mandan los rayos
		addParticles(p, {
			Texture = Utils.GLOW or "rbxasset://textures/particles/sparkles_main.dds",
			Color = ColorSequence.new(c), Size = NSQ(0, k * 0.4, 0.25, k, 1, k * 0.8), Transparency = NSQ(0, 0.1, 0.4, 0.35, 1, 1),
			Lifetime = NumberRange.new(life), Speed = NumberRange.new(0), Rotation = NumberRange.new(0, 360),
			LightEmission = 1, ZOffset = 1 + i * 0.4, Rate = 0,
		}):Emit(1)
	end
	Epico.rayos(folder, pos, size * 1.7, color, life * 1.3)
	-- chispas finas que salen disparadas y se frenan
	local s = math.clamp(size, 4, 60)
	addParticles(p, {
		Texture = CFG.PARTICLE_SPARK_TEXTURE or "rbxasset://textures/particles/sparkles_main.dds",
		Color = ColorSequence.new(CFG.WHITE, color), Size = NSQ(0, s * 0.045, 1, 0), Transparency = NSQ(0, 0, 0.6, 0.2, 1, 1),
		Lifetime = NumberRange.new(life * 0.9, life * 2), Speed = NumberRange.new(s * 1.4, s * 3.4), Drag = 5, SpreadAngle = Vector2.new(180, 180),
		Orientation = Enum.ParticleOrientation.VelocityParallel, Squash = NSQ(0, -2.5, 1, -1), LightEmission = 1, LightInfluence = 0, Rate = 0,
	}):Emit(math.max(4, math.floor(12 * (CFG.PART_MULT or 1))))
	Debris:AddItem(p, life * 2 + 0.2)
end

-- Llamas de ki que envuelven un rayo y corren con él (el borde vivo de los rayos de Dragon Ball)
function Extras.beamFlames(folder, a, b, duration, color, width, delay)
	local dist = (b - a).Magnitude
	if dist < 3 then return end
	local p = newPart(Vector3.new(width * 0.7, width * 0.7, dist * 0.9), color, 1, nil, folder)
	p.CanQuery, p.CanTouch = false, false
	p.CFrame = CFrame.lookAt(a, b) * CFrame.new(0, 0, -dist * 0.45)
	local es = {}
	for i, q in ipairs({{color, 1.5, -1.5}, {color:Lerp(CFG.WHITE, 0.6), 0.85, 0.4}}) do
		local e = Utils.kiFlames(p, q[1], width * q[2], 0.32, 95, 0, 3, q[3])
		e.Shape, e.ShapeStyle = Enum.ParticleEmitterShape.Box, Enum.ParticleEmitterShapeStyle.Volume
		es[i] = e
	end
	task.delay(delay or 0.25, function()
		for _, e in ipairs(es) do if e.Parent then e.Rate = math.clamp(dist * 1.1, 30, 130) * mult end end
	end)
	task.delay(math.max(duration - 0.35, 0.1), function()
		for _, e in ipairs(es) do if e.Parent then e.Enabled = false end end
	end)
end

-- Cúpula de ki: la explosión blanca que crece, tiembla y se deshace. El suelo la corta por abajo.
function Extras.kiDome(folder, pos, r, color, dur)
	local cam = Workspace.CurrentCamera
	local lejos = cam and (cam.CFrame.Position - pos).Magnitude or 1e3
	r = math.min(r, math.max(lejos * 0.55, 2)) -- de cerca no tapa la pantalla
	local h, s = color:ToHSV()
	local deep = s > 0.08 and Color3.fromHSV(h, math.max(s, 0.85), 1) or color
	local p = newPart(Vector3.new(0.2, 0.2, 0.2), color, 1, pos, folder)
	p.CanQuery, p.CanTouch = false, false
	-- luz tumbada en el suelo: funde el corte de la cúpula con el terreno
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Include
	params.FilterDescendantsInstances = {Workspace.Terrain}
	local suelo = Workspace:Raycast(pos + Vector3.new(0, 4, 0), Vector3.new(0, -4 - r * 0.6, 0), params)
	if suelo then
		p.Position = Vector3.new(pos.X, math.max(pos.Y, suelo.Position.Y + r * 0.45), pos.Z) -- medio enterrada: el corte queda dentro de la luz del suelo
		for i, q in ipairs({{deep, 5}, {color:Lerp(CFG.WHITE, 0.5), 2.8}}) do
			local luz, caras = Utils.sheet(Utils.GLOW, suelo.Position + suelo.Normal * (0.25 + i * 0.1), suelo.Normal, r, q[1], folder)
			TW(luz, {Size = Vector3.new(r * q[2], 0.05, r * q[2])}, dur * 0.45, ES.Quint, ED.Out)
			for _, d in ipairs(caras) do
				d.Color3 = Color3.new(q[1].R * 2, q[1].G * 2, q[1].B * 2) -- que brille aunque esté a la sombra
				d.Transparency = 0.25
				TW(d, {Transparency = 1}, dur, ES.Quart, ED.In)
			end
			Debris:AddItem(luz, dur + 0.1)
		end
	end
	Debris:AddItem(p, dur + 0.2)
	Epico.explosion(folder, pos + Vector3.new(0, r * 0.15, 0), r, color)
end

-- El mundo se oscurece mientras TÚ cargas (solo en tu pantalla) y vuelve al soltar
function Extras.tension(folder, character, color, time, rayos)
	if character ~= Players.LocalPlayer.Character then return end
	local cc = Instance.new("ColorCorrectionEffect")
	cc.Name = "KiTension"
	cc.Parent = game:GetService("Lighting")
	local hora = game:GetService("Lighting").ClockTime
	local dia = rayos and hora > 6 and hora < 18 -- de día se oscurece más, para que los rayos resalten; de noche ya resaltan
	TW(cc, {Brightness = dia and -0.15 or -0.09, Contrast = dia and 0.26 or 0.12, TintColor = CFG.WHITE:Lerp(color, 0.14)}, time, ES.Quad, ED.Out)
	folder.Destroying:Once(function()
		TW(cc, {Brightness = 0, Contrast = 0, TintColor = CFG.WHITE}, 0.35)
		Debris:AddItem(cc, 0.4)
	end)
end

-- Media luna de energía que sale volando en la dirección del corte
function Extras.slash(folder, pos, dir, tilt, size, travel, dur, color)
	local CFG = Utils.kiFor(folder)
	local side = dir:Cross(Vector3.yAxis)
	side = side.Magnitude > 0.05 and side.Unit or Vector3.xAxis
	local n = (CFrame.fromAxisAngle(dir, tilt) * side:Cross(dir)).Unit
	for f = 1, 2 do -- una lámina por cara, para que el corte apunte igual desde los dos lados
		local up = (f == 1) and n or -n
		local p = newPart(Vector3.new(size * 0.5, size * 0.5, 0.05), color, 1, nil, folder)
		p.CanQuery, p.CanTouch = false, false
		p.CFrame = CFrame.fromMatrix(pos, dir, up:Cross(dir).Unit, up)
		local d = Instance.new("Decal")
		d.Face, d.Texture = Enum.NormalId.Back, CFG.TEX.SLASH
		d.Color3 = Color3.new(color.R * 2, color.G * 2, color.B * 2)
		d.Parent = p
		TW(p, {Size = Vector3.new(size, size, 0.05), CFrame = p.CFrame + dir * travel}, dur, ES.Quart, ED.Out)
		TW(d, {Transparency = 1}, dur, ES.Quad, ED.In)
		Debris:AddItem(p, dur + 0.1)
	end
end

-- Precarga: así el primer golpe o disparo ya sale con sus dibujos
task.spawn(function()
	local list, vistos = {}, {}
	-- Se quedan puestos toda la partida, casi invisibles y de 4 píxeles: si nadie los usa el motor los suelta,
	-- y el primer rayo salía como un bloque liso hasta que volvían a cargar
	local gui = Instance.new("ScreenGui")
	gui.Name, gui.ResetOnSpawn, gui.DisplayOrder = "DibujosListos", false, -100
	local function guarda(id)
		if type(id) ~= "string" or id == "" or vistos[id] then return end
		vistos[id] = true
		local i = Instance.new("ImageLabel")
		i.BackgroundTransparency, i.ImageTransparency, i.Image = 1, 0.99, id
		i.Size, i.Position = UDim2.fromOffset(4, 4), UDim2.fromOffset(#list * 5, 0)
		i.Parent = gui
		list[#list + 1] = i
	end
	for _, id in pairs(CFG.TEX) do guarda(id) end
	guarda(Utils.GLOW)
	guarda("rbxassetid://102561496775638") -- barra del choque
	guarda(CFG.PARTICLE_SPARK_TEXTURE)
	gui.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")
	pcall(function() game:GetService("ContentProvider"):PreloadAsync(list) end)
	-- Los rayos y partículas cargan su dibujo aparte de la interfaz: una muestra diminuta de cada uno, casi transparente,
	-- viaja delante de la cámara para que el primer poder ya salga dibujado
	local muestra = Instance.new("Part")
	muestra.Name, muestra.Anchored, muestra.CanCollide, muestra.CanQuery, muestra.CanTouch = "MuestraDibujos", true, false, false, false
	muestra.Transparency, muestra.Size, muestra.CastShadow = 1, Vector3.one * 0.1, false
	local n = 0
	for id in pairs(vistos) do
		local x = -6 + n * 0.6
		local a0, a1 = Instance.new("Attachment"), Instance.new("Attachment")
		a0.Position, a1.Position = Vector3.new(x, -5, 0), Vector3.new(x, -4.5, 0)
		a0.Parent, a1.Parent = muestra, muestra
		local b = Instance.new("Beam")
		b.Attachment0, b.Attachment1, b.Texture, b.FaceCamera, b.Segments = a0, a1, id, true, 1
		b.Width0, b.Width1, b.Transparency = 0.5, 0.5, NumberSequence.new(0.99)
		b.Parent = muestra
		-- lo mismo para las láminas (aros) y las partículas
		local d = Instance.new("Decal")
		d.Face, d.Texture, d.Transparency = Enum.NormalId.Back, id, 0.985
		d.Parent = muestra
		local e = Instance.new("ParticleEmitter")
		e.Texture, e.Rate, e.Lifetime, e.Speed, e.LockedToPart = id, 1, NumberRange.new(1), NumberRange.new(0), true
		e.Size, e.Transparency = NumberSequence.new(0.2), NumberSequence.new(0.985)
		e.Parent = a0
		n += 1
	end
	muestra.Parent = Workspace
	game:GetService("RunService").Heartbeat:Connect(function()
		local cam = Workspace.CurrentCamera
		if cam then muestra.CFrame = cam.CFrame * CFrame.new(0, 0, -12) end
	end)
end)

return Extras
