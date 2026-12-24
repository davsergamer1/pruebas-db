--[[
====================================================
Kamehameha / UI.lua  (ModuleScript)
====================================================
La interfaz: barra de carga y contador de cooldown, con
gradiente animado, glow pulsante y animaciones de
entrada/salida. Es pura presentación — no decide cuándo
se puede disparar, eso lo maneja Main.client.lua.
]]

local Players       = game:GetService("Players")
local RunService    = game:GetService("RunService")
local TweenService  = game:GetService("TweenService")

local player = Players.LocalPlayer
local CFG = require(script.Parent.Config)
local ES, ED = Enum.EasingStyle, Enum.EasingDirection

local function TW(obj, props, t, sty, dir)
	local tw = TweenService:Create(obj, TweenInfo.new(t or 0.3, sty or ES.Quad, dir or ED.Out), props)
	tw:Play()
	return tw
end

local UI = {}

local screenGui = Instance.new("ScreenGui")
screenGui.Name         = "KamehamehaGui"
screenGui.ResetOnSpawn = false
screenGui.Parent       = player:WaitForChild("PlayerGui")

local Tinta = require(script.Parent.Tinta)
local chargeFrame = Instance.new("Frame")
chargeFrame.Size             = UDim2.new(0, 340, 0, 6)
chargeFrame.BackgroundTransparency = 1
chargeFrame.Position         = UDim2.new(0.5, 0, 0.7, 0)
chargeFrame.AnchorPoint      = Vector2.new(0.5, 0.5)
chargeFrame.BackgroundColor3 = Color3.fromRGB(18, 16, 14)
chargeFrame.BorderSizePixel  = 0
chargeFrame.Visible          = false
chargeFrame.Parent           = screenGui

local chargeCorner = Instance.new("UICorner")
chargeCorner.CornerRadius = UDim.new(0, 0)
chargeCorner.Parent = chargeFrame

-- Glow: un UIStroke que pulsa de transparencia (marco luminoso)
local chargeStroke = Instance.new("UIStroke")
chargeStroke.Thickness = 2
chargeStroke.Enabled = false
chargeStroke.Color = Color3.new(0.4, 0.85, 1)
chargeStroke.Transparency = 0.3
chargeStroke.Parent = chargeFrame

local chargeBar = Instance.new("Frame")
chargeBar.Size             = UDim2.new(0,0,1,0)
chargeBar.BackgroundColor3 = Color3.new(0.3,0.75,1)
chargeBar.BorderSizePixel  = 0
chargeBar.Parent           = chargeFrame

local chargeBarCorner = Instance.new("UICorner")
chargeBarCorner.CornerRadius = UDim.new(0, 0)
chargeBarCorner.Parent = chargeBar

-- barra fina: el color de la técnica se va llenando
local chargeTinta = Tinta.img(Tinta.PLANO, Tinta.INK, {ImageTransparency = 0.4, ZIndex = 0}, chargeFrame)
chargeBar.BackgroundTransparency, chargeBar.ClipsDescendants = 1, true
local chargePinta = Tinta.img(Tinta.PLANO, Tinta.JADE2, nil, chargeBar)

local chargeLabel = Instance.new("TextLabel")
chargeLabel.Size                   = UDim2.new(1,0,0,24)
chargeLabel.BackgroundTransparency = 1
chargeLabel.Text                   = "0%"
chargeLabel.ZIndex                 = 3
chargeLabel.TextColor3             = Color3.new(1,1,1)
chargeLabel.TextSize               = 22
chargeLabel.TextXAlignment = Enum.TextXAlignment.Right
chargeLabel.FontFace               = Font.new("rbxasset://fonts/families/Oswald.json", Enum.FontWeight.Bold)
chargeLabel.Position = UDim2.fromOffset(0, -28)
chargeLabel.Parent                 = chargeFrame
local chargeBorde = Instance.new("UIStroke")
chargeBorde.Color, chargeBorde.Transparency, chargeBorde.Parent = Tinta.INK, 0.45, chargeLabel

-- marcas de 25/50/75 % (niveles rápido / medio / completo)
for _, f in ipairs({0.25, 0.5, 0.75}) do
	local tick_ = Instance.new("Frame")
	tick_.Size = UDim2.new(0, 2, 1, 0)
	tick_.Position = UDim2.new(f, -1, 0, 0)
	tick_.BackgroundColor3 = Tinta.INK
	tick_.BorderSizePixel = 0
	tick_.ZIndex = 2
	tick_.Parent = chargeFrame
end

local hintLabel = Instance.new("TextLabel")
hintLabel.Size = UDim2.new(1, 0, 0, 18)
hintLabel.Position = UDim2.new(0, 0, 0, -23)
hintLabel.TextXAlignment = Enum.TextXAlignment.Left
hintLabel.BackgroundTransparency = 1
hintLabel.Text = "Suelta la tecla para disparar"
hintLabel.TextColor3 = Color3.fromRGB(180, 215, 255)
hintLabel.FontFace = Font.new("rbxasset://fonts/families/TitilliumWeb.json", Enum.FontWeight.Bold)
hintLabel.TextSize = 16
local hintBorde = Instance.new("UIStroke")
hintBorde.Color, hintBorde.Thickness, hintBorde.Parent = Tinta.INK, 1, hintLabel
hintLabel.Parent = chargeFrame

-- Coloca la barra de carga (y su texto de ayuda) por encima de `px` píxeles desde abajo (lo llama HUD)
function UI.SetChargeBottom(px)
	chargeFrame.Position = UDim2.new(0.5, 0, 1, -(px + 36))
end

UI.chargeHook = nil -- Menu.lua: rellena la ranura de la barra mientras carga
UI.cooldownHook = nil -- Menu.lua lo reemplaza para dibujar el cooldown en la barra de habilidades

local cooldownLabel = Instance.new("TextLabel")
cooldownLabel.Size                   = UDim2.new(0,220,0,30)
cooldownLabel.Position               = UDim2.new(0.5,-110,0.88,0)
cooldownLabel.BackgroundTransparency = 1
cooldownLabel.Text                   = "[Q] Kamehameha"
cooldownLabel.TextColor3             = Color3.new(0.5,0.85,1)
cooldownLabel.TextScaled             = true
cooldownLabel.Font                   = Enum.Font.GothamBold
-- (sin Parent: el letrero "[Q] Kamehameha" ya no se muestra; el enfriamiento sale en la barra de habilidades)

local barConn, cdConn, gradConn, strokeConn
local maxShown = false

function UI.HideLegacyCooldown()
	cooldownLabel.Visible = false
end

-- Muestra y anima la barra de carga durante `duration` segundos.
-- tint (opcional): color de la técnica; sin él, azul
function UI.BeginChargeBar(duration, hintFn, tint)
	if barConn then barConn:Disconnect() end
	if gradConn then gradConn:Disconnect() end
	if strokeConn then strokeConn:Disconnect() end

	local base = tint or Color3.new(0.2, 0.5, 1)
	chargePinta.ImageColor3 = base
	hintLabel.TextColor3 = Tinta.HUESO
	chargeLabel.TextColor3 = Tinta.HUESO
	chargeFrame.Visible = true
	chargeFrame.Size = UDim2.new(0, 220, 0, 6)
	chargeBar.Size = UDim2.new(0,0,1,0)
	maxShown = false
	chargeLabel.Text = "0%"
	hintLabel.Text = "Suelta la tecla para disparar"
	-- Pop-in: entra con un pequeño rebote en vez de aparecer de golpe
	TW(chargeFrame, {Size = UDim2.new(0, 340, 0, 6)}, 0.25, ES.Back, ED.Out)

	local startTime = tick()
	barConn = RunService.Heartbeat:Connect(function()
		local t = math.min((tick()-startTime)/duration, 1)
		chargeBar.Size = UDim2.new(t, 0, 1, 0)
		-- cuanto más cargado, más tiembla
		local temblor = math.max(t - 0.5, 0) * 5
		chargeLabel.Position = UDim2.fromOffset((math.random() - 0.5) * temblor, -28 + (math.random() - 0.5) * temblor)
		if UI.chargeHook then UI.chargeHook(t) end
		if t < 1 then
			chargeLabel.Text = string.format("%d%%", math.floor(t * 100))
			local pw = CFG.powerFromCharge(t * CFG.CHARGE_TIME)
			hintLabel.Text = hintFn and hintFn(t) or string.format("%s, alcance %d", CFG.tierName(pw), math.floor(CFG.beamLengthFor(pw)))
		else
			if not maxShown then
				maxShown = true
				chargeLabel.Text = "¡MAX!"
				hintLabel.Text = hintFn and hintFn(1) or string.format("Completo, alcance %d", math.floor(CFG.beamLengthFor(1)))
			end
			chargePinta.ImageColor3 = base:Lerp(Tinta.HUESO, 0.25 + 0.25 * math.sin(tick() * 14))
		end
	end)

end

function UI.EndChargeBar()
	if UI.chargeHook then UI.chargeHook(nil) end
	if barConn then barConn:Disconnect() end
	if gradConn then gradConn:Disconnect() end
	if strokeConn then strokeConn:Disconnect() end
	-- Pop-out: se achica y desvanece en vez de desaparecer de golpe
	TW(chargeFrame, {Size = UDim2.new(0, 120, 0, 6)}, 0.18, ES.Back, ED.In)
	task.delay(0.18, function()
		chargeFrame.Visible = false
	end)
end

-- Cuenta regresiva del cooldown; llama a onReady() cuando termina.
function UI.BeginCooldown(duration, onReady)
	if cdConn then cdConn:Disconnect() end
	local cdStart = tick()
	local total = duration
	cdConn = RunService.Heartbeat:Connect(function()
		local remaining = duration - (tick()-cdStart)
		if UI.cooldownHook then UI.cooldownHook(math.max(remaining, 0), total) end
		if remaining <= 0 then
			cooldownLabel.Text = "[Q] Kamehameha"
			cooldownLabel.TextColor3 = Color3.new(0.5,0.85,1)
			cdConn:Disconnect()
			-- Flash breve cuando vuelve a estar disponible
			TW(cooldownLabel, {TextColor3 = Color3.new(1,1,1)}, 0.1)
			task.delay(0.1, function()
				TW(cooldownLabel, {TextColor3 = Color3.new(0.5,0.85,1)}, 0.3)
			end)
			if onReady then onReady() end
		else
			cooldownLabel.Text = string.format("Enfriando: %.1fs", remaining)
			cooldownLabel.TextColor3 = Color3.new(0.7,0.7,0.7)
		end
	end)
end

-- Vuelve todo al estado inicial (usado cuando el servidor rechaza el pedido)
function UI.Reset()
	if UI.chargeHook then UI.chargeHook(nil) end
	if barConn then barConn:Disconnect() end
	if cdConn then cdConn:Disconnect() end
	if gradConn then gradConn:Disconnect() end
	if strokeConn then strokeConn:Disconnect() end
	chargeFrame.Visible = false
	if UI.cooldownHook then UI.cooldownHook(0, 1) end
	cooldownLabel.Text = "[Q] Kamehameha"
	cooldownLabel.TextColor3 = Color3.new(0.5,0.85,1)
end

-- Texto grande tipo anime: KA / ME / HA / ME y el ¡¡HAAAAA!! final
local shoutLabel = Instance.new("TextLabel")
shoutLabel.Size                   = UDim2.new(0, 360, 0, 110)
shoutLabel.Position               = UDim2.new(0.5, 0, 0.3, 0)
shoutLabel.AnchorPoint            = Vector2.new(0.5, 0.5)
shoutLabel.BackgroundTransparency = 1
shoutLabel.TextTransparency       = 1
shoutLabel.TextScaled             = true
shoutLabel.Font                   = Enum.Font.GothamBlack
shoutLabel.TextColor3             = Color3.new(1, 1, 1)
shoutLabel.Text                   = ""
shoutLabel.Parent                 = screenGui

local shoutStroke = Instance.new("UIStroke")
shoutStroke.Thickness    = 4
shoutStroke.Color        = Color3.new(0.1, 0.45, 1)
shoutStroke.Transparency = 1
shoutStroke.Parent       = shoutLabel

local shoutId = 0
local SHOUT_FONT = Font.new("rbxasset://fonts/families/Oswald.json", Enum.FontWeight.Bold)
function UI.Shout(text, big, hold, color)
	shoutId = shoutId + 1
	local my = shoutId
	local w, h = big and 400 or 230, big and 84 or 60
	if hold then w = 760 end -- grito largo (AAAAAAH): mas ancho y dura 'hold' segundos
	shoutLabel.Text = text
	shoutLabel.FontFace = SHOUT_FONT
	shoutLabel.Size = UDim2.new(0, w * 0.7, 0, h * 0.7)
	shoutLabel.TextTransparency = 0
	shoutStroke.Transparency = 0
	shoutStroke.Color = Tinta.INK
	shoutLabel.TextColor3 = Tinta.HUESO
	-- golpe de texto: aparece inclinado y grande, rebota y se endereza
	shoutStroke.Thickness = 1.5
	TW(shoutLabel, {Size = UDim2.new(0, w, 0, h), Rotation = 0}, 0.22, ES.Quint, ED.Out)
	TW(shoutStroke, {Thickness = 1}, 0.25, ES.Quad, ED.Out)
	task.delay(hold or (big and 0.9 or 0.35), function()
		if my ~= shoutId then return end
		TW(shoutLabel, {TextTransparency = 1}, 0.4)
		TW(shoutStroke, {Transparency = 1}, 0.4)
	end)
end

-- Subida de nivel: un círculo de pincel se dibuja girando, cae el número y debajo lo que ganaste
local nivel
function UI.Nivel(n, ganado)
	if nivel then nivel:Destroy() end
	local alto = screenGui.AbsoluteSize.Y
	local marco = Instance.new("Frame")
	marco.Name, marco.BackgroundTransparency = "Nivel", 1
	marco.AnchorPoint, marco.Position, marco.Size = Vector2.new(0.5, 0.5), UDim2.fromScale(0.5, 0.33), UDim2.fromOffset(620, 330)
	marco.Parent = screenGui
	nivel = marco
	local esc = Instance.new("UIScale")
	esc.Scale = math.clamp(alto / 720, 0.6, 1.15)
	esc.Parent = marco
	local centro = UDim2.new(0.5, 0, 0, 130)
	local mancha = Tinta.img(Tinta.DISCO, Tinta.INK, {Position = centro, Size = UDim2.fromOffset(120, 120), ImageTransparency = 1, ZIndex = 2}, marco)
	local aro = Tinta.img(Tinta.ENSO, Tinta.HUESO, {Position = centro, Size = UDim2.fromOffset(420, 420), Rotation = -250, ImageTransparency = 1, ZIndex = 3}, marco)
	local function texto(t, tam, pos, alt)
		local l = Instance.new("TextLabel")
		l.BackgroundTransparency, l.FontFace, l.TextColor3, l.Text, l.TextSize = 1, SHOUT_FONT, Tinta.HUESO, t, tam
		l.AnchorPoint, l.Position, l.Size, l.ZIndex = Vector2.new(0.5, 0.5), pos, UDim2.fromOffset(600, alt), 4
		l.Parent = marco
		return l
	end
	local num = texto(tostring(n), 78, centro + UDim2.fromOffset(0, 12), 100)
	local numEsc = Instance.new("UIScale")
	numEsc.Scale = 0
	numEsc.Parent = num
	local rotulo = texto("NIVEL", 24, centro + UDim2.fromOffset(-60, -48), 28)
	rotulo.TextTransparency, rotulo.TextColor3 = 1, Tinta.JADE2
	Tinta.tw(mancha, {Size = UDim2.fromOffset(172, 172), ImageTransparency = 0.35}, 0.5)
	Tinta.tw(aro, {Size = UDim2.fromOffset(212, 212), Rotation = 0, ImageTransparency = 0}, 0.6, ES.Quint, nil, 0.1)
	Tinta.tw(numEsc, {Scale = 1}, 0.4, ES.Back, nil, 0.3)
	Tinta.tw(rotulo, {TextTransparency = 0, Position = centro + UDim2.fromOffset(0, -48)}, 0.35, ES.Quint, nil, 0.45)
	local todo = {mancha, aro}
	local letras = {num, rotulo}
	for i, linea in ipairs(ganado or {}) do
		local y = 238 + (i - 1) * 38
		local t = texto(linea, 23, UDim2.new(0.5, -50, 0, y), 30)
		t.TextTransparency = 1
		local largo = math.min(t.TextBounds.X + 90, 620)
		local b = Tinta.img(Tinta.TRAZO, Tinta.INK, {Position = UDim2.new(0.5, 0, 0, y), Size = UDim2.fromOffset(0, 44), ZIndex = 2}, marco)
		Tinta.tw(b, {Size = UDim2.fromOffset(largo, 44)}, 0.35, ES.Quint, nil, 0.55 + i * 0.12)
		Tinta.tw(t, {TextTransparency = 0, Position = UDim2.new(0.5, 0, 0, y)}, 0.35, ES.Back, nil, 0.62 + i * 0.12)
		table.insert(todo, b)
		table.insert(letras, t)
	end
	task.delay(2.6 + #(ganado or {}) * 0.5, function()
		if nivel ~= marco then return end
		nivel = nil
		for _, o in ipairs(todo) do Tinta.tw(o, {ImageTransparency = 1}, 0.4, ES.Quad) end
		for _, o in ipairs(letras) do Tinta.tw(o, {TextTransparency = 1}, 0.25, ES.Quad) end
		Tinta.tw(marco, {Position = UDim2.fromScale(0.5, 0.29)}, 0.4, ES.Quad, ED.In)
		task.wait(0.45)
		marco:Destroy()
	end)
end

-- Líneas de velocidad radiales estilo anime (se re-sortean ~25 veces/seg)
local speedGui = Instance.new("ScreenGui")
speedGui.Name           = "KamehamehaSpeedLines"
speedGui.ScreenInsets   = Enum.ScreenInsets.None -- también cubre la zona de la muesca del móvil
speedGui.ResetOnSpawn   = false
speedGui.DisplayOrder   = 5
speedGui.Parent         = player:WaitForChild("PlayerGui")

local speedLines = {}
for i = 1, 36 do
	local f = Instance.new("Frame")
	f.AnchorPoint            = Vector2.new(0.5, 0.5)
	f.BackgroundColor3       = Color3.new(1, 1, 1)
	f.BackgroundTransparency = 1
	f.BorderSizePixel        = 0
	f.Parent                 = speedGui
	speedLines[i] = f
end

local speedConn
function UI.SpeedLines(duration, intensity)
	if speedConn then speedConn:Disconnect() end
	intensity = (intensity or 1) * 0.35
	local t0, acc = tick(), 1
	speedConn = RunService.Heartbeat:Connect(function(dt)
		local el = tick() - t0
		if el >= duration then
			speedConn:Disconnect()
			speedConn = nil
			for _, f in ipairs(speedLines) do f.BackgroundTransparency = 1 end
			return
		end
		acc = acc + dt
		if acc < 0.04 then return end
		acc = 0
		local vp = speedGui.AbsoluteSize
		local cx, cy = vp.X / 2, vp.Y / 2
		local diag = math.sqrt(vp.X * vp.X + vp.Y * vp.Y) / 2
		local fade = 1 - el / duration
		for i, f in ipairs(speedLines) do
			local ang = (i / #speedLines) * math.pi * 2 + math.random() * 0.15
			local r   = diag * (0.45 + math.random() * 0.5)
			local len = diag * (0.2 + math.random() * 0.35)
			f.Position = UDim2.fromOffset(cx + math.cos(ang) * r, cy + math.sin(ang) * r)
			f.Size     = UDim2.fromOffset(len, 2 + math.random() * 3)
			f.Rotation = math.deg(ang)
			f.BackgroundTransparency = 1 - (0.35 + math.random() * 0.35) * fade * intensity
		end
	end)
end

return UI
