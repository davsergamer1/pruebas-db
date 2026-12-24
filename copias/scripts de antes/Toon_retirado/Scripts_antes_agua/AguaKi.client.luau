--[[
AguaKi (LocalScript)
El agua reacciona al ki: los rayos que pasan rozando el lago levantan dos cortinas de agua y,
si dan en el agua, sale un géiser. Solo es imagen; no toca el daño ni a nadie.
Para quitarlo, pon ACTIVO = false.
]]
local ACTIVO = true
if not ACTIVO then return end

local RS = game:GetService("ReplicatedStorage")
local Debris = game:GetService("Debris")
local TweenService = game:GetService("TweenService")
local CFG = require(RS:WaitForChild("KamehamehaConfig"))
local remotes = RS:WaitForChild("KamehamehaRemotes")
local mult = CFG.MULT -- sigue al modo de gráficos
local SMOKE = "rbxasset://textures/particles/smoke_main.dds"
local RING = CFG.TEX and CFG.TEX.RING
local WHITE, BLUE = Color3.fromRGB(245, 252, 255), Color3.fromRGB(150, 214, 250)

local ray = RaycastParams.new()
ray.FilterType = Enum.RaycastFilterType.Include
ray.FilterDescendantsInstances = {workspace.Terrain}
ray.IgnoreWater = false

local function K(...)
	local v, out = {...}, {}
	for i = 1, #v, 2 do out[#out + 1] = NumberSequenceKeypoint.new(v[i], v[i + 1]) end
	return NumberSequence.new(out)
end
local function waterUnder(p, reach)
	local hit = workspace:Raycast(p + Vector3.new(0, 1.5, 0), Vector3.new(0, -reach - 1.5, 0), ray)
	return hit and hit.Material == Enum.Material.Water and hit.Position or nil
end
local function holder(cf, life)
	local p = Instance.new("Part")
	p.Name, p.Size, p.Transparency, p.CFrame = "AguaFX", Vector3.new(2, 0.2, 2), 1, cf
	p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = true, false, false, false, false
	p.Parent = workspace
	Debris:AddItem(p, life)
	return p
end
local function emitter(p, props)
	local e = Instance.new("ParticleEmitter")
	e.Texture, e.Color, e.LightEmission, e.LightInfluence, e.Rate = SMOKE, ColorSequence.new(WHITE, BLUE), 0.25, 0.7, 0
	e.EmissionDirection = Enum.NormalId.Top
	for k, v in pairs(props) do e[k] = v end
	e.Parent = p
	return e
end
local function ripple(pos, size, time)
	if not RING then return end
	local p = holder(CFrame.new(pos + Vector3.new(0, 0.2, 0)), time + 0.1)
	p.Size = Vector3.new(size * 0.2, 0.05, size * 0.2)
	local d = Instance.new("Decal")
	d.Texture, d.Face, d.Color3, d.Transparency = RING, Enum.NormalId.Top, WHITE, 0.15
	d.Parent = p
	TweenService:Create(p, TweenInfo.new(time, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {Size = Vector3.new(size, 0.05, size)}):Play()
	TweenService:Create(d, TweenInfo.new(time, Enum.EasingStyle.Quad, Enum.EasingDirection.In), {Transparency = 1}):Play()
end

-- Chapuzón: suena desde el agua, más grave cuanto más grande
local function splash(p, k)
	local a = Instance.new("AudioPlayer")
	a.Asset, a.Volume, a.PlaybackSpeed = "rbxasset://sounds/impact_water.mp3", 0.5 + 0.6 * k, (1.15 - 0.45 * k) * (0.94 + math.random() * 0.12)
	a.Parent = p
	local e = Instance.new("AudioEmitter")
	e:SetDistanceAttenuation({[0] = 1, [25] = 0.9, [120] = 0.45, [320] = 0})
	e.Parent = p
	local w = Instance.new("Wire")
	w.SourceInstance, w.TargetInstance = a, e
	w.Parent = p
	a:Play()
end

-- Géiser donde el ki golpea el agua (k: 0 a 1)
local function geyser(pos, k)
	local p = holder(CFrame.new(pos), 4)
	local h = 34 + 46 * k
	splash(p, k)
	emitter(p, {Size = K(0, 2 + 2 * k, 0.5, 5 + 5 * k, 1, 7 + 7 * k), Transparency = K(0, 0.1, 0.6, 0.35, 1, 1), Lifetime = NumberRange.new(0.8, 1.5),
		Speed = NumberRange.new(h * 0.45, h), Acceleration = Vector3.new(0, -62, 0), SpreadAngle = Vector2.new(7, 7), RotSpeed = NumberRange.new(-60, 60), Rotation = NumberRange.new(0, 360)}):Emit(math.floor((26 + 26 * k) * mult))
	emitter(p, {Size = K(0, 1.2 + k, 1, 4 + 4 * k), Transparency = K(0, 0.15, 0.7, 0.5, 1, 1), Lifetime = NumberRange.new(0.6, 1.1),
		Speed = NumberRange.new(h * 0.35, h * 0.6), Acceleration = Vector3.new(0, -70, 0), SpreadAngle = Vector2.new(42, 42), Rotation = NumberRange.new(0, 360)}):Emit(math.floor((22 + 24 * k) * mult))
	emitter(p, {Size = K(0, 0.45, 1, 0.2), Transparency = K(0, 0, 0.8, 0.1, 1, 1), Lifetime = NumberRange.new(0.9, 1.7), Speed = NumberRange.new(h * 0.4, h * 0.95),
		Acceleration = Vector3.new(0, -75, 0), SpreadAngle = Vector2.new(34, 34), LightEmission = 0.6}):Emit(math.floor((34 + 40 * k) * mult))
	for i = 0, 2 do
		task.delay(i * 0.16, ripple, pos, (14 + 22 * k) * (1 + i * 0.35), 0.9 + i * 0.15)
	end
end

-- Cortinas a los dos lados del rayo mientras dura
local function curtains(a, b, k, dur)
	local d = b - a
	local len = d.Magnitude
	if len < 6 then return end
	local dir = d.Unit
	local side = dir:Cross(Vector3.yAxis)
	if side.Magnitude < 0.3 then return end -- casi vertical
	side = side.Unit
	local step = math.max(7, len / (CFG.LOW_END and 10 or 24))
	for s = step, len, step do
		local w = waterUnder(a + dir * s, 11 + 5 * k)
		if w then
			task.delay(s / len * 0.16, function()
				for _, sg in ipairs({-1, 1}) do
					local up = (Vector3.yAxis + side * sg * 0.45).Unit
					local p = holder(CFrame.fromMatrix(w + side * sg * (1.5 + 2.5 * k), dir, up), dur + 1.4)
					p.Size = Vector3.new(step, 0.2, 0.6)
					local e = emitter(p, {Size = K(0, 0.9 + 0.8 * k, 1, 3 + 2.4 * k), Transparency = K(0, 0.2, 0.6, 0.5, 1, 1), Lifetime = NumberRange.new(0.45, 0.8),
						Speed = NumberRange.new(14 + 10 * k, 24 + 20 * k), Acceleration = Vector3.new(0, -62, 0), SpreadAngle = Vector2.new(9, 9), Rotation = NumberRange.new(0, 360),
						Shape = Enum.ParticleEmitterShape.Box, ShapeStyle = Enum.ParticleEmitterShapeStyle.Volume, Rate = (15 + 9 * k) * mult})
					task.delay(dur, function() e.Enabled = false end)
				end
			end)
		end
	end
end

local function beam(a, b, k, dur)
	if typeof(a) ~= "Vector3" or typeof(b) ~= "Vector3" then return end
	local cam = workspace.CurrentCamera
	if cam and math.min((cam.CFrame.Position - a).Magnitude, (cam.CFrame.Position - b).Magnitude) > 420 then return end
	curtains(a, b, k, dur)
	local w = waterUnder(b, 3)
	if w then task.delay(0.16, geyser, w, k) end
end
local function num(v, default) return math.clamp(tonumber(v) or default, 0, 1) end

local function on(name, fn)
	task.spawn(function()
		local r = remotes:WaitForChild(name, 60)
		if r then r.OnClientEvent:Connect(fn) end
	end)
end
on("FireBeam", function(_, a, b, power) beam(a, b, num(power, 0.5), 0.9) end)
on("FinalFlashFire", function(_, a, b, power, dur) beam(a, b, num(power, 0.8), math.min(tonumber(dur) or 1, 2)) end)
on("KiBlastFx", function(_, _, b, travel)
	if typeof(b) ~= "Vector3" then return end
	local w = waterUnder(b, 3)
	if w then task.delay(tonumber(travel) or 0.2, geyser, w, 0) end
end)
on("GenkiThrow", function(_, _, b, power, travel)
	if typeof(b) ~= "Vector3" then return end
	local w = waterUnder(b, 8)
	if w then task.delay(tonumber(travel) or 1, geyser, w, 0.6 + 0.4 * num(power, 0.5)) end
end)
local SKILLS = {masenko = 0.35, galick_gun = 0.6, death_beam = 0, big_bang = 0.7}
on("SkillFx", function(_, id, a, b)
	local k = SKILLS[id]
	if k then beam(a, b, k, id == "death_beam" and 0.2 or 0.7) end
end)
