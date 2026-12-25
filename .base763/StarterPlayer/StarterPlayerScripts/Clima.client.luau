--[[
Clima (LocalScript)
De vez en cuando pasa una tormenta corta: nubes, lluvia, salpicaduras y relámpagos lejanos.
Si termina de día, sale el arcoíris un rato. La hora sale del reloj del servidor: todos ven la misma.
Solo es imagen y sonido. Para quitarlo, pon ACTIVO = false.
Para verlo en Studio: Lighting:SetAttribute("ProbarClima", 1) y ("ProbarArco", true); nil = normal.
]]
local ACTIVO = true
local CADA = 660     -- segundos entre el principio de una tormenta y el de la siguiente
local DURA = 95      -- lo que llueve
local ENTRA = 14     -- lo que tarda en llegar y en irse
local ARCO = 75      -- lo que dura el arcoíris
local VOLUMEN = 1    -- 0 = sin sonido de lluvia
if not ACTIVO then return end

local Lighting = game:GetService("Lighting")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local Debris = game:GetService("Debris")
local CFG = require(game:GetService("ReplicatedStorage"):WaitForChild("KamehamehaConfig"))
local mult = CFG.MULT -- sigue al modo de gráficos
local rgb = Color3.fromRGB

local function K(...)
	local v, out = {...}, {}
	for i = 1, #v, 2 do out[#out + 1] = NumberSequenceKeypoint.new(v[i], v[i + 1]) end
	return NumberSequence.new(out)
end
local function box(name, size)
	local p = Instance.new("Part")
	p.Name, p.Size, p.Transparency = name, size, 1
	p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = true, false, false, false, false
	p.Parent = workspace
	return p
end

-- ═════ Lluvia alrededor de la cámara ═════
local sky = box("Lluvia", Vector3.new(96, 1, 96))
local drops = Instance.new("ParticleEmitter")
drops.Texture = "rbxasset://textures/particles/smoke_main.dds"
drops.Shape, drops.ShapeStyle, drops.EmissionDirection = Enum.ParticleEmitterShape.Box, Enum.ParticleEmitterShapeStyle.Volume, Enum.NormalId.Bottom
drops.Orientation = Enum.ParticleOrientation.VelocityParallel
drops.Color = ColorSequence.new(rgb(206, 226, 250))
drops.Size, drops.Squash, drops.Transparency = K(0, 0.42, 1, 0.42), K(0, -2.6, 1, -2.6), K(0, 1, 0.08, 0.1, 0.85, 0.1, 1, 1) -- Squash negativo = alargada en la dirección en que se mueve
drops.Lifetime, drops.Speed, drops.SpreadAngle = NumberRange.new(0.5, 0.6), NumberRange.new(92, 112), Vector2.new(1.5, 1.5)
drops.LightInfluence, drops.LightEmission, drops.Rate = 0.35, 0.35, 0
drops.Parent = sky

local ground = box("Salpicaduras", Vector3.new(70, 0.2, 70))
local rings = Instance.new("ParticleEmitter")
rings.Texture = CFG.TEX and CFG.TEX.RING or "rbxasset://textures/particles/sparkles_main.dds"
rings.Shape, rings.ShapeStyle, rings.EmissionDirection = Enum.ParticleEmitterShape.Box, Enum.ParticleEmitterShapeStyle.Volume, Enum.NormalId.Top
rings.Orientation = Enum.ParticleOrientation.VelocityPerpendicular
rings.Color = ColorSequence.new(rgb(232, 242, 255))
rings.Size, rings.Transparency = K(0, 0.1, 1, 1.5), K(0, 0.25, 1, 1)
rings.Lifetime, rings.Speed, rings.SpreadAngle = NumberRange.new(0.25, 0.4), NumberRange.new(0.05), Vector2.new(0, 0)
rings.LightInfluence, rings.Rate = 0.5, 0
rings.Parent = ground

-- ═════ Sonido ═════
local out = Instance.new("AudioDeviceOutput")
out.Parent = script
local function track(asset)
	local a = Instance.new("AudioPlayer")
	a.Asset, a.Looping, a.Volume = asset, true, 0
	a.Parent = script
	local w = Instance.new("Wire")
	w.SourceInstance, w.TargetInstance, w.Parent = a, out, a
	return a
end
local rainSound, thunder = track("rbxassetid://9112854469"), track("rbxassetid://9120018411")
local function setVolume(a, v)
	a.Volume = v
	if v > 0.01 and not a.IsPlaying then a:Play() elseif v <= 0.01 and a.IsPlaying then a:Stop() end
end

-- ═════ Relámpagos: lejos, detrás de los cañones ═════
local flash = Instance.new("ColorCorrectionEffect")
flash.Name = "Relampago"
flash.Parent = Lighting
local function bolt(cam)
	local a = math.random() * math.pi * 2
	local look = cam.CFrame.LookVector
	if math.random() < 0.6 then a = math.atan2(look.Z, look.X) + (math.random() - 0.5) * 1.1 end -- casi siempre a la vista
	local base = Vector3.new(cam.CFrame.X, 0, cam.CFrame.Z) + Vector3.new(math.cos(a), 0, math.sin(a)) * math.random(620, 860)
	local p = box("Rayo", Vector3.one)
	p.CFrame = CFrame.new(base)
	local function strand(from, steps, drop, width)
		local prev, at = nil, from
		for i = 0, steps do
			local n = Instance.new("Attachment")
			n.Position = at
			n.Parent = p
			if prev then
				local b = Instance.new("Beam")
				b.Attachment0, b.Attachment1, b.FaceCamera, b.Segments = prev, n, true, 1
				b.Width0, b.Width1 = width * (1 - (i - 1) / steps * 0.7), width * (1 - i / steps * 0.7)
				b.Color, b.LightEmission, b.LightInfluence, b.Transparency = ColorSequence.new(rgb(226, 232, 255)), 1, 0, NumberSequence.new(0)
				b.Parent = p
			end
			prev = n
			if width > 5 and i > 1 and math.random() < 0.3 then strand(at, 4, drop * 0.7, width * 0.45) end
			at += Vector3.new(math.random(-34, 34), -drop, math.random(-34, 34))
		end
	end
	strand(Vector3.new(0, 420, 0), 11, 40, 7)
	Debris:AddItem(p, 0.5)
	-- un solo destello suave, sin parpadeos
	flash.Brightness = 0.07
	TweenService:Create(flash, TweenInfo.new(0.55, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {Brightness = 0}):Play()
	task.delay(0.12, function()
		for _, b in ipairs(p:GetChildren()) do
			if b:IsA("Beam") then TweenService:Create(b, TweenInfo.new(0.3), {Width0 = 0, Width1 = 0}):Play() end
		end
	end)
end

-- ═════ Arcoíris: enfrente del sol ═════
local arc
local function rainbow(on)
	if on == (arc ~= nil) then return end
	if not on then
		local old = arc
		arc = nil
		TweenService:Create(old.Gui.Arco, TweenInfo.new(4), {ImageTransparency = 1}):Play()
		Debris:AddItem(old, 4.5)
		return
	end
	local sun = Lighting:GetSunDirection() * Vector3.new(1, 0, 1)
	local dir = sun.Magnitude > 0.1 and -sun.Unit or Vector3.zAxis
	arc = box("Arcoiris", Vector3.new(1040, 520, 1))
	local at = dir * 900 + Vector3.new(0, 250, 0)
	arc.CFrame = CFrame.lookAt(at, at - dir)
	local gui = Instance.new("SurfaceGui")
	gui.Name, gui.Face, gui.LightInfluence, gui.MaxDistance = "Gui", Enum.NormalId.Front, 0, 4000
	gui.SizingMode, gui.CanvasSize = Enum.SurfaceGuiSizingMode.FixedSize, Vector2.new(1024, 512)
	gui.Parent = arc
	local img = Instance.new("ImageLabel")
	img.Name, img.Image, img.Size, img.BackgroundTransparency, img.ImageTransparency = "Arco", "rbxassetid://89998636394458", UDim2.fromScale(1, 1), 1, 1
	img.Parent = gui
	TweenService:Create(img, TweenInfo.new(5), {ImageTransparency = 0.38}):Play()
end

-- ═════ Bucle ═════
local solid = RaycastParams.new()
solid.FilterType = Enum.RaycastFilterType.Include
solid.FilterDescendantsInstances = {workspace.Terrain, workspace:WaitForChild("Mapa")}
solid.IgnoreWater = false
local wet, acc, nextBolt, covered = 0, 0, 0, false
RunService.Heartbeat:Connect(function(dt)
	acc += dt
	if acc < 0.1 then return end
	local step = acc
	acc = 0
	local cam = workspace.CurrentCamera
	if not cam then return end
	local t = workspace:GetServerTimeNow() % CADA
	local want = math.clamp(math.min(t / ENTRA, (DURA - t) / ENTRA), 0, 1)
	local try = Lighting:GetAttribute("ProbarClima")
	if type(try) == "number" then want = try end
	wet += (want - wet) * math.min(1, step * 0.8)
	if wet < 0.01 and want == 0 then wet = 0 end
	local p = cam.CFrame.Position
	local above = math.clamp((300 - p.Y) / 60, 0, 1) -- en el Templo del Cielo se está por encima de las nubes
	if (Lighting:GetAttribute("Lluvia") or 0) ~= wet * above then Lighting:SetAttribute("Lluvia", wet * above) end
	local busy = cam.CameraType ~= Enum.CameraType.Custom or Lighting:GetAttribute("CieloOcupado")
	local rain = math.clamp((wet - 0.35) / 0.65, 0, 1) * above * (busy and 0 or 1)
	if Lighting:GetAttribute("EnNieve") then rain = 0 end -- en el claro nevado nieva (NieveViva)

	covered = false
	if rain > 0 then
		covered = workspace:Raycast(p, Vector3.new(0, 90, 0), solid) ~= nil -- bajo techo o en la cueva no cae encima
		local ahead = p + cam.CFrame.LookVector * Vector3.new(26, 0, 26)
		sky.Position = Vector3.new(ahead.X, p.Y + 30, ahead.Z)
		local hit = workspace:Raycast(ahead + Vector3.new(0, 6, 0), Vector3.new(0, -60, 0), solid)
		if hit then ground.Position = hit.Position + Vector3.new(0, 0.12, 0) end
		rings.Rate = hit and hit.Normal.Y > 0.95 and not covered and 260 * mult * rain or 0
		if os.clock() > nextBolt then
			if nextBolt > 0 and rain > 0.7 and not covered then bolt(cam) end
			nextBolt = os.clock() + math.random(7, 17)
		end
	else
		rings.Rate = 0
	end
	drops.Rate = covered and 0 or 620 * mult * rain
	setVolume(rainSound, 0.55 * VOLUMEN * rain * (covered and 0.4 or 1))
	setVolume(thunder, 2 * VOLUMEN * rain * (covered and 0.6 or 1))
	rainbow(Lighting:GetAttribute("ProbarArco") == true
		or (type(try) ~= "number" and t > DURA - 4 and t < DURA + ARCO and (Lighting:GetAttribute("Noche") or 0) < 0.25 and p.Y < 300))
end)
