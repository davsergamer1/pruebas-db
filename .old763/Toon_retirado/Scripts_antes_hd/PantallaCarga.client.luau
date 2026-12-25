--[[
PantallaCarga (LocalScript en ReplicatedFirst)
Lo primero que se ve al entrar: una foto del propio juego al atardecer y la barra avanza con la carga REAL
(mapa, personaje, interfaz, texturas) y, al llenarse, un destello da paso al juego.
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
local RITMO  = 0.2 -- tiempo mínimo entre paso y paso de la barra
local CONSEJOS = {
	"Carga ki antes de pelear: sin ki no hay técnicas.",
	"Fija a tu rival y no lo perderás de vista.",
	"Cubrirse justo a tiempo es un bloqueo perfecto.",
	"Hay una torre en su propia isla. Sube: arriba te esperan.",
	"Las semillas del ermitaño lo curan todo.",
	"Si dos rayos chocan de frente, gana el que más insiste.",
	"Doble salto para volar. El templo del cielo te espera.",
	"Gana experiencia derrotando enemigos y reparte tus puntos.",
}
local WHITE, INK, CREAM = Color3.new(1, 1, 1), Color3.fromRGB(35, 16, 20), Color3.fromRGB(255, 243, 214)
local TITLE = Font.new("rbxasset://fonts/families/Oswald.json", Enum.FontWeight.Bold)
local BODY  = Font.new("rbxasset://fonts/families/TitilliumWeb.json", Enum.FontWeight.Bold)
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

-- ═════ Imagen: foto del propio juego al atardecer ═════
local FOTO, FONDO_MENU = "rbxassetid://136070069513450", "rbxassetid://74259913304133"
local ASPECTO, FOCO = 1920 / 845, 0.6 -- FOCO: qué parte de la foto (a lo ancho) no se puede cortar: el guerrero
local GOLD = Color3.fromRGB(255, 200, 96)
local gui = new("ScreenGui", {Name = "PantallaCarga", ScreenInsets = Enum.ScreenInsets.None, DisplayOrder = 10000, ResetOnSpawn = false,
	ZIndexBehavior = Enum.ZIndexBehavior.Sibling}, player:WaitForChild("PlayerGui"))
local bg = new("Frame", {Size = UDim2.fromScale(1, 1), BackgroundColor3 = WHITE, BorderSizePixel = 0, Active = true, ClipsDescendants = true}, gui)
new("UIGradient", {Rotation = 90, Color = ColorSequence.new({ColorSequenceKeypoint.new(0, Color3.fromRGB(46, 32, 58)), ColorSequenceKeypoint.new(0.6, Color3.fromRGB(128, 62, 46)), ColorSequenceKeypoint.new(1, Color3.fromRGB(16, 10, 14))})}, bg)
local photoAt -- cuándo se vio la foto
local photo = new("ImageLabel", {AnchorPoint = CENTER, BackgroundTransparency = 1, Image = FOTO, ImageTransparency = 1}, bg)
task.spawn(function()
	pcall(function() ContentProvider:PreloadAsync({photo}) end)
	photoAt = os.clock()
	tween(photo, 0.5, {ImageTransparency = 0})
	pcall(function() ContentProvider:PreloadAsync({FONDO_MENU}) end)
end)
local function shade(size, pos, rot, t0) -- sombra que se apaga: el texto siempre se lee
	local f = new("Frame", {Size = size, Position = pos, BackgroundColor3 = Color3.fromRGB(10, 6, 10), BorderSizePixel = 0, ZIndex = 2}, bg)
	new("UIGradient", {Rotation = rot, Transparency = NumberSequence.new({NumberSequenceKeypoint.new(0, t0), NumberSequenceKeypoint.new(0.45, t0 + (1 - t0) * 0.55), NumberSequenceKeypoint.new(1, 1)})}, f)
end
shade(UDim2.fromScale(1, 0.62), UDim2.fromScale(0, 0.38), 270, 0.02)
shade(UDim2.fromScale(0.6, 1), UDim2.new(), 0, 0.35)
shade(UDim2.fromScale(1, 0.25), UDim2.new(), 90, 0.5)
-- brasas de ki que suben
local motes = {}
for i = 1, 34 do
	local m = new("Frame", {AnchorPoint = CENTER, Size = UDim2.fromOffset(2 + i % 3, 2 + i % 3), BackgroundColor3 = Color3.fromRGB(255, 214, 130), BorderSizePixel = 0, ZIndex = 3}, bg)
	new("UICorner", {CornerRadius = UDim.new(0.5, 0)}, m)
	motes[i] = {f = m, x = math.random(), sp = 0.03 + math.random() * 0.07, ph = math.random() * 9}
end
-- texto abajo a la izquierda y la barra de lado a lado
local box = new("Frame", {AnchorPoint = Vector2.new(0, 1), Position = UDim2.fromScale(0.05, 0.93), Size = UDim2.fromScale(0.9, 0.22), BackgroundTransparency = 1, ZIndex = 5}, bg)
local text = new("TextLabel", {Size = UDim2.fromScale(0.8, 0.42), BackgroundTransparency = 1, FontFace = TITLE, TextScaled = true, TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Bottom,
	Text = "PREPARANDO EL MUNDO", TextColor3 = CREAM}, box)
new("UITextSizeConstraint", {MaxTextSize = 64}, text)
local pct = new("TextLabel", {AnchorPoint = Vector2.new(1, 0), Position = UDim2.fromScale(1, 0.12), Size = UDim2.fromScale(0.2, 0.3), BackgroundTransparency = 1, FontFace = TITLE, TextScaled = true, TextXAlignment = Enum.TextXAlignment.Right,
	TextYAlignment = Enum.TextYAlignment.Bottom, Text = "0 %", TextColor3 = GOLD}, box)
new("UITextSizeConstraint", {MaxTextSize = 40}, pct)
local track = new("Frame", {AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.fromScale(0, 0.54), Size = UDim2.new(1, 0, 0, 4), BackgroundColor3 = WHITE, BackgroundTransparency = 0.8, BorderSizePixel = 0}, box)
local fill = new("Frame", {Size = UDim2.fromScale(0, 1), BackgroundColor3 = WHITE, BorderSizePixel = 0, ZIndex = 2}, track)
new("UIGradient", {Color = ColorSequence.new(Color3.fromRGB(214, 96, 34), Color3.fromRGB(255, 226, 140))}, fill)
local tipGlow = {}
for i = 1, 6 do -- chispa de ki en la punta de la barra
	tipGlow[i] = new("Frame", {AnchorPoint = CENTER, Position = UDim2.fromScale(1, 0.5), Size = UDim2.fromOffset(5 + i * 5, 5 + i * 5), BackgroundColor3 = Color3.fromRGB(255, 226, 150), BackgroundTransparency = i == 1 and 0 or 0.72 + i * 0.035, BorderSizePixel = 0, ZIndex = 3}, fill)
	new("UICorner", {CornerRadius = UDim.new(0.5, 0)}, tipGlow[i])
end
local tip = new("TextLabel", {Position = UDim2.fromScale(0, 0.66), Size = UDim2.fromScale(1, 0.24), BackgroundTransparency = 1, FontFace = BODY, TextScaled = true, TextXAlignment = Enum.TextXAlignment.Left,
	Text = CONSEJOS[math.random(#CONSEJOS)], TextColor3 = Color3.fromRGB(226, 214, 204)}, box)
new("UITextSizeConstraint", {MaxTextSize = 24}, tip)
ReplicatedFirst:RemoveDefaultLoadingScreen()

local born = os.clock()
local spin = RunService.RenderStepped:Connect(function()
	local t = os.clock()
	-- la foto cubre siempre toda la pantalla, sin cortar al guerrero, y se acerca muy despacio
	local vp = bg.AbsoluteSize
	local h = math.max(vp.Y, vp.X / ASPECTO) * (calm and 1 or 1.02 + math.min((t - born) * 0.006, 0.12))
	local w = h * ASPECTO
	local x = math.clamp(vp.X * 0.6 - (FOCO - 0.5) * w, vp.X - w / 2, w / 2)
	photo.Size, photo.Position = UDim2.fromOffset(w, h), UDim2.fromOffset(x, vp.Y / 2)
	pct.Text = math.floor(fill.Size.X.Scale * 100 + 0.5) .. " %"
	if calm then return end
	for i, g in ipairs(tipGlow) do g.Size = UDim2.fromOffset(5 + i * (5 + math.sin(t * 9) * 1.2), 5 + i * (5 + math.sin(t * 9) * 1.2)) end
	for _, m in ipairs(motes) do
		local k = (t * m.sp + m.ph) % 1
		m.f.Position = UDim2.fromScale(m.x + math.sin(t * 0.6 + m.ph) * 0.02, 1 - k)
		m.f.BackgroundTransparency = 1 - math.sin(k * math.pi) * 0.8
	end
end)
local PASOS = 7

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
	for _, p in ipairs({Vector3.new(0, 500, -380), Vector3.new(380, 500, 0), Vector3.new(-380, 500, 0), Vector3.new(0, 500, 380), Vector3.new(-300, 500, -300), Vector3.new(300, 500, -300), Vector3.new(-420, 500, -420)}) do
		while os.clock() - t0 < 6 and not workspace:Raycast(p, Vector3.new(0, -700, 0), rp) do task.wait(0.1) end
	end
	task.wait(1.6)
	while os.clock() - start < 9 and not (photoAt and os.clock() - photoAt > 2.5) do task.wait(0.1) end -- que dé tiempo a verla
	ready = 7
end)

for i = 1, PASOS do
	while ready < i and os.clock() - start < MAXIMO do task.wait() end
	tween(fill, 0.35, {Size = UDim2.fromScale(i / PASOS, 1)})
	task.wait(RITMO)
end

-- ═════ Salida: destello y al juego ═════
text.Text = "¡A PELEAR!"
task.wait(0.4)
local flash = new("Frame", {Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.fromRGB(255, 246, 222), BackgroundTransparency = 1, BorderSizePixel = 0, ZIndex = 9}, gui)
tween(flash, 0.25, {BackgroundTransparency = 0}, Enum.EasingStyle.Quad, Enum.EasingDirection.In).Completed:Wait()
spin:Disconnect()
bg:Destroy()
tween(flash, 0.55, {BackgroundTransparency = 1}).Completed:Wait()
gui:Destroy()
