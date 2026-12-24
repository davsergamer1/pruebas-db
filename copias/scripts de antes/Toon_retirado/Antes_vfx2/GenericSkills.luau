--[[
====================================================
Kamehameha / GenericSkills.lua  (ModuleScript)
====================================================
Lado cliente de las técnicas GENÉRICAS (las que en SkillsConfig.skills tienen
`kind`): rayo, esfera, embestida, dash y barrera; y del combate físico básico
(golpe y guardia). Una técnica nueva de estos tipos NO necesita código: basta
su línea en SkillsConfig y su ficha en Abilities.

  Generic.handles(id) / Generic.press(id)   la pide al servidor (él valida todo)
  Generic.melee()                            golpe básico
  Generic.setGuard(bool)                     guardia (mantener)
  Generic.Init(ctx, Combat)                  engancha el evento SkillFx (efectos que ven todos)
]]

local Players           = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Debris            = game:GetService("Debris")
local TweenService      = game:GetService("TweenService")

local Skills    = require(ReplicatedStorage:WaitForChild("SkillsConfig"))
local CFG       = require(script.Parent.Config)
local Utils     = require(script.Parent.Utils)
local Extras    = require(script.Parent.Extras)
local Moves     = require(script.Parent.Moves)
local Poses     = require(script.Parent.Poses)
local Abilities = require(script.Parent.Abilities)
local Camera    = require(script.Parent.Camera)
local Sounds    = require(script.Parent.Sounds)
local HUD       = require(script.Parent.HUD)
local LockOn    = require(script.Parent.LockOn)
local MeleeFX   = require(script.Parent.MeleeFX)

local newPart, newBall, addLight, createBeamObject, CSQ, NSQ, TW, ES, ED =
	Utils.newPart, Utils.newBall, Utils.addLight, Utils.createBeamObject, Utils.CSQ, Utils.NSQ, Utils.TW, Utils.ES, Utils.ED

local player = Players.LocalPlayer
local Generic = {}
local ctx, Combat

local function myChar() return player.Character end
local camLook = require(script.Parent.LockOn).shotDir

function Generic.handles(id)
	local sk = Skills.skills[id]
	return sk ~= nil and sk.kind ~= nil
end

function Generic.press(id)
	local sk = Skills.skills[id]
	local char = myChar()
	if not sk or not char or ctx.cooldownLeft(id) > 0 or char:GetAttribute("Guarding") then return true end
	if sk.healthCost then
		local hum = char:FindFirstChildOfClass("Humanoid")
		if hum and hum.Health < 15 then
			HUD.Toast("Te queda muy poca vida para eso", Color3.fromRGB(255, 120, 110))
			return true
		end
	end
	if sk.airOnly then -- activación contextual: solo en el aire
		local hum = char:FindFirstChildOfClass("Humanoid")
		if hum and hum.FloorMaterial ~= Enum.Material.Air and not char:GetAttribute("Flying") then
			HUD.Toast("Solo se puede usar en el aire", Color3.fromRGB(255, 190, 90))
			return true
		end
	end
	if (player:GetAttribute("Ki") or CFG.KI_MAX) < sk.ki then
		HUD.Toast("Ki insuficiente — carga ki", Color3.fromRGB(255, 190, 90))
		return true
	end
	local dir = camLook()
	if sk.kind == "dash" or sk.kind == "rush" then
		local hum = char:FindFirstChildOfClass("Humanoid")
		if sk.kind == "dash" and hum and hum.MoveDirection.Magnitude > 0.2 and not char:GetAttribute("Flying") then
			dir = hum.MoveDirection -- el dash va hacia donde caminas
		else
			Combat.faceCamera()
		end
	elseif sk.kind == "beam" or sk.kind == "blast" or sk.kind == "strike" then
		Combat.faceCamera()
	end
	ctx.remotes.UseSkill:FireServer(id, dir)
	ctx.startCooldown(id, sk.cooldown)
	return true
end

-- ═════ Combate físico básico ═════
-- La animación y el acercamiento salen al instante en tu pantalla; el daño lo decide el servidor.
local M = Skills.melee
local CHAIN = {{"punch", 1}, {"punch", -1}, {"kick"}, {"uppercut"}, {"heavy", 1}, {"heavy", 1}}
local lastMelee, comboN, queued = 0, 0, false
local holdId, holdT, stopFist = 0, nil, nil

local function playStrike(char, n)
	local c = CHAIN[math.clamp(n, 1, #CHAIN)]
	Poses.play(char, c[1], {side = c[2]})
	MeleeFX.swing(char, n)
end

-- A quién va el golpe: el fijado, o el más cercano que tengas más o menos delante
local function meleeTarget(root)
	local locked = LockOn.target()
	local lr = locked and locked:FindFirstChild("HumanoidRootPart")
	if lr then return (lr.Position - root.Position).Magnitude <= M.assist + 4 and lr or nil end
	local look = LockOn.dir()
	look = Vector3.new(look.X, 0, look.Z)
	look = look.Magnitude > 0.05 and look.Unit or root.CFrame.LookVector
	local best, bestScore
	local function consider(model)
		if not model or model == myChar() then return end
		local hum, r = model:FindFirstChildOfClass("Humanoid"), model:FindFirstChild("HumanoidRootPart")
		if not hum or not r or hum.Health <= 0 then return end
		local off = r.Position - root.Position
		local flat = Vector3.new(off.X, 0, off.Z)
		if off.Magnitude > M.assist then return end
		local dot = flat.Magnitude > 0.5 and flat.Unit:Dot(look) or 1
		if dot < 0.3 and off.Magnitude > 5 then return end
		local score = off.Magnitude - dot * 6
		if not bestScore or score < bestScore then best, bestScore = r, score end
	end
	for _, p in ipairs(Players:GetPlayers()) do consider(p.Character) end
	local npcs = workspace:FindFirstChild("NPCs")
	if npcs then
		for _, m in ipairs(npcs:GetChildren()) do consider(m) end
	end
	return best
end

-- Gira hacia el rival y se desliza hasta tenerlo al alcance (si está en el aire, sube tras él). Devuelve la dirección.
local function lunge(char)
	local root = char:FindFirstChild("HumanoidRootPart")
	if not root then return camLook() end
	local target = meleeTarget(root)
	if not target then
		Combat.faceCamera()
		return LockOn.shotDir()
	end
	local off = target.Position - root.Position
	local flat = Vector3.new(off.X, 0, off.Z)
	if flat.Magnitude > 0.3 then root.CFrame = CFrame.lookAt(root.Position, root.Position + flat) end
	local chase = (char:GetAttribute("Flying") or off.Y > 2.5) and off or flat
	local gap = math.min(chase.Magnitude - 3.6, M.assist)
	if gap > 0.3 then
		local dir = chase.Unit
		local params = RaycastParams.new()
		params.FilterType = Enum.RaycastFilterType.Exclude
		params.FilterDescendantsInstances = {char, target.Parent}
		local wall = workspace:Raycast(root.Position, dir * (gap + 1.5), params)
		if wall then gap = math.max(wall.Distance - 1.5, 0) end
		local left, conn = gap, nil
		local speed = gap / (M.windup * 0.9)
		conn = game:GetService("RunService").Heartbeat:Connect(function(dt)
			local s = math.min(speed * dt, left)
			left -= s
			if not root.Parent or s <= 0 then conn:Disconnect() return end
			root.CFrame += dir * s
			if chase ~= flat then root.AssemblyLinearVelocity = Vector3.new(0, 6, 0) end -- en el aire: aguanta un instante arriba
		end)
	end
	return off.Magnitude > 0.3 and off.Unit or root.CFrame.LookVector
end

local function canStrike(char)
	return char and not ctx.busy() and not Combat.blocked() and not char:GetAttribute("Guarding")
end

-- pulsar: golpe inmediato; mantener y soltar: además sale el golpe cargado (el tiempo lo mide el servidor)
function Generic.melee()
	local char = myChar()
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	if not canStrike(char) or not hum or hum.Health <= 0 then return end
	local now = os.clock()
	local wait = lastMelee + (comboN >= #M.damage and M.recover or M.interval) - now
	if wait > 0 then -- clic un poco antes de tiempo: se guarda y sale en cuanto toca
		if not queued and wait < 0.3 then
			queued = true
			task.delay(wait + 0.01, function()
				queued = false
				Generic.melee()
			end)
		end
		return
	end
	comboN = (now - lastMelee <= M.comboWindow) and comboN % #M.damage + 1 or 1
	lastMelee = now
	ctx.remotes.Melee:FireServer(lunge(char), "down")
	playStrike(char, comboN)
end

function Generic.meleeDown()
	Generic.melee()
	holdId += 1
	local my = holdId
	holdT = os.clock()
	task.delay(0.22, function() -- sigue pulsado: el puño empieza a brillar
		if my == holdId and holdT and canStrike(myChar()) then stopFist = MeleeFX.chargeFist(myChar()) end
	end)
end
function Generic.meleeUp()
	local held = holdT and os.clock() - holdT or 0
	holdT = nil
	holdId += 1
	if stopFist then stopFist() stopFist = nil end
	local char = myChar()
	if not char then return end
	if held < M.chargeTime or not canStrike(char) then
		ctx.remotes.Melee:FireServer(LockOn.shotDir(), "up")
		return
	end
	comboN, lastMelee = #M.damage, os.clock()
	ctx.remotes.Melee:FireServer(lunge(char), "up")
	playStrike(char, #M.damage + 1)
end

local guarding = false
function Generic.isGuarding() return guarding end
function Generic.setGuard(on)
	local char = myChar()
	on = on and char ~= nil and not ctx.busy() and not Combat.blocked()
	if on == guarding then return end
	guarding = on
	ctx.remotes.Guard:FireServer(on)
	HUD.SetActive("guard", on)
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	if hum and hum.WalkSpeed > 0 then -- guardando te mueves despacio
		hum.WalkSpeed = on and Skills.guard.walkSpeed or Combat.baseSpeed(char)
	end
end

-- ═════ Efectos (los ven todos) ═════
local VFX = require(script.Parent.VFX)
local SpecialFX = require(script.Parent.SpecialFX)
local Epico = require(script.Parent.Epico)

local function fxFolder(name, life)
	local f = Instance.new("Folder")
	f.Name = name
	f.Parent = workspace
	Debris:AddItem(f, life)
	return f
end

-- Burbuja de energía que se expande: dibujada de cara a la cámara (una bola grande enseñaba las esquinas)
local function shell(folder, pos, r1, dur, color)
	local b = newBall(0.5, color, 1, pos, folder)
	local gui = Instance.new("BillboardGui")
	gui.LightInfluence, gui.Brightness = 0, 2
	gui.Size, gui.Adornee = UDim2.fromScale(1, 1), b
	local function layer(id, col, tr)
		local im = Instance.new("ImageLabel")
		im.BackgroundTransparency, im.Image, im.ImageColor3 = 1, id, col
		im.ImageTransparency, im.Size = tr, UDim2.fromScale(1, 1)
		im.Parent = gui
		TW(im, {ImageTransparency = 1}, dur, ES.Quad, ED.In)
		return im
	end
	layer("rbxassetid://112565035649912", color, 0.15)
	layer("rbxassetid://99460286821467", color:Lerp(CFG.WHITE, 0.7), 0.1)
	gui.Parent = b
	local d = r1 * 2 / 0.62 -- el dibujo ocupa el 62 % de la imagen
	TW(gui, {Size = UDim2.fromScale(d, d)}, dur, ES.Quart, ED.Out)
end

local function beamFx(sk, color, a, b)
	local folder = fxFolder("SkillBeam", 3)
	local pa = newPart(Vector3.new(0.2, 0.2, 0.2), color, 1, a, folder)
	local pb = newPart(Vector3.new(0.2, 0.2, 0.2), color, 1, a, folder)
	addLight(pa, 1.4, 14, color)
	-- tono intenso para el cuerpo del rayo: el color claro sumado al fondo se quedaba en blanco
	local h, sat = color:ToHSV()
	local deep = Color3.fromHSV(h, math.clamp(sat * 1.7, 0, 0.95), 1)
	TW(pb, {Position = b}, 0.1, ES.Quad, ED.Out) -- el rayo crece hasta el objetivo
	local outer = createBeamObject(pa, pb, folder, CFG.TEX.COLUMN, 3, 45)
	outer.Width0, outer.Width1 = sk.radius * 3, sk.radius * 3.6
	outer.Color = ColorSequence.new(deep)
	outer.LightEmission = 0.25
	outer.Transparency = NSQ(0, 1, 0.07, 0, 0.93, 0.1, 1, 1) -- las dos puntas se funden: sin corte recto
	local mid = createBeamObject(pa, pb, folder, CFG.TEX.COLUMN, 4, 60)
	mid.Width0, mid.Width1 = sk.radius * 1.6, sk.radius * 2.1
	mid.Color = ColorSequence.new(deep:Lerp(CFG.WHITE, 0.35))
	mid.LightEmission = 0.5
	mid.Transparency = NSQ(0, 1, 0.05, 0.1, 0.95, 0.1, 1, 1)
	mid.ZOffset = 0.25
	local core = createBeamObject(pa, pb, folder, CFG.TEX.COLUMN, 4, 45)
	core.Width0, core.Width1 = sk.radius * 0.6, sk.radius * 0.8
	core.Transparency = NSQ(0, 0.6, 0.05, 0, 0.97, 0, 1, 1)
	core.ZOffset = 0.5
	core.Color = ColorSequence.new(CFG.WHITE)
	-- cabeza del rayo: una bola de ki que va por delante y se apaga con él
	local grow = TweenInfo.new(0.1, ES.Quad, ED.Out)
	local tip = newBall(sk.radius * 0.75, CFG.WHITE, 1, a, folder)
	local tipFx = Utils.energyOrb(tip, deep, color:Lerp(CFG.WHITE, 0.6))
	tipFx.resize(sk.radius * 1.5)
	if not sk.pierce then -- bulbo en las manos y llamas de ki alrededor del rayo
		Utils.energyOrb(pa, deep, color:Lerp(CFG.WHITE, 0.6)).resize(sk.radius * 0.7)
		Extras.beamFlames(folder, a, b, 0.75, deep, sk.radius * 1.5, 0.06)
	end
	TweenService:Create(tip, grow, {Position = b}):Play()
	Utils.addParticles(tip, { -- resplandor suave del color (dos bolas de neón se veían como discos planos)
		Texture = Utils.GLOW, Color = ColorSequence.new(deep), Size = NSQ(0, sk.radius * 5.5, 1, sk.radius * 4), Transparency = NSQ(0, 0.15, 1, 1),
		Lifetime = NumberRange.new(0.09, 0.14), Speed = NumberRange.new(0), Rotation = NumberRange.new(0, 360), LockedToPart = true, LightEmission = 0.5, ZOffset = 0.6, Rate = 40 * (CFG.PART_MULT or 1),
	}):Emit(2)
	addLight(tip, 2, 10 + sk.radius * 3, color)
	Utils.addParticles(tip, {
		Texture = CFG.TEX.HITS, FlipbookLayout = Enum.ParticleFlipbookLayout.Grid2x2, FlipbookMode = Enum.ParticleFlipbookMode.Random,
		Color = ColorSequence.new(deep:Lerp(CFG.WHITE, 0.4)), Size = NSQ(0, sk.radius * 1.6, 1, sk.radius * 3), Transparency = NSQ(0, 0.1, 1, 1), Rotation = NumberRange.new(0, 360),
		Lifetime = NumberRange.new(0.1, 0.18), Speed = NumberRange.new(0), LockedToPart = true, LightEmission = 0.8, ZOffset = 1, Rate = 30 * (CFG.PART_MULT or 1),
	})
	local dir = (b - a).Magnitude > 0.1 and (b - a).Unit or Vector3.zAxis
	Extras.hitStar(folder, a, sk.radius * 5, color)
	Epico.rayo(folder, a, b, sk.pierce and 0.55 or 0.78, color, sk.radius * (sk.pierce and 2.6 or 2.1), 0.1)
	if not sk.pierce then Extras.beamGroundTrail(folder, a, b, 0.1, {folder}) end
	if sk.pierce then -- rayo perforante: dos hilos que giran a su alrededor
		local len = (b - a).Magnitude
		local side = dir:Cross(math.abs(dir.Y) > 0.95 and Vector3.xAxis or Vector3.yAxis).Unit
		local up = side:Cross(dir)
		local span = math.min(len, 130)
		local hub = newPart(Vector3.new(0.2, 0.2, 0.2), color, 1, a, folder)
		hub.CFrame = CFrame.new(a)
		local TURN, R, PER = 22, 1.4, 6 -- largo de una vuelta, radio y curvas por vuelta
		local steps = math.max(2, math.floor(span / TURN * PER))
		for k = 0, 1 do
			local prev
			for i = 0, steps do
				local ang = i / PER * math.pi * 2 + k * math.pi
				local at = Instance.new("Attachment")
				local tangent = dir * TURN + (up * math.cos(ang) - side * math.sin(ang)) * R * math.pi * 2
				at.CFrame = CFrame.fromMatrix(dir * (i * TURN / PER) + (side * math.cos(ang) + up * math.sin(ang)) * R, tangent.Unit, dir:Cross(tangent).Unit)
				at.Parent = hub
				if prev then
					local bm = Instance.new("Beam")
					bm.Attachment0, bm.Attachment1 = prev, at
					bm.CurveSize0, bm.CurveSize1 = TURN / PER / 3, TURN / PER / 3
					bm.FaceCamera, bm.Segments, bm.LightEmission, bm.LightInfluence = true, 5, 0.8, 0
					bm.Color, bm.Transparency = ColorSequence.new(deep:Lerp(CFG.WHITE, 0.3)), NumberSequence.new(0.1)
					bm.Width0, bm.Width1 = 0, 0
					bm.Parent = hub
					task.delay(i / steps * 0.1, function() -- nace desde la mano y se apaga en el mismo orden
						bm.Width0, bm.Width1 = 0.34, 0.34
						task.wait(0.16)
						TW(bm, {Width0 = 0, Width1 = 0}, 0.2, ES.Quad, ED.In)
					end)
				end
				prev = at
			end
		end
	end
	task.delay(sk.pierce and 0.28 or 0.5, function()
		if not folder.Parent then return end
		tipFx.fade(0.22)
		local bulbo = pa:FindFirstChild("EsferaEnergia")
		if bulbo then bulbo:Destroy() end
		TW(outer, {Width0 = 0, Width1 = 0}, 0.25, ES.Quad, ED.In)
		TW(mid, {Width0 = 0, Width1 = 0}, 0.25, ES.Quad, ED.In)
		TW(core, {Width0 = 0, Width1 = 0}, 0.25, ES.Quad, ED.In)
		for _, d in ipairs(tip:GetChildren()) do if d:IsA("ParticleEmitter") then d.Enabled = false end end
		TW(tip, {Size = Vector3.one * 0.1}, 0.22, ES.Quad, ED.In)
	end)
	if not sk.pierce then
		task.delay(0.1, function()
			if not folder.Parent then return end
			Extras.kiDome(folder, b, sk.radius * 2.2, color, 0.6)
			Extras.hitStar(folder, b, sk.radius * 7, color, 0.24)
			Extras.groundCracks(folder, b, sk.radius * 3, 0, color)
		end)
	end
end

local function blastFx(sk, color, a, b, travel)
	travel = tonumber(travel) or 0.5
	local folder = fxFolder("SkillBlast", travel + 3.5)
	local core = newBall(2.1, CFG.WHITE, 1, a, folder)
	local glow = newBall(3.4, color, 1, a, folder)
	addLight(core, 3.5, 22, color)
	local deep = SpecialFX.comet(core, color, a, b)
	Utils.energyOrb(glow, deep, color:Lerp(CFG.WHITE, 0.6)).resize(8.5)
	Moves.CometTail(folder, core, a, b, travel, deep, 3.4, 34)
	local info = TweenInfo.new(travel, Enum.EasingStyle.Linear)
	TweenService:Create(core, info, {Position = b}):Play()
	TweenService:Create(glow, info, {Position = b}):Play()
	task.delay(travel, function()
		if not folder.Parent then return end
		core.Transparency = 1 -- la estela termina de apagarse sola
		for _, d in ipairs(core:GetDescendants()) do
			if d:IsA("ParticleEmitter") or d:IsA("PointLight") then d.Enabled = false end
		end
		glow:Destroy()
		local pop = newBall(1, CFG.WHITE, 0.05, b, folder)
		addLight(pop, 5, 30, color)
		TW(pop, {Size = Vector3.one * sk.radius, Transparency = 1}, 0.2, ES.Quad, ED.Out)
		Extras.kiDome(folder, b, sk.radius, color, 0.85)
		Extras.hitStar(folder, b, sk.radius * 2.2, color, 0.26)
		VFX.spawnExpandingRing(folder, b, Vector3.yAxis, 0, sk.radius * 1.5, 0.5, color)
		Extras.groundCracks(folder, b, sk.radius * 1.1, 0, color)
		Extras.dustRing(folder, b, sk.radius * 0.7)
		SpecialFX.burst(folder, b, sk.radius, color)
		Sounds.playImpact(b, 0.5)
	end)
end

local function barrierFx(char, color, duration)
	local root = char:FindFirstChild("HumanoidRootPart")
	if not root then return end
	duration = tonumber(duration) or 2.5
	local folder = fxFolder("SkillBarrier", duration + 0.5)
	local b = Instance.new("Part")
	b.Shape = Enum.PartType.Ball
	b.Material = Enum.Material.ForceField
	b.Color = color
	b.Size = Vector3.one * 2
	b.CanCollide, b.CanQuery, b.CanTouch, b.Massless, b.CastShadow = false, false, false, true, false
	b.CFrame = root.CFrame
	local w = Instance.new("WeldConstraint")
	w.Part0, w.Part1 = root, b
	w.Parent = b
	b.Parent = folder
	TW(b, {Size = Vector3.one * 10}, 0.2, ES.Back, ED.Out)
	SpecialFX.barrier(folder, b, root, color, duration)
	task.delay(duration - 0.3, function()
		if b.Parent then TW(b, {Transparency = 1}, 0.3) end
	end)
end

local function onFx(char, id, a, b, extra)
	if not char or typeof(a) ~= "Vector3" or typeof(b) ~= "Vector3" then return end
	local isMe = (char == myChar())

	if id == "melee" then
		if not isMe then playStrike(char, tonumber(extra) or 1) end -- el mío ya se vio al hacer clic
		return
	end

	if id == "melee_hit" then -- el servidor confirma que conectó
		if type(extra) ~= "table" then return end
		local n, victim = tonumber(extra.n) or 1, extra.victim
		local heavy = n >= #M.damage
		local dir = b - a
		dir = dir.Magnitude > 0.1 and dir.Unit or Vector3.new(0, 0, -1)
		local freeze = heavy and 0.11 or 0.05
		if not extra.guard then -- contra la guardia, el efecto es el del bloqueo (guard_hit)
			MeleeFX.hit(b - dir * 0.9 + Vector3.new(0, n == 4 and 1 or 0.4, 0), n == 4 and Vector3.new(dir.X * 0.4, 1, dir.Z * 0.4).Unit or dir, heavy, MeleeFX.color(char))
			if typeof(victim) == "Instance" then
				Poses.play(victim, "hitReact", {side = (n % 2 == 0) and -1 or 1, k = heavy and 1.4 or 1})
			end
		end
		Poses.freeze(char, freeze)
		if victim == myChar() and typeof(extra.vel) == "Vector3" then -- mi cuerpo lo controlo yo: el empujón se aplica aquí
			local root = victim and victim:FindFirstChild("HumanoidRootPart")
			if root and not victim:GetAttribute("Flying") then root.AssemblyLinearVelocity = extra.vel end
			Camera.Shake(heavy and 0.3 or 0.15, heavy and 0.35 or 0.15, 1.3)
		elseif isMe then
			Camera.Shake(heavy and 0.28 or 0.12, heavy and 0.4 or 0.14, 1.4)
			HUD.Hit(heavy)
		end
		return
	end

	if id == "guard_hit" or id == "guard_perfect" then -- char = quien se cubre; b = de dónde viene
		local perfect = id == "guard_perfect"
		local dir = b - a
		dir = dir.Magnitude > 0.1 and dir.Unit or Vector3.new(0, 0, -1)
		MeleeFX.block(a + dir * 2.4 + Vector3.new(0, 0.8, 0), dir, perfect)
		Poses.play(char, "blockHit")
		if isMe then
			Camera.Shake(0.12, perfect and 0.25 or 0.12, 1.4)
			if perfect then HUD.Toast("¡Bloqueo perfecto!", CFG.GOLD) end
		end
		return
	end

	if id == "counter_hit" then -- contraataque conectado: destello en quien contraataca y línea hacia el atacante
		Poses.play(char, "sword")
		local folder = fxFolder("CounterFx", 0.8)
		shell(folder, a, 6, 0.35, CFG.WHITE)
		Extras.hitStar(folder, b, 9, CFG.GOLD, 0.24)
		local pa = newPart(Vector3.new(0.2, 0.2, 0.2), CFG.WHITE, 1, a, folder)
		local pb = newPart(Vector3.new(0.2, 0.2, 0.2), CFG.WHITE, 1, b, folder)
		local line = createBeamObject(pa, pb, folder, "", 0, 1)
		line.Width0, line.Width1 = 1.2, 0.2
		TW(line, {Width0 = 0, Width1 = 0}, 0.3, ES.Quad, ED.In)
		if isMe then Camera.Shake(0.2, 0.2, 1.3) HUD.Toast("¡Contraataque!", CFG.WHITE) end
		return
	end

	local sk = Skills.skills[id]
	local ab = Abilities.get(id)
	if not sk or not sk.kind then return end
	local color = (ab and ab.color) or CFG.CYAN

	if sk.kind == "beam" then
		if sk.pose == "two" then Poses.play(char, "ffFire", {dur = 0.7, durMul = 0.7 / 2.6}) else Poses.play(char, "kiblast", {side = 1}) end
		beamFx(sk, color, a, b)
		if isMe then Camera.Shake(0.2, 0.14, 1.2) end
	elseif sk.kind == "blast" then
		Poses.play(char, "kiblast", {side = 1})
		blastFx(sk, color, a, b, extra)
		if isMe then Camera.Shake(0.2, 0.16, 1.2) end
	elseif sk.kind == "rush" then
		Poses.play(char, "sword")
		Moves.Teleport(a, b, char)
		if id == "dragon_fist" then SpecialFX.dragon(a, b, color) end
		local folder = fxFolder("SkillRush", 2.6)
		local pa = newPart(Vector3.new(0.2, 0.2, 0.2), color, 1, a, folder)
		local pb = newPart(Vector3.new(0.2, 0.2, 0.2), color, 1, b, folder)
		local trail = createBeamObject(pa, pb, folder, CFG.TEX.COLUMN, 3, 45)
		trail.Width0, trail.Width1 = 1.5, sk.radius * 3
		trail.Color = ColorSequence.new(color)
		trail.Transparency = NSQ(0, 0.8, 1, 0.15)
		TW(trail, {Width0 = 0, Width1 = 0}, 0.45, ES.Quad, ED.In)
		shell(folder, b, sk.radius * 1.6, 0.4, color)
		Epico.explosion(folder, b, math.max(sk.radius * 1.5, id == "dragon_fist" and 12 or 5), color)
		Extras.hitStar(folder, b, sk.radius * 5, color, 0.26)
		if (b - a).Magnitude > 0.1 then VFX.spawnExpandingRing(folder, b, (b - a).Unit, 0, sk.radius * 2.6, 0.4, color) end
		if isMe then Camera.Shake(0.3, 0.22, 1.3) end
	elseif sk.kind == "dash" then
		Moves.Teleport(a, b, char)
	elseif sk.kind == "barrier" then
		barrierFx(char, color, extra)
	elseif sk.kind == "strike" then
		local n = tonumber(extra) or 1
		if sk.launch and not sk.throw then
			Poses.play(char, "afterimage") -- patada: pierna arriba
		elseif sk.throw then
			Poses.play(char, "ffFire", {dur = 0.5, durMul = 0.5 / 2.6}) -- empujón con ambas manos
		else
			Poses.play(char, "kiblast", {side = (n % 2 == 0) and -1 or 1})
		end
		local folder = fxFolder("StrikeFx", 1.2)
		local dir = b - a
		dir = dir.Magnitude > 0.1 and dir.Unit or Vector3.new(0, 0, -1)
		local flash = newBall(0.5, color, 0.3, b, folder)
		TW(flash, {Size = Vector3.one * 3.2, Transparency = 1}, 0.16, ES.Quad, ED.Out)
		Extras.hitStar(folder, b, 8, color, 0.26)
		if sk.launch and not sk.throw then -- patada: corte hacia arriba y ráfaga que lanza al rival
			Extras.slash(folder, b + Vector3.new(0, 1, 0), (dir * 0.35 + Vector3.yAxis).Unit, 0, 11, 7, 0.4, color)
			VFX.spawnExpandingRing(folder, b, Vector3.yAxis, 0, 9, 0.4, color)
		elseif sk.throw then
			VFX.spawnExpandingRing(folder, b, dir, 0, 10, 0.4, color)
			VFX.spawnExpandingRing(folder, b + dir * 3, dir, 0.08, 7, 0.35, CFG.WHITE)
		else -- combo: cortes cruzados
			Extras.slash(folder, b, dir, (n % 2 == 0) and -0.8 or 0.8, 8, 3, 0.3, color)
		end
		if isMe then Camera.Shake(0.12, 0.1, 1.2) end
	elseif sk.kind == "counter" then
		SpecialFX.stance(char, color, extra)
	elseif sk.kind == "slowfall" then
		SpecialFX.float(char, color, extra)
	elseif sk.kind == "regen" then
		SpecialFX.heal(char, color, extra)
		local root = char:FindFirstChild("HumanoidRootPart")
		if root then
			local e = Utils.addParticles(root, {
				Texture = "rbxasset://textures/particles/sparkles_main.dds",
				Color = ColorSequence.new(color), Size = NSQ(0, 0.5, 1, 0), Transparency = NSQ(0, 0.1, 1, 1),
				Lifetime = NumberRange.new(0.6, 1), Speed = NumberRange.new(3, 6), Acceleration = Vector3.new(0, 8, 0),
				SpreadAngle = Vector2.new(180, 180), Rate = 25 * (CFG.PART_MULT or 1),
			})
			Debris:AddItem(e, (tonumber(extra) or 5) + 1)
			task.delay(tonumber(extra) or 5, function() if e.Parent then e.Enabled = false end end)
		end
	elseif sk.kind == "nova" then
		local r = tonumber(extra) or 40
		local folder = fxFolder("NovaFx", 4.5)
		local core = newBall(2, CFG.WHITE, 0.05, a, folder)
		addLight(core, 6, 40, color)
		TW(core, {Size = Vector3.one * r * 0.8, Transparency = 1}, 0.35, ES.Quad, ED.Out)
		shell(folder, a, r, 0.7, color)
		Extras.kiDome(folder, a, r * 0.8, color, 1)
		Extras.hitStar(folder, a, r * 1.2, color, 0.3)
		Extras.lightPillar(folder, a - Vector3.new(0, 3, 0), r / 28, color)
		VFX.spawnExpandingRing(folder, a - Vector3.new(0, 2.6, 0), Vector3.yAxis, 0.05, r * 1.4, 0.7, color)
		Extras.groundCracks(folder, a, r * 0.8, 0, color)
		SpecialFX.burst(folder, a, r, color)
		SpecialFX.pillarRings(folder, a - Vector3.new(0, 2.6, 0), r, color)
		Extras.dustRing(folder, a - Vector3.new(0, 2.6, 0), r * 0.6)
		Sounds.playImpact(a, 1)
		if isMe then
			Extras.screenFlash(CFG.WHITE, 0.6, 0.03, 0.5)
			Camera.Shake(0.6, 0.4, 1.3)
		end
	end
end

function Generic.Init(context, combat)
	ctx, Combat = context, combat
	task.spawn(function()
		local r = ctx.remotes:WaitForChild("SkillFx", 20)
		if r then r.OnClientEvent:Connect(onFx) end
	end)
	player.CharacterAdded:Connect(function()
		guarding, comboN, holdT, stopFist = false, 0, nil, nil
		holdId += 1
	end)

	-- Caída controlada: mientras el servidor marque "SlowFall", se limita la velocidad de caída
	game:GetService("RunService").Heartbeat:Connect(function()
		local char = myChar()
		if not (char and char:GetAttribute("SlowFall")) or char:GetAttribute("Flying") then return end
		local root = char:FindFirstChild("HumanoidRootPart")
		local limit = -(Skills.skills.slow_fall.fallSpeed or 14)
		if root and root.AssemblyLinearVelocity.Y < limit then
			local v = root.AssemblyLinearVelocity
			root.AssemblyLinearVelocity = Vector3.new(v.X, limit, v.Z)
		end
	end)
end

return Generic
