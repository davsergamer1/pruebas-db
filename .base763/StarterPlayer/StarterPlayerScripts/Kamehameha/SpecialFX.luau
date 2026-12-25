--[[
Kamehameha / SpecialFX.lua  (ModuleScript)
Efectos grandes de técnicas concretas (solo presenta):

  SpecialFX.dragon(a, b, color)          dragón del Puño del Dragón
  SpecialFX.heal(char, color, dur)       Regeneración
  SpecialFX.comet(core, color, a, b)     envoltura de una bola de ki en vuelo
  SpecialFX.orbSkin(core, color, edge) -> update(radio)   energía que gira alrededor de una esfera que crece
  SpecialFX.burst(folder, pos, r, color) restos de una explosión: rocas, humo, chispas y rayos
  SpecialFX.pillarRings(folder, pos, r, color)  aros que suben por un pilar de luz
  SpecialFX.barrier(folder, ball, root, color, dur)   ondas y rayos de la Barrera
  SpecialFX.stance(char, color, dur)     escudo giratorio de la postura de Contraataque
  SpecialFX.float(char, color, dur)      aire que sostiene al personaje en la Caída controlada
]]
local RunService = game:GetService("RunService")
local Debris     = game:GetService("Debris")
local CFG    = require(script.Parent.Config)
local Utils  = require(script.Parent.Utils)
local VFX    = require(script.Parent.VFX)
local Extras = require(script.Parent.Extras)
local Sounds = require(script.Parent.Sounds)
local NSQ, CSQ, TW, ES, ED = Utils.NSQ, Utils.CSQ, Utils.TW, Utils.ES, Utils.ED
local addParticles, addLight, newPart = Utils.addParticles, Utils.addLight, Utils.newPart
local mult = CFG.MULT -- sigue al modo de gráficos

local FX = {}

local function fxFolder(name, life)
	local f = Instance.new("Folder")
	f.Name = name
	f.Parent = workspace
	Debris:AddItem(f, life)
	return f
end

-- Dragón de energía: sale del puño, atraviesa al rival y sube en espiral
function FX.dragon(a, b, color)
	local folder = fxFolder("DragonFx", 3.2)
	local template = game:GetService("ReplicatedStorage"):FindFirstChild("DragonFX")
	local dir = (b - a).Magnitude > 0.1 and (b - a).Unit or Vector3.new(0, 0, -1)
	local side = dir:Cross(Vector3.yAxis)
	side = side.Magnitude > 0.05 and side.Unit or Vector3.xAxis
	local up = side:Cross(dir)
	local head = template and template:Clone() or newPart(Vector3.new(3, 3, 5), color, 0, a, folder)
	local fullSize = head.Size * 2
	head.CFrame = CFrame.lookAt(a, a + dir)
	head.Parent = folder
	addLight(head, 4, 26, color)
	local hl = Instance.new("Highlight")
	hl.FillColor, hl.OutlineColor = color, Color3.fromRGB(255, 250, 210)
	hl.FillTransparency, hl.OutlineTransparency = 0.6, 0.6
	hl.DepthMode = Enum.HighlightDepthMode.Occluded
	hl.Parent = head
	-- cuerpo: tramos con cresta que siguen el camino de la cabeza
	local segs = {}
	local tramo = game:GetService("ReplicatedStorage"):FindFirstChild("DragonDeseos")
	tramo = tramo and tramo:FindFirstChild("Tramo")
	local body = Instance.new("Model")
	body.Parent = folder
	local COUNT, STEP = 20, 2.1
	if tramo then
		for i = 1, COUNT do
			local w = 4.6 * (i < 4 and 0.8 + i * 0.05 or 1 - (i - 4) / COUNT * 0.95)
			local p = tramo:Clone()
			for _, d in ipairs(p:GetChildren()) do if d:IsA("SurfaceAppearance") then d:Destroy() end end
			p.TextureID, p.Material = "", Enum.Material.SmoothPlastic
			p.Color = i % 2 == 0 and Color3.fromRGB(255, 176, 38) or Color3.fromRGB(255, 206, 84)
			p.Size, p.CFrame, p.Anchored, p.CastShadow = Vector3.new(w, w * 1.21, STEP * 1.6), CFrame.new(0, -400, 0), true, false
			p.Parent = body
			segs[i] = p
		end
		local glow = hl:Clone()
		glow.FillTransparency = 0.72
		glow.Parent = body
	end
	addParticles(head, {
		Texture = CFG.PARTICLE_SPARK_TEXTURE or "", Color = CSQ(0, CFG.WHITE, 1, color), Size = NSQ(0, 0.8, 1, 0), Transparency = NSQ(0, 0, 1, 1),
		Lifetime = NumberRange.new(0.4, 0.8), Speed = NumberRange.new(3, 9), SpreadAngle = Vector2.new(180, 180), Rate = 70 * mult,
	})
	local HIT, TOTAL = 0.28, 1.75
	local function at(t)
		if t < HIT then
			local u = t / HIT
			local ang = u * math.pi * 2.5
			return a:Lerp(b, u) + (side * math.cos(ang) + up * math.sin(ang)) * 1.6 * math.sin(u * math.pi)
		end
		local u = (t - HIT) / (TOTAL - HIT)
		local ang = u * math.pi * 3.2
		local r = 9 * math.sin(math.min(u * 2, 1) * math.pi / 2)
		return b + dir * (r * math.sin(ang)) + side * (r * (1 - math.cos(ang)) * 0.8) + Vector3.new(0, 26 * u ^ 1.25, 0)
	end
	-- camino medido, para que los tramos vayan siempre a la misma distancia
	local path, far, N = {a}, {0}, 180
	for i = 1, N do
		path[i + 1] = at(i / N * TOTAL)
		far[i + 1] = far[i] + (path[i + 1] - path[i]).Magnitude
	end
	local function along(d, from) -- punto a distancia d; busca hacia atrás desde el índice `from`
		local i = from
		while i > 1 and far[i] > d do i -= 1 end
		local gap = far[i + 1] and far[i + 1] - far[i] or 0
		return gap > 0 and path[i]:Lerp(path[i + 1], math.clamp((d - far[i]) / gap, 0, 1)) or path[i], i
	end
	local fading = false
	local frames = table.create(#segs, CFrame.new(0, -400, 0))
	local t0, hitDone, conn = os.clock(), false, nil
	conn = RunService.Heartbeat:Connect(function()
		local t = os.clock() - t0
		if not head.Parent or t > TOTAL then
			conn:Disconnect()
			if head.Parent then
				head.Transparency = 1
				hl:Destroy()
				body:Destroy()
				for _, d in ipairs(head:GetChildren()) do
					if d:IsA("ParticleEmitter") or d:IsA("PointLight") then d.Enabled = false end
				end
				Extras.hitStar(folder, head.Position, 14, color, 0.28)
			end
			return
		end
		local p, q = at(t), at(t + 0.03)
		head.Size = fullSize * math.clamp(0.35 + t / 0.2, 0.35, 1)
		if (q - p).Magnitude > 0.01 then head.CFrame = CFrame.lookAt(p, q) end
		if #segs > 0 then
			local idx = math.clamp(math.floor(t / TOTAL * N) + 1, 1, N)
			local s = far[idx] + (far[idx + 1] - far[idx]) * (t / TOTAL * N + 1 - idx)
			local last = head.Position
			for i in ipairs(segs) do
				local d = s - 1.2 - i * STEP
				if d > 0 then
					local pos
					pos, idx = along(d, idx)
					local look = last - pos
					local n = dir * 0.2 + Vector3.new(0, 1, 0)
					if look.Magnitude > 0.01 then
						if math.abs(look.Unit.Y) > 0.95 then n = -dir end
						frames[i] = CFrame.lookAt(pos, last, n)
					end
					last = pos
				else
					frames[i] = CFrame.new(0, -400, 0)
				end
			end
			workspace:BulkMoveTo(segs, frames, Enum.BulkMoveMode.FireCFrameChanged)
			if t > TOTAL - 0.45 and not fading then -- se deshace en luz desde la cola
				fading = true
				for i, p in ipairs(segs) do
					p.Material = Enum.Material.Neon
					task.delay((#segs - i) * 0.012, TW, p, {Transparency = 1}, 0.2)
				end
			end
		end
		if t >= HIT and not hitDone then
			hitDone = true
			Sounds.playAt(b, 9113980644, 0.7, 1.5)
			Extras.hitStar(folder, b, 18, color, 0.3)
			VFX.spawnExpandingRing(folder, b, dir, 0, 13, 0.45, color)
			Extras.groundCracks(folder, b, 10, 0, color)
			Extras.dustRing(folder, b - Vector3.new(0, 2.6, 0), 10)
		end
	end)
end

-- Curación: llamas suaves, aros que suben por el cuerpo y destellos
function FX.heal(char, color, duration)
	local root = char:FindFirstChild("HumanoidRootPart")
	if not root then return end
	duration = tonumber(duration) or 5
	local folder = fxFolder("HealFx", duration + 1.5)
	local box = newPart(Vector3.new(3.4, 3, 2.4), color, 1, root.Position, folder)
	box.Anchored, box.Massless, box.CanQuery, box.CanTouch = false, true, false, false
	box.CFrame = root.CFrame * CFrame.new(0, -1, 0.2)
	local w = Instance.new("WeldConstraint")
	w.Part0, w.Part1 = root, box
	w.Parent = box
	addLight(box, 2.2, 16, color)
	local h, sat = color:ToHSV()
	local deep = Color3.fromHSV(h, math.max(sat, 0.8), 1)
	local ems = {
		addParticles(box, {
			Texture = "rbxassetid://100742153418449", FlipbookLayout = Enum.ParticleFlipbookLayout.Grid2x2, FlipbookMode = Enum.ParticleFlipbookMode.Random,
			Rotation = NumberRange.new(-90), Orientation = Enum.ParticleOrientation.VelocityParallel, ZOffset = -2, LockedToPart = true,
			Color = CSQ(0, deep, 1, color:Lerp(CFG.WHITE, 0.4)), Size = NSQ(0, 2.4, 0.4, 4.4, 1, 0.8), Transparency = NSQ(0, 1, 0.2, 0.2, 0.6, 0.4, 1, 1),
			Lifetime = NumberRange.new(0.6, 1), Speed = NumberRange.new(4, 7), EmissionDirection = Enum.NormalId.Top, SpreadAngle = Vector2.new(6, 6),
			Shape = Enum.ParticleEmitterShape.Box, ShapeStyle = Enum.ParticleEmitterShapeStyle.Volume, LightEmission = 0.3, Rate = 16 * mult,
		}),
		addParticles(box, {
			Texture = "rbxasset://textures/particles/sparkles_main.dds", Color = CSQ(0, CFG.WHITE, 1, color), Size = NSQ(0, 0, 0.2, 0.7, 1, 0),
			Transparency = NSQ(0, 0, 1, 0.3), Lifetime = NumberRange.new(0.8, 1.4), Speed = NumberRange.new(2, 5), Acceleration = Vector3.new(0, 5, 0),
			SpreadAngle = Vector2.new(180, 180), ZOffset = 1, LightEmission = 1, Rate = 26 * mult,
		}),
	}
	task.spawn(function()
		local t0 = os.clock()
		while os.clock() - t0 < duration and root.Parent and folder.Parent do
			local ring, faces = Utils.sheet(CFG.TEX.RING, root.Position - Vector3.new(0, 2.7, 0), Vector3.yAxis, 6.5, color, folder, 1.6)
			TW(ring, {CFrame = ring.CFrame + Vector3.new(0, 5.6, 0), Size = Vector3.new(3.4, 0.05, 3.4)}, 0.95, ES.Sine, ED.InOut)
			for _, d in ipairs(faces) do TW(d, {Transparency = 1}, 0.95, ES.Quad, ED.In) end
			Debris:AddItem(ring, 1)
			task.wait(0.55)
		end
		for _, em in ipairs(ems) do em.Enabled = false end
	end)
end

-- Bola de ki en vuelo: jirones de energía que se quedan atrás, rayos y destello al soltarla
function FX.comet(core, color, a, b)
	local h, s = color:ToHSV() -- mismo tono, más intenso: los colores pálidos se queman a blanco
	local deep = Color3.fromHSV((h > 0.4 and h < 0.6) and h + 0.05 or h, math.max(s, 0.85), 1)
	local dir = (b - a).Magnitude > 0.1 and (b - a).Unit or Vector3.new(0, 0, -1)
	core.CFrame = CFrame.lookAt(core.Position, core.Position + dir) -- "Back" = lo que deja detrás
	for i, q in ipairs({{deep, 5.2, 34, 0.25, 0.42}, {deep:Lerp(CFG.WHITE, 0.55), 3.2, 30, 0.1, 0.3}}) do -- llama de ki: color por fuera, clara por dentro
		addParticles(core, {
			Texture = "rbxassetid://100742153418449", FlipbookLayout = Enum.ParticleFlipbookLayout.Grid2x2, FlipbookMode = Enum.ParticleFlipbookMode.Random,
			Rotation = NumberRange.new(-90), Orientation = Enum.ParticleOrientation.VelocityParallel, EmissionDirection = Enum.NormalId.Back, SpreadAngle = Vector2.new(9, 9),
			Color = ColorSequence.new(q[1]), Size = NSQ(0, q[2], 0.4, q[2] * 1.15, 1, q[2] * 0.3), Transparency = NSQ(0, q[4], 0.6, 0.45, 1, 1),
			Lifetime = NumberRange.new(q[5] * 0.6, q[5]), Speed = NumberRange.new(10, 22), LightEmission = 0.45, ZOffset = i - 3, Rate = q[3] * mult,
		})
	end
	addParticles(core, {
		Texture = CFG.PARTICLE_SPARK_TEXTURE or "", Color = CSQ(0, CFG.WHITE, 0.3, deep, 1, deep), Size = NSQ(0, 0.9, 1, 0), Transparency = NSQ(0, 0, 1, 0.4),
		Lifetime = NumberRange.new(0.3, 0.6), Speed = NumberRange.new(4, 12), SpreadAngle = Vector2.new(180, 180), LightEmission = 1, Rate = 70 * mult,
	})
	if CFG.BOLT_TEXTURE and CFG.BOLT_TEXTURE ~= "" then
		addParticles(core, {
			Texture = CFG.BOLT_TEXTURE, Color = ColorSequence.new(color:Lerp(CFG.WHITE, 0.7)), Size = NSQ(0, 3, 1, 5), Transparency = NSQ(0, 0, 1, 1), ZOffset = 1,
			Lifetime = NumberRange.new(0.08, 0.16), Speed = NumberRange.new(0), Rotation = NumberRange.new(0, 360), LockedToPart = true, Rate = 22 * mult,
		})
	end
	local folder = core.Parent
	Extras.hitStar(folder, a + dir * 1.5, 8, color, 0.22)
	VFX.spawnExpandingRing(folder, a + dir * 2, dir, 0, 7, 0.35, deep)
	return deep
end

-- Energía que hierve alrededor de una esfera de carga (los dibujos crecen con ella)
function FX.orbSkin(core, color, edge)
	-- chispazos eléctricos pegados a la esfera (los rayos de luz ya van en Utils.energyOrb)
	local arcos = addParticles(core, {
		Texture = CFG.BOLT_TEXTURE or CFG.PARTICLE_SPARK_TEXTURE or "", Color = ColorSequence.new(color:Lerp(CFG.WHITE, 0.6), edge), Size = NumberSequence.new(1), Transparency = NSQ(0, 0, 0.6, 0.15, 1, 1),
		Rotation = NumberRange.new(0, 360), Lifetime = NumberRange.new(0.06, 0.13), Speed = NumberRange.new(0), LockedToPart = true, LightEmission = 0.9, ZOffset = 0.8, Rate = 13 * mult,
	})
	local rayos = addParticles(core, { -- rayos de luz que escapan de la esfera y crecen con ella
		Texture = CFG.TEX.RAYOS, FlipbookLayout = Enum.ParticleFlipbookLayout.Grid2x2, FlipbookMode = Enum.ParticleFlipbookMode.Random, Color = ColorSequence.new(color:Lerp(CFG.WHITE, 0.4)), Size = NumberSequence.new(1),
		Transparency = NSQ(0, 1, 0.3, 0.35, 1, 1), Rotation = NumberRange.new(0, 360), Lifetime = NumberRange.new(0.12, 0.22), Speed = NumberRange.new(0), LockedToPart = true, LightEmission = 1, ZOffset = 0.5, Rate = 12 * mult,
	})
	local last = 0
	return function(r)
		if math.abs(r - last) < 0.08 then return end
		last = r
		arcos.Size = NSQ(0, r * 1.5, 1, r * 2.1)
		rayos.Size = NSQ(0, r * 4, 1, r * 7)
	end
end

-- Restos de una explosión
function FX.burst(folder, pos, r, color)
	Extras.debris(folder, pos, math.clamp(r * 0.45, 6, 18), 26 + r, color)
	Extras.smokeCloud(folder, pos, r * 0.2, color)
	Extras.lightningBolts(folder, pos, 7, r * 0.9, color, CFG.WHITE, 0.14)
	local p = newPart(Vector3.new(0.2, 0.2, 0.2), color, 1, pos, folder)
	p.CanQuery, p.CanTouch = false, false
	addParticles(p, {
		Texture = CFG.PARTICLE_SPARK_TEXTURE or "", Color = CSQ(0, CFG.WHITE, 0.3, color, 1, color), Size = NSQ(0, 1.6, 1, 0), Transparency = NSQ(0, 0, 0.7, 0.2, 1, 1),
		Lifetime = NumberRange.new(0.7, 1.5), Speed = NumberRange.new(r * 0.9, r * 2.4), Drag = 2, Acceleration = Vector3.new(0, -18, 0),
		SpreadAngle = Vector2.new(180, 180), LightEmission = 1, Rate = 0,
	}):Emit(math.floor(math.clamp(r * 2, 30, 80) * mult))
end

function FX.pillarRings(folder, pos, r, color)
	for i = 0, 4 do
		task.delay(i * 0.13, function()
			if not folder.Parent then return end
			local ring, faces = Utils.sheet(CFG.TEX.RING, pos, Vector3.yAxis, r * 0.75, i % 2 == 0 and color or CFG.WHITE, folder, 1.8)
			TW(ring, {CFrame = ring.CFrame + Vector3.new(0, r * 1.5, 0), Size = Vector3.new(r * 0.35, 0.05, r * 0.35)}, 0.9, ES.Quad, ED.Out)
			for _, d in ipairs(faces) do TW(d, {Transparency = 1}, 0.9, ES.Quad, ED.In) end
			Debris:AddItem(ring, 1)
		end)
	end
end

-- Barrera: ondas que recorren la burbuja de abajo arriba y rayos por la superficie
-- 42 direcciones repartidas por la esfera: las esquinas de un icosaedro y el centro de sus aristas
local HEX_DIRS = {}
do
	local g = (1 + math.sqrt(5)) / 2
	local corners = {}
	for _, i in ipairs({-1, 1}) do
		for _, j in ipairs({-g, g}) do
			table.insert(corners, Vector3.new(0, i, j).Unit)
			table.insert(corners, Vector3.new(i, j, 0).Unit)
			table.insert(corners, Vector3.new(j, 0, i).Unit)
		end
	end
	for i, a in ipairs(corners) do
		table.insert(HEX_DIRS, a)
		for j = i + 1, #corners do
			if (corners[j] - a).Magnitude < 1.1 then table.insert(HEX_DIRS, (a + corners[j]).Unit) end
		end
	end
end
local function hexShield(folder, root, color, duration, radius)
	local plates, frames, rest = {}, {}, {}
	for i, n in ipairs(HEX_DIRS) do
		local near, best = nil, 9
		for _, o in ipairs(HEX_DIRS) do
			local d = (o - n).Magnitude
			if d > 0.01 and d < best then near, best = o, d end
		end
		local p = newPart(Vector3.new(radius * 0.69, radius * 0.69, 0.05), color, 1, root.Position, folder)
		p.CanQuery, p.CanTouch, p.CastShadow = false, false, false
		rest[i] = CFrame.lookAt(n * radius, n * radius * 2, near - n)
		plates[i] = p
		for _, face in ipairs({Enum.NormalId.Front, Enum.NormalId.Back}) do
			local d = Instance.new("Decal")
			d.Texture, d.Face, d.Color3, d.Transparency = CFG.TEX.HEX, face, color:Lerp(CFG.WHITE, 0.35), 1
			d.Parent = p
			local idle = face == Enum.NormalId.Back and 0.7 or 0.2
			task.spawn(function() -- se encienden de abajo arriba y luego pasan ondas de luz
				task.wait((n.Y + 1) * 0.09)
				d.Transparency = 0
				TW(d, {Transparency = idle}, 0.35, ES.Quad, ED.Out)
				local t0 = os.clock()
				while os.clock() - t0 < duration - 0.75 and d.Parent do
					task.wait(0.55 + (i % 5) * 0.02)
					if os.clock() - t0 > duration - 0.75 then break end
					d.Transparency = math.max(0, idle - 0.35)
					TW(d, {Transparency = idle}, 0.4, ES.Quad, ED.Out)
				end
			end)
		end
	end
	local t0, conn = os.clock(), nil
	conn = RunService.PreRender:Connect(function()
		local t = os.clock() - t0
		if t > duration or not root.Parent or not folder.Parent then
			conn:Disconnect()
			for _, p in ipairs(plates) do p:Destroy() end
			return
		end
		local out = math.max(0, t - (duration - 0.3)) / 0.3 -- al acabar, las placas salen despedidas
		local k = math.min(1, t / 0.2) + out * 0.5
		local base = CFrame.new(root.Position) * CFrame.Angles(0, t * 0.5, 0)
		for i, r in ipairs(rest) do frames[i] = base * (r.Rotation + r.Position * k) end
		workspace:BulkMoveTo(plates, frames, Enum.BulkMoveMode.FireCFrameChanged)
		if out > 0 then
			for _, p in ipairs(plates) do
				for _, d in ipairs(p:GetChildren()) do d.Transparency = math.max(d.Transparency, 0.4 + out * 0.6) end
			end
		end
	end)
end

function FX.barrier(folder, ball, root, color, duration)
	addLight(ball, 2.4, 20, color)
	hexShield(folder, root, color, duration, 5.1)
	-- cristal de energía: una capa que tiñe el aire y otra de borde vivo, para que la burbuja se lea sobre cualquier fondo
	local h, sat = color:ToHSV()
	local deep = Color3.fromHSV(h, math.max(sat, 0.75), 1)
	for _, layer in ipairs({{Enum.Material.Neon, 0.93, 0.985}, {Enum.Material.ForceField, 0, 0.96}}) do
		local shell = newPart(Vector3.one * 2, deep, 1, root.Position, folder)
		shell.Shape, shell.Material, shell.Transparency = Enum.PartType.Ball, layer[1], layer[2]
		shell.Anchored, shell.Massless, shell.CanQuery, shell.CanTouch, shell.CastShadow = false, true, false, false, false
		local w = Instance.new("WeldConstraint")
		w.Part0, w.Part1 = root, shell
		w.Parent = shell
		TW(shell, {Size = Vector3.one * 10 * layer[3]}, 0.2, ES.Back, ED.Out)
		task.delay(duration - 0.3, function()
			if shell.Parent then TW(shell, {Transparency = 1, Size = Vector3.one * 11.5}, 0.3) end
		end)
	end
	Extras.hitStar(folder, root.Position, 12, color, 0.24)
	VFX.spawnExpandingRing(folder, root.Position - Vector3.new(0, 2.6, 0), Vector3.yAxis, 0, 10, 0.4, color)
	task.spawn(function()
		local t0 = os.clock()
		while os.clock() - t0 < duration - 0.6 and root.Parent and ball.Parent do
			local ring, faces = Utils.sheet(CFG.TEX.RING, root.Position - Vector3.new(0, 2.7, 0), Vector3.yAxis, 8.4, color, folder, 1.8)
			TW(ring, {CFrame = ring.CFrame + Vector3.new(0, 2.7, 0), Size = Vector3.new(10.4, 0.05, 10.4)}, 0.3, ES.Sine, ED.Out)
			task.delay(0.3, function()
				if ring.Parent then TW(ring, {CFrame = ring.CFrame + Vector3.new(0, 4.4, 0), Size = Vector3.new(4.5, 0.05, 4.5)}, 0.35, ES.Sine, ED.In) end
			end)
			for _, d in ipairs(faces) do TW(d, {Transparency = 1}, 0.65, ES.Quad, ED.In) end
			Debris:AddItem(ring, 0.7)
			task.wait(0.5)
		end
	end)
	if CFG.BOLT_TEXTURE and CFG.BOLT_TEXTURE ~= "" then
		local arcs = addParticles(ball, {
			Texture = CFG.BOLT_TEXTURE, Color = ColorSequence.new(color:Lerp(CFG.WHITE, 0.6)), Size = NSQ(0, 1.8, 1, 3), Transparency = NSQ(0, 0.1, 1, 1),
			Lifetime = NumberRange.new(0.1, 0.22), Speed = NumberRange.new(0), Rotation = NumberRange.new(0, 360), LockedToPart = true,
			Shape = Enum.ParticleEmitterShape.Sphere, ShapeStyle = Enum.ParticleEmitterShapeStyle.Surface, Rate = 12 * mult,
		})
		task.delay(duration - 0.4, function() if arcs.Parent then arcs.Enabled = false end end)
	end
end

-- Contraataque: dos aros de energía que giran delante del cuerpo mientras dura la postura, y un destello de aviso
function FX.stance(char, color, duration)
	local root = char:FindFirstChild("HumanoidRootPart")
	if not root then return end
	duration = tonumber(duration) or 0.6
	local folder = fxFolder("StanceFx", duration + 0.6)
	local deep = color:Lerp(Color3.fromRGB(255, 200, 70), 0.6)
	local big, f1 = Utils.sheet(CFG.TEX.RING, root.Position, root.CFrame.LookVector, 0.5, deep, folder, 2)
	local small, f2 = Utils.sheet(CFG.TEX.RING, root.Position, root.CFrame.LookVector, 0.5, CFG.WHITE, folder, 1.6)
	TW(big, {Size = Vector3.new(8.5, 0.05, 8.5)}, 0.16, ES.Back, ED.Out)
	TW(small, {Size = Vector3.new(5, 0.05, 5)}, 0.2, ES.Back, ED.Out)
	Extras.hitStar(folder, root.Position + root.CFrame.LookVector * 1.6 + Vector3.new(0, 1.4, 0), 6, deep, 0.24)
	VFX.spawnExpandingRing(folder, root.Position - Vector3.new(0, 2.6, 0), Vector3.yAxis, 0, 10, 0.35, deep)
	local t0, fading = os.clock(), false
	local conn
	conn = RunService.Heartbeat:Connect(function()
		local t = os.clock() - t0
		if not (root.Parent and folder.Parent) or t > duration + 0.25 then conn:Disconnect() return end
		-- la lámina mira hacia arriba: se tumba para que quede de frente, y se inclina un poco al girar
		local front = CFrame.lookAt(root.Position, root.Position + root.CFrame.LookVector) * CFrame.new(0, 0.3, -2.4) * CFrame.Angles(math.rad(-90), 0, 0)
		big.CFrame = front * CFrame.Angles(math.rad(10) * math.sin(t * 9), t * 7, 0)
		small.CFrame = front * CFrame.new(0, 0.4, 0) * CFrame.Angles(0, -t * 10, math.rad(10) * math.sin(t * 11))
		if t > duration and not fading then
			fading = true
			for _, list in ipairs({f1, f2}) do
				for _, d in ipairs(list) do TW(d, {Transparency = 1}, 0.22, ES.Quad, ED.In) end
			end
		end
	end)
end

-- Caída controlada: aros de aire bajo los pies y ráfagas que suben mientras se cae despacio
function FX.float(char, color, duration)
	local root = char:FindFirstChild("HumanoidRootPart")
	if not root then return end
	duration = tonumber(duration) or 3
	local folder = fxFolder("FloatFx", duration + 1.5)
	local box = newPart(Vector3.new(4, 0.4, 4), color, 1, root.Position, folder)
	box.Anchored, box.Massless, box.CanQuery, box.CanTouch = false, true, false, false
	box.CFrame = CFrame.new(root.Position - Vector3.new(0, 3.4, 0))
	local w = Instance.new("WeldConstraint")
	w.Part0, w.Part1 = root, box
	w.Parent = box
	local wind = addParticles(box, {
		Texture = CFG.PARTICLE_SPARK_TEXTURE or "", Color = CSQ(0, CFG.WHITE, 1, color), Size = NSQ(0, 0.2, 0.3, 0.5, 1, 0), Transparency = NSQ(0, 0.6, 0.3, 0.15, 1, 1),
		Lifetime = NumberRange.new(0.5, 0.9), Speed = NumberRange.new(10, 18), EmissionDirection = Enum.NormalId.Top, SpreadAngle = Vector2.new(6, 6),
		Shape = Enum.ParticleEmitterShape.Box, ShapeStyle = Enum.ParticleEmitterShapeStyle.Volume, Orientation = Enum.ParticleOrientation.VelocityParallel,
		Squash = NSQ(0, -2.4, 1, -2.4), LightEmission = 0.7, Rate = 34 * mult,
	})
	local puff = addParticles(box, {
		Texture = CFG.TEX.SMOKE, FlipbookLayout = Enum.ParticleFlipbookLayout.Grid2x2, FlipbookMode = Enum.ParticleFlipbookMode.Random,
		Color = ColorSequence.new(CFG.WHITE, color), Size = NSQ(0, 1, 1, 2.6), Transparency = NSQ(0, 1, 0.2, 0.45, 1, 1), Rotation = NumberRange.new(0, 360),
		RotSpeed = NumberRange.new(-60, 60), Lifetime = NumberRange.new(0.5, 0.8), Speed = NumberRange.new(3, 6), EmissionDirection = Enum.NormalId.Bottom,
		SpreadAngle = Vector2.new(70, 70), LightEmission = 0.2, LightInfluence = 0.6, Rate = 12 * mult,
	})
	task.spawn(function()
		local t0 = os.clock()
		while os.clock() - t0 < duration and root.Parent and folder.Parent do
			VFX.spawnExpandingRing(folder, root.Position - Vector3.new(0, 3.2, 0), Vector3.yAxis, 0, 7, 0.55, color)
			task.wait(0.35)
		end
		wind.Enabled, puff.Enabled = false, false
	end)
end

return FX
