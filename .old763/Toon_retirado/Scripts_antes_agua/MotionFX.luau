--[[
Kamehameha / MotionFX.lua  (ModuleScript)
Lo que pasa alrededor del cuerpo al moverse (solo presenta; se ve en todos los jugadores):

  MotionFX.Init()          aterrizajes, saltos, estela al volar bajo (polvo o agua) y caída en combate
  MotionFX.levelUp(nivel)  celebración de subir de nivel (jugador local)
]]
local Players    = game:GetService("Players")
local RunService = game:GetService("RunService")
local Debris     = game:GetService("Debris")
local CFG    = require(script.Parent.Config)
local Utils  = require(script.Parent.Utils)
local VFX    = require(script.Parent.VFX)
local Extras = require(script.Parent.Extras)
local Camera = require(script.Parent.Camera)
local Sounds = require(script.Parent.Sounds)
local UI     = require(script.Parent.UI)
local Poses  = require(script.Parent.Poses)
local NSQ, CSQ = Utils.NSQ, Utils.CSQ
local mult = CFG.MULT -- sigue al modo de gráficos
local player = Players.LocalPlayer

local STAND    = 3.7   -- distancia del centro del cuerpo al suelo estando de pie
local LOW      = 13    -- por debajo de esta altura, volar levanta polvo o agua
local FAST     = 34    -- velocidad horizontal mínima para la estela
local HARD     = 85    -- caída a partir de la cual el suelo se agrieta

local M = {}
local state = {} -- [personaje] = {...}

local function folderFor(name, life)
	local f = Instance.new("Folder")
	f.Name = name
	f.Parent = workspace
	Debris:AddItem(f, life)
	return f
end
local function smoke(props)
	props.Texture = CFG.TEX.SMOKE
	props.FlipbookLayout, props.FlipbookMode = Enum.ParticleFlipbookLayout.Grid2x2, Enum.ParticleFlipbookMode.Random
	props.Rotation = NumberRange.new(0, 360)
	props.LightEmission, props.LightInfluence = 0, 0.6
	props.ZOffset = 2.5 -- por delante del suelo: si no, la nube se ve cortada en línea recta
	return props
end
local function tone(pos) -- polvo claro teñido del color del suelo
	local c = Utils.groundColor(pos)
	return (c or Color3.fromRGB(190, 180, 168)):Lerp(Color3.new(1, 1, 1), 0.62)
end

-- soplo de polvo a ras de suelo
local function puff(pos, size, count)
	local f = folderFor("Pisada", 1.6)
	local p = Utils.newPart(Vector3.new(0.2, 0.2, 0.2), CFG.WHITE, 1, pos + Vector3.new(0, 0.3, 0), f)
	p.CanQuery, p.CanTouch = false, false
	local n = 8 -- bocas alrededor de los pies: el polvo sale a ras del suelo, no hacia arriba
	local color = ColorSequence.new(tone(pos))
	for a = 1, n do
		local at = Instance.new("Attachment")
		at.CFrame = CFrame.Angles(0, a / n * math.pi * 2, 0) * CFrame.Angles(math.rad(8), 0, 0) * CFrame.new(0, 0, -size * 0.35)
		at.Parent = p
		Utils.addParticles(at, smoke({
			Color = color, Size = NSQ(0, size * 0.35, 1, size), Transparency = NSQ(0, 0.25, 0.5, 0.45, 1, 1),
			Lifetime = NumberRange.new(0.4, 0.75), Speed = NumberRange.new(size * 3, size * 5), Drag = 4, Rate = 0,
			EmissionDirection = Enum.NormalId.Front, SpreadAngle = Vector2.new(10, 10), RotSpeed = NumberRange.new(-50, 50),
		})):Emit(math.max(1, math.floor(count / n * mult + 0.5)))
	end
end

local function splash(pos, k)
	local f = folderFor("Salpicon", 2)
	local p = Utils.newPart(Vector3.new(0.2, 0.2, 0.2), CFG.WHITE, 1, pos, f)
	p.CanQuery, p.CanTouch = false, false
	Utils.addParticles(p, {
		Texture = "rbxasset://textures/particles/smoke_main.dds", Color = CSQ(0, CFG.WHITE, 1, Color3.fromRGB(170, 225, 255)), Size = NSQ(0, 0.8 + k, 1, 2.4 + 2 * k),
		Transparency = NSQ(0, 0.2, 1, 1), Lifetime = NumberRange.new(0.5, 0.9), Speed = NumberRange.new(16, 30 + 20 * k), Acceleration = Vector3.new(0, -70, 0),
		EmissionDirection = Enum.NormalId.Top, SpreadAngle = Vector2.new(28, 28), LightEmission = 0.3, Rate = 0,
	}):Emit(math.floor((16 + 26 * k) * mult))
	VFX.spawnExpandingRing(f, pos + Vector3.new(0, 0.15, 0), Vector3.yAxis, 0, 6 + 9 * k, 0.8, Color3.fromRGB(215, 245, 255))
end

local function land(char, pos, water, speed)
	local k = math.clamp((speed - 45) / 120, 0, 1)
	if water then splash(pos, k) return end
	puff(pos, 1.6 + 3.2 * k, 9 + 14 * k)
	if speed >= HARD then
		local f = folderFor("Aterrizaje", 5)
		Extras.dustRing(f, pos, 5 + 8 * k)
		Extras.groundCracks(f, pos + Vector3.new(0, 1, 0), 5 + 7 * k, 0, Color3.fromRGB(16, 13, 12))
		VFX.spawnExpandingRing(f, pos + Vector3.new(0, 0.2, 0), Vector3.yAxis, 0, 8 + 10 * k, 0.4, CFG.WHITE)
		Sounds.playAt(pos, CFG.SOUND_HIT_HEAVY, 0.5 + 0.4 * k, 0.75)
		if char == player.Character then Camera.Shake(0.22, 0.2 + 0.35 * k, 1.3) end
	end
end

-- emisores que siguen el punto del suelo bajo quien vuela bajo
local function buildWake(char)
	local p = Utils.newPart(Vector3.new(5, 0.2, 2), CFG.WHITE, 1, Vector3.zero, workspace)
	p.Name = "EstelaSuelo"
	p.CanQuery, p.CanTouch = false, false
	local function vol(props)
		props.Shape, props.ShapeStyle, props.Rate, props.Enabled = Enum.ParticleEmitterShape.Box, Enum.ParticleEmitterShapeStyle.Volume, props.Rate * mult, false
		return Utils.addParticles(p, props)
	end
	local dust = vol(smoke({Size = NSQ(0, 1.4, 1, 6.5), Transparency = NSQ(0, 0.3, 0.5, 0.5, 1, 1), Lifetime = NumberRange.new(0.7, 1.2), Speed = NumberRange.new(5, 12),
		Drag = 2, EmissionDirection = Enum.NormalId.Top, SpreadAngle = Vector2.new(65, 65), RotSpeed = NumberRange.new(-40, 40), Rate = 34}))
	local spray = vol({Texture = "rbxasset://textures/particles/smoke_main.dds", Color = CSQ(0, CFG.WHITE, 1, Color3.fromRGB(190, 232, 255)),
		Size = NSQ(0, 1, 1, 4.6), Transparency = NSQ(0, 0, 0.6, 0.35, 1, 1), Lifetime = NumberRange.new(0.5, 0.95), Speed = NumberRange.new(16, 30),
		Acceleration = Vector3.new(0, -55, 0), EmissionDirection = Enum.NormalId.Top, SpreadAngle = Vector2.new(50, 14), LightEmission = 0.35, Rate = 85})
	return {part = p, dust = dust, spray = spray, ring = 0}
end

local ray = RaycastParams.new()
ray.FilterType = Enum.RaycastFilterType.Exclude
ray.IgnoreWater = false
ray.RespectCanCollide = true

local function step(char, st, now)
	local root = char:FindFirstChild("HumanoidRootPart")
	if not root then return end
	local v = root.AssemblyLinearVelocity
	local hit = workspace:Raycast(root.Position, Vector3.new(0, -LOW - 2, 0), ray)
	local h = hit and root.Position.Y - hit.Position.Y or math.huge
	local water = hit ~= nil and hit.Material == Enum.Material.Water
	local grounded = h < STAND
	if grounded then
		if st.air and now - st.airT > 0.12 and st.fall > 36 and not char:GetAttribute("Flying") then land(char, hit.Position, water, st.fall) end
		st.air, st.fall = false, 0
	else
		if not st.air then
			st.air, st.airT, st.fall = true, now, 0
			if v.Y > 26 and hit then
				if water then splash(hit.Position, 0) else puff(hit.Position, 1.7, 7) end
			end
		end
		st.fall = math.max(st.fall * 0.9, -v.Y)
	end
	-- vuelo rasante
	local fast = char:GetAttribute("Flying") == true and h < LOW and Vector3.new(v.X, 0, v.Z).Magnitude > FAST
	if fast and not st.wake then st.wake = buildWake(char) end
	local w = st.wake
	if w and w.part.Parent then
		if fast then
			local flat = Vector3.new(v.X, 0, v.Z)
			local at = hit.Position + Vector3.new(0, 0.2, 0) + flat * 0.14 -- por delante: así se ve abrirse a los lados
			w.part.CFrame = CFrame.lookAt(at, at + flat)
			if not water and now - (w.toneT or 0) > 0.4 then
				w.toneT = now
				w.dust.Color = ColorSequence.new(tone(hit.Position))
			end
			if water and now - w.ring > 0.16 then
				w.ring = now
				local f = folderFor("Onda", 1)
				VFX.spawnExpandingRing(f, hit.Position + flat * 0.1 + Vector3.new(0, 0.12, 0), Vector3.yAxis, 0, 9, 0.8, Color3.fromRGB(215, 245, 255))
			end
		end
		w.dust.Enabled, w.spray.Enabled = fast and not water, fast and water
	end
end

local function fadeOut(char) -- los enemigos se deshacen en luz antes de reaparecer
	for _, d in ipairs(char:GetDescendants()) do
		if (d:IsA("BasePart") or d:IsA("Decal")) and d.Transparency < 1 then Utils.TW(d, {Transparency = 1}, 0.7) end
	end
end

local function fallen(char, npc) -- derrota: cae al suelo y el ki se escapa del cuerpo
	local root = char:FindFirstChild("HumanoidRootPart")
	if not root then return end
	Poses.collapse(char)
	task.delay(0.55, function() -- el golpe contra el suelo
		if not root.Parent then return end
		puff(root.Position - Vector3.new(0, 2.8, 0) - root.CFrame.LookVector * 1.8, 2.6, 14)
		Sounds.playAt(root.Position, CFG.SOUND_HIT_HEAVY, 0.45, 0.65)
	end)
	if npc then task.delay(1.9, fadeOut, char) end
	if char == player.Character then
		local ring = workspace:FindFirstChild("Arena") and workspace.Arena:FindFirstChild("Piso")
		if not (ring and (ring.Position - root.Position).Magnitude < 90) then -- en el torneo ya lo anuncia la arena
			UI.Shout("¡DERROTADO!", true, 1.6, Color3.fromRGB(205, 30, 30))
		end
		Camera.Shake(0.3, 0.35, 1.2)
		local cc = Instance.new("ColorCorrectionEffect") -- el mundo pierde el color hasta reaparecer
		cc.Name = "Derrota"
		cc.Parent = game:GetService("Lighting")
		Utils.TW(cc, {Saturation = -0.75, Contrast = 0.12, Brightness = -0.06}, 0.9)
		player.CharacterAdded:Once(function()
			Utils.TW(cc, {Saturation = 0, Contrast = 0, Brightness = 0}, 0.5)
			Debris:AddItem(cc, 0.6)
		end)
	end
	local f = folderFor("Derrota", 3)
	local p = Utils.newPart(Vector3.new(3, 4, 2), CFG.WHITE, 1, root.Position, f)
	p.CanQuery, p.CanTouch = false, false
	Utils.addParticles(p, {
		Texture = CFG.PARTICLE_SPARK_TEXTURE or "", Color = CSQ(0, CFG.WHITE, 1, CFG.CYAN), Size = NSQ(0, 0.2, 0.3, 0.9, 1, 0), Transparency = NSQ(0, 0, 0.7, 0.2, 1, 1),
		Lifetime = NumberRange.new(1, 2), Speed = NumberRange.new(2, 8), Acceleration = Vector3.new(0, 7, 0), SpreadAngle = Vector2.new(180, 180),
		Shape = Enum.ParticleEmitterShape.Box, ShapeStyle = Enum.ParticleEmitterShapeStyle.Volume, Rate = 0,
	}):Emit(math.floor(46 * mult))
	Extras.hitStar(f, root.Position, 12, CFG.CYAN, 0.26)
	VFX.spawnExpandingRing(f, root.Position, Vector3.yAxis, 0, 12, 0.6, CFG.WHITE)
end

local function track(char)
	local st = {air = false, airT = 0, fall = 0}
	state[char] = st
	local hum = char:WaitForChild("Humanoid", 8)
	if hum then hum.Died:Connect(function() fallen(char) end) end
end

local function forget(char)
	local st = state[char]
	state[char] = nil
	if st and st.wake then st.wake.part:Destroy() end
end

function M.levelUp(level)
	UI.Shout("¡NIVEL " .. tostring(level) .. "!", true, 1.4, Color3.fromRGB(255, 150, 20))
	local char = player.Character
	local root = char and char:FindFirstChild("HumanoidRootPart")
	if not root then return end
	local feet = root.Position - Vector3.new(0, 2.7, 0)
	local f = folderFor("SubidaNivel", 4)
	local gold = CFG.GOLD
	Extras.lightPillar(f, feet, 0.17, gold)
	Extras.hitStar(f, root.Position, 11, gold, 0.18)
	for i = 0, 2 do VFX.spawnExpandingRing(f, feet + Vector3.new(0, 0.2 + i * 1.6, 0), Vector3.yAxis, i * 0.14, 14 - i * 2, 0.7, i == 1 and CFG.WHITE or gold) end
	local p = Utils.newPart(Vector3.new(5, 1, 5), gold, 1, feet, f)
	p.CanQuery, p.CanTouch = false, false
	local em = Utils.addParticles(p, {
		Texture = "rbxasset://textures/particles/sparkles_main.dds", Color = CSQ(0, CFG.WHITE, 1, gold), Size = NSQ(0, 0, 0.2, 0.9, 1, 0), Transparency = NSQ(0, 0, 1, 0.4),
		Lifetime = NumberRange.new(1, 1.8), Speed = NumberRange.new(6, 14), EmissionDirection = Enum.NormalId.Top, SpreadAngle = Vector2.new(12, 12),
		Shape = Enum.ParticleEmitterShape.Box, ShapeStyle = Enum.ParticleEmitterShapeStyle.Volume, LightEmission = 1, Rate = 70 * mult,
	})
	task.delay(1.4, function() em.Enabled = false end)
	Extras.screenFlash(gold, 0.2, 0.03, 0.4)
	Camera.Shake(0.3, 0.25, 1.3)
	Sounds.playAt(root.Position, CFG.SOUND_LAUNCH, 0.6, 1.3)
end

function M.Init()
	local function watch(plr)
		plr.CharacterAdded:Connect(function(c) task.spawn(track, c) end)
		plr.CharacterRemoving:Connect(forget)
		if plr.Character then task.spawn(track, plr.Character) end
	end
	for _, plr in ipairs(Players:GetPlayers()) do watch(plr) end
	Players.PlayerAdded:Connect(watch)
	task.spawn(function()
		local npcs = workspace:WaitForChild("NPCs", 30)
		if not npcs then return end
		local function npc(m)
			if m.Name == "GranMono" then return end -- el jefe tiene su propia caída
			local hum = m:WaitForChild("Humanoid", 8)
			if hum then hum.Died:Once(function() fallen(m, true) end) end
		end
		npcs.ChildAdded:Connect(npc)
		for _, m in ipairs(npcs:GetChildren()) do task.spawn(npc, m) end
	end)
	local nextFilter = 0
	RunService.Heartbeat:Connect(function()
		local now = os.clock()
		if now >= nextFilter then
			nextFilter = now + 1
			local ignore = {workspace:FindFirstChild("NPCs"), workspace:FindFirstChild("Efectos")}
			for _, plr in ipairs(Players:GetPlayers()) do
				if plr.Character then ignore[#ignore + 1] = plr.Character end
			end
			ray.FilterDescendantsInstances = ignore
		end
		for char, st in pairs(state) do
			if char.Parent then step(char, st, now) end
		end
	end)
end

return M
