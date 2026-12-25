--[[
PantallaCarga (LocalScript en ReplicatedFirst)
Lo primero que se ve al entrar: el escenario flotante y, en cuanto llegan sus datos, EL GUERRERO QUE CREÓ EL JUGADOR en 3D.
La barra avanza con la carga REAL (mapa, personaje, interfaz, texturas) y, al llenarse, un destello da paso al juego.
El aspecto lo manda PersonajeServer en el atributo "Aspecto" del jugador; quien aún no tiene personaje ve solo el escenario.
Mientras dura, el jugador tiene el atributo local "Cargando": el menú y el creador esperan a que se quite.
Nunca retiene más de MAXIMO segundos aunque algo tarde.
]]
local ReplicatedFirst   = game:GetService("ReplicatedFirst")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ContentProvider   = game:GetService("ContentProvider")
local GuiService        = game:GetService("GuiService")
local RunService        = game:GetService("RunService")
local TweenService      = game:GetService("TweenService")
local Players = game:GetService("Players")
local player = Players.LocalPlayer
local Tinta = require(ReplicatedFirst:WaitForChild("Tinta"))
player:SetAttribute("Cargando", true)

local MAXIMO = 24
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
local WHITE, INK, CREAM = Color3.new(1, 1, 1), Color3.fromRGB(35, 16, 20), Color3.fromRGB(240, 232, 214)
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

-- ═════ Imagen: foto del altar de Shenlong en la tormenta ═════
local FOTO = "rbxassetid://89700384337053"
local ASPECTO, FOCO = 1688 / 743, 0.6 -- FOCO: qué parte de la foto (a lo ancho) no se puede cortar: la plataforma
local GOLD = Color3.fromRGB(240, 232, 214)
local gui = new("ScreenGui", {Name = "PantallaCarga", ScreenInsets = Enum.ScreenInsets.None, DisplayOrder = 10000, ResetOnSpawn = false,
	ZIndexBehavior = Enum.ZIndexBehavior.Sibling}, player:WaitForChild("PlayerGui"))
local bg = new("Frame", {Size = UDim2.fromScale(1, 1), BackgroundColor3 = WHITE, BorderSizePixel = 0, Active = true, ClipsDescendants = true}, gui)
new("UIGradient", {Rotation = 90, Color = ColorSequence.new({ColorSequenceKeypoint.new(0, Color3.fromRGB(10, 20, 22)), ColorSequenceKeypoint.new(0.6, Color3.fromRGB(30, 62, 56)), ColorSequenceKeypoint.new(1, Color3.fromRGB(8, 12, 12))})}, bg)
local photoAt -- cuándo se vio la foto
local photo = new("ImageLabel", {AnchorPoint = CENTER, BackgroundTransparency = 1, Image = FOTO, ImageTransparency = 1}, bg)
task.spawn(function()
	pcall(function() ContentProvider:PreloadAsync({photo}) end)
	photoAt = os.clock()
	tween(photo, 0.5, {ImageTransparency = 0})
	end)
local function shade(size, pos, rot, t0) -- sombra que se apaga: el texto siempre se lee
	local f = new("Frame", {Size = size, Position = pos, BackgroundColor3 = Color3.fromRGB(5, 10, 10), BorderSizePixel = 0, ZIndex = 2}, bg)
	new("UIGradient", {Rotation = rot, Transparency = NumberSequence.new({NumberSequenceKeypoint.new(0, t0), NumberSequenceKeypoint.new(0.45, t0 + (1 - t0) * 0.55), NumberSequenceKeypoint.new(1, 1)})}, f)
end
shade(UDim2.fromScale(1, 0.62), UDim2.fromScale(0, 0.38), 270, 0.36)
shade(UDim2.fromScale(0.6, 1), UDim2.new(), 0, 0.66)
shade(UDim2.fromScale(1, 0.25), UDim2.new(), 90, 0.75)
-- brasas de ki que suben
local motes = {}
for i = 1, 34 do
	local m = new("Frame", {AnchorPoint = CENTER, Size = UDim2.fromOffset(2 + i % 3, 2 + i % 3), BackgroundColor3 = Color3.fromRGB(168, 240, 170), BorderSizePixel = 0, ZIndex = 3}, bg)
	new("UICorner", {CornerRadius = UDim.new(0.5, 0)}, m)
	motes[i] = {f = m, x = math.random(), sp = 0.03 + math.random() * 0.07, ph = math.random() * 9}
end
-- el logo del juego, arriba a la izquierda: el guerrero queda a la derecha
local logo = new("ImageLabel", {Name = "Logo", Position = UDim2.fromScale(0.04, 0.06), Size = UDim2.fromScale(0.36, 0.4), BackgroundTransparency = 1, Image = Tinta.LOGO, ImageTransparency = 1, ScaleType = Enum.ScaleType.Fit, ZIndex = 5}, bg)
new("UIAspectRatioConstraint", {AspectRatio = 2}, logo)
task.spawn(function()
	pcall(function() ContentProvider:PreloadAsync({logo}) end)
	if logo.Parent then tween(logo, 0.5, {ImageTransparency = 0}) end
end)
-- texto abajo a la izquierda y la barra de lado a lado
local box = new("Frame", {AnchorPoint = Vector2.new(0, 1), Position = UDim2.fromScale(0.05, 0.93), Size = UDim2.fromScale(0.9, 0.22), BackgroundTransparency = 1, ZIndex = 5}, bg)
local text = new("TextLabel", {Position = UDim2.fromScale(0, -0.32), Size = UDim2.fromScale(0.8, 0.42), BackgroundTransparency = 1, FontFace = TITLE, TextScaled = true, TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Bottom,
	Text = "CARGANDO", TextColor3 = CREAM}, box)
local quien = new("TextLabel", {AnchorPoint = Vector2.new(0, 1), Position = UDim2.fromScale(0, -0.34), Size = UDim2.fromScale(0.8, 0.2), BackgroundTransparency = 1, FontFace = TITLE, TextScaled = true, TextXAlignment = Enum.TextXAlignment.Left, Text = "", TextColor3 = GOLD}, box)
new("UITextSizeConstraint", {MaxTextSize = 30}, quien)
new("UITextSizeConstraint", {MaxTextSize = 64}, text)
local pct = new("TextLabel", {AnchorPoint = Vector2.new(1, 0), Position = UDim2.fromScale(1, -0.2), Size = UDim2.fromScale(0.2, 0.3), BackgroundTransparency = 1, FontFace = TITLE, TextScaled = true, TextXAlignment = Enum.TextXAlignment.Right,
	TextYAlignment = Enum.TextYAlignment.Bottom, Text = "0 %", TextColor3 = GOLD}, box)
new("UITextSizeConstraint", {MaxTextSize = 40}, pct)
for _, l in ipairs({text, quien, pct}) do Tinta.rotula(l) end
-- la barra es Shenlong: se enciende de la cola a la cabeza y al llegar al 100 % le arden los ojos
local dragon = Tinta.carga({Name = "Shenlong", AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.fromScale(0.5, 0.9), Size = UDim2.fromScale(0.92, 0.3), ZIndex = 4}, nil, bg)
dragon.marco.Visible = false
task.spawn(function()
	local dibujos = {}
	for _, id in ipairs({Tinta.SHENNADA, Tinta.ESCAMA, Tinta.GARRA, Tinta.LOGO}) do dibujos[#dibujos + 1] = new("ImageLabel", {Image = id}) end
	pcall(function() ContentProvider:PreloadAsync(dibujos) end)
	dragon.llega() -- llega volando en cuanto su dibujo está listo
end)
local tip = new("TextLabel", {Position = UDim2.fromScale(0, 1.0), Size = UDim2.fromScale(1, 0.2), BackgroundTransparency = 1, FontFace = BODY, TextScaled = true, TextXAlignment = Enum.TextXAlignment.Left,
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
	pct.Text = math.floor(dragon.progreso * 100 + 0.5) .. " %"
	if calm then return end
	for _, m in ipairs(motes) do
		local k = (t * m.sp + m.ph) % 1
		m.f.Position = UDim2.fromScale(m.x + math.sin(t * 0.6 + m.ph) * 0.02, 1 - k)
		m.f.BackgroundTransparency = 1 - math.sin(k * math.pi) * 0.8
	end
end)
local PASOS = 7

-- ═════ Tu guerrero ═════
local start = os.clock()
local vistoDesde -- cuándo apareció
local quitarGuerrero
local function montarGuerrero()
	while player:GetAttribute("Aspecto") == nil and os.clock() - start < 12 do task.wait() end
	local ok, d = pcall(function() return game:GetService("HttpService"):JSONDecode(player:GetAttribute("Aspecto")) end)
	if not ok or type(d) ~= "table" then return end
	if not game:IsLoaded() then game.Loaded:Wait() end
	local Personaje = require(ReplicatedStorage:WaitForChild("Personaje", 5))
	local Escenario = require(ReplicatedStorage:WaitForChild("EscenarioGuerrero", 5))
	local m = Players:CreateHumanoidModelFromDescriptionAsync(Instance.new("HumanoidDescription"), Enum.HumanoidRigType.R6)
	for _, o in ipairs(m:GetDescendants()) do if o:IsA("LuaSourceContainer") or o:IsA("Sound") then o:Destroy() end end
	if not gui.Parent or os.clock() - start > MAXIMO - 4 then m:Destroy() return end -- ya no da tiempo
	d = Personaje.vestir(m, d)
	local e = Escenario.abrir("EscenarioCarga")
	local hum = m:FindFirstChildOfClass("Humanoid")
	hum.DisplayDistanceType, hum.HealthDisplayType = Enum.HumanoidDisplayDistanceType.None, Enum.HumanoidHealthDisplayType.AlwaysOff
	m.PrimaryPart = m.HumanoidRootPart
	m.HumanoidRootPart.Anchored = true
	local alto = Personaje.alturaRaiz(m)
	local talla = math.clamp((alto + 1.5) / 4.5, 0.85, 1.35)
	m:PivotTo(e.base * CFrame.new(0, 0.1 + alto, 0) * CFrame.Angles(0, 0.3, 0))
	m.Parent = e.carpeta
	pcall(function()
		local a = Instance.new("Animation")
		a.AnimationId = "rbxassetid://180435571"
		local t = (hum:FindFirstChildOfClass("Animator") or new("Animator", {}, hum)):LoadAnimation(a)
		t.Looped = true
		t:Play()
	end)
	-- el resto de la interfaz se esconde: el fondo de esta pantalla pasa a ser el mundo en 3D
	local pg, apagadas, cons, activo = player.PlayerGui, {}, {}, true
	local function apagar(g) if activo and g ~= gui and g.Enabled then g.Enabled = false apagadas[g] = true end end
	local function vigilar(g)
		if not g:IsA("ScreenGui") or g.Name == "TouchGui" then return end
		apagar(g)
		cons[#cons + 1] = g:GetPropertyChangedSignal("Enabled"):Connect(function() task.defer(apagar, g) end)
	end
	for _, g in ipairs(pg:GetChildren()) do vigilar(g) end
	cons[#cons + 1] = pg.ChildAdded:Connect(function(g) task.defer(vigilar, g) end)
	local tactil = GuiService.TouchControlsEnabled
	GuiService.TouchControlsEnabled = false
	local t0
	RunService:BindToRenderStep("CargaGuerrero", Enum.RenderPriority.Last.Value, function()
		local cam = workspace.CurrentCamera
		local t = t0 and not calm and os.clock() - t0 or 0
		-- entra en plano medio y se va abriendo despacio, con el guerrero a la derecha del texto
		local dist = (10.4 + 2.6 * (1 - math.exp(-t * 0.45))) * (0.35 + 0.65 * talla)
		local giro = -0.12 + math.min(t * 0.02, 0.24)
		local lado = -0.17 * dist * math.tan(math.rad(22.5)) * 2 * math.min(cam.ViewportSize.X / cam.ViewportSize.Y / 1.7, 1.25)
		cam.CameraType, cam.FieldOfView = Enum.CameraType.Scriptable, 45
		cam.CFrame = e.base * CFrame.Angles(0, giro, 0) * CFrame.lookAt(Vector3.new(-lado, 2.7 * talla, -dist), Vector3.new(-lado, 2.75 * talla, 0))
		cam.Focus = e.base
		e.mover(dist)
	end)
	local color = Personaje.colorAura(d)
	e.pintar(color, 9)
	quitarGuerrero = function()
		activo = false
		RunService:UnbindFromRenderStep("CargaGuerrero")
		for _, c in ipairs(cons) do c:Disconnect() end
		e.cerrar()
		for g in pairs(apagadas) do if g.Parent then g.Enabled = true end end
		GuiService.TouchControlsEnabled = tactil
		local cam = workspace.CurrentCamera
		cam.CameraType, cam.FieldOfView = Enum.CameraType.Custom, 70
		local h = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
		if h then cam.CameraSubject = h end
	end
	-- la foto se retira cuando su ropa, su cara y sus piezas ya han llegado
	local lista = {}
	for _, o in ipairs(m:GetDescendants()) do if o:IsA("Decal") or o:IsA("Clothing") or o:IsA("MeshPart") then lista[#lista + 1] = o end end
	local listo = false
	task.spawn(function() pcall(function() ContentProvider:PreloadAsync(lista) end) listo = true end)
	local espera = os.clock()
	while not listo and os.clock() - espera < 4 do task.wait() end
	task.wait(0.4)
	if not bg.Parent or not activo then return end
	t0, vistoDesde = os.clock(), os.clock()
	e.estallar(true)
	quien.Text = (Personaje.RAZAS[d.raza].nombre:upper():gsub("í", "Í"))
	quien.TextColor3 = Color3.fromRGB(168, 160, 146)
	text.Text = player.DisplayName:upper()
	tween(photo, 0.8, {ImageTransparency = 1})
	tween(bg, 0.8, {BackgroundTransparency = 1})
end
local montando = true
task.spawn(function()
	local ok, err = pcall(montarGuerrero)
	if not ok then warn("[Carga] Guerrero: " .. tostring(err)) end
	montando = false
end)

-- ═════ Carga real ═════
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
	while montando or vistoDesde and os.clock() - vistoDesde < 3.5 do task.wait(0.1) end -- y a ver al guerrero
	ready = 7
end)

for i = 1, PASOS do
	while ready < i and os.clock() - start < MAXIMO do task.wait() end
	dragon.pon(i / PASOS, 0.6)
	task.wait(RITMO)
end

-- ═════ Salida: destello y al juego ═════
tip.Text = "Listo"
task.wait(0.55)
dragon.sale(0.6)
task.wait(0.45)
local flash = new("Frame", {Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.fromRGB(255, 246, 222), BackgroundTransparency = 1, BorderSizePixel = 0, ZIndex = 9}, gui)
tween(flash, 0.25, {BackgroundTransparency = 0}, Enum.EasingStyle.Quad, Enum.EasingDirection.In).Completed:Wait()
spin:Disconnect()
bg:Destroy()
if quitarGuerrero then quitarGuerrero() end
player:SetAttribute("Cargando", nil)
-- el destello no se va hasta que el menú (o el creador) está montado debajo
local limite = os.clock() + (player:GetAttribute("Creando") and 3 or 0)
while os.clock() < limite and not (player.PlayerGui:FindFirstChild("MenuPrincipal") or player.PlayerGui:FindFirstChild("CreadorPersonaje")) do task.wait() end
task.wait(0.25)
tween(flash, 0.55, {BackgroundTransparency = 1}).Completed:Wait()
gui:Destroy()
