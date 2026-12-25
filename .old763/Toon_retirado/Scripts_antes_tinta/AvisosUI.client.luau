--[[
AvisosUI (LocalScript)
Dibuja los avisos de "pulsa H para..." (ProximityPrompt con Style = Custom) con el estilo del juego:
tarjeta oscura con filo dorado, tecla dorada que se llena al mantenerla, y botón táctil en el móvil.
]]
local Prompts = game:GetService("ProximityPromptService")
local UIS     = game:GetService("UserInputService")
local TS      = game:GetService("TweenService")
local player  = game:GetService("Players").LocalPlayer

local PANEL, CREAM, ORANGE, GOLD = Color3.fromRGB(20, 21, 27), Color3.fromRGB(240, 234, 220), Color3.fromRGB(214, 112, 26), Color3.fromRGB(214, 168, 78)
local TITLE = Font.new("rbxasset://fonts/families/Oswald.json", Enum.FontWeight.Bold)
local BODY  = Font.new("rbxasset://fonts/families/TitilliumWeb.json", Enum.FontWeight.Bold)

local gui = Instance.new("ScreenGui")
gui.Name, gui.ResetOnSpawn, gui.ZIndexBehavior, gui.DisplayOrder = "Avisos", false, Enum.ZIndexBehavior.Sibling, 4
gui.Parent = player:WaitForChild("PlayerGui")

local function make(class, props, parent)
	local o = Instance.new(class)
	for k, v in pairs(props) do o[k] = v end
	o.Parent = parent
	return o
end
local function round(o, r) make("UICorner", {CornerRadius = UDim.new(0, r)}, o) end

Prompts.PromptShown:Connect(function(prompt, inputType)
	if prompt.Style ~= Enum.ProximityPromptStyle.Custom then return end
	local touch, pad = inputType == Enum.ProximityPromptInputType.Touch, inputType == Enum.ProximityPromptInputType.Gamepad
	-- fijo a la derecha del personaje: así nada del mapa lo tapa. En táctil ahí están los botones de combate:
	-- va arriba y a la derecha de las barras de vida.
	local full = touch and 0.85 or 1
	local bb = make("Frame", {Name = "Aviso", Position = touch and UDim2.new(0.5, -90, 0.25, 0) or UDim2.new(0.5, 100, 0.42, 0), Size = UDim2.fromOffset(280, 84), AnchorPoint = Vector2.new(0, 0.5), BackgroundTransparency = 1}, gui)
	local card = make("TextButton", {AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.fromScale(0, 0.5), Size = UDim2.fromOffset(0, 62), AutomaticSize = Enum.AutomaticSize.X,
		BackgroundColor3 = PANEL, BackgroundTransparency = 0.12, AutoButtonColor = false, Text = "", BorderSizePixel = 0}, bb)
	round(card, 8)
	make("UIStroke", {Color = GOLD, Thickness = 1.4, ApplyStrokeMode = Enum.ApplyStrokeMode.Border}, card)
	make("UIPadding", {PaddingLeft = UDim.new(0, 9), PaddingRight = UDim.new(0, 16)}, card)
	make("UIListLayout", {FillDirection = Enum.FillDirection.Horizontal, VerticalAlignment = Enum.VerticalAlignment.Center, Padding = UDim.new(0, 11), SortOrder = Enum.SortOrder.LayoutOrder}, card)
	local scale = make("UIScale", {Scale = 0.3}, card)

	local key = make("Frame", {Size = UDim2.fromOffset(44, 44), BackgroundColor3 = Color3.fromRGB(46, 40, 30), ClipsDescendants = true, BorderSizePixel = 0}, card)
	round(key, 7)
	make("UIStroke", {Color = GOLD, Thickness = 1, Transparency = 0.35}, key)
	local fill = make("Frame", {AnchorPoint = Vector2.new(0, 1), Position = UDim2.fromScale(0, 1), Size = UDim2.fromScale(1, 0), BackgroundColor3 = ORANGE, BorderSizePixel = 0}, key)
	round(fill, 7)
	if pad then
		make("ImageLabel", {AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(32, 32), BackgroundTransparency = 1,
			Image = UIS:GetImageForKeyCode(prompt.GamepadKeyCode), ZIndex = 2}, key)
	else
		local name = UIS:GetStringForKeyCode(prompt.KeyboardKeyCode)
		make("TextLabel", {Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Text = touch and "TOCA" or (name ~= "" and name or prompt.KeyboardKeyCode.Name), FontFace = TITLE,
			TextSize = touch and 17 or 30, TextColor3 = CREAM, ZIndex = 2}, key)
	end

	local texts = make("Frame", {Size = UDim2.fromOffset(0, 48), AutomaticSize = Enum.AutomaticSize.X, BackgroundTransparency = 1, LayoutOrder = 1}, card)
	local small = make("TextLabel", {Size = UDim2.fromOffset(0, 18), AutomaticSize = Enum.AutomaticSize.X, BackgroundTransparency = 1, FontFace = BODY, TextSize = 14,
		TextColor3 = GOLD, TextXAlignment = Enum.TextXAlignment.Left}, texts)
	local big = make("TextLabel", {Position = UDim2.fromOffset(0, 17), Size = UDim2.fromOffset(0, 30), AutomaticSize = Enum.AutomaticSize.X, BackgroundTransparency = 1, FontFace = TITLE, TextSize = 26,
		TextColor3 = CREAM, TextXAlignment = Enum.TextXAlignment.Left}, texts)

	local alive = true
	local function paint()
		local left = 0
		if prompt.Name == "Semillas" then left = math.ceil((player:GetAttribute("SemillaLista") or 0) - workspace:GetServerTimeNow()) end
		small.Text = prompt.ObjectText
		if prompt.Name == "Altar" then -- las esferas que te faltan para poder invocar
			local m, have = player:GetAttribute("Esferas") or 0, 0
			for i = 0, 6 do if bit32.btest(m, 2 ^ i) then have += 1 end end
			big.Text = have == 7 and prompt.ActionText or (have == 6 and "Te falta 1 esfera" or ("Te faltan " .. (7 - have) .. " esferas"))
			big.TextTransparency = have == 7 and 0 or 0.35
			return
		end
		big.Text = left > 0 and ("Más en " .. left .. " s") or prompt.ActionText
		big.TextTransparency = left > 0 and 0.35 or 0
	end
	paint()
	-- mientras el aviso sirva para algo, su tecla no lanza técnicas (lo mira Controls)
	local function reserve()
		local on = alive and big.TextTransparency == 0
		player:SetAttribute("AvisoPad", on and prompt.GamepadKeyCode.Name or nil)
		player:SetAttribute("AvisoKb", on and prompt.KeyboardKeyCode.Name or nil)
	end
	reserve()
	task.spawn(function() while alive do task.wait(0.25) if alive then paint() reserve() end end end)
	TS:Create(scale, TweenInfo.new(0.22, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {Scale = full}):Play()

	local conns = {}
	local held
	conns[1] = prompt.PromptButtonHoldBegan:Connect(function()
		held = TS:Create(fill, TweenInfo.new(prompt.HoldDuration, Enum.EasingStyle.Linear), {Size = UDim2.fromScale(1, 1)})
		held:Play()
	end)
	conns[2] = prompt.PromptButtonHoldEnded:Connect(function()
		if held then held:Cancel() end
		TS:Create(fill, TweenInfo.new(0.15), {Size = UDim2.fromScale(1, 0)}):Play()
	end)
	conns[3] = prompt.Triggered:Connect(function()
		scale.Scale = full * 1.15
		TS:Create(scale, TweenInfo.new(0.2), {Scale = full}):Play()
	end)
	if touch or prompt.ClickablePrompt then -- tocar o hacer clic en la tarjeta también vale
		local down = false
		conns[4] = card.InputBegan:Connect(function(i)
			if i.UserInputType == Enum.UserInputType.Touch or i.UserInputType == Enum.UserInputType.MouseButton1 then down = true prompt:InputHoldBegin() end
		end)
		conns[5] = card.InputEnded:Connect(function(i)
			if down and (i.UserInputType == Enum.UserInputType.Touch or i.UserInputType == Enum.UserInputType.MouseButton1) then down = false prompt:InputHoldEnd() end
		end)
	end
	prompt.PromptHidden:Wait()
	alive = false
	task.delay(0.15, function() if player:GetAttribute("AvisoPad") == prompt.GamepadKeyCode.Name and not gui:FindFirstChild("Aviso") then player:SetAttribute("AvisoPad", nil) player:SetAttribute("AvisoKb", nil) end end)
	for _, c in pairs(conns) do c:Disconnect() end
	TS:Create(scale, TweenInfo.new(0.12), {Scale = 0}):Play()
	task.delay(0.13, bb.Destroy, bb)
end)
