--[[
NieveViva (LocalScript): da vida al claro nevado (Mapa.Nieve).
Copos que caen, humo en la chimenea, pingüinos que pasean y resbalan sobre el hielo, y aurora boreal de noche.
Solo es imagen. Para quitarlo, pon ACTIVO = false.
]]
local ACTIVO = true
if not ACTIVO then return end

local RunService = game:GetService("RunService")
local Lighting = game:GetService("Lighting")
local CFG = require(game:GetService("ReplicatedStorage"):WaitForChild("KamehamehaConfig"))
local mult = CFG.MULT -- sigue al modo de gráficos
local rgb = Color3.fromRGB
local zone = workspace:WaitForChild("Mapa"):WaitForChild("Nieve", 60)
if not zone then return end
local CX, CZ, RX, RZ = -1065, 1400, 100, 84
local ICE = {x = -1022, z = 1398, rx = 20, rz = 14}

local function K(...)
	local v, out = {...}, {}
	for i = 1, #v, 2 do out[#out + 1] = NumberSequenceKeypoint.new(v[i], v[i + 1]) end
	return NumberSequence.new(out)
end
local function box(name, size, pos, parent)
	local p = Instance.new("Part")
	p.Name, p.Size, p.Position, p.Transparency = name, size, pos, 1
	p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = true, false, false, false, false
	p.Parent = parent or workspace
	return p
end

-- ═════ Copos ═════
local cloud = box("Copos", Vector3.new(120, 2, 120), Vector3.new(CX, 60, CZ))
local flakes = Instance.new("ParticleEmitter")
flakes.Texture = "rbxasset://textures/particles/smoke_main.dds"
flakes.Shape, flakes.ShapeStyle, flakes.EmissionDirection = Enum.ParticleEmitterShape.Box, Enum.ParticleEmitterShapeStyle.Volume, Enum.NormalId.Bottom
flakes.Color = ColorSequence.new(rgb(255, 255, 255))
flakes.Size = NumberSequence.new({NumberSequenceKeypoint.new(0, 0.42, 0.18), NumberSequenceKeypoint.new(1, 0.42, 0.18)})
flakes.Transparency = K(0, 1, 0.08, 0.05, 0.85, 0.05, 1, 1)
flakes.Lifetime, flakes.Speed, flakes.SpreadAngle = NumberRange.new(5, 7), NumberRange.new(5, 8), Vector2.new(22, 22)
flakes.Acceleration, flakes.LightInfluence, flakes.LightEmission, flakes.Rate = Vector3.new(0.7, 0, 0.4), 0.6, 0.15, 0
flakes.Parent = cloud

-- ═════ Chimenea ═════
local cabin = zone:WaitForChild("Cabana", 1e6)
local chimney = box("HumoCabana", Vector3.new(1.4, 0.4, 1.4), (cabin.CFrame * CFrame.new(-cabin.Size.X * 0.2, cabin.Size.Y * 0.5, cabin.Size.Z * 0.12)).Position)
local smoke = Instance.new("ParticleEmitter")
smoke.Texture, smoke.EmissionDirection = "rbxasset://textures/particles/smoke_main.dds", Enum.NormalId.Top
smoke.Color, smoke.Size, smoke.Transparency = ColorSequence.new(rgb(244, 244, 248), rgb(206, 210, 222)), K(0, 1.3, 1, 5), K(0, 0.45, 0.6, 0.72, 1, 1)
smoke.Lifetime, smoke.Speed, smoke.SpreadAngle = NumberRange.new(3, 4.6), NumberRange.new(3, 4.5), Vector2.new(8, 8)
smoke.Rotation, smoke.RotSpeed, smoke.Acceleration = NumberRange.new(0, 360), NumberRange.new(-20, 20), Vector3.new(0.8, 0.2, 0.3)
smoke.LightInfluence, smoke.Rate = 0.8, 0
smoke.Parent = chimney

-- ═════ Aurora boreal: tres cortinas de luz sobre el claro ═════
local AURORA = "rbxassetid://71865537420755"
local curtains = {}
local sky = box("Aurora", Vector3.one, Vector3.new(CX, 0, CZ))
-- {x0, z0, x1, z1, altura, curva 1, curva 2, ancho}: cada cortina es un solo haz (con varios se notaban las uniones)
for i, c in ipairs({
	{-420, 60, 380, 150, 330, 260, 240, 150}, {-300, 190, 460, 40, 372, 300, 200, 130}, {-470, 120, 120, 260, 405, 180, 260, 120}, {-60, 10, 520, 190, 350, 220, 260, 140},
}) do
	local a0, a1 = Instance.new("Attachment"), Instance.new("Attachment")
	a0.Position, a1.Position = Vector3.new(c[1], c[5], c[2]), Vector3.new(c[3], c[5] + 24, c[4])
	local s = i % 2 == 0 and -1 or 1
	a0.Axis, a1.Axis = Vector3.new(1, 0, 0.9 * s).Unit, Vector3.new(1, 0, 0.7 * s).Unit
	a0.Parent, a1.Parent = sky, sky
	local b = Instance.new("Beam")
	b.Attachment0, b.Attachment1, b.CurveSize0, b.CurveSize1 = a0, a1, c[6], c[7]
	b.FaceCamera, b.Segments, b.Width0, b.Width1 = true, 60, c[8], c[8]
	b.Texture, b.TextureMode, b.TextureLength, b.TextureSpeed = AURORA, Enum.TextureMode.Wrap, 520, 0.012 * s
	b.LightEmission, b.LightInfluence, b.Brightness, b.Enabled = 0.85, 0, 1.5, false
	b.Parent = sky
	table.insert(curtains, b)
end

-- ═════ Pingüinos ═════
local ray = RaycastParams.new()
ray.FilterType = Enum.RaycastFilterType.Include
local ice = zone:WaitForChild("Hielo")
ray.FilterDescendantsInstances = {workspace.Terrain, ice}
local birds = {}
local function addBird(p)
	if p.Name ~= "Pinguino" then return end
	local d = Vector2.new((p.Position.X - ICE.x) / (ICE.rx + 4), (p.Position.Z - ICE.z) / (ICE.rz + 4))
	table.insert(birds, {p = p, pos = p.Position, home = p.Position, yaw = select(2, p.CFrame:ToOrientation()), onIce = d.Magnitude < 1,
		wait = math.random() * 4, phase = math.random() * 6, lie = 0, y = p.Position.Y - p.Size.Y / 2})
end
for _, p in ipairs(zone:GetChildren()) do addBird(p) end
zone.ChildAdded:Connect(addBird)

local function choose(v)
	local a = math.random() * math.pi * 2
	if v.onIce then
		local r = math.sqrt(math.random())
		v.goal = Vector3.new(ICE.x + math.cos(a) * ICE.rx * r, 0, ICE.z + math.sin(a) * ICE.rz * r)
		v.slide = math.random() < 0.45 and (v.goal - v.pos).Magnitude > 9 -- se tira de barriga
	else
		v.goal, v.slide = v.home + Vector3.new(math.cos(a), 0, math.sin(a)) * math.random(3, 9), false
	end
end
local function stepBird(v, dt, now)
	local walking = false
	if v.wait > 0 then
		v.wait -= dt
		if v.wait <= 0 then choose(v) end
	elseif v.goal then
		local d = (v.goal - v.pos) * Vector3.new(1, 0, 1)
		if d.Magnitude < 0.6 then
			v.goal, v.wait = nil, 1.5 + math.random() * 5
		else
			local want = math.atan2(-d.X, -d.Z)
			local diff = (want - v.yaw + math.pi) % (math.pi * 2) - math.pi
			v.yaw += diff * math.min(1, dt * 5)
			local speed = 0
			if math.abs(diff) < 0.5 then speed = v.slide and math.clamp(d.Magnitude * 1.4, 1.5, 15) or 2.4 end
			v.pos += d.Unit * math.min(speed * dt, d.Magnitude)
			walking = speed > 0
		end
	end
	v.lie += ((v.goal and v.slide and walking and 1 or 0) - v.lie) * math.min(1, dt * 7)
	local hit = workspace:Raycast(Vector3.new(v.pos.X, 45, v.pos.Z), Vector3.new(0, -60, 0), ray)
	if hit then v.y += (hit.Position.Y - v.y) * math.min(1, dt * 12) end
	local step = walking and v.lie < 0.3 and 1 or 0
	local roll = math.sin(now * 9 + v.phase) * 0.17 * step + math.sin(now * 1.7 + v.phase) * 0.025
	local h = v.p.Size.Y / 2
	local lift = h * (1 - v.lie) + v.p.Size.Z * 0.45 * v.lie + math.abs(math.sin(now * 9 + v.phase)) * 0.12 * step
	v.p.CFrame = CFrame.new(v.pos.X, v.y + lift - 0.05, v.pos.Z) * CFrame.Angles(0, v.yaw, 0) * CFrame.Angles(-1.45 * v.lie, 0, roll)
end

local acc = 0
RunService.Heartbeat:Connect(function(dt)
	local cam = workspace.CurrentCamera
	if not cam then return end
	local p = cam.CFrame.Position
	local near = (p - Vector3.new(CX, 15, CZ)).Magnitude
	if near < 230 then
		local now = os.clock()
		for _, v in ipairs(birds) do if v.p.Parent then stepBird(v, math.min(dt, 0.1), now) end end
	end
	acc += dt
	if acc < 0.2 then return end
	acc = 0
	local inside = ((p.X - CX) / RX) ^ 2 + ((p.Z - CZ) / RZ) ^ 2 < 1.15 and p.Y < 130
	Lighting:SetAttribute("EnNieve", inside or nil) -- Clima: aquí no llueve, nieva más
	local storm = Lighting:GetAttribute("Lluvia") or 0
	flakes.Rate = near < 190 and (85 + 170 * storm) * mult or 0
	local c = Vector3.new(math.clamp(p.X, CX - RX * 0.55, CX + RX * 0.55), 0, math.clamp(p.Z, CZ - RZ * 0.45, CZ + RZ * 0.45))
	cloud.Position = Vector3.new(c.X, math.clamp(p.Y + 24, 44, 90), c.Z)
	smoke.Rate = near < 320 and 5 or 0
	-- la aurora solo con noche cerrada y sin tormenta
	local n = math.clamp(((Lighting:GetAttribute("Noche") or 0) - 0.82) / 0.15, 0, 1) * (1 - math.clamp(storm * 2, 0, 1))
	local t = os.clock()
	for i, b in ipairs(curtains) do
		b.Enabled = n > 0.01
		if n > 0.01 then -- la luz ondula de un lado a otro y muere en las puntas
			local keys = {}
			for k = 0, 8 do
				local edge = math.sin(k / 8 * math.pi)
				keys[k + 1] = NumberSequenceKeypoint.new(k / 8, math.clamp(1 - n * edge * (0.66 + 0.3 * math.sin(t * 0.4 + k * 0.9 + i * 2)), 0, 1))
			end
			b.Transparency = NumberSequence.new(keys)
		end
	end
end)
