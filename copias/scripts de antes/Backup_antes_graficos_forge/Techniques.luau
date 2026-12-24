--[[
====================================================
Kamehameha / Techniques.lua  (ModuleScript)
====================================================
Las técnicas del menú que faltaban, con su lógica de cliente y sus efectos:

  final_flash          mantener para cargar, soltar: haz dorado colosal
  spirit_sword         un toque: estocada de ki que atraviesa y aturde
  potential_unleashed  un toque: mejora temporal (daño y regeneración de ki)
  kaioken              interruptor: transformación roja (la valida el servidor)

Combat.lua le pasa las pulsaciones (Techniques.press / release) y lo
inicia con Techniques.Init(ctx, Combat).
]]

local Players          = game:GetService("Players")
local RunService       = game:GetService("RunService")
local Debris           = game:GetService("Debris")

local CFG    = require(script.Parent.Config)
local Utils  = require(script.Parent.Utils)
local VFX    = require(script.Parent.VFX)
local Extras = require(script.Parent.Extras)
local Impact = require(script.Parent.Impact)
local Sounds = require(script.Parent.Sounds)
local Camera = require(script.Parent.Camera)
local UI     = require(script.Parent.UI)
local HUD    = require(script.Parent.HUD)

local newPart, newBall, addLight, addParticles, createBeamObject, CSQ, NSQ, TW, ES, ED =
	Utils.newPart, Utils.newBall, Utils.addLight, Utils.addParticles, Utils.createBeamObject,
	Utils.CSQ, Utils.NSQ, Utils.TW, Utils.ES, Utils.ED

local player = Players.LocalPlayer
local T = {}
local ctx, Combat

local GOLD   = CFG.GOLD or Color3.fromRGB(255, 221, 80)
local AMBER  = Color3.fromRGB(255, 170, 40)
local SWORD  = Color3.fromRGB(255, 100, 80)
local IDS = {final_flash = true, spirit_sword = true, potential_unleashed = true, kaioken = true}

local ffHeld = false
local ffCharges = {} -- [character] = {folder, conn}  (carga del Final Flash en curso)

local function getKi() return player:GetAttribute("Ki") or CFG.KI_MAX end
local function myChar() return player.Character end
local function camLook()
	local cam = workspace.CurrentCamera
	return cam and cam.CFrame.LookVector or Vector3.new(0, 0, -1)
end
local function noKi() HUD.Toast("Ki insuficiente — mantén [C] para cargar", Color3.fromRGB(255, 190, 90)) end

function T.handles(id) return IDS[id] == true end

-- ═════ Pulsaciones ═════
function T.press(id)
	local char = myChar()
	if not char then return true end

	if id == "kaioken" then
		if char:GetAttribute("Kaioken") or char:GetAttribute("SSJ") then
			ctx.remotes.Transform:FireServer(false)
		elseif getKi() < CFG.KAIOKEN_MIN_KI then
			HUD.Toast(string.format("Necesitas %d de ki para el Kaioken", CFG.KAIOKEN_MIN_KI), Color3.fromRGB(255, 190, 90))
		else
			ctx.remotes.Transform:FireServer(true, "kaioken")
		end

	elseif id == "potential_unleashed" then
		if ctx.cooldownLeft(id) > 0 then return true end
		ctx.remotes.Potential:FireServer()
		ctx.startCooldown(id, CFG.POTENTIAL_DURATION + CFG.POTENTIAL_COOLDOWN)

	elseif id == "spirit_sword" then
		if ctx.cooldownLeft(id) > 0 then return true end
		if getKi() < CFG.SWORD_COST then noKi() return true end
		Combat.faceCamera()
		ctx.remotes.SpiritSword:FireServer(camLook())
		ctx.startCooldown(id, CFG.SWORD_COOLDOWN)

	elseif id == "final_flash" then
		if ctx.cooldownLeft(id) > 0 or ffHeld then return true end
		if getKi() < CFG.FF_KI_MIN then noKi() return true end
		Combat.faceCamera()
		ffHeld = true
		ctx.setBusy(id)
		ctx.Menu.activeCharge = id
		UI.BeginChargeBar(CFG.FF_CHARGE_TIME, function(t)
			return (t >= 1) and "¡FINAL FLASH al máximo!" or "Final Flash · suelta para disparar"
		end)
		ctx.remotes.FinalFlashPress:FireServer()
		-- seguro: si el servidor nunca responde, destraba al jugador
		task.delay(CFG.FF_CHARGE_TIME + CFG.FF_MAX_HOLD + 4, function()
			if ffHeld then
				ffHeld = false
				ctx.setBusy(nil)
				UI.Reset()
			end
		end)
	end
	return true
end

function T.release(id)
	if id == "final_flash" and ffHeld then
		ffHeld = false
		ctx.remotes.FinalFlashRelease:FireServer(camLook())
	end
	return true
end

-- ═════ Final Flash: carga ═════
local function stopCharge(char)
	local c = ffCharges[char]
	if not c then return end
	ffCharges[char] = nil
	if c.conn then c.conn:Disconnect() end
	if c.intake and c.intake.Parent then c.intake:Destroy() end
	if c.folder then c.folder:Destroy() end
end

local function onFFCharge(char)
	if not char then return end
	stopCharge(char)
	local root = char:FindFirstChild("HumanoidRootPart")
	if not root then return end
	local folder = Instance.new("Folder")
	folder.Name = "FinalFlashCharge"
	folder.Parent = workspace

	-- una esfera de energía en cada mano (los brazos están abiertos en cruz, ver Poses.lua)
	local hands = {
		char:FindFirstChild("RightHand") or char:FindFirstChild("Right Arm"),
		char:FindFirstChild("LeftHand") or char:FindFirstChild("Left Arm"),
	}
	local orbs = {}
	for i = 1, 2 do
		local core = newBall(0.3, CFG.WHITE, 0, root.Position, folder)
		local glow = newBall(0.6, GOLD, 0.72, root.Position, folder)
		local light = addLight(core, 1, 12, GOLD)
		local sparks = addParticles(core, {
			Color = CSQ(0, CFG.WHITE, 0.4, GOLD, 1, AMBER),
			Size = NSQ(0, 0.5, 1, 0),
			Transparency = NSQ(0, 0, 1, 1),
			Lifetime = NumberRange.new(0.25, 0.5),
			Rate = 20 * (CFG.PART_MULT or 1),
			Speed = NumberRange.new(6, 16),
			Drag = 3,
			SpreadAngle = Vector2.new(180, 180),
			Texture = CFG.PARTICLE_SPARK_TEXTURE or "",
		})
		orbs[i] = {core = core, glow = glow, light = light, sparks = sparks, hand = hands[i]}
	end
	-- energía que entra hacia el cuerpo
	local intake = addParticles(root, {
		Texture = CFG.PARTICLE_SPARK_TEXTURE or "",
		Color = CSQ(0, CFG.WHITE, 1, GOLD),
		Size = NSQ(0, 0.5, 1, 0.1),
		Transparency = NSQ(0, 1, 0.2, 0, 1, 0),
		Lifetime = NumberRange.new(0.4, 0.6),
		Speed = NumberRange.new(12, 18),
		Shape = Enum.ParticleEmitterShape.Sphere,
		ShapeStyle = Enum.ParticleEmitterShapeStyle.Surface,
		ShapeInOut = Enum.ParticleEmitterShapeInOut.Inward,
		Rate = 0,
	})

	local t0 = tick()
	local boltAcc = 0
	local conn
	conn = RunService.Heartbeat:Connect(function(dt)
		if not char.Parent or not root.Parent or not folder.Parent then
			if intake.Parent then intake:Destroy() end
			stopCharge(char)
			return
		end
		local el = tick() - t0
		local t = math.clamp(el / CFG.FF_CHARGE_TIME, 0, 1)
		local r = 0.5 + 1.6 * t
		local pulse = 1 + 0.1 * math.sin(el * 18)
		intake.Rate = (15 + 60 * t) * (CFG.PART_MULT or 1)
		for _, o in ipairs(orbs) do
			local h = o.hand
			local pos = (h and h.Parent) and (h.Position + (h.Position - root.Position).Unit * 0.4) or root.Position
			o.core.Size = Vector3.one * r * pulse
			o.glow.Size = Vector3.one * r * 2.1 * pulse
			o.core.Position, o.glow.Position = pos, pos
			o.light.Brightness = 1 + 1.5 * t
			o.sparks.Rate = (20 + 60 * t) * (CFG.PART_MULT or 1)
		end
		boltAcc = boltAcc + dt
		if boltAcc > 0.4 - 0.22 * t then
			boltAcc = 0
			local o = orbs[math.random(1, 2)]
			Extras.lightningBolts(folder, o.core.Position, 1, 3 + 4 * t, GOLD, CFG.WHITE)
		end
	end)
	ffCharges[char] = {folder = folder, conn = conn, intake = intake}

	if char == myChar() then
		ctx.lock(char)
		Camera.ChargeShake(char, CFG.FF_CHARGE_TIME)
		UI.Shout("FINAL...", false)
	end
end

-- ═════ Final Flash: disparo ═════
local function onFFFire(char, origin, hitPos, power, dur)
	if typeof(origin) ~= "Vector3" or typeof(hitPos) ~= "Vector3" then return end
	power = math.clamp(tonumber(power) or 1, 0, 1)
	dur = tonumber(dur) or CFG.FF_DURATION
	if char then stopCharge(char) end
	local isMe = (char ~= nil and char == myChar())

	local folder = Instance.new("Folder")
	folder.Name = "FinalFlash"
	folder.Parent = workspace
	Debris:AddItem(folder, dur + 1)

	local w = 0.6 + 0.4 * power
	local a = newPart(Vector3.new(0.4, 0.4, 0.4), CFG.WHITE, 1, origin, folder)
	a.CFrame = CFrame.lookAt(origin, hitPos)
	local b = newPart(Vector3.new(0.4, 0.4, 0.4), CFG.WHITE, 1, origin, folder)
	local layers = {
		{5 * w,  CSQ(0, CFG.WHITE, 1, CFG.WHITE), 1.0, 0.0, CFG.BEAM_CORE_TEXTURE},
		{12 * w, CSQ(0, GOLD, 1, GOLD), 0.6, 0.1, CFG.BEAM_MID_TEXTURE},
		{22 * w, CSQ(0, AMBER, 1, AMBER), 0.2, 0.4, CFG.BEAM_OUTER_TEXTURE},
	}
	local beams = {}
	for i, l in ipairs(layers) do
		local beam = createBeamObject(a, b, folder, CFG.USE_BEAM_TEXTURES and l[5] or "", 6, 12)
		beam.Width0, beam.Width1 = l[1] * 0.7, l[1]
		beam.Color = l[2]
		beam.LightEmission = l[3]
		beam.Transparency = NSQ(0, l[4], 1, l[4])
		beams[i] = {beam = beam, width = l[1]}
	end
	local muzzle = newBall(4 * w, CFG.WHITE, 0.05, origin, folder)
	addLight(muzzle, 8, 40, GOLD)
	local tip = newBall(6 * w, GOLD, 0.25, origin, folder)
	addLight(tip, 8, 45, GOLD)
	VFX.spawnExpandingRing(folder, origin, (hitPos - origin).Unit, 0, 18, 0.4, GOLD)

	local t0 = tick()
	local conn
	conn = RunService.Heartbeat:Connect(function()
		if not folder.Parent then conn:Disconnect() return end
		local el = tick() - t0
		local g = math.clamp(el / 0.22, 0, 1) -- el haz crece hasta el objetivo
		local p = origin:Lerp(hitPos, 1 - (1 - g) ^ 3)
		b.Position, tip.Position = p, p
		local fade = math.clamp((dur - el) / 0.4, 0, 1) -- y se estrecha al final
		local wob = (1 + math.noise(el * 12, 3, 0) * 0.15) * fade
		for _, bm in ipairs(beams) do
			bm.beam.Width0, bm.beam.Width1 = bm.width * 0.7 * wob, bm.width * wob
		end
	end)

	if isMe then
		ffHeld = false
		ctx.localFired()
		ctx.startCooldown("final_flash", dur + CFG.FF_COOLDOWN)
		UI.Shout("¡¡FLASH!!", true)
		Extras.screenFlash(GOLD, 0.6, 0.03, 0.5)
		Camera.Shake(dur, 0.25 + 0.2 * power, 1.2)
	end

	task.delay(dur, function()
		conn:Disconnect()
		if folder.Parent then folder:Destroy() end
		Sounds.playImpact(hitPos, power)
		Impact.Play(hitPos, power, CFG.FF_RADIUS * (0.5 + 0.5 * power))
		if isMe then
			Camera.BloomFadeOut(0.8)
			ctx.localDone()
			ctx.unlock(char)
		end
	end)
end

-- ═════ Espada de Ki ═════
local function onSword(char, origin, dir, len)
	if typeof(origin) ~= "Vector3" or typeof(dir) ~= "Vector3" then return end
	len = tonumber(len) or CFG.SWORD_LENGTH
	dir = dir.Unit
	local folder = Instance.new("Folder")
	folder.Name = "SpiritSword"
	folder.Parent = workspace
	Debris:AddItem(folder, 1.2)

	-- la hoja nace en la mano derecha justo cuando la estocada se extiende (ver Poses.lua)
	task.delay(0.08, function()
		if not folder.Parent then return end
		local hand = char and (char:FindFirstChild("RightHand") or char:FindFirstChild("Right Arm"))
		local start = (hand and hand.Parent) and hand.Position or origin
		local a = newPart(Vector3.new(0.2, 0.2, 0.2), SWORD, 1, start, folder)
		local b = newPart(Vector3.new(0.2, 0.2, 0.2), SWORD, 1, start, folder)
		addLight(a, 4, 18, SWORD)
		local function blade(w0, w1, col, lightEmission, transp)
			local bm = createBeamObject(a, b, folder, "", 0, 1)
			bm.Width0, bm.Width1 = w0, w1 -- se afila hacia la punta
			bm.Color = col
			bm.LightEmission = lightEmission
			bm.Transparency = transp
			bm.Segments = 2
			return bm
		end
		local outer = blade(2.0, 0.15, CSQ(0, Color3.fromRGB(255, 90, 60), 1, Color3.fromRGB(255, 40, 30)), 0.8, NSQ(0, 0.15, 0.8, 0.3, 1, 0.8))
		local core  = blade(0.7, 0.05, CSQ(0, CFG.WHITE, 1, Color3.fromRGB(255, 220, 200)), 1, NSQ(0, 0, 1, 0.3))
		-- chispas a lo largo de la hoja
		local sparkBox = newPart(Vector3.new(0.6, 0.6, 1), SWORD, 1, start, folder)
		local sparks = addParticles(sparkBox, {
			Texture = CFG.PARTICLE_SPARK_TEXTURE or "",
			Color = CSQ(0, CFG.WHITE, 1, SWORD),
			Size = NSQ(0, 0.4, 1, 0),
			Transparency = NSQ(0, 0, 1, 1),
			Lifetime = NumberRange.new(0.15, 0.35),
			Speed = NumberRange.new(2, 8),
			SpreadAngle = Vector2.new(180, 180),
			Shape = Enum.ParticleEmitterShape.Box,
			ShapeStyle = Enum.ParticleEmitterShapeStyle.Volume,
			Rate = 0,
		})

		local t0 = tick()
		local conn
		conn = RunService.Heartbeat:Connect(function()
			if not folder.Parent then conn:Disconnect() return end
			local el = tick() - t0
			local g = math.clamp(el / 0.07, 0, 1)
			local L = math.max(len * (1 - (1 - g) ^ 3), 0.1)
			local tip = start + dir * L
			b.Position = tip
			sparkBox.Size = Vector3.new(0.6, 0.6, L)
			sparkBox.CFrame = CFrame.lookAt(start, tip) * CFrame.new(0, 0, -L / 2)
			if g >= 1 and sparks.Rate == 0 and el < 0.1 then
				sparks:Emit(math.floor(30 * (CFG.PART_MULT or 1)))
				sparks.Rate = 0.001
			end
			-- se mantiene un instante y se adelgaza hasta desaparecer
			local fade = math.clamp((el - 0.16) / 0.24, 0, 1)
			local k = 1 - fade
			outer.Width0, outer.Width1 = 2.0 * k + 0.05, 0.15 * k + 0.02
			core.Width0, core.Width1 = 0.7 * k + 0.02, 0.05
			if fade >= 1 then
				conn:Disconnect()
				outer.Enabled, core.Enabled = false, false
			end
		end)
		-- anillo y destello en la mano
		VFX.spawnExpandingRing(folder, start + dir * 1.5, dir, 0, 4, 0.22, SWORD)
		local flash = newBall(0.3, CFG.WHITE, 0.1, start, folder)
		TW(flash, {Size = Vector3.one * 2.4, Transparency = 1}, 0.14, ES.Quad, ED.Out)
	end)

	if char and char == myChar() then
		Camera.Shake(0.2, 0.18, 1.4)
		UI.Shout("¡HA!", false)
	end
end

-- ═════ Potencial Desatado (aura blanca) y Kaioken (velocidad / botón) ═════
local function watchCharacter(char)
	local root = char:WaitForChild("HumanoidRootPart", 8)
	if not root then return end
	local hl, light, emitter, sparkEm
	local function refreshPotential()
		local on = char:GetAttribute("Potential") == true
		if on and not hl then
			hl = Instance.new("Highlight")
			hl.Name = "PotentialHL"
			hl.FillColor, hl.OutlineColor = CFG.WHITE, CFG.WHITE
			hl.FillTransparency, hl.OutlineTransparency = 0.9, 0.55
			hl.DepthMode = Enum.HighlightDepthMode.Occluded
			hl.Parent = char
			light = Utils.addLight(root, 1.4, 14, CFG.WHITE)
			-- llamas blancas tenues que suben + chispas
			emitter = addParticles(root, {
				Texture = "rbxasset://textures/particles/fire_main.dds",
				Color = CSQ(0, CFG.WHITE, 1, Color3.fromRGB(190, 215, 255)),
				Size = NSQ(0, 1.2, 0.4, 2.4, 1, 0.3),
				Transparency = NSQ(0, 1, 0.15, 0.35, 0.7, 0.65, 1, 1),
				Lifetime = NumberRange.new(0.35, 0.6),
				Rate = 45 * (CFG.PART_MULT or 1),
				LightInfluence = 0.4, -- con algo de sombreado se ve también contra fondos claros
				Speed = NumberRange.new(6, 10),
				Acceleration = Vector3.new(0, 14, 0),
				EmissionDirection = Enum.NormalId.Top,
				SpreadAngle = Vector2.new(10, 10),
				Shape = Enum.ParticleEmitterShape.Box,
				ShapeStyle = Enum.ParticleEmitterShapeStyle.Surface,
				Orientation = Enum.ParticleOrientation.VelocityParallel,
				Squash = NSQ(0, 1.2, 1, 2),
				LightEmission = 0.35,
			})
			sparkEm = addParticles(root, {
				Color = CSQ(0, CFG.WHITE, 1, Color3.fromRGB(200, 225, 255)),
				Size = NSQ(0, 0.35, 1, 0),
				Transparency = NSQ(0, 0.1, 1, 1),
				Lifetime = NumberRange.new(0.5, 0.9),
				Rate = 14 * (CFG.PART_MULT or 1),
				Speed = NumberRange.new(2, 6),
				Acceleration = Vector3.new(0, 6, 0),
				SpreadAngle = Vector2.new(180, 180),
				Texture = CFG.PARTICLE_SPARK_TEXTURE or "",
			})
			sparkEm.Name = "PotentialSparks"
			-- estallido al activarse
			do
				local bf = Instance.new("Folder")
				bf.Name = "PotentialShell"
				bf.Parent = workspace
				Debris:AddItem(bf, 1)
				local b = newBall(1, CFG.WHITE, 0, root.Position, bf)
				b.Material = Enum.Material.ForceField
				TW(b, {Size = Vector3.one * 16}, 0.55, ES.Quart, ED.Out)
				TW(b, {Transparency = 1}, 0.55, ES.Quad, ED.In)
			end
			local folder = Instance.new("Folder")
			folder.Name = "PotentialBurst"
			folder.Parent = workspace
			Debris:AddItem(folder, 1.5)
			VFX.spawnExpandingRing(folder, root.Position - Vector3.new(0, 2.6, 0), Vector3.new(0, 1, 0), 0, 16, 0.5, CFG.WHITE)
			if char == myChar() then
				HUD.Toast("¡Potencial desatado!", CFG.WHITE)
				Extras.screenFlash(CFG.WHITE, 0.35, 0.03, 0.35)
			end
		elseif not on and hl then
			hl:Destroy()
			if light then light:Destroy() end
			if emitter then emitter:Destroy() end
			if sparkEm then sparkEm:Destroy() end
			hl, light, emitter, sparkEm = nil, nil, nil, nil
		end
	end
	char:GetAttributeChangedSignal("Potential"):Connect(refreshPotential)
	refreshPotential()

	if char == myChar() then
		char:GetAttributeChangedSignal("Kaioken"):Connect(function()
			local on = char:GetAttribute("Kaioken") == true
			HUD.SetActive("ssj", on or char:GetAttribute("SSJ") == true)
			if ctx.busy() ~= "transform" then
				local hum = char:FindFirstChildOfClass("Humanoid")
				if hum and hum.WalkSpeed > 0 then hum.WalkSpeed = Combat.baseSpeed(char) end
			end
		end)
	end
end

-- ═════ Init ═════
function T.Init(context, combat)
	ctx, Combat = context, combat
	local R = ctx.remotes

	local function hook(name, fn)
		task.spawn(function()
			local r = R:WaitForChild(name, 20)
			if r then r.OnClientEvent:Connect(fn) end
		end)
	end
	hook("FinalFlashCharge", onFFCharge)
	hook("FinalFlashFire", onFFFire)
	hook("SpiritSwordFx", onSword)
	hook("CancelCharge", function(char) if char then stopCharge(char) end end)
	hook("Denied", function()
		ffHeld = false
		local char = myChar()
		if char then stopCharge(char) end
	end)

	local function watchPlayer(plr)
		plr.CharacterAdded:Connect(function(char)
			if plr == player then ffHeld = false end
			task.spawn(watchCharacter, char)
		end)
		plr.CharacterRemoving:Connect(stopCharge)
		if plr.Character then task.spawn(watchCharacter, plr.Character) end
	end
	for _, plr in ipairs(Players:GetPlayers()) do watchPlayer(plr) end
	Players.PlayerAdded:Connect(watchPlayer)
end

return T
