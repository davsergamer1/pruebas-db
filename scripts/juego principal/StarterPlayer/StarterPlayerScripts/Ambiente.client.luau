--[[
Ambiente (LocalScript): da vida al mapa alrededor de la cámara.
Pétalos sobre la hierba, polvo en el desierto y bandadas de pájaros en el cielo.
Solo lo ve cada jugador en su pantalla; no afecta al combate ni al servidor.
]]
local RunService = game:GetService("RunService")
local CFG = require(game:GetService("ReplicatedStorage"):WaitForChild("KamehamehaConfig"))
local mult = CFG.MULT -- sigue al modo de gráficos

local PETAL, BIRD = "rbxassetid://91111947174946", "rbxassetid://121239957604887"

local folder = Instance.new("Folder")
folder.Name = "Ambiente"
folder.Parent = workspace

local function box(name, size)
	local p = Instance.new("Part")
	p.Name, p.Size, p.Transparency = name, size, 1
	p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = true, false, false, false, false
	p.Parent = folder
	return p
end
local function emitter(parent, props)
	local e = Instance.new("ParticleEmitter")
	e.Shape = Enum.ParticleEmitterShape.Box
	e.ShapeStyle = Enum.ParticleEmitterShapeStyle.Volume
	for k, v in pairs(props) do e[k] = v end
	e.Parent = parent
	return e
end
local fade = NumberSequence.new({NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.15, 0), NumberSequenceKeypoint.new(0.8, 0.1), NumberSequenceKeypoint.new(1, 1)})

local air = box("Aire", Vector3.new(110, 26, 110))
local petals = emitter(air, {
	Texture = PETAL, Color = ColorSequence.new(Color3.fromRGB(255, 176, 200), Color3.fromRGB(255, 205, 220)),
	Size = NumberSequence.new(0.34), Transparency = fade, Lifetime = NumberRange.new(6, 9), Rate = 14 * mult,
	Speed = NumberRange.new(0.5, 1.5), SpreadAngle = Vector2.new(180, 180), Acceleration = Vector3.new(0.5, -0.45, 0.2),
	Rotation = NumberRange.new(0, 360), RotSpeed = NumberRange.new(-110, 110), LightInfluence = 0.6, LightEmission = 0,
	Squash = NumberSequence.new({NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(0.25, -0.9), NumberSequenceKeypoint.new(0.5, 0.2), NumberSequenceKeypoint.new(0.75, -0.9), NumberSequenceKeypoint.new(1, 0)}),
})
local dust = emitter(air, {
	Texture = "rbxasset://textures/particles/smoke_main.dds", Color = ColorSequence.new(Color3.fromRGB(226, 190, 150)),
	Size = NumberSequence.new(7, 15), Lifetime = NumberRange.new(5, 8), Rate = 7 * mult,
	Transparency = NumberSequence.new({NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.35, 0.9), NumberSequenceKeypoint.new(0.7, 0.92), NumberSequenceKeypoint.new(1, 1)}),
	Speed = NumberRange.new(1, 2), SpreadAngle = Vector2.new(180, 180), Acceleration = Vector3.new(1.6, 0, 0.6),
	Rotation = NumberRange.new(0, 360), RotSpeed = NumberRange.new(-12, 12), LightInfluence = 1, Enabled = false,
})

-- bandadas: unos pocos pájaros juntos cada cierto tiempo
local sky = box("Cielo", Vector3.new(46, 10, 30))
local birds = emitter(sky, {
	Texture = BIRD, Color = ColorSequence.new(Color3.fromRGB(250, 250, 255)),
	FlipbookLayout = Enum.ParticleFlipbookLayout.Grid2x2, FlipbookMode = Enum.ParticleFlipbookMode.Loop,
	FlipbookFramerate = NumberRange.new(6, 9), FlipbookStartRandom = true,
	Size = NumberSequence.new(4.5), Lifetime = NumberRange.new(19, 20), Speed = NumberRange.new(15, 17), SpreadAngle = Vector2.new(2, 2),
	EmissionDirection = Enum.NormalId.Front, Transparency = NumberSequence.new({NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.08, 0), NumberSequenceKeypoint.new(0.9, 0), NumberSequenceKeypoint.new(1, 1)}),
	LightInfluence = 0.4, Rate = 0,
})

local GRASS = {[Enum.Material.Grass] = true, [Enum.Material.LeafyGrass] = true, [Enum.Material.Pavement] = true, [Enum.Material.Cobblestone] = true}
local ray = RaycastParams.new()
ray.FilterType = Enum.RaycastFilterType.Include
ray.FilterDescendantsInstances = {workspace.Terrain}
ray.IgnoreWater = false

local nextZone, nextFlock = 0, 4
local clock = 0
RunService.Heartbeat:Connect(function(dt)
	clock += dt
	local cam = workspace.CurrentCamera
	if not cam then return end
	local pos = cam.CFrame.Position
	air.Position = pos + Vector3.new(0, 6, 0)
	if clock >= nextZone then
		nextZone = clock + 0.5
		local hit = workspace:Raycast(pos + Vector3.new(0, 2, 0), Vector3.new(0, -160, 0), ray)
		local mat = hit and hit.Material
		local near = hit ~= nil and pos.Y - hit.Position.Y < 60
		petals.Rate, dust.Rate = 14 * mult, 7 * mult
		petals.Enabled = near and GRASS[mat] == true and (pos.X - 1140) ^ 2 + (pos.Z + 725) ^ 2 < 260 ^ 2 -- solo entre los cerezos del dojo
		dust.Enabled = near and not petals.Enabled and not GRASS[mat] and mat ~= Enum.Material.Water
	end
	if clock >= nextFlock then
		nextFlock = clock + 16 + math.random() * 14
		local a = math.random() * math.pi * 2
		local start = Vector3.new(pos.X, 0, pos.Z) + Vector3.new(math.cos(a) * 190, 85 + math.random() * 30, math.sin(a) * 190)
		sky.CFrame = CFrame.lookAt(start, Vector3.new(pos.X + math.random(-60, 60), start.Y, pos.Z + math.random(-60, 60)))
		if not workspace:FindFirstChild("DragonDeLosDeseos") then birds:Emit(math.random(4, 7)) end -- con el dragón en el cielo no se cruzan
	end
end)


-- ═════ Público de la arena: salta y anima cuando estás cerca (solo se ve, no choca) ═════
task.spawn(function()
	local mapa = workspace:WaitForChild("Mapa", 60)
	local crowd = mapa and mapa:WaitForChild("Publico", 60)
	if not crowd then return end
	local base = {} -- [modelo] = {pivote de reposo, fase, ritmo}
	local player = game:GetService("Players").LocalPlayer
	local function add(m)
		if m:IsA("Model") and not base[m] then base[m] = {m:GetPivot(), math.random() * 6.28, 5 + math.random() * 3} end
	end
	for _, m in ipairs(crowd:GetChildren()) do add(m) end
	crowd.ChildAdded:Connect(function(m) task.defer(add, m) end) -- el mapa puede llegar a trozos
	crowd.ChildRemoved:Connect(function(m) base[m] = nil end)
	while true do
		local cam = workspace.CurrentCamera
		local char = player.Character
		local near = false
		if cam and char then
			for m, b in pairs(base) do
				local d = (b[1].Position - cam.CFrame.Position).Magnitude
				if d < 170 then
					near = true
					if m.PrimaryPart or m:FindFirstChildWhichIsA("BasePart", true) then
						local party = workspace:FindFirstChild("ArenaFiesta") ~= nil -- alguien acaba de ganar
						local t = os.clock() * (party and b[3] * 1.5 or b[3]) + b[2]
						m:PivotTo(b[1] * CFrame.new(0, math.abs(math.sin(t)) * (party and 1.1 or 0.35), 0) * CFrame.Angles(0, 0, math.sin(t * 0.5) * 0.03))
					end
				end
			end
		end
		task.wait(near and 1 / 30 or 1)
	end
end)
