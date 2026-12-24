--[[
====================================================
Kamehameha / Menu.lua  (ModuleScript)
====================================================
Menú de habilidades con PESTAÑAS por categoría + barra de acceso rápido.

  • Botón "HABILIDADES [M]" (o tecla M) abre/cierra el panel.
  • Pestañas: Ki | Evasivas | Ultimates | Transformaciones | Power Ups
    (salen de Abilities.categories; cada habilidad lleva su `category`).
  • Al elegir una técnica ves cómo se usa, sus datos y sus niveles de
    carga, y abajo la equipas:
        - técnicas normales  -> en Q, E, R o F (si la tecla está ocupada,
          las dos se intercambian);
        - transformaciones   -> solo en su ranura propia [G].
  • Barra inferior: una ranura por tecla, con su habilidad, la carga en
    vivo y el enfriamiento. Se puede mantener con ratón o con el dedo.
  • En pantallas chicas (móvil) la barra y el panel se encogen solos.

Main / Combat usan:
    Menu.getAbilityForKeyCode(keyCode)  -> id o nil   (solo Q/E/R/F)
    Menu.bindings                        tabla [tecla] = id  (incluye "G")
    Menu.onPress(id) / Menu.onRelease(id)   (clic en la barra)
    Menu.locked = true   bloquea cambiar el equipo (mientras se usa una habilidad)
    Menu.SetCooldown(id, restante, total) / Menu.SetCharge(id, 0..1 | nil) / Menu.Ready(id)
    Menu.onBindingsChanged(bindings)
]]

local Players          = game:GetService("Players")
local UserInputService = game:GetService("UserInputService")
local TweenService     = game:GetService("TweenService")
local Lighting         = game:GetService("Lighting")

local player = Players.LocalPlayer

local Abilities = require(script.Parent.Abilities)
local UI        = require(script.Parent.UI)
local HUD       = require(script.Parent.HUD)
local Controls  = require(script.Parent.Controls)
local CFG       = require(script.Parent.Config)
local Skills    = require(game:GetService("ReplicatedStorage"):WaitForChild("SkillsConfig"))
local GuiService = game:GetService("GuiService")

local Menu = {}
Menu.onPress   = nil
Menu.onRelease = nil
Menu.onBindingsChanged = nil
Menu.isOpen    = false
Menu.locked    = false
Menu.activeCharge = nil
Menu.screenScale = 1

local TRANSFORM_SLOT = Abilities.transformSlotId or "Transform" -- ranura lógica (clave en bindings)

-- Texto de la tecla / botón de una ranura en el dispositivo actual.
-- En pantalla táctil (o sin tecla asignada) se muestra el número de ranura.
local function keyText(slot)
	local l = Controls.label(slot)
	if l ~= "" then return l end
	if slot == TRANSFORM_SLOT then return "TR" end
	return tostring(Skills.slotIndex[slot] or "?")
end
local function TKEY() return keyText(TRANSFORM_SLOT) end
local TRANSFORM_CAT = "transformaciones"

-- Equipo actual: [ranura lógica] = id de habilidad  ("Slot1".."Slot8", "Transform")
local bindings = {}
for k, v in pairs(Abilities.defaultBindings) do bindings[k] = v end
Menu.bindings = bindings

local ES, ED = Enum.EasingStyle, Enum.EasingDirection
local function TW(obj, props, t, sty, dir)
	local tw = TweenService:Create(obj, TweenInfo.new(t or 0.2, sty or ES.Quad, dir or ED.Out), props)
	tw:Play()
	return tw
end

local C = {
	panel       = Color3.fromRGB(14, 20, 40),
	card        = Color3.fromRGB(22, 31, 58),
	cardHover   = Color3.fromRGB(32, 46, 84),
	text        = Color3.new(1, 1, 1),
	dim         = Color3.fromRGB(150, 168, 205),
	cyan        = Color3.fromRGB(90, 240, 255),
	empty       = Color3.fromRGB(60, 72, 104),
	good        = Color3.fromRGB(120, 255, 170),
	warn        = Color3.fromRGB(255, 170, 120),
	tabInactive = Color3.fromRGB(26, 36, 64),
	equipped    = Color3.fromRGB(34, 86, 110),
}

local function make(class, props, parent)
	local o = Instance.new(class)
	for k, v in pairs(props) do o[k] = v end
	o.Parent = parent
	return o
end
local function corner(o, r) return make("UICorner", {CornerRadius = UDim.new(0, r)}, o) end
local function stroke(o, color, thick, transp)
	return make("UIStroke", {Color = color, Thickness = thick, Transparency = transp or 0,
		ApplyStrokeMode = Enum.ApplyStrokeMode.Border}, o)
end

-- Ícono de esfera de ki (3 círculos concéntricos) o "+" si la ranura está vacía
local function orbIcon(parent, scale, color)
	local holder = make("Frame", {
		AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0.5, 0),
		Size = UDim2.new(scale, 0, scale, 0), BackgroundTransparency = 1,
	}, parent)
	make("UIAspectRatioConstraint", {AspectRatio = 1}, holder)
	if not color then
		local ring = make("Frame", {Size = UDim2.new(1, 0, 1, 0), BackgroundColor3 = C.empty, BackgroundTransparency = 0.5}, holder)
		corner(ring, 100)
		make("TextLabel", {
			Size = UDim2.new(1, 0, 1, 0), BackgroundTransparency = 1, Text = "+",
			Font = Enum.Font.GothamBlack, TextScaled = true, TextColor3 = C.dim,
		}, ring)
		return holder
	end
	local glow = make("Frame", {Size = UDim2.new(1, 0, 1, 0), BackgroundColor3 = color, BackgroundTransparency = 0.65}, holder)
	corner(glow, 100)
	local mid = make("Frame", {AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0.5, 0),
		Size = UDim2.new(0.68, 0, 0.68, 0), BackgroundColor3 = color, BackgroundTransparency = 0.1}, holder)
	corner(mid, 100)
	local core = make("Frame", {AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0.5, 0),
		Size = UDim2.new(0.34, 0, 0.34, 0), BackgroundColor3 = Color3.new(1, 1, 1)}, holder)
	corner(core, 100)
	return holder
end

local function isTransformation(ab)
	return ab ~= nil and ab.category == TRANSFORM_CAT
end

-- ═════════════ ScreenGui ═════════════
local pGui = player:WaitForChild("PlayerGui")
local oldMenu = pGui:FindFirstChild("KamehamehaMenu")
if oldMenu then oldMenu:Destroy() end

local gui = make("ScreenGui", {
	Name = "KamehamehaMenu", ResetOnSpawn = false, DisplayOrder = 10, IgnoreGuiInset = true,
	-- Sibling: cada cosa se ordena dentro de su contenedor. Sin esto, los íconos quedaban
	-- tapados por el panel y las letras de la barra se dibujaban encima de él.
	ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
}, pGui)

if UI.HideLegacyCooldown then UI.HideLegacyCooldown() end

local cdState, chargeState = {}, {}
local slots = {}        -- [ranura] = {button, fill, cd, cdText, stroke, iconHolder, nameLabel}
local heldKey           -- tecla de la ranura mantenida con ratón / dedo
local selectedId
local refreshAll        -- se define más abajo
local categories = Abilities.categories or {{id = "todas", name = "Todas", color = C.cyan}}
local activeTab = categories[1].id

-- categoría de una habilidad (si no tiene, cae en la primera pestaña)
local function categoryOf(ab)
	for _, cat in ipairs(categories) do
		if cat.id == ab.category then return cat.id end
	end
	return categories[1].id
end

-- ═════════════ Barra inferior (ranuras Q, E, R, F) ═════════════
local nKeys = #Abilities.slotKeys
local hotbar = make("Frame", {
	Name = "Hotbar", AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -14),
	Size = UDim2.new(0, nKeys * 76 + (nKeys - 1) * 8, 0, 76), BackgroundTransparency = 1,
}, gui)
local hotbarScale = make("UIScale", {Scale = 1}, hotbar)
make("UIListLayout", {
	FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 8),
	HorizontalAlignment = Enum.HorizontalAlignment.Center, VerticalAlignment = Enum.VerticalAlignment.Center,
	SortOrder = Enum.SortOrder.LayoutOrder,
}, hotbar)

for i, key in ipairs(Abilities.slotKeys) do
	local btn = make("TextButton", {
		Name = key.name, Size = UDim2.new(0, 76, 0, 76), BackgroundColor3 = C.card,
		AutoButtonColor = false, Text = "", LayoutOrder = i,
	}, hotbar)
	corner(btn, 12)
	local st = stroke(btn, C.empty, 2, 0.3)
	local iconHolder = make("Frame", {Size = UDim2.new(1, 0, 1, -14), BackgroundTransparency = 1}, btn)
	local keyLabel = make("TextLabel", {
		Position = UDim2.new(0, 6, 0, 3), Size = UDim2.new(1, -8, 0, 16), BackgroundTransparency = 1,
		Text = key.name, Font = Enum.Font.GothamBold, TextSize = 14, TextColor3 = C.text,
		TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 8,
	}, btn)
	local nameLabel = make("TextLabel", {
		AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -2), Size = UDim2.new(1, -6, 0, 13),
		BackgroundTransparency = 1, Text = "", Font = Enum.Font.GothamMedium, TextSize = 10, TextColor3 = C.dim,
		TextTruncate = Enum.TextTruncate.AtEnd, ZIndex = 8,
	}, btn)
	local fill = make("Frame", {
		AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 0, 1, 0), Size = UDim2.new(1, 0, 0, 0),
		BackgroundColor3 = C.cyan, BackgroundTransparency = 0.55, BorderSizePixel = 0, ZIndex = 2,
	}, btn)
	corner(fill, 12)
	local cd = make("Frame", {
		AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 0, 1, 0), Size = UDim2.new(1, 0, 0, 0),
		BackgroundColor3 = Color3.new(0, 0, 0), BackgroundTransparency = 0.35, BorderSizePixel = 0, ZIndex = 5,
	}, btn)
	corner(cd, 12)
	local cdText = make("TextLabel", {
		Size = UDim2.new(1, 0, 1, 0), BackgroundTransparency = 1, Text = "", Font = Enum.Font.GothamBlack,
		TextSize = 18, TextColor3 = Color3.new(1, 1, 1), ZIndex = 6,
	}, btn)

	slots[key.id] = {button = btn, keyLabel = keyLabel, fill = fill, cd = cd, cdText = cdText, stroke = st, iconHolder = iconHolder, nameLabel = nameLabel}

	btn.InputBegan:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
			local id = bindings[key.id]
			if not id then return end
			heldKey = key.id
			TW(btn, {BackgroundColor3 = C.cardHover}, 0.1)
			if Menu.onPress then Menu.onPress(id, key.id) end
		end
	end)
end

UserInputService.InputEnded:Connect(function(input)
	if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
		if heldKey then
			local k = heldKey
			heldKey = nil
			if slots[k] then TW(slots[k].button, {BackgroundColor3 = C.card}, 0.15) end
			local id = bindings[k]
			if id and Menu.onRelease then Menu.onRelease(id, k) end
		end
	end
end)

-- Ki mínimo para empezar cada técnica (nombre del valor en KamehamehaConfig)
local KI_MIN = {kamehameha = "KI_KAME_MIN", genkidama = "KI_GENKI_MIN", kiblast = "KIBLAST_COST",
	instant_transmission = "TELEPORT_COST", afterimage = "AFTERIMAGE_COST", final_flash = "FF_KI_MIN",
	spirit_sword = "SWORD_COST", fly = "FLY_MIN_KI"}
local function lowKi(id)
	local k = KI_MIN[id]
	local need = (k and CFG[k]) or (Skills.skills[id] and Skills.skills[id].ki) or 0 -- genéricas: su coste está en SkillsConfig
	return (player:GetAttribute("Ki") or CFG.KI_MAX) < need
end

-- Pinta una ranura según su habilidad, carga, enfriamiento y si alcanza el ki
local function paintSlot(keyName)
	local s = slots[keyName]
	if not s then return end
	local id = bindings[keyName]
	local ab = id and Abilities.get(id)

	for _, ch in ipairs(s.iconHolder:GetChildren()) do ch:Destroy() end
	orbIcon(s.iconHolder, 0.6, ab and ab.color or nil)
	local low = id ~= nil and lowKi(id) -- sin ki: se avisa con texto, no solo con color
	s.nameLabel.Text = ab and (low and "Sin ki" or ab.name) or "Vacío"
	s.nameLabel.TextColor3 = ab and (low and C.warn or C.text) or C.dim
	local col = ab and ab.color or C.empty
	s.fill.BackgroundColor3 = col

	local ch = id and chargeState[id]
	s.fill.Size = UDim2.new(1, 0, ch and math.clamp(ch, 0, 1) or 0, 0)
	s.stroke.Color = (ch and ch >= 1) and Color3.new(1, 1, 0.7) or col
	s.stroke.Transparency = ab and (low and 0.65 or 0.15) or 0.5

	local cdv = id and cdState[id]
	if cdv and cdv.rem > 0.01 then
		s.cd.Size = UDim2.new(1, 0, math.clamp(cdv.rem / math.max(cdv.total, 0.01), 0, 1), 0)
		s.cdText.Text = string.format("%.1f", cdv.rem)
	else
		s.cd.Size = UDim2.new(1, 0, 0, 0)
		s.cdText.Text = ""
	end
end

local function keysFor(id)
	local list = {}
	for k, v in pairs(bindings) do
		if v == id then list[#list + 1] = k end
	end
	return list
end

-- ranura lógica -> tecla que se muestra (siempre la actual: los controles se pueden reasignar)
local slotLabel = setmetatable({}, {__index = function(_, slot) return keyText(slot) end})

local function labelsFor(id)
	local list = {}
	for _, slot in ipairs(keysFor(id)) do list[#list + 1] = slotLabel[slot] or slot end
	table.sort(list)
	return list
end

-- Habilidades desbloqueadas (las manda el servidor). nil = aún no llegaron: no se bloquea nada.
Menu.unlocked = nil
local function isLocked(id)
	return Menu.unlocked ~= nil and not Menu.unlocked[id]
end

function Menu.SetCooldown(id, remaining, total)
	cdState[id] = {rem = remaining, total = total}
	for _, k in ipairs(keysFor(id)) do paintSlot(k) end
end

function Menu.SetCharge(id, t)
	chargeState[id] = t
	for _, k in ipairs(keysFor(id)) do paintSlot(k) end
	if t == nil then
		for _, k in ipairs(keysFor(id)) do
			local s = slots[k]
			if s then TW(s.fill, {Size = UDim2.new(1, 0, 0, 0)}, 0.25) end
		end
	end
end

-- Destello cuando la habilidad vuelve a estar lista
function Menu.Ready(id)
	for _, k in ipairs(keysFor(id)) do
		local s = slots[k]
		if s then
			s.stroke.Thickness = 5
			TW(s.stroke, {Thickness = 2}, 0.5)
			TW(s.button, {BackgroundColor3 = Color3.fromRGB(60, 100, 150)}, 0.12)
			task.delay(0.12, function() TW(s.button, {BackgroundColor3 = C.card}, 0.4) end)
		end
	end
end

UI.chargeHook = function(t)
	Menu.SetCharge(Menu.activeCharge or "kamehameha", t)
end

-- Solo las teclas de la barra. La ranura de transformación la maneja Combat leyendo Menu.bindings.
function Menu.getAbilityForKeyCode(code)
	for _, k in ipairs(Abilities.slotKeys) do
		if k.code == code then return bindings[k.id], k.id end
	end
	return nil
end

-- ═════════════ Fondo oscuro + panel ═════════════
local overlay = make("TextButton", {
	Name = "Overlay", Size = UDim2.new(1, 0, 1, 0), BackgroundColor3 = Color3.new(0, 0, 0),
	BackgroundTransparency = 1, Text = "", AutoButtonColor = false, Visible = false, ZIndex = 1,
}, gui)

local panel = make("Frame", {
	Name = "Panel", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0.5, 0),
	Size = UDim2.new(0, 840, 0, 520), BackgroundColor3 = C.panel, Visible = false, ZIndex = 2,
}, gui)
corner(panel, 16)
stroke(panel, C.cyan, 2, 0.3)
local panelScale = make("UIScale", {Scale = 1}, panel)
local blur = Lighting:FindFirstChild("KamehamehaMenuBlur") or make("BlurEffect", {Name = "KamehamehaMenuBlur", Size = 0, Enabled = true}, Lighting)
make("UIGradient", {
	Rotation = 90,
	Color = ColorSequence.new(Color3.fromRGB(26, 38, 76), Color3.fromRGB(10, 14, 30)),
}, panel)

make("TextLabel", {
	Position = UDim2.new(0, 24, 0, 12), Size = UDim2.new(0, 460, 0, 30), BackgroundTransparency = 1,
	Text = "HABILIDADES Y TÉCNICAS", Font = Enum.Font.GothamBlack, TextSize = 24, TextColor3 = C.cyan,
	TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 3,
}, panel)
local subTitle = make("TextLabel", {
	Position = UDim2.new(0, 24, 0, 42), Size = UDim2.new(0, 740, 0, 16), BackgroundTransparency = 1,
	Text = "Equipa técnicas en tus " .. #Abilities.slotKeys .. " ranuras y una transformación en [" .. TKEY() .. "].   Aparte:  [C] cargar ki  ·  [V] volar",
	Font = Enum.Font.Gotham, TextSize = 13, TextColor3 = C.dim, TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 3,
}, panel)

local closeBtn = make("TextButton", {
	AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -16, 0, 14), Size = UDim2.new(0, 34, 0, 34),
	BackgroundColor3 = C.card, Text = "X", Font = Enum.Font.GothamBold, TextSize = 16, TextColor3 = C.text,
	AutoButtonColor = false, ZIndex = 3,
}, panel)
corner(closeBtn, 10)

-- ═════════════ Pestañas ═════════════
local tabBar = make("Frame", {
	Position = UDim2.new(0, 20, 0, 66), Size = UDim2.new(1, -40, 0, 36),
	BackgroundTransparency = 1, ZIndex = 3,
}, panel)
make("UIListLayout", {
	FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 8),
	SortOrder = Enum.SortOrder.LayoutOrder, VerticalAlignment = Enum.VerticalAlignment.Center,
}, tabBar)

local tabBtns = {}
local switchTab -- se define más abajo
local tabWidth = math.floor((800 - (#categories - 1) * 8) / #categories)

for i, cat in ipairs(categories) do
	local isActive = (cat.id == activeTab)
	local tabBtn = make("TextButton", {
		LayoutOrder = i, Size = UDim2.new(0, math.min(tabWidth, 190), 0, 32),
		BackgroundColor3 = isActive and cat.color or C.tabInactive,
		Text = cat.name, Font = Enum.Font.GothamBold, TextSize = 13,
		TextColor3 = isActive and C.panel or C.dim, AutoButtonColor = false, ZIndex = 4,
	}, tabBar)
	corner(tabBtn, 8)
	local tabStroke = stroke(tabBtn, isActive and cat.color or C.tabInactive, isActive and 1.5 or 1, isActive and 0 or 0.6)
	tabBtns[cat.id] = {btn = tabBtn, cat = cat, stk = tabStroke}
	tabBtn.MouseEnter:Connect(function()
		if cat.id ~= activeTab then TW(tabBtn, {BackgroundColor3 = C.cardHover}, 0.1) end
	end)
	tabBtn.MouseLeave:Connect(function()
		if cat.id ~= activeTab then TW(tabBtn, {BackgroundColor3 = C.tabInactive}, 0.1) end
	end)
	tabBtn.Activated:Connect(function() switchTab(cat.id) end)
end

-- Aviso corto (por ejemplo "no puedes cambiar ahora")
local toast = make("TextLabel", {
	AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -8), Size = UDim2.new(0, 520, 0, 22),
	BackgroundTransparency = 1, Text = "", Font = Enum.Font.GothamMedium, TextSize = 14,
	TextColor3 = C.good, TextTransparency = 1, ZIndex = 10,
}, panel)
local toastId = 0
local function say(msg, color)
	toastId = toastId + 1
	local my = toastId
	toast.Text = msg
	toast.TextColor3 = color or C.good
	toast.TextTransparency = 0
	task.delay(1.8, function()
		if my == toastId then TW(toast, {TextTransparency = 1}, 0.3) end
	end)
end

-- Buscador y filtro del catálogo (encima de la lista)
local searchBox = make("TextBox", {
	Name = "Buscar", Position = UDim2.new(0, 20, 0, 110), Size = UDim2.new(0, 250, 0, 26), BackgroundColor3 = C.card, BorderSizePixel = 0,
	Text = "", PlaceholderText = "Buscar técnica…", PlaceholderColor3 = C.dim, Font = Enum.Font.Gotham, TextSize = 13,
	TextColor3 = C.text, ClearTextOnFocus = false, TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 4,
}, panel)
corner(searchBox, 8)
make("UIPadding", {PaddingLeft = UDim.new(0, 8), PaddingRight = UDim.new(0, 8)}, searchBox)
local FILTERS = {"Todas", "Desbloqueadas", "Equipadas", "Bloqueadas"}
local filterMode = 1
local filterBtn = make("TextButton", {
	Name = "Filtro", Position = UDim2.new(0, 20, 0, 140), Size = UDim2.new(0, 250, 0, 22), BackgroundColor3 = C.tabInactive, AutoButtonColor = false,
	Text = "Mostrar: Todas", Font = Enum.Font.GothamMedium, TextSize = 12, TextColor3 = C.dim, ZIndex = 4,
}, panel)
corner(filterBtn, 8)

-- Lista (izquierda)
local list = make("ScrollingFrame", {
	Position = UDim2.new(0, 20, 0, 168), Size = UDim2.new(0, 250, 0, 312), BackgroundTransparency = 1,
	BorderSizePixel = 0, ScrollBarThickness = 3, CanvasSize = UDim2.new(0, 0, 0, 0),
	AutomaticCanvasSize = Enum.AutomaticSize.Y, ZIndex = 3,
}, panel)
make("UIListLayout", {Padding = UDim.new(0, 8), SortOrder = Enum.SortOrder.LayoutOrder}, list)

-- Detalle (derecha)
local detail = make("ScrollingFrame", {
	Position = UDim2.new(0, 286, 0, 110), Size = UDim2.new(0, 534, 0, 370), BackgroundColor3 = C.card,
	BorderSizePixel = 0, ScrollBarThickness = 4, CanvasSize = UDim2.new(0, 0, 0, 0),
	AutomaticCanvasSize = Enum.AutomaticSize.Y, ZIndex = 3,
}, panel)
corner(detail, 12)
make("UIPadding", {PaddingTop = UDim.new(0, 14), PaddingBottom = UDim.new(0, 14),
	PaddingLeft = UDim.new(0, 16), PaddingRight = UDim.new(0, 16)}, detail)
make("UIListLayout", {Padding = UDim.new(0, 8), SortOrder = Enum.SortOrder.LayoutOrder}, detail)

local function textBlock(order, size, font, color)
	return make("TextLabel", {
		LayoutOrder = order, Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y,
		BackgroundTransparency = 1, Text = "", Font = font or Enum.Font.Gotham, TextSize = size or 14,
		TextColor3 = color or C.text, TextWrapped = true, RichText = true,
		TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Top, ZIndex = 4,
	}, detail)
end

-- cabecera: ícono + nombre + dónde está equipada
local head = make("Frame", {LayoutOrder = 1, Size = UDim2.new(1, 0, 0, 64), BackgroundTransparency = 1, ZIndex = 4}, detail)
local headIconHolder = make("Frame", {Size = UDim2.new(0, 64, 0, 64), BackgroundTransparency = 1, ZIndex = 4}, head)
local headName = make("TextLabel", {
	Position = UDim2.new(0, 76, 0, 6), Size = UDim2.new(1, -76, 0, 30), BackgroundTransparency = 1, Text = "",
	Font = Enum.Font.GothamBlack, TextSize = 24, TextColor3 = C.text, TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 4,
}, head)
local headKey = make("TextLabel", {
	Position = UDim2.new(0, 76, 0, 38), Size = UDim2.new(1, -76, 0, 20), BackgroundTransparency = 1, Text = "",
	Font = Enum.Font.GothamBold, TextSize = 14, TextColor3 = C.cyan, TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 4,
}, head)

local descLabel   = textBlock(2, 14, Enum.Font.Gotham, C.dim)
local equipHeader = textBlock(3, 12, Enum.Font.GothamBold, C.cyan)
local equipBox = make("Frame", {
	LayoutOrder = 4, Size = UDim2.new(1, 0, 0, 64), BackgroundTransparency = 1, ZIndex = 4,
}, detail)
make("UIListLayout", {
	FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 8), SortOrder = Enum.SortOrder.LayoutOrder,
	VerticalAlignment = Enum.VerticalAlignment.Center,
}, equipBox)
local unequipBtn = make("TextButton", {
	LayoutOrder = 5, Size = UDim2.new(1, 0, 0, 32), BackgroundColor3 = Color3.fromRGB(70, 36, 48),
	Text = "Desequipar", Font = Enum.Font.GothamBold, TextSize = 14, TextColor3 = C.text, AutoButtonColor = false, ZIndex = 4,
}, detail)
corner(unequipBtn, 10)

local howHeader   = textBlock(6, 12, Enum.Font.GothamBold, C.cyan)
local howLabel    = textBlock(7, 14)
local statHeader  = textBlock(8, 12, Enum.Font.GothamBold, C.cyan)
local statLabel   = textBlock(9, 14)
local tierHeader  = textBlock(10, 12, Enum.Font.GothamBold, C.cyan)

local tierBox = make("Frame", {
	LayoutOrder = 11, Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y,
	BackgroundTransparency = 1, ZIndex = 4,
}, detail)
make("UIListLayout", {Padding = UDim.new(0, 10), SortOrder = Enum.SortOrder.LayoutOrder}, tierBox)

local function tierRow(order, d, color)
	local row = make("Frame", {LayoutOrder = order, Size = UDim2.new(1, 0, 0, 46), BackgroundTransparency = 1, ZIndex = 4}, tierBox)
	make("TextLabel", {
		Size = UDim2.new(0.5, 0, 0, 18), BackgroundTransparency = 1, Text = d.name, Font = Enum.Font.GothamBold,
		TextSize = 15, TextColor3 = C.text, TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 5,
	}, row)
	make("TextLabel", {
		AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, 0, 0, 0), Size = UDim2.new(0.5, 0, 0, 18),
		BackgroundTransparency = 1, Text = "al soltar con " .. d.charge, Font = Enum.Font.Gotham, TextSize = 12,
		TextColor3 = C.dim, TextXAlignment = Enum.TextXAlignment.Right, ZIndex = 5,
	}, row)
	local function bar(y, frac, label)
		local bg = make("Frame", {Position = UDim2.new(0, 0, 0, y), Size = UDim2.new(1, -92, 0, 8),
			BackgroundColor3 = Color3.fromRGB(10, 14, 28), BorderSizePixel = 0, ZIndex = 5}, row)
		corner(bg, 4)
		local fl = make("Frame", {Size = UDim2.new(0, 0, 1, 0), BackgroundColor3 = color, BorderSizePixel = 0, ZIndex = 6}, bg)
		corner(fl, 4)
		TW(fl, {Size = UDim2.new(math.clamp(frac, 0.02, 1), 0, 1, 0)}, 0.5, ES.Quart, ED.Out)
		make("TextLabel", {
			AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(1, 8, 0.5, 0), Size = UDim2.new(0, 84, 0, 14),
			BackgroundTransparency = 1, Text = label, Font = Enum.Font.GothamMedium, TextSize = 12,
			TextColor3 = C.dim, TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 5,
		}, bg)
	end
	bar(24, d.rangeFrac, d.rangeText or "")
	bar(36, d.dmgFrac, d.dmgText or "")
end

-- ═════════════ Equipar / desequipar ═════════════
-- push = true: el cambio lo hizo el jugador y hay que pedírselo al servidor
local function notify(push)
	local form = bindings[TRANSFORM_SLOT]
	local fab = form and Abilities.get(form)
	if fab then
		HUD.SetTransformInfo((Abilities.shortName and Abilities.shortName[form]) or fab.name:upper(), fab.color)
	else
		HUD.SetTransformInfo("—", Color3.fromRGB(150, 168, 205))
	end
	if Menu.onBindingsChanged then Menu.onBindingsChanged(bindings) end
	if push and Menu.pushLoadout then Menu.pushLoadout() end
end

local function equip(id, slotId)
	if Menu.locked then say("No puedes cambiar el equipo mientras usas una habilidad.", C.warn) return end
	local ab = Abilities.get(id)
	if not ab then return end
	if isLocked(id) then say("Aún no has desbloqueado " .. ab.name .. ".", C.warn) return end
	local label = slotLabel[slotId] or slotId

	-- Las transformaciones solo van en su ranura propia
	if isTransformation(ab) then
		if slotId ~= TRANSFORM_SLOT then
			say("Las transformaciones solo se pueden equipar en la tecla [" .. TKEY() .. "].", C.warn)
			return
		end
		if bindings[TRANSFORM_SLOT] == id then
			say("Ya tienes " .. ab.name .. " equipada en [" .. TKEY() .. "].", C.dim)
			return
		end
		bindings[TRANSFORM_SLOT] = id
		say(string.format("Transformación %s equipada en [%s].", ab.name, TKEY()), ab.color)
		refreshAll()
		notify(true)
		return
	end

	if slotId == TRANSFORM_SLOT then
		say("Solo las transformaciones se pueden equipar en [" .. TKEY() .. "].", C.warn)
		return
	end

	local oldSlot
	for k, v in pairs(bindings) do
		if k ~= TRANSFORM_SLOT and v == id then oldSlot = k end
	end
	if oldSlot == slotId then say("Ya está equipada en [" .. label .. "].", C.dim) return end
	local displaced = bindings[slotId]
	bindings[slotId] = id
	if oldSlot then bindings[oldSlot] = displaced end
	if displaced and oldSlot then
		say(string.format("%s ↔ %s intercambiadas.", ab.name, Abilities.get(displaced).name))
	elseif displaced then
		say(string.format("%s equipada en [%s]. Se quitó %s.", ab.name, label, Abilities.get(displaced).name))
	else
		say(string.format("%s equipada en [%s].", ab.name, label))
	end
	refreshAll()
	notify(true)
end

local function unequip(id)
	if Menu.locked then say("No puedes cambiar el equipo mientras usas una habilidad.", C.warn) return end
	local any = false
	for k, v in pairs(bindings) do
		if v == id then
			bindings[k] = nil
			any = true
		end
	end
	if any then
		say(Abilities.get(id).name .. " desequipada.", C.dim)
		refreshAll()
		notify(true)
	end
end

unequipBtn.Activated:Connect(function()
	if selectedId then unequip(selectedId) end
end)

-- ═════════════ Tarjetas + detalle ═════════════
local cards = {}
local cardKeyLabels = {}
local cardsByCategory = {}
for _, cat in ipairs(categories) do cardsByCategory[cat.id] = {} end

local function rich(label, value)
	return string.format('<font color="#96A8CD">%s</font>   <b>%s</b>', label, value)
end

local function equipButton(order, width, title, sub, mine, color, onClick)
	local b = make("TextButton", {
		LayoutOrder = order, Size = UDim2.new(0, width, 0, 56), AutoButtonColor = false, Text = "", ZIndex = 4,
		BackgroundColor3 = mine and C.equipped or C.panel,
	}, equipBox)
	corner(b, 10)
	stroke(b, mine and color or C.empty, mine and 2 or 1, mine and 0 or 0.4)
	make("TextLabel", {
		Position = UDim2.new(0, 0, 0, 4), Size = UDim2.new(1, 0, 0, 24), BackgroundTransparency = 1,
		Text = title, Font = Enum.Font.GothamBlack, TextSize = (width > 120) and 15 or ((#title > 5) and 12 or 20),
		TextColor3 = mine and color or C.text, ZIndex = 5,
	}, b)
	make("TextLabel", {
		Position = UDim2.new(0, 4, 0, 30), Size = UDim2.new(1, -8, 0, 18), BackgroundTransparency = 1,
		Text = sub, Font = Enum.Font.Gotham, TextSize = 11, TextTruncate = Enum.TextTruncate.AtEnd,
		TextColor3 = mine and C.good or C.dim, ZIndex = 5,
	}, b)
	b.MouseEnter:Connect(function() if not mine then TW(b, {BackgroundColor3 = C.cardHover}, 0.1) end end)
	b.MouseLeave:Connect(function() if not mine then TW(b, {BackgroundColor3 = C.panel}, 0.1) end end)
	b.Activated:Connect(onClick)
end

local function buildEquipButtons(id, ab)
	for _, ch in ipairs(equipBox:GetChildren()) do
		if ch:IsA("TextButton") then ch:Destroy() end
	end

	-- Transformación: una sola ranura posible
	if isTransformation(ab) then
		local occupant = bindings[TRANSFORM_SLOT]
		local mine = (occupant == id)
		local other = occupant and Abilities.get(occupant)
		local sub = mine and "Equipada" or (other and ("En uso: " .. other.name) or "Libre")
		equipButton(1, 220, "[" .. TKEY() .. "]  TRANSFORMACIÓN", sub, mine, ab.color, function() equip(id, TRANSFORM_SLOT) end)
		return
	end

	-- Técnica normal: una por cada ranura de la barra
	for i, key in ipairs(Abilities.slotKeys) do
		local occupant = bindings[key.id]
		local mine = (occupant == id)
		local other = occupant and Abilities.get(occupant)
		local sub = mine and "Equipada" or (other and other.name or "Libre")
		equipButton(i, 55, "[" .. keyText(key.id) .. "]", sub, mine, ab.color, function() equip(id, key.id) end)
	end
end

local function showDetail(id)
	local ab = Abilities.get(id)
	if not ab then return end
	selectedId = id
	for cid, c in pairs(cards) do
		local on = (cid == id)
		TW(c.stroke, {Transparency = on and 0 or 0.7}, 0.15)
		TW(c.button, {BackgroundColor3 = on and C.cardHover or C.card}, 0.15)
	end

	for _, ch in ipairs(headIconHolder:GetChildren()) do ch:Destroy() end
	orbIcon(headIconHolder, 1, ab.color)
	headName.Text = ab.name
	local keys = labelsFor(id)
	headKey.Text = (#keys > 0) and ("Equipada en  [" .. table.concat(keys, "] [") .. "]") or "Sin equipar"
	headKey.TextColor3 = (#keys > 0) and C.cyan or C.dim
	if isLocked(id) then
		headKey.Text = "Bloqueada · se desbloquea en el nivel " .. ((Skills.skills[id] and Skills.skills[id].level) or "?")
		headKey.TextColor3 = C.warn
	end
	descLabel.Text = ab.desc or ""

	equipHeader.Text = isTransformation(ab) and ("ASIGNAR A LA RANURA [" .. TKEY() .. "]") or "EQUIPAR EN"
	buildEquipButtons(id, ab)
	unequipBtn.Visible = (#keys > 0)

	howHeader.Text = "CÓMO USARLA"
	local lines = {}
	for _, l in ipairs(ab.howto or {}) do lines[#lines + 1] = "•  " .. l end
	howLabel.Text = table.concat(lines, "\n")

	local sl = {}
	for _, sv in ipairs(Abilities.stats(id) or {}) do sl[#sl + 1] = rich(sv[1], sv[2]) end
	local sk = Skills.skills[id]
	if sk then
		sl[#sl + 1] = rich("Nivel requerido", tostring(sk.level or 1))
		local m = Menu.data.mastery and Menu.data.mastery[id]
		local lvl = m and m.level or 1
		sl[#sl + 1] = rich("Maestría", string.format("%d / %d   (-%d %% ki, -%d %% enfriamiento)", lvl, #Skills.MASTERY_STEPS,
			math.floor((1 - Skills.kiMult(lvl)) * 100 + 0.5), math.floor((1 - Skills.cooldownMult(lvl)) * 100 + 0.5)))
	end
	for _, vid in ipairs(Skills.variantOrder) do
		local v = Skills.variants[vid]
		if v.base == id then
			sl[#sl + 1] = rich("Combo", string.format("%s — %s%s", v.name, Menu.triggerText(v),
				Menu.variantUnlocked(vid) and "" or ("  (requiere maestría " .. v.mastery .. ")")))
		end
	end
	statHeader.Text = (#sl > 0) and "DATOS" or ""
	statLabel.Text  = table.concat(sl, "\n")

	for _, ch in ipairs(tierBox:GetChildren()) do
		if ch:IsA("Frame") then ch:Destroy() end
	end
	local tiers = Abilities.tierData(id) or {}
	tierHeader.Text = (#tiers > 0) and "POTENCIA SEGÚN LA CARGA" or ""
	for i, d in ipairs(tiers) do tierRow(i, d, ab.color) end
end

-- Tarjeta de la lista: muestra en qué tecla está equipada
for i, ab in ipairs(Abilities.list) do
	local cat = categoryOf(ab)
	local btn = make("TextButton", {
		Name = ab.id, LayoutOrder = i, Size = UDim2.new(1, 0, 0, 74), BackgroundColor3 = C.card,
		AutoButtonColor = false, Text = "", ZIndex = 4, Visible = (cat == activeTab),
	}, list)
	corner(btn, 12)
	local st = stroke(btn, ab.color, 2, 0.7)
	local iconHolder = make("Frame", {Position = UDim2.new(0, 10, 0.5, -26), Size = UDim2.new(0, 52, 0, 52), BackgroundTransparency = 1, ZIndex = 4}, btn)
	orbIcon(iconHolder, 1, ab.color)
	make("TextLabel", {
		Position = UDim2.new(0, 72, 0, 14), Size = UDim2.new(1, -80, 0, 24), BackgroundTransparency = 1, Text = ab.name,
		Font = Enum.Font.GothamBold, TextSize = 17, TextColor3 = C.text, TextTruncate = Enum.TextTruncate.AtEnd,
		TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 5,
	}, btn)
	cardKeyLabels[ab.id] = make("TextLabel", {
		Position = UDim2.new(0, 72, 0, 40), Size = UDim2.new(1, -80, 0, 18), BackgroundTransparency = 1,
		Text = "", Font = Enum.Font.Gotham, TextSize = 12, TextColor3 = C.cyan,
		TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 5,
	}, btn)
	cards[ab.id] = {button = btn, stroke = st, category = cat, name = ab.name:lower()}
	table.insert(cardsByCategory[cat], ab.id)
	btn.MouseEnter:Connect(function() if selectedId ~= ab.id then TW(btn, {BackgroundColor3 = C.cardHover}, 0.1) end end)
	btn.MouseLeave:Connect(function() if selectedId ~= ab.id then TW(btn, {BackgroundColor3 = C.card}, 0.1) end end)
	btn.Activated:Connect(function() showDetail(ab.id) end)
end

-- ═════════════ Qué tarjetas se ven: pestaña, búsqueda y filtro ═════════════
-- Con texto en el buscador se busca en TODAS las categorías; sin texto manda la pestaña.
local function applyFilter(animate)
	local q = (searchBox.Text:lower():gsub("^%s+", ""):gsub("%s+$", ""))
	for id, c in pairs(cards) do
		local show
		if q ~= "" then
			show = c.name:find(q, 1, true) ~= nil
		else
			show = (c.category == activeTab)
		end
		if show and filterMode == 2 then show = not isLocked(id)
		elseif show and filterMode == 3 then show = #keysFor(id) > 0
		elseif show and filterMode == 4 then show = isLocked(id)
		end
		if show and animate and not c.button.Visible then
			c.button.BackgroundTransparency = 1
			TW(c.button, {BackgroundTransparency = 0}, 0.2)
		end
		c.button.Visible = show
	end
end
searchBox:GetPropertyChangedSignal("Text"):Connect(function()
	applyFilter()
	list.CanvasPosition = Vector2.new(0, 0)
end)
filterBtn.Activated:Connect(function()
	filterMode = filterMode % #FILTERS + 1
	filterBtn.Text = "Mostrar: " .. FILTERS[filterMode]
	filterBtn.TextColor3 = (filterMode == 1) and C.dim or C.cyan
	applyFilter()
end)

-- ═════════════ Cambio de pestaña ═════════════
switchTab = function(tabId)
	if tabId == activeTab then return end
	activeTab = tabId
	for catId, data in pairs(tabBtns) do
		local isActive = (catId == tabId)
		TW(data.btn, {
			BackgroundColor3 = isActive and data.cat.color or C.tabInactive,
			TextColor3 = isActive and C.panel or C.dim,
		}, 0.2)
		data.stk.Color = isActive and data.cat.color or C.tabInactive
		data.stk.Transparency = isActive and 0 or 0.6
		data.stk.Thickness = isActive and 1.5 or 1
	end
	applyFilter(true)
	list.CanvasPosition = Vector2.new(0, 0)
	local first = cardsByCategory[tabId] and cardsByCategory[tabId][1]
	if first then showDetail(first) end
end

refreshAll = function()
	applyFilter()
	for _, key in ipairs(Abilities.slotKeys) do paintSlot(key.id) end
	for id, lbl in pairs(cardKeyLabels) do
		local ks = labelsFor(id)
		if isLocked(id) then
			lbl.Text = "Bloqueada · nivel " .. ((Skills.skills[id] and Skills.skills[id].level) or "?")
			lbl.TextColor3 = C.warn
		else
			lbl.Text = (#ks > 0) and ("Equipada · [" .. table.concat(ks, "] [") .. "]") or "Sin equipar"
			lbl.TextColor3 = (#ks > 0) and C.cyan or C.dim
		end
	end
	if selectedId then showDetail(selectedId) end
end

-- ═════════════ Ajuste a la pantalla (móvil) ═════════════
local function fitScreen()
	local cam = workspace.CurrentCamera
	local vp = cam and cam.ViewportSize or Vector2.new(1280, 720)
	Menu.screenScale = math.clamp(math.min(vp.X / 900, vp.Y / 560), 0.55, 1)
	-- la barra de 8 ranuras nunca se sale de la pantalla
	hotbarScale.Scale = math.min(Menu.screenScale * Controls.prefs.scale, (vp.X - 24) / hotbar.Size.X.Offset)
	if Menu.isOpen then panelScale.Scale = Menu.screenScale end
end
fitScreen()
if workspace.CurrentCamera then
	workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(fitScreen)
end

-- ═════════════ Barra según dispositivo y preferencias ═════════════
-- Teclado / mando: las 8 ranuras. Táctil: 4 por página + botón para cambiar de página.
local touchPage = 1
local layoutHotbar
local pageBtn = make("TextButton", {
	Name = "Pagina", Size = UDim2.new(0, 76, 0, 76), BackgroundColor3 = C.card, AutoButtonColor = false,
	Text = "", Font = Enum.Font.GothamBold, TextSize = 14, TextColor3 = C.cyan, LayoutOrder = 99, Visible = false,
}, hotbar)
corner(pageBtn, 12)
stroke(pageBtn, C.cyan, 2, 0.4)
pageBtn.Activated:Connect(function()
	touchPage = 3 - touchPage
	layoutHotbar()
end)

layoutHotbar = function()
	local touch = (Controls.device == "touch")
	local prefs = Controls.prefs
	for i, key in ipairs(Abilities.slotKeys) do
		local b = slots[key.id].button
		b.Visible = (not touch) or (math.ceil(i / 4) == touchPage)
		b.BackgroundTransparency = prefs.alpha
	end
	pageBtn.Visible = touch
	pageBtn.BackgroundTransparency = prefs.alpha
	pageBtn.Text = "CAMBIAR\n" .. touchPage .. " / 2"
	local count = touch and 5 or nKeys
	hotbar.Size = UDim2.new(0, count * 76 + (count - 1) * 8, 0, 76)
	if prefs.hx and prefs.hy then -- posición libre (arrastrada por el jugador)
		hotbar.AnchorPoint, hotbar.Position = Vector2.new(0.5, 0.5), UDim2.fromScale(prefs.hx, prefs.hy)
	elseif prefs.pos == "left" then
		hotbar.AnchorPoint, hotbar.Position = Vector2.new(0, 1), UDim2.new(0, 14, 1, -14)
	elseif prefs.pos == "right" then
		hotbar.AnchorPoint, hotbar.Position = Vector2.new(1, 1), UDim2.new(1, -14, 1, -14)
	else
		hotbar.AnchorPoint, hotbar.Position = Vector2.new(0.5, 1), UDim2.new(0.5, 0, 1, -14)
	end
	fitScreen()
end

-- ═════════════ Abrir / cerrar ═════════════
local function setOpen(open)
	if open == Menu.isOpen then return end
	Menu.isOpen = open
	-- con mando: el foco entra al panel al abrir y se suelta al cerrar
	GuiService.SelectedObject = (open and Controls.device == "gamepad" and cards[selectedId]) and cards[selectedId].button or nil
	local s = Menu.screenScale
	if open then
		overlay.Visible = true
		panel.Visible = true
		panelScale.Scale = 0.85 * s
		TW(overlay, {BackgroundTransparency = 0.55}, 0.2)
		TW(blur, {Size = 14}, 0.25)
		TW(panelScale, {Scale = s}, 0.28, ES.Back, ED.Out)
		local order = 0
		for _, c in pairs(cards) do
			if c.button.Visible then
				order = order + 1
				c.button.BackgroundTransparency = 1
				task.delay(0.05 * order, function()
					if Menu.isOpen then TW(c.button, {BackgroundTransparency = 0}, 0.25) end
				end)
			end
		end
		detail.BackgroundTransparency = 1
		TW(detail, {BackgroundTransparency = 0}, 0.35)
	else
		if Menu.CancelCapture then Menu.CancelCapture() end
		TW(overlay, {BackgroundTransparency = 1}, 0.15)
		TW(blur, {Size = 0}, 0.2)
		TW(panelScale, {Scale = 0.92 * s}, 0.14, ES.Quad, ED.In)
		task.delay(0.15, function()
			if not Menu.isOpen then
				panel.Visible = false
				overlay.Visible = false
			end
		end)
	end
end

function Menu.Open()   setOpen(true)  end
function Menu.Close()  setOpen(false) end
function Menu.Toggle() setOpen(not Menu.isOpen) end

closeBtn.Activated:Connect(Menu.Close)
overlay.Activated:Connect(Menu.Close)

local toggleBtn = make("TextButton", {
	Name = "Toggle", AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 12, 0.5, 0),
	Size = UDim2.new(0, 156, 0, 40), BackgroundColor3 = C.panel,
	Text = UserInputService.TouchEnabled and "HABILIDADES" or "HABILIDADES  [M]",
	Font = Enum.Font.GothamBold, TextSize = 14, TextColor3 = C.cyan, AutoButtonColor = false,
}, gui)
corner(toggleBtn, 10)
stroke(toggleBtn, C.cyan, 1.5, 0.35)
toggleBtn.MouseEnter:Connect(function() TW(toggleBtn, {BackgroundColor3 = C.cardHover}, 0.12) end)
toggleBtn.MouseLeave:Connect(function() TW(toggleBtn, {BackgroundColor3 = C.panel}, 0.12) end)
toggleBtn.Activated:Connect(Menu.Toggle)

-- Abrir / cerrar con la acción "Menu" (tecla o botón configurable). Con mando, B también cierra.
Controls.onAction(function(action, began)
	if action == "Menu" and began then Menu.Toggle() end
end)
UserInputService.InputBegan:Connect(function(input)
	if Menu.isOpen and input.KeyCode == Enum.KeyCode.ButtonB and not Controls.capturing() then Menu.Close() end
end)

-- ═════════════ Datos del jugador (los manda el servidor) ═════════════
Menu.data = {} -- level, xp, xpCur, xpNext, mastery = {[id] = {level, points, cur, next}}

function Menu.masteryLevel(id)
	local m = Menu.data.mastery and Menu.data.mastery[id]
	return m and m.level or 1
end

function Menu.variantUnlocked(vid)
	local v = Skills.variants[vid]
	return v ~= nil and not isLocked(v.base) and Menu.masteryLevel(v.base) >= v.mastery
end

-- Cómo se hace un combo, con las teclas actuales
function Menu.triggerText(v)
	if v.trigger == "double" then return "doble pulsación de su ranura" end
	if v.trigger == "modifier" then
		if Controls.device == "touch" then return "botón COMBO + su ranura" end
		local m = Controls.label("Modifier")
		return "[" .. (m ~= "" and m or "sin modificador") .. "] + su ranura"
	end
	local after = Abilities.get(v.after)
	return "justo después de " .. (after and after.name or v.after)
end

-- Etiquetas de teclas en la barra, el botón y el HUD: se rehacen al cambiar controles o dispositivo
local function refreshLabels()
	for _, key in ipairs(Abilities.slotKeys) do
		slots[key.id].keyLabel.Text = keyText(key.id)
	end
	local m = Controls.label("Menu")
	toggleBtn.Text = (m ~= "") and ("HABILIDADES  [" .. m .. "]") or "HABILIDADES"
	local ki, fly = Controls.label("KiCharge"), Controls.label("Fly")
	subTitle.Text = "Equipa técnicas en tus " .. #Abilities.slotKeys .. " ranuras y una transformación en [" .. TKEY() .. "]."
		.. ((ki ~= "" or fly ~= "") and ("   Aparte:  [" .. ki .. "] cargar ki  ·  [" .. fly .. "] volar") or "")
	HUD.SetKeyLabel("ki", ki)
	HUD.SetKeyLabel("fly", fly)
	HUD.SetKeyLabel("ssj", Controls.label("Transform"))
	HUD.ApplyPrefs(Controls.prefs, Controls.device == "touch" and Controls.combosEnabled, Controls.device == "touch")
	layoutHotbar()
	refreshAll()
end
Controls.onChanged(refreshLabels)
refreshLabels()

-- la barra avisa cuando no alcanza el ki para una técnica
local lowState = {}
player:GetAttributeChangedSignal("Ki"):Connect(function()
	for _, key in ipairs(Abilities.slotKeys) do
		local id = bindings[key.id]
		local low = id ~= nil and lowKi(id)
		if lowState[key.id] ~= low then
			lowState[key.id] = low
			paintSlot(key.id)
		end
	end
end)

selectedId = (cardsByCategory[activeTab] and cardsByCategory[activeTab][1]) or Abilities.list[1].id
refreshAll()
notify()

-- ═════════════ Páginas: Técnicas | Controles | Progreso (ver MenuPages.lua) ═════════════
local Pages = require(script.Parent.MenuPages)
Pages.Init(Menu, {
	panel = panel, make = make, corner = corner, stroke = stroke, C = C, TW = TW, say = say,
	technique = {tabBar, list, detail, searchBox, filterBtn}, bindings = bindings, hotbar = hotbar,
})

-- ═════════════ Sincronización con el servidor ═════════════
-- El servidor guarda el equipo y decide qué está desbloqueado. Aquí se le
-- pide al entrar, se le envía cada cambio y se acepta lo que responda.
task.spawn(function()
	local remotes = game:GetService("ReplicatedStorage"):WaitForChild("KamehamehaRemotes", 30)
	local setLoadout = remotes and remotes:WaitForChild("SetLoadout", 30)
	local skillData = remotes and remotes:WaitForChild("SkillData", 30)
	local request = remotes and remotes:WaitForChild("RequestSkillData", 30)
	if not (setLoadout and skillData and request) then return end

	Menu.pushLoadout = function()
		local copy = {}
		for k, v in pairs(bindings) do copy[k] = v end
		setLoadout:FireServer(copy)
	end

	local controlsApplied = false
	skillData.OnClientEvent:Connect(function(data)
		if type(data) ~= "table" then return end
		for k, v in pairs(data) do Menu.data[k] = v end
		if type(data.unlocked) == "table" then
			local u = {}
			for _, id in ipairs(data.unlocked) do u[id] = true end
			Menu.unlocked = u
		end
		if type(data.equipped) == "table" then
			for k in pairs(bindings) do bindings[k] = nil end
			for k, v in pairs(data.equipped) do bindings[k] = v end
		end
		if data.controls and not controlsApplied then -- controles guardados: solo al entrar
			controlsApplied = true
			Controls.apply(data.controls, data.prefs)
		end
		if data.level then
			local span = (data.xpNext or data.xp) - data.xpCur
			HUD.SetLevel(data.level, (span > 0) and (data.xp - data.xpCur) / span or 1)
		end
		refreshAll()
		notify(false)
		Pages.Refresh()
	end)
	request:FireServer()
end)

return Menu
