--[[
====================================================
Kamehameha / HUD.lua  (ModuleScript)
====================================================
Interfaz de combate que no es el menú:
  - barra de KI (lee el atributo "Ki" del jugador),
  - botones de acción: cargar ki [C], volar [V], transformarse [G]
    (sirven con ratón y con el dedo: son la forma de usarlos en móvil),
  - avisos cortos (HUD.Toast),
  - forcejeo del choque de haces (HUD.ClashShow / ClashSet / ClashHide),
  - números de daño flotantes (HUD.DamageNumber).
Solo presenta: la lógica vive en Combat.lua.
]]

local Players          = game:GetService("Players")
local TweenService     = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local Debris           = game:GetService("Debris")

local CFG = require(script.Parent.Config)
local Controls = require(script.Parent.Controls)
local player = Players.LocalPlayer

local HUD = {}
HUD.onKi  = nil -- function(bool)  mantener / soltar el botón de ki
HUD.onFly = nil -- function()
HUD.onSSJ = nil -- function()
HUD.onAttack = nil -- function()      golpe básico (botón táctil)
HUD.onGuard  = nil -- function(bool)  guardia (botón táctil, mantener)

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
	panel = Color3.fromRGB(14, 20, 40), card = Color3.fromRGB(22, 31, 58), text = Color3.new(1, 1, 1),
	dim = Color3.fromRGB(150, 168, 205), cyan = Color3.fromRGB(90, 240, 255), gold = CFG.GOLD or Color3.fromRGB(255, 221, 80),
	red = Color3.fromRGB(255, 120, 110),
}

local pGui = player:WaitForChild("PlayerGui")
local oldHud = pGui:FindFirstChild("KamehamehaHUD")
if oldHud then oldHud:Destroy() end

local gui = make("ScreenGui", {Name = "KamehamehaHUD", ResetOnSpawn = false, DisplayOrder = 9, IgnoreGuiInset = true},
	pGui)

-- escala todo en pantallas chicas (móvil)
local function screenScale()
	local cam = workspace.CurrentCamera
	local vp = cam and cam.ViewportSize or Vector2.new(1280, 720)
	return math.clamp(math.min(vp.X / 900, vp.Y / 560), 0.55, 1)
end

-- ═════════ Barra de ki (sobre la barra de habilidades) ═════════
local kiHolder = make("Frame", {AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, 0),
	Size = UDim2.new(0, 340, 0, 124), BackgroundTransparency = 1}, gui)
local kiScale = make("UIScale", {Scale = 1}, kiHolder)
local kiFrame = make("Frame", {AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 0),
	Size = UDim2.new(0, 328, 0, 16), BackgroundColor3 = Color3.fromRGB(10, 14, 28), BorderSizePixel = 0}, kiHolder)
make("UICorner", {CornerRadius = UDim.new(0, 8)}, kiFrame)
local kiStroke = make("UIStroke", {Color = C.gold, Thickness = 1.5, Transparency = 0.35}, kiFrame)
local kiFill = make("Frame", {Size = UDim2.new(1, 0, 1, 0), BackgroundColor3 = C.gold, BorderSizePixel = 0}, kiFrame)
make("UICorner", {CornerRadius = UDim.new(0, 8)}, kiFill)
make("UIGradient", {Color = ColorSequence.new(Color3.fromRGB(255, 170, 40), Color3.fromRGB(255, 245, 150))}, kiFill)
local kiLabel = make("TextLabel", {Size = UDim2.new(1, 0, 1, 0), BackgroundTransparency = 1, Text = "KI",
	Font = Enum.Font.GothamBold, TextSize = 12, TextColor3 = C.text, ZIndex = 3}, kiFrame)
make("UIStroke", {Color = Color3.new(0, 0, 0), Thickness = 1, Transparency = 0.4}, kiLabel)

local function paintKi()
	local ki = player:GetAttribute("Ki") or CFG.KI_MAX
	local f = math.clamp(ki / CFG.KI_MAX, 0, 1)
	TW(kiFill, {Size = UDim2.new(f, 0, 1, 0)}, 0.15)
	kiLabel.Text = string.format("KI  %d", math.floor(ki + 0.5))
	kiStroke.Color = (f < 0.15) and C.red or C.gold
end
player:GetAttributeChangedSignal("Ki"):Connect(paintKi)
paintKi()

-- ═════════ Botones de acción (derecha) ═════════
local actions = make("Frame", {AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -12, 0.5, 0),
	Size = UDim2.new(0, 70, 0, 470), BackgroundTransparency = 1}, gui)
local actScale = make("UIScale", {Scale = 1}, actions)
make("UIListLayout", {Padding = UDim.new(0, 10), SortOrder = Enum.SortOrder.LayoutOrder,
	HorizontalAlignment = Enum.HorizontalAlignment.Right, VerticalAlignment = Enum.VerticalAlignment.Center}, actions)

local buttons = {}
local function actionButton(order, id, title, key, color)
	local b = make("TextButton", {Name = id, LayoutOrder = order, Size = UDim2.new(0, 70, 0, 70), BackgroundColor3 = C.card,
		AutoButtonColor = false, Text = ""}, actions)
	make("UICorner", {CornerRadius = UDim.new(0, 14)}, b)
	local st = make("UIStroke", {Color = color, Thickness = 2, Transparency = 0.45, ApplyStrokeMode = Enum.ApplyStrokeMode.Border}, b)
	local titleLabel = make("TextLabel", {Name = "Title", Position = UDim2.new(0, 4, 0, 12), Size = UDim2.new(1, -8, 0, 26), BackgroundTransparency = 1, Text = title,
		Font = Enum.Font.GothamBlack, TextSize = 15, TextScaled = true, TextColor3 = color}, b)
	make("UITextSizeConstraint", {MaxTextSize = 15, MinTextSize = 8}, titleLabel)
	local keyLabel = make("TextLabel", {Position = UDim2.new(0, 0, 0, 40), Size = UDim2.new(1, 0, 0, 18), BackgroundTransparency = 1, Text = "[" .. key .. "]",
		Font = Enum.Font.GothamMedium, TextSize = 12, TextColor3 = C.dim}, b)
	buttons[id] = {button = b, stroke = st, color = color, keyLabel = keyLabel}
	return b
end
local kiBtn  = actionButton(1, "ki",  "KI",    "C", C.gold)
local flyBtn = actionButton(2, "fly", "VOLAR", "V", C.cyan)
local ssjBtn = actionButton(3, "ssj", "SSJ",   "G", Color3.fromRGB(255, 200, 60))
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

-- Solo en pantalla táctil: golpe básico (toque) y guardia (mantener)
local atkBtn = actionButton(5, "atk", "GOLPE", "", Color3.fromRGB(255, 140, 110))
local guardBtn = actionButton(6, "guard", "GUARDIA", "", Color3.fromRGB(120, 200, 255))
atkBtn.Visible, guardBtn.Visible = false, false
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

-- Texto de la tecla / botón bajo cada botón de acción ("" en táctil: se oculta)
function HUD.SetKeyLabel(id, text)
	local b = buttons[id]
	if b then b.keyLabel.Text = (text and text ~= "") and ("[" .. text .. "]") or "" end
end

HUD.SetKeyLabel("atk", "")
HUD.SetKeyLabel("guard", "")
HUD.SetKeyLabel("mod", "")

local prefScale = 1
local fit
-- prefs: tamaño, transparencia y posición libre (ax, ay). showMod: botón COMBO. touch: golpe y guardia.
function HUD.ApplyPrefs(prefs, showMod, touch)
	prefScale = prefs.scale or 1
	for _, b in pairs(buttons) do b.button.BackgroundTransparency = prefs.alpha or 0 end
	modBtn.Visible = showMod == true
	atkBtn.Visible, guardBtn.Visible = touch == true, touch == true
	if prefs.ax and prefs.ay then
		actions.AnchorPoint, actions.Position = Vector2.new(0.5, 0.5), UDim2.fromScale(prefs.ax, prefs.ay)
	else
		actions.AnchorPoint, actions.Position = Vector2.new(1, 0.5), UDim2.new(1, -12, 0.5, 0)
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
		BackgroundTransparency = 1, Text = "Arrastra los bloques a donde quieras y pulsa LISTO", Font = Enum.Font.GothamBold, TextSize = 18,
		TextColor3 = C.text}, editGui)
	local centers = {}
	local dragging -- {handle, frame, key, startInput, startCenter}
	local function handleFor(frame, key, title)
		local size, pos = frame.AbsoluteSize, frame.AbsolutePosition
		centers[key] = pos + size / 2
		local h = make("TextButton", {Name = title, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(centers[key].X, centers[key].Y),
			Size = UDim2.fromOffset(size.X + 12, size.Y + 12), BackgroundColor3 = C.cyan, BackgroundTransparency = 0.7, AutoButtonColor = false,
			Text = title, Font = Enum.Font.GothamBold, TextSize = 13, TextColor3 = C.text}, editGui)
		make("UICorner", {CornerRadius = UDim.new(0, 12)}, h)
		make("UIStroke", {Color = C.cyan, Thickness = 2, ApplyStrokeMode = Enum.ApplyStrokeMode.Border}, h)
		h.InputBegan:Connect(function(input)
			if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
				dragging = {handle = h, frame = frame, key = key, startInput = input.Position, startCenter = centers[key]}
			end
		end)
	end
	handleFor(hotbar, "h", "BARRA")
	handleFor(actions, "a", "ACCIONES")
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
			p.ax, p.ay = centers.a.X / vp.X, centers.a.Y / vp.Y
		else
			p.hx, p.hy, p.ax, p.ay = nil, nil, nil, nil
		end
		editGui:Destroy()
		editGui = nil
		Controls.setPrefs(p) -- guarda y recoloca todo
	end
	local function bigButton(x, name, text, color, fn)
		local b = make("TextButton", {Name = name, AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, x, 0.12, 36), Size = UDim2.new(0, 190, 0, 38),
			BackgroundColor3 = C.panel, AutoButtonColor = false, Text = text, Font = Enum.Font.GothamBold, TextSize = 15, TextColor3 = color}, editGui)
		make("UICorner", {CornerRadius = UDim.new(0, 10)}, b)
		make("UIStroke", {Color = color, Thickness = 2, ApplyStrokeMode = Enum.ApplyStrokeMode.Border}, b)
		b.Activated:Connect(fn)
	end
	bigButton(-100, "Listo", "LISTO", Color3.fromRGB(120, 255, 170), function() close(true) end)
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
flyBtn.Activated:Connect(function() if HUD.onFly then HUD.onFly() end end)
ssjBtn.Activated:Connect(function() if HUD.onSSJ then HUD.onSSJ() end end)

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
	TW(b.button, {BackgroundColor3 = on and b.color:Lerp(Color3.new(0, 0, 0), 0.55) or C.card}, 0.15)
	if id == "mod" and not on then Controls.setTouchModifier(false) end
	b.stroke.Transparency = on and 0 or 0.45
	b.stroke.Thickness = on and 3 or 2
end

-- ═════════ Aviso corto ═════════
local toast = make("TextLabel", {AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0.16, 0),
	Size = UDim2.new(0, 560, 0, 30), BackgroundTransparency = 1, Text = "", Font = Enum.Font.GothamBold, TextSize = 20,
	TextColor3 = C.text, TextTransparency = 1}, gui)
local toastStroke = make("UIStroke", {Color = Color3.new(0, 0, 0), Thickness = 2, Transparency = 1}, toast)
local toastId, lastToast, lastToastT = 0, "", 0
function HUD.Toast(text, color)
	if text == lastToast and os.clock() - lastToastT < 1 then return end -- no repetir el mismo aviso sin parar
	lastToast, lastToastT = text, os.clock()
	toastId = toastId + 1
	local my = toastId
	toast.Text = text
	toast.TextColor3 = color or C.text
	toast.TextTransparency, toastStroke.Transparency = 0, 0.2
	task.delay(1.6, function()
		if my == toastId then
			TW(toast, {TextTransparency = 1}, 0.35)
			TW(toastStroke, {Transparency = 1}, 0.35)
		end
	end)
end

-- ═════════ Combo reconocido ═════════
local combo = make("TextLabel", {AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0.3, 0),
	Size = UDim2.new(0, 560, 0, 26), BackgroundTransparency = 1, Text = "", Font = Enum.Font.GothamBlack, TextSize = 22,
	TextColor3 = C.gold, TextTransparency = 1}, gui)
local comboStroke = make("UIStroke", {Color = Color3.new(0, 0, 0), Thickness = 2, Transparency = 1}, combo)
local comboId = 0
function HUD.Combo(name)
	comboId = comboId + 1
	local my = comboId
	combo.Text = "COMBO  ·  " .. name
	combo.TextTransparency, comboStroke.Transparency = 0, 0.2
	combo.TextSize = 30
	TW(combo, {TextSize = 22}, 0.18)
	task.delay(0.9, function()
		if my == comboId then
			TW(combo, {TextTransparency = 1}, 0.3)
			TW(comboStroke, {Transparency = 1}, 0.3)
		end
	end)
end

-- ═════════ Nivel y experiencia (bajo la barra de ki) ═════════
local levelLabel = make("TextLabel", {AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 6, 0, -2), Size = UDim2.new(0, 120, 0, 14),
	BackgroundTransparency = 1, Text = "", Font = Enum.Font.GothamBold, TextSize = 12, TextColor3 = C.cyan,
	TextXAlignment = Enum.TextXAlignment.Left}, kiHolder)
make("UIStroke", {Color = Color3.new(0, 0, 0), Thickness = 1, Transparency = 0.4}, levelLabel)
local xpBg = make("Frame", {AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 18), Size = UDim2.new(0, 328, 0, 3),
	BackgroundColor3 = Color3.fromRGB(10, 14, 28), BorderSizePixel = 0, Visible = false}, kiHolder)
local xpFill = make("Frame", {Size = UDim2.new(0, 0, 1, 0), BackgroundColor3 = C.cyan, BorderSizePixel = 0}, xpBg)
function HUD.SetLevel(level, frac)
	levelLabel.Text = "NIVEL " .. tostring(level)
	xpBg.Visible = true
	TW(xpFill, {Size = UDim2.new(math.clamp(frac or 0, 0, 1), 0, 1, 0)}, 0.3)
end

-- ═════════ Choque de haces: forcejeo ═════════
local clash = make("Frame", {AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0.22, 0),
	Size = UDim2.new(0, 460, 0, 96), BackgroundTransparency = 1, Visible = false}, gui)
local clashScale = make("UIScale", {Scale = 1}, clash)
local clashTitle = make("TextLabel", {Size = UDim2.new(1, 0, 0, 40), BackgroundTransparency = 1, Text = "¡CHOQUE DE HACES!",
	Font = Enum.Font.GothamBlack, TextSize = 32, TextColor3 = C.text}, clash)
make("UIStroke", {Color = Color3.fromRGB(20, 110, 255), Thickness = 3}, clashTitle)
local clashHint = make("TextLabel", {Position = UDim2.new(0, 0, 0, 40), Size = UDim2.new(1, 0, 0, 20), BackgroundTransparency = 1,
	Text = "", Font = Enum.Font.GothamBold, TextSize = 15, TextColor3 = C.gold}, clash)
local clashBar = make("Frame", {Position = UDim2.new(0, 0, 0, 68), Size = UDim2.new(1, 0, 0, 18),
	BackgroundColor3 = Color3.fromRGB(150, 70, 255), BorderSizePixel = 0}, clash) -- fondo = el rival
make("UICorner", {CornerRadius = UDim.new(0, 9)}, clashBar)
make("UIStroke", {Color = C.text, Thickness = 2, Transparency = 0.2}, clashBar)
local clashMine = make("Frame", {Size = UDim2.new(0.5, 0, 1, 0), BackgroundColor3 = C.cyan, BorderSizePixel = 0}, clashBar)
make("UICorner", {CornerRadius = UDim.new(0, 9)}, clashMine)
local clashKnob = make("Frame", {AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0.5, 0),
	Size = UDim2.new(0, 26, 0, 26), BackgroundColor3 = C.text, BorderSizePixel = 0, ZIndex = 3}, clashBar)
make("UICorner", {CornerRadius = UDim.new(1, 0)}, clashKnob)

function HUD.ClashShow()
	clash.Visible = true
	clashHint.Text = (Controls.device == "touch") and "¡TOCA LA PANTALLA sin parar!" or ((Controls.device == "gamepad") and "¡MACHACA cualquier botón!" or "¡MACHACA cualquier tecla o CLIC!")
	HUD.ClashSet(0.5)
end
-- mine: 0..1 = cuánto terreno llevas ganado
function HUD.ClashSet(mine)
	mine = math.clamp(mine, 0, 1)
	TW(clashMine, {Size = UDim2.new(mine, 0, 1, 0)}, 0.1)
	TW(clashKnob, {Position = UDim2.new(mine, 0, 0.5, 0)}, 0.1)
end
function HUD.ClashPulse() -- pequeño golpe visual en cada pulsación
	clashKnob.Size = UDim2.new(0, 34, 0, 34)
	TW(clashKnob, {Size = UDim2.new(0, 26, 0, 26)}, 0.12)
end
function HUD.ClashHide()
	clash.Visible = false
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
	local bb = make("BillboardGui", {Size = UDim2.new(0, 130, 0, 46), AlwaysOnTop = true, MaxDistance = 400,
		StudsOffset = Vector3.new(0, 0, 0), LightInfluence = 0}, anchor)
	local label = make("TextLabel", {Size = UDim2.new(1, 0, 1, 0), BackgroundTransparency = 1,
		Text = tostring(math.max(1, math.floor(amount + 0.5))), Font = Enum.Font.GothamBlack, TextSize = 18 + 20 * big,
		TextColor3 = Color3.new(1, 1, 1):Lerp(Color3.fromRGB(255, 90, 40), big)}, bb)
	local st = make("UIStroke", {Color = Color3.new(0, 0, 0), Thickness = 2}, label)
	TW(bb, {StudsOffset = Vector3.new(0, 4 + 2 * big, 0)}, 0.9, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
	task.delay(0.5, function()
		TW(label, {TextTransparency = 1}, 0.4)
		TW(st, {Transparency = 1}, 0.4)
	end)
	task.delay(0.95, function()
		liveNumbers = liveNumbers - 1
		anchor:Destroy()
	end)
end

-- ═════════ Ajuste a la pantalla ═════════
fit = function()
	local s = screenScale()
	kiScale.Scale, actScale.Scale, clashScale.Scale = s, s * prefScale, s
end
fit()
task.spawn(function()
	local cam = workspace.CurrentCamera
	if cam then cam:GetPropertyChangedSignal("ViewportSize"):Connect(fit) end
end)

return HUD
