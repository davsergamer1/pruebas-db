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

local newPart, newBall, addLight, createBeamObject, CSQ, NSQ, TW, ES, ED =
	Utils.newPart, Utils.newBall, Utils.addLight, Utils.createBeamObject, Utils.CSQ, Utils.NSQ, Utils.TW, Utils.ES, Utils.ED

local player = Players.LocalPlayer
local Generic = {}
local ctx, Combat

local function myChar() return player.Character end
local function camLook()
	local cam = workspace.CurrentCamera
	return cam and cam.CFrame.LookVector or Vector3.new(0, 0, -1)
end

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
local lastMelee = 0
-- pulsar: golpe inmediato; mantener y soltar: además sale el golpe cargado (el tiempo lo mide el servidor)
function Generic.melee()
	local char = myChar()
	if not char or ctx.busy() or Combat.blocked() or char:GetAttribute("Guarding") then return end
	local now = os.clock()
	if now - lastMelee < Skills.melee.interval then return end
	lastMelee = now
	ctx.remotes.Melee:FireServer(camLook(), "down")
end
function Generic.meleeUp()
	if myChar() then ctx.remotes.Melee:FireServer(camLook(), "up") end
end

local guarding = false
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
local function fxFolder(name, life)
	local f = Instance.new("Folder")
	f.Name = name
	f.Parent = workspace
	Debris:AddItem(f, life)
	return f
end

local function shell(folder, pos, r1, dur, color)
	local b = newBall(0.5, color, 0, pos, folder)
	b.Material = Enum.Material.ForceField
	TW(b, {Size = Vector3.one * r1 * 2}, dur, ES.Quart, ED.Out)
	TW(b, {Transparency = 1}, dur, ES.Quad, ED.In)
end

local function beamFx(sk, color, a, b)
	local folder = fxFolder("SkillBeam", 1.2)
	local pa = newPart(Vector3.new(0.2, 0.2, 0.2), color, 1, a, folder)
	local pb = newPart(Vector3.new(0.2, 0.2, 0.2), color, 1, a, folder)
	addLight(pa, 3, 16, color)
	TW(pb, {Position = b}, 0.1, ES.Quad, ED.Out) -- el rayo crece hasta el objetivo
	local outer = createBeamObject(pa, pb, folder, "", 0, 1)
	outer.Width0, outer.Width1 = sk.radius * 1.6, sk.radius * 2
	outer.Color = ColorSequence.new(color)
	outer.Transparency = NSQ(0, 0.2, 1, 0.35)
	local core = createBeamObject(pa, pb, folder, "", 0, 1)
	core.Width0, core.Width1 = sk.radius * 0.6, sk.radius * 0.8
	core.Color = ColorSequence.new(CFG.WHITE)
	local flash = newBall(sk.radius * 0.6, CFG.WHITE, 0.1, a, folder)
	TW(flash, {Size = Vector3.one * sk.radius * 3, Transparency = 1}, 0.18, ES.Quad, ED.Out)
	task.delay(0.28, function()
		if not folder.Parent then return end
		TW(outer, {Width0 = 0, Width1 = 0}, 0.25, ES.Quad, ED.In)
		TW(core, {Width0 = 0, Width1 = 0}, 0.25, ES.Quad, ED.In)
	end)
	if not sk.pierce then
		task.delay(0.1, function()
			if folder.Parent then shell(folder, b, sk.radius * 2.5, 0.35, color) end
		end)
	end
end

local function blastFx(sk, color, a, b, travel)
	travel = tonumber(travel) or 0.5
	local folder = fxFolder("SkillBlast", travel + 1.5)
	local core = newBall(1.1, CFG.WHITE, 0, a, folder)
	local glow = newBall(2.2, color, 0.5, a, folder)
	addLight(core, 2.5, 18, color)
	local info = TweenInfo.new(travel, Enum.EasingStyle.Linear)
	TweenService:Create(core, info, {Position = b}):Play()
	TweenService:Create(glow, info, {Position = b}):Play()
	task.delay(travel, function()
		if not folder.Parent then return end
		core:Destroy()
		glow:Destroy()
		local pop = newBall(1, CFG.WHITE, 0.05, b, folder)
		addLight(pop, 5, 30, color)
		TW(pop, {Size = Vector3.one * sk.radius, Transparency = 1}, 0.2, ES.Quad, ED.Out)
		shell(folder, b, sk.radius, 0.5, color)
		Extras.dustRing(folder, b, sk.radius * 0.7)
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
	task.delay(duration - 0.3, function()
		if b.Parent then TW(b, {Transparency = 1}, 0.3) end
	end)
end

local function onFx(char, id, a, b, extra)
	if not char or typeof(a) ~= "Vector3" or typeof(b) ~= "Vector3" then return end
	local isMe = (char == myChar())

	if id == "melee" then
		local n = tonumber(extra) or 1
		if n >= #Skills.melee.damage then
			Poses.play(char, "sword")
		else
			Poses.play(char, "kiblast", {side = (n == 2) and -1 or 1})
		end
		local folder = fxFolder("MeleeFx", 0.5)
		local flash = newBall(0.4, CFG.WHITE, 0.3, b, folder)
		TW(flash, {Size = Vector3.one * (n >= 3 and 4 or 2.4), Transparency = 1}, 0.14, ES.Quad, ED.Out)
		if isMe and n >= 3 then Camera.Shake(0.15, 0.12, 1.2) end
		return
	end

	if id == "counter_hit" then -- contraataque conectado: destello en quien contraataca y línea hacia el atacante
		Poses.play(char, "sword")
		local folder = fxFolder("CounterFx", 0.8)
		shell(folder, a, 6, 0.35, CFG.WHITE)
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
		local folder = fxFolder("SkillRush", 1)
		local pa = newPart(Vector3.new(0.2, 0.2, 0.2), color, 1, a, folder)
		local pb = newPart(Vector3.new(0.2, 0.2, 0.2), color, 1, b, folder)
		local trail = createBeamObject(pa, pb, folder, "", 0, 1)
		trail.Width0, trail.Width1 = 1, sk.radius * 1.6
		trail.Color = ColorSequence.new(color)
		trail.Transparency = NSQ(0, 0.8, 1, 0.15)
		TW(trail, {Width0 = 0, Width1 = 0}, 0.45, ES.Quad, ED.In)
		shell(folder, b, sk.radius * 1.6, 0.4, color)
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
		local folder = fxFolder("StrikeFx", 0.5)
		local flash = newBall(0.5, color, 0.3, b, folder)
		TW(flash, {Size = Vector3.one * 3.2, Transparency = 1}, 0.16, ES.Quad, ED.Out)
		if isMe then Camera.Shake(0.12, 0.1, 1.2) end
	elseif sk.kind == "counter" then
		local folder = fxFolder("CounterReady", 1)
		shell(folder, a, 4, tonumber(extra) or 0.6, color)
	elseif sk.kind == "regen" then
		barrierFx(char, color, 0.6)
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
		local folder = fxFolder("NovaFx", 2)
		local core = newBall(2, CFG.WHITE, 0.05, a, folder)
		addLight(core, 6, 40, color)
		TW(core, {Size = Vector3.one * r * 0.8, Transparency = 1}, 0.35, ES.Quad, ED.Out)
		shell(folder, a, r, 0.7, color)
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
	player.CharacterAdded:Connect(function() guarding = false end)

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
