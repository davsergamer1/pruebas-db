--[[
PantallaCarga (LocalScript en ReplicatedFirst)
Lo primero que se ve al entrar: las siete esferas se encienden según avanza la carga REAL
(mapa, personaje, interfaz, texturas) y, al reunirlas, un destello da paso al juego.
Nunca retiene más de MAXIMO segundos aunque algo tarde.
]]
local ReplicatedFirst   = game:GetService("ReplicatedFirst")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ContentProvider   = game:GetService("ContentProvider")
local GuiService        = game:GetService("GuiService")
local RunService        = game:GetService("RunService")
local TweenService      = game:GetService("TweenService")
local player = game:GetService("Players").LocalPlayer

local MAXIMO = 20
local RITMO  = 0.2 -- tiempo mínimo entre esfera y esfera, para que se vean encenderse
local CONSEJOS = {
	"Carga ki antes de pelear: sin ki no hay técnicas.",
	"Fija a tu rival y no lo perderás de vista.",
	"Cubrirse justo a tiempo es un bloqueo perfecto.",
	"En el desierto hay una torre. Arriba vive Karin.",
	"Las semillas del ermitaño lo curan todo.",
	"Si dos rayos chocan de frente, gana el que más insiste.",
	"Doble salto para volar. El templo del cielo te espera.",
	"Gana experiencia derrotando enemigos y reparte tus puntos.",
}
local WHITE, INK, CREAM = Color3.new(1, 1, 1), Color3.fromRGB(35, 16, 20), Color3.fromRGB(255, 243, 214)
local TITLE = Font.new("rbxasset://fonts/families/Bangers.json")
local BODY  = Font.new("rbxasset://fonts/families/Nunito.json", Enum.FontWeight.Bold)
local CENTER = Vector2.new(0.5, 0.5)
local calm = GuiService.ReducedMotionEnabled

local function new(class, props, parent)
	local o = Instance.new(class)
	for k, v in pairs(props) do o[k] = v end
	o.Parent = parent
	return o
end
local function tween(o, t, goal, style, dir)
	local tw = TweenService:Create(o, TweenInfo.new(t, style or Enum.EasingStyle.Quad, dir or Enum.EasingDirection.Out), goal)
	tw:Play()
	return tw
end

-- ═════ Dibujo ═════
local gui = new("ScreenGui", {Name = "PantallaCarga", ScreenInsets = Enum.ScreenInsets.None, DisplayOrder = 10000, ResetOnSpawn = false,
	ZIndexBehavior = Enum.ZIndexBehavior.Sibling}, player:WaitForChild("PlayerGui"))
local bg = new("CanvasGroup", {Size = UDim2.fromScale(1, 1), BackgroundColor3 = WHITE, BorderSizePixel = 0, Active = true}, gui)
local sky = new("Frame", {Size = UDim2.fromScale(1, 1), BackgroundColor3 = WHITE, BorderSizePixel = 0}, bg) -- el degradado va aparte: en el grupo teñiría todo
new("UIGradient", {Rotation = 90, Color = ColorSequence.new({ColorSequenceKeypoint.new(0, Color3.fromRGB(44, 12, 40)), ColorSequenceKeypoint.new(0.5, Color3.fromRGB(168, 38, 34)),
	ColorSequenceKeypoint.new(1, Color3.fromRGB(246, 128, 40))})}, sky)
-- rayos que giran detrás
local rays = new("Frame", {AnchorPoint = CENTER, Position = UDim2.fromScale(0.5, 0.46), Size = UDim2.fromOffset(10, 10), BackgroundTransparency = 1}, bg)
for i = 1, 9 do
	local r = new("Frame", {AnchorPoint = CENTER, Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(i % 3 == 0 and 170 or 90, 3200), Rotation = i * 20,
		BackgroundColor3 = i % 2 == 0 and Color3.fromRGB(255, 190, 70) or Color3.fromRGB(255, 120, 50), BorderSizePixel = 0}, rays)
	new("UIGradient", {Rotation = 90, Transparency = NumberSequence.new({NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.5, 0.66), NumberSequenceKeypoint.new(1, 1)})}, r)
end

local stage = new("Frame", {AnchorPoint = CENTER, Position = UDim2.fromScale(0.5, 0.46), Size = UDim2.fromScale(0.92, 0.6), BackgroundTransparency = 1, ZIndex = 2}, bg)
new("UIAspectRatioConstraint", {AspectRatio = 1.9}, stage)

local function ball(n, x, y, size)
	local holder = new("Frame", {AnchorPoint = CENTER, Position = UDim2.fromScale(x, y), Size = UDim2.fromScale(size, size), SizeConstraint = Enum.SizeConstraint.RelativeYY, BackgroundTransparency = 1}, stage)
	local scale = new("UIScale", {Scale = 0.82}, holder)
	local halo = new("Frame", {AnchorPoint = CENTER, Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(1.25, 1.25), BackgroundColor3 = Color3.fromRGB(255, 226, 120), BackgroundTransparency = 1,
		BorderSizePixel = 0}, holder)
	new("UICorner", {CornerRadius = UDim.new(0.5, 0)}, halo)
	local b = new("Frame", {Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.fromRGB(74, 44, 48), BorderSizePixel = 0, ZIndex = 2}, holder)
	new("UICorner", {CornerRadius = UDim.new(0.5, 0)}, b)
	new("UIStroke", {Color = INK, Thickness = 3}, b)
	local grad = new("UIGradient", {Rotation = 65, Enabled = false, Color = ColorSequence.new({ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 226, 120)),
		ColorSequenceKeypoint.new(0.45, Color3.fromRGB(255, 160, 32)), ColorSequenceKeypoint.new(1, Color3.fromRGB(196, 72, 8))})}, b)
	local stars = {}
	local ring = n >= 6 and n - 1 or n
	local s = n == 1 and 0.46 or (n <= 3 and 0.34 or 0.27)
	local r = n == 1 and 0 or (n <= 3 and 0.19 or 0.25)
	local function star(sx, sy)
		table.insert(stars, new("TextLabel", {AnchorPoint = CENTER, Position = UDim2.fromScale(sx, sy), Size = UDim2.fromScale(s, s), BackgroundTransparency = 1, Text = "★", TextScaled = true,
			Font = Enum.Font.GothamBold, TextColor3 = Color3.fromRGB(48, 26, 32), ZIndex = 3}, b))
	end
	for i = 0, ring - 1 do
		local a = -math.pi / 2 + i / ring * math.pi * 2 + ((n == 2 and math.pi / 2) or (n == 4 and math.pi / 4) or 0)
		star(0.5 + math.cos(a) * r, 0.5 + math.sin(a) * r)
	end
	if n >= 6 then star(0.5, 0.5) end
	local shine = new("Frame", {AnchorPoint = CENTER, Position = UDim2.fromScale(0.32, 0.22), Size = UDim2.fromScale(0.34, 0.18), Rotation = -32, BackgroundColor3 = WHITE,
		BackgroundTransparency = 0.8, BorderSizePixel = 0, ZIndex = 4}, b)
	new("UICorner", {CornerRadius = UDim.new(0.5, 0)}, shine)
	return {holder = holder, x = x, y = y, ph = n * 0.9, light = function()
		b.BackgroundColor3, grad.Enabled, shine.BackgroundTransparency = WHITE, true, 0.3
		for _, st in ipairs(stars) do st.TextColor3 = Color3.fromRGB(190, 28, 20) end
		scale.Scale = 1.3
		tween(scale, 0.35, {Scale = 1}, Enum.EasingStyle.Back)
		halo.BackgroundTransparency = 0.1
		tween(halo, 0.6, {BackgroundTransparency = 0.72})
	end}
end
-- la de cuatro estrellas en el centro, más grande; las demás alrededor, en arco
local balls = {}
for i, n in ipairs({1, 2, 3, 5, 6, 7}) do
	local a = math.rad(180 + (i - 1) / 5 * 180)
	balls[n] = ball(n, 0.5 + math.cos(a) * 0.4, 0.62 + math.sin(a) * 0.44, 0.23)
end
balls[4] = ball(4, 0.5, 0.62, 0.4)
local ORDER = {1, 2, 3, 5, 6, 7, 4}

local text = new("TextLabel", {AnchorPoint = CENTER, Position = UDim2.fromScale(0.5, 0.8), Size = UDim2.new(0.9, 0, 0.1, 0), BackgroundTransparency = 1, FontFace = TITLE, TextScaled = true,
	Text = "REUNIENDO LAS ESFERAS", TextColor3 = CREAM, ZIndex = 3}, bg)
new("UITextSizeConstraint", {MaxTextSize = 52}, text)
new("UIStroke", {Color = INK, Thickness = 4}, text)
local tip = new("TextLabel", {AnchorPoint = CENTER, Position = UDim2.fromScale(0.5, 0.89), Size = UDim2.new(0.86, 0, 0.055, 0), BackgroundTransparency = 1, FontFace = BODY, TextScaled = true,
	Text = CONSEJOS[math.random(#CONSEJOS)], TextColor3 = CREAM, ZIndex = 3}, bg)
new("UITextSizeConstraint", {MaxTextSize = 22}, tip)
ReplicatedFirst:RemoveDefaultLoadingScreen()

local spin = RunService.RenderStepped:Connect(function()
	if calm then return end
	local t = os.clock()
	rays.Rotation = t * 7 % 360
	for _, b in pairs(balls) do b.holder.Position = UDim2.fromScale(b.x, b.y + math.sin(t * 2 + b.ph) * 0.012) end
end)

-- ═════ Carga real ═════
local start = os.clock()
local ready = 1 -- cuántas esferas se pueden encender ya
task.spawn(function()
	local remotes = ReplicatedStorage:WaitForChild("KamehamehaRemotes", MAXIMO) ready = 2
	if not game:IsLoaded() then game.Loaded:Wait() end ready = 3
	local char = player.Character or player.CharacterAdded:Wait()
	char:WaitForChild("HumanoidRootPart", MAXIMO) ready = 4
	local pg = player:WaitForChild("PlayerGui")
	pg:WaitForChild("KamehamehaHUD", MAXIMO) ready = 5
	pg:WaitForChild("KamehamehaMenu", MAXIMO) ready = 6
	local ok, cfg = pcall(function() return require(ReplicatedStorage:WaitForChild("KamehamehaConfig", 5)) end)
	local list = {}
	if ok and type(cfg) == "table" and type(cfg.TEX) == "table" then
		for _, id in pairs(cfg.TEX) do if type(id) == "string" then table.insert(list, id) end end
	end
	pcall(function() ContentProvider:PreloadAsync(list) end)
	-- montañas del horizonte: que haya llegado su terreno y un margen para que se dibuje
	local rp = RaycastParams.new()
	rp.FilterType = Enum.RaycastFilterType.Include
	rp.FilterDescendantsInstances = {workspace.Terrain}
	local t0 = os.clock()
	for _, p in ipairs({Vector3.new(0, 500, -380), Vector3.new(380, 500, 0), Vector3.new(-380, 500, 0), Vector3.new(0, 500, 380)}) do
		while os.clock() - t0 < 6 and not workspace:Raycast(p, Vector3.new(0, -700, 0), rp) do task.wait(0.1) end
	end
	task.wait(1.6)
	ready = 7
end)

for i, n in ipairs(ORDER) do
	while ready < i and os.clock() - start < MAXIMO do task.wait() end
	balls[n].light()
	task.wait(RITMO)
end

-- ═════ Salida: destello y al juego ═════
text.Text = "¡A PELEAR!"
task.wait(0.35)
local flash = new("Frame", {AnchorPoint = CENTER, Position = UDim2.fromScale(0.5, 0.52), Size = UDim2.fromOffset(0, 0), BackgroundColor3 = Color3.fromRGB(255, 250, 225), BorderSizePixel = 0, ZIndex = 9}, bg)
new("UICorner", {CornerRadius = UDim.new(0.5, 0)}, flash)
local size = math.max(bg.AbsoluteSize.X, bg.AbsoluteSize.Y) * 1.7
tween(flash, 0.28, {Size = UDim2.fromOffset(size, size)}, Enum.EasingStyle.Quad, Enum.EasingDirection.In).Completed:Wait()
spin:Disconnect()
bg.Active = false
tween(bg, 0.45, {GroupTransparency = 1}).Completed:Wait()
gui:Destroy()
