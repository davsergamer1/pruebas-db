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

local chargeFrame = Instance.new("Frame")
chargeFrame.Size             = UDim2.new(0, 300, 0, 20)
chargeFrame.Position         = UDim2.new(0.5, 0, 0.7, 0)
chargeFrame.AnchorPoint      = Vector2.new(0.5, 0.5)
chargeFrame.BackgroundColor3 = Color3.new(0.08,0.08,0.14)
chargeFrame.BorderSizePixel  = 0
chargeFrame.Visible          = false
chargeFrame.Parent           = screenGui

local chargeCorner = Instance.new("UICorner")
chargeCorner.CornerRadius = UDim.new(0, 8)
chargeCorner.Parent = chargeFrame

-- Glow: un UIStroke que pulsa de transparencia (marco luminoso)
local chargeStroke = Instance.new("UIStroke")
chargeStroke.Thickness = 2
chargeStroke.Color = Color3.new(0.4, 0.85, 1)
chargeStroke.Transparency = 0.3
chargeStroke.Parent = chargeFrame

local chargeBar = Instance.new("Frame")
chargeBar.Size             = UDim2.new(0,0,1,0)
chargeBar.BackgroundColor3 = Color3.new(0.3,0.75,1)
chargeBar.BorderSizePixel  = 0
chargeBar.Parent           = chargeFrame

local chargeBarCorner = Instance.new("UICorner")
chargeBarCorner.CornerRadius = UDim.new(0, 8)
chargeBarCorner.Parent = chargeBar

-- Gradiente animado: se desliza a lo largo de la barra para dar
-- sensación de energía fluyendo, no un color plano.
local chargeGradient = Instance.new("UIGradient")
chargeGradient.Color = ColorSequence.new({
	ColorSequenceKeypoint.new(0, Color3.new(0.2, 0.5, 1)),
	ColorSequenceKeypoint.new(0.5, Color3.new(0.6, 0.9, 1)),
	ColorSequenceKeypoint.new(1, Color3.new(0.2, 0.5, 1)),
})
chargeGradient.Parent = chargeBar

local chargeLabel = Instance.new("TextLabel")
chargeLabel.Size                   = UDim2.new(1,0,1,0)
chargeLabel.BackgroundTransparency = 1
chargeLabel.Text                   = "0%"
chargeLabel.ZIndex                 = 3
chargeLabel.TextColor3             = Color3.new(1,1,1)
chargeLabel.TextScaled             = true
chargeLabel.Font                   = Enum.Font.Oswald
chargeLabel.Parent                 = chargeFrame

-- marcas de 25/50/75 % (niveles rápido / medio / completo)
for _, f in ipairs({0.25, 0.5, 0.75}) do
	local tick_ = Instance.new("Frame")
	tick_.Size = UDim2.new(0, 2, 1, 0)
	tick_.Position = UDim2.new(f, -1, 0, 0)
	tick_.BackgroundColor3 = Color3.new(1, 1, 1)
	tick_.BackgroundTransparency = 0.55
	tick_.BorderSizePixel = 0
	tick_.ZIndex = 2
	tick_.Parent = chargeFrame
end

local hintLabel = Instance.new("TextLabel")
hintLabel.Size = UDim2.new(1, 0, 0, 18)
hintLabel.Position = UDim2.new(0, 0, 1, 4)
hintLabel.BackgroundTransparency = 1
hintLabel.Text = "Suelta la tecla para disparar"
hintLabel.TextColor3 = Color3.fromRGB(180, 215, 255)
hintLabel.TextTransparency = 0.2
hintLabel.Font = Enum.Font.GothamMedium
hintLabel.TextSize = 13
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
cooldownLabel.Parent                 = screenGui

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
	local light = base:Lerp(Color3.new(1, 1, 1), 0.55)
	chargeGradient.Color = ColorSequence.new({ColorSequenceKeypoint.new(0, base), ColorSequenceKeypoint.new(0.5, light), ColorSequenceKeypoint.new(1, base)})
	hintLabel.TextColor3 = tint and tint:Lerp(Color3.new(1, 1, 1), 0.6) or Color3.fromRGB(180, 215, 255)
	chargeStroke.Color = tint and light or Color3.new(0.4, 0.85, 1)
	chargeFrame.Visible = true
	chargeFrame.Size = UDim2.new(0, 260, 0, 14)
	chargeFrame.BackgroundTransparency = 1
	chargeBar.Size = UDim2.new(0,0,1,0)
	maxShown = false
	chargeLabel.Text = "0%"
	hintLabel.Text = "Suelta la tecla para disparar"
	-- Pop-in: entra con un pequeño rebote en vez de aparecer de golpe
	TW(chargeFrame, {Size = UDim2.new(0, 300, 0, 20), BackgroundTransparency = 0}, 0.25, ES.Back, ED.Out)

	local startTime = tick()
	barConn = RunService.Heartbeat:Connect(function()
		local t = math.min((tick()-startTime)/duration, 1)
		chargeBar.Size = UDim2.new(t, 0, 1, 0)
		chargeBar.BackgroundColor3 = tint and Color3.new(1, 1, 1) or Color3.new(0.3 + t*0.7, 0.75 + t*0.25, 1.0)
		if UI.chargeHook then UI.chargeHook(t) end
		if t < 1 then
			chargeLabel.Text = string.format("%d%%", math.floor(t * 100))
			local pw = CFG.powerFromCharge(t * CFG.CHARGE_TIME)
			hintLabel.Text = hintFn and hintFn(t) or string.format("%s  ·  alcance %d", CFG.tierName(pw), math.floor(CFG.beamLengthFor(pw)))
		else
			if not maxShown then
				maxShown = true
				chargeLabel.Text = "¡MAX!"
				hintLabel.Text = hintFn and hintFn(1) or string.format("¡Completo!  ·  alcance %d", math.floor(CFG.beamLengthFor(1)))
			end
			chargeStroke.Color = Color3.new(1, 1, 0.7)
		end
	end)

	-- Gradiente deslizándose sin parar mientras carga
	local gradT0 = tick()
	gradConn = RunService.Heartbeat:Connect(function()
		local el = tick() - gradT0
		chargeGradient.Offset = Vector2.new((el * 0.6) % 1 - 0.5, 0)
	end)

	-- Glow pulsante en el marco
	local strokeT0 = tick()
	strokeConn = RunService.Heartbeat:Connect(function()
		local el = tick() - strokeT0
		chargeStroke.Transparency = 0.35 + math.sin(el * 6) * 0.2
	end)
end

function UI.EndChargeBar()
	if UI.chargeHook then UI.chargeHook(nil) end
	if barConn then barConn:Disconnect() end
	if gradConn then gradConn:Disconnect() end
	if strokeConn then strokeConn:Disconnect() end
	-- Pop-out: se achica y desvanece en vez de desaparecer de golpe
	TW(chargeFrame, {Size = UDim2.new(0, 260, 0, 14), BackgroundTransparency = 1}, 0.18, ES.Quad, ED.In)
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
	chargeFrame.BackgroundTransparency = 0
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
	local w, h = big and 460 or 260, big and 112 or 74
	if hold then w = 760 end -- grito largo (AAAAAAH): mas ancho y dura 'hold' segundos
	shoutLabel.Text = text
	shoutLabel.FontFace = SHOUT_FONT
	shoutLabel.Size = UDim2.new(0, w * 0.7, 0, h * 0.7)
	shoutLabel.TextTransparency = 0
	shoutStroke.Transparency = 0
	shoutStroke.Color = color or big and Color3.new(0.3, 0.85, 1) or Color3.new(0.1, 0.45, 1)
	-- golpe de texto: aparece inclinado y grande, rebota y se endereza
	shoutLabel.Rotation = (math.random() < 0.5 and -1 or 1) * (big and 2 or 1)
	shoutStroke.Thickness = 2.5
	TW(shoutLabel, {Size = UDim2.new(0, w, 0, h), Rotation = 0}, 0.14, ES.Back, ED.Out)
	TW(shoutStroke, {Thickness = 1.5}, 0.25, ES.Quad, ED.Out)
	task.delay(hold or (big and 0.9 or 0.35), function()
		if my ~= shoutId then return end
		TW(shoutLabel, {TextTransparency = 1}, 0.4)
		TW(shoutStroke, {Transparency = 1}, 0.4)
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
