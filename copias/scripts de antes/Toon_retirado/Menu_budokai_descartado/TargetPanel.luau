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

local Tinta = require(script.Parent.Tinta)
local Panel = {}
local player = Players.LocalPlayer
local pGui = player:WaitForChild("PlayerGui")

local BASE_COLOR = Color3.fromRGB(166, 180, 220)
local DARK = Color3.fromRGB(8, 9, 12)
local GREEN, RED = Color3.fromRGB(122, 146, 100), Color3.fromRGB(176, 52, 38)

local function make(class, props, parent)
	local o = Instance.new(class)
	for k, v in pairs(props) do o[k] = v end
	o.Parent = parent
	return o
end

local TITULO = Font.new("rbxasset://fonts/families/Oswald.json", Enum.FontWeight.Bold, Enum.FontStyle.Italic)
local INK, HUESO = Color3.fromRGB(10, 18, 52), Color3.fromRGB(248, 246, 238)
local gui = make("ScreenGui", {Name = "KamehamehaTarget", ResetOnSpawn = false, DisplayOrder = 8, IgnoreGuiInset = true, ZIndexBehavior = Enum.ZIndexBehavior.Sibling}, pGui)
-- el espejo de tu propio cuadro: retrato a la derecha y barras que se vacían hacia él
local frame = make("Frame", {Name = "Panel", AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -12, 0, 12), Size = UDim2.new(0, 372, 0, 116), BackgroundTransparency = 1, Visible = false}, gui)
local scale = make("UIScale", {Scale = 1}, frame)
-- Retrato
local portrait = make("ViewportFrame", {Name = "Retrato", AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, 0, 0, 10), Size = UDim2.new(0, 74, 0, 74),
	BackgroundColor3 = DARK, BackgroundTransparency = 0, BorderSizePixel = 0, Ambient = Color3.fromRGB(110, 108, 116), LightColor = Color3.new(1, 1, 1),
	LightDirection = Vector3.new(-0.4, -0.6, -1), ZIndex = 5}, frame)
make("UICorner", {CornerRadius = UDim.new(0.5, 0)}, portrait)
make("UIStroke", {Color = Color3.fromRGB(236, 96, 18), Thickness = 3, ApplyStrokeMode = Enum.ApplyStrokeMode.Border}, portrait)
local filo = make("Frame", {AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(1, -37, 0, 47), Size = UDim2.fromOffset(86, 86), BackgroundColor3 = INK, ZIndex = 4}, frame)
make("UICorner", {CornerRadius = UDim.new(0.5, 0)}, filo)
local portraitCam = make("Camera", {FieldOfView = 24}, portrait)
portrait.CurrentCamera = portraitCam
local flash = make("Frame", {Size = UDim2.fromScale(1, 1), BackgroundColor3 = HUESO, BackgroundTransparency = 1, BorderSizePixel = 0, ZIndex = 5}, portrait)
make("UICorner", {CornerRadius = UDim.new(0.5, 0)}, flash)

local function letrero(nombre, y, h, tam, color)
	local l = make("TextLabel", {Name = nombre, AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -92, 0, y), Size = UDim2.new(1, -96 - (nombre == "Nombre" and 78 or 0), 0, h), BackgroundTransparency = 1, Text = "", FontFace = TITULO, TextSize = tam, TextColor3 = color,
		TextXAlignment = Enum.TextXAlignment.Right, TextTruncate = Enum.TextTruncate.AtEnd, ZIndex = 4}, frame)
	make("UIStroke", {Color = INK, Thickness = 1, Transparency = 0.45}, l)
	return l
end
local nameLabel = letrero("Nombre", 5, 26, 21, HUESO)
local formLabel = letrero("Forma", 73, 18, 15, BASE_COLOR)

-- el mismo dibujo que tu barra, en espejo: se vacía hacia el retrato
local derecha = {AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.fromScale(1, 0.5)}
local function datos(t) t.shown, t.value, t.estela, t.espera = 1, 1, 1, 0 return t end
local hpBg = make("Frame", {Name = "Vida", AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -90, 0, 36), Size = UDim2.fromOffset(272, 19), BackgroundTransparency = 1, ZIndex = 2}, frame)
Tinta.franja(Color3.fromRGB(236, 96, 18), 27, {Size = UDim2.new(1, 12, 1, 8), Position = UDim2.new(0.5, 1, 0.5, 1), ZIndex = 0}, hpBg)
Tinta.franja(INK, 24, {Size = UDim2.new(1, 8, 1, 5), ZIndex = 1}, hpBg)
derecha.ZIndex = 2
local hpGhost = Tinta.franja(Color3.fromRGB(255, 166, 38), 19, derecha, hpBg)
derecha.ZIndex = 3
local hpBar = datos({bg = hpBg, ghost = hpGhost, fill = Tinta.franja(Color3.new(1, 1, 1), 19, derecha, hpBg)})
Tinta.metal(hpBar.fill, table.unpack(Tinta.VIDA))
local kiBg = make("Frame", {Name = "Ki", AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -98, 0, 60), Size = UDim2.fromOffset(204, 11), BackgroundTransparency = 1, ZIndex = 2}, frame)
local function tramos(color, z)
	local corte = make("Frame", {AnchorPoint = Vector2.new(1, 0), Position = UDim2.fromScale(1, 0), Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, ClipsDescendants = true, ZIndex = z}, kiBg)
	return corte, Tinta.img(Tinta.SEGMENTOS, color, {AnchorPoint = Vector2.new(1, 0), Position = UDim2.fromScale(1, 0), Size = UDim2.fromOffset(204, 11), ImageRectOffset = Vector2.zero, ImageRectSize = Vector2.new(366, 64)}, corte)
end
tramos(INK, 1)
local kiGhost = tramos(Color3.fromRGB(255, 166, 38), 2)
local kiFill, kiPinta = tramos(Color3.new(1, 1, 1), 3)
Tinta.metal(kiPinta, table.unpack(Tinta.KI))
local kiBar = datos({bg = kiBg, ghost = kiGhost, fill = kiFill})
-- la cifra de vida, a la izquierda del nombre
hpBar.label = make("TextLabel", {Name = "CifraVida", AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -254, 0, 7), Size = UDim2.fromOffset(100, 26), BackgroundTransparency = 1, Text = "", FontFace = TITULO, TextSize = 24, TextColor3 = HUESO, TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 4}, frame)
make("UIStroke", {Color = INK, Thickness = 1, Transparency = 0.45}, hpBar.label)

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
	if not id then return "base", "", BASE_COLOR end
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
		formLabel.TextColor3 = color
		portrait.BackgroundColor3 = color:Lerp(DARK, id == "base" and 0.92 or 0.78)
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
	-- estela: lo perdido se queda un momento en hueso y luego se consume
	if b.value >= b.estela then b.estela, b.espera = b.value, 0
	else
		if b.antes and b.value < b.antes - 0.002 then b.espera = 0.4 end
		b.espera -= dt
		if b.espera <= 0 then b.estela += (b.value - b.estela) * (1 - math.exp(-9 * dt)) end
	end
	b.antes = b.value
	b.ghost.Size = UDim2.fromScale(math.max(b.estela, b.shown), 1)
	-- la vida se redondea hacia arriba (nunca "0" estando vivo); el ki, igual que en tu propia barra
	local shown = prefix == "VIDA" and math.ceil(value) or math.floor(value + 0.5)
	local text = tostring(shown)
	if b.label and b.label.Text ~= text then b.label.Text = text end
end

function Panel.step(dt)
	if not target then return end
	local hum = target:FindFirstChildOfClass("Humanoid")
	if not hum then return end
	setBar(hpBar, hum.Health, hum.MaxHealth, "VIDA", dt)
	local mal = hpBar.shown < 0.3
	if mal ~= hpBar.mal then hpBar.mal = mal Tinta.metal(hpBar.fill, table.unpack(mal and Tinta.GRAVE or Tinta.VIDA)) end
	hpBar.fill.Visible = hpBar.shown > 0.012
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
	for _, b in ipairs({hpBar, kiBar}) do b.estela, b.antes, b.espera = 0, nil, 0 end
	local plr = Players:GetPlayerFromCharacter(char)
	local hum = char:FindFirstChildOfClass("Humanoid")
	nameLabel.Text = plr and plr.DisplayName or (hum and hum.DisplayName ~= "" and hum.DisplayName) or char.Name
	fit()
	nextCheck = 0
	Panel.step(1)
	if not frame.Visible then -- entra desde el borde
		frame.Position = UDim2.new(1, 380, 0, 12)
		TweenService:Create(frame, TweenInfo.new(0.35, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {Position = UDim2.new(1, -12, 0, 12)}):Play()
	end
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
