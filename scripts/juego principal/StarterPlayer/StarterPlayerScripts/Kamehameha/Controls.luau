--[[
====================================================
Kamehameha / Controls.lua  (ModuleScript)
====================================================
Capa de entrada ÚNICA para teclado, mando y pantalla táctil.
Traduce teclas / botones a ACCIONES lógicas ("Slot1".."Slot8", "Transform",
"KiCharge", "Fly", "Menu"); el resto del juego solo conoce acciones.

  Controls.onAction(fn)          fn(accion, empezo)   pulsar / soltar
  Controls.onChanged(fn)         cambió un control, el perfil o el dispositivo
  Controls.device                "keyboard" | "gamepad" | "touch"  (cambia solo durante la sesión)
  Controls.label(accion [, dev]) texto para mostrar ("Q", "LB+X", "□"...)
  Controls.conflict(dev, accion, tecla)  -> acción que ya usa esa tecla
  Controls.assign(dev, accion, tecla, intercambiar)
  Controls.applyProfile(nombre) / Controls.reset()
  Controls.capture(fn)           la próxima tecla/botón va a fn(nombre, dev) (editor de controles)
  Controls.modifierDown()        ¿está pulsado el modificador de combos?
  Controls.combosEnabled / Controls.setCombos(bool)
  Controls.prefs / Controls.setPrefs(tabla)   tamaño, transparencia y posición del HUD
  Controls.apply(controles, prefs)            datos guardados que manda el servidor

dev: "kb" (teclado) o "pad" (mando). Las reglas de qué tecla es válida están
en ReplicatedStorage.SkillsConfig; el servidor las vuelve a aplicar al guardar.
]]

local UserInputService  = game:GetService("UserInputService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local player = game:GetService("Players").LocalPlayer
local Skills = require(ReplicatedStorage:WaitForChild("SkillsConfig"))

local Controls = {}

local initial = Skills.sanitizeControls(nil)
Controls.kb, Controls.pad = initial.kb, initial.pad
Controls.profile = initial.profile
Controls.custom = initial.custom -- perfiles propios: {{name, kb, pad}, ...}
Controls.combosEnabled = initial.combos
Controls.prefs = Skills.sanitizePrefs(nil)
Controls.device = "keyboard"

local actionCbs, changedCbs = {}, {}
function Controls.onAction(fn) table.insert(actionCbs, fn) end
function Controls.onChanged(fn) table.insert(changedCbs, fn) end
local function fireChanged()
	for _, f in ipairs(changedCbs) do task.spawn(f) end
end
local function fireAction(action, began)
	for _, f in ipairs(actionCbs) do task.spawn(f, action, began) end
end

-- tecla -> acción (se reconstruye al cambiar un control)
local maps = {kb = {}, pad = {}}
local function rebuild()
	for _, dev in ipairs({"kb", "pad"}) do
		local m = {}
		for action, key in pairs(Controls[dev]) do
			if key ~= "" then m[key] = action end
		end
		maps[dev] = m
	end
end
rebuild()

-- ═════ Guardado (el servidor limpia y guarda) ═════
local pushToken = 0
local function push()
	pushToken = pushToken + 1
	local my = pushToken
	task.delay(0.4, function() -- agrupa varios cambios seguidos en un solo envío
		if my ~= pushToken then return end
		local remotes = ReplicatedStorage:FindFirstChild("KamehamehaRemotes")
		local evt = remotes and remotes:FindFirstChild("UpdateControls")
		if evt then
			evt:FireServer({kb = Controls.kb, pad = Controls.pad, profile = Controls.profile, combos = Controls.combosEnabled,
				custom = Controls.custom}, Controls.prefs)
		end
	end)
end

-- ═════ Etiquetas ═════
local KB_NAMES = {One = "1", Two = "2", Three = "3", Four = "4", Five = "5", Six = "6", Seven = "7", Eight = "8", Nine = "9", Zero = "0",
	LeftAlt = "Alt", LeftShift = "Shift", RightAlt = "AltGr", RightShift = "Shift D", RightControl = "Ctrl D", CapsLock = "Bloq", Minus = "-", Equals = "=",
	LeftBracket = "[", RightBracket = "]", Semicolon = ";", Quote = "'", Comma = ",", Period = ".", BackSlash = "\\",
	MouseButton1 = "Clic izq.", MouseButton2 = "Clic der.", MouseButton3 = "Rueda"}
local XBOX = {ButtonA = "A", ButtonB = "B", ButtonX = "X", ButtonY = "Y", ButtonL1 = "LB", ButtonR1 = "RB", ButtonL2 = "LT", ButtonR2 = "RT",
	ButtonL3 = "LS", ButtonR3 = "RS", DPadUp = "↑", DPadDown = "↓", DPadLeft = "←", DPadRight = "→"}
local PLAYSTATION = {ButtonA = "✕", ButtonB = "○", ButtonX = "□", ButtonY = "△", ButtonL1 = "L1", ButtonR1 = "R1", ButtonL2 = "L2", ButtonR2 = "R2",
	ButtonL3 = "L3", ButtonR3 = "R3", DPadUp = "↑", DPadDown = "↓", DPadLeft = "←", DPadRight = "→"}

-- No se asume mando de Xbox: Roblox dice cómo se llama el botón A en el mando conectado
local function padNames()
	-- pruebas en Studio: Players.LocalPlayer:SetAttribute("DevPad", "ps") muestra los símbolos de PlayStation
	if game:GetService("RunService"):IsStudio() and game:GetService("Players").LocalPlayer:GetAttribute("DevPad") == "ps" then return PLAYSTATION end
	local ok, name = pcall(function() return UserInputService:GetStringForKeyCode(Enum.KeyCode.ButtonA) end)
	if ok and name == "ButtonCross" then return PLAYSTATION end
	return XBOX
end

function Controls.keyName(dev, key)
	if not key or key == "" then return "—" end
	if dev == "pad" then return padNames()[key] or key end
	return KB_NAMES[key] or key
end

function Controls.label(action, dev)
	dev = dev or ((Controls.device == "gamepad") and "pad") or ((Controls.device == "touch") and "touch") or "kb"
	if dev == "touch" then return "" end
	if dev == "pad" then
		local i = Skills.slotIndex[action]
		if i and i > 4 then -- ranuras 5-8 = Página + botón de la ranura 1-4
			local base, page = Controls.pad["Slot" .. (i - 4)], Controls.pad.Page
			if not base or base == "" or not page or page == "" then return "" end
			return Controls.keyName("pad", page) .. "+" .. Controls.keyName("pad", base)
		end
		local key = Controls.pad[action]
		return (key and key ~= "") and Controls.keyName("pad", key) or ""
	end
	local key = Controls.kb[action]
	return (key and key ~= "") and Controls.keyName("kb", key) or ""
end

-- ¿La acción existe en ese dispositivo? (p. ej. "Página" solo en mando; ranuras 5-8 no tienen botón propio en mando)
function Controls.has(dev, action)
	return Skills.defaultControls[dev][action] ~= nil
end

-- ═════ Reasignación ═════
function Controls.validKey(dev, key)
	return ((dev == "kb") and Skills.allowedKeys or Skills.allowedPad)[key] == true
end

function Controls.conflict(dev, action, key)
	local other = maps[dev][key]
	if other and other ~= action then return other end
	return nil
end

-- swap = true: la acción que tenía esa tecla recibe la tecla vieja de `action`; si no, queda sin asignar
function Controls.assign(dev, action, key, swap)
	if not Controls.has(dev, action) or not Controls.validKey(dev, key) then return false end
	local map = Controls[dev]
	local other = Controls.conflict(dev, action, key)
	if other then map[other] = swap and (map[action] or "") or "" end
	map[action] = key
	Controls.profile = "Personalizado"
	rebuild()
	push()
	fireChanged()
	return true
end

function Controls.applyProfile(name)
	for _, p in ipairs(Skills.profiles) do
		if p.name == name then
			Controls.kb = Skills.sanitizeControls({kb = p.kb}).kb
			Controls.profile = name
			rebuild()
			push()
			fireChanged()
			return true
		end
	end
	return false
end

-- ── Perfiles propios con nombre (máx. Skills.MAX_CUSTOM_PROFILES) ──
-- Guarda los controles actuales (teclado y mando). Si el nombre ya existe, lo reemplaza.
function Controls.saveCustom(name)
	name = Skills.cleanProfileName(name)
	if not name then return false, "Escribe un nombre para el perfil." end
	for _, p in ipairs(Skills.profiles) do
		if p.name == name then return false, "Ese nombre es de una plantilla: usa otro." end
	end
	if name == "Personalizado" then return false, "Usa otro nombre." end
	local entry = {name = name, kb = table.clone(Controls.kb), pad = table.clone(Controls.pad)}
	local replaced = false
	for i, c in ipairs(Controls.custom) do
		if c.name == name then
			Controls.custom[i] = entry
			replaced = true
		end
	end
	if not replaced then
		if #Controls.custom >= Skills.MAX_CUSTOM_PROFILES then
			return false, "Ya tienes " .. Skills.MAX_CUSTOM_PROFILES .. " perfiles: borra uno primero."
		end
		table.insert(Controls.custom, entry)
	end
	Controls.profile = name
	push()
	fireChanged()
	return true
end

function Controls.applyCustom(index)
	local c = Controls.custom[index]
	if not c then return false end
	local d = Skills.sanitizeControls({kb = c.kb, pad = c.pad})
	Controls.kb, Controls.pad, Controls.profile = d.kb, d.pad, c.name
	rebuild()
	push()
	fireChanged()
	return true
end

function Controls.deleteCustom(index)
	local c = table.remove(Controls.custom, index)
	if not c then return false end
	if Controls.profile == c.name then Controls.profile = "Personalizado" end
	push()
	fireChanged()
	return true
end

function Controls.reset()
	local d = Skills.sanitizeControls(nil)
	Controls.kb, Controls.pad, Controls.profile = d.kb, d.pad, d.profile
	rebuild()
	push()
	fireChanged()
end

function Controls.setCombos(on)
	Controls.combosEnabled = on and true or false
	push()
	fireChanged()
end

function Controls.setPrefs(p)
	Controls.prefs = Skills.sanitizePrefs(p)
	push()
	fireChanged()
end

-- Datos guardados que llegan del servidor al entrar
function Controls.apply(saved, prefs)
	local d = Skills.sanitizeControls(saved)
	Controls.kb, Controls.pad, Controls.profile, Controls.combosEnabled = d.kb, d.pad, d.profile, d.combos
	Controls.custom = d.custom
	Controls.prefs = Skills.sanitizePrefs(prefs)
	rebuild()
	fireChanged()
end

-- ═════ Entrada ═════
local captureFn
local held = {}          -- [nombre de la entrada] = acción que empezó (para soltar la misma aunque cambie el mapa)
local pageDown, modDown = false, false
local touchMod = false   -- botón COMBO en pantalla táctil (vale para la siguiente técnica)

function Controls.capture(fn) captureFn = fn end
function Controls.capturing() return captureFn ~= nil end

function Controls.modifierDown() return modDown or touchMod end
function Controls.setTouchModifier(on) touchMod = on and true or false end
function Controls.touchModifier() return touchMod end

local function isPad(input)
	local n = input.KeyCode.Name
	return input.UserInputType.Name:sub(1, 7) == "Gamepad" or n:sub(1, 6) == "Button" or n:sub(1, 4) == "DPad"
end

-- Nombre de la entrada: tecla, botón del mando o botón del ratón (nil = no interesa)
local function inputName(input)
	local t = input.UserInputType
	if t == Enum.UserInputType.MouseButton1 or t == Enum.UserInputType.MouseButton2 or t == Enum.UserInputType.MouseButton3 then
		return t.Name, "kb"
	end
	if input.KeyCode == Enum.KeyCode.Unknown then return nil end
	if input.KeyCode == Enum.KeyCode.MouseMiddleButton then return "MouseButton3", "kb" end -- la rueda, según cómo la informe Roblox
	if isPad(input) then return input.KeyCode.Name, "pad" end
	if t == Enum.UserInputType.Keyboard then return input.KeyCode.Name, "kb" end
	return nil
end

UserInputService.InputBegan:Connect(function(input, processed)
	if game:GetService("Players").LocalPlayer:GetAttribute("Creando") then return end
	local name, dev = inputName(input)
	if not name then return end

	if captureFn then -- el editor de controles está esperando una tecla
		if name == "MouseButton1" then return end -- el clic izquierdo sigue sirviendo para usar el menú
		local fn = captureFn
		captureFn = nil
		fn(name, dev)
		return
	end

	-- un aviso en pantalla ("pulsa H / X para...") se queda con su tecla; en la escena del dragón no se ataca
	if player:GetAttribute("EnEscena") or player:GetAttribute(dev == "pad" and "AvisoPad" or "AvisoKb") == name then return end

	local action = maps[dev][name]
	if action == "Page" then pageDown = true return end
	if action == "Modifier" then modDown = true return end
	-- R3 siempre llega "procesado": lo reservamos nosotros (ver updateR3)
	if (processed and name ~= "ButtonR3") or not action then return end
	if dev == "pad" and pageDown then
		local i = Skills.slotIndex[action]
		if i and i <= 4 then action = "Slot" .. (i + 4) end
	end
	held[name] = action
	fireAction(action, true)
end)

UserInputService.InputEnded:Connect(function(input)
	local name, dev = inputName(input)
	if not name then return end
	local action = maps[dev][name]
	if action == "Page" then pageDown = false end
	if action == "Modifier" then modDown = false end
	local started = held[name]
	if started then
		held[name] = nil
		fireAction(started, false)
	end
end)

-- La cámara de Roblox usa R3 para el zoom del mando: se lo quitamos mientras alguna acción del juego
-- lo tenga asignado. Va por ContextActionService porque es lo que usan los scripts de cámara de este
-- juego (un InputContext con Sink no los frena, comprobado).
local ContextActionService = game:GetService("ContextActionService")
local function updateR3()
	ContextActionService:UnbindAction("KamehamehaR3")
	if maps.pad.ButtonR3 then
		ContextActionService:BindActionAtPriority("KamehamehaR3", function() return Enum.ContextActionResult.Sink end,
			false, 5000, Enum.KeyCode.ButtonR3)
	end
end
updateR3()
Controls.onChanged(updateR3)

-- al perder el foco de la ventana no llegan los "soltar": se sueltan a mano
UserInputService.WindowFocusReleased:Connect(function()
	pageDown, modDown = false, false
	for kc, action in pairs(held) do
		held[kc] = nil
		fireAction(action, false)
	end
end)

-- ═════ Dispositivo: se detecta por la última entrada y puede cambiar en plena sesión ═════
local function deviceOf(t)
	local n = t.Name
	if n:sub(1, 7) == "Gamepad" then return "gamepad" end
	if n == "Touch" then return "touch" end
	if n == "Keyboard" or n:sub(1, 5) == "Mouse" then return "keyboard" end
	return nil
end

local function setDevice(d)
	if d and d ~= Controls.device then
		Controls.device = d
		fireChanged()
	end
end

-- Para pruebas: fuerza un dispositivo ("keyboard" | "gamepad" | "touch") o nil para volver a automático
local forced
function Controls.forceDevice(d)
	forced = d
	setDevice(d or deviceOf(UserInputService:GetLastInputType()) or "keyboard")
end

if game:GetService("RunService"):IsStudio() then
	-- Players.LocalPlayer:SetAttribute("DevDevice", "gamepad" | "touch" | "keyboard" | "")
	local plr = game:GetService("Players").LocalPlayer
	plr:GetAttributeChangedSignal("DevDevice"):Connect(function()
		local d = plr:GetAttribute("DevDevice")
		Controls.forceDevice((d == "gamepad" or d == "touch" or d == "keyboard") and d or nil)
	end)
end

Controls.device = deviceOf(UserInputService:GetLastInputType())
	or ((UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled) and "touch" or "keyboard")
UserInputService.LastInputTypeChanged:Connect(function(t)
	if not forced then setDevice(deviceOf(t)) end
end)
UserInputService.GamepadConnected:Connect(fireChanged)    -- puede cambiar Xbox <-> PlayStation
UserInputService.GamepadDisconnected:Connect(fireChanged)

return Controls
