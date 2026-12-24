--[[
Fauna (LocalScript)
Animales que pasean por el mapa: una familia de dinosaurios en la pradera y pterodáctilos
sobre el cañón, y carpas que saltan en el lago. Solo adornan. El recorrido sale del reloj del servidor, así que todos los
jugadores los ven en el mismo sitio sin que haya que enviar nada.
Para quitarlos, pon ACTIVA = false.
]]
local ACTIVA = true
if not ACTIVA then return end

local RS = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Players = game:GetService("Players")
local player = Players.LocalPlayer
local templates = RS:WaitForChild("Fauna")
local CFG = require(RS:WaitForChild("KamehamehaConfig"))

local folder = Instance.new("Folder")
folder.Name = "Animales"
folder.Parent = workspace

local ray = RaycastParams.new()
ray.FilterType = Enum.RaycastFilterType.Include
ray.FilterDescendantsInstances = {workspace.Terrain}

-- piezas: su sitio respecto al centro del animal y el punto por el que giran
local function build(name, scale, joints)
	local m = templates:WaitForChild(name):Clone()
	m:ScaleTo(scale)
	m:PivotTo(CFrame.new())
	local parts = {}
	for part, pivot in pairs(joints) do
		local p = m:WaitForChild(part)
		parts[part] = {p = p, off = p.CFrame, pivot = CFrame.new(pivot * scale), rot = CFrame.new()}
	end
	m.Parent = folder
	return {m = m, scale = scale, parts = parts}
end
local list, frames = {}, {}
local function push(a, cf)
	for _, d in pairs(a.parts) do
		list[#list + 1] = d.p
		frames[#frames + 1] = cf * d.pivot * d.rot * d.pivot:Inverse() * d.off
	end
end

-- ═════ Dinosaurios ═════
local CENTRO, RX, RZ = Vector3.new(-140, 0, 10), 46, 32
local VUELTA = 2 * math.pi * math.sqrt((RX * RX + RZ * RZ) / 2) -- largo aproximado del paseo
local JOINTS = {
	Cuerpo = Vector3.zero, Cuello = Vector3.new(0, -1.5, -3.4), Cola = Vector3.new(0, -3.4, 5.8),
	PataDI = Vector3.new(-2.2, -2, -1.2), PataDD = Vector3.new(2.2, -2, -1.2), PataTI = Vector3.new(-2, -1.8, 3.6), PataTD = Vector3.new(2, -1.8, 3.6),
}
local herd = {
	{a = build("Dino", 1.5, JOINTS), behind = 0, side = 0, speed = 3.4},
	{a = build("Dino", 0.62, JOINTS), behind = 25, side = 4, speed = 3.4},
	{a = build("Dino", 0.5, JOINTS), behind = 36, side = -5, speed = 3.4},
}
local function spot(dist)
	local a = dist / VUELTA * math.pi * 2
	return CENTRO + Vector3.new(math.cos(a) * RX, 0, math.sin(a) * RZ), Vector3.new(-math.sin(a) * RX, 0, math.cos(a) * RZ).Unit
end
local PARADA = 26 -- cada tantos segundos se para a pastar
local function stepDino(d, t, dt)
	local w = 2 * math.pi / PARADA
	local s = d.speed * (t + math.sin(t * w) / w) - d.behind -- avanza y se detiene suavemente
	local moving = (1 + math.cos(t * w)) / 2
	local pos, dir = spot(s)
	pos += dir:Cross(Vector3.yAxis) * d.side
	local sc = d.a.scale
	if not d.y or os.clock() > (d.nextRay or 0) then
		d.nextRay = os.clock() + 0.2
		local hit = workspace:Raycast(pos + Vector3.new(0, 30, 0), Vector3.new(0, -60, 0), ray)
		d.goalY = hit and hit.Position.Y or d.goalY or 0
	end
	d.y = d.y and d.y + (d.goalY - d.y) * math.min(1, dt * 4) or d.goalY
	local ph = s / (3.1 * sc)
	local swing = 0.42 * moving
	local P = d.a.parts
	P.PataDI.rot = CFrame.Angles(math.sin(ph) * swing, 0, 0)
	P.PataTD.rot = CFrame.Angles(math.sin(ph + 0.5) * swing, 0, 0)
	P.PataDD.rot = CFrame.Angles(-math.sin(ph) * swing, 0, 0)
	P.PataTI.rot = CFrame.Angles(-math.sin(ph + 0.5) * swing, 0, 0)
	P.Cola.rot = CFrame.Angles(math.sin(t * 0.9 + d.behind) * 0.07, math.sin(t * 1.3 + d.behind) * 0.3, 0)

	-- susto: brinco y cuello arriba
	local scare = d.scare and os.clock() - d.scare or 99
	local hop = scare < 0.5 and math.sin(scare / 0.5 * math.pi) * 2.4 * sc or 0
	local cf = CFrame.lookAt(Vector3.new(pos.X, d.y + (9 + math.abs(math.sin(ph)) * 0.25 * moving) * sc + hop, pos.Z), Vector3.new(pos.X + dir.X, d.y + 9 * sc + hop + math.abs(math.sin(ph)) * 0.25 * moving * sc, pos.Z + dir.Z))
	cf *= CFrame.Angles(0, 0, math.sin(ph) * 0.025 * moving)

	-- cabeza: mira a quien se acerca; si no, pasta cuando está parado
	local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
	local yaw, pitch = math.sin(t * 0.37 + d.behind) * 0.18, -0.75 * (1 - moving) ^ 2 + math.sin(t * 2.2) * 0.04
	if root and (root.Position - cf.Position).Magnitude < 34 + 10 * sc then
		local rel = cf:PointToObjectSpace(root.Position)
		yaw = math.clamp(math.atan2(-rel.X, -rel.Z), -0.75, 0.75)
		pitch = math.clamp((rel.Y - 4 * sc) * 0.03, -0.35, 0.15)
	end
	if scare < 2.5 then pitch = 0.16 end
	d.yaw = (d.yaw or 0) + (yaw - (d.yaw or 0)) * math.min(1, dt * 2.5)
	d.pitch = (d.pitch or 0) + (pitch - (d.pitch or 0)) * math.min(1, dt * 2.5)
	P.Cuello.rot = CFrame.Angles(0, d.yaw, 0) * CFrame.Angles(d.pitch, 0, 0)
	push(d.a, cf)
end

-- ═════ Pterodáctilos ═════
local WINGS = {Cuerpo = Vector3.zero, AlaI = Vector3.new(-0.45, 0.35, -0.5), AlaD = Vector3.new(0.45, 0.35, -0.5)}
local flock = {}
for i, f in ipairs({
	{c = Vector3.new(-20, 118, -300), r = 138, s = 20, k = 3.4}, {c = Vector3.new(0, 128, -290), r = 153, s = 20, k = 2.6, lag = 0.22},
	{c = Vector3.new(180, 150, -180), r = 214, s = -17, k = 3.6}, {c = Vector3.new(-300, 135, 120), r = 206, s = 18, k = 3}, {c = Vector3.new(-300, 98, 120), r = 158, s = 18, k = 2.4, lag = 0.2},
}) do
	if not (CFG.LOW_END and i > 3) then
		f.a = build("Ptero", f.k, WINGS)
		for _, d in pairs(f.a.parts) do d.p.CanQuery, d.p.CastShadow = false, false end
		f.seed = i * 1.7
		flock[#flock + 1] = f
	end
end
local function stepPtero(f, t)
	local a = t * f.s / f.r - (f.lag or 0)
	local sign = f.s > 0 and 1 or -1
	local pos = f.c + Vector3.new(math.cos(a) * f.r, math.sin(a * 2 + f.seed) * 12, math.sin(a) * f.r)
	local dir = Vector3.new(-math.sin(a) * sign, math.cos(a * 2 + f.seed) * 0.13 * sign, math.cos(a) * sign)
	-- aletea a rachas y luego planea
	local burst = math.clamp(math.sin(t * 0.55 + f.seed) * 2 + 0.8, 0, 1)
	local flap = math.sin(t * 7 + f.seed) * 0.55 * burst - 0.3
	local P = f.a.parts
	P.AlaI.rot = CFrame.Angles(0, 0, -flap)
	P.AlaD.rot = CFrame.Angles(0, 0, flap)
	push(f.a, CFrame.lookAt(pos, pos + dir) * CFrame.Angles(0, 0, -0.28 * sign) * CFrame.Angles(-0.75, 0, 0) + Vector3.new(0, -math.cos(t * 7 + f.seed) * 0.5 * burst, 0))
end

-- ═════ Carpas ═════
local AGUA = -4 -- altura del lago
local SALTO, CADA = 1.35, 9.5 -- duración del salto y segundos entre saltos
local fish = {}
for g, b in ipairs({
	{c = Vector3.new(-490, 0, 238), rx = 60, rz = 44}, {c = Vector3.new(-392, 0, 30), rx = 13, rz = 66, puente = 42}, {c = Vector3.new(-500, 0, -92), rx = 58, rz = 28},
	{c = Vector3.new(401, 0, 112), rx = 22, rz = 14, agua = -1.5, lento = 0.45, puenteX = 398}, -- estanque del dojo
}) do
	for i = 1, CFG.LOW_END and 2 or 5 do
		local f = {b = b, a = build("Pez", 1 + (i * 7 % 4) * 0.22, {Cuerpo = Vector3.zero}), seed = g * 2.3 + i * 1.9, lane = b.agua and 0.98 + i * 0.02 or 0.7 + i * 0.075, s = (g % 2 == 0 and -1 or 1) * (7 + i % 3) * (b.lento or 1)}
		fish[#fish + 1] = f
	end
end
local SPLASH = "rbxasset://textures/particles/smoke_main.dds"
local function splash(pos, k)
	local p = Instance.new("Part")
	p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.Transparency, p.Size = true, false, false, false, 1, Vector3.new(1.5, 0.2, 1.5)
	p.Position = pos
	p.Parent = folder
	local e = Instance.new("ParticleEmitter")
	e.Texture, e.Rate, e.LightInfluence, e.LightEmission = SPLASH, 0, 0.6, 0.3
	e.Color = ColorSequence.new(Color3.fromRGB(215, 240, 255))
	e.Size = NumberSequence.new({NumberSequenceKeypoint.new(0, 0.5 * k), NumberSequenceKeypoint.new(1, 1.3 * k)})
	e.Transparency = NumberSequence.new({NumberSequenceKeypoint.new(0, 0.25), NumberSequenceKeypoint.new(1, 1)})
	e.Lifetime, e.Speed, e.SpreadAngle = NumberRange.new(0.4, 0.75), NumberRange.new(6, 12), Vector2.new(28, 28)
	e.Acceleration, e.EmissionDirection = Vector3.new(0, -30, 0), Enum.NormalId.Top
	e.Parent = p
	e:Emit(12)
	task.delay(1, p.Destroy, p)
end
local function stepFish(f, t, near)
	local r = (f.b.rx + f.b.rz) / 2 * f.lane
	local a = t * f.s / r + f.seed
	local sign = f.s > 0 and 1 or -1
	local pos = f.b.c + Vector3.new(math.cos(a) * f.b.rx * f.lane, 0, math.sin(a) * f.b.rz * f.lane)
	local dir = Vector3.new(-math.sin(a) * f.b.rx, 0, math.cos(a) * f.b.rz).Unit * sign
	local u = ((t + f.seed * 3.1) % CADA) / SALTO
	local jumping = u < 1
	local AGUA = f.b.agua or AGUA
	local y, pitch = AGUA - (f.b.agua and 1.1 or 1.7) + math.sin(t * 0.8 + f.seed) * 0.35, 0
	if jumping then
		local free = f.b.puente and math.clamp((math.abs(pos.Z - f.b.puente) - 6) / 8, 0, 1) or f.b.puenteX and math.clamp((math.abs(pos.X - f.b.puenteX) - 6) / 6, 0, 0.6) or 1 -- no atraviesan el puente
		y += math.sin(u * math.pi) * (6.5 + f.a.scale * 2) * free
		pitch = math.cos(u * math.pi) * 1.05 * free
	end
	local wet = y > AGUA
	if near and f.wet ~= nil and wet ~= f.wet then splash(Vector3.new(pos.X, AGUA + 0.1, pos.Z), f.a.scale) end
	f.wet = wet
	local wag = math.sin(t * (jumping and 16 or 7) + f.seed) * 0.16
	push(f.a, CFrame.lookAt(Vector3.new(pos.X, y, pos.Z), Vector3.new(pos.X, y, pos.Z) + dir) * CFrame.Angles(pitch, wag, 0))
end

-- ═════ Ranas del valle: van y vienen a saltitos; si te acercas mucho, brincan ═════
local frogs = {}
for i, q in ipairs({
	{Vector3.new(184.0, 10.07, 484.0), 0.95},
	{Vector3.new(225.0, 9.41, 515.0), 0.95},
	{Vector3.new(208.0, 12.86, 466.0), 1.50},
	{Vector3.new(133.0, 11.14, 503.0), 0.95},
	{Vector3.new(112.0, 11.32, 525.0), 0.95}
}) do
	frogs[i] = {home = q[1], a = build("Rana", q[2], {Cuerpo = Vector3.zero}), seed = i * 1.37, yaw = i * 1.9}
end
-- Gallinas de la granja: el mismo ir y venir, pero caminando a pasitos y picoteando
for i, q in ipairs({Vector3.new(-184, 1, 243), Vector3.new(-187, 1, 230), Vector3.new(-181, 1, 238), Vector3.new(-126, 1, 239), Vector3.new(-190, 1, 247)}) do
	if not (CFG.LOW_END and i > 3) then
		frogs[#frogs + 1] = {home = q, a = build("Gallina", 0.85 + (i % 3) * 0.14, {Cuerpo = Vector3.zero}), seed = 20 + i * 2.11, yaw = i * 1.3, hen = true}
	end
end
local function frogSpot(f, n) -- sitio del salto número n
	local r = Random.new(math.floor(f.seed * 1000) + n)
	local ang, d = r:NextNumber(0, math.pi * 2), r:NextNumber(0, 3.2)
	return f.home + Vector3.new(math.cos(ang) * d, 0, math.sin(ang) * d)
end
local function stepFrog(f, t, dt)
	local x = (t + f.seed * 2) / 3.6
	local n = math.floor(x)
	local u = math.clamp((x - n) * 3.6 / (f.hen and 1.5 or 0.55), 0, 1)
	local from, to = frogSpot(f, n - 1), frogSpot(f, n)
	local pos = from:Lerp(to, u)
	local d = to - from
	if d.Magnitude > 0.2 then f.goal = math.atan2(-d.X, -d.Z) end
	local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
	if root and (root.Position - pos).Magnitude < 9 and os.clock() - (f.scare or 0) > 1.6 then f.scare = os.clock() end
	local s = f.scare and os.clock() - f.scare or 9
	local hop = (f.hen and math.abs(math.sin(u * math.pi * 4)) * 0.3 or math.sin(u * math.pi) * 1.9) + (s < 0.6 and math.sin(s / 0.6 * math.pi) * 3 or 0)
	local diff = ((f.goal or 0) - f.yaw + math.pi) % (math.pi * 2) - math.pi
	f.yaw += diff * math.min(1, dt * 9)
	local hit = f.y == nil and workspace:Raycast(pos + Vector3.new(0, 12, 0), Vector3.new(0, -30, 0), ray) or nil
	f.y = hit and hit.Position.Y or f.y or f.home.Y
	if u >= 1 and f.last ~= n then -- al aterrizar, vuelve a mirar el suelo
		f.last = n
		local g = workspace:Raycast(pos + Vector3.new(0, 12, 0), Vector3.new(0, -30, 0), ray)
		f.goalY = g and g.Position.Y
	end
	f.y += ((f.goalY or f.y) - f.y) * math.min(1, dt * 10)
		local pitch = hop > 0.05 and math.cos(u * math.pi) * 0.35 or 0
	if f.hen then
		pitch = u >= 1 and -math.max(0, math.sin(t * 5 + f.seed)) ^ 3 * 0.75 * (math.sin(t * 0.9 + f.seed) > -0.2 and 1 or 0) or 0 -- picotea
	end
	push(f.a, CFrame.new(pos.X, f.y + (f.hen and 1.05 or 1.35) * f.a.scale + hop, pos.Z) * CFrame.Angles(0, f.yaw, 0) * CFrame.Angles(pitch, 0, 0))
end

-- ═════ Desierto: plantas rodadoras y remolinos de polvo ═════
local weeds = {}
for i, q in ipairs({ -- rectas despejadas: de, a, velocidad
	{Vector3.new(-206, 0, -235), Vector3.new(178, 0, -235), 15}, {Vector3.new(300, 0, -196), Vector3.new(-120, 0, -254), 12},
	{Vector3.new(-200, 0, -166), Vector3.new(180, 0, -299), 17}, {Vector3.new(-240, 0, -217), Vector3.new(270, 0, -141), 13}, {Vector3.new(352, 0, -219), Vector3.new(-8, 0, -272), 14},
}) do
	if not (CFG.LOW_END and i > 2) then
		weeds[#weeds + 1] = {from = q[1], to = q[2], s = q[3], len = (q[2] - q[1]).Magnitude, a = build("Rodadora", 0.75 + (i % 3) * 0.25, {Cuerpo = Vector3.zero, Dentro = Vector3.zero}), seed = i * 77}
	end
end
local function floorY(o, pos) -- altura del suelo, mirándola pocas veces
	if not o.y or os.clock() > (o.nextRay or 0) then
		o.nextRay = os.clock() + 0.12
		local hit = workspace:Raycast(pos + Vector3.new(0, 40, 0), Vector3.new(0, -70, 0), ray)
		o.y = hit and hit.Position.Y or o.y or 0
	end
	return o.y
end
local function stepWeed(w, t)
	local s = ((t + w.seed) * w.s + math.sin(t * 0.5 + w.seed) * 9) % w.len -- a rachas, como el viento
	local dir = (w.to - w.from).Unit
	local pos = w.from + dir * s
	pos += dir:Cross(Vector3.yAxis) * math.sin(s * 0.03 + w.seed) * 5
	local r = 2 * w.a.scale
	local k = math.clamp(math.min(s, w.len - s) / 14, 0, 1) -- al principio y al final asoma del suelo
	local hop = math.abs(math.sin(s * 0.16)) ^ 2 * 2.6 * w.a.scale
	local y = floorY(w, pos) + (r + hop) * k - r * 1.3 * (1 - k)
	push(w.a, CFrame.new(pos.X, y, pos.Z) * CFrame.fromAxisAngle(dir:Cross(Vector3.yAxis), -s / r))
end

local devils = {}
for i, q in ipairs({{Vector3.new(20, 0, -255), 62}, {Vector3.new(190, 0, -225), 48}}) do
	local p = Instance.new("Part")
	p.Name, p.Size, p.Transparency = "Remolino", Vector3.one, 1
	p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = true, false, false, false, false
	local es = {}
	for j = 1, 3 do
		local e = Instance.new("ParticleEmitter")
		local at = Instance.new("Attachment")
		at.Parent = p
		e.Texture, e.LightInfluence, e.LightEmission = "rbxasset://textures/particles/smoke_main.dds", 1, 0
		e.Color = ColorSequence.new(Color3.fromRGB(222, 176, 134))
		e.Size = NumberSequence.new({NumberSequenceKeypoint.new(0, 1.2), NumberSequenceKeypoint.new(1, 6.5)})
		e.Transparency = NumberSequence.new({NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.15, 0.28), NumberSequenceKeypoint.new(0.6, 0.5), NumberSequenceKeypoint.new(1, 1)})
		e.Lifetime, e.Speed, e.SpreadAngle = NumberRange.new(1.5, 2.1), NumberRange.new(11, 14), Vector2.new(7, 7)
		e.RotSpeed, e.Rotation, e.EmissionDirection = NumberRange.new(120, 220), NumberRange.new(0, 360), Enum.NormalId.Top
		e.Rate = 0
		e.LockedToPart = true -- toda la columna gira con el remolino
		e.Parent = at
		es[j] = {e = e, at = at}
	end
	p.Parent = folder
	devils[i] = {p = p, c = q[1], r = q[2], es = es, seed = i * 41}
end
local function stepDevil(v, t, near)
	local a = t * 0.11 + v.seed
	local pos = v.c + Vector3.new(math.cos(a) * v.r, 0, math.sin(a * 1.7) * v.r * 0.5)
	local alive = near and math.sin(t * 0.13 + v.seed) > -0.35 -- aparece y se deshace
	for j, e in ipairs(v.es) do
		e.e.Rate = alive and (CFG.LOW_END and 5 or 13) or 0
		local b = j / 3 * math.pi * 2
		e.at.Position = Vector3.new(math.cos(b) * 1.5, 0, math.sin(b) * 1.5)
	end
	v.p.CFrame = CFrame.new(pos.X, floorY(v, pos), pos.Z) * CFrame.Angles(0, t * 5, 0)
end

-- ═════ Granja: aspas del molino y vacas ═════
local farm = {}
task.spawn(function()
	local g = workspace:WaitForChild("Mapa"):WaitForChild("Granja", 60)
	if not g then return end
	local function add(d)
		if d.Name == "Aspas" then
			farm[d] = {base = d:GetAttribute("Base") or d.CFrame, sails = true}
		elseif d.Name == "Vaca" then
			farm[d] = {base = d:GetAttribute("Base") or d.CFrame, seed = d.Position.X, h = d.Size.Y / 2}
		end
	end
	for _, d in g:GetDescendants() do add(d) end
	g.DescendantAdded:Connect(add)
	g.DescendantRemoving:Connect(function(d) farm[d] = nil end)
end)
local function stepFarm(t, eye)
	for p, f in pairs(farm) do
		if (eye - f.base.Position).Magnitude < (f.sails and 700 or 220) then
			list[#list + 1] = p
			if f.sails then
				frames[#frames + 1] = f.base * CFrame.Angles(0, 0, t * 0.45)
			else -- se balancea y, a ratos, baja la cabeza a pastar
				local graze = math.clamp(math.sin(t * 0.35 + f.seed) * 3, 0, 1)
				local feet = CFrame.new(0, -f.h, 0)
				frames[#frames + 1] = f.base * feet * CFrame.Angles(-graze * (0.13 + math.sin(t * 4 + f.seed) * 0.03), math.sin(t * 0.21 + f.seed) * 0.35, math.sin(t * 1.4 + f.seed) * 0.02) * feet:Inverse()
			end
		end
	end
end

-- Una explosión de ki cerca los asusta
workspace.ChildAdded:Connect(function(c)
	if c.Name ~= "KiImpact" and c.Name ~= "MonoFX" then return end
	task.wait()
	local p = c:FindFirstChildWhichIsA("BasePart", true)
	if not p then return end
	for _, d in ipairs(herd) do
		if (d.a.parts.Cuerpo.p.Position - p.Position).Magnitude < 130 and os.clock() - (d.scare or 0) > 3 then
			task.delay(math.random() * 0.25, function() d.scare = os.clock() end)
		end
	end
end)

local acc = 0
RunService.PreSimulation:Connect(function(dt)
	local cam = workspace.CurrentCamera
	if not cam then return end
	local eye = cam.CFrame.Position
	local t = workspace:GetServerTimeNow() % 86400
	table.clear(list)
	table.clear(frames)
	acc += dt
	local far = (eye - CENTRO).Magnitude
	if far < 420 or not herd[1].y then for _, d in ipairs(herd) do stepDino(d, t, dt) end end -- más lejos ya no se aprecian
	for _, f in ipairs(flock) do
		if (eye - f.a.parts.Cuerpo.p.Position).Magnitude < 520 or acc > 0.25 then stepPtero(f, t) end
	end
	for _, f in ipairs(fish) do
		local d = ((eye - f.b.c) * Vector3.new(1, 0.5, 1)).Magnitude
		if d < 300 or f.wet == nil then stepFish(f, t, d < 200) end -- la primera vez, aunque estés lejos, para sacarlas del centro del mapa
	end
	for _, f in ipairs(frogs) do
		if (eye - f.home).Magnitude < 260 or not f.y then stepFrog(f, t, dt) end
	end
	stepFarm(t, eye)
	for _, w in ipairs(weeds) do
		if ((eye - w.a.parts.Cuerpo.p.Position) * Vector3.new(1, 0.6, 1)).Magnitude < 300 or acc > 0.25 then stepWeed(w, t) end
	end
	for _, v in ipairs(devils) do stepDevil(v, t, (eye - v.c).Magnitude < 330) end
	if acc > 0.25 then acc = 0 end
	if #list > 0 then workspace:BulkMoveTo(list, frames, Enum.BulkMoveMode.FireCFrameChanged) end
end)
