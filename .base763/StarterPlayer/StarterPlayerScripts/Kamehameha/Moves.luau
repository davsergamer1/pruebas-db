--[[
====================================================
Kamehameha / Moves.lua  (ModuleScript)  — v2
====================================================
Efectos de las habilidades rápidas:
  Moves.KiBlast(origin, hitPos, travel, tint)  bolita de ki: destello en la mano, vuelo e impacto
  Moves.Teleport(from, to, char)               silueta de energía cortada por líneas que se estiran; al llegar se juntan
  Moves.Afterimage(char, from, to)             copia que parpadea y desaparece

v2: sin esferas ni barras neón sólidas; burbujas ForceField translúcidas,
chispas con textura y humo suave.
]]

local TweenService = game:GetService("TweenService")
local Debris       = game:GetService("Debris")

local Utils = require(script.Parent.Utils)
local VFX   = require(script.Parent.VFX)
local CFG   = require(script.Parent.Config)
local Extras = require(script.Parent.Extras)

local newPart, newBall, addLight, addParticles, CSQ, NSQ, TW, ES, ED =
	Utils.newPart, Utils.newBall, Utils.addLight, Utils.addParticles,
	Utils.CSQ, Utils.NSQ, Utils.TW, Utils.ES, Utils.ED

local SPARK_TEX = "rbxasset://textures/particles/sparkles_main.dds"
local SMOKE_TEX = "rbxasset://textures/particles/smoke_main.dds"
local mult = CFG.MULT -- sigue al modo de gráficos

local Moves = {}

-- Burbuja translúcida que se expande (material ForceField: brillo animado, sin bordes duros)
local function shell(folder, pos, r0, r1, dur, color)
	local b = newBall(r0, color, 0, pos, folder)
	b.Material = Enum.Material.ForceField
	TW(b, {Size = Vector3.one * r1 * 2}, dur, ES.Quart, ED.Out)
	TW(b, {Transparency = 1}, dur, ES.Quad, ED.In)
	Debris:AddItem(b, dur + 0.1)
	return b
end

local function burstSparks(folder, pos, color, n, speed)
	local p = newPart(Vector3.new(0.2, 0.2, 0.2), color, 1, pos, folder)
	local e = addParticles(p, {
		Texture = SPARK_TEX,
		Color = CSQ(0, CFG.WHITE, 0.4, color, 1, color),
		Size = NSQ(0, 0.55, 1, 0),
		Transparency = NSQ(0, 0, 0.7, 0.2, 1, 1),
		Lifetime = NumberRange.new(0.2, 0.45),
		Speed = NumberRange.new(speed * 0.5, speed),
		Drag = 4,
		SpreadAngle = Vector2.new(180, 180),
		Rate = 0,
	})
	e:Emit(math.max(1, math.floor(n * mult)))
	Debris:AddItem(p, 0.8)
end

-- Cola de cometa: dos haces que se afilan hacia una punta que viaja con retraso detrás de "head"
-- (un Trail dejaba el final cortado en recto, como una cinta). len = largo máximo en studs
function Moves.CometTail(folder, head, from, to, travel, color, width, len)
	local lag = math.min(travel * 0.45, len / math.max((to - from).Magnitude / math.max(travel, 0.03), 1))
	local tail = newPart(Vector3.new(0.2, 0.2, 0.2), color, 1, from, folder)
	local headAt, tailAt = Instance.new("Attachment"), Instance.new("Attachment")
	headAt.Parent, tailAt.Parent = head, tail
	for _, d in ipairs({{width, color, 0.3, 0}, {width * 0.5, CFG.WHITE, 0.05, 0.05}}) do
		local b = Instance.new("Beam")
		b.Attachment0, b.Attachment1 = headAt, tailAt
		b.Width0, b.Width1 = d[1], 0
		b.Color = CSQ(0, d[2], 0.55, d[2]:Lerp(color, 0.7), 1, color)
		b.Transparency = NSQ(0, d[3], 0.6, d[3] + 0.15, 1, 1)
		b.LightEmission, b.LightInfluence, b.FaceCamera, b.Segments, b.ZOffset = 0.5, 0, true, 6, d[4]
		b.Parent = head
	end
	TweenService:Create(tail, TweenInfo.new(travel, Enum.EasingStyle.Linear, Enum.EasingDirection.Out, 0, false, lag), {Position = to}):Play()
end

function Moves.KiBlast(origin, hitPos, travel, gold)
	local main = (typeof(gold) == "Color3" and gold) or (gold and CFG.GOLD) or Color3.fromRGB(50, 165, 255) -- dorado SSJ, carmesí Kaioken o cian
	local folder = Instance.new("Folder")
	folder.Name = "KiBlast"
	folder.Parent = workspace
	Debris:AddItem(folder, travel + 1.5)

	-- destello en la mano al disparar
	local muzzle = newPart(Vector3.new(0.2, 0.2, 0.2), main, 1, origin, folder)
	for i, c in ipairs({main, CFG.WHITE}) do
		addParticles(muzzle, {Texture = CFG.TEX.HITS, FlipbookLayout = Enum.ParticleFlipbookLayout.Grid2x2, FlipbookMode = Enum.ParticleFlipbookMode.Random,
			Color = ColorSequence.new(c), Size = NSQ(0, i == 1 and 1.4 or 0.8, 0.4, i == 1 and 3.6 or 2.2, 1, i == 1 and 3.9 or 2.4),
			Transparency = NSQ(0, 0.05, 0.5, 0.2, 1, 1), Lifetime = NumberRange.new(0.1, 0.13), Speed = NumberRange.new(0), Rotation = NumberRange.new(0, 360),
			LightEmission = 0.7, ZOffset = 0.3 * i, Rate = 0}):Emit(1)
	end

	-- bola de ki: esfera con rayos de luz y llamas que se quedan atrás
	local core = newBall(0.55, CFG.WHITE, 1, origin, folder)
	local hacia = hitPos - origin
	if hacia.Magnitude > 0.1 then core.CFrame = CFrame.lookAt(origin, origin - hacia) end -- "Front" = lo que deja detrás
	local h, sat = main:ToHSV()
	local deep = sat > 0.08 and Color3.fromHSV(h, math.max(sat, 0.85), 1) or main
	local orbe = Utils.energyOrb(core, deep, main:Lerp(CFG.WHITE, 0.55))
	orbe.resize(2.3)
	Utils.kiFlames(core, deep, 2.6, 0.26, 16, 38 * mult, 8, -1)
	Utils.kiFlames(core, main:Lerp(CFG.WHITE, 0.6), 1.5, 0.18, 12, 26 * mult, 6, -0.5)
	addParticles(core, {Texture = SPARK_TEX, Color = CSQ(0, CFG.WHITE, 1, main), Size = NSQ(0, 0.5, 1, 0), Transparency = NSQ(0, 0.1, 1, 1),
		Lifetime = NumberRange.new(0.2, 0.4), Speed = NumberRange.new(1, 4), SpreadAngle = Vector2.new(180, 180), Rate = 45 * mult})
	addLight(core, 1.5, 10, main) -- luz suave: a 5 disparos por segundo, más brillo quemaba la pantalla
	Moves.CometTail(folder, core, origin, hitPos, travel, main, 1.7, 15)

	local info = TweenInfo.new(travel, Enum.EasingStyle.Linear)
	TweenService:Create(core, info, {Position = hitPos}):Play()

	task.delay(travel, function()
		if not folder.Parent then return end
		orbe.gui:Destroy()
		for _, e in ipairs(core:GetChildren()) do
			if e:IsA("ParticleEmitter") then e.Enabled = false end
		end
		local r = CFG.KIBLAST_RADIUS
		-- núcleo blanco breve + burbuja del color + chispas + un poco de humo
		local pop = newBall(0.5, CFG.WHITE, 0.05, hitPos, folder)
		addLight(pop, 2, 12, main) -- suave: a 5 impactos por segundo se acumula y tiñe el piso
		TW(pop, {Size = Vector3.one * r * 0.9, Transparency = 1}, 0.14, ES.Quad, ED.Out)
		Extras.kiDome(folder, hitPos, r * 0.75, main, 0.32)
		burstSparks(folder, hitPos, main, 20, 36)
		-- estrella de impacto
		local starPart = newPart(Vector3.new(0.2, 0.2, 0.2), main, 1, hitPos, folder)
		for i, c in ipairs({main, CFG.WHITE}) do
			addParticles(starPart, {Texture = CFG.TEX.HITS, FlipbookLayout = Enum.ParticleFlipbookLayout.Grid2x2, FlipbookMode = Enum.ParticleFlipbookMode.Random,
				Color = ColorSequence.new(c), Size = NSQ(0, i == 1 and 3 or 2, 0.35, i == 1 and 7.5 or 5, 1, i == 1 and 8 or 5.4),
				Transparency = NSQ(0, 0, 0.55, 0.05, 1, 1), Lifetime = NumberRange.new(0.18, 0.22), Speed = NumberRange.new(0), Rotation = NumberRange.new(0, 360),
				LightEmission = 0.7, ZOffset = 1 + i * 0.4, Rate = 0}):Emit(1)
		end
		local sp = newPart(Vector3.new(0.2, 0.2, 0.2), CFG.WHITE, 1, hitPos, folder)
		local smoke = addParticles(sp, {
			Texture = CFG.TEX.SMOKE, FlipbookLayout = Enum.ParticleFlipbookLayout.Grid2x2, FlipbookMode = Enum.ParticleFlipbookMode.Random,
			Color = CSQ(0, Color3.fromRGB(255, 252, 246), 1, Color3.fromRGB(196, 188, 180)),
			Size = NSQ(0, 1.2, 1, 3.4),
			Transparency = NSQ(0, 0.15, 0.5, 0.35, 1, 1),
			Lifetime = NumberRange.new(0.5, 0.9),
			Speed = NumberRange.new(2, 6),
			Drag = 3,
			SpreadAngle = Vector2.new(180, 180),
			Rotation = NumberRange.new(0, 360),
			RotSpeed = NumberRange.new(-60, 60),
			LightEmission = 0.1,
			LightInfluence = 1,
			Rate = 0,
		})
		smoke:Emit(math.max(1, math.floor(4 * mult)))
	end)
end

-- Chispas que suben como un parpadeo de energía (reemplaza las barras neón)
local function streaks(folder, pos, color)
	color = color or CFG.CYAN
	local p = newPart(Vector3.new(2.2, 5, 2.2), color, 1, pos, folder)
	local e = addParticles(p, {
		Texture = SPARK_TEX,
		Color = CSQ(0, CFG.WHITE, 1, color),
		Size = NSQ(0, 0.35, 0.3, 0.6, 1, 0),
		Transparency = NSQ(0, 0, 0.8, 0.3, 1, 1),
		Lifetime = NumberRange.new(0.2, 0.4),
		Speed = NumberRange.new(14, 30),
		EmissionDirection = Enum.NormalId.Top,
		SpreadAngle = Vector2.new(4, 4),
		Shape = Enum.ParticleEmitterShape.Box,
		ShapeStyle = Enum.ParticleEmitterShapeStyle.Volume,
		Orientation = Enum.ParticleOrientation.VelocityParallel,
		Squash = NSQ(0, -2.2, 1, -2.2),
		Rate = 0,
	})
	e:Emit(math.max(4, math.floor(26 * mult)))
	Debris:AddItem(p, 0.8)
	local flash = newPart(Vector3.new(0.2, 0.2, 0.2), color, 1, pos, folder)
	local light = addLight(flash, 1.5, 10, color)
	if light then TW(light, {Brightness = 0}, 0.25, ES.Quad, ED.Out) end
	Debris:AddItem(flash, 0.3)
end

-- Copia del personaje en una pose fija. style = "energy" (silueta ForceField) o "decoy" (igual al personaje)
local function ghost(folder, char, at, style, color)
	local root = char and char:FindFirstChild("HumanoidRootPart")
	if not root then return {} end
	local base = CFrame.new(at) * root.CFrame.Rotation
	local parts = {}
	local holder = folder
	local hum = char:FindFirstChildOfClass("Humanoid")
	if style == "decoy" and hum then
		-- la ropa solo se dibuja dentro de un modelo con Humanoid: la copia lleva uno propio, inerte
		holder = Instance.new("Model")
		holder.Name = "Copia"
		local h = Instance.new("Humanoid")
		h.RigType = hum.RigType
		h.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
		h.HealthDisplayType = Enum.HumanoidHealthDisplayType.AlwaysOff
		h.RequiresNeck, h.BreakJointsOnDeath, h.EvaluateStateMachine = false, false, false
		h.Parent = holder
		for _, ch in ipairs(char:GetChildren()) do
			if ch:IsA("Clothing") or ch:IsA("ShirtGraphic") or ch:IsA("BodyColors") or ch:IsA("CharacterMesh") then ch:Clone().Parent = holder end
		end
	end
	for _, p in ipairs(char:GetDescendants()) do
		if p:IsA("BasePart") and p.Transparency < 1 and p ~= root and p.Name ~= "KiAuraBase"
			and not p:IsDescendantOf(workspace.CurrentCamera) then
			local ok, g = pcall(function() return p:Clone() end)
			if ok and g then
				for _, ch in ipairs(g:GetChildren()) do
					if not ch:IsA("SpecialMesh") and not (style == "decoy" and (ch:IsA("Decal") or ch:IsA("SurfaceAppearance"))) then ch:Destroy() end
				end
				g.Anchored = true
				g.CanCollide, g.CanQuery, g.CanTouch, g.CastShadow = false, false, false, false
				if style == "energy" then
					g.Material = Enum.Material.Neon
					g.Color = color or CFG.CYAN
					if g:IsA("MeshPart") then g.TextureID = "" end
					g.Transparency = 0.35
				else
					g.Transparency = 0.25
				end
				g.CFrame = base * root.CFrame:ToObjectSpace(p.CFrame)
				g.Parent = holder
				table.insert(parts, g)
			end
		end
	end
	if holder ~= folder then holder.Parent = folder end
	return parts
end

-- Líneas horizontales que cortan la silueta, como en el anime. Al irse se estiran; al llegar se juntan
local function scanLines(folder, pos, color, arriving)
	local cam = workspace.CurrentCamera
	local right = cam.CFrame.RightVector * Vector3.new(1, 0, 1)
	right = right.Magnitude > 0.05 and right.Unit or Vector3.xAxis
	local p = newPart(Vector3.new(0.2, 0.2, 0.2), color, 1, pos, folder)
	p.CFrame = CFrame.fromMatrix(pos, right, Vector3.yAxis)
	for i = 0, 11 do
		local y = -2.7 + i * 0.5 + (math.random() - 0.5) * 0.25
		local short, long = 0.5 + math.random() * 0.8, 3.2 + math.random() * 4.2
		local shift = (math.random() - 0.5) * 2.4
		local near, far = {Vector3.new(-short, y, 0), Vector3.new(short, y, 0)}, {Vector3.new(shift - long, y, 0), Vector3.new(shift + long, y, 0)}
		local first, last = arriving and far or near, arriving and near or far
		local a0, a1 = Instance.new("Attachment"), Instance.new("Attachment")
		a0.Position, a1.Position = first[1], first[2]
		a0.Parent, a1.Parent = p, p
		local b = Instance.new("Beam")
		b.Attachment0, b.Attachment1, b.FaceCamera, b.Segments = a0, a1, true, 6
		b.Color = CSQ(0, color, 0.5, CFG.WHITE, 1, color)
		b.Transparency = NSQ(0, 1, 0.5, 0, 1, 1)
		b.LightEmission, b.LightInfluence, b.ZOffset = 0.6, 0, 0.6
		b.Width0 = 0.2 + math.random() * 0.3
		b.Width1 = b.Width0
		b.Parent = p
		local dur = 0.2 + math.random() * 0.14
		TW(a0, {Position = last[1]}, dur, ES.Quart, ED.Out)
		TW(a1, {Position = last[2]}, dur, ES.Quart, ED.Out)
		TW(b, {Width0 = 0, Width1 = 0}, dur + 0.08, ES.Quad, ED.In)
	end
end

function Moves.Teleport(from, to, char)
	local folder = Instance.new("Folder")
	folder.Name = "TeleportFx"
	folder.Parent = workspace
	Debris:AddItem(folder, 1.2)
	-- silueta de energía donde estabas, que se desvanece subiendo un poco
	if char then
		for _, g in ipairs(ghost(folder, char, from, "energy", CFG.CYAN)) do
			TW(g, {Transparency = 1}, 0.24, ES.Quad, ED.In)
		end
	end
	scanLines(folder, from, CFG.CYAN, false)
	scanLines(folder, to, CFG.CYAN, true)
	burstSparks(folder, from, CFG.CYAN, 14, 16)
	streaks(folder, to, CFG.WHITE)
	-- estela fina entre los dos puntos
	local d = (to - from).Magnitude
	if d > 1 then
		local p0, p1 = newPart(Vector3.new(0.2, 0.2, 0.2), CFG.WHITE, 1, from, folder), newPart(Vector3.new(0.2, 0.2, 0.2), CFG.WHITE, 1, to, folder)
		local a0, a1 = Instance.new("Attachment"), Instance.new("Attachment")
		a0.Parent, a1.Parent = p0, p1
		local line = Instance.new("Beam")
		line.Attachment0, line.Attachment1, line.FaceCamera = a0, a1, true
		line.Texture, line.TextureMode, line.TextureSpeed = CFG.TEX.COLUMN, Enum.TextureMode.Stretch, 3
		line.Color = ColorSequence.new(CFG.CYAN, CFG.WHITE)
		line.Transparency = NumberSequence.new(0.8, 0.2)
		line.LightEmission, line.LightInfluence = 1, 0
		line.Width0, line.Width1 = 1.4, 4.2
		line.Parent = p0
		TW(line, {Width0 = 0, Width1 = 0}, 0.28, ES.Quad, ED.In)
	end
	VFX.spawnExpandingRing(folder, to - Vector3.new(0, 2.6, 0), Vector3.new(0, 1, 0), 0, 7, 0.3, CFG.WHITE)
end

-- Imagen Residual: una copia se queda donde estabas, parpadea y se desvanece
function Moves.Afterimage(char, from, to)
	local folder = Instance.new("Folder")
	folder.Name = "Afterimage"
	folder.Parent = workspace
	Debris:AddItem(folder, 1.4)
	local root = char and char:FindFirstChild("HumanoidRootPart")
	local right = root and root.CFrame.RightVector or Vector3.xAxis
	-- la copia central se queda; otras dos salen de ella hacia los lados
	local copies = {}
	for i, side in ipairs({0, -1, 1}) do
		local parts = ghost(folder, char, from, "decoy")
		copies[i] = parts
		if side ~= 0 then
			for _, g in ipairs(parts) do
				TW(g, {CFrame = g.CFrame + right * side * 4.2}, 0.22, ES.Quint, ED.Out)
			end
		end
	end
	task.spawn(function()
		-- parpadeo cada vez más rápido y alternado, como en el anime
		local gaps = {0.13, 0.11, 0.09, 0.08, 0.06, 0.05, 0.04, 0.04}
		for i, gap in ipairs(gaps) do
			for c, parts in ipairs(copies) do
				local tr = ((i + (c == 1 and 0 or 1)) % 2 == 1) and (c == 1 and 0.15 or 0.35) or 0.7
				for _, g in ipairs(parts) do if g.Parent then g.Transparency = tr end end
			end
			task.wait(gap)
		end
		for _, parts in ipairs(copies) do
			for _, g in ipairs(parts) do
				if g.Parent then TW(g, {Transparency = 1}, 0.25, ES.Quad, ED.In) end
			end
		end
	end)
	VFX.spawnExpandingRing(folder, from - Vector3.new(0, 2.6, 0), Vector3.new(0, 1, 0), 0, 7, 0.35, CFG.WHITE)
	streaks(folder, to, CFG.WHITE)
end

return Moves
