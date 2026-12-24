--[[
AdminCliente (LocalScript)
Lo que se ve de los comandos de admin: respuestas, lista de comandos (/comandos) y anuncios para todos.
Aquí no hay ningún permiso: todo se comprueba en ServerScriptService.AdminComandos.
]]
local Players = game:GetService("Players")
local TS = game:GetService("TweenService")
local TextChatService = game:GetService("TextChatService")
local player = Players.LocalPlayer
local msg = game:GetService("ReplicatedStorage"):WaitForChild("AdminMsg")

local PANEL, CREAM, GOLD, RED = Color3.fromRGB(20, 21, 27), Color3.fromRGB(240, 234, 220), Color3.fromRGB(214, 168, 78), Color3.fromRGB(235, 96, 84)
local TITLE = Font.new("rbxasset://fonts/families/Oswald.json", Enum.FontWeight.Bold)
local BODY = Font.new("rbxasset://fonts/families/TitilliumWeb.json", Enum.FontWeight.SemiBold)

local gui = Instance.new("ScreenGui")
gui.Name, gui.ResetOnSpawn, gui.DisplayOrder, gui.ZIndexBehavior = "AdminUI", false, 60, Enum.ZIndexBehavior.Sibling
gui.Parent = player:WaitForChild("PlayerGui")
local function make(class, props, parent)
	local o = Instance.new(class)
	for k, v in pairs(props) do o[k] = v end
	o.Parent = parent
	return o
end
local function card(o, color)
	make("UICorner", {CornerRadius = UDim.new()}, o)
	return make("UIStroke", {Enabled = false, Color = color or GOLD, Thickness = 1.4, ApplyStrokeMode = Enum.ApplyStrokeMode.Border}, o)
end

-- ═════ Respuesta a un comando ═════
local toast
local function respuesta(texto, bien)
	if toast then toast:Destroy() end
	if texto == "" then return end
	local t = make("TextLabel", {Name = "Respuesta", AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 14), AutomaticSize = Enum.AutomaticSize.XY, BackgroundColor3 = PANEL, BackgroundTransparency = 0.08,
		FontFace = BODY, TextSize = 18, TextColor3 = CREAM, TextWrapped = true, Text = texto}, gui)
	make("UISizeConstraint", {MaxSize = Vector2.new(math.min(560, gui.AbsoluteSize.X * 0.8), 400)}, t)
	make("UIPadding", {PaddingLeft = UDim.new(0, 16), PaddingRight = UDim.new(0, 16), PaddingTop = UDim.new(0, 8), PaddingBottom = UDim.new(0, 9)}, t)
	card(t, bien and GOLD or RED)
	toast = t
	task.delay(3 + #texto * 0.045, function() if t.Parent then t:Destroy() end end)
end

-- ═════ Lista de comandos ═════
local lista
local function abrir(datos)
	if lista then lista:Destroy() end
	local f = make("Frame", {Name = "Lista", Active = true, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(0.92, 0.86), BackgroundColor3 = PANEL, BackgroundTransparency = 0.04}, gui)
	make("UISizeConstraint", {MaxSize = Vector2.new(640, 620)}, f)
	card(f)
	lista = f
	make("TextLabel", {Position = UDim2.fromOffset(20, 10), Size = UDim2.new(1, -90, 0, 34), BackgroundTransparency = 1, FontFace = TITLE, TextSize = 26, TextColor3 = CREAM, TextXAlignment = Enum.TextXAlignment.Left, Text = "Comandos de administrador"}, f)
	local x = make("TextButton", {Name = "Cerrar", AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -10, 0, 8), Size = UDim2.fromOffset(40, 40), BackgroundColor3 = Color3.fromRGB(44, 45, 54), FontFace = TITLE, TextSize = 22, TextColor3 = CREAM, Text = "X"}, f)
	make("UICorner", {CornerRadius = UDim.new()}, x)
	x.Activated:Connect(function()
		f:Destroy()
		lista = nil
	end)
	local s = make("ScrollingFrame", {Position = UDim2.fromOffset(20, 56), Size = UDim2.new(1, -30, 1, -70), BackgroundTransparency = 1, BorderSizePixel = 0, ScrollBarThickness = 6, ScrollBarImageColor3 = GOLD, CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.Y}, f)
	make("UIListLayout", {Padding = UDim.new(0, 7), SortOrder = Enum.SortOrder.LayoutOrder}, s)
	local grupo
	local function linea(texto, font, size, color, orden)
		make("TextLabel", {LayoutOrder = orden, Size = UDim2.new(1, -16, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 1, FontFace = font, TextSize = size, TextColor3 = color, TextWrapped = true, TextXAlignment = Enum.TextXAlignment.Left, Text = texto}, s)
	end
	for i, d in ipairs(datos) do
		if d[1] ~= grupo then
			grupo = d[1]
			linea(grupo, TITLE, 21, GOLD, i * 3)
		end
		linea(d[2] .. "\n" .. d[3], BODY, 17, CREAM, i * 3 + 1)
	end
end

-- ═════ Anuncio para todos ═════
local banner
local function anuncio(texto, autor)
	if banner then banner:Destroy() end
	local b = make("Frame", {Name = "Anuncio", AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0.16, -30), Size = UDim2.fromScale(0.8, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundColor3 = PANEL, BackgroundTransparency = 0.06}, gui)
	make("UISizeConstraint", {MaxSize = Vector2.new(720, 400)}, b)
	make("UIPadding", {PaddingLeft = UDim.new(0, 22), PaddingRight = UDim.new(0, 22), PaddingTop = UDim.new(0, 10), PaddingBottom = UDim.new(0, 14)}, b)
	make("UIListLayout", {Padding = UDim.new(0, 2), SortOrder = Enum.SortOrder.LayoutOrder}, b)
	card(b)
	make("TextLabel", {LayoutOrder = 1, Size = UDim2.new(1, 0, 0, 24), BackgroundTransparency = 1, FontFace = BODY, TextSize = 16, TextColor3 = GOLD, Text = "Anuncio de " .. autor}, b)
	make("TextLabel", {LayoutOrder = 2, Size = UDim2.fromScale(1, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 1, FontFace = TITLE, TextSize = 26, TextColor3 = CREAM, TextWrapped = true, Text = texto}, b)
	banner = b
	TS:Create(b, TweenInfo.new(0.35, Enum.EasingStyle.Back), {Position = UDim2.fromScale(0.5, 0.16)}):Play()
	task.delay(6 + #texto * 0.05, function() if b.Parent then b:Destroy() end end)
end

msg.OnClientEvent:Connect(function(tipo, a, b)
	if tipo == "resp" then respuesta(tostring(a), b)
	elseif tipo == "lista" and type(a) == "table" then abrir(a)
	elseif tipo == "anuncio" then anuncio(tostring(a), tostring(b)) end
end)

-- a los administradores el chat les sugiere los comandos al escribir "/"
local function sugerir()
	local f = TextChatService:WaitForChild("ComandosAdmin", 30)
	if not f then return end
	for _, c in ipairs(f:GetChildren()) do
		if c:IsA("TextChatCommand") then c.AutocompleteVisible = player:GetAttribute("EsAdmin") == true end
	end
end
player:GetAttributeChangedSignal("EsAdmin"):Connect(sugerir)
sugerir()
