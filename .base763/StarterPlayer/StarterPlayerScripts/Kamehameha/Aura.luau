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
local KiAura    = require(script.Parent.KiAura) -- aura de cargar ki
local Palette   = require(script.Parent.Palette) -- color de cada forma

local CSQ, NSQ = Utils.CSQ, Utils.NSQ
local player = Players.LocalPlayer
local ctx = nil
local Aura = {}
-- escenas de OTROS jugadores que se ven a la vez en este cliente
local ajenas = 0
local function cabeEscena(root)
	return ajenas < (CFG.LOW_END and 1 or 3) and (root.Position - workspace.CurrentCamera.CFrame.Position).Magnitude < (CFG.LOW_END and 160 or 280)
end

-- sobre el agua no salen rocas ni grietas (de eso se encarga AguaKi)
local function esAgua(hit) return hit.Material == Enum.Material.Water or hit.Instance.Name == "Mar" end
-- Color del suelo (el terreno guarda un color por material)
local function groundColor(hit)
	if hit.Instance:IsA("Terrain") then return Utils.soil(hit.Instance:GetMaterialColor(hit.Material)) end
	return hit.Instance:IsA("BasePart") and hit.Instance.Color or Color3.fromRGB(110, 105, 100)
end

local function isHair(acc)
	if acc.Name == "HairPersonaje" then return true end
	if not acc:IsA("Accessory") then return false end
	local ok, t = pcall(function() return acc.AccessoryType end)
	return (ok and t == Enum.AccessoryType.Hair) or acc.Name:lower():find("hair") ~= nil
end

-- Guarda y restaura el pelo segun la forma (SSJ=dorado, Kaioken=no cambia el pelo)
local Personaje = require(game:GetService("ReplicatedStorage"):WaitForChild("Personaje"))
local function setHair(char, on, store, color, noFlash)
	color = color or Palette.Of(char).hair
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
				Personaje.tenir(h, color); h.Material = Enum.Material.SmoothPlastic
				if h:IsA("MeshPart") then h.TextureID = "" end
				local mesh = store[h].mesh
				if mesh then mesh.TextureId = ""; mesh.VertexColor = Vector3.new(color.R, color.G, color.B) end
				-- destello: el pelo parpadea blanco/dorado antes de quedarse dorado (como en el anime)
				if fresh and not noFlash then
					task.spawn(function()
						for i = 1, 8 do
							if not h.Parent then return end
							Personaje.tenir(h, (i % 2 == 1) and Color3.new(1, 1, 1) or color)
							task.wait(0.05)
						end
						if h.Parent and store[h] then Personaje.tenir(h, color) end
					end)
				end
			elseif store[h] then
				local o = store[h]; store[h] = nil
				Personaje.tenir(h, o.color)
				h.Material = o.material
				if o.tex  then h.TextureID = o.tex end
				if o.mesh then o.mesh.TextureId = o.meshTex; o.mesh.VertexColor = o.vc end
				if o.sa   then o.sa.Parent = h end
			end
		end
	end
end

-- Pelo de cada forma (Personaje.FORMAS_PELO, según la familia del peinado): sustituye al pelo del avatar mientras dura la forma.
-- El pelo original solo se oculta; al destransformarse vuelve tal cual.
local function removeSpikes(char, store)
	local old = char:FindFirstChild("SSJHairFX")
	if old then old:Destroy() end
	for h, o in pairs(store) do
		if o.hiddenFrom and h.Parent then Personaje.mostrar(h, o.hiddenFrom) end
		o.hiddenFrom = nil
	end
end
local function addSpikes(char, store, pop)
	if char:GetAttribute("RazaSinPelo") then return end
	local def = Personaje.peloForma(char, char:GetAttribute("Form") or "ssj")
	local head = char:FindFirstChild("Head")
	if not def or not head then return end -- sin pelo de forma: se queda el suyo, teñido
	removeSpikes(char, store)
	for h, o in pairs(store) do
		o.hiddenFrom = h.Transparency
		Personaje.mostrar(h, 1)
	end
	local k = head:IsA("MeshPart") and math.clamp(head.Size.Y / 1.2, 0.6, 2) or 1
	local form = Palette.Of(char)
	local hair = Personaje.pelo(head, def, form.hair)
	if not hair then return end
	hair.Name = "SSJHairFX"
	if k ~= 1 then -- cabeza R15; en R6 Personaje.pelo ya lo ajusta al tamaño del cuerpo
		hair.Size = def.tam * k
		hair:SetAttribute("Tam", hair.Size)
		hair.Fisica.C0 = CFrame.new(def.pos * k) * hair.Fisica.C0.Rotation
	end
	hair.Parent = char
	if pop then -- las puntas salen disparadas hacia arriba y rebotan (lo mueve FisicaPersonaje)
		char:SetAttribute("PeloAlza", 1.3)
		task.delay(0.22, function() if char.Parent then char:SetAttribute("PeloAlza", nil) end end)
	end
end
-- Pelo original de cada personaje transformado, para poder devolvérselo a sus copias
local stores = setmetatable({}, {__mode = "k"})

-- Prepara el `store` de una copia (`model`) de un personaje que ya está transformado:
-- así Aura.Dress sabe cómo era su pelo de verdad. Devuelve false si no se conoce.
function Aura.Adopt(model, char, store)
	local from = stores[char]
	if not from then return false end
	local function handles(m) -- las copias conservan nombre y orden
		local seen, out = {}, {}
		for _, acc in ipairs(m:GetChildren()) do
			local h = (acc:IsA("Accessory") or acc.Name == "HairPersonaje") and acc:FindFirstChild("Handle")
			if h then
				local n = (seen[acc.Name] or 0) + 1
				seen[acc.Name] = n
				out[acc.Name .. "#" .. n] = h
			end
		end
		return out
	end
	local copies = handles(model)
	for key, h in pairs(handles(char)) do
		local o, c = from[h], copies[key]
		if o and c then
			local mesh = c:FindFirstChildOfClass("SpecialMesh")
			store[c] = {color = o.color, material = o.material, tex = o.tex, mesh = mesh, meshTex = o.meshTex, vc = o.vc, sa = o.sa and o.sa:Clone(), hiddenFrom = o.hiddenFrom}
		end
	end
	return true
end

-- Viste a un muñeco (el del menú) con el pelo de una forma. id = nil lo devuelve a la normalidad.
-- `store` es una tabla propia de ese muñeco: guarda su pelo original.
function Aura.Dress(model, id, store, pop)
	removeSpikes(model, store)
	setHair(model, false, store)
	model:SetAttribute("Form", id)
	if not id then return end
	setHair(model, true, store, nil, true)
	addSpikes(model, store, pop)
	-- el escenario del menú está a contraluz: tonos más claros que en el mapa
	local c = ({ssj = Color3.fromRGB(255, 208, 62), ssj2 = Color3.fromRGB(255, 220, 90), ssj3 = Color3.fromRGB(255, 208, 62), ui = Color3.fromRGB(226, 226, 230)})[id]
	local fx = model:FindFirstChild("SSJHairFX")
	if c and fx then
		Personaje.tenir(fx, c)
		for _, d in ipairs(fx:GetChildren()) do if d:IsA("BasePart") and d.Name ~= "Frente" then d.Color = c end end
	elseif c then
		for h in pairs(store) do Personaje.tenir(h, c) end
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
	hl.Name = "KiAuraHL"; hl.FillTransparency = 0.9; hl.OutlineTransparency = 0.8
	hl.DepthMode = Enum.HighlightDepthMode.Occluded; hl.Enabled = false; hl.Parent = char

	local wasSSJ = false; local wasKaioken = false
	local hairStore = {}; local stopFormAura = nil
	-- aura de la forma. auraKind = la que toca aunque esté oculta (atributo "SinAura")
	local auraKind = nil
	local function ponerAura(kind)
		if stopFormAura then pcall(stopFormAura) stopFormAura = nil end
		auraKind = kind
		if kind and not char:GetAttribute("SinAura") then stopFormAura = FormAura.Start(char, root, kind) end
	end
	char:GetAttributeChangedSignal("SinAura"):Connect(function() ponerAura(auraKind) end)
	stores[char] = hairStore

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
		if not hit or esAgua(hit) then return end
		local ang = math.random() * math.pi * 2
		local r = 3.4 + math.random() * 3.6
		local base = Vector3.new(root.Position.X + math.cos(ang) * r, hit.Position.Y + 0.15, root.Position.Z + math.sin(ang) * r)
		local sz = 0.3 + math.random() * 0.75
		local rock = Utils.rock()
		rock.Anchored = true
		rock.CanCollide, rock.CanTouch, rock.CanQuery = false, false, false
		rock.Size = Vector3.new(sz, sz * 0.8, sz * 1.1)
		local gc = groundColor(hit)
		rock.Color = gc:Lerp(Color3.fromRGB(80, 74, 68), 0.35)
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
		if char:GetAttribute("SSJ") == true then return Palette.Of(char).main end
		if char:GetAttribute("Kaioken") == true then return CFG.CRIMSON or Color3.fromRGB(255, 35, 45) end
		return char:GetAttribute("ColorAura") or CFG.CYAN
	end
	local crackSegs = {}
	-- todas las rocas revientan del piso A LA VEZ, en dos anillos, con cristales gemelos y escombros
	local function eruptRing()
		if not spikeFolder then return end
		local params = RaycastParams.new()
		params.FilterDescendantsInstances = {char, spikeFolder}
		params.FilterType = Enum.RaycastFilterType.Exclude
		local hit = workspace:Raycast(root.Position, Vector3.new(0, -9, 0), params)
		if not hit or esAgua(hit) then return end
		local center = Vector3.new(root.Position.X, hit.Position.Y, root.Position.Z)
		local gc = groundColor(hit)
		local rockCol = gc:Lerp(Color3.fromRGB(70, 60, 54), 0.45)
		local function add(cls, size, cf, buriedCf, color, delay)
			local p = Instance.new(cls)
			p.Anchored = true
			p.CanCollide, p.CanTouch, p.CanQuery = false, false, false
			p.Size = size
			p.Material = Enum.Material.Rock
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
					(i == 1) and color or color:Lerp(Color3.fromRGB(28, 26, 25), 0.2), delay)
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
		if not hit or esAgua(hit) then return end
		local center = Vector3.new(root.Position.X, hit.Position.Y + 0.07, root.Position.Z)
		local col = chargeColor()
		crackSegs = {}
		-- una sola lámina con la textura de grietas, que se abre de golpe desde el centro
		local sheet, faces = Utils.sheet(CFG.TEX.CRACKS, center, hit.Normal, 5, col, crackF, 1.8)
		TS:Create(sheet, TweenInfo.new(0.3, Enum.EasingStyle.Exponential, Enum.EasingDirection.Out), {Size = Vector3.new(21, 0.05, 21)}):Play()
		for _, d in ipairs(faces) do table.insert(crackSegs, {p = d, ph = 0}) end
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
		local col = (char:GetAttribute("SSJ") == true) and Palette.Of(char).main or ((char:GetAttribute("Kaioken") == true) and (CFG.CRIMSON or Color3.fromRGB(255, 35, 45)) or CFG.WHITE)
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

	-- Escudo tenue mientras se cubre
	local shield
	local function setShield(on)
		if shield then
			local old = shield
			shield = nil
			Utils.TW(old, {Transparency = 1, Size = Vector3.one * 7.5}, 0.15)
			Debris:AddItem(old, 0.2)
		end
		if not on then return end
		local b = Instance.new("Part")
		b.Name, b.Shape, b.Material, b.Color = "GuardShield", Enum.PartType.Ball, Enum.Material.ForceField, Color3.fromRGB(120, 200, 255)
		b.Size, b.Transparency = Vector3.one * 3, 0.2
		b.CanCollide, b.CanQuery, b.CanTouch, b.Massless, b.CastShadow = false, false, false, true, false
		b.CFrame = root.CFrame
		local w = Instance.new("WeldConstraint")
		w.Part0, w.Part1 = root, b
		w.Parent = b
		b.Parent = workspace -- fuera del personaje: si no, saldría en el retrato y en las siluetas
		Utils.TW(b, {Size = Vector3.one * 6.6}, 0.14, Utils.ES.Back, Utils.ED.Out)
		shield = b
	end
	char:GetAttributeChangedSignal("Guarding"):Connect(function() setShield(char:GetAttribute("Guarding") == true) end)
	char.AncestryChanged:Connect(function() if not char.Parent then setShield(false) end end)

	-- Despegue: onda en el suelo y polvo
	local function takeoff()
		local f = Instance.new("Folder")
		f.Name = "TakeoffFX"
		f.Parent = workspace
		Debris:AddItem(f, 3)
		local p = root.Position - Vector3.new(0, 2.8, 0)
		VFX.spawnExpandingRing(f, p, Vector3.new(0, 1, 0), 0, 8, 0.35, CFG.WHITE)
		Extras.dustRing(f, p, 3.5)
	end

	local stopKiAura, kiAuraKey -- aura de carga en curso y con qué aspecto se creó

	-- Ki-aura: se silencia cuando hay forma activa (FormAura la gestiona por separado)
	local function refresh()
		if not char.Parent then return end
		local charging = char:GetAttribute("KiCharging") == true
		local ssj      = char:GetAttribute("SSJ")        == true
		local kaioken  = char:GetAttribute("Kaioken")    == true
		local flying   = char:GetAttribute("Flying")     == true
		setRocks(charging)
		local key = charging and ((ssj and "ssj") or (kaioken and "kaioken") or "base") or nil
		if key ~= kiAuraKey then
			kiAuraKey = key
			if stopKiAura then stopKiAura() stopKiAura = nil end
			if key then stopKiAura = KiAura.Start(char, root, chargeColor(), key == "base") end
		end
		if (ssj or kaioken) and not charging then
			flames.Rate = 0; sparks.Rate = 0; light.Enabled = false; hl.Enabled = false
			return
		end
		local color = ssj and Palette.Of(char).main or (kaioken and (CFG.CRIMSON or Color3.fromRGB(255, 35, 45)) or char:GetAttribute("ColorAura") or CFG.CYAN)
		local rate  = (flying and not charging) and 10 or 0 -- cargando, las llamas las pone KiAura
		flames.Rate  = rate * mult
		flames.Color = CSQ(0, CFG.WHITE, 0.35, color, 1, color)
		sparks.Rate  = 0
		sparks.Color = CSQ(0, CFG.WHITE, 1, color)
		light.Enabled = flying and not charging; light.Color = color; light.Range = 10; light.Brightness = 0.8
		hl.Enabled = charging; hl.FillColor = color; hl.OutlineColor = color
	end

	local formActive = nil
	local transformLock = false -- true solo mientras ESTA secuencia tiene el estado ocupado (no pisa una habilidad en uso)

	-- Como la primera vez en el anime: el pelo titila entre su color y el de la forma.
	-- Solo cambia el COLOR del peinado propio: el peinado de la forma sale una única vez, en el estallido
	-- (alternar los dos peinados parecía que se quitaba y se ponía el pelo; el usuario no lo quiere).
	-- Los destellos dorados empiezan sueltos y breves y acaban casi seguidos. `suave` = versión corta (ya dominada).
	local hairFlickId = 0
	local destello = Instance.new("PointLight")
	destello.Name, destello.Range, destello.Brightness, destello.Enabled = "DestelloPelo", 14, 0, false
	destello.Parent = char:FindFirstChild("Head") or root
	local function hairFlicker(my, dur, kind, suave)
		local form = Palette.Of(char)
		local function sigue() return hairFlickId == my and formActive == kind and char.Parent end
		local function poner(dorado, p)
			if dorado then
				setHair(char, true, hairStore, form.hair, true)
				destello.Color, destello.Enabled, destello.Brightness = form.main, true, 0.7 + 0.9 * p
				Utils.TW(destello, {Brightness = 0}, 0.22, Utils.ES.Quad, Utils.ED.Out)
				flames.Color = CSQ(0, CFG.WHITE, 0.35, form.main, 1, form.main)
				flames:Emit(math.ceil((3 + 7 * p) * mult))
				sparks.Color = CSQ(0, CFG.WHITE, 1, form.main)
				sparks:Emit(math.ceil((4 + 8 * p) * mult))
			else
				setHair(char, false, hairStore)
			end
			-- cada destello tira del pelo hacia arriba; al apagarse cae, pero cada vez menos
			char:SetAttribute("PeloAlza", dorado and 0.6 + 0.6 * p or 0.7 * p * p)
		end
		local t0 = tick()
		while sigue() and tick() - t0 < dur do
			local p = math.clamp((tick() - t0) / dur, 0, 1)
			char:SetAttribute("PeloViento", 0.25 + 1.15 * p)
			local q = suave and 0.75 + 0.25 * p or p
			task.wait((0.95 * (1 - q) ^ 1.5 + 0.05) * (0.7 + math.random() * 0.6))
			if not sigue() then break end
			-- a veces titila dos o tres veces seguidas, como una bombilla que no acaba de encender
			for _ = 1, suave and 1 or math.random(1, p > 0.35 and 3 or 2) do
				poner(true, p)
				task.wait(0.05 + 0.16 * p * math.random())
				if not sigue() then break end
				poner(false, p)
				task.wait(0.045)
				if not sigue() then break end
			end
		end
		if hairFlickId == my then
			char:SetAttribute("PeloViento", nil)
			destello.Enabled = false
			if sigue() then poner(true, 1) end
		end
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

		-- FormIntro (lo pone el servidor): se mantuvo la tecla, escena completa. La ven todos los que estén cerca;
		-- la cámara, los destellos de pantalla y el bloqueo son solo de quien se transforma.
		local escena = char:GetAttribute("FormIntro") == true
		if escena and (isLocal or cabeEscena(root)) then
			if not isLocal then
				ajenas += 1
				task.delay(gatherT + holdT, function() ajenas -= 1 end)
			end
			-- Bloquear movimiento durante el gathering
			if not isLocal then -- de su cuerpo se encarga su propio cliente
			elseif ctx and ctx.lock then
				ctx.lock(char)
			elseif hum then
				hum.WalkSpeed = 0
			end
			if isLocal and ctx and ctx.setBusy and not (ctx.busy and ctx.busy()) then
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

			Transform.Play(char, root, kind, function()
				-- onFlash: en el instante del destello se cambia el pelo (solo SSJ) y se desbloquea el movimiento
				if formActive == kind and char:GetAttribute(attrName) == true then
					if not isKaioken then
						hairFlickId += 1
						setHair(char, true, hairStore, nil, true)
						addSpikes(char, hairStore, true)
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
						if isLocal and hum and hum.Health > 0 and not (ctx and ctx.busy and ctx.busy()) then
							local mult = isKaioken and (CFG.KAIOKEN_SPEED_MULT or 1.45) or (CFG.SSJ_SPEED_MULT or 1.6)
							hum.WalkSpeed = CFG.WALK_SPEED * mult
						end
					end)
				end
			end)
			task.delay(fxDelay, function()
				if not char.Parent then return end
				if char:GetAttribute(attrName) ~= true then return end
				ponerAura(kind)
			end)
		elseif not escena then
			-- Un toque: transformación al instante, sin escena. Solo el sonido, una onda en el suelo y el aura
			if not isKaioken then
				hairFlickId += 1
				setHair(char, true, hairStore, nil, true)
				addSpikes(char, hairStore, true)
			end
			local snd = Instance.new("Sound")
			snd.SoundId, snd.Volume, snd.RollOffMaxDistance = "rbxassetid://9126102564", 0.7, 200
			snd.PlaybackSpeed = isKaioken and 1.2 or 1
			snd.Parent = root
			snd:Play()
			Debris:AddItem(snd, 3.5)
			local folder = Instance.new("Folder")
			folder.Name, folder.Parent = "BurstFX", workspace
			Debris:AddItem(folder, 2)
			VFX.spawnExpandingRing(folder, root.Position - Vector3.new(0, 2.6, 0), Vector3.new(0, 1, 0), 0, 14, 0.4, Palette.Of(char).main)
			ponerAura(kind)
		else
			-- Escena de otro jugador que está lejos (o ya hay varias a la vez): titila y estalla, sin todo lo demás
			if not isKaioken then
				hairFlickId += 1
				local my = hairFlickId
				hairFlicker(my, gatherT - 0.3, kind, false)
				if hairFlickId ~= my or formActive ~= kind or char:GetAttribute(attrName) ~= true then return end
			end
			local snd = Instance.new("Sound")
			snd.SoundId, snd.Volume, snd.RollOffMaxDistance = "rbxassetid://9126102564", 0.9, 200
			snd.PlaybackSpeed = isKaioken and 1.2 or 1
			snd.Parent = root
			snd:Play()
			Debris:AddItem(snd, 3.5)
			local folder = Instance.new("Folder")
			folder.Name = "BurstFX"; folder.Parent = workspace
			Debris:AddItem(folder, 2)
			local color = isKaioken and (CFG.CRIMSON or Color3.fromRGB(255,35,45)) or Palette.Of(char).main
			local pos   = root.Position
			local ball  = Utils.newBall(1.5, color, 0, pos, folder)
			ball.Material = Enum.Material.ForceField
			Utils.addLight(ball, 4, 40, color)
			Utils.TW(ball, {Size = Vector3.one*22}, 0.5, Utils.ES.Quart, Utils.ED.Out)
			Utils.TW(ball, {Transparency = 1}, 0.5, Utils.ES.Quad, Utils.ED.In)
			for i = 1, 3 do
				local col = (i == 2) and CFG.WHITE or color
				VFX.spawnExpandingRing(folder, pos - Vector3.new(0,2.6,0), Vector3.new(0,1,0), (i-1)*0.1, 10+i*6, 0.5, col)
			end
			Extras.lightningBolts(folder, pos, 4, 11, color, CFG.WHITE)
			ponerAura(kind)
			if not isKaioken then
				setHair(char, true, hairStore, nil, true)
				addSpikes(char, hairStore, true)
			end
		end
	end

	local function deactivateForm()
		formActive = nil
		hairFlickId += 1
		char:SetAttribute("PeloViento", nil)
		char:SetAttribute("PeloAlza", nil)
		destello.Enabled = false
		Transform.Stop(char)
		ponerAura(nil)
		removeSpikes(char, hairStore)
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
			setShield(false)
		end)
	end

	char:GetAttributeChangedSignal("SSJ"):Connect(function()
		if not char.Parent then return end
		local val = char:GetAttribute("SSJ") == true
		if val and not wasSSJ then wasSSJ = true; task.spawn(activateForm, "ssj")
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
	char:GetAttributeChangedSignal("Flying"):Connect(function()
		if char:GetAttribute("Flying") == true then takeoff() end
		refresh()
	end)

	-- Estado inicial (si spawnea ya transformado)
	wasSSJ     = char:GetAttribute("SSJ")     == true
	wasKaioken = char:GetAttribute("Kaioken") == true
	if wasSSJ then
		ponerAura("ssj")
		setHair(char, true, hairStore)
		addSpikes(char, hairStore, false)
	elseif wasKaioken then
		ponerAura("kaioken")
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