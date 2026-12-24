--[[
====================================================
Kamehameha / TargetPanel.lua  (ModuleScript)
====================================================
Ficha del objetivo fijado (arriba a la derecha): retrato en 3D, nombre, forma,
vida y ki. Solo presenta: quién es el objetivo lo decide LockOn.lua.

  TargetPanel.show(modelo)     TargetPanel.hide()     TargetPanel.step(dt)

El retrato es una copia del personaje tal como se ve ahora mismo, así que cambia
solo al transformarse (pelo, color) y al volver a la forma base.
]]

local Players      = game:GetService("Players")
local TweenService = game:GetService("TweenService")

local CFG       = require(script.Parent.Config)
local Abilities = require(script.Parent.Abilities)
local Skills    = require(game:GetService("ReplicatedStorage"):WaitForChild("SkillsConfig"))

local Panel = {}
local player = Players.LocalPlayer
local pGui = player:WaitForChild("PlayerGui")

local BASE_COLOR = Color3.fromRGB(255, 176, 60)
local DARK = Color3.fromRGB(8, 9, 12)
local GREEN, RED = Color3.fromRGB(104, 158, 66), Color3.fromRGB(255, 80, 70)

local function make(class, props, parent)
	local o = Instance.new(class)
	for k, v in pairs(props) do o[k] = v end
	o.Parent = parent
	return o
end
local function corner(r, parent) return make("UICorner", {CornerRadius = UDim.new()}, parent) end

local gui = make("ScreenGui", {Name = "KamehamehaTarget", ResetOnSpawn = false, DisplayOrder = 8, IgnoreGuiInset = true}, pGui)
local frame = make("Frame", {Name = "Panel", AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -12, 0, 12), Size = UDim2.new(0, 372, 0, 136),
	BackgroundColor3 = Color3.fromRGB(18, 16, 14), BackgroundTransparency = 0.08, BorderSizePixel = 0, Visible = false}, gui)
corner(14, frame)
local stroke = make("UIStroke", {Color = BASE_COLOR, Thickness = 2, Enabled = false}, frame)
local scale = make("UIScale", {Scale = 1}, frame)

-- Retrato
local portrait = make("ViewportFrame", {Name = "Retrato", Position = UDim2.new(0, 8, 0, 8), Size = UDim2.new(0, 120, 0, 120),
	BackgroundColor3 = DARK, BorderSizePixel = 0, Ambient = Color3.fromRGB(205, 205, 210), LightColor = Color3.new(1, 1, 1),
	LightDirection = Vector3.new(-0.4, -0.6, -1)}, frame)
corner(12, portrait)
local portraitStroke = make("UIStroke", {Color = BASE_COLOR, Thickness = 2, Enabled = false}, portrait)
local portraitCam = make("Camera", {FieldOfView = 24}, portrait)
portrait.CurrentCamera = portraitCam
local flash = make("Frame", {Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.new(1, 1, 1), BackgroundTransparency = 1, BorderSizePixel = 0, ZIndex = 5}, portrait)
corner(12, flash)

local nameLabel = make("TextLabel", {Name = "Nombre", Position = UDim2.new(0, 140, 0, 14), Size = UDim2.new(1, -150, 0, 22), BackgroundTransparency = 1,
	Text = "", FontFace = Font.new("rbxasset://fonts/families/Oswald.json", Enum.FontWeight.Bold), TextSize = 23, TextColor3 = Color3.fromRGB(255, 246, 226), TextXAlignment = Enum.TextXAlignment.Left,
	TextTruncate = Enum.TextTruncate.AtEnd}, frame)
local formLabel = make("TextLabel", {Name = "Forma", Position = UDim2.new(0, 140, 0, 38), Size = UDim2.new(1, -150, 0, 18), BackgroundTransparency = 1,
	Text = "", Font = Enum.Font.TitilliumWeb, TextSize = 13, TextColor3 = BASE_COLOR, TextXAlignment = Enum.TextXAlignment.Left,
	TextTruncate = Enum.TextTruncate.AtEnd}, frame)

local function bar(name, y, color)
	local bg = make("Frame", {Name = name, Position = UDim2.new(0, 140, 0, y), Size = UDim2.new(1, -150, 0, 22), BackgroundColor3 = DARK, BorderSizePixel = 0}, frame)
	corner(7, bg)
	local fill = make("Frame", {Size = UDim2.fromScale(1, 1), BackgroundColor3 = color, BorderSizePixel = 0}, bg)
	corner(7, fill)
	local label = make("TextLabel", {Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Text = "", Font = Enum.Font.TitilliumWeb,
		TextSize = 12, TextColor3 = Color3.new(1, 1, 1), ZIndex = 3}, bg)
	make("UIStroke", {Color = Color3.new(0, 0, 0), Thickness = 1, Transparency = 0.3}, label)
	return {bg = bg, fill = fill, label = label, shown = 1, value = 1}
end
local hpBar = bar("Vida", 66, GREEN)
local kiBar = bar("Ki", 96, Color3.fromRGB(226, 84, 24))

local target, sig, formShown
local nextCheck = 0

local function fit()
	local cam = workspace.CurrentCamera
	local vp = cam and cam.ViewportSize or Vector2.new(1280, 720)
	scale.Scale = math.clamp(math.min(vp.X / 900, vp.Y / 560), 0.55, 1)
end

-- ═════ Forma actual ═════
local function formOf(char)
	local id = (char:GetAttribute("SSJ") and (char:GetAttribute("Form") or "ssj")) or (char:GetAttribute("Kaioken") and "kaioken") or nil
	if not id then return "base", "Forma base", BASE_COLOR end
	local ab = Abilities.get(id)
	return id, ab and ab.name or id, (ab and ab.color) or Skills.formInfo(id, CFG).color or BASE_COLOR
end

-- ═════ Retrato ═════
local function isBody(d)
	return d:IsA("BasePart") and (d.Name == "SSJHairFX" or d.Name == "CabezaSaibaman" or d.Name == "Head" or d.Name:find("Torso") or d.Name:find("Arm") or d.Name:find("Hand")) ~= nil
end
-- Lo que se ve de su aspecto, en un texto: si cambia, hay que rehacer el retrato
local function signature(char)
	local t = {}
	for _, d in ipairs(char:GetChildren()) do
		local p = (d:IsA("Accessory") or d.Name == "HairPersonaje") and d:FindFirstChild("Handle") or d
		if p:IsA("BasePart") and (p ~= d or isBody(d)) then
			t[#t + 1] = p.Name .. p.Color:ToHex() .. (p.Transparency >= 0.95 and "x" or "") .. (d.Name == "SSJHairFX" and math.floor((p:GetAttribute("Tam") or p.Size).Y * 4) or "")
		end
	end
	return table.concat(t, "|")
end

local KEEP = {"DataModelMesh", "Decal", "SurfaceAppearance", "BaseWrap", "Attachment"}
local function clean(part, head)
	local tam, motor = part:GetAttribute("Tam"), part:FindFirstChild("Fisica")
	if tam and motor then part.Size, part.CFrame = tam, head.CFrame * motor.C0 end -- pelo en reposo, no a medio mover
	for _, x in ipairs(part:GetDescendants()) do
		local ok = false
		for _, c in ipairs(KEEP) do if x:IsA(c) then ok = true break end end
		if not ok then x:Destroy() end
	end
	part.Anchored = true
end

local function rebuild(char)
	local head = char:FindFirstChild("Head")
	if not head then return end
	local model = Instance.new("Model")
	for _, d in ipairs(char:GetChildren()) do
		if d:IsA("Accessory") or d.Name == "HairPersonaje" then
			local h = d:FindFirstChild("Handle")
			if h and h.Transparency < 0.95 then
				local c = h:Clone() -- la pieza suelta: el accesorio entero intentaría volver a pegarse al cuerpo
				if c then clean(c, head) c.Parent = model end
			end
		elseif isBody(d) and d.Transparency < 0.95 then
			local c = d:Clone()
			if c then clean(c, head) c.Parent = model end
		elseif d:IsA("Clothing") or d:IsA("ShirtGraphic") or d:IsA("CharacterMesh") or d:IsA("BodyColors") then
			local c = d:Clone()
			if c then c.Parent = model end
		end
	end
	local src = char:FindFirstChildOfClass("Humanoid")
	if src then -- sin Humanoid no se ve la ropa
		local hum = Instance.new("Humanoid")
		hum.RigType = src.RigType
		hum.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
		hum.Parent = model
	end
	local old = portrait:FindFirstChildOfClass("Model")
	if old then old:Destroy() end
	model.Parent = portrait
	portrait.LightDirection = head.CFrame:VectorToWorldSpace(Vector3.new(0.35, -0.5, 1)) -- la luz siempre le da en la cara
	local k = math.clamp(head.Size.Y / 1.2, 0.7, 9)
	if char:FindFirstChild("CabezaSaibaman") then k = k * 1.35 end -- cabeza de criatura: más grande, la cámara se aleja
	-- primer plano casi de frente: la cara llena el recuadro (de lejos salía diminuta y borrosa)
	portraitCam.CFrame = head.CFrame * CFrame.lookAt(Vector3.new(1, 0.25, -5.4) * k, Vector3.new(0, 0.12, 0) * k)
end

local function pop()
	flash.BackgroundTransparency = 0.1
	TweenService:Create(flash, TweenInfo.new(0.45), {BackgroundTransparency = 1}):Play()
end

local function checkLook(char)
	local id, name, color = formOf(char)
	if id ~= formShown then
		if formShown then pop() end
		formShown = id
		formLabel.Text = name
		formLabel.TextColor3, stroke.Color, portraitStroke.Color = color, color, color
		portrait.BackgroundColor3 = color:Lerp(DARK, id == "base" and 0.88 or 0.55)
	end
	local s = signature(char)
	if s ~= sig then
		sig = s
		rebuild(char)
	end
end

local function setBar(b, value, max, prefix, dt)
	b.value = max > 0 and math.clamp(value / max, 0, 1) or 0
	b.shown = b.shown + (b.value - b.shown) * (1 - math.exp(-12 * dt))
	b.fill.Size = UDim2.fromScale(b.shown, 1)
	-- la vida se redondea hacia arriba (nunca "0" estando vivo); el ki, igual que en tu propia barra
	local shown = prefix == "VIDA" and math.ceil(value) or math.floor(value + 0.5)
	local text = string.format("%s  %d / %d", prefix, shown, math.floor(max + 0.5))
	if b.label.Text ~= text then b.label.Text = text end
end

function Panel.step(dt)
	if not target then return end
	local hum = target:FindFirstChildOfClass("Humanoid")
	if not hum then return end
	setBar(hpBar, hum.Health, hum.MaxHealth, "VIDA", dt)
	hpBar.fill.BackgroundColor3 = RED:Lerp(GREEN, math.clamp((hpBar.shown - 0.15) / 0.5, 0, 1))
	local plr = Players:GetPlayerFromCharacter(target)
	local ki = (plr or target):GetAttribute("Ki") -- jugador: en el Player; NPC: en su modelo
	kiBar.bg.Visible = ki ~= nil
	if ki then setBar(kiBar, ki, plr and plr:GetAttribute("KiMax") or CFG.KI_MAX, "KI", dt) end
	if os.clock() >= nextCheck then
		nextCheck = os.clock() + 0.25
		checkLook(target)
	end
end

function Panel.show(char)
	target, sig, formShown = char, nil, nil
	local plr = Players:GetPlayerFromCharacter(char)
	local hum = char:FindFirstChildOfClass("Humanoid")
	nameLabel.Text = plr and plr.DisplayName or (hum and hum.DisplayName ~= "" and hum.DisplayName) or char.Name
	fit()
	nextCheck = 0
	Panel.step(1)
	frame.Visible = true
end

function Panel.hide()
	target = nil
	frame.Visible = false
	local old = portrait:FindFirstChildOfClass("Model")
	if old then old:Destroy() end
end

local cam = workspace.CurrentCamera
if cam then cam:GetPropertyChangedSignal("ViewportSize"):Connect(fit) end

return Panel
