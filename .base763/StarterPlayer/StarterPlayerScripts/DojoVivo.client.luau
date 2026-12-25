--[[
DojoVivo (LocalScript): pétalos que caen de los cerezos y el gong que se balancea y suena.
Solo presenta; quién toca el gong lo decide el servidor (ServerScriptService.GongDojo).
]]
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local Debris = game:GetService("Debris")
local CFG = require(game:GetService("ReplicatedStorage"):WaitForChild("KamehamehaConfig"))
local dojo = workspace:WaitForChild("Mapa"):WaitForChild("Dojo")

-- ═════ Pétalos bajo cada cerezo ═════
local function K(...)
	local v, out = {...}, {}
	for i = 1, #v, 2 do out[#out + 1] = NumberSequenceKeypoint.new(v[i], v[i + 1]) end
	return NumberSequence.new(out)
end
local function petals(tree)
	if tree.Name ~= "Cerezo" or not tree:IsA("BasePart") then return end
	local at = Instance.new("Part")
	at.Name, at.Size, at.Transparency = "Petalos", Vector3.new(tree.Size.X * 0.95, 2, tree.Size.Z * 0.95), 1
	at.CFrame = tree.CFrame * CFrame.new(0, -tree.Size.Y * 0.04, 0)
	at.Anchored, at.CanCollide, at.CanQuery, at.CanTouch, at.CastShadow = true, false, false, false, false
	local e = Instance.new("ParticleEmitter")
	e.Texture = "rbxassetid://91111947174946"
	e.Color = ColorSequence.new(Color3.fromRGB(255, 160, 205), Color3.fromRGB(255, 214, 232))
	e.Shape, e.ShapeStyle = Enum.ParticleEmitterShape.Box, Enum.ParticleEmitterShapeStyle.Volume
	e.EmissionDirection = Enum.NormalId.Bottom
	e.Size = K(0, 0.42, 1, 0.42)
	e.Transparency = K(0, 1, 0.1, 0, 0.85, 0.05, 1, 1)
	e.Squash = K(0, 0, 0.25, -0.9, 0.5, 0.2, 0.75, -0.9, 1, 0)
	e.Lifetime, e.Speed, e.SpreadAngle = NumberRange.new(5, 7), NumberRange.new(1.2, 2), Vector2.new(35, 35)
	e.Acceleration, e.Rotation, e.RotSpeed = Vector3.new(0.35, -0.12, 0.2), NumberRange.new(0, 360), NumberRange.new(-120, 120)
	e.LightInfluence, e.Rate = 0.6, CFG.LOW_END and 1.5 or 4.5
	e.Parent = at
	at.Parent = tree
end
for _, d in dojo:GetChildren() do petals(d) end
dojo.ChildAdded:Connect(petals)

-- ═════ Gong ═════
local function setupGong(gong)
	local disco = gong:WaitForChild("Disco", 1e6)
	local base = disco:GetAttribute("Base") or disco.CFrame
	local top = CFrame.new(0, disco.Size.Y / 2, 0)
	local swing
	gong:GetAttributeChangedSignal("Golpe"):Connect(function()
		if not disco.Parent then return end
		local a = Instance.new("AudioPlayer")
		a.Asset, a.Volume, a.PlaybackSpeed = "rbxassetid://9125585534", 0.9, 0.92
		a.Parent = disco
		local em = Instance.new("AudioEmitter")
		em:SetDistanceAttenuation({[0] = 1, [20] = 0.9, [110] = 0.35, [260] = 0})
		em.Parent = disco
		local w = Instance.new("Wire")
		w.SourceInstance, w.TargetInstance, w.Parent = a, em, a
		a:Play()
		Debris:AddItem(a, 9)
		Debris:AddItem(em, 9)
		-- ondas de sonido
		local tex = CFG.TEX and CFG.TEX.RING
		for i = 0, tex and 2 or -1 do
			task.delay(i * 0.18, function()
				local p = Instance.new("Part")
				p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow, p.Transparency = true, false, false, false, false, 1
				p.Size, p.CFrame = Vector3.new(7, 7, 0.05), base
				p.Parent = workspace
				for _, f in {Enum.NormalId.Front, Enum.NormalId.Back} do
					local d = Instance.new("Decal")
					d.Texture, d.Face, d.Color3, d.Transparency = tex, f, Color3.fromRGB(255, 222, 130), 0.25
					d.Parent = p
					TweenService:Create(d, TweenInfo.new(0.9), {Transparency = 1}):Play()
				end
				TweenService:Create(p, TweenInfo.new(0.9, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {Size = Vector3.new(26, 26, 0.05)}):Play()
				Debris:AddItem(p, 1)
			end)
		end
		if swing then swing:Disconnect() end
		local t0 = os.clock()
		swing = RunService.PreSimulation:Connect(function()
			local t = os.clock() - t0
			if t > 5 or not disco.Parent then
				swing:Disconnect()
				swing = nil
				if disco.Parent then disco.CFrame = base end
				return
			end
			local k = math.exp(-t * 0.9)
			disco.CFrame = base * top * CFrame.Angles(math.sin(t * 5.2) * 0.42 * k, 0, math.sin(t * 60) * 0.012 * k) * top:Inverse()
		end)
	end)
end
task.spawn(function() setupGong(dojo:WaitForChild("Gong")) end)
