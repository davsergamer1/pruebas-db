--[[
====================================================
Kamehameha / Aura.lua  (ModuleScript)
====================================================
Auras que ven TODOS, guiadas por atributos que pone el servidor en cada personaje:
  KiCharging -> aura blanca/cian intensa (cargando ki)
  SSJ        -> aura dorada, pelo dorado, luz, estallido al transformarse
  Kaioken    -> aura roja carmesi intensa, chispas y estallido
  Flying     -> estela tenue
Aura.Init() engancha a todos los jugadores, presentes y futuros.
]]

local Players = game:GetService("Players")
local Debris  = game:GetService("Debris")

local Utils     = require(script.Parent.Utils)
local VFX       = require(script.Parent.VFX)
local Extras    = require(script.Parent.Extras)
local UI        = require(script.Parent.UI)
local Camera    = require(script.Parent.Camera)
local CFG       = require(script.Parent.Config)
local Transform = require(script.Parent.Transform)
local FormAura  = require(script.Parent.FormAura)

local CSQ, NSQ = Utils.CSQ, Utils.NSQ
local player = Players.LocalPlayer
local ctx = nil
local Aura = {}

local function isHair(acc)
	if not acc:IsA("Accessory") then return false end
	local ok, t = pcall(function() return acc.AccessoryType end)
	return (ok and t == Enum.AccessoryType.Hair) or acc.Name:lower():find("hair") ~= nil
end

-- Guarda y restaura el pelo segun la forma (SSJ=dorado, Kaioken=no cambia el pelo)
local function setHair(char, on, store, color, noFlash)
	color = color or CFG.GOLD
	if color == CFG.GOLD then color = Color3.fromRGB(222, 160, 8) end -- dorado mas profundo: el Neon con Bloom se quema a blanco
	for _, acc in ipairs(char:GetChildren()) do
		local h = isHair(acc) and acc:FindFirstChild("Handle")
		if h then
			if on then
				local fresh = not store[h]
				if not store[h] then
					local mesh = h:FindFirstChildOfClass("SpecialMesh")
					local sa   = h:FindFirstChildOfClass("SurfaceAppearance")
					store[h] = {color = h.Color, material = h.Material, tex = h:IsA("MeshPart") and h.TextureID or nil, mesh = mesh, meshTex = mesh and mesh.TextureId, vc = mesh and mesh.VertexColor, sa = sa}
					if sa then sa.Parent = nil end
				end
				h.Color = color; h.Material = Enum.Material.Neon
				if h:IsA("MeshPart") then h.TextureID = "" end
				local mesh = store[h].mesh
				if mesh then mesh.TextureId = ""; mesh.VertexColor = Vector3.new(color.R, color.G, color.B) end
				-- destello: el pelo parpadea blanco/dorado antes de quedarse dorado (como en el anime)
				if fresh and not noFlash then
					task.spawn(function()
						for i = 1, 8 do
							if not h.Parent then return end
							h.Color = (i % 2 == 1) and Color3.new(1, 1, 1) or color
							task.wait(0.05)
						end
						if h.Parent and store[h] then h.Color = color end
					end)
				end
			elseif store[h] then
				local o = store[h]; store[h] = nil
				h.Color, h.Material = o.color, o.material
				if o.tex  then h.TextureID = o.tex end
				if o.mesh then o.mesh.TextureId = o.meshTex; o.mesh.VertexColor = o.vc end
				if o.sa   then o.sa.Parent = h end
			end
		end
	end
end

local function setup(char)
	local root = char:WaitForChild("HumanoidRootPart", 8)
	if not root then return end

	-- Ki-Aura base (carga / vuelo)
	local base = Instance.new("Part")
	base.Name = "KiAuraBase"; base.Size = Vector3.new(3.4, 0.4, 3.4); base.Transparency = 1
	base.CanCollide, base.CanQuery, base.CanTouch, base.Massless, base.CastShadow = false, false, false, true, false
	base.CFrame = root.CFrame * CFrame.new(0, -2.6, 0)
	local weld = Instance.new("WeldConstraint")
	weld.Part0, weld.Part1 = root, base; weld.Parent = base; base.Parent = char

	local mult   = CFG.PART_MULT or 1
	local flames = Utils.addParticles(base, {Texture = CFG.PARTICLE_FLARE_TEXTURE or "", Size = NSQ(0,1.6,0.5,2.6,1,0.3), Transparency = NSQ(0,0.5,0.6,0.72,1,1), Lifetime = NumberRange.new(0.4,0.75), Speed = NumberRange.new(10,18), EmissionDirection = Enum.NormalId.Top, SpreadAngle = Vector2.new(5,5), LockedToPart = true, Rate = 0})
	local sparks = Utils.addParticles(base, {Texture = CFG.PARTICLE_SPARK_TEXTURE or "", Size = NSQ(0,0.45,1,0), Transparency = NSQ(0,0,1,1), Lifetime = NumberRange.new(0.35,0.8), Speed = NumberRange.new(14,28), EmissionDirection = Enum.NormalId.Top, SpreadAngle = Vector2.new(28,28), Rate = 0})
	local light  = Instance.new("PointLight")
	light.Name = "KiAuraLight"; light.Range = 18; light.Brightness = 2.5; light.Enabled = false; light.Parent = root
	local hl = Instance.new("Highlight")
	hl.Name = "KiAuraHL"; hl.FillTransparency = 0.9; hl.OutlineTransparency = 0.2
	hl.DepthMode = Enum.HighlightDepthMode.Occluded; hl.Enabled = false; hl.Parent = char

	local wasSSJ = false; local wasKaioken = false
	local hairStore = {}; local stopFormAura = nil

	-- Carga de ki: del suelo se levantan piedras que flotan y giran; al soltar, caen y se deshacen
	local rockFolder, rockList, rockConn, rocksOn = nil, {}, nil, false
	local function easeOut(x) x = math.clamp(x, 0, 1); return 1 - (1 - x) ^ 3 end
	local function killRocks()
		if rockConn then rockConn:Disconnect(); rockConn = nil end
		if rockFolder then rockFolder:Destroy(); rockFolder = nil end
		rockList = {}
	end
	local function spawnRock()
		local params = RaycastParams.new()
		params.FilterDescendantsInstances = {char}
		params.FilterType = Enum.RaycastFilterType.Exclude
		local hit = workspace:Raycast(root.Position, Vector3.new(0, -9, 0), params)
		if not hit then return end
		local ang = math.random() * math.pi * 2
		local r = 3.4 + math.random() * 3.6
		local base = Vector3.new(root.Position.X + math.cos(ang) * r, hit.Position.Y + 0.15, root.Position.Z + math.sin(ang) * r)
		local sz = 0.3 + math.random() * 0.75
		local rock = Instance.new("Part")
		rock.Anchored = true
		rock.CanCollide, rock.CanTouch, rock.CanQuery = false, false, false
		rock.Size = Vector3.new(sz, sz * 0.8, sz * 1.1)
		rock.Material = Enum.Material.Slate
		local gc = hit.Instance:IsA("BasePart") and hit.Instance.Color or Color3.fromRGB(110, 105, 100)
		rock.Color = gc:Lerp(Color3.fromRGB(80, 74, 68), 0.75)
		rock.Transparency = 1
		rock.CFrame = CFrame.new(base) * CFrame.Angles(math.random() * 3, math.random() * 3, math.random() * 3)
		rock.Parent = rockFolder
		table.insert(rockList, {
			p = rock, base = base, born = tick(), up = 0.8 + math.random() * 1.9, ph = math.random() * 6.28,
			rx = (math.random() - 0.5) * 1.6, ry = (math.random() - 0.5) * 1.6, rz = (math.random() - 0.5) * 1.6,
			rot = CFrame.Angles(math.random() * 3, math.random() * 3, math.random() * 3), fallT = nil, h0 = 0,
		})
	end
	local function ensureRockLoop()
		if rockConn then return end
		rockConn = game:GetService("RunService").Heartbeat:Connect(function(dt)
			if not char.Parent or not root.Parent then killRocks() return end
			local now = tick()
			for i = #rockList, 1, -1 do
				local d = rockList[i]
				if not d.p.Parent then
					table.remove(rockList, i)
				else
					local h, tr
					if d.fallT == nil then
						local k = easeOut((now - d.born) / 1.1)
						h = d.up * k + 0.15 * math.sin(now * 2.2 + d.ph) * k
						tr = 1 - math.clamp((now - d.born) / 0.25, 0, 1)
					else
						local f = math.clamp((now - d.fallT) / 0.6, 0, 1)
						h = d.h0 * (1 - f * f)
						tr = f * f * f
						if f >= 1 then d.p:Destroy(); table.remove(rockList, i); h = nil end
					end
					if h then
						d.h0 = h
						d.rot = d.rot * CFrame.Angles(d.rx * dt, d.ry * dt, d.rz * dt)
						d.p.CFrame = CFrame.new(d.base + Vector3.new(0, h, 0)) * d.rot
						d.p.Transparency = tr
					end
				end
			end
			if not rocksOn and #rockList == 0 then killRocks() end
		end)
	end
	-- puntas de roca que revientan del piso al cargar y se hunden al soltar
	local crackF
	local spikeFolder
	local spikeList = {}
	local TS = game:GetService("TweenService")
	local function chargeColor()
		if char:GetAttribute("SSJ") == true then return CFG.GOLD end
		if char:GetAttribute("Kaioken") == true then return CFG.CRIMSON or Color3.fromRGB(255, 35, 45) end
		return CFG.CYAN
	end
	local crackSegs = {}
	-- todas las rocas revientan del piso A LA VEZ, en dos anillos, con cristales gemelos y escombros
	local function eruptRing()
		if not spikeFolder then return end
		local params = RaycastParams.new()
		params.FilterDescendantsInstances = {char, spikeFolder}
		params.FilterType = Enum.RaycastFilterType.Exclude
		local hit = workspace:Raycast(root.Position, Vector3.new(0, -9, 0), params)
		if not hit then return end
		local center = Vector3.new(root.Position.X, hit.Position.Y, root.Position.Z)
		local gc = hit.Instance:IsA("BasePart") and hit.Instance.Color or Color3.fromRGB(110, 105, 100)
		local rockCol = gc:Lerp(Color3.fromRGB(52, 48, 46), 0.88)
		local function add(cls, size, cf, buriedCf, color, delay)
			local p = Instance.new(cls)
			p.Anchored = true
			p.CanCollide, p.CanTouch, p.CanQuery = false, false, false
			p.Size = size
			p.Material = Enum.Material.Basalt
			p.Reflectance = 0
			p.Color = color
			p.CFrame = buriedCf
			p.Parent = spikeFolder
			task.delay(delay, function()
				if p.Parent then
					TS:Create(p, TweenInfo.new(0.2, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {CFrame = cf}):Play()
				end
			end)
			table.insert(spikeList, {{p = p, buried = buriedCf}})
		end
		local function crystal(base, outYaw, tilt, h, w, delay, color)
			local face = CFrame.new(base) * CFrame.Angles(0, outYaw, 0) * CFrame.Angles(-tilt, 0, 0)
			for i = 1, 2 do
				local flip = (i == 2) and CFrame.Angles(0, math.pi, 0) or CFrame.new()
				add("WedgePart", Vector3.new(w, h, w * 0.85),
					face * CFrame.new(0, h / 2 - 0.35, 0) * flip,
					face * CFrame.new(0, -h / 2 - 0.5, 0) * flip,
					(i == 1) and color or color:Lerp(Color3.fromRGB(28, 26, 25), 0.35), delay)
			end
		end
		local rings = {
			{n = 10, r = 4.9, h0 = 1.5, h1 = 2.5, w0 = 1.1, w1 = 1.6},
			{n = 14, r = 7.0, h0 = 0.9, h1 = 1.7, w0 = 0.8, w1 = 1.2},
		}
		local off = math.random() * 6.28
		for ri, rg in ipairs(rings) do
			for i = 1, rg.n do
				local ang = off + (i / rg.n) * math.pi * 2 + (math.random() - 0.5) * 0.14 + ri * 0.3
				local r = rg.r + (math.random() - 0.5) * 0.7
				local base = center + Vector3.new(math.cos(ang) * r, 0, math.sin(ang) * r)
				local outYaw = math.atan2(-(base.X - center.X), -(base.Z - center.Z))
				local d = math.random() * 0.1
				local h = rg.h0 + math.random() * (rg.h1 - rg.h0)
				local w = rg.w0 + math.random() * (rg.w1 - rg.w0)
				local tint = rockCol:Lerp(Color3.fromRGB(80, 74, 70), math.random() * 0.3)
				-- cristal principal + cristal gemelo mas pequeno y mas inclinado
				crystal(base, outYaw, math.rad(7 + math.random() * 14), h, w, d, tint)
				local side = Vector3.new(-math.sin(ang), 0, math.cos(ang)) * (w * 0.8) * ((i % 2 == 0) and 1 or -1)
				crystal(base + side, outYaw + (math.random() - 0.5) * 0.6, math.rad(18 + math.random() * 14), h * 0.6, w * 0.7, d + 0.03, tint)
				-- escombros en la base
				for _ = 1, 2 do
					local cs = 0.25 + math.random() * 0.5
					local cp = base + Vector3.new((math.random() - 0.5) * 1.6, 0, (math.random() - 0.5) * 1.6)
					local rot = CFrame.Angles(math.random() * 3, math.random() * 3, math.random() * 3)
					add("Part", Vector3.new(cs, cs * 0.8, cs * 1.1), CFrame.new(cp + Vector3.new(0, cs * 0.35, 0)) * rot, CFrame.new(cp - Vector3.new(0, cs, 0)) * rot, tint, d)
				end
			end
		end
		-- golpe de polvo bajo, rapido (pequeno para no tapar la camara)
		pcall(function()
			local dp = Instance.new("Part")
			dp.Transparency = 1; dp.Anchored = true; dp.CanCollide = false; dp.CanTouch = false; dp.CanQuery = false
			dp.Size = Vector3.new(3, 0.2, 3)
			dp.CFrame = CFrame.new(center + Vector3.new(0, 0.3, 0))
			dp.Parent = spikeFolder
			local e = Instance.new("ParticleEmitter")
			e.Texture = "rbxasset://textures/particles/smoke_main.dds"
			e.Color = ColorSequence.new(gc:Lerp(Color3.fromRGB(120, 115, 110), 0.5))
			e.LightEmission = 0
			e.Size = NumberSequence.new({NumberSequenceKeypoint.new(0, 0.8), NumberSequenceKeypoint.new(1, 2.8)})
			e.Transparency = NumberSequence.new({NumberSequenceKeypoint.new(0, 0.55), NumberSequenceKeypoint.new(1, 1)})
			e.Lifetime = NumberRange.new(0.6, 1.0)
			e.Speed = NumberRange.new(14, 22)
			e.Shape = Enum.ParticleEmitterShape.Cylinder
			e.ShapeStyle = Enum.ParticleEmitterShapeStyle.Surface
			e.ShapeInOut = Enum.ParticleEmitterShapeInOut.Outward
			e.EmissionDirection = Enum.NormalId.Top
			e.SpreadAngle = Vector2.new(6, 6)
			e.Drag = 3
			e.Rate = 0
			e.Parent = dp
			e:Emit(26)
		end)
	end
	-- grietas brillantes persistentes que se abren del centro hasta las rocas y "respiran" mientras se carga
	local function buildCracks()
		if not crackF then return end
		local params = RaycastParams.new()
		params.FilterDescendantsInstances = {char, spikeFolder, crackF}
		params.FilterType = Enum.RaycastFilterType.Exclude
		local hit = workspace:Raycast(root.Position, Vector3.new(0, -9, 0), params)
		if not hit then return end
		local center = Vector3.new(root.Position.X, hit.Position.Y + 0.07, root.Position.Z)
		local col = chargeColor()
		crackSegs = {}
		local nCr = 13
		local off = math.random() * 6.28
		for i = 1, nCr do
			local ang = off + (i / nCr) * math.pi * 2 + (math.random() - 0.5) * 0.25
			local dir = Vector3.new(math.cos(ang), 0, math.sin(ang))
			local prev = center + dir * 1.6
			local total = 6.8 + math.random() * 3.2
			local segs = 6
			for sg = 1, segs do
				local step = total / segs
				local jag = Vector3.new(-dir.Z, 0, dir.X) * (math.random() - 0.5) * step * 0.9
				local nxt = prev + dir * step + jag
				local dist = (nxt - prev).Magnitude
				local width = 0.34 * (1 - (sg - 1) / (segs + 1)) + 0.07
				local seg = Instance.new("Part")
				seg.Anchored = true
				seg.CanCollide, seg.CanTouch, seg.CanQuery, seg.CastShadow = false, false, false, false
				seg.Material = Enum.Material.Neon
				seg.Color = col
				seg.Size = Vector3.new(width, 0.05, dist)
				seg.CFrame = CFrame.lookAt(prev, nxt) * CFrame.new(0, 0, -dist / 2)
				seg.Transparency = 1
				seg.Parent = crackF
				table.insert(crackSegs, {p = seg, ph = math.random() * 6.28})
				-- la grieta se abre en una ola desde el centro hacia afuera
				task.delay((sg - 1) * 0.045, function()
					if seg.Parent then TS:Create(seg, TweenInfo.new(0.12), {Transparency = 0.15}):Play() end
				end)
				prev = nxt
			end
		end
		task.spawn(function()
			task.wait(0.5)
			local t0 = tick()
			while rocksOn and crackF and crackF.Parent do
				local t = tick() - t0
				for _, c in ipairs(crackSegs) do
					if c.p.Parent then c.p.Transparency = 0.1 + 0.22 * (0.5 + 0.5 * math.sin(t * 5 + c.ph)) end
				end
				task.wait(0.05)
			end
		end)
	end
	local function fadeCracks()
		local f = crackF
		crackF = nil
		if not f then return end
		for _, c in ipairs(crackSegs) do
			if c.p.Parent then TS:Create(c.p, TweenInfo.new(0.5), {Transparency = 1}):Play() end
		end
		crackSegs = {}
		Debris:AddItem(f, 0.8)
	end
	local function sinkSpikes()
		local folder, list = spikeFolder, spikeList
		spikeFolder, spikeList = nil, {}
		for _, parts in ipairs(list) do
			for _, d in ipairs(parts) do
				if d.p.Parent then
					task.delay(math.random() * 0.2, function()
						if d.p.Parent then
							TS:Create(d.p, TweenInfo.new(0.5, Enum.EasingStyle.Quad, Enum.EasingDirection.In), {CFrame = d.buried}):Play()
						end
					end)
				end
			end
		end
		if folder then Debris:AddItem(folder, 1.0) end
	end
	local windPart
	local function airPulse(strength, n)
		local floorY = root.Position.Y - 2.9
		local hit = workspace:Raycast(root.Position, Vector3.new(0, -9, 0), (function()
			local rp = RaycastParams.new(); rp.FilterDescendantsInstances = {char}; rp.FilterType = Enum.RaycastFilterType.Exclude; return rp
		end)())
		if hit then floorY = hit.Position.Y end
		local floorPos = Vector3.new(root.Position.X, floorY + 0.15, root.Position.Z)
		local col = (char:GetAttribute("SSJ") == true) and CFG.GOLD or ((char:GetAttribute("Kaioken") == true) and (CFG.CRIMSON or Color3.fromRGB(255, 35, 45)) or CFG.WHITE)
		local fx = Instance.new("Folder")
		fx.Name = "KiChargePulse"; fx.Parent = workspace
		Debris:AddItem(fx, 2.2)
		-- ondas de aire: dos anillos que se expanden por el suelo
		pcall(function()
			-- (sin anillos de onda: ensuciaban el piso con luz azul)
		end)
		-- polvo que sale despedido hacia afuera
		-- temblor de camara solo para quien carga
		if char == player.Character then
			pcall(function() Camera.Shake(0.10 + 0.10 * strength, 0.55, 1.0) end)
		end
	end
	local function startWind()
		if windPart and windPart.Parent then return end
		windPart = Instance.new("Part")
		windPart.Name = "KiChargeWind"
		windPart.Size = Vector3.new(6, 0.4, 6)
		windPart.Transparency = 1
		windPart.CanCollide, windPart.CanQuery, windPart.CanTouch, windPart.Massless, windPart.CastShadow = false, false, false, true, false
		windPart.CFrame = root.CFrame * CFrame.new(0, -2.7, 0)
		local w = Instance.new("WeldConstraint"); w.Part0, w.Part1 = root, windPart; w.Parent = windPart
		windPart.Parent = char
		local e = Instance.new("ParticleEmitter")
		e.Name = "KiChargeWindEm"
		e.Texture = "rbxasset://textures/particles/smoke_main.dds"
		e.Color = ColorSequence.new(Color3.fromRGB(190, 215, 235))
		e.LightEmission = 0.05
		e.Size = NumberSequence.new({NumberSequenceKeypoint.new(0, 0.3), NumberSequenceKeypoint.new(0.5, 0.9), NumberSequenceKeypoint.new(1, 1.3)})
		e.Transparency = NumberSequence.new({NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.2, 0.93), NumberSequenceKeypoint.new(1, 1)})
		e.Lifetime = NumberRange.new(0.6, 1.0)
		e.Speed = NumberRange.new(7, 13)
		e.Acceleration = Vector3.new(0, 6, 0)
		e.Rate = 14
		e.Shape = Enum.ParticleEmitterShape.Cylinder
		e.ShapeStyle = Enum.ParticleEmitterShapeStyle.Surface
		e.ShapeInOut = Enum.ParticleEmitterShapeInOut.Outward
		e.EmissionDirection = Enum.NormalId.Top
		e.SpreadAngle = Vector2.new(14, 14)
		e.Rotation = NumberRange.new(0, 360)
		e.Parent = windPart
	end
	local function stopWind()
		if windPart and windPart.Parent then
			local em = windPart:FindFirstChild("KiChargeWindEm")
			if em then em.Enabled = false end
			Debris:AddItem(windPart, 1.4)
		end
		windPart = nil
	end
	local function setRocks(on)
		if on == rocksOn then return end
		rocksOn = on
		if on then
			startWind()
			spikeFolder = Instance.new("Folder")
			spikeFolder.Name = "KiChargeSpikes_" .. char.Name
			spikeFolder.Parent = workspace
			eruptRing()
			crackF = Instance.new("Folder")
			crackF.Name = "KiChargeCracks_" .. char.Name
			crackF.Parent = workspace
			buildCracks()
			task.spawn(function()
				local n = 0
				while rocksOn and char.Parent and root.Parent do
					n += 1
					airPulse(n == 1 and 1 or math.min(0.8, 0.3 + n * 0.08), n) -- los pulsos se hacen mas fuertes cuanto mas se carga
					task.wait(0.7)
				end
			end)
			if not rockFolder or not rockFolder.Parent then
				rockFolder = Instance.new("Folder")
				rockFolder.Name = "KiChargeRocks_" .. char.Name
				rockFolder.Parent = workspace
			end
			ensureRockLoop()
			task.spawn(function()
				local maxN = math.max(4, math.floor(11 * (CFG.PART_MULT or 1)))
				while rocksOn and char.Parent and root.Parent do
					if #rockList < maxN then spawnRock() end
					task.wait(0.14)
				end
			end)
		else
			stopWind()
			sinkSpikes()
			fadeCracks()
			local now = tick()
			for _, d in ipairs(rockList) do
				if d.fallT == nil then d.fallT = now - math.random() * 0.15 end
			end
		end
	end

	-- Ki-aura: se silencia cuando hay forma activa (FormAura la gestiona por separado)
	local function refresh()
		if not char.Parent then return end
		local charging = char:GetAttribute("KiCharging") == true
		local ssj      = char:GetAttribute("SSJ")        == true
		local kaioken  = char:GetAttribute("Kaioken")    == true
		local flying   = char:GetAttribute("Flying")     == true
		setRocks(charging)
		if (ssj or kaioken) and not charging then
			flames.Rate = 0; sparks.Rate = 0; light.Enabled = false; hl.Enabled = false
			return
		end
		local color = ssj and CFG.GOLD or (kaioken and (CFG.CRIMSON or Color3.fromRGB(255, 35, 45)) or CFG.CYAN)
		local rate  = charging and 75 or (flying and 10 or 0)
		flames.Rate  = rate * mult
		flames.Color = CSQ(0, CFG.WHITE, 0.35, color, 1, color)
		sparks.Rate  = charging and (36*mult) or 0
		sparks.Color = CSQ(0, CFG.WHITE, 1, color)
		light.Enabled = charging or flying; light.Color = color; light.Range = charging and 7 or 10; light.Brightness = charging and 0.9 or 0.8
		hl.Enabled = charging; hl.FillColor = color; hl.OutlineColor = color
	end

	local formActive = nil
	local transformLock = false -- true solo mientras ESTA secuencia tiene el estado ocupado (no pisa una habilidad en uso)

	-- Durante la carga, el pelo cambia gradualmente de oscuro a dorado.
	local hairFlickId = 0
	local function hairFlicker(my, dur, kind)
		local GOLD = Color3.fromRGB(222, 160, 8)
		local dark = Color3.fromRGB(22, 18, 20)
		local hairs = {}
		for _, acc in ipairs(char:GetChildren()) do
			local h = isHair(acc) and acc:FindFirstChild("Handle")
			if h then
				table.insert(hairs, h)
			end
		end
		local t0 = tick()
		local isGold = false
		local function setLook(gold)
			if gold == isGold then return end
			isGold = gold
			if gold then setHair(char, true, hairStore, GOLD, true)
			else setHair(char, false, hairStore) end
		end
		setLook(false)
		while hairFlickId == my and formActive == kind and char.Parent and tick() - t0 < dur do
			local p = math.clamp((tick() - t0) / dur, 0, 1)
			-- calmado: aguanta cada estado un rato; cada vez mas tiempo en amarillo
			setLook(math.random() < (0.2 + 0.7 * p))
			task.wait(0.32 - 0.12 * p + math.random() * 0.18)
		end
		if hairFlickId == my then setLook(true) end
	end

	-- Activa forma: Transform cinematográfico luego FormAura permanente
	local function activateForm(kind)
		local isKaioken = (kind == "kaioken")
		local attrName  = isKaioken and "Kaioken" or "SSJ"
		local gatherT, holdT = Transform.Timing(kind)
		local fxDelay   = isKaioken and 0.55 or (gatherT + 0.1) -- aura permanente entra justo tras el estallido
		formActive = kind

		local isLocal = (char == player.Character)
		local hum = char:FindFirstChildOfClass("Humanoid")

		if isLocal then
			-- Bloquear movimiento durante el gathering
			if ctx and ctx.lock then
				ctx.lock(char)
			elseif hum then
				hum.WalkSpeed = 0
			end
			if ctx and ctx.setBusy and not (ctx.busy and ctx.busy()) then
				transformLock = true
				ctx.setBusy("transform")
			end

			if not isKaioken and gatherT > 4 then
				hairFlickId += 1
				local myFlick = hairFlickId
				local flickDur = math.max(gatherT - 0.6, 4)
				task.delay(0.6, function()
					task.spawn(hairFlicker, myFlick, flickDur, kind)
				end)
			end

			-- Solo el jugador local ve la secuencia completa de Transform
			Transform.Play(char, root, kind, function()
				-- onFlash: en el instante del destello se cambia el pelo (solo SSJ) y se desbloquea el movimiento
				if formActive == kind and char:GetAttribute(attrName) == true then
					if not isKaioken then
						hairFlickId += 1
						setHair(char, true, hairStore, CFG.GOLD, true)
					end
					-- se suelta el control al terminar el grito (holdT), no en el destello
					task.delay(holdT, function()
						if formActive ~= kind then return end
						if transformLock then
							transformLock = false
							if ctx and ctx.unlock then
								ctx.unlock(char)
							end
							if ctx and ctx.setBusy then
								ctx.setBusy(nil)
							end
						end
						if hum and hum.Health > 0 and not (ctx and ctx.busy and ctx.busy()) then
							local mult = isKaioken and (CFG.KAIOKEN_SPEED_MULT or 1.45) or (CFG.SSJ_SPEED_MULT or 1.6)
							hum.WalkSpeed = CFG.WALK_SPEED * mult
						end
					end)
				end
			end)
			task.delay(fxDelay, function()
				if not char.Parent then return end
				if char:GetAttribute(attrName) ~= true then return end
				if stopFormAura then pcall(stopFormAura) end
				stopFormAura = FormAura.Start(char, root, kind)
			end)
		else
			-- Otros jugadores: solo estallido instantaneo + FormAura
			local folder = Instance.new("Folder")
			folder.Name = "BurstFX"; folder.Parent = workspace
			Debris:AddItem(folder, 2)
			local color = isKaioken and (CFG.CRIMSON or Color3.fromRGB(255,35,45)) or CFG.GOLD
			local pos   = root.Position
			local ball  = Utils.newBall(1.5, color, 0, pos, folder)
			ball.Material = Enum.Material.ForceField
			Utils.addLight(ball, 10, 40, color)
			Utils.TW(ball, {Size = Vector3.one*22}, 0.5, Utils.ES.Quart, Utils.ED.Out)
			Utils.TW(ball, {Transparency = 1}, 0.5, Utils.ES.Quad, Utils.ED.In)
			for i = 1, 3 do
				local col = (i == 2) and CFG.WHITE or color
				VFX.spawnExpandingRing(folder, pos - Vector3.new(0,2.6,0), Vector3.new(0,1,0), (i-1)*0.1, 10+i*6, 0.5, col)
			end
			if stopFormAura then pcall(stopFormAura) end
			stopFormAura = FormAura.Start(char, root, kind)
			if not isKaioken then setHair(char, true, hairStore, CFG.GOLD) end
		end
	end

	local function deactivateForm()
		formActive = nil
		hairFlickId += 1
		Transform.Stop(char)
		if stopFormAura then pcall(stopFormAura); stopFormAura = nil end
		setHair(char, false, hairStore)

		local isLocal = (char == player.Character)
		if isLocal then
			-- solo suelta lo que esta secuencia bloqueó; si hay otra habilidad en uso, no la toca
			if transformLock then
				transformLock = false
				if ctx and ctx.unlock then
					ctx.unlock(char)
				end
				if ctx and ctx.setBusy then
					ctx.setBusy(nil)
				end
			end
			local hum = char:FindFirstChildOfClass("Humanoid")
			if hum and hum.Health > 0 and not (ctx and ctx.busy and ctx.busy()) then
				hum.WalkSpeed = CFG.WALK_SPEED
			end
		end
	end

	-- Listeners de atributos
	local hum = char:FindFirstChildOfClass("Humanoid")
	if hum then
		hum.Died:Connect(function()
			deactivateForm()
		end)
	end

	char:GetAttributeChangedSignal("SSJ"):Connect(function()
		if not char.Parent then return end
		local val = char:GetAttribute("SSJ") == true
		if val and not wasSSJ then wasSSJ = true; activateForm("ssj")
		elseif not val and wasSSJ then wasSSJ = false; deactivateForm() end
		refresh()
	end)
	char:GetAttributeChangedSignal("Kaioken"):Connect(function()
		if not char.Parent then return end
		local val = char:GetAttribute("Kaioken") == true
		if val and not wasKaioken then wasKaioken = true; activateForm("kaioken")
		elseif not val and wasKaioken then wasKaioken = false; deactivateForm() end
		refresh()
	end)
	char:GetAttributeChangedSignal("KiCharging"):Connect(refresh)
	char:GetAttributeChangedSignal("Flying"):Connect(refresh)

	-- Estado inicial (si spawnea ya transformado)
	wasSSJ     = char:GetAttribute("SSJ")     == true
	wasKaioken = char:GetAttribute("Kaioken") == true
	if wasSSJ then
		stopFormAura = FormAura.Start(char, root, "ssj")
		setHair(char, true, hairStore, CFG.GOLD)
	elseif wasKaioken then
		stopFormAura = FormAura.Start(char, root, "kaioken")
	end
	refresh()
end

function Aura.Init(context)
	ctx = context
	local function watch(plr)
		plr.CharacterAdded:Connect(function(char) task.spawn(setup, char) end)
		if plr.Character then task.spawn(setup, plr.Character) end
	end
	for _, plr in ipairs(Players:GetPlayers()) do watch(plr) end
	Players.PlayerAdded:Connect(watch)
end

return Aura