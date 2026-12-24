--[[
====================================================
Kamehameha / Menu.lua  (ModuleScript)
====================================================
Menú de habilidades a pantalla completa + barra de acceso rápido.

  • Se abre con la acción "Menu" (M) o con la esfera de arriba a la izquierda.
  • Categorías = las 7 esferas del dragón (salen de Abilities.categories).
  • Centro: tu personaje en un escenario 3D con cámara propia (MenuStage.lua).
  • Izquierda: técnicas de la categoría. Derecha: la ficha
    en papel, con el botón EQUIPAR. Abajo: tu equipo.
        - técnicas normales  -> EQUIPAR usa una ranura libre; si no hay, eliges cuál cambiar;
        - transformaciones   -> van solas a su ranura, no hay nada que elegir.
  • Páginas Controles y Progreso: MenuPages.lua.
  • Barra inferior del juego: una ranura por tecla, con su carga en vivo y su
    enfriamiento. Se puede mantener con ratón o con el dedo.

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
local SkillIcons = require(script.Parent.SkillIcons)
local Stage      = require(script.Parent.MenuStage)
local StarterGui = game:GetService("StarterGui")

local Menu = {}
Menu.onPress   = nil
Menu.onRelease = nil
Menu.onBindingsChanged = nil
Menu.isOpen    = false
Menu.locked    = false
Menu.activeCharge = nil
Menu.screenScale = 1
Menu.data = {} -- datos del jugador: ver más abajo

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

-- Las instrucciones están escritas para teclado con [G] y [C]: aquí se cambian por la tecla
-- que tengas de verdad, por el botón del mando o por el botón de la pantalla táctil
local function forDevice(l)
	if Controls.device == "touch" then
		return (l:gsub(" de transformación %[G%]", " de transformación"):gsub("Pulsa %[G%]", "Toca su botón"):gsub("púlsala otra vez", "tócalo otra vez")
			:gsub("%(o %[C%]%)", "(o el botón KI)"):gsub("la tecla", "el botón"):gsub("suéltala", "suéltalo"))
	end
	local g, c = Controls.label(TRANSFORM_SLOT), Controls.label("KiCharge")
	l = l:gsub("%[G%]", function() return "[" .. (g ~= "" and g or "sin tecla") .. "]" end):gsub("%[C%]", function() return "[" .. (c ~= "" and c or "sin tecla") .. "]" end)
	if Controls.device == "gamepad" then l = l:gsub("la tecla", "el botón"):gsub("suéltala", "suéltalo"):gsub("púlsala", "púlsalo") end
	return l
end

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

local C = { -- tinta, hueso y un solo naranja (el del dogi)
	panel       = Color3.fromRGB(18, 16, 14),
	card        = Color3.fromRGB(36, 32, 28),
	cardHover   = Color3.fromRGB(62, 56, 49),
	text        = Color3.fromRGB(240, 232, 214),
	dim         = Color3.fromRGB(168, 160, 146),
	cyan        = Color3.fromRGB(238, 108, 44), -- acento
	empty       = Color3.fromRGB(72, 65, 57),
	good        = Color3.fromRGB(170, 240, 120),
	warn        = Color3.fromRGB(255, 160, 110),
	tabInactive = Color3.fromRGB(36, 32, 28),
	equipped    = Color3.fromRGB(204, 68, 14),
	dark        = Color3.fromRGB(10, 9, 8),
	-- la ficha de papel
	ink         = Color3.fromRGB(240, 232, 214),
	inkSoft     = Color3.fromRGB(168, 160, 146),
	paper       = Color3.fromRGB(18, 16, 14),
	orange      = Color3.fromRGB(204, 68, 14),
	red         = Color3.fromRGB(164, 36, 30),
}
local NUNITO = "rbxasset://fonts/families/TitilliumWeb.json"
local F = {
	title = Font.new("rbxasset://fonts/families/Oswald.json", Enum.FontWeight.Bold),
	body  = Font.new(NUNITO, Enum.FontWeight.Regular),
	bold  = Font.new(NUNITO, Enum.FontWeight.Bold),
}

local function make(class, props, parent)
	local o = Instance.new(class)
	for k, v in pairs(props) do o[k] = v end
	o.Parent = parent
	return o
end
local function corner(o, r) return make("UICorner", {CornerRadius = UDim.new(0, r >= 24 and r or 0)}, o) end
local TRAZO = "rbxassetid://79382229666719" -- brochazo propio, en blanco para teñirlo
local function sheen() end -- colores planos: ya no se usa degradado
local function stroke(o, color, thick, transp)
	return make("UIStroke", {Color = color, Thickness = thick, Transparency = transp or 0,
		ApplyStrokeMode = Enum.ApplyStrokeMode.Border}, o)
end

-- Las técnicas se muestran solo con su nombre, sin dibujos (así lo pidió el creador)
local SLOT_W, SLOT_H = 226, 42
local SLOT_GAP = 4

local function isTransformation(ab)
	return ab ~= nil and ab.category == TRANSFORM_CAT
end

-- ═════════════ ScreenGui ═════════════
local pGui = player:WaitForChild("PlayerGui")
local oldMenu = pGui:FindFirstChild("KamehamehaMenu")
if oldMenu then oldMenu:Destroy() end

local gui = make("ScreenGui", {
	Name = "KamehamehaMenu", ClipToDeviceSafeArea = false, ResetOnSpawn = false, DisplayOrder = 11, IgnoreGuiInset = true,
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

-- ═════════════ Tus técnicas: Shenlong enroscado en el lateral derecho sostiene las placas; cada tecla es una esfera (en táctil, 2 x 2 abajo y sin dragón) ═════════════
local nKeys = #Abilities.slotKeys
local hotbar = make("Frame", {
	Name = "Hotbar", AnchorPoint = Vector2.new(1, 1), Position = UDim2.new(1, -8, 1, -14),
	Size = UDim2.fromOffset(SLOT_W, nKeys * (SLOT_H + SLOT_GAP)), BackgroundTransparency = 1,
}, gui)
local Tinta = require(script.Parent.Tinta)
local hotbarScale = make("UIScale", {Scale = 1}, hotbar)
local lista = make("Frame", {Name = "Lista", Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1}, hotbar)
-- retrato hecho a la medida de las nueve placas: si cambia SLOT_H o SLOT_GAP hay que volver a hacerlo
local vivo = Tinta.vivo("pie", {Position = UDim2.fromOffset(-114, -130), Size = UDim2.fromOffset(344, 580), ZIndex = 0}, function() return hotbar.Visible end, hotbar)
local shen = vivo.marco
local function mirada() vivo.pulso(1) end -- al usar una técnica le arden los ojos y la luz le baja por las escamas
local listaLayout = make("UIListLayout", {
	FillDirection = Enum.FillDirection.Vertical, Padding = UDim.new(0, SLOT_GAP),
	HorizontalAlignment = Enum.HorizontalAlignment.Left, VerticalAlignment = Enum.VerticalAlignment.Bottom,
	SortOrder = Enum.SortOrder.LayoutOrder,
}, lista)

-- qué es cada técnica: su color (el del sello) y la palabra que lo dice
local TIPO = {ki = Color3.fromRGB(92, 172, 226), evasivas = Color3.fromRGB(172, 140, 218), combate = Color3.fromRGB(216, 204, 180), defensa = Color3.fromRGB(108, 176, 118),
	ultimates = Color3.fromRGB(240, 128, 38), powerups = Color3.fromRGB(214, 54, 48), transformaciones = Color3.fromRGB(242, 200, 72)}
local ROTULO = {ki = "ATAQUE DE KI", evasivas = "MOVIMIENTO", combate = "GOLPE", defensa = "DEFENSA", ultimates = "DEFINITIVO", powerups = "POTENCIADOR", transformaciones = "TRANSFORMACIÓN"}
-- relleno que avanza por el tablón de izquierda a derecha
local function nivel(img)
	return make("UIGradient", {Offset = Vector2.new(-0.5, 0),
		Transparency = NumberSequence.new({NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(0.49, 0), NumberSequenceKeypoint.new(0.51, 1), NumberSequenceKeypoint.new(1, 1)})}, img)
end
local function placa(nombre, orden)
	local btn = make("TextButton", {Name = nombre, Size = UDim2.fromOffset(SLOT_W, SLOT_H), BackgroundTransparency = 1, AutoButtonColor = false, Text = "", LayoutOrder = orden}, lista)
	local cuelga = make("Frame", {Name = "Cuelga", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1}, btn)
	local function capa(pieza, color, z, tr) return Tinta.tablon(pieza, color, {Position = UDim2.new(0.5, 11, 0.5, 0), Size = UDim2.new(1, -18, 1, 4), ZIndex = z, ImageTransparency = tr or 0}, cuelga) end
	local s = {button = btn, cuelga = cuelga}
	s.tabla = capa("tablon" .. (orden % 3 + 1), nil, 1)
	s.fill = nivel(capa("tablonlleno", Color3.fromRGB(255, 178, 58), 2, 0.1)) -- la carga enciende las escamas, como a él
	s.cd = nivel(capa("tablonlleno", Color3.fromRGB(70, 86, 80), 3, 0.35))
	s.brasa = capa("tablonbrasa", Color3.fromRGB(255, 176, 64), 4, 1)
	-- la tecla va en una esfera del dragón; el aro lleva el color de lo que es
	s.bola = Tinta.dojo("bola", nil, {Name = "Esfera", Position = UDim2.new(0, 24, 0.5, 0), Size = UDim2.fromOffset(42, 42), ZIndex = 5}, cuelga)
	s.sello = Tinta.dojo("aro", C.dim, {Name = "Aro", Position = UDim2.new(0, 24, 0.5, 0), Size = UDim2.fromOffset(43, 43), ZIndex = 6}, cuelga)
	local function letra(x, y, w, h, tam, color, lado, borde)
		local l = make("TextLabel", {AnchorPoint = Vector2.new(lado == "Right" and 1 or lado == "Left" and 0 or 0.5, 0.5), Position = UDim2.fromOffset(x, y), Size = UDim2.fromOffset(w, h), BackgroundTransparency = 1, Text = "", FontFace = F.title,
			TextSize = tam, TextScaled = true, TextColor3 = color, TextXAlignment = Enum.TextXAlignment[lado], ZIndex = 8}, cuelga)
		if borde then make("UIStroke", {Color = C.dark, Thickness = 1.3, Transparency = 0.15}, l) end
		return l, make("UITextSizeConstraint", {MaxTextSize = tam, MinTextSize = 6}, l)
	end
	s.keyLabel = letra(24, 21, 30, 24, 21, Color3.fromRGB(74, 10, 4), "Center")
	s.nameLabel, s.nameMax = letra(56, 14, 126, 21, 18, C.text, "Left", true)
	s.tipo = letra(56, 31, 126, 16, 14, C.dim, "Left", true)
	s.cdText = letra(SLOT_W - 12, 21, 40, 26, 22, Color3.new(1, 1, 1), "Right", true)
	s.aviso = letra(SLOT_W - 12, 21, 40, 15, 13, C.warn, "Right", true)
	s.salto = make("UIScale", {}, s.nameLabel)
	return s
end
local function esDe(s, categoria) -- color y palabra de lo que es
	local color = TIPO[categoria] or C.dim
	s.sello.ImageColor3, s.tipo.TextColor3, s.tipo.Text = color, color, ROTULO[categoria] or ""
end
local function mecer(s, fuerza) -- el golpe lo empuja hacia un lado y se va quedando quieto
	s.vaiven = (s.vaiven or 0) + 1
	local my = s.vaiven
	if GuiService.ReducedMotionEnabled then return end
	task.spawn(function()
		for _, a in ipairs({-1, 0.55, -0.3, 0.12, 0}) do
			if my ~= s.vaiven then return end
			TW(s.cuelga, {Position = UDim2.new(0.5, fuerza * a * 1.3, 0.5, 0), Rotation = fuerza * a * 0.16}, 0.12, ES.Sine, ED.InOut)
			task.wait(0.12)
		end
	end)
end
local function encender(s) s.brasa.ImageTransparency = 0 mecer(s, 5) mirada() end -- el canto se pone al rojo
local function apagar(s, t) TW(s.brasa, {ImageTransparency = 1}, t or 0.35) end

for i, key in ipairs(Abilities.slotKeys) do
	local s = placa(key.name, i)
	local btn = s.button
	slots[key.id] = s

	btn.InputBegan:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
			local id = bindings[key.id]
			if not id then return end
			heldKey = key.id
			encender(s)
			if Menu.onPress then Menu.onPress(id, key.id) end
		end
	end)
end

-- la transformación equipada, al final de la lista (en táctil ya tiene su propio botón)
local forma = placa("Forma", 50)
esDe(forma, TRANSFORM_CAT)
local formaHeld = false
forma.button.InputBegan:Connect(function(input)
	if input.UserInputType ~= Enum.UserInputType.MouseButton1 then return end
	formaHeld = true
	encender(forma)
	if HUD.onSSJ then HUD.onSSJ(true) end
end)

UserInputService.InputEnded:Connect(function(input)
	if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
		if formaHeld then
			formaHeld = false
			apagar(forma)
			if HUD.onSSJ then HUD.onSSJ(false) end
		end
		if heldKey then
			local k = heldKey
			heldKey = nil
			if slots[k] then apagar(slots[k]) end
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

	local low = id ~= nil and lowKi(id) -- sin ki: se avisa con texto, no solo con color
	s.nameLabel.Text = ab and ((Abilities.barName and Abilities.barName[id]) or ab.name):gsub("%-\n", ""):gsub("\n", " ") or "Vacío"
	s.nameLabel.TextColor3 = ab and C.text or C.dim
	s.nameLabel.TextTransparency = low and 0.5 or 0
	local ch = id and chargeState[id]
	s.fill.Offset = Vector2.new((ch and 0.14 + 0.86 * math.clamp(ch, 0, 1) or 0) - 0.5, 0) -- la carga avanza como fuego por el tablón
	local llena = ch ~= nil and ch >= 1
	if llena ~= (s.llena or false) then -- con la carga completa, el canto arde
		s.llena = llena
		if llena then encender(s) else apagar(s) end
	end
	if ch and not s.cargando then mecer(s, 3) end
	s.cargando = ch ~= nil
	esDe(s, ab and ab.category)
	s.tabla.ImageColor3 = ab and Color3.new(1, 1, 1) or Color3.fromRGB(130, 130, 130)

	local cdv = id and cdState[id]
	if cdv and cdv.rem > 0.01 then
		s.cd.Offset = Vector2.new(math.clamp(cdv.rem / math.max(cdv.total, 0.01), 0, 1) - 0.5, 0)
		s.cdText.Text = cdv.rem >= 10 and string.format("%d", math.ceil(cdv.rem)) or string.format("%.1f", cdv.rem)
		if not s.esperando then mecer(s, 9) end -- la acabas de usar
		s.esperando = true
	else
		if s.esperando and ab then -- ya se puede usar otra vez
			encender(s)
			apagar(s, 0.7)
			s.salto.Scale = 1.3
			TW(s.salto, {Scale = 1}, 0.4, ES.Back)
		end
		s.cd.Offset = Vector2.new(-0.5, 0)
		s.esperando = false
		s.cdText.Text = ""
	end
	s.aviso.Text = low and not s.esperando and "SIN KI" or ""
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
	vivo.base = t and 0.35 + 0.65 * math.clamp(t, 0, 1) or 0 -- mientras cargas, Shenlong se va encendiendo entero
	for _, k in ipairs(keysFor(id)) do paintSlot(k) end
	if t == nil then
		for _, k in ipairs(keysFor(id)) do
			local s = slots[k]
			if s then TW(s.fill, {Offset = Vector2.new(-0.5, 0)}, 0.25) end
		end
	end
end

-- Destello cuando la habilidad vuelve a estar lista
function Menu.Ready(id)
	for _, k in ipairs(keysFor(id)) do
		local s = slots[k]
		if s then
			encender(s)
			apagar(s, 0.7)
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

-- ═════════════ Pantalla del menú ═════════════
-- Tres diseños según la pantalla. w x h es el tamaño mínimo de cada uno: todo se escala a partir de ahí.
--   wide = ordenador y tableta tumbada · compact = móvil tumbado · tall = pantalla vertical
local LAYOUTS = {
	wide    = {w = 1100, h = 600, band = 138, left = 402, paper = 372, m = 34, cols = 2, card = 62, icon = 48, ball = 48, ballGap = 9, title = 48, font = 21, slot = 86, form = 104, slotGap = 5, gear = 88, pad = 16, head = 66, headFont = 36, btn = 48, body = 17, nav = 24, navGap = 40, navH = 42},
	compact = {w = 880,  h = 396, band = 92,  left = 300, paper = 296, m = 14, cols = 1, card = 48, icon = 36, ball = 36, ballGap = 7, title = 28, font = 20, slot = 74, form = 84,  slotGap = 3, gear = 56, pad = 12, head = 46, headFont = 27, btn = 42, body = 16, nav = 20, navGap = 34, navH = 32},
	tall    = {w = 600,  h = 1000, band = 112, left = 284, paper = 284, m = 11, cols = 1, card = 58, icon = 44, ball = 34, ballGap = 7, title = 34, font = 20, slot = 60, form = 68,  slotGap = 2, gear = 64, pad = 12, head = 52, headFont = 28, btn = 46, body = 16, nav = 21, navGap = 30, navH = 38},
}
local mode, L = "wide", LAYOUTS.wide
local BAND = L.band -- alto de la franja de abajo (tu equipo)
local home = {} -- [parte] = su posición en reposo (las entradas animadas vuelven a ella)
local GOLD = C.cyan
local function text(parent, props) -- etiqueta con los valores de siempre
	local base = {BackgroundTransparency = 1, Text = "", FontFace = F.body, TextSize = 16, TextColor3 = C.text, TextXAlignment = Enum.TextXAlignment.Left}
	for k, v in pairs(props) do base[k] = v end
	return make("TextLabel", base, parent)
end
local function inkEdge(o, t) return make("UIStroke", {Color = C.dark, Thickness = (t or 3) * 0.4, Transparency = 0.3}, o) end -- borde de tinta de los títulos

-- Detrás de los paneles se ve el escenario 3D. Aquí solo van las sombras de los lados (para que se lea
-- el texto) y la capa que recibe el arrastre que gira al personaje.
for _, n in ipairs({"KamehamehaMenuBack", "KamehamehaMenuWipe"}) do
	local old = pGui:FindFirstChild(n)
	if old then old:Destroy() end
end
local backGui = make("ScreenGui", {Name = "KamehamehaMenuBack", ResetOnSpawn = false, DisplayOrder = 10, ScreenInsets = Enum.ScreenInsets.None,
	ZIndexBehavior = Enum.ZIndexBehavior.Sibling}, pGui) -- siempre activa (vacía): de ella se lee el tamaño real de la pantalla
local overlay = make("TextButton", {Name = "Fondo", Visible = false, Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Text = "", AutoButtonColor = false, Selectable = false}, backGui)
local function shade(size, pos, rotation, strength)
	local f = make("Frame", {Size = size, Position = pos, BackgroundColor3 = C.dark, BorderSizePixel = 0}, overlay)
	make("UIGradient", {Rotation = rotation, Transparency = NumberSequence.new(strength, 1)}, f)
	return f
end
local shadeLeft = shade(UDim2.fromScale(0.5, 1), UDim2.new(), 0, 0.12)
local shadeRight = shade(UDim2.fromScale(0.42, 1), UDim2.fromScale(0.58, 0), 180, 0.25)
-- en pantallas anchas, los textos van sobre manchas de tinta en vez de cajas
local LADO = "rbxassetid://120584299867822"
local stainL = make("ImageLabel", {Name = "ManchaIzq", Size = UDim2.fromScale(0.46, 1), Image = LADO, ImageColor3 = C.panel, ImageTransparency = 0.05, BackgroundTransparency = 1, Visible = false}, overlay)
local stainR = make("ImageLabel", {Name = "ManchaDer", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.79, 0.5), Size = UDim2.fromScale(0.42, 1), ImageRectOffset = Vector2.new(1024, 0), ImageRectSize = Vector2.new(-1024, 1024), Image = LADO, ImageColor3 = C.panel, ImageTransparency = 0.05, BackgroundTransparency = 1, Visible = false}, overlay)
local STAINS = {tecnicas = {0.46, 0.5}, estadisticas = {0.42, 0.59}, controles = {2.8, 0}, progreso = {2.8, 0}} -- ancho de cada mancha según la página
local stainView = "tecnicas"
local function paintStains(name)
	local new = name and name ~= stainView
	stainView = name or stainView
	local w = mode == "wide" and STAINS[stainView]
	stainL.Visible, stainR.Visible = w ~= nil and w ~= false, w ~= nil and w ~= false
	shadeLeft.Visible, shadeRight.Visible = not w and mode ~= "tall", not w
	if Menu.boardFrame then Menu.boardFrame.BackgroundTransparency = mode == "wide" and 1 or 0.03 end
	if not w then return end
	local t = new and 0.35 or 0
	TW(stainL, {Size = UDim2.fromScale(w[1], 1)}, t, ES.Quint)
	TW(stainR, {Size = UDim2.fromScale(w[2], 1), Position = UDim2.fromScale(1 - w[2] / 2, 0.5)}, t, ES.Quint)
end
shade(UDim2.fromScale(1, 0.4), UDim2.fromScale(0, 0.6), 270, 0.15)
shade(UDim2.fromScale(1, 0.2), UDim2.new(), 90, 0.35)
local blur = Lighting:FindFirstChild("KamehamehaMenuBlur") or make("BlurEffect", {Name = "KamehamehaMenuBlur", Size = 0, Enabled = true}, Lighting)

overlay.InputBegan:Connect(function(input)
	if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then Stage.dragging = input.Position.X end
end)
UserInputService.InputChanged:Connect(function(input)
	if not Menu.isOpen then return end
	if Stage.dragging and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
		Stage.Drag(input.Position.X - Stage.dragging)
		Stage.dragging = input.Position.X
	end
end)
UserInputService.InputEnded:Connect(function(input)
	if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then Stage.dragging = false end
end)

-- Cortinilla: tres franjas inclinadas cruzan la pantalla y, cuando la tapan, se cambia de cámara
local wipeGui = make("ScreenGui", {Name = "KamehamehaMenuWipe", ResetOnSpawn = false, DisplayOrder = 40, ScreenInsets = Enum.ScreenInsets.None, ZIndexBehavior = Enum.ZIndexBehavior.Sibling, Enabled = false}, pGui)
local wipeBars = {}
for i, col in ipairs({C.orange, C.text, C.panel}) do
	wipeBars[i] = make("Frame", {AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(-1.6, 0.5), Size = UDim2.fromScale(1.7, 2.2), Rotation = 14, BackgroundColor3 = col, BorderSizePixel = 0, ZIndex = i}, wipeGui)
end
local wipeId = 0
local function wipe(dir, atCover)
	wipeId += 1
	local my = wipeId
	if GuiService.ReducedMotionEnabled then wipeGui.Enabled = false atCover() return end
	wipeGui.Enabled = true
	for i, b in ipairs(wipeBars) do
		b.Position, b.Rotation = UDim2.fromScale(0.5 - 2.1 * dir, 0.5), 14 * dir
		TweenService:Create(b, TweenInfo.new(0.2, ES.Quad, ED.Out, 0, false, (i - 1) * 0.045), {Position = UDim2.fromScale(0.5, 0.5)}):Play()
	end
	task.delay(0.3, function()
		if my ~= wipeId then return end
		atCover()
		for i, b in ipairs(wipeBars) do
			TweenService:Create(b, TweenInfo.new(0.3, ES.Quad, ED.In, 0, false, (3 - i) * 0.05), {Position = UDim2.fromScale(0.5 + 2.1 * dir, 0.5)}):Play()
		end
		task.delay(0.42, function() if my == wipeId then wipeGui.Enabled = false end end)
	end)
end

local panel = make("Frame", {
	Name = "Panel", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(L.w, L.h),
	BackgroundTransparency = 1, Visible = false, ZIndex = 2,
	SelectionGroup = true, SelectionBehaviorUp = Enum.SelectionBehavior.Stop, SelectionBehaviorDown = Enum.SelectionBehavior.Stop,
	SelectionBehaviorLeft = Enum.SelectionBehavior.Stop, SelectionBehaviorRight = Enum.SelectionBehavior.Stop, -- con mando, el foco no se escapa
}, gui)
local panelScale = make("UIScale", {Scale = 1}, panel)
local tech = make("Frame", {Name = "Tecnicas", Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1}, panel)

local cardRefs = {} -- las tarjetas de técnicas (se llenan más abajo)

-- ── Cabecera: páginas y cerrar ──
local nav = make("Frame", {Name = "Paginas", AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 10), Size = UDim2.fromOffset(640, 44), BackgroundTransparency = 1, ZIndex = 6}, panel)
local navLayout = make("UIListLayout", {FillDirection = Enum.FillDirection.Horizontal, HorizontalAlignment = Enum.HorizontalAlignment.Center, Padding = UDim.new(0, 26), SortOrder = Enum.SortOrder.LayoutOrder}, nav)
local function navButton(i, title, onClick)
	local b = make("TextButton", {Name = title, LayoutOrder = i, Size = UDim2.new(0, 0, 1, 0), AutomaticSize = Enum.AutomaticSize.X, BackgroundTransparency = 1, Text = title,
		FontFace = F.title, TextSize = 25, TextColor3 = C.text, AutoButtonColor = false}, nav)
	b.BackgroundColor3 = C.card
	local traje = Tinta.boton(b, "tablon" .. (i % 3 + 1), "laca", 34) -- cada página es una placa de escamas; la abierta, laca encendida
	local grow = make("UIScale", {Scale = 1}, b)
	b.MouseEnter:Connect(function() TW(grow, {Scale = 1.08}, 0.15, ES.Back) end)
	b.MouseLeave:Connect(function() TW(grow, {Scale = 1}, 0.15) end)
	b.Activated:Connect(onClick)
	return function(on)
		b.BackgroundColor3 = on and C.orange or C.card
		TW(traje.letrero, {TextTransparency = on and 0 or 0.25}, 0.15)
		TW(traje.brasa, {ImageTransparency = on and 0.1 or 1}, 0.25)
	end
end
local closeBtn = make("TextButton", {Name = "Cerrar", AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -22, 0, 10), Size = UDim2.fromOffset(46, 46), BackgroundColor3 = C.card,
	Text = "X", FontFace = F.title, TextSize = 28, TextColor3 = C.text, AutoButtonColor = false, Rotation = 0, ZIndex = 6}, panel)
closeBtn.BackgroundTransparency, closeBtn.TextTransparency = 1, 1
Tinta.dojo("bola", nil, {Name = "Bola", Size = UDim2.fromScale(1.08, 1.08), ZIndex = 1}, closeBtn) -- cerrar es una esfera
text(closeBtn, {Text = "X", Size = UDim2.fromScale(1, 1), FontFace = F.title, TextSize = 24, TextColor3 = Color3.fromRGB(74, 10, 4), TextXAlignment = Enum.TextXAlignment.Center, ZIndex = 3})
closeBtn.MouseEnter:Connect(function() TW(closeBtn, {Rotation = 90}, 0.25, ES.Back) end)
closeBtn.MouseLeave:Connect(function() TW(closeBtn, {Rotation = 0}, 0.25, ES.Back) end)

-- ── Izquierda: título, las siete esferas y las técnicas de esa categoría ──
local left = make("Frame", {Name = "Izquierda", Position = UDim2.fromOffset(34, 60), Size = UDim2.new(0, 402, 1, -(60 + BAND)), BackgroundTransparency = 1}, tech)
local catTitle = text(left, {Name = "Titulo", Size = UDim2.new(1, 0, 0, 52), FontFace = F.title, TextSize = 52, TextScaled = true, Rotation = 0, ZIndex = 3})
local catTitleMax = make("UITextSizeConstraint", {MaxTextSize = 52}, catTitle)
inkEdge(catTitle, 4)
local catLine = make("Frame", {Name = "Filo", Visible = false, Position = UDim2.fromOffset(0, 54), Size = UDim2.new(1, 0, 0, 2), BackgroundColor3 = GOLD, BorderSizePixel = 0}, left)
make("UIGradient", {Transparency = NumberSequence.new(0, 1)}, catLine)
local balls = make("Frame", {Name = "Esferas", Position = UDim2.fromOffset(0, 58), Size = UDim2.new(1, 0, 0, 50), BackgroundTransparency = 1}, left)
local ballsLayout = make("UIListLayout", {FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 9), VerticalAlignment = Enum.VerticalAlignment.Center, SortOrder = Enum.SortOrder.LayoutOrder}, balls)
local tabBtns = {}
local switchTab -- se define más abajo
for i, cat in ipairs(categories) do
	local b = make("TextButton", {Name = cat.name, LayoutOrder = i, Size = UDim2.fromOffset(48, 48), BackgroundTransparency = 1, Text = "", AutoButtonColor = false}, balls)
	corner(b, 24)
	local halo = make("UIStroke", {Color = C.dark, Thickness = 1, ApplyStrokeMode = Enum.ApplyStrokeMode.Border}, b)
	local ball = SkillIcons.ball(b, math.clamp(i, 1, 7))
	local shade = make("Frame", {Size = UDim2.fromScale(1, 1), BackgroundColor3 = C.panel, BackgroundTransparency = 0.45, BorderSizePixel = 0, ZIndex = 4}, ball) -- las no elegidas, apagadas
	corner(shade, 40)
	tabBtns[cat.id] = {button = b, index = i, ball = ball, halo = halo, shade = shade, cat = cat}
	b.MouseEnter:Connect(function()
		if cat.id ~= activeTab then TW(shade, {BackgroundTransparency = 0.8}, 0.12) end
		catTitle.Text = cat.name:upper() -- al pasar por encima se lee qué es cada esfera
	end)
	b.MouseLeave:Connect(function()
		if cat.id ~= activeTab then TW(shade, {BackgroundTransparency = 0.45}, 0.12) end
		catTitle.Text = tabBtns[activeTab].cat.name:upper()
	end)
	b.Activated:Connect(function() switchTab(cat.id) end)
end
local list = make("ScrollingFrame", {Name = "Lista", Position = UDim2.fromOffset(-12, 118), Size = UDim2.new(1, 16, 1, -122), BackgroundTransparency = 1, BorderSizePixel = 0,
	ScrollBarThickness = 5, ScrollBarImageColor3 = GOLD, CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.Y}, left)
make("UIPadding", {PaddingTop = UDim.new(0, 4), PaddingBottom = UDim.new(0, 4), PaddingLeft = UDim.new(0, 12), PaddingRight = UDim.new(0, 10)}, list) -- margen: la tarjeta crece al pasar el ratón
local listGrid = make("UIGridLayout", {CellSize = UDim2.new(0.5, -5, 0, 66), CellPadding = UDim2.fromOffset(10, 9), SortOrder = Enum.SortOrder.LayoutOrder}, list)

-- Placa con tu nivel y tu poder de pelea, encima del personaje
local plate = make("TextLabel", {Name = "Placa", AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 8, 0, 66), Size = UDim2.fromOffset(370, 30), BackgroundColor3 = C.panel,
	BackgroundTransparency = 0.1, Text = "", RichText = true, FontFace = F.title, TextSize = 19, TextColor3 = C.text, ZIndex = 5}, tech)
corner(plate, 15)
local plateBar = Tinta.escamas({Name = "Experiencia", AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 1, -3), Size = UDim2.new(1, 14, 0, 15), ZIndex = 5}, {C.cyan}, plate) -- experiencia

-- ── Derecha: la ficha, en papel ──
local paperHolder = make("Frame", {Name = "Ficha", AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -34, 0, 68), Size = UDim2.new(0, 372, 1, -(68 + BAND + 10)), BackgroundTransparency = 1, ZIndex = 6}, tech) -- por delante de la cola de Shenlong
local backSheet = make("Frame", {Visible = false, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.new(1, 3, 1, 3), Rotation = 0, BackgroundColor3 = GOLD, BorderSizePixel = 0}, paperHolder)
corner(backSheet, 6)
make("UIGradient", {Rotation = 90, Transparency = NumberSequence.new({NumberSequenceKeypoint.new(0, 0.15), NumberSequenceKeypoint.new(0.35, 0.8), NumberSequenceKeypoint.new(1, 0.55)})}, backSheet) -- filo dorado que se apaga
local paper = make("Frame", {Size = UDim2.fromScale(1, 1), BackgroundColor3 = C.paper, BorderSizePixel = 0, ZIndex = 2}, paperHolder)
corner(paper, 5)
paper.BackgroundTransparency = 1
Tinta.dojo("hoja", nil, {Name = "Pergamino", Size = UDim2.new(1, 32, 1, 28), ZIndex = 1}, paper)
make("UIAspectRatioConstraint", {AspectRatio = 607 / 1024}, Tinta.img(Tinta.SHENLONG, Color3.fromRGB(150, 96, 60), {Name = "Aguada", AnchorPoint = Vector2.one, Position = UDim2.new(1, -8, 1, -20), Size = UDim2.fromScale(0.95, 0.86), ImageTransparency = 0.84, ZIndex = 2}, paper)) -- Shenlong en aguada, detrás del texto
local LETRA, SUAVE = Color3.fromRGB(44, 28, 16), Color3.fromRGB(112, 82, 52) -- tinta sobre el pergamino
sheen(paper, 1, 0.55)
local headName = text(paper, {Position = UDim2.fromOffset(94, 10), Size = UDim2.new(1, -108, 0, 42), FontFace = F.title, TextSize = 36, TextScaled = true, TextColor3 = LETRA, ZIndex = 3})
local headNameMax = make("UITextSizeConstraint", {MaxTextSize = 36, MinTextSize = 14}, headName)
local headKey = text(paper, {Position = UDim2.fromOffset(94, 54), Size = UDim2.new(1, -108, 0, 22), FontFace = F.bold, TextSize = 16, ZIndex = 3})
local headLine = make("ImageLabel", {Name = "Brochazo", Image = TRAZO, ImageColor3 = C.orange, BackgroundTransparency = 1, ZIndex = 3}, paper)
local detail = make("ScrollingFrame", {Name = "Texto", Position = UDim2.fromOffset(16, 90), Size = UDim2.new(1, -24, 1, -158), BackgroundTransparency = 1, BorderSizePixel = 0, ScrollBarThickness = 5,
	ScrollBarImageColor3 = SUAVE, CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.Y, ZIndex = 3}, paper)
make("UIPadding", {PaddingRight = UDim.new(0, 12), PaddingBottom = UDim.new(0, 8)}, detail)
make("UIListLayout", {Padding = UDim.new(0, 9), SortOrder = Enum.SortOrder.LayoutOrder}, detail)
local function paragraph(order, size, face, color)
	return text(detail, {LayoutOrder = order, Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, TextSize = size, FontFace = face or F.body, TextColor3 = color or LETRA,
		TextWrapped = true, RichText = true, TextYAlignment = Enum.TextYAlignment.Top})
end
local descLabel = paragraph(1, 17, F.bold)
local numbers = make("Frame", {LayoutOrder = 2, Size = UDim2.new(1, 0, 0, 54), BackgroundTransparency = 1}, detail)
make("UIListLayout", {FillDirection = Enum.FillDirection.Horizontal, HorizontalFlex = Enum.UIFlexAlignment.Fill, Padding = UDim.new(0, 8), SortOrder = Enum.SortOrder.LayoutOrder}, numbers)
local keyTiles = {}
for i = 1, 3 do
	local t = make("Frame", {LayoutOrder = i, Size = UDim2.new(0, 90, 1, 0), BackgroundTransparency = 1}, numbers)
	local value = text(t, {Size = UDim2.new(1, 0, 0, 34), FontFace = F.title, TextSize = 30, TextScaled = true, TextColor3 = C.orange})
	make("UITextSizeConstraint", {MaxTextSize = 30, MinTextSize = 9}, value)
	local name = text(t, {Position = UDim2.fromOffset(0, 33), Size = UDim2.new(1, 0, 0, 18), FontFace = F.bold, TextSize = 14, TextColor3 = SUAVE, TextTruncate = Enum.TextTruncate.AtEnd})
	keyTiles[i] = {frame = t, value = value, name = name}
end
local howHeader = paragraph(3, 21, F.title)
local howLabel = paragraph(4, 16, F.bold)
local statHeader = paragraph(5, 21, F.title)
local statLabel = paragraph(6, 16)
-- Elige los tres datos que deciden si equiparla y devuelve los que sobran
local KEY_ORDER = {{"^Daño"}, {"^Coste de ki", "^Ki para activarla"}, {"^Enfriamiento", "^Consumo"}}
local function paintKeyStats(stats)
	local used, picked = {}, {}
	for _, pats in ipairs(KEY_ORDER) do
		for i, sv in ipairs(stats) do
			if not used[i] and (sv[1]:find(pats[1]) or (pats[2] and sv[1]:find(pats[2]))) then
				used[i] = true
				table.insert(picked, sv)
				break
			end
		end
	end
	local rest = {}
	for i, sv in ipairs(stats) do
		if not used[i] then
			if #picked < 3 then table.insert(picked, sv) else table.insert(rest, sv) end
		end
	end
	for i, t in ipairs(keyTiles) do
		t.frame.Visible = picked[i] ~= nil
		if picked[i] then t.name.Text, t.value.Text = picked[i][1], picked[i][2] end
	end
	numbers.Visible = #picked > 0
	return rest
end
local function paperButton(name, color, max) -- placa de laca naranja (acción) o de madera oscura
	local b = make("TextButton", {Name = name, AnchorPoint = Vector2.new(0, 1), BackgroundTransparency = 1, BackgroundColor3 = color, Text = "", TextTransparency = 1, AutoButtonColor = false, ZIndex = 4}, paper)
	local piezas = {}
	for _, p in ipairs({"laca", "oscura"}) do piezas[p] = Tinta.dojo(p, nil, {Name = p, Size = UDim2.new(1, 8, 1, 8), ZIndex = 1}, b) end
	local l = text(b, {Name = "Letrero", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.new(1, -22, 1, -10), FontFace = F.title, TextScaled = true, TextXAlignment = Enum.TextXAlignment.Center, ZIndex = 3})
	make("UITextSizeConstraint", {MaxTextSize = max or 26}, l)
	inkEdge(l, 3.5)
	local grow = make("UIScale", {}, l)
	local function pinta()
		l.Text = b.Text
		piezas.laca.Visible = b.BackgroundColor3 == C.orange
		piezas.oscura.Visible = not piezas.laca.Visible
	end
	b:GetPropertyChangedSignal("Text"):Connect(pinta)
	b:GetPropertyChangedSignal("BackgroundColor3"):Connect(pinta)
	pinta()
	b.MouseEnter:Connect(function() TW(grow, {Scale = 1.09}, 0.12, ES.Back) end)
	b.MouseLeave:Connect(function() TW(grow, {Scale = 1}, 0.12) end)
	return b
end
local equipBtn = paperButton("Equipar", C.orange)
local moveBtn = paperButton("Mover", C.empty, 20)
moveBtn.Text = "CAMBIAR RANURA"

-- ── Abajo: tu equipo, sobre una franja de tinta ──
local band = make("Frame", {Name = "Equipo", AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.fromScale(0.5, 1), Size = UDim2.new(1, 0, 0, BAND), BackgroundTransparency = 1, ZIndex = 5}, tech)
local strip = make("Frame", {AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 10), Size = UDim2.new(1.4, 0, 1, 40), Rotation = 0, BackgroundColor3 = C.panel, BorderSizePixel = 0}, band)
strip.BackgroundTransparency = 0.05
make("UIGradient", {Rotation = 90, Transparency = NumberSequence.new({NumberSequenceKeypoint.new(0, 0.45), NumberSequenceKeypoint.new(0.6, 0.1), NumberSequenceKeypoint.new(1, 0)})}, strip)
make("UIGradient", {Color = ColorSequence.new({ColorSequenceKeypoint.new(0, Color3.new(0.1, 0.06, 0.02)), ColorSequenceKeypoint.new(0.5, Color3.new(1, 1, 1)), ColorSequenceKeypoint.new(1, Color3.new(0.1, 0.06, 0.02))})}, make("Frame", {Size = UDim2.new(1, 0, 0, 2), BackgroundTransparency = 1, BorderSizePixel = 0}, strip))
local loadout = make("Frame", {AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -6), Size = UDim2.new(0, 900, 0, 90), BackgroundTransparency = 1, ZIndex = 2}, band)
local vivoFila = Tinta.vivo("fila", {}, function() return panel.Visible and tech.Visible end, band) -- tumbado sobre tus ranuras: cabeza a la izquierda, cola a la derecha
local gearRail = vivoFila.marco
local loadoutLayout = make("UIListLayout", {FillDirection = Enum.FillDirection.Horizontal, HorizontalAlignment = Enum.HorizontalAlignment.Center, Padding = UDim.new(0, 8), SortOrder = Enum.SortOrder.LayoutOrder}, loadout)
local gear = {} -- [ranura] = {button, holder, tag, name, ring, shown}
local slotClicked -- se define más abajo
local function gearSlot(order, slotId)
	local b = make("TextButton", {Name = slotId, LayoutOrder = order, Size = UDim2.fromOffset(slotId == TRANSFORM_SLOT and 104 or 86, 90), BackgroundTransparency = 1, Text = "", AutoButtonColor = false}, loadout)
	local holder = make("Frame", {AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 22), Size = UDim2.new(1, 0, 0, 58), BackgroundTransparency = 1}, b)
	Tinta.dojo("tabla" .. (order * 2 % 3 + 1), nil, {Name = "Tabla", ZIndex = 0}, holder)
	local brasa = Tinta.dojo("brasa", Color3.fromRGB(255, 176, 64), {Name = "Brasa", ZIndex = 1, ImageTransparency = 1}, holder)
	local bola = Tinta.dojo("bola", nil, {Name = "Esfera", ZIndex = 3}, b)
	local cordon = Tinta.dojo("aro", C.dim, {Name = "Aro", ZIndex = 3}, b)
	local tag = text(b, {AnchorPoint = Vector2.new(0.5, 0.5), Size = UDim2.fromOffset(60, 22), FontFace = F.title, TextColor3 = Color3.fromRGB(74, 10, 4), TextXAlignment = Enum.TextXAlignment.Center, ZIndex = 4})
	local name = text(holder, {AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.63), Size = UDim2.new(1, -14, 0.48, 0), FontFace = F.title, TextSize = 17, TextScaled = true, TextWrapped = true, TextYAlignment = Enum.TextYAlignment.Center, TextXAlignment = Enum.TextXAlignment.Center, ZIndex = 4})
	make("UITextSizeConstraint", {MaxTextSize = 17, MinTextSize = 8}, name)
	local tipo = text(holder, {AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 0.965, 0), Size = UDim2.new(1, -12, 0.15, 0), FontFace = F.title, TextScaled = true, TextXAlignment = Enum.TextXAlignment.Center, ZIndex = 4})
	inkEdge(tipo, 3)
	inkEdge(name, 3)
	local pop = make("UIScale", {Scale = 1}, b)
	b.MouseEnter:Connect(function() TW(pop, {Scale = 1.07}, 0.12, ES.Back) end)
	b.MouseLeave:Connect(function() TW(pop, {Scale = 1}, 0.12) end)
	gear[slotId] = {pop = pop, button = b, holder = holder, tag = tag, name = name, brasa = brasa, bola = bola, cordon = cordon, tipo = tipo}
	b.Activated:Connect(function() slotClicked(slotId) end)
end
for i, key in ipairs(Abilities.slotKeys) do gearSlot(i, key.id) end
local gearGap = make("Frame", {LayoutOrder = 20, Size = UDim2.fromOffset(8, 90), BackgroundTransparency = 1}, loadout)
gearSlot(21, TRANSFORM_SLOT)

-- ── Tablón de las páginas Controles y Progreso ──
local boardHolder = make("Frame", {Name = "Tablon", AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 70), Size = UDim2.fromOffset(840, 450), BackgroundTransparency = 1, Visible = false}, panel)
local boardBack = make("Frame", {Visible = false, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.new(1, 3, 1, 3), Rotation = 0, BackgroundColor3 = GOLD, BackgroundTransparency = 0.45, BorderSizePixel = 0}, boardHolder)
corner(boardBack, 7)
local board = make("Frame", {Size = UDim2.fromScale(1, 1), BackgroundColor3 = C.panel, BorderSizePixel = 0, ZIndex = 2}, boardHolder)
corner(board, 6)
board.BackgroundTransparency = 0.03
Menu.boardFrame = board
local vivoRuge = Tinta.vivo("ruge", {AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.52), Size = UDim2.fromOffset(1000, 507), ZIndex = 1}, function() return panel.Visible and boardHolder.Visible end, board) -- Shenlong rugiendo detrás de Controles y Progreso
sheen(board, 1, 0.6)

-- Aviso corto dentro del menú
local toast = make("TextLabel", {AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -BAND - 4), Size = UDim2.fromOffset(0, 34), AutomaticSize = Enum.AutomaticSize.X, BackgroundColor3 = C.panel, BackgroundTransparency = 1,
	Text = "", FontFace = F.bold, TextSize = 18, TextColor3 = C.good, TextTransparency = 1, ZIndex = 20}, panel)
corner(toast, 17)
make("UIPadding", {PaddingLeft = UDim.new(0, 18), PaddingRight = UDim.new(0, 18)}, toast)
local toastId = 0
local function say(msg, color)
	toastId = toastId + 1
	local my = toastId
	toast.Text, toast.TextColor3 = msg, color or C.good
	toast.TextTransparency, toast.BackgroundTransparency = 0, 0.08
	local rest = home[toast] or toast.Position
	toast.Position = rest + UDim2.fromOffset(0, 16)
	TW(toast, {Position = rest}, 0.25, ES.Back)
	if color == C.warn then Stage.Sound("deny") end
	task.delay(2.2, function()
		if my == toastId then TW(toast, {TextTransparency = 1, BackgroundTransparency = 1}, 0.3) end
	end)
end

-- El nombre de la técnica vuela desde la ficha hasta su ranura y, al llegar, estalla el ki
local function flyToSlot(id, slotId)
	local ab, g = Abilities.get(id), gear[slotId]
	if not ab or not g or not panel.Visible then return end
	local function land()
		Stage.Sound("equip")
		vivoFila.pulso(1) -- al equipar, la luz le recorre el cuerpo
		Stage.Burst(ab.color, 0.75)
		g.pop.Scale = 1.35
		TW(g.pop, {Scale = 1}, 0.35, ES.Back)
		local wave = make("Frame", {AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, ZIndex = 6}, g.button:FindFirstChild("Aro") or g.holder)
		wave.Name = "Onda"
		corner(wave, 100)
		local st = make("UIStroke", {Color = ab.color, Thickness = 5}, wave)
		TW(wave, {Size = UDim2.fromScale(2, 2)}, 0.4)
		TW(st, {Transparency = 1, Thickness = 0}, 0.4)
		task.delay(0.42, wave.Destroy, wave)
	end
	if GuiService.ReducedMotionEnabled then land() return end
	local s = Menu.panelScale or 1
	local function rel(o) return (o.AbsolutePosition + o.AbsoluteSize / 2 - panel.AbsolutePosition) / s end
	local a, b = rel(headName), rel(g.holder)
	local ghost = text(panel, {AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(a.X, a.Y), Size = UDim2.fromOffset(L.paper - 30, L.head * 0.62), Text = ab.name, FontFace = F.title, TextScaled = true, TextColor3 = ab.color, TextXAlignment = Enum.TextXAlignment.Center, ZIndex = 30})
	local T = 0.34
	TweenService:Create(ghost, TweenInfo.new(T, ES.Quad, ED.In), {Position = UDim2.fromOffset(b.X, b.Y), Size = UDim2.fromOffset(L.slot, 22)}):Play()
	task.delay(T, function()
		ghost:Destroy()
		if Menu.isOpen then land() end
	end)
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
		say(string.format("%s lista: pulsa %s para transformarte.", ab.name, TKEY()), ab.color)
		refreshAll()
		notify(true)
		flyToSlot(id, TRANSFORM_SLOT)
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
	flyToSlot(id, slotId)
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
		Stage.Sound("remove")
		refreshAll()
		notify(true)
	end
end

-- ═════════════ Elegir ranura ═════════════
local armed = false -- true: el próximo clic en una ranura coloca ahí la técnica elegida
local function setArmed(on)
	armed = on
	for slotId, g in pairs(gear) do
		local glow = on and slotId ~= TRANSFORM_SLOT
		TW(g.holder, {Size = UDim2.new(1, glow and 4 or 0, 0, L.gear + (glow and 4 or 0))}, 0.2, ES.Back)
		TW(g.brasa, {ImageTransparency = glow and 0 or 1}, 0.2) -- las que puedes elegir arden
	end
	if not on and refreshAll then refreshAll() end
end
slotClicked = function(slotId)
	local id = bindings[slotId]
	if armed and slotId ~= TRANSFORM_SLOT and selectedId then
		armed = false
		equip(selectedId, slotId)
		setArmed(false)
	elseif id then -- sin nada en la mano: enseña la ficha de lo que hay
		switchTab(categoryOf(Abilities.get(id)), id)
	else
		say(slotId == TRANSFORM_SLOT and "Elige una transformación y pulsa EQUIPAR." or "Elige una técnica y pulsa EQUIPAR.", C.dim)
	end
end
equipBtn.Activated:Connect(function()
	local id = selectedId
	local ab = id and Abilities.get(id)
	if not ab then return end
	if armed then setArmed(false) return end
	if isLocked(id) then say("Se desbloquea en el nivel " .. ((Skills.skills[id] and Skills.skills[id].level) or "?") .. ".", C.warn) return end
	if #keysFor(id) > 0 then unequip(id) return end
	if isTransformation(ab) then equip(id, TRANSFORM_SLOT) return end
	for _, key in ipairs(Abilities.slotKeys) do
		if not bindings[key.id] then equip(id, key.id) return end
	end
	if Menu.locked then say("No puedes cambiar el equipo mientras usas una habilidad.", C.warn) return end
	setArmed(true)
	equipBtn.Text = "CANCELAR"
	say("¿A cuál reemplaza? Elígela aquí abajo.", GOLD)
end)
moveBtn.Activated:Connect(function()
	if armed then setArmed(false) return end
	setArmed(true)
	say("¿En qué ranura la quieres? Elígela aquí abajo.", GOLD)
end)

-- ═════════════ Ficha ═════════════
local cards = {}
local cardsByCategory = {}
for _, cat in ipairs(categories) do cardsByCategory[cat.id] = {} end

local C_MADERA = Color3.fromRGB(196, 190, 184) -- los tablones sin elegir, algo apagados
local function showDetail(id)
	local ab = Abilities.get(id)
	if not ab then return end
	local changed = selectedId ~= id
	if changed then
		detail.CanvasPosition = Vector2.zero -- cada ficha empieza por arriba
		if armed then selectedId = id setArmed(false) end
	end
	selectedId = id
	for cid, c in pairs(cards) do
		local on = (cid == id)
		TW(c.madera, {ImageColor3 = on and Color3.fromRGB(255, 226, 196) or C_MADERA}, 0.12)
		TW(c.brasa, {ImageTransparency = on and 0 or 1}, 0.15)
		if on and changed then -- un brillo cruza la tarjeta elegida
			c.shine.Offset = Vector2.new(-1, 0)
			TW(c.shine, {Offset = Vector2.new(1, 0)}, 0.5)
		end
	end
	if changed or headName.Text == "" then
		Stage.Tint(ab.color)
		Stage.Form(ab.category == TRANSFORM_CAT and id or nil) -- al mirar una transformación te ves transformado
	end
	headName.Text = ab.name
	descLabel.Text = ab.desc or ""

	local keys, locked, form = labelsFor(id), isLocked(id), isTransformation(ab)
	local on = #keys > 0
	if locked then
		headKey.Text = "Se desbloquea en el nivel " .. ((Skills.skills[id] and Skills.skills[id].level) or "?")
	else
		headKey.Text = on and ("Equipada en " .. table.concat(keys, " y ")) or "Sin equipar"
	end
	headKey.TextColor3 = locked and Color3.fromRGB(150, 36, 16) or (on and Color3.fromRGB(56, 96, 34) or SUAVE)

	equipBtn.Text = armed and "CANCELAR" or (locked and "BLOQUEADA") or (on and "QUITAR") or "EQUIPAR"
	equipBtn.BackgroundColor3 = (locked and C.card) or (on and C.empty) or C.orange
	moveBtn.Visible = on and not form
	local p = L.pad
	equipBtn.Position = UDim2.new(0, p, 1, -p + 2)
	equipBtn.Size = moveBtn.Visible and UDim2.new(0.5, -p - 5, 0, L.btn) or UDim2.new(1, -p * 2, 0, L.btn)
	moveBtn.Position = UDim2.new(0.5, 5, 1, -p + 2)
	moveBtn.Size = UDim2.new(0.5, -p - 5, 0, L.btn)

	local lines = {}
	for _, l in ipairs(ab.howto or {}) do lines[#lines + 1] = forDevice(l) end
	howHeader.Text = (#lines > 0) and "Cómo se usa" or ""
	howLabel.Text = table.concat(lines, "\n")
	howLabel.LineHeight = 1.12

	local sl = {}
	local function row(label, value) sl[#sl + 1] = string.format('<font color="#70522F">%s</font>  <b>%s</b>', label, value) end
	for _, sv in ipairs(paintKeyStats(Abilities.stats(id) or {})) do row(sv[1], sv[2]) end
	for _, d in ipairs(Abilities.tierData(id) or {}) do
		row(string.format("%s (%s)", d.name, d.charge), (d.dmgText or "") .. ((d.rangeText and d.rangeText ~= "") and ("  ·  " .. d.rangeText) or ""))
	end
	if Skills.skills[id] then
		local lvl = Menu.masteryLevel(id)
		row("Maestría", string.format("%d de %d", lvl, #Skills.MASTERY_STEPS))
	end
	for _, vid in ipairs(Skills.variantOrder) do
		local v = Skills.variants[vid]
		if v.base == id then
			row("Combo " .. v.name, Menu.triggerText(v) .. (Menu.variantUnlocked(vid) and "" or ("  (maestría " .. v.mastery .. ")")))
		end
	end
	statHeader.Text = (#sl > 0) and "Más datos" or ""
	statLabel.Text = table.concat(sl, "\n")
end

-- Tarjetas de la izquierda
cardRefs = cards
for i, ab in ipairs(Abilities.list) do
	local cat = categoryOf(ab)
	local btn = make("TextButton", {Name = ab.id, LayoutOrder = i, BackgroundColor3 = C.card, AutoButtonColor = false, Text = "", Visible = (cat == activeTab)}, list)
	corner(btn, 5)
	btn.BackgroundTransparency = 1
	local madera = Tinta.dojo("tablon" .. (i % 3 + 1), C_MADERA, {Name = "Madera", Size = UDim2.new(1, 6, 1, 6), ZIndex = 0}, btn)
	local brasa = Tinta.dojo("tablonbrasa", Color3.fromRGB(255, 176, 64), {Name = "Brasa", Size = UDim2.new(1, 6, 1, 6), ImageTransparency = 1, ZIndex = 1}, btn)
	sheen(btn, 1, 0.5, 0)
	local st = stroke(btn, C.dark, 0, 1)
	local wash = make("Frame", {Name = "Color", Visible = false, Size = UDim2.fromScale(1, 1), BackgroundColor3 = ab.color, BorderSizePixel = 0}, btn) -- la luz de la técnica entra por la izquierda
	corner(wash, 5)
	make("UIGradient", {Transparency = NumberSequence.new({NumberSequenceKeypoint.new(0, 0.5), NumberSequenceKeypoint.new(0.45, 0.9), NumberSequenceKeypoint.new(1, 1)})}, wash)
	local name = text(btn, {Position = UDim2.fromOffset(68, 7), Size = UDim2.new(1, -82, 0, 32), Text = ab.name, FontFace = F.title, TextSize = 21, TextScaled = true, TextWrapped = true})
	local nameMax = make("UITextSizeConstraint", {MaxTextSize = 21, MinTextSize = 11}, name)
	local state = text(btn, {Position = UDim2.fromOffset(68, 38), Size = UDim2.new(1, -82, 0, 20), FontFace = F.bold, TextSize = 14, TextTruncate = Enum.TextTruncate.AtEnd})
	-- etiqueta de papel con la tecla donde está equipada
	local tag = make("TextLabel", {AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -10, 0.5, 0), Size = UDim2.fromOffset(24, 24), AutomaticSize = Enum.AutomaticSize.X, BackgroundTransparency = 1,
		Text = "", FontFace = F.title, TextSize = 23, TextColor3 = C.cyan, Visible = false, ZIndex = 3}, btn)
	inkEdge(tag, 3)
	inkEdge(name, 3)
	make("UIPadding", {PaddingLeft = UDim.new(0, 5), PaddingRight = UDim.new(0, 5)}, tag)
	local gloss = make("Frame", {Name = "Brillo", Visible = false, Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.new(1, 1, 1), BorderSizePixel = 0, ZIndex = 2}, btn)
	corner(gloss, 5)
	local shine = make("UIGradient", {Rotation = 20, Offset = Vector2.new(-1, 0), Transparency = NumberSequence.new({NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.4, 1), NumberSequenceKeypoint.new(0.5, 0.45),
		NumberSequenceKeypoint.new(0.6, 1), NumberSequenceKeypoint.new(1, 1)})}, gloss)
	cards[ab.id] = {madera = madera, brasa = brasa, tag = tag, shine = shine, color = ab.color, nameMax = nameMax, button = btn, stroke = st, category = cat, state = state, name = name}
	table.insert(cardsByCategory[cat], ab.id)
	local scale = make("UIScale", {Scale = 1}, btn)
	cards[ab.id].scale = scale
	btn.MouseEnter:Connect(function() -- la que señalas crece
		if selectedId ~= ab.id then TW(madera, {ImageColor3 = Color3.new(1, 1, 1)}, 0.1) end
		if Controls.device == "keyboard" then Stage.Sound("hover") end
		TW(scale, {Scale = 1.04}, 0.12, ES.Back)
	end)
	btn.MouseLeave:Connect(function()
		if selectedId ~= ab.id then TW(madera, {ImageColor3 = C_MADERA}, 0.1) end
		TW(scale, {Scale = 1}, 0.12)
	end)
	btn.Activated:Connect(function() Stage.Sound("select") showDetail(ab.id) end)
end

-- ═════════════ Cambio de esfera ═════════════
local function paintTabs()
	for catId, d in pairs(tabBtns) do
		local on = (catId == activeTab)
		TW(d.ball, {Size = on and UDim2.fromScale(1.16, 1.16) or UDim2.fromScale(0.94, 0.94)}, 0.22, ES.Back)
		TW(d.shade, {BackgroundTransparency = on and 1 or 0.45}, 0.15)
		d.halo.Color, d.halo.Thickness, d.halo.Transparency = on and C.text or C.dark, on and 2.5 or 1, on and 0 or 0.6
	end
	catTitle.Text = tabBtns[activeTab].cat.name:upper()
end
-- Las tarjetas de la esfera elegida saltan una detrás de otra
local function popCards()
	if GuiService.ReducedMotionEnabled then return end
	for i, id in ipairs(cardsByCategory[activeTab] or {}) do
		local s = cards[id].scale
		s.Scale = 0.6
		TweenService:Create(s, TweenInfo.new(0.24, ES.Back, ED.Out, 0, false, (i - 1) * 0.03), {Scale = 1}):Play()
	end
end
switchTab = function(tabId, pick)
	if tabId ~= activeTab then
		Stage.Swing((tabBtns[tabId].index > tabBtns[activeTab].index) and 9 or -9)
		Stage.Levitate(tabId == TRANSFORM_CAT)
		if Menu.isOpen then Stage.Sound("page", 1.25) end
		activeTab = tabId
		paintTabs()
		list.CanvasPosition = Vector2.zero
		for _, c in pairs(cards) do c.button.Visible = (c.category == tabId) end
		pick = pick or (cardsByCategory[tabId] and cardsByCategory[tabId][1])
		popCards()
	end
	if pick then showDetail(pick) end
end
paintTabs()

local function paintGear()
	for slotId, g in pairs(gear) do
		local id = bindings[slotId]
		local ab = id and Abilities.get(id)
		if g.shown ~= (id or "") then
			g.shown = id or ""
		end
		g.tag.Text = keyText(slotId)
		g.name.Text = ab and ((Abilities.barName and Abilities.barName[id]) or ab.name):gsub("%-\n", ""):gsub("\n", " ") or (slotId == TRANSFORM_SLOT and "Forma" or "Libre")
		g.name.TextColor3 = ab and C.text or C.dim
		g.cordon.ImageColor3 = ab and TIPO[ab.category] or C.dim
		g.tipo.TextColor3, g.tipo.Text = g.cordon.ImageColor3, ab and ROTULO[ab.category] or ""
	end
end

refreshAll = function()
	for _, key in ipairs(Abilities.slotKeys) do paintSlot(key.id) end
	local fab = bindings[TRANSFORM_SLOT] and Abilities.get(bindings[TRANSFORM_SLOT])
	forma.nameLabel.Text, forma.nameLabel.TextColor3, forma.keyLabel.Text = fab and fab.name or "Sin forma", fab and C.text or C.dim, TKEY()
	paintGear()
	for id, c in pairs(cards) do
		local ks, locked = labelsFor(id), isLocked(id)
		c.state.Text = locked and ("Nivel " .. ((Skills.skills[id] and Skills.skills[id].level) or "?")) or ""
		c.state.TextColor3 = C.warn
		c.tag.Visible, c.tag.Text = #ks > 0, table.concat(ks, " ")
		c.name.TextTransparency = locked and 0.45 or 0
		local x, room = 18, (#ks > 0) and 46 or 16
		c.name.Position = UDim2.fromOffset(x, locked and 4 or 5)
		c.name.Size = UDim2.new(1, -x - room, 0, locked and L.card * 0.52 or L.card - 10) -- sin segunda línea, el nombre va centrado
		c.state.Position, c.state.Size = UDim2.new(0, x, 0.56, 0), UDim2.new(1, -x - 10, 0, 18)
	end
	if selectedId then showDetail(selectedId) end
end

-- ═════════════ Ajuste a la pantalla (móvil) ═════════════
local function fitScreen()
	local cam = workspace.CurrentCamera
	local vp = cam and cam.ViewportSize or Vector2.new(1280, 720)
	Menu.screenScale = math.clamp(math.min(vp.X / 900, vp.Y / 560), 0.55, 1)
	-- la barra de 8 ranuras nunca se sale de la pantalla
	-- en táctil solo hay 4 ranuras por página: sobra sitio para hacerlas más grandes, sin llegar a la palanca ni al salto
	local touch = Controls.device == "touch"
	local want = (touch and math.clamp(Tinta.escala() * 1.33, 0.7, 1) or Tinta.escala()) * Controls.prefs.scale -- en táctil un poco más, para el dedo
	hotbarScale.Scale = math.min(want, touch and (vp.X - 290) / hotbar.Size.X.Offset or (vp.Y - 90) / (hotbar.Size.Y.Offset + 156)) -- 156: lo que asoman la cabeza y la cola
	HUD.SetBarHeight(touch and hotbar.Size.Y.Offset * hotbarScale.Scale or 0)
	-- el menú ocupa toda la pantalla: se elige el diseño que toca y se escala entero
	local size = gui.AbsoluteSize
	if size.X < 1 then size = vp end
	local was = mode
	mode = (size.X < size.Y) and "tall" or (size.Y < 520 and "compact") or "wide"
	L = LAYOUTS[mode]
	BAND = L.band
	local s = math.clamp(math.min(size.X / L.w, size.Y / L.h), 0.2, 1.7)
	Menu.panelScale = s
	local W, H = size.X / s, size.Y / s
	panel.Size = UDim2.fromOffset(W, H)
	panelScale.Scale = s
	local inset = (GuiService:GetGuiInset().Y + 2) / s -- los botones de Roblox están arriba a la izquierda
	local m = L.m
	local function put(o, pos, sz)
		home[o] = pos
		o.Position = pos
		if sz then o.Size = sz end
	end

	-- cabecera
	local navY = (mode == "tall") and inset or (mode == "compact" and 4 or 10)
	local closeW = (mode == "wide") and 46 or 38
	put(nav, (mode == "tall") and UDim2.new(0.5, -closeW / 2 - 4, 0, navY) or UDim2.new(0.5, 0, 0, navY), UDim2.fromOffset(640, L.navH))
	navLayout.Padding = UDim.new(0, L.navGap)
	for _, b in ipairs(nav:GetChildren()) do if b:IsA("TextButton") then b.TextSize = L.nav end end
	put(closeBtn, UDim2.new(1, (mode == "wide") and -22 or -10, 0, navY), UDim2.fromOffset(closeW, closeW))
	local under = navY + L.navH + 8
	local top = (mode == "tall") and math.floor(H * 0.42) or math.max(under, inset)

	-- técnicas: lista, ficha y equipo
	put(left, UDim2.fromOffset(m, top), UDim2.new(0, L.left, 1, -(top + BAND)))
	catTitle.Size, catTitleMax.MaxTextSize = UDim2.new(1, 0, 0, L.title + 4), L.title
	catLine.Position = UDim2.fromOffset(0, L.title + 4)
	local y = L.title + ((mode == "wide") and 17 or 11)
	balls.Position, balls.Size = UDim2.fromOffset(0, y), UDim2.new(1, 0, 0, L.ball + 2)
	ballsLayout.Padding = UDim.new(0, L.ballGap)
	for _, d in pairs(tabBtns) do d.button.Size = UDim2.fromOffset(L.ball, L.ball) end
	y += L.ball + ((mode == "wide") and 12 or 8)
	list.Position, list.Size = UDim2.fromOffset(-12, y), UDim2.new(1, 16, 1, -y - 4)
	listGrid.CellSize = (L.cols == 2) and UDim2.new(0.5, -5, 0, L.card) or UDim2.new(1, 0, 0, L.card)
	listGrid.CellPadding = UDim2.fromOffset(10, (mode == "wide") and 9 or 6)
	for _, c in pairs(cardRefs) do
		c.nameMax.MaxTextSize = L.font
	end
	local paperTop = (mode == "tall") and top + 10 or under + ((mode == "wide") and 14 or 10)
	put(paperHolder, UDim2.new(1, -m, 0, paperTop), UDim2.new(0, L.paper, 1, -(paperTop + BAND + 16)))
	local hx = L.pad + 2
	headName.Position, headName.Size = UDim2.fromOffset(hx, L.pad - 5), UDim2.new(1, -hx - 12, 0, L.head * 0.62)
	headNameMax.MaxTextSize = L.headFont
	headKey.Position, headKey.Size, headKey.TextSize = UDim2.fromOffset(hx, L.pad - 5 + L.head * 0.62), UDim2.new(1, -hx - 12, 0, 20), L.body - 1
	headLine.Position, headLine.Size = UDim2.fromOffset(hx, L.pad - 5 + L.head * 0.62 + 20), UDim2.new(0.62, 0, 0, 9)
	detail.Position, detail.Size = UDim2.fromOffset(L.pad, L.pad + L.head + 6), UDim2.new(1, -L.pad - 6, 1, -(L.pad * 2 + L.head + L.btn + 12))
	descLabel.TextSize, howLabel.TextSize, statLabel.TextSize = L.body, L.body - 1, L.body - 1
	put(band, UDim2.fromScale(0.5, 1), UDim2.new(1, 0, 0, BAND))
	loadout.Size = UDim2.new(1, 0, 0, L.gear + 32)
	loadoutLayout.Padding = UDim.new(0, L.slotGap)
	gearGap.Size = UDim2.fromOffset((mode == "tall") and 0 or 8, 10)
	for slotId, g in pairs(gear) do
		g.button.Size = UDim2.fromOffset(slotId == TRANSFORM_SLOT and L.form or L.slot, L.gear + 32)
		g.holder.Size = UDim2.new(1, 0, 0, L.gear)
		local centro, d = UDim2.new(0.5, 0, 0, 22 + L.gear * 0.08), math.floor(L.gear * 0.46)
		g.bola.Position, g.cordon.Position, g.tag.Position = centro, centro, centro
		g.bola.Size, g.cordon.Size = UDim2.fromOffset(d, d), UDim2.fromOffset(d + 1, d + 1)
		g.tag.TextSize = mode == "wide" and 21 or 16
	end
	local lomo -- a qué altura llegan las púas, desde abajo
	do
		local ancho = #Abilities.slotKeys * (L.slot + L.slotGap) + L.form + L.slotGap + gearGap.Size.X.Offset
		local w = math.min(ancho * 1.31, W - 8)
		local x = math.clamp((W - ancho) / 2 - w * 0.214, 4, W - w - 4)
		gearRail.Size = UDim2.fromOffset(w, w * 0.15)
		lomo = L.gear + 28 + 13 * w / 543
		gearRail.Position = UDim2.new(0, x, 1, -6 - L.gear - 32 + 10 - w * 0.15 * 0.652) -- el cuerpo pasa justo por encima de las placas
	end

	-- el personaje va en el hueco que dejan los paneles (en fracciones de la pantalla)
	local full = backGui.AbsoluteSize
	if full.X < 1 then full = vp end
	local off = gui.AbsolutePosition - backGui.AbsolutePosition
	local function frameAt(name, x0, y0, x1, y1, wide)
		local h = math.min(y1 - y0, (x1 - x0) * wide)
		Stage.SetFrame(name, ((x0 + x1) / 2 * s + off.X) / full.X, ((y0 + y1) / 2 * s + off.Y) / full.Y, h * s / full.Y)
	end
	if mode == "tall" then frameAt("tecnicas", 0, under + 30, W, top - 6, 1.4)
	else frameAt("tecnicas", m + L.left, under + 24, W - m - L.paper, H - BAND + 6, 1.65) end
	local gapX = (mode == "tall") and W / 2 or (m + L.left + W - m - L.paper) / 2
	put(plate, UDim2.new(0, gapX, 0, (mode == "tall") and top - 40 or H - math.max(BAND + 30, lomo + 37)))
	plate.TextSize = (mode == "wide") and 19 or 16
	plate.Size = UDim2.fromOffset((mode == "wide") and 370 or 270, 28)
	Menu.shortPlate = mode ~= "wide"
	if Menu.PaintLevel then Menu.PaintLevel() end
	home[toast] = UDim2.new(0, gapX, 0, under + 36)
	Stage.SetFrame("controles", 0.5, 0.5, 0.95)
	Stage.SetFrame("progreso", 0.5, 0.5, 0.95)
	put(boardHolder, UDim2.new(0.5, 0, 0, under + 2), UDim2.fromOffset(math.min(W - 24, (mode == "wide") and 1180 or 860), H - under - ((mode == "wide") and 26 or 14)))
	do -- llena el tablón sin salirse
		local bw, bh = boardHolder.Size.X.Offset, boardHolder.Size.Y.Offset
		local w = math.min(bw * 1.06, bh * 1000 / 507 * 1.1)
		vivoRuge.marco.Size, vivoRuge.ojoTam = UDim2.fromOffset(w, w * 0.507), w * 0.08
		vivoFila.ojoTam = gearRail.Size.X.Offset * 0.03
	end
	paintStains()
	if Menu.stats then
		local x0, y0, x1, y1 = Menu.stats.Layout(mode, W, H, under, inset)
		frameAt("estadisticas", x0, y0, x1, y1, 1.9)
	end
	if Menu.layoutPages then Menu.layoutPages(mode) end
	if was ~= mode and refreshAll and selectedId then refreshAll() end
end
fitScreen()
if workspace.CurrentCamera then
	workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(fitScreen)
end
gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(fitScreen)

-- ═════════════ Barra según dispositivo y preferencias ═════════════
-- Teclado / mando: las 8 ranuras. Táctil: 4 por página + botón para cambiar de página.
local touchPage = 1
local layoutHotbar
local pagina = make("TextButton", {Name = "Pagina", AnchorPoint = Vector2.new(1, 0), Position = UDim2.fromScale(1, 0), Size = UDim2.new(0, 70, 1, 0), BackgroundTransparency = 1, AutoButtonColor = false, Text = "", Visible = false}, hotbar) -- solo en táctil: enseña las otras cuatro
local paginaTabla = Tinta.dojo("tabla2", nil, {ZIndex = 0}, pagina)
local paginaTxt = make("TextLabel", {Position = UDim2.fromOffset(4, 6), Size = UDim2.new(1, -8, 1, -8), BackgroundTransparency = 1, Text = "", FontFace = F.title, TextSize = 19, TextColor3 = C.text, ZIndex = 3}, pagina)
make("UIStroke", {Color = C.dark, Thickness = 1.3, Transparency = 0.15}, paginaTxt)
pagina.Activated:Connect(function()
	touchPage = 3 - touchPage
	layoutHotbar()
end)

layoutHotbar = function()
	local touch = (Controls.device == "touch")
	local prefs = Controls.prefs
	local n = 0
	local function acomodar(s, visible)
		s.button.Visible = visible
		s.tabla.ImageTransparency = prefs.alpha
		if visible then n += 1 end
	end
	for i, key in ipairs(Abilities.slotKeys) do acomodar(slots[key.id], (not touch) or (math.ceil(i / 4) == touchPage)) end
	acomodar(forma, not touch)
	pagina.Visible, shen.Visible = touch, not touch
	vivo.alfa(prefs.alpha)
	paginaTabla.ImageTransparency, paginaTxt.Text = prefs.alpha, "MÁS\n" .. touchPage .. " / 2"
	listaLayout.FillDirection, listaLayout.Wraps = touch and Enum.FillDirection.Horizontal or Enum.FillDirection.Vertical, touch
	if touch then
		lista.Size = UDim2.new(0, SLOT_W * 2 + SLOT_GAP, 1, 0)
		hotbar.Size = UDim2.fromOffset(SLOT_W * 2 + SLOT_GAP * 2 + 70, SLOT_H * 2 + SLOT_GAP)
	else
		lista.Size = UDim2.fromScale(1, 1)
		hotbar.Size = UDim2.fromOffset(SLOT_W, n * SLOT_H + (n - 1) * SLOT_GAP)
	end
	fitScreen()
	if prefs.hx and prefs.hy then -- posición libre (arrastrada por el jugador), sin que se salga de la pantalla
		local vp = workspace.CurrentCamera.ViewportSize
		local mx = math.min(hotbar.Size.X.Offset * hotbarScale.Scale / 2 / vp.X, 0.5)
		local my = math.min(hotbar.Size.Y.Offset * hotbarScale.Scale / 2 / vp.Y, 0.5)
		hotbar.AnchorPoint, hotbar.Position = Vector2.new(0.5, 0.5), UDim2.fromScale(math.clamp(prefs.hx, mx, 1 - mx), math.clamp(prefs.hy, my, 1 - my))
	elseif touch then
		hotbar.AnchorPoint, hotbar.Position = Vector2.new(0.5, 1), UDim2.new(0.5, 0, 1, -4)
	elseif prefs.pos == "left" then -- encima de tu panel
		hotbar.AnchorPoint, hotbar.Position = Vector2.new(0, 1), UDim2.new(0, 14, 1, -30 - 140 * Tinta.escalaPanel())
	else
		hotbar.AnchorPoint, hotbar.Position = Vector2.new(1, 1), UDim2.new(1, -8, 1, -10 - math.ceil(26 * hotbarScale.Scale)) -- sitio para la cola
	end
	fitScreen()
end

if workspace.CurrentCamera then -- al cambiar el tamaño de la ventana la barra vuelve a su esquina
	workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(function() layoutHotbar() end)
end

-- ═════════════ Abrir / cerrar ═════════════
-- Mientras el menú está abierto se esconden las demás pantallas y el personaje real no camina
local hiddenGuis, coreWas, hpConn, lastHit = {}, {}, nil, 0
local function setWorldUi(on)
	if not on then
		table.clear(hiddenGuis)
		for _, g in ipairs(pGui:GetChildren()) do
			if g:IsA("ScreenGui") and g.Enabled and g ~= gui and g ~= backGui and g ~= wipeGui then
				hiddenGuis[g] = true
				g.Enabled = false
			end
		end
	else
		for g in pairs(hiddenGuis) do if g.Parent then g.Enabled = true end end
		table.clear(hiddenGuis)
	end
	for _, t in ipairs({Enum.CoreGuiType.Chat, Enum.CoreGuiType.PlayerList}) do
		pcall(function()
			if not on then
				coreWas[t] = StarterGui:GetCoreGuiEnabled(t)
				if coreWas[t] then StarterGui:SetCoreGuiEnabled(t, false) end
			elseif coreWas[t] then
				coreWas[t] = nil
				StarterGui:SetCoreGuiEnabled(t, true)
			end
		end)
	end
	pcall(function()
		local controls = require(player:WaitForChild("PlayerScripts"):WaitForChild("PlayerModule")):GetControls()
		if on then controls:Enable() else controls:Disable() end
	end)
end
local function slideIn(o, from, delay)
	local goal = home[o]
	o.Position = goal + from
	TweenService:Create(o, TweenInfo.new(0.42, ES.Back, ED.Out, 0, false, delay), {Position = goal}):Play()
end
local function present() -- la pantalla ya está tapada por la cortinilla: se cambia al escenario
	local cam = workspace.CurrentCamera
	if panel.Visible or (cam and cam.CameraType == Enum.CameraType.Scriptable) then
		if not panel.Visible then Menu.isOpen = false end
		return
	end
	fitScreen()
	setWorldUi(false)
	overlay.Visible, panel.Visible, hotbar.Visible = true, true, false
	Stage.Open(player.Character)
	Stage.Levitate(activeTab == TRANSFORM_CAT and tech.Visible)
	GuiService.SelectedObject = (Controls.device == "gamepad" and cards[selectedId]) and cards[selectedId].button or nil
	if not GuiService.ReducedMotionEnabled then -- cada parte entra por su lado
		popCards()
		slideIn(left, UDim2.fromOffset(-520, 0), 0.05)
		slideIn(paperHolder, UDim2.fromOffset(520, 0), 0.12)
		slideIn(band, UDim2.fromOffset(0, 170), 0.18)
		slideIn(nav, UDim2.fromOffset(0, -90), 0.2)
		slideIn(closeBtn, UDim2.fromOffset(0, -90), 0.26)
		if Menu.stats then Menu.stats.Enter() end
	end
	local hum = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
	if hum then
		local hp = hum.Health
		hpConn = hum.HealthChanged:Connect(function(v)
			if v < hp - 0.5 and os.clock() - lastHit > 3 then
				lastHit = os.clock()
				say("¡Te están atacando! Cierra el menú para pelear.", C.warn)
			end
			hp = v
		end)
	end
end
local function dismiss()
	if not panel.Visible then return end
	if hpConn then hpConn:Disconnect() hpConn = nil end
	Stage.Close()
	overlay.Visible, panel.Visible, hotbar.Visible = false, false, true
	setWorldUi(true)
end
local function setOpen(open)
	if open == Menu.isOpen then return end
	local cam = workspace.CurrentCamera
	if open and not panel.Visible and cam and cam.CameraType == Enum.CameraType.Scriptable then return end -- en plena cinemática no se abre
	Menu.isOpen = open
	GuiService.SelectedObject = nil
	if open then
		Stage.Sound("open")
	else
		Stage.Sound("close")
		if Menu.CancelCapture then Menu.CancelCapture() end
		if armed then setArmed(false) end
	end
	TW(blur, {Size = open and (Menu.blurSize or 0) or 0}, 0.2)
	wipe(open and 1 or -1, function()
		if Menu.isOpen then present() else dismiss() end
	end)
end
player.CharacterAdded:Connect(function(char) -- si reapareces con el menú abierto, se cambia el personaje del escenario
	if not Menu.isOpen then return end
	char:WaitForChild("HumanoidRootPart", 10)
	task.wait(1)
	if char == player.Character then Stage.Refresh(char) end
end)

function Menu.Open()   setOpen(true)  end
function Menu.Close()  setOpen(false) end
function Menu.Toggle() setOpen(not Menu.isOpen) end
closeBtn.Activated:Connect(Menu.Close)
HUD.onMenu = Menu.Toggle -- la esfera de arriba a la izquierda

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
	HUD.ApplyPrefs(Controls.prefs, Controls.device == "touch" and Controls.combosEnabled, Controls.device == "touch")
	layoutHotbar()
	refreshAll()
end
HUD.onChoque = function(on) hotbar.Visible = not on and not panel.Visible end -- durante el choque solo se ve el choque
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
local MenuStats = require(script.Parent.MenuStats)
MenuStats.Init(Menu, {Tinta = Tinta, Stage = Stage, panel = panel, make = make, corner = corner, stroke = stroke, C = C, F = F, text = text, inkEdge = inkEdge})
Menu.stats = MenuStats
local pointCount -- número junto a "Estadísticas" en la cabecera
function Menu.PaintLevel()
	local d = Menu.data
	local lv, st, free = d.level or 1, d.stats or {}, d.points or 0
	local falta = d.xpNext and d.xpNext - (d.xp or 0)
	plate.Text = string.format('Nivel %d   <font color="#EE6C2C">Poder %s</font>%s', lv, MenuStats.dots(Skills.battlePower(lv, st)), falta and not Menu.shortPlate and string.format('   <font color="#A8A092">Faltan %s de EXP</font>', MenuStats.dots(math.max(falta, 1))) or "")
	plateBar.pon(1, falta and math.clamp(1 - falta / math.max(d.xpNext - d.xpCur, 1), 0, 1) or 1)
	HUD.SetPoints(free)
	HUD.SetPower(MenuStats.dots(Skills.battlePower(lv, st)))
	Stage.SetStats(st)
	local b = nav:FindFirstChild("Estadísticas")
	if b then
		if not pointCount then
			pointCount = make("TextLabel", {AnchorPoint = Vector2.new(0, 0), Position = UDim2.new(1, -4, 0, -4), Size = UDim2.fromOffset(22, 22), AutomaticSize = Enum.AutomaticSize.X, BackgroundColor3 = C.red, FontFace = F.title,
				TextSize = 15, TextColor3 = C.text, ZIndex = 7}, b)
			corner(pointCount, 11)
			make("UIPadding", {PaddingLeft = UDim.new(0, 5), PaddingRight = UDim.new(0, 5)}, pointCount)
		end
		pointCount.Visible, pointCount.Text = free > 0, tostring(free)
	end
end
-- Qué se ve en cada página: el personaje sale en Técnicas y en Estadísticas
function Menu.SetView(name)
	local t = (name == "tecnicas")
	paintStains(name)
	tech.Visible = t
	local prog = name == "progreso" -- en Progreso manda el Shenlong del nivel: el del fondo queda en penumbra
	vivoRuge.tono(prog and Color3.fromRGB(44, 44, 44) or Color3.fromRGB(104, 104, 104), prog and 0.2 or 0.34)
	if not t and armed then setArmed(false) end
	Stage.View(name)
	Stage.Levitate(t and activeTab == TRANSFORM_CAT)
	Menu.blurSize = (name == "controles" or name == "progreso") and 14 or 0
	TW(blur, {Size = Menu.isOpen and Menu.blurSize or 0}, 0.3)
	MenuStats.Show(name == "estadisticas")
	if not Menu.isOpen or GuiService.ReducedMotionEnabled then return end
	Stage.Sound("page")
	if t then
		slideIn(left, UDim2.fromOffset(-120, 0), 0)
		slideIn(paperHolder, UDim2.fromOffset(120, 0), 0)
		slideIn(band, UDim2.fromOffset(0, 130), 0)
		popCards()
	elseif Menu.blurSize > 0 then
		slideIn(boardHolder, UDim2.fromOffset(0, 60), 0)
		vivoRuge.pulso(1, 1.4)
	end
end
local Pages = require(script.Parent.MenuPages)
Pages.Init(Menu, {
	Tinta = Tinta, visible = function() return panel.Visible end, board = board, boardHolder = boardHolder, technique = tech, navButton = navButton, F = F,
	make = make, corner = corner, stroke = stroke, C = C, bindings = bindings, hotbar = hotbar,
})

fitScreen()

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
		Menu.PaintLevel()
		if data.level then
			local span = (data.xpNext or data.xp) - data.xpCur
			HUD.SetLevel(data.level, (span > 0) and (data.xp - data.xpCur) / span or 1, data.xpNext and data.xpNext - data.xp or nil)
		end
		refreshAll()
		notify(false)
		Pages.Refresh()
	end)
	request:FireServer()
end)

return Menu
