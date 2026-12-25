--[[
EsferasRadar (LocalScript)
Dibuja TUS esferas del dragón en el mapa (cada jugador ve las suyas) y el radar que las señala.
El servidor (EsferasDragon) decide los sitios y si de verdad las has cogido.
Tocar el radar lo pliega o lo abre.
]]
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TS = game:GetService("TweenService")
local player = Players.LocalPlayer
local altar = workspace:WaitForChild("Mapa"):WaitForChild("AltarEsferas", 1e6)
local take = RS:WaitForChild("KamehamehaRemotes"):WaitForChild("EsferaCoger")

local RANGE = 260 -- studs que abarca el radar; lo que esté más lejos se queda en el borde
local INK, CREAM = Color3.fromRGB(8, 9, 12), Color3.fromRGB(240, 238, 230)
local TITLE = Font.new("rbxasset://fonts/families/Oswald.json", Enum.FontWeight.Bold)
local BODY  = Font.new("rbxasset://fonts/families/TitilliumWeb.json", Enum.FontWeight.Bold)
local C = Vector2.new(0.5, 0.5)

local function make(class, props, parent)
	local o = Instance.new(class)
	for k, v in pairs(props) do o[k] = v end
	o.Parent = parent
	return o
end
local function circle(o) make("UICorner", {CornerRadius = UDim.new(0.5, 0)}, o) return o end

-- ═════ Esferas ═════
local folder = make("Folder", {Name = "MisEsferas"}, workspace)
local balls = {}

local function stars(gui, n)
	local ring = n >= 6 and n - 1 or n
	local s = n == 1 and 0.46 or (n <= 3 and 0.34 or 0.27)
	local r = n == 1 and 0 or (n <= 3 and 0.19 or 0.25)
	local function star(x, y)
		make("TextLabel", {AnchorPoint = C, Position = UDim2.fromScale(x, y), Size = UDim2.fromScale(s, s), BackgroundTransparency = 1, Text = "★", TextScaled = true,
			Font = Enum.Font.GothamBold, TextColor3 = Color3.fromRGB(150, 14, 10)}, gui)
	end
	for i = 0, ring - 1 do
		local a = -math.pi / 2 + i / ring * math.pi * 2 + ((n == 2 and math.pi / 2) or (n == 4 and math.pi / 4) or 0)
		star(0.5 + math.cos(a) * r, 0.5 + math.sin(a) * r)
	end
	if n >= 6 then star(0.5, 0.5) end
end

local function newBall(n, pos)
	local core = make("Part", {Name = "Esfera" .. n, Shape = Enum.PartType.Ball, Size = Vector3.one * 2.8, Color = Color3.fromRGB(236, 118, 14), Material = Enum.Material.Glass, Transparency = 0.12,
		Reflectance = 0.22, Anchored = true, CanCollide = false, CanQuery = false, CanTouch = false, CastShadow = false, Position = pos}, folder)
	make("PointLight", {Color = Color3.fromRGB(255, 180, 60), Range = 16, Brightness = 2.2}, core)
	local bb = make("BillboardGui", {Size = UDim2.fromScale(2.8, 2.8), StudsOffset = Vector3.new(0, 0, 1.5), LightInfluence = 0, MaxDistance = 260}, core)
	stars(bb, n)
	circle(make("Frame", {AnchorPoint = C, Position = UDim2.fromScale(0.33, 0.24), Size = UDim2.fromScale(0.16, 0.07), Rotation = -32, BackgroundColor3 = Color3.new(1, 1, 1), BackgroundTransparency = 0.45, BorderSizePixel = 0}, bb))
	make("ParticleEmitter", {Texture = "rbxasset://textures/particles/sparkles_main.dds", Color = ColorSequence.new(Color3.fromRGB(255, 240, 190), Color3.fromRGB(255, 170, 40)),
		Size = NumberSequence.new({NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(0.3, 0.7), NumberSequenceKeypoint.new(1, 0)}), Lifetime = NumberRange.new(0.8, 1.5), Speed = NumberRange.new(1, 3),
		SpreadAngle = Vector2.new(180, 180), Rate = 9, LightEmission = 1}, core)
	make("ParticleEmitter", {Name = "Halo", Texture = "rbxasset://textures/particles/sparkles_main.dds", Color = ColorSequence.new(Color3.fromRGB(255, 150, 40)), Size = NumberSequence.new(6.5), Transparency = NumberSequence.new({NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.5, 0.6), NumberSequenceKeypoint.new(1, 1)}),
		Lifetime = NumberRange.new(1.6), Speed = NumberRange.new(0), Rate = 2, LockedToPart = true, LightEmission = 1, LightInfluence = 0, ZOffset = -1.5, RotSpeed = NumberRange.new(-20, 20)}, core) -- resplandor interior
	-- columna de luz tenue: se ve desde lejos por encima de la hierba
	local a0, a1 = make("Attachment", {}, core), make("Attachment", {Position = Vector3.new(0, 34, 0)}, core)
	make("Beam", {Attachment0 = a0, Attachment1 = a1, FaceCamera = true, Texture = "rbxassetid://119010986410281", TextureMode = Enum.TextureMode.Stretch, Width0 = 1.8, Width1 = 0.9, LightEmission = 1, LightInfluence = 0, Segments = 1, Color = ColorSequence.new(Color3.fromRGB(255, 196, 80)),
		Transparency = NumberSequence.new({NumberSequenceKeypoint.new(0, 0.6), NumberSequenceKeypoint.new(1, 1)})}, core)
	-- late: se oye al acercarse, cada una en su tono
	make("Sound", {Name = "Latido", SoundId = "rbxassetid://9117957020", Looped = true, Volume = 0.9, PlaybackSpeed = 1.7 + n * 0.06, RollOffMode = Enum.RollOffMode.InverseTapered, RollOffMinDistance = 8, RollOffMaxDistance = 110}, core):Play()
	local prompt = make("ProximityPrompt", {Name = "Esfera", ActionText = "Recoger", ObjectText = "Esfera de " .. n .. (n == 1 and " estrella" or " estrellas"), KeyboardKeyCode = Enum.KeyCode.H,
		HoldDuration = 0.2, MaxActivationDistance = 13, RequiresLineOfSight = false, Style = Enum.ProximityPromptStyle.Custom}, core)
	prompt.Triggered:Connect(function() take:FireServer(n) end)
	balls[n] = {core = core, pos = pos}
end

local shout -- aviso grande del radar
local function collected(n, b)
	balls[n] = nil
	b.core:FindFirstChildOfClass("ProximityPrompt"):Destroy()
	b.core:FindFirstChildOfClass("Beam"):Destroy()
	make("Sound", {SoundId = "rbxasset://sounds/electronicpingshort.wav", Volume = 0.45, PlaybackSpeed = 1.1 + n * 0.06, PlayOnRemove = true}, b.core)
	b.core:FindFirstChildOfClass("ParticleEmitter"):Emit(26)
	local char = player.Character
	local root = char and char:FindFirstChild("HumanoidRootPart")
	local t0, from = os.clock(), b.core.Position
	while os.clock() - t0 < 0.55 do
		local k = (os.clock() - t0) / 0.55
		local to = root and root.Parent and root.Position + Vector3.new(0, 1, 0) or from
		b.core.Position = from:Lerp(to, k ^ 3) + Vector3.new(0, math.sin(k * math.pi) * 5, 0)
		b.core.Size = Vector3.one * 2.8 * (1 - k * 0.75)
		RunService.Heartbeat:Wait()
	end
	b.core:Destroy()
end

-- ═════ Radar ═════
local gui = make("ScreenGui", {Name = "RadarEsferas", ResetOnSpawn = false, ZIndexBehavior = Enum.ZIndexBehavior.Sibling, DisplayOrder = 3}, player:WaitForChild("PlayerGui"))
local box = make("TextButton", {Name = "Radar", Position = UDim2.fromOffset(14, 128), Size = UDim2.fromOffset(112, 112), BackgroundColor3 = Color3.fromRGB(52, 56, 64), AutoButtonColor = false, Text = "", BorderSizePixel = 0}, gui)
local boxScale = make("UIScale", {Scale = 1}, box)
box.BackgroundTransparency = 1
local Tinta = require(script.Parent:WaitForChild("Kamehameha"):WaitForChild("Tinta"))

local screen = circle(make("Frame", {AnchorPoint = C, Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(0.84, 0.84), BackgroundColor3 = Tinta.INK, BackgroundTransparency = 0.4, BorderSizePixel = 0}, box))
make("UIStroke", {Color = CREAM, Thickness = 1, Transparency = 0.5}, screen)
for i = 1, 3 do
	for _, v in ipairs({true, false}) do
		-- la cuerda del círculo a esa altura, para que la rejilla no se salga
		local d = i / 4
		local len = 2 * math.sqrt(0.25 - (d - 0.5) ^ 2) * 0.98
		make("Frame", {AnchorPoint = C, Position = v and UDim2.fromScale(d, 0.5) or UDim2.fromScale(0.5, d), Size = v and UDim2.new(0, 1, len, 0) or UDim2.new(len, 0, 0, 1),
			BackgroundColor3 = CREAM, BackgroundTransparency = 0.88, BorderSizePixel = 0}, screen)
	end
end
make("TextLabel", {AnchorPoint = C, Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(16, 16), BackgroundTransparency = 1, Text = "▲", TextColor3 = Color3.fromRGB(230, 40, 30), TextSize = 14, Font = Enum.Font.GothamBold, ZIndex = 4}, screen)
local dots = {}
for n = 1, 7 do
	local d = circle(make("Frame", {AnchorPoint = C, Size = UDim2.fromOffset(8, 8), BackgroundColor3 = Color3.fromRGB(240, 132, 36), BorderSizePixel = 0, Visible = false, ZIndex = 3}, screen))
	make("UIStroke", {Color = INK, Thickness = 1}, d)
	dots[n] = d
end
local home = make("TextLabel", {AnchorPoint = C, Size = UDim2.fromOffset(18, 18), BackgroundTransparency = 1, Text = "★", TextColor3 = Color3.fromRGB(255, 226, 90), TextSize = 20, Font = Enum.Font.GothamBold, Visible = false, ZIndex = 3}, screen)
make("UIStroke", {Color = INK, Thickness = 1}, home)
local boss = make("TextLabel", {Name = "Jefe", AnchorPoint = C, Size = UDim2.fromOffset(20, 20), BackgroundTransparency = 1, Text = "◆", TextColor3 = Color3.fromRGB(255, 58, 44), TextSize = 22, Font = Enum.Font.GothamBold, Visible = false, ZIndex = 5}, screen)
make("UIStroke", {Color = INK, Thickness = 1}, boss)
local label = make("TextLabel", {Name = "Cuenta", AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(1, 9, 0.5, -11), Size = UDim2.fromOffset(150, 28), BackgroundTransparency = 1, FontFace = Font.new("rbxasset://fonts/families/TitilliumWeb.json", Enum.FontWeight.Bold), TextSize = 22, TextColor3 = CREAM,
	TextXAlignment = Enum.TextXAlignment.Left, Text = "0 / 7"}, box)
make("UIStroke", {Color = INK, Thickness = 1.35}, label)
local sub = make("TextLabel", {Name = "Pista", AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(1, 9, 0.5, 13), Size = UDim2.fromOffset(190, 20), BackgroundTransparency = 1, FontFace = BODY, TextSize = 15, TextColor3 = CREAM,
	TextXAlignment = Enum.TextXAlignment.Left, Text = ""}, box)
make("UIStroke", {Color = INK, Thickness = 1}, sub)

local open = true
local base = 1 -- más pequeño en pantallas bajas (móvil)
local function refit()
	base = math.clamp(Tinta.escala(), 0.6, 1)
	-- en táctil va debajo de tu panel; con teclado o mando el panel está abajo y el radar sube
	local tactil = game:GetService("UserInputService").PreferredInput == Enum.PreferredInput.Touch
	box.Position = UDim2.fromOffset(14, not tactil and 8 or 134 * Tinta.escalaPanel() + 12)
	boxScale.Scale = base * (open and 1 or 0.55)
end
refit()
workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(refit)
game:GetService("UserInputService"):GetPropertyChangedSignal("PreferredInput"):Connect(refit)
box.Activated:Connect(function()
	open = not open
	label.Visible, sub.Visible = open, open
	TS:Create(boxScale, TweenInfo.new(0.2, Enum.EasingStyle.Back), {Scale = base * (open and 1 or 0.55)}):Play()
end)

-- ═════ Estado ═════
local mask, round = nil, nil
local function count(m) local c = 0 for i = 0, 6 do if bit32.btest(m, 2 ^ i) then c += 1 end end return c end
local function resting() return (player:GetAttribute("EsferasVuelven") or 0) - workspace:GetServerTimeNow() end

local function sync()
	local m, r = player:GetAttribute("Esferas"), player:GetAttribute("EsferasRonda")
	if not m or not r then return end
	if r ~= round or resting() > 0 then
		for n, b in pairs(balls) do b.core:Destroy() balls[n] = nil end
		round = r
	end
	if resting() <= 0 then
		for n = 1, 7 do
			local have = bit32.btest(m, 2 ^ (n - 1))
			if have and balls[n] then
				task.spawn(collected, n, balls[n])
				boxScale.Scale = base * (open and 1.2 or 0.7)
				TS:Create(boxScale, TweenInfo.new(0.4, Enum.EasingStyle.Back), {Scale = base * (open and 1 or 0.55)}):Play()
			elseif not have and not balls[n] then
				local p = altar:GetAttribute(string.format("P%d_%d", r, n))
				if p then newBall(n, p) end
			end
		end
	end
	mask = m
	label.Text = count(m) .. " / 7"
end
for _, a in ipairs({"Esferas", "EsferasRonda", "EsferasVuelven"}) do player:GetAttributeChangedSignal(a):Connect(sync) end
sync()

local function place(dot, pos, cf, root)
	local d = cf:VectorToObjectSpace(pos - root)
	local v = Vector2.new(d.X, d.Z) / RANGE
	if v.Magnitude > 0.88 then v = v.Unit * 0.88 end
	dot.Position = UDim2.fromScale(0.5 + v.X * 0.5, 0.5 + v.Y * 0.5)
end

local acc, wasResting = 0, false
RunService.RenderStepped:Connect(function(dt)
	local t = os.clock()
	for n, b in pairs(balls) do
		b.core.Position = b.pos + Vector3.new(0, math.sin(t * 1.8 + n) * 0.35, 0)
		local l = b.core.Latido -- la luz sube y baja con el latido que se oye
		b.core.PointLight.Brightness = 2.4 + 1.4 * math.cos((l.TimePosition / math.max(l.TimeLength, 0.1) - 0.4) * math.pi * 2)
	end
	acc += dt
	if acc < 0.05 then return end
	acc = 0
	local rest = resting()
	if wasResting and rest <= 0 then sync() end -- vuelven a aparecer
	wasResting = rest > 0
	local char = player.Character
	local root = char and char:FindFirstChild("HumanoidRootPart")
	local cam = workspace.CurrentCamera
	if not root or not cam then return end
	local look = cam.CFrame.LookVector
	local cf = CFrame.lookAt(Vector3.zero, Vector3.new(look.X, 0, look.Z) + Vector3.new(0, 0, -1e-3))
	local best, bestPos = math.huge, nil
	local npcs = workspace:FindFirstChild("NPCs")
	local mono = npcs and npcs:FindFirstChild("GranMono") -- el jefe nocturno: rombo rojo
	boss.Visible = mono ~= nil and mono.PrimaryPart ~= nil
	if boss.Visible then
		place(boss, mono.PrimaryPart.Position, cf, root.Position)
		boss.TextSize = 20 + 5 * math.abs(math.sin(t * 4))
	end
	for n = 1, 7 do
		local b = balls[n]
		dots[n].Visible = b ~= nil
		if b then
			place(dots[n], b.pos, cf, root.Position)
			local d = (b.pos - root.Position).Magnitude
			if d < best then best, bestPos = d, b.pos end
		end
	end
	local all = mask == 127
	home.Visible = all
	if all then
		place(home, altar:GetPivot().Position, cf, root.Position)
		sub.Text = "¡Llévalas al altar!"
	elseif rest > 0 then
		sub.Text = string.format("Vuelven en %d:%02d", rest // 60, math.floor(rest % 60))
	elseif bestPos then
		local dy = bestPos.Y - root.Position.Y
		sub.Text = string.format("A %d m%s", math.floor(best / 3 + 0.5), dy > 40 and ", muy arriba" or (dy < -40 and ", más abajo" or ""))
	end
	-- la más cercana late más deprisa cuanto menos falta
	for n = 1, 7 do
		local near = balls[n] and balls[n].pos == bestPos
		local s = near and 12 + 4 * math.abs(math.sin(t * math.clamp(700 / best, 2, 14))) or 10
		dots[n].Size = UDim2.fromOffset(s, s)
	end
end)
