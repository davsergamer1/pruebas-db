--[[
====================================================
Kamehameha / ArenaUI.lua  (ModuleScript)
====================================================
Cartel de la arena: cuenta atrás, número de ronda, ganador. Lo manda el
servidor por el remote ArenaMsg (título, subtítulo, segundos).
Tiene su propia ScreenGui para no depender del resto del HUD. Lo carga AbilitiesExtra.
]]

local Players           = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService      = game:GetService("TweenService")

local player = Players.LocalPlayer

task.spawn(function()
	local remotes = ReplicatedStorage:WaitForChild("KamehamehaRemotes", 30)
	local msg = remotes and remotes:WaitForChild("ArenaMsg", 30)
	if not msg then return end

	local pGui = player:WaitForChild("PlayerGui")
	local oldA = pGui:FindFirstChild("ArenaUI")
	if oldA then oldA:Destroy() end

	local gui = Instance.new("ScreenGui")
	gui.Name = "ArenaUI"
	gui.ResetOnSpawn = false
	gui.IgnoreGuiInset = true
	gui.DisplayOrder = 12
	gui.Parent = pGui

	local holder = Instance.new("Frame")
	holder.AnchorPoint = Vector2.new(0.5, 0)
	holder.Position = UDim2.new(0.5, 0, 0.025, 0) -- bien arriba: debajo va el cartel del choque de haces
	holder.Size = UDim2.new(0, 620, 0, 84)
	holder.BackgroundTransparency = 1
	holder.Parent = gui
	local scale = Instance.new("UIScale")
	scale.Parent = holder

	local title = Instance.new("TextLabel")
	title.Size = UDim2.new(1, 0, 0, 50)
	title.BackgroundTransparency = 1
	title.Font = Enum.Font.GothamBlack
	title.TextSize = 40
	title.TextColor3 = Color3.fromRGB(255, 221, 80)
	title.TextTransparency = 1
	title.Text = ""
	title.Parent = holder
	local titleStroke = Instance.new("UIStroke")
	titleStroke.Thickness = 3
	titleStroke.Transparency = 1
	titleStroke.Parent = title

	local sub = Instance.new("TextLabel")
	sub.Position = UDim2.new(0, 0, 0, 52)
	sub.Size = UDim2.new(1, 0, 0, 26)
	sub.BackgroundTransparency = 1
	sub.Font = Enum.Font.GothamBold
	sub.TextSize = 20
	sub.TextColor3 = Color3.new(1, 1, 1)
	sub.TextTransparency = 1
	sub.Text = ""
	sub.Parent = holder
	local subStroke = Instance.new("UIStroke")
	subStroke.Thickness = 2
	subStroke.Transparency = 1
	subStroke.Parent = sub

	local function fit()
		local cam = workspace.CurrentCamera
		local vp = cam and cam.ViewportSize or Vector2.new(1280, 720)
		scale.Scale = math.clamp(math.min(vp.X / 900, vp.Y / 560), 0.55, 1)
	end
	fit()
	if workspace.CurrentCamera then workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(fit) end

	local function tw(obj, props, t)
		TweenService:Create(obj, TweenInfo.new(t, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), props):Play()
	end

	local id = 0
	msg.OnClientEvent:Connect(function(t, s, seconds)
		id = id + 1
		local my = id
		title.Text = tostring(t or "")
		sub.Text = tostring(s or "")
		title.TextTransparency, titleStroke.Transparency = 0, 0
		sub.TextTransparency, subStroke.Transparency = 0, 0.2
		scale.Scale = scale.Scale -- (la escala la fija fit)
		task.delay(tonumber(seconds) or 2.5, function()
			if my ~= id then return end
			tw(title, {TextTransparency = 1}, 0.35)
			tw(titleStroke, {Transparency = 1}, 0.35)
			tw(sub, {TextTransparency = 1}, 0.35)
			tw(subStroke, {Transparency = 1}, 0.35)
		end)
	end)
end)

return true
