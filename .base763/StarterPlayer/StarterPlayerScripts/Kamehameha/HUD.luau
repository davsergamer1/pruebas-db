--[[
====================================================
Kamehameha / HUD.lua  (ModuleScript)
====================================================
Interfaz de combate que no es el menú:
  - tu retrato, tu vida, tu ki y cuánto falta para el siguiente nivel, abajo a la izquierda (en táctil arriba, por la palanca); el retrato abre el menú,
  - botones de acción SOLO en pantalla táctil (con teclado o mando no se dibujan),
  - avisos cortos (HUD.Toast),
  - choque de poderes (HUD.ClashShow / ClashSet / ClashPrompt / ClashResult / ClashHide),
  - números de daño flotantes (HUD.DamageNumber).
Solo presenta: la lógica vive en Combat.lua.
]]

local Players          = game:GetService("Players")
local TweenService     = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local Debris           = game:GetService("Debris")

local CFG = require(script.Parent.Config)
local Controls = require(script.Parent.Controls)
local Tinta = require(script.Parent.Tinta)
local UI = require(script.Parent.UI)
local SkillIcons = require(script.Parent.SkillIcons)
local GuiService = game:GetService("GuiService")
local player = Players.LocalPlayer

local HUD = {}
HUD.onKi  = nil -- function(bool)  mantener / soltar el botón de ki
HUD.onRun = nil -- function()      correr sí / no (botón táctil)
HUD.onMenu = nil -- function()     abrir el menú (la esfera de arriba a la izquierda)
HUD.onSSJ = nil -- function(pulsado)
HUD.onSurge = nil -- function()     responder al ¡AHORA! del choque (botón en pantalla)
HUD.onAttack = nil -- function()      golpe básico (botón táctil)
HUD.onGuard  = nil -- function(bool)  guardia (botón táctil, mantener)
HUD.onAura   = nil -- function()      mostrar / ocultar el aura (botón táctil)
HUD.onLock   = nil -- function()      fijar objetivo (botón táctil)

local function make(class, props, parent)
	local o = Instance.new(class)
	for k, v in pairs(props) do o[k] = v end
	o.Parent = parent
	return o
end
local function TW(obj, props, t, sty, dir)
	local tw = TweenService:Create(obj, TweenInfo.new(t or 0.2, sty or Enum.EasingStyle.Quad, dir or Enum.EasingDirection.Out), props)
	tw:Play()
	return tw
end

local C = {
	panel = Color3.fromRGB(18, 16, 14), card = Color3.fromRGB(36, 32, 28), text = Color3.fromRGB(240, 232, 214),
	dim = Color3.fromRGB(190, 200, 182), cyan = Color3.fromRGB(112, 214, 150), gold = Color3.fromRGB(112, 214, 150),
	red = Color3.fromRGB(255, 120, 110),
}

local pGui = player:WaitForChild("PlayerGui")
local oldHud = pGui:FindFirstChild("KamehamehaHUD")
if oldHud then oldHud:Destroy() end

local gui = make("ScreenGui", {Name = "KamehamehaHUD", ResetOnSpawn = false, DisplayOrder = 9, IgnoreGuiInset = true, ZIndexBehavior = Enum.ZIndexBehavior.Sibling},
	pGui)

-- escala todo en pantallas chicas (móvil)
local function screenScale()
	local cam = workspace.CurrentCamera
	local vp = cam and cam.ViewportSize or Vector2.new(1280, 720)
	return math.clamp(math.min(vp.X / 900, vp.Y / 560), 0.55, 1)
end

-- ═════════ Tu estado: vida, ki y nivel (arriba a la izquierda) ═════════
local TITLE = Font.new("rbxasset://fonts/families/Oswald.json", Enum.FontWeight.Bold)
local INK = Tinta.INK
local SOBRIA = Font.new("rbxasset://fonts/families/Oswald.json", Enum.FontWeight.Medium)
local BARRA = Font.new("rbxasset://fonts/families/Oswald.json", Enum.FontWeight.Bold) -- cifras de la barra de vida
local status = make("Frame", {Name = "Estado", Size = UDim2.new(0, 610, 0, 134), BackgroundTransparency = 1}, gui)
local kiScale = make("UIScale", {Scale = 1}, status)
local tactil = Controls.device == "touch"
local function placeStatus() -- abajo a la izquierda; en táctil ahí está la palanca: va arriba, bajo los botones de Roblox
	status.AnchorPoint = Vector2.new(0, tactil and 0 or 1)
	status.Position = tactil and UDim2.new(0, 12, 0, GuiService:GetGuiInset().Y + 4) or UDim2.new(0, 18, 1, -12)
end
placeStatus()

-- La barra de carga de las técnicas va encima de la de ranuras (la altura la dice Menu)
local barBottom = 0
local function placeCharge() UI.SetChargeBottom(barBottom) end
function HUD.SetBarHeight(px)
	barBottom = px > 0 and 14 + px + 10 or 0 -- 0: las habilidades están a un lado
	placeCharge()
end
HUD.SetBarHeight(76)

local TRAZO = "rbxassetid://79382229666719"
local HUESO, JADE, JADE2 = Tinta.HUESO, Tinta.JADE, Tinta.JADE2
local VERDE, ROJO = Color3.fromRGB(122, 146, 100), Color3.fromRGB(176, 52, 38)
-- vida y ki: energía detrás de un marco de metal; lo perdido se queda un momento en hueso
local function animar(bar, minimo)
	local last, cayendo = 1, false
	function bar.set(f)
		f = math.clamp(f, 0, 1)
		local pos = Tinta.hasta(f)
		bar.fill.Visible = f > minimo
		TW(bar.fill, {Position = pos}, 0.12)
		if f < last - 0.0005 then -- un solo aviso a la vez: si baja sin parar, la estela la va siguiendo
			if not cayendo then
				cayendo = true
				task.delay(0.4, function()
					cayendo = false
					TW(bar.ghost, {Position = Tinta.hasta(last)}, 0.35)
				end)
			end
		elseif not cayendo then
			TW(bar.ghost, {Position = pos}, 0.12)
		end
		last = f
	end
	return bar
end
-- el Ozaru agarra la barra con las dos garras, una por cada punta: los dedos van por delante del metal.
-- DX: cuánto se corren las barras para dejarles sitio
local DX = 47
-- las ventanas del panel de metal, en el mismo sitio que en la imagen
local hpBar = animar(Tinta.barra("vida", {Name = "Vida", Position = UDim2.fromOffset(158.4 + DX, 36), Size = UDim2.fromOffset(226, 19)}, false, status), 0.012)
local kiBar = animar(Tinta.barra("ki", {Name = "Ki", Position = UDim2.fromOffset(148.8 + DX, 68), Size = UDim2.fromOffset(190, 13)}, false, status), 0.004)
local xpBar = Tinta.barra("exp", {Name = "Experiencia", Position = UDim2.fromOffset(141.4 + DX, 93), Size = UDim2.fromOffset(222, 8)}, false, status)
local function pieza(nombre, z, x, y, ancho, alto, rx, ry, rw, rh) -- x, y = centro
	return Tinta.img(Tinta.OZARU, Color3.new(1, 1, 1), {Name = nombre, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(x, y), Size = UDim2.fromOffset(ancho, alto), ImageRectOffset = Vector2.new(rx, ry), ImageRectSize = Vector2.new(rw, rh), ZIndex = z}, status)
end
pieza("Panel", 3, 54 + DX + 247.5, 60, 495, 116, 0, 700, 1024, 240)
-- cada garra: x, y, hacia dónde tira al apretar (px) y cuánto gira
local garras = {
	{pieza("GarraIzquierda", 7, 75 + DX, 68, 94, 103.4, 0, 0, 400, 440), 75 + DX, 68, 7, 1, 5},
	{pieza("GarraDerecha", 7, 487 + DX, 32.6, 96, 91.2, 420, 0, 400, 380), 487 + DX, 32.6, -3, 6, -5},
}
for _, g in ipairs(garras) do g.talla = make("UIScale", {}, g[1]) end
-- aprieta la barra: las dos garras se cierran de golpe y vuelven. Con "reducir movimiento" se quedan quietas
local function rugir(fuerza)
	if GuiService.ReducedMotionEnabled then return end
	for _, g in ipairs(garras) do
		g.talla.Scale, g[1].Rotation, g[1].Position = 1 + 0.12 * fuerza, g[6] * fuerza, UDim2.fromOffset(g[2] + g[4] * fuerza, g[3] + g[5] * fuerza)
		TW(g.talla, {Scale = 1}, 0.45, Enum.EasingStyle.Back)
		TW(g[1], {Rotation = 0, Position = UDim2.fromOffset(g[2], g[3])}, 0.65, Enum.EasingStyle.Elastic)
	end
end
local function cifra(nombre, x, y, ancho, tam, color)
	local l = make("TextLabel", {Name = nombre, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(x + DX, y), Size = UDim2.fromOffset(ancho, 24), BackgroundTransparency = 1, Text = "", RichText = true, FontFace = BARRA, TextSize = tam, TextColor3 = color, ZIndex = 6}, status)
	make("UIStroke", {Color = INK, Thickness = 1.2, Transparency = 0.2}, l)
	return l
end
for _, t in ipairs({{"PODER", 166, 16.5, 14}, {"VIDA", 137, 45.5, 18}, {"KI", 126, 74.5, 16}, {"EXP", 122, 97, 13}}) do
	cifra("Rotulo" .. t[1], t[2], t[3], 60, t[4], HUESO).Text = t[1]
end
local poderTxt = cifra("CifraPoder", 234, 16.5, 90, 17, JADE2)
function HUD.SetPower(texto) poderTxt.Text = texto end
hpBar.label = cifra("CifraVida", 414, 45.5, 88, 18, HUESO)
kiBar.label = cifra("CifraKi", 375, 74.5, 74, 15, Color3.fromRGB(176, 220, 240))
local xpText = make("TextLabel", {Name = "Falta", Position = UDim2.fromOffset(112 + DX, 110), Size = UDim2.fromOffset(360, 22), BackgroundTransparency = 1, Text = "", FontFace = BARRA, TextSize = 14, TextColor3 = C.text,
	TextXAlignment = Enum.TextXAlignment.Left}, status)
make("UIStroke", {Color = INK, Thickness = 1.2, Transparency = 0.15}, xpText)

-- retrato: tu guerrero libre, por delante de la barra. Tocarlo abre el menú
local orb = make("TextButton", {Name = "Menu", Size = UDim2.fromOffset(88, 100), Position = UDim2.fromOffset(0, 22), BackgroundTransparency = 1, Text = "", AutoButtonColor = false, ZIndex = 5}, status)
local cara = make("ViewportFrame", {Name = "Retrato", AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.fromScale(0.5, 1), Size = UDim2.new(1, 26, 1, 0), BackgroundTransparency = 1, Ambient = Color3.fromRGB(96, 94, 104),
	LightColor = Color3.fromRGB(255, 240, 220), LightDirection = Vector3.new(0.7, -0.8, 0.9), ZIndex = 6}, orb)
cara.CurrentCamera = make("Camera", {FieldOfView = 22.5, CFrame = CFrame.lookAt(Vector3.new(2.4, 2.2, -9), Vector3.new(0, 1.95, 0))}, cara)
local auraColor, auraTr = INK, 1
local fondoCara = Tinta.libre(cara, {Size = UDim2.fromOffset(216, 200), Position = UDim2.new(0.5, 0, 0.5, 2), ZIndex = 1}, orb)
local placa = make("TextLabel", {Name = "Nivel", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 1, 0), Size = UDim2.fromOffset(0, 20), AutomaticSize = Enum.AutomaticSize.X, BackgroundTransparency = 1, BackgroundColor3 = INK, BorderSizePixel = 0, RichText = true,
	Text = "", FontFace = SOBRIA, TextSize = 17, TextColor3 = C.text, ZIndex = 8}, orb)
make("UIPadding", {PaddingLeft = UDim.new(0, 8), PaddingRight = UDim.new(0, 8)}, placa)
make("UIStroke", {Color = INK, Thickness = 1.2}, placa)
local placaFondo = Tinta.chapa({Position = placa.Position, ZIndex = placa.ZIndex - 1}, false, placa.Parent)
local placaScale = make("UIScale", {}, placa)
orb.MouseEnter:Connect(function() TW(cara, {ImageColor3 = Color3.new(1, 1, 1)}, 0.15, Enum.EasingStyle.Back) end)
orb.MouseLeave:Connect(function() TW(cara, {ImageColor3 = Color3.fromRGB(225, 222, 216)}, 0.15) end)
orb.Activated:Connect(function() if HUD.onMenu then HUD.onMenu() end end)

-- forma en la que estás, sobre la barra de vida (en forma base no sale nada)
local formaTxt = make("TextLabel", {Name = "Forma", Position = UDim2.fromOffset(300 + DX, 5), Size = UDim2.fromOffset(150, 22), BackgroundTransparency = 1, Text = "", FontFace = TITLE, TextSize = 16, TextColor3 = C.text, TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 6}, status)
make("UIStroke", {Color = INK, Thickness = 1, Transparency = 0.45}, formaTxt)
local function pintarForma(char)
	local id = (char:GetAttribute("SSJ") and (char:GetAttribute("Form") or "ssj")) or (char:GetAttribute("Kaioken") and "kaioken") or nil
	local ab = id and require(script.Parent.Abilities).get(id)
	if ab and formaTxt.Text ~= ab.name then rugir(1) end
	formaTxt.Text = ab and ab.name or ""
	formaTxt.TextColor3 = ab and ab.color or C.text
	auraColor, auraTr = ab and ab.color or INK, ab and 0.15 or 1 -- el aura de detrás toma el color de la forma
	TW(fondoCara, {ImageColor3 = auraColor, ImageTransparency = auraTr}, 0.3)
end

-- el golpe que acabas de recibir, al lado de la vida; si llegan varios seguidos, se suman
local golpeTxt = make("TextLabel", {Name = "Golpe", Position = UDim2.fromOffset(540 + DX, 28), Size = UDim2.fromOffset(120, 34), BackgroundTransparency = 1, Text = "", FontFace = TITLE, TextSize = 30, TextColor3 = HUESO, TextTransparency = 1, TextXAlignment = Enum.TextXAlignment.Left}, status)
local golpeBorde = make("UIStroke", {Color = INK, Thickness = 1.6, Transparency = 1}, golpeTxt)
local golpeId, golpeSuma = 0, 0
local function golpe(n, fuerte)
	golpeId += 1
	local my = golpeId
	golpeSuma += n
	golpeTxt.Text = "-" .. math.max(1, math.floor(golpeSuma + 0.5))
	golpeTxt.TextTransparency, golpeBorde.Transparency = 0, 0
	golpeTxt.TextColor3 = ROJO:Lerp(HUESO, 0.25)
	golpeTxt.TextSize = fuerte and 38 or 32
	TW(golpeTxt, {TextSize = 26, TextColor3 = HUESO}, 0.3, Enum.EasingStyle.Back)
	task.delay(1.1, function()
		if my ~= golpeId then return end
		golpeSuma = 0
		TW(golpeTxt, {TextTransparency = 1}, 0.3)
		TW(golpeBorde, {Transparency = 1}, 0.3)
	end)
end

-- a punto de caer: la tinta roja entra por los lados de la pantalla y late
local orillas = {}
local fondoRojo = make("ScreenGui", {Name = "KamehamehaPeligro", ResetOnSpawn = false, DisplayOrder = 1, ScreenInsets = Enum.ScreenInsets.None}, nil) -- por debajo de toda la interfaz
local rojoViejo = pGui:FindFirstChild("KamehamehaPeligro")
if rojoViejo then rojoViejo:Destroy() end
fondoRojo.Parent = pGui
for i, x in ipairs({0, 1}) do
	orillas[i] = make("ImageLabel", {Name = "Orilla" .. i, AnchorPoint = Vector2.new(x, 0), Position = UDim2.fromScale(x == 0 and -0.12 or 1.12, 0), Size = UDim2.fromScale(0.2, 1), Image = "rbxassetid://120584299867822",
		ImageRectOffset = Vector2.new(x * 1024, 0), ImageRectSize = Vector2.new(x == 0 and 1024 or -1024, 1024), ImageColor3 = Color3.fromRGB(120, 16, 8), ImageTransparency = 1, BackgroundTransparency = 1}, fondoRojo)
end
local function orilla(tr, t) for _, o in ipairs(orillas) do TW(o, {ImageTransparency = tr}, t) end end

local fotoId = 0
local function hacerFoto()
	local char = player.Character
	if not (char and char:FindFirstChild("Head") and char:FindFirstChild("HumanoidRootPart")) then return end
	local was = char.Archivable
	char.Archivable = true
	local m = char:Clone()
	char.Archivable = was
	if not m then return end
	for _, d in ipairs(m:GetDescendants()) do
		if d:IsA("LuaSourceContainer") or d:IsA("Sound") or d:IsA("ParticleEmitter") or d:IsA("Trail") or d:IsA("Beam") or d:IsA("Light") or d:IsA("BillboardGui") or d:IsA("Highlight") or d:IsA("ForceField") then d:Destroy()
		elseif d:IsA("BasePart") then d.Anchored, d.LocalTransparencyModifier = true, 0 end
	end
	local root, head = m:FindFirstChild("HumanoidRootPart"), m:FindFirstChild("Head")
	if not root or not head then m:Destroy() return end
	-- la foto se toma mirando al frente aunque el personaje esté inclinado o girando la cabeza
	local cf = CFrame.lookAt(head.Position, head.Position + head.CFrame.LookVector, head.CFrame.UpVector)
	m.PrimaryPart = head
	m:PivotTo(CFrame.new(0, 1.5, 0) * cf:ToObjectSpace(m:GetPivot()))
	local old = cara:FindFirstChildOfClass("WorldModel")
	m.Parent = make("WorldModel", {}, cara)
	if old then old:Destroy() end
end
local function pedirFoto() -- varias veces: la ropa y el pelo tardan en llegar, y una vista fija no se redibuja sola
	fotoId += 1
	local my = fotoId
	task.spawn(function()
		for _, t in ipairs({0.5, 1.2, 3}) do
			task.wait(t)
			if my ~= fotoId then return end
			hacerFoto()
			cara.Ambient = Color3.fromRGB(96, 94, 104 + my % 2)
		end
	end)
end

local function paintKi()
	local max = player:GetAttribute("KiMax") or CFG.KI_MAX
	local ki = player:GetAttribute("Ki") or max
	kiBar.set(ki / max)
	kiBar.label.Text = string.format('%d<font size="12" transparency="0.3"> / %d</font>', math.floor(ki + 0.5), math.floor(max + 0.5))
end
player:GetAttributeChangedSignal("Ki"):Connect(paintKi)
player:GetAttributeChangedSignal("KiMax"):Connect(paintKi)
paintKi()

local hpConns, grave = {}, false
local function watchHealth(char)
	local hum = char:WaitForChild("Humanoid", 15)
	if not hum or player.Character ~= char then return end
	for _, c in ipairs(hpConns) do c:Disconnect() end
	local before, topeAntes = hum.Health, hum.MaxHealth
	local function paint()
		local f = math.clamp(hum.Health / math.max(hum.MaxHealth, 1), 0, 1)
		hpBar.set(f)
		hpBar.label.Text = string.format('%d<font size="13" transparency="0.3"> / %d</font>', math.max(math.ceil(hum.Health), 0), math.ceil(hum.MaxHealth))
		local low = f < 0.3 and f > 0
		Tinta.fila(hpBar.fill, f < 0.3 and "grave" or "vida")
		if low and not grave then -- el cuadro late en rojo mientras estés en las últimas
			grave = true
			task.spawn(function()
				while grave do
					TW(fondoCara, {ImageColor3 = Color3.fromRGB(226, 52, 34), ImageTransparency = 0}, 0.25)
					orilla(0.3, 0.25)
					rugir(0.35)
					task.wait(0.3)
					TW(fondoCara, {ImageColor3 = Color3.fromRGB(150, 24, 18), ImageTransparency = 0.45}, 0.4)
					orilla(GuiService.ReducedMotionEnabled and 0.3 or 0.6, 0.4)
					task.wait(0.42)
				end
				TW(fondoCara, {ImageColor3 = auraColor, ImageTransparency = auraTr}, 0.2)
				orilla(1, 0.4)
			end)
		elseif not low then grave = false end
		if before - hum.Health >= 1 and hum.MaxHealth == topeAntes then golpe(before - hum.Health, before - hum.Health > hum.MaxHealth * 0.15) end
		if before - hum.Health > hum.MaxHealth * 0.02 and not GuiService.ReducedMotionEnabled then -- encaja el golpe
			cara.Position = UDim2.new(0.5, math.random() < 0.5 and -4 or 4, 1, 0)
			TW(cara, {Position = UDim2.fromScale(0.5, 1)}, 0.35, Enum.EasingStyle.Elastic)
			if not grave then rugir(before - hum.Health > hum.MaxHealth * 0.15 and 0.8 or 0.4) end
		end
		before, topeAntes = hum.Health, hum.MaxHealth
	end
	hpConns = {hum.HealthChanged:Connect(paint), hum:GetPropertyChangedSignal("MaxHealth"):Connect(paint),
		char:GetAttributeChangedSignal("SSJ"):Connect(pedirFoto), char:GetAttributeChangedSignal("Form"):Connect(pedirFoto),
		char:GetAttributeChangedSignal("SSJ"):Connect(function() pintarForma(char) end), char:GetAttributeChangedSignal("Form"):Connect(function() pintarForma(char) end),
		char:GetAttributeChangedSignal("Kaioken"):Connect(function() pintarForma(char) end),
		char.ChildAdded:Connect(function(o) if o:IsA("Accessory") or o:IsA("Clothing") then pedirFoto() end end)}
	paint()
	pintarForma(char)
	pedirFoto()
end
player.CharacterAdded:Connect(watchHealth)
if player.Character then task.spawn(watchHealth, player.Character) end
task.spawn(function()
	for _ = 1, 20 do -- al arrancar, la interfaz de Roblox puede no estar lista todavía
		if pcall(function() game:GetService("StarterGui"):SetCoreGuiEnabled(Enum.CoreGuiType.Health, false) end) then return end
		task.wait(0.5)
	end
end)

-- ═════════ Botones de acción (derecha) ═════════
local actions = make("Frame", {AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -12, 0.5, 0),
	Size = UDim2.new(0, 70, 0, 470), BackgroundTransparency = 1}, gui)
local actScale = make("UIScale", {Scale = 1}, actions)
local actLayout = make("UIListLayout", {Padding = UDim.new(0, 10), SortOrder = Enum.SortOrder.LayoutOrder,
	HorizontalAlignment = Enum.HorizontalAlignment.Right, VerticalAlignment = Enum.VerticalAlignment.Center}, actions)

local buttons = {}
local function actionButton(order, id, title, key, color)
	local b = make("TextButton", {Name = id, LayoutOrder = order, Size = UDim2.new(0, 70, 0, 70), BackgroundColor3 = C.card,
		AutoButtonColor = false, Text = ""}, actions)
	b.BackgroundTransparency = 1
	local mancha = Tinta.img(Tinta.DISCO, C.panel, {Name = "Disco", ImageTransparency = 0.4, ZIndex = 0}, b)
	make("UIStroke", {Color = HUESO, Thickness = 1, Transparency = 0.6}, mancha)
	color = C.text -- todos iguales: se encienden en naranja al activarse
	local st = make("UIStroke", {Color = color, Thickness = 2, Enabled = false}, b)
	local titleLabel = make("TextLabel", {Name = "Title", Position = UDim2.new(0, 7, 0, 0), Size = UDim2.new(1, -14, 1, 0), BackgroundTransparency = 1, Text = title,
		FontFace = TITLE, TextSize = 20, TextScaled = true, TextColor3 = color}, b)
	make("UITextSizeConstraint", {MaxTextSize = 21, MinTextSize = 8}, titleLabel)
	buttons[id] = {button = b, mancha = mancha, stroke = st, color = color}
	return b
end
local kiBtn  = actionButton(1, "ki",  "KI",    "", C.gold)
local runBtn = actionButton(2, "run", "CORRER", "", C.cyan) -- volar: doble toque al botón de saltar
local ssjBtn = actionButton(3, "ssj", "SSJ",   "", Color3.fromRGB(255, 200, 60))
-- Solo en pantalla táctil: hace de "modificador" para los combos (vale para la siguiente técnica)
local modBtn = actionButton(4, "mod", "COMBO", "+", Color3.fromRGB(200, 180, 255))
modBtn.Visible = false
modBtn.Activated:Connect(function()
	Controls.setTouchModifier(not Controls.touchModifier())
	HUD.SetActive("mod", Controls.touchModifier())
	task.delay(3, function() -- si no se usa, se apaga solo
		if Controls.touchModifier() then
			Controls.setTouchModifier(false)
		end
		HUD.SetActive("mod", false)
	end)
end)

-- Golpe básico (toque) y guardia (mantener)
local atkBtn = actionButton(5, "atk", "GOLPE", "", Color3.fromRGB(255, 140, 110))
local guardBtn = actionButton(6, "guard", "GUARDIA", "", Color3.fromRGB(120, 200, 255))
local lockBtn = actionButton(7, "lock", "FIJAR", "", Color3.fromRGB(255, 90, 80))
lockBtn.Visible = false
-- táctil: solo aparece estando transformado
local auraBtn, conForma = actionButton(8, "aura", "AURA", "", Color3.fromRGB(112, 214, 150)), false
auraBtn.Visible = false
lockBtn.LayoutOrder = 9 -- siempre en la esquina: no se mueve cuando aparece AURA
auraBtn.Activated:Connect(function() if HUD.onAura then HUD.onAura() end end)
function HUD.SetAura(transformado, visible)
	conForma = transformado
	auraBtn.Visible = transformado and lockBtn.Visible
	HUD.SetActive("aura", visible)
end
lockBtn.Activated:Connect(function() if HUD.onLock then HUD.onLock() end end)
atkBtn.Activated:Connect(function() if HUD.onAttack then HUD.onAttack() end end)
local guardTouch
guardBtn.InputBegan:Connect(function(input)
	if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
		guardTouch = input
		if HUD.onGuard then HUD.onGuard(true) end
	end
end)
UserInputService.InputEnded:Connect(function(input)
	if guardTouch and (input == guardTouch or input.UserInputType == Enum.UserInputType.MouseButton1) then
		guardTouch = nil
		if HUD.onGuard then HUD.onGuard(false) end
	end
end)

local prefScale = 1
local fit
local touchLayout, freePos = false, false
-- En táctil: dos columnas por encima del botón de saltar de Roblox (en una sola columna lo tapaban)
local function placeActions()
	if freePos then return end
	if not touchLayout then
		-- centrada en el hueco que deja la ficha del objetivo (arriba a la derecha)
		actions.AnchorPoint, actions.Position = Vector2.new(1, 0.5), UDim2.new(1, -12, 0.5, 76 * screenScale())
		return
	end
	local touchGui = pGui:FindFirstChild("TouchGui")
	local jump = touchGui and touchGui:FindFirstChild("JumpButton", true)
	local y = gui.AbsoluteSize.Y - 170
	if jump and jump.AbsoluteSize.Y > 0 then y = jump.AbsolutePosition.Y - gui.AbsolutePosition.Y - 10 end
	actions.AnchorPoint, actions.Position = Vector2.new(1, 1), UDim2.new(1, -12, 0, y)
end
-- prefs: tamaño, transparencia y posición libre (ax, ay). showMod: botón COMBO. touch: golpe y guardia.
function HUD.ApplyPrefs(prefs, showMod, touch)
	prefScale = prefs.scale or 1
	for _, b in pairs(buttons) do b.mancha.ImageTransparency = math.max(prefs.alpha or 0, 0.4) end
	actions.Visible = touch == true -- con teclado o mando la pantalla queda limpia
	modBtn.Visible = showMod == true
	lockBtn.Visible = touch == true
	auraBtn.Visible = conForma and touch == true
	tactil = touch == true
	touchLayout, freePos = touch == true, (prefs.ax and prefs.ay) ~= nil
	actions.Size = touchLayout and UDim2.new(0, 230, 0, 230) or UDim2.new(0, 70, 0, 372)
	actLayout.Padding = UDim.new(0, touchLayout and 10 or 8)
	for _, b in pairs(buttons) do b.button.Size = UDim2.new(0, 70, 0, touchLayout and 70 or 68) end
	actLayout.Wraps = touchLayout
	actLayout.FillDirection = touchLayout and Enum.FillDirection.Horizontal or Enum.FillDirection.Vertical
	actLayout.VerticalAlignment = touchLayout and Enum.VerticalAlignment.Bottom or Enum.VerticalAlignment.Center
	if freePos then
		actions.AnchorPoint, actions.Position = Vector2.new(0.5, 0.5), UDim2.fromScale(prefs.ax, prefs.ay)
	end
	if fit then fit() end
end

-- ═════════ Modo "mover botones": arrastra la barra y la columna de acciones ═════════
-- hotbar = Frame de la barra (vive en el ScreenGui del menú). Al pulsar LISTO se guardan las
-- posiciones (centro de cada bloque, de 0 a 1) en las preferencias.
local editGui
function HUD.EditLayout(hotbar)
	if editGui then editGui:Destroy() end
	editGui = make("ScreenGui", {Name = "KamehamehaLayout", ResetOnSpawn = false, DisplayOrder = 60, IgnoreGuiInset = true}, pGui)
	make("Frame", {Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.new(0, 0, 0), BackgroundTransparency = 0.55, BorderSizePixel = 0}, editGui)
	make("TextLabel", {AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0.12, 0), Size = UDim2.new(0, 520, 0, 26),
		BackgroundTransparency = 1, Text = "Arrastra los bloques a donde quieras y pulsa LISTO", FontFace = TITLE, TextSize = 18,
		TextColor3 = C.text}, editGui)
	local centers = {}
	local dragging -- {handle, frame, key, startInput, startCenter}
	local function handleFor(frame, key, title)
		local size, pos = frame.AbsoluteSize, frame.AbsolutePosition
		centers[key] = pos + size / 2
		local h = make("TextButton", {Name = title, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(centers[key].X, centers[key].Y),
			Size = UDim2.fromOffset(size.X + 12, size.Y + 12), BackgroundColor3 = C.cyan, BackgroundTransparency = 0.7, AutoButtonColor = false,
			Text = title, FontFace = TITLE, TextSize = 18, TextColor3 = C.text}, editGui)
		make("UIStroke", {Color = C.cyan, Thickness = 2, ApplyStrokeMode = Enum.ApplyStrokeMode.Border}, h)
		h.InputBegan:Connect(function(input)
			if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
				dragging = {handle = h, frame = frame, key = key, startInput = input.Position, startCenter = centers[key]}
			end
		end)
	end
	handleFor(hotbar, "h", "BARRA")
	if actions.Visible then handleFor(actions, "a", "ACCIONES") end
	local moved = UserInputService.InputChanged:Connect(function(input)
		if not dragging then return end
		if input.UserInputType ~= Enum.UserInputType.MouseMovement and input.UserInputType ~= Enum.UserInputType.Touch then return end
		local vp = workspace.CurrentCamera.ViewportSize
		local d = input.Position - dragging.startInput
		local c = Vector2.new(math.clamp(dragging.startCenter.X + d.X, vp.X * 0.04, vp.X * 0.96),
			math.clamp(dragging.startCenter.Y + d.Y, vp.Y * 0.04, vp.Y * 0.96))
		centers[dragging.key] = c
		dragging.handle.Position = UDim2.fromOffset(c.X, c.Y)
		dragging.frame.AnchorPoint = Vector2.new(0.5, 0.5)
		dragging.frame.Position = UDim2.fromScale(c.X / vp.X, c.Y / vp.Y)
	end)
	local ended = UserInputService.InputEnded:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then dragging = nil end
	end)
	local function close(save)
		moved:Disconnect()
		ended:Disconnect()
		local vp = workspace.CurrentCamera.ViewportSize
		local p = table.clone(Controls.prefs)
		if save then
			p.hx, p.hy = centers.h.X / vp.X, centers.h.Y / vp.Y
			if centers.a then p.ax, p.ay = centers.a.X / vp.X, centers.a.Y / vp.Y end
		else
			p.hx, p.hy, p.ax, p.ay = nil, nil, nil, nil
		end
		editGui:Destroy()
		editGui = nil
		Controls.setPrefs(p) -- guarda y recoloca todo
	end
	local function bigButton(x, name, text, color, fn)
		local b = make("TextButton", {Name = name, AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, x, 0.12, 36), Size = UDim2.new(0, 190, 0, 38),
			BackgroundColor3 = C.panel, AutoButtonColor = false, Text = text, FontFace = TITLE, TextSize = 18, TextColor3 = color}, editGui)
		make("UIStroke", {Color = color, Thickness = 2, ApplyStrokeMode = Enum.ApplyStrokeMode.Border}, b)
		b.Activated:Connect(fn)
	end
	bigButton(-100, "Listo", "LISTO", C.gold, function() close(true) end)
	bigButton(100, "Original", "Posición original", C.dim, function() close(false) end)
end

-- el de ki es de mantener; los otros dos son interruptores
local kiTouch
kiBtn.InputBegan:Connect(function(input)
	if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
		kiTouch = input
		if HUD.onKi then HUD.onKi(true) end
	end
end)
UserInputService.InputEnded:Connect(function(input)
	if kiTouch and (input == kiTouch or input.UserInputType == Enum.UserInputType.MouseButton1) then
		kiTouch = nil
		if HUD.onKi then HUD.onKi(false) end
	end
end)
runBtn.Activated:Connect(function() if HUD.onRun then HUD.onRun() end end)
-- transformarse: un toque = al instante, mantener = con la animación
local ssjTouch
ssjBtn.InputBegan:Connect(function(input)
	if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
		ssjTouch = input
		if HUD.onSSJ then HUD.onSSJ(true) end
	end
end)
UserInputService.InputEnded:Connect(function(input)
	if ssjTouch and (input == ssjTouch or input.UserInputType == Enum.UserInputType.MouseButton1) then
		ssjTouch = nil
		if HUD.onSSJ then HUD.onSSJ(false) end
	end
end)

function HUD.SetTransformInfo(title, color)
	local b = buttons["ssj"]
	if not b then return end
	b.color = color or Color3.fromRGB(255, 200, 60)
	local label = b.button:FindFirstChild("Title")
	if label then
		label.Text = title
		label.TextColor3 = b.color
	end
	b.stroke.Color = b.color
end

function HUD.SetActive(id, on)
	local b = buttons[id]
	if not b then return end
	TW(b.mancha, {ImageColor3 = on and Tinta.JADE or C.panel}, 0.18)
	if id == "mod" and not on then Controls.setTouchModifier(false) end
end

-- ═════════ Aviso corto ═════════
local toast = make("Frame", {Name = "Aviso", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.27), Size = UDim2.fromOffset(700, 60), BackgroundTransparency = 1, Visible = false}, gui)
local toastScale = make("UIScale", {}, toast)
local toastTrazo = Tinta.img(Tinta.TRAZO, Tinta.INK, {ZIndex = 1}, toast)
local toastText = make("TextLabel", {AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, FontFace = TITLE, TextSize = 21, TextColor3 = C.text, Text = "", ZIndex = 2}, toast)
local toastId, lastToast, lastToastT = 0, "", 0
function HUD.Toast(text)
	if text == lastToast and os.clock() - lastToastT < 1 then return end -- no repetir el mismo aviso sin parar
	lastToast, lastToastT = text, os.clock()
	toastId = toastId + 1
	local my = toastId
	toast.Visible = true
	toastText.Text = text
	local largo = toastText.TextBounds.X + 110
	toastScale.Scale = math.min(math.clamp(gui.AbsoluteSize.Y / 720, 0.72, 1.1), gui.AbsoluteSize.X * 0.96 / largo)
	toastTrazo.ImageTransparency, toastText.TextTransparency = 0.2, 1
	toastTrazo.Size = UDim2.fromOffset(largo * 0.5, 42)
	toastText.Position = UDim2.new(0.5, -34, 0.5, 0)
	TW(toastTrazo, {Size = UDim2.fromOffset(largo, 42)}, 0.3, Enum.EasingStyle.Quint)
	TW(toastText, {Position = UDim2.fromScale(0.5, 0.5), TextTransparency = 0}, 0.35, Enum.EasingStyle.Quint)
	task.delay(1.9, function()
		if my ~= toastId then return end
		TW(toastText, {TextTransparency = 1, Position = UDim2.new(0.5, 24, 0.5, 0)}, 0.22)
		TW(toastTrazo, {ImageTransparency = 1}, 0.32)
	end)
end

function HUD.NoKi()
	local key = Controls.label("KiCharge")
	HUD.Toast("Ki insuficiente — mantén " .. (key ~= "" and ("[" .. key .. "]") or "el botón KI") .. " para cargar")
end

-- ═════════ Contador de golpes seguidos ═════════
local hits = make("Frame", {Name = "Golpes", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 250, 0.31, 0), Size = UDim2.fromOffset(230, 130), BackgroundTransparency = 1, Visible = false}, gui)
local hitsBase = make("UIScale", {}, hits)
local hitsTinta = Tinta.img(Tinta.PLANO, C.gold, {Position = UDim2.new(0.5, 0, 0.5, 27), Size = UDim2.fromOffset(90, 2), ZIndex = 1}, hits)
local hitsNum = make("TextLabel", {AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0.5, -8), Size = UDim2.fromOffset(200, 70), BackgroundTransparency = 1, FontFace = TITLE, TextSize = 62, TextColor3 = C.text, Text = "", ZIndex = 3}, hits)
make("UIStroke", {Color = INK, Thickness = 1, Transparency = 0.45}, hitsNum)
local hitsSalto = make("UIScale", {}, hitsNum)
local hitsWord = make("TextLabel", {AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0.5, 40), Size = UDim2.fromOffset(200, 20), BackgroundTransparency = 1, FontFace = TITLE, TextSize = 16, TextColor3 = C.text, Text = "GOLPES", ZIndex = 3}, hits)
local hitCount, hitId = 0, 0
function HUD.Hit(heavy)
	hitCount += 1
	hitId += 1
	local my = hitId
	if hitCount >= 2 then
		local s = math.clamp(gui.AbsoluteSize.Y / 720, 0.66, 1.1) * math.min(1 + hitCount * 0.012, 1.3) -- cuanto más larga la racha, más grande
		local lado = hitCount % 2 == 0 and 1 or -1
		hits.Visible, hitsBase.Scale = true, s
		hitsNum:FindFirstChildOfClass("UIStroke").Transparency = 0.45
		hitsNum.Text = tostring(hitCount)
		hitsNum.TextTransparency, hitsWord.TextTransparency, hitsTinta.ImageTransparency = 0, 0, 0
		hitsNum.TextColor3 = (heavy or hitCount % 10 == 0) and C.gold or C.text
		hitsSalto.Scale = heavy and 1.35 or 1.18
		hitsNum.Position = UDim2.new(0.5, lado * 6, 0.5, -8)
		TW(hitsNum, {Position = UDim2.new(0.5, 0, 0.5, -8), TextColor3 = C.text}, 0.3, Enum.EasingStyle.Back)
		TW(hitsSalto, {Scale = 1}, 0.25, Enum.EasingStyle.Back)
		hitsTinta.Size = UDim2.fromOffset(90, 2)
		TW(hitsTinta, {Size = UDim2.fromOffset(0, 2)}, 1.4, Enum.EasingStyle.Linear) -- lo que queda para que se corte la racha
	end
	task.delay(1.4, function()
		if my ~= hitId then return end
		hitCount = 0
		TW(hitsNum, {TextTransparency = 1}, 0.25)
		TW(hitsWord, {TextTransparency = 1}, 0.2)
		TW(hitsNum:FindFirstChildOfClass("UIStroke"), {Transparency = 1}, 0.25)
		task.delay(0.36, function() if my == hitId then hits.Visible = false end end)
	end)
end

-- ═════════ Combo reconocido ═════════
local combo = make("Frame", {Name = "Combo", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.35), Size = UDim2.fromOffset(600, 60), BackgroundTransparency = 1, Visible = false}, gui)
local comboScale = make("UIScale", {}, combo)
local comboTrazo = Tinta.img(Tinta.TRAZO, Tinta.INK, nil, combo)
local comboText = make("TextLabel", {Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Text = "", FontFace = TITLE, TextSize = 24, TextColor3 = C.gold, ZIndex = 2}, combo)
local comboId = 0
function HUD.Combo(name)
	comboId = comboId + 1
	local my = comboId
	combo.Visible = true
	comboText.Text = Tinta.mayus(name)
	comboScale.Scale = math.clamp(gui.AbsoluteSize.Y / 720, 0.72, 1.1)
	comboTrazo.ImageTransparency, comboText.TextTransparency = 0.2, 0
	comboTrazo.Size = UDim2.fromOffset(60, 48)
	comboText.Position = UDim2.fromOffset(-60, 0)
	TW(comboTrazo, {Size = UDim2.fromOffset(comboText.TextBounds.X + 120, 48)}, 0.2, Enum.EasingStyle.Back)
	TW(comboText, {Position = UDim2.fromOffset(0, 0)}, 0.26, Enum.EasingStyle.Back)
	task.delay(1.1, function()
		if my == comboId then
			TW(comboText, {TextTransparency = 1, Position = UDim2.fromOffset(40, 0)}, 0.25)
			TW(comboTrazo, {ImageTransparency = 1}, 0.3)
		end
	end)
end

-- ═════════ Nivel y experiencia ═════════
local function miles(n) -- 12345 -> 12.345
	local t = tostring(math.floor(n + 0.5))
	return (t:reverse():gsub("(%d%d%d)", "%1."):reverse():gsub("^%.", ""))
end
local shownLevel, xpId
xpId = 0
-- frac: 0..1 del nivel actual · falta: experiencia que queda (nil = nivel máximo)
function HUD.SetLevel(level, frac, falta)
	frac = math.clamp(frac or 0, 0, 1)
	xpId += 1
	local my = xpId
	local sube = shownLevel ~= nil and level > shownLevel
	shownLevel = level
	placa.Text = '<font size="14">NV</font> ' .. level
	xpText.Text = falta and string.format("Faltan %s de EXP para el nivel %d", miles(math.max(math.ceil(falta), 1)), level + 1) or "Nivel máximo"
	local function entra()
		TW(xpBar.ghost, {Position = Tinta.hasta(frac)}, 0.2)
		task.delay(0.55, function() if my == xpId then TW(xpBar.fill, {Position = Tinta.hasta(frac)}, 0.4) end end)
	end
	if not sube then entra() return end
	-- sube de nivel: la barra se llena, da un golpe y empieza de nuevo
	TW(xpBar.ghost, {Position = Tinta.hasta(1)}, 0.15)
	TW(xpBar.fill, {Position = Tinta.hasta(1)}, 0.3)
	placaScale.Scale = 1.4
	rugir(1)
	TW(placaScale, {Scale = 1}, 0.5, Enum.EasingStyle.Back)
	placaFondo.Size = UDim2.fromOffset(118, 28)
	TW(placaFondo, {Size = UDim2.fromOffset(84, 20)}, 0.5, Enum.EasingStyle.Back)
	task.delay(0.45, function()
		xpBar.fill.Position, xpBar.ghost.Position = Tinta.hasta(0), Tinta.hasta(0)
		if my == xpId then entra() else TW(xpBar.fill, {Position = xpBar.ghost.Position}, 0.1) end
	end)
end
-- Puntos de estadística sin gastar: número rojo sobre la esfera del menú
local pointBadge = make("TextLabel", {Name = "Puntos", AnchorPoint = Vector2.new(0, 0), Position = UDim2.fromOffset(-6, -2), Size = UDim2.new(0, 18, 0, 18), AutomaticSize = Enum.AutomaticSize.X,
	BackgroundColor3 = Color3.fromRGB(176, 28, 36), FontFace = SOBRIA, TextSize = 14, TextColor3 = C.text, Text = "", Visible = false, ZIndex = 9}, orb)
make("UIPadding", {PaddingLeft = UDim.new(0, 5), PaddingRight = UDim.new(0, 5)}, pointBadge)
function HUD.SetPoints(n)
	pointBadge.Visible = (n or 0) > 0
	pointBadge.Text = tostring(n or 0)
end
-- NPC derrotado: la experiencia ganada, debajo de tus barras (si caen varios seguidos, se suma)
local killLabel = make("TextLabel", {Name = "Derrotado", Position = UDim2.new(0, 424, 0, 62), Size = UDim2.new(0, 300, 0, 30), BackgroundTransparency = 1, Text = "", FontFace = TITLE,
	TextSize = 24, TextColor3 = JADE2, TextXAlignment = Enum.TextXAlignment.Left, TextTransparency = 1}, status)
local killStroke = make("UIStroke", {Color = INK, Thickness = 1.125, Transparency = 1}, killLabel)
local killId, killSum = 0, 0
function HUD.Kill(name, xp)
	killId = killId + 1
	local my = killId
	killSum = killSum + xp
	killLabel.Text = string.format("+%d EXP  %s", killSum, name)
	killLabel.TextTransparency, killStroke.Transparency = 0, 0
	killLabel.TextSize = 24
	TW(killLabel, {TextSize = 20}, 0.2, Enum.EasingStyle.Back)
	task.delay(2.5, function()
		if my ~= killId then return end
		killSum = 0
		TW(killLabel, {TextTransparency = 1}, 0.4)
		TW(killStroke, {Transparency = 1}, 0.4)
	end)
end

-- ═════════ Choque de poderes ═════════
local clash = make("Frame", {Name = "Choque", AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0.1, 0),
	Size = UDim2.new(0, 620, 0, 330), BackgroundTransparency = 1, Visible = false}, gui)
local clashScale = make("UIScale", {Scale = 1}, clash)
local function clashText(props, thick)
	local base = {BackgroundTransparency = 1, Text = "", FontFace = TITLE, TextColor3 = C.text}
	for k, v in pairs(props) do base[k] = v end
	local l = make("TextLabel", base, clash)
	make("UIStroke", {Color = INK, Thickness = thick or 2.5}, l)
	return l
end
local clashTitle = clashText({Size = UDim2.new(1, 0, 0, 52), Text = "¡CHOQUE DE PODERES!", TextSize = 40}, 1.2)
local clashYo = clashText({RichText = true, Position = UDim2.new(0, 8, 0, 56), Size = UDim2.new(0.5, -8, 0, 26), Text = "TÚ", TextSize = 24, TextXAlignment = Enum.TextXAlignment.Left})
local clashRival = clashText({RichText = true, Position = UDim2.new(0.5, 0, 0, 56), Size = UDim2.new(0.5, -8, 0, 26), TextSize = 24, TextXAlignment = Enum.TextXAlignment.Right})
local clashBar = make("Frame", {Position = UDim2.new(0, 0, 0, 86), Size = UDim2.new(1, 0, 0, 30), BackgroundColor3 = Color3.new(1, 1, 1), BorderSizePixel = 0, ClipsDescendants = false}, clash)
clashBar.BackgroundTransparency = 1
-- las dos energías empujándose: la tuya azul por la izquierda, la del rival violeta por la derecha
local function franjaChoque(fila, props, parent)
	local i = Tinta.img(Tinta.ENERGIA, Color3.new(1, 1, 1), {Size = UDim2.new(1, 0, 0, 26)}, nil)
	Tinta.fila(i, fila)
	for k, v in pairs(props) do i[k] = v end
	i.Parent = parent
	return i
end
franjaChoque("siluetavida", {ImageColor3 = Tinta.INK, ImageTransparency = 0.15, Size = UDim2.new(1, 12, 0, 34), ZIndex = 0}, clashBar)
local tiraRival = franjaChoque("choquerival", {ZIndex = 1, Image = "rbxassetid://102561496775638"}, clashBar) -- dibujo neutro: toma el color del ataque
local clashMine = make("Frame", {AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.fromScale(0, 0.5), Size = UDim2.new(0.5, 0, 0, 26), BackgroundTransparency = 1, ClipsDescendants = true, ZIndex = 2}, clashBar)
local tiraMia = franjaChoque("choquemio", {Image = "rbxassetid://102561496775638", AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.fromScale(0, 0.5), Size = UDim2.new(0, 620, 0, 26)}, clashMine)
local clashChispa = make("ImageLabel", {AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(90, 90), BackgroundTransparency = 1, Image = require(script.Parent.Utils).GLOW or "", ZIndex = 3}, clashBar)
local clashKnob = Tinta.img(Tinta.PLANO, C.text, {Size = UDim2.fromOffset(4, 40), Rotation = 14, ZIndex = 4}, clashBar)
local clashTime = make("Frame", {AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 124), Size = UDim2.new(0.5, 0, 0, 5), BackgroundColor3 = C.gold, BorderSizePixel = 0}, clash)
local clashHint = clashText({Position = UDim2.new(0, 0, 0, 134), Size = UDim2.new(1, 0, 0, 24), TextSize = 21}, 2)
-- el aviso ¡AHORA!: un aro que se cierra alrededor del botón
local prompt = make("TextButton", {Name = "Ahora", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0, 246), Size = UDim2.new(0, 118, 0, 118), BackgroundColor3 = Color3.fromRGB(190, 32, 40),
	AutoButtonColor = false, Text = "", Visible = false}, clash)
prompt.BackgroundTransparency = 1
Tinta.img(Tinta.DISCO, Tinta.JADE, {ImageTransparency = 0.15, ZIndex = 0}, prompt)
local promptText = make("TextLabel", {AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.new(1.5, 0, 0, 74), BackgroundTransparency = 1, RichText = true, FontFace = TITLE, TextSize = 32, TextColor3 = C.text, Rotation = 0}, prompt)
make("UIStroke", {Color = INK, Thickness = 1.35}, promptText)
local promptRing = make("Frame", {AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(2, 2), BackgroundTransparency = 1}, prompt)
make("UICorner", {CornerRadius = UDim.new(0.5, 0)}, promptRing)
make("UIStroke", {Color = C.text, Thickness = 2}, promptRing)
local clashResult = clashText({AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0, 246), Size = UDim2.new(1, 0, 0, 60), TextSize = 46, Visible = false}, 4)

local promptId, resultId, promptLost = 0, 0, false
prompt.InputBegan:Connect(function(input)
	if (input.UserInputType == Enum.UserInputType.Touch or input.UserInputType == Enum.UserInputType.MouseButton1) and HUD.onSurge then HUD.onSurge() end
end)
local function surgeKey()
	return (Controls.device == "touch" and "¡TÓCAME!") or (Controls.device == "gamepad" and "BOTÓN A") or "ESPACIO"
end

-- datos = {mio, suyo = habilidad de cada uno; colMio, colSuyo = color de su rayo}
local function limpio(t) return (tostring(t):gsub("[<>&\"']", "")) end
function HUD.ClashShow(rival, dur, datos)
	datos = datos or {}
	tiraMia.ImageColor3 = (datos.colMio or Color3.fromRGB(60, 160, 255)):Lerp(Color3.new(1, 1, 1), 0.12)
	tiraRival.ImageColor3 = (datos.colSuyo or Color3.fromRGB(150, 80, 255)):Lerp(Color3.new(1, 1, 1), 0.12)
	local mio, suyo = datos.mio and datos.mio.name or "", datos.suyo and datos.suyo.name or ""
	clashYo.Text = Tinta.mayus(limpio(mio)) .. ' <font size="15">TÚ</font>'
	clash.Visible, prompt.Visible, clashResult.Visible, clashHint.Visible = true, false, false, true
	if HUD.onChoque then HUD.onChoque(true) end
	status.Visible, actions.Visible = false, false -- durante el choque solo se ve el choque
	promptLost = false
	clashRival.Text = '<font size="15">' .. Tinta.mayus(limpio(rival or "Rival")) .. "</font> " .. Tinta.mayus(limpio(suyo))
	clashHint.Text = (Controls.device == "touch") and "¡Toca la pantalla sin parar!  Y toca el círculo cuando salga" or ((Controls.device == "gamepad") and "¡Machaca los botones!  Y pulsa A cuando salga ¡AHORA!" or "¡Machaca CLIC o cualquier tecla!  Y pulsa ESPACIO cuando salga ¡AHORA!")
	clashTitle.TextSize = 54
	TW(clashTitle, {TextSize = 40}, 0.3, Enum.EasingStyle.Back)
	clashTime.Size = UDim2.new(0.5, 0, 0, 5)
	TW(clashTime, {Size = UDim2.new(0, 0, 0, 5)}, dur or CFG.CLASH_DURATION, Enum.EasingStyle.Linear)
	HUD.ClashSet(0.5)
end
-- mine: 0..1 = cuánto terreno llevas ganado
function HUD.ClashSet(mine)
	mine = math.clamp(mine, 0, 1)
	TW(clashMine, {Size = UDim2.new(math.max(mine, 0.03), 0, 0, 26)}, 0.1)
	TW(clashKnob, {Position = UDim2.new(mine, 0, 0.5, 0)}, 0.1)
	TW(clashChispa, {Position = UDim2.new(mine, 0, 0.5, 0)}, 0.1)
end
function HUD.ClashPulse() -- pequeño golpe visual en cada pulsación
	clashKnob.Size = UDim2.fromOffset(8, 54)
	TW(clashKnob, {Size = UDim2.fromOffset(4, 40)}, 0.16)
	clashChispa.Size = UDim2.fromOffset(170, 130)
	TW(clashChispa, {Size = UDim2.fromOffset(90, 90)}, 0.2)
end
function HUD.ClashPrompt(time)
	if promptLost then promptLost = false return end -- se adelantó: este aviso no cuenta para él
	promptId = promptId + 1
	local my = promptId
	clashResult.Visible, prompt.Visible, clashHint.Visible = false, true, false -- el aro pasa por encima de la frase
	promptText.Text = '¡AHORA!\n<font size="22">' .. surgeKey() .. "</font>"
	prompt.Size = UDim2.new(0, 60, 0, 60)
	TW(prompt, {Size = UDim2.new(0, 118, 0, 118)}, 0.12, Enum.EasingStyle.Back)
	promptRing.Size = UDim2.fromScale(2, 2)
	TW(promptRing, {Size = UDim2.fromScale(1, 1)}, time, Enum.EasingStyle.Linear)
	task.delay(time + 0.05, function() if my == promptId then prompt.Visible, clashHint.Visible = false, true end end)
end
local RESULTS = {hit = {"¡EMPUJÓN!", C.gold}, rival = {"¡EL RIVAL EMPUJA!", C.text}, early = {"MUY PRONTO…", C.red}}
function HUD.ClashResult(kind)
	local r = RESULTS[kind]
	if not r then return end
	if kind == "hit" then prompt.Visible = false end
	if kind == "early" then promptLost = true end
	if kind == "rival" and prompt.Visible then return end -- que no tape el aviso mientras aún puedes responder
	resultId = resultId + 1
	local my = resultId
	clashResult.Text, clashResult.TextColor3, clashResult.Visible = r[1], r[2], true
	clashResult.TextSize = 70
	TW(clashResult, {TextSize = 46}, 0.15, Enum.EasingStyle.Back)
	task.delay(0.8, function() if my == resultId then clashResult.Visible = false end end)
end
function HUD.ClashHide()
	promptId = promptId + 1
	clash.Visible = false
	task.delay(1.45, function() -- vuelve cuando termina la toma de la explosión
		if clash.Visible then return end
		status.Visible, actions.Visible = true, touchLayout
		if HUD.onChoque then HUD.onChoque(false) end
	end)
end

-- ═════════ Números de daño ═════════
local liveNumbers = 0
function HUD.DamageNumber(pos, amount)
	if typeof(pos) ~= "Vector3" or type(amount) ~= "number" or liveNumbers > 40 then return end
	liveNumbers = liveNumbers + 1
	local anchor = Instance.new("Part")
	anchor.Anchored, anchor.CanCollide, anchor.CanQuery, anchor.CanTouch = true, false, false, false
	anchor.Transparency = 1
	anchor.Size = Vector3.new(0.2, 0.2, 0.2)
	anchor.Position = pos + Vector3.new((math.random() - 0.5) * 3, 1.5 + math.random(), (math.random() - 0.5) * 3)
	anchor.Parent = workspace
	local big = math.clamp(amount / 80, 0, 1)
	local lado = math.random() < 0.5 and -1 or 1
	local bb = make("BillboardGui", {Size = UDim2.fromOffset(190, 95), AlwaysOnTop = true, MaxDistance = 400, LightInfluence = 0}, anchor)
	local label = make("TextLabel", {Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, ZIndex = 2,
		Text = tostring(math.max(1, math.floor(amount + 0.5))), FontFace = TITLE, TextSize = 22 + 18 * big,
		TextColor3 = C.text:Lerp(C.gold, big)}, bb)
	local salto = make("UIScale", {Scale = 0.4}, label)
	local st = make("UIStroke", {Color = Tinta.INK, Thickness = 1, Transparency = 0.35}, label)
	-- salta hacia un lado, frena y cae un poco: nada de subir en línea recta
	TW(salto, {Scale = 1}, 0.22, Enum.EasingStyle.Back)
	TW(bb, {StudsOffset = Vector3.new(lado * (1 + big), 2.6 + 1.6 * big, 0)}, 0.32, Enum.EasingStyle.Quint)
	task.delay(0.34, function() TW(bb, {StudsOffset = Vector3.new(lado * (1.7 + big), 1.6 + big, 0)}, 0.6, Enum.EasingStyle.Quad, Enum.EasingDirection.In) end)
	task.delay(0.55, function()
		TW(label, {TextTransparency = 1}, 0.35)
		TW(st, {Transparency = 1}, 0.35)
	end)
	task.delay(0.95, function()
		liveNumbers = liveNumbers - 1
		anchor:Destroy()
	end)
end

-- ═════════ Ajuste a la pantalla ═════════
fit = function()
	local s = screenScale()
	local k = Tinta.escalaPanel()
	kiScale.Scale, actScale.Scale, clashScale.Scale = k * 0.92, s * prefScale, s
	placeStatus()
	placeActions()
	xpText.TextSize = math.clamp(11 / k, 14, 19) -- en el celular todo encoge: la frase se compensa para poder leerla
end
fit()
-- los controles táctiles de Roblox pueden aparecer después que este HUD
task.spawn(function()
	local touchGui = pGui:WaitForChild("TouchGui", 30)
	local frame = touchGui and touchGui:WaitForChild("TouchControlFrame", 10)
	local jump = frame and frame:WaitForChild("JumpButton", 10)
	if not jump then return end
	jump:GetPropertyChangedSignal("AbsolutePosition"):Connect(placeActions)
	placeActions()
end)
task.spawn(function()
	local cam = workspace.CurrentCamera
	if cam then cam:GetPropertyChangedSignal("ViewportSize"):Connect(fit) end
end)

return HUD
