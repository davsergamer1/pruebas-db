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

local CFG    = require(script.Parent.Config)
local Utils  = require(script.Parent.Utils)
local VFX    = require(script.Parent.VFX)
local Extras = require(script.Parent.Extras)
local Camera = require(script.Parent.Camera)
local Sounds = require(script.Parent.Sounds)

local player = Players.LocalPlayer
local BLUE, RED, GOLD = Color3.fromRGB(38, 130, 255), Color3.fromRGB(235, 52, 44), Color3.fromRGB(248, 246, 238)
local BANGERS = Font.new("rbxasset://fonts/families/Oswald.json", Enum.FontWeight.Bold)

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
	title.Font = Enum.Font.Oswald
	title.TextSize = 40
	title.TextColor3 = Color3.fromRGB(248, 246, 238)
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
	sub.FontFace = BANGERS
	sub.TextSize = 24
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

	-- ═════ Presentación de torneo ═════
	local stage = Instance.new("Frame")
	stage.Name = "Torneo"
	stage.Size = UDim2.fromScale(1, 1)
	stage.BackgroundTransparency = 1
	stage.ClipsDescendants = true
	stage.Parent = gui

	local function text(parent, props)
		local l = Instance.new("TextLabel")
		l.BackgroundTransparency = 1
		l.FontFace = BANGERS
		l.TextColor3 = Color3.new(1, 1, 1)
		for k, v in pairs(props) do l[k] = v end
		local st = Instance.new("UIStroke")
		st.Thickness = 4
		st.Parent = l
		l.Parent = parent
		return l, st
	end
	local function ease(obj, t, style, dir, props)
		local x = TweenService:Create(obj, TweenInfo.new(t, style, dir), props)
		x:Play()
		return x
	end

	-- retrato: foto del jugador o cabeza 3D del enemigo
	local function portrait(parent, who, onLeft)
		local pos = onLeft and UDim2.new(1, -150, 0.5, 0) or UDim2.new(0, 150, 0.5, 0)
		if typeof(who.plr) == "Instance" then
			local img = Instance.new("ImageLabel")
			img.AnchorPoint, img.Position, img.Size = Vector2.new(0.5, 0.5), pos, UDim2.fromOffset(150, 150)
			img.BackgroundTransparency = 1
			img.Parent = parent
			task.spawn(function()
				local ok, url = pcall(Players.GetUserThumbnailAsync, Players, who.plr.UserId, Enum.ThumbnailType.HeadShot, Enum.ThumbnailSize.Size180x180)
				if ok and img.Parent then img.Image = url end
			end)
			return
		end
		local model = typeof(who.model) == "Instance" and who.model
		local head = model and (model:FindFirstChild("CabezaSaibaman") or model:FindFirstChild("Head"))
		if not head then return end
		local vp = Instance.new("ViewportFrame")
		vp.AnchorPoint, vp.Position, vp.Size = Vector2.new(0.5, 0.5), pos, UDim2.fromOffset(170, 170)
		vp.BackgroundTransparency = 1
		vp.Ambient, vp.LightColor, vp.LightDirection = Color3.fromRGB(200, 200, 205), Color3.new(1, 1, 1), Vector3.new(0.3, -0.5, 1)
		local c = head:Clone()
		for _, d in ipairs(c:GetDescendants()) do if d:IsA("JointInstance") or d:IsA("WeldConstraint") then d:Destroy() end end
		c.Anchored, c.Transparency, c.CFrame = true, 0, CFrame.new()
		c.Parent = vp
		local cam = Instance.new("Camera")
		cam.FieldOfView = 30
		cam.CFrame = CFrame.lookAt(Vector3.new(0.35, 0.05, -1).Unit * c.Size.Magnitude * 1.75, Vector3.zero)
		cam.Parent = vp
		vp.CurrentCamera = cam
		vp.Parent = parent
	end

	local function versus(info, seconds)
		stage:ClearAllChildren()
		local k = scale.Scale
		local band = Instance.new("Frame")
		band.AnchorPoint, band.Position, band.Size = Vector2.new(0.5, 0.5), UDim2.fromScale(0.5, 0.36), UDim2.new(1, 0, 0, 150)
		band.BackgroundTransparency = 1
		band.Parent = stage
		local bs = Instance.new("UIScale")
		bs.Scale = k
		bs.Parent = band
		band.Size = UDim2.new(1 / k, 0, 0, 150) -- la escala encoge también el ancho: se compensa
		for i, who in ipairs({info.a, info.b}) do
			local left = i == 1
			local col = left and BLUE or RED
			local side = Instance.new("Frame")
			side.AnchorPoint = Vector2.new(left and 1 or 0, 0.5)
			side.Size = UDim2.new(0.5, 0, 1, 0)
			side.BackgroundColor3 = Color3.new(1, 1, 1)
			side.BorderSizePixel = 0
			side.Position = UDim2.fromScale(left and 0 or 1, 0.5)
			side.Parent = band
			local g = Instance.new("UIGradient")
			g.Color = ColorSequence.new(col:Lerp(Color3.new(0, 0, 0), 0.55), col)
			g.Rotation = left and 0 or 180
			g.Transparency = NumberSequence.new({NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.45, 0.15), NumberSequenceKeypoint.new(1, 0.05)})
			g.Parent = side
			for _, y in ipairs({0, 1}) do
				local line = Instance.new("Frame")
				line.AnchorPoint, line.Position, line.Size = Vector2.new(0, y), UDim2.fromScale(0, y), UDim2.new(1, 0, 0, 5)
				line.BackgroundColor3, line.BorderSizePixel = GOLD, 0
				line.Parent = side
				local lg = Instance.new("UIGradient")
				lg.Transparency = left and NumberSequence.new(1, 0) or NumberSequence.new(0, 1)
				lg.Parent = line
			end
			portrait(side, who, left)
			text(side, {AnchorPoint = Vector2.new(left and 1 or 0, 0.5), Position = left and UDim2.new(1, -240, 0.42, 0) or UDim2.new(0, 240, 0.42, 0),
				Size = UDim2.new(1, -260, 0, 60), Text = tostring(who.name), TextSize = 46, TextScaled = false, TextTruncate = Enum.TextTruncate.AtEnd,
				TextXAlignment = left and Enum.TextXAlignment.Right or Enum.TextXAlignment.Left})
			-- una esfera por ronda ganada
			for n = 1, info.need or 2 do
				local dot = Instance.new("Frame")
				dot.AnchorPoint = Vector2.new(0.5, 0.5)
				dot.Size = UDim2.fromOffset(24, 24)
				dot.Position = left and UDim2.new(1, -255 - (n - 1) * 32, 0.76, 0) or UDim2.new(0, 255 + (n - 1) * 32, 0.76, 0)
				dot.BackgroundColor3 = (info.score and info.score[i] >= n) and Color3.fromRGB(255, 160, 30) or Color3.fromRGB(30, 18, 20)
				dot.Parent = side
				Instance.new("UICorner", dot).CornerRadius = UDim.new(1, 0)
				local ds = Instance.new("UIStroke")
				ds.Thickness, ds.Color = 3, GOLD
				ds.Parent = dot
			end
			ease(side, 0.28, Enum.EasingStyle.Back, Enum.EasingDirection.Out, {Position = UDim2.fromScale(0.5, 0.5)})
			task.delay(seconds - 0.3, function()
				if side.Parent then ease(side, 0.25, Enum.EasingStyle.Quad, Enum.EasingDirection.In, {Position = UDim2.fromScale(left and 0 or 1, 0.5)}) end
			end)
		end
		local vs = text(band, {AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(200, 130), Text = "VS", TextSize = 20, TextColor3 = GOLD, Rotation = -6, ZIndex = 5})
		local rd = text(band, {AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 0, -8), Size = UDim2.fromOffset(500, 70), Text = "RONDA " .. tostring(info.round), TextSize = 62, TextColor3 = Color3.new(1, 1, 1), ZIndex = 5})
		rd.TextTransparency = 1
		task.delay(0.22, function()
			if not vs.Parent then return end
			ease(vs, 0.25, Enum.EasingStyle.Back, Enum.EasingDirection.Out, {TextSize = 100})
			rd.TextTransparency = 0
			Camera.Shake(0.2, 0.2, 1.3)
		end)
		task.delay(seconds, function() if band.Parent then band:Destroy() end end)
	end

	-- letrero que golpea el centro de la pantalla
	local function smash(msgText, subText, seconds, color)
		stage:ClearAllChildren()
		local k = scale.Scale
		local l = text(stage, {AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.25), Size = UDim2.new(1, 0, 0, 150 * k), Text = msgText,
			TextSize = 100, TextColor3 = color or GOLD, Rotation = -4})
		l.TextSize = 100 * k
		l.TextWrapped = true
		local ls = Instance.new("UIScale")
		ls.Scale = 2.2
		ls.Parent = l
		ease(ls, 0.18, Enum.EasingStyle.Quad, Enum.EasingDirection.In, {Scale = 1})
		if subText and subText ~= "" then
			text(stage, {AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0.25, 62 * k), Size = UDim2.new(1, 0, 0, 50 * k), Text = subText, TextSize = 40 * k})
		end
		task.delay(0.18, function() Camera.Shake(0.22, 0.3, 1.4) end)
		task.delay(seconds, function()
			if not l.Parent then return end
			for _, c in ipairs(stage:GetChildren()) do
				if c:IsA("TextLabel") then
					ease(c, 0.25, Enum.EasingStyle.Quad, Enum.EasingDirection.Out, {TextTransparency = 1})
					ease(c:FindFirstChildOfClass("UIStroke"), 0.25, Enum.EasingStyle.Quad, Enum.EasingDirection.Out, {Transparency = 1})
				end
			end
		end)
	end

	-- confeti y fuegos artificiales sobre el ring
	local function celebrate(center)
		local folder = Instance.new("Folder")
		folder.Name = "ArenaFiesta"
		folder.Parent = workspace
		game:GetService("Debris"):AddItem(folder, 12)
		local colors = {Color3.fromRGB(255, 70, 60), Color3.fromRGB(255, 205, 40), Color3.fromRGB(60, 150, 255), Color3.fromRGB(80, 220, 110), Color3.fromRGB(255, 120, 200)}
		local top = Utils.newPart(Vector3.new(90, 1, 90), CFG.WHITE, 1, center + Vector3.new(0, 34, 0), folder)
		top.CanQuery, top.CanTouch = false, false
		for _, c in ipairs(colors) do
			local em = Utils.addParticles(top, {Texture = "rbxassetid://91111947174946", Color = ColorSequence.new(c), Size = NumberSequence.new(0.9),
				Transparency = NumberSequence.new(0, 0.1), Lifetime = NumberRange.new(4, 6), Speed = NumberRange.new(2, 5), SpreadAngle = Vector2.new(180, 180),
				Acceleration = Vector3.new(0, -5, 0), Drag = 1, Rotation = NumberRange.new(0, 360), RotSpeed = NumberRange.new(-260, 260), LightEmission = 0.1,
				LightInfluence = 0.5, Shape = Enum.ParticleEmitterShape.Box, ShapeStyle = Enum.ParticleEmitterShapeStyle.Volume, Rate = 45 * (CFG.PART_MULT or 1)})
			task.delay(4.5, function() em.Enabled = false end)
		end
		for i = 1, 9 do
			task.delay(0.3 + i * 0.45, function()
				if not folder.Parent then return end
				local c = colors[math.random(#colors)]
				local p = center + Vector3.new(math.random(-45, 45), math.random(34, 52), math.random(-45, 45))
				Extras.hitStar(folder, p, 34, c, 0.5)
				local ball = Utils.newPart(Vector3.new(0.2, 0.2, 0.2), c, 1, p, folder)
				Utils.addParticles(ball, {Texture = CFG.PARTICLE_SPARK_TEXTURE or "", Color = Utils.CSQ(0, CFG.WHITE, 0.3, c, 1, c), Size = Utils.NSQ(0, 1.4, 1, 0),
					Transparency = Utils.NSQ(0, 0, 0.7, 0.2, 1, 1), Lifetime = NumberRange.new(0.9, 1.5), Speed = NumberRange.new(24, 34), Drag = 2,
					Acceleration = Vector3.new(0, -9, 0), SpreadAngle = Vector2.new(180, 180), Rate = 0}):Emit(math.floor(60 * (CFG.PART_MULT or 1)))
				Sounds.playAt(p, CFG.SOUND_HIT_HEAVY, 0.5, 0.8)
			end)
		end
	end

	-- al empezar la ronda, la cámara se coloca detrás de ti mirando al rival
	local function faceRival(info)
		local rival = (info.a.plr == player and info.b.model) or (info.b.plr == player and info.a.model)
		local char = player.Character
		local root = char and char:FindFirstChild("HumanoidRootPart")
		if typeof(rival) ~= "Instance" or not root then return end
		task.wait(0.15) -- a que llegue la nueva posición
		local cam = workspace.CurrentCamera
		if cam.CameraType == Enum.CameraType.Scriptable then return end
		local d = (rival:GetPivot().Position - root.Position) * Vector3.new(1, 0, 1)
		if d.Magnitude < 1 then return end
		cam.CFrame = CFrame.lookAt(root.Position - d.Unit * 13 + Vector3.new(0, 5, 0), root.Position + d.Unit * 10)
	end

	local id = 0
	msg.OnClientEvent:Connect(function(t, s, seconds, info)
		if type(info) == "table" then
			id = id + 1 -- el cartel pequeño que hubiera se apaga
			title.TextTransparency, titleStroke.Transparency, sub.TextTransparency, subStroke.Transparency = 1, 1, 1, 1
			local mine = player.Character and typeof(workspace:FindFirstChild("Arena")) == "Instance"
				and (player.Character:GetPivot().Position - workspace.Arena.Piso.Position).Magnitude < 170
			if mine then -- la presentación grande solo la ve quien está en la arena o cerca
				if info.kind == "round" then
					task.spawn(faceRival, info)
					versus(info, seconds)
				elseif info.kind == "win" then
					smash(tostring(t), tostring(s), seconds)
					celebrate(info.center)
				elseif info.kind == "fight" then
					smash(tostring(t), "", seconds * 0.7, Color3.fromRGB(255, 90, 50))
				else
					smash(tostring(t), tostring(s), seconds * 0.8)
				end
				return
			end
		end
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
