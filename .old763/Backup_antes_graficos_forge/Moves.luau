--[[
====================================================
Kamehameha / Moves.lua  (ModuleScript)  — v2
====================================================
Efectos de las habilidades rápidas:
  Moves.KiBlast(origin, hitPos, travel, tint)  bolita de ki: destello en la mano, vuelo e impacto
  Moves.Teleport(from, to, char)               silueta de energía que se desvanece + chispas
  Moves.Afterimage(char, from, to)             copia que parpadea y desaparece

v2: sin esferas ni barras neón sólidas; burbujas ForceField translúcidas,
chispas con textura y humo suave.
]]

local TweenService = game:GetService("TweenService")
local Debris       = game:GetService("Debris")

local Utils = require(script.Parent.Utils)
local VFX   = require(script.Parent.VFX)
local CFG   = require(script.Parent.Config)

local newPart, newBall, addLight, addParticles, CSQ, NSQ, TW, ES, ED =
	Utils.newPart, Utils.newBall, Utils.addLight, Utils.addParticles,
	Utils.CSQ, Utils.NSQ, Utils.TW, Utils.ES, Utils.ED

local SPARK_TEX = "rbxasset://textures/particles/sparkles_main.dds"
local SMOKE_TEX = "rbxasset://textures/particles/smoke_main.dds"
local mult = CFG.PART_MULT or 1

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

function Moves.KiBlast(origin, hitPos, travel, gold)
	local main = (typeof(gold) == "Color3" and gold) or (gold and CFG.GOLD) or CFG.CYAN -- dorado SSJ, carmesí Kaioken o cian
	local folder = Instance.new("Folder")
	folder.Name = "KiBlast"
	folder.Parent = workspace
	Debris:AddItem(folder, travel + 1.5)

	-- destello en la mano al disparar
	local muzzle = newBall(0.35, CFG.WHITE, 0.1, origin, folder)
	TW(muzzle, {Size = Vector3.one * 2.2, Transparency = 1}, 0.12, ES.Quad, ED.Out)
	Debris:AddItem(muzzle, 0.2)

	local core = newBall(0.5, CFG.WHITE, 0, origin, folder)
	local glow = newBall(0.95, main, 0.55, origin, folder)
	addLight(core, 1.5, 10, main) -- luz suave: a 5 disparos por segundo, más brillo quemaba la pantalla
	local a0, a1 = Instance.new("Attachment"), Instance.new("Attachment")
	a0.Position, a1.Position = Vector3.new(0, 0.45, 0), Vector3.new(0, -0.45, 0)
	a0.Parent, a1.Parent = core, core
	local trail = Instance.new("Trail")
	trail.Attachment0, trail.Attachment1 = a0, a1
	trail.Lifetime = 0.16
	trail.LightEmission = 1
	trail.FaceCamera = true
	trail.Color = ColorSequence.new(CFG.WHITE, main)
	trail.Transparency = NumberSequence.new(0.15, 1)
	trail.WidthScale = NumberSequence.new(1, 0)
	trail.Parent = core

	local info = TweenInfo.new(travel, Enum.EasingStyle.Linear)
	TweenService:Create(core, info, {Position = hitPos}):Play()
	TweenService:Create(glow, info, {Position = hitPos}):Play()

	task.delay(travel, function()
		if not folder.Parent then return end
		core.Transparency = 1
		glow:Destroy()
		local r = CFG.KIBLAST_RADIUS
		-- núcleo blanco breve + burbuja del color + chispas + un poco de humo
		local pop = newBall(0.5, CFG.WHITE, 0.05, hitPos, folder)
		addLight(pop, 2, 12, main) -- suave: a 5 impactos por segundo se acumula y tiñe el piso
		TW(pop, {Size = Vector3.one * r * 0.9, Transparency = 1}, 0.14, ES.Quad, ED.Out)
		shell(folder, hitPos, 0.5, r * 0.9, 0.25, main)
		burstSparks(folder, hitPos, main, 16, 30)
		local sp = newPart(Vector3.new(0.2, 0.2, 0.2), CFG.WHITE, 1, hitPos, folder)
		local smoke = addParticles(sp, {
			Texture = SMOKE_TEX,
			Color = CSQ(0, Color3.fromRGB(230, 230, 230), 1, Color3.fromRGB(120, 120, 125)),
			Size = NSQ(0, 1.2, 1, 3.2),
			Transparency = NSQ(0, 0.6, 1, 1),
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
		Squash = NSQ(0, 2.2, 1, 2.2),
		Rate = 0,
	})
	e:Emit(math.max(4, math.floor(26 * mult)))
	Debris:AddItem(p, 0.8)
	local flash = newBall(0.6, CFG.WHITE, 0.15, pos, folder)
	addLight(flash, 1.5, 10, color)
	TW(flash, {Size = Vector3.one * 3.2, Transparency = 1}, 0.16, ES.Quad, ED.Out)
	shell(folder, pos, 1, 3.5, 0.3, color)
end

-- Copia del personaje en una pose fija. style = "energy" (silueta ForceField) o "decoy" (igual al personaje)
local function ghost(folder, char, at, style, color)
	local root = char and char:FindFirstChild("HumanoidRootPart")
	if not root then return {} end
	local base = CFrame.new(at) * root.CFrame.Rotation
	local parts = {}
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
					g.Material = Enum.Material.ForceField
					g.Color = color or CFG.CYAN
					if g:IsA("MeshPart") then g.TextureID = "" end
					g.Transparency = 0
				else
					g.Transparency = 0.25
				end
				g.CFrame = base * root.CFrame:ToObjectSpace(p.CFrame)
				g.Parent = folder
				table.insert(parts, g)
			end
		end
	end
	return parts
end

function Moves.Teleport(from, to, char)
	local folder = Instance.new("Folder")
	folder.Name = "TeleportFx"
	folder.Parent = workspace
	Debris:AddItem(folder, 1.2)
	-- silueta de energía donde estabas, que se desvanece subiendo un poco
	if char then
		for _, g in ipairs(ghost(folder, char, from, "energy", CFG.CYAN)) do
			TW(g, {Transparency = 1, CFrame = g.CFrame + Vector3.new(0, 0.6, 0)}, 0.35, ES.Quad, ED.In)
		end
	end
	streaks(folder, from, CFG.CYAN)
	streaks(folder, to, CFG.WHITE)
	-- estela fina entre los dos puntos
	local d = (to - from).Magnitude
	if d > 1 then
		local line = newPart(Vector3.new(0.18, 0.18, d), CFG.WHITE, 0.5, nil, folder)
		line.CFrame = CFrame.lookAt(from, to) * CFrame.new(0, 0, -d / 2)
		TW(line, {Size = Vector3.new(0.02, 0.02, d), Transparency = 1}, 0.2, ES.Quad, ED.Out)
	end
	VFX.spawnExpandingRing(folder, to - Vector3.new(0, 2.6, 0), Vector3.new(0, 1, 0), 0, 7, 0.3, CFG.WHITE)
end

-- Imagen Residual: una copia se queda donde estabas, parpadea y se desvanece
function Moves.Afterimage(char, from, to)
	local folder = Instance.new("Folder")
	folder.Name = "Afterimage"
	folder.Parent = workspace
	Debris:AddItem(folder, 1.4)
	local parts = ghost(folder, char, from, "decoy")
	task.spawn(function()
		-- parpadeo cada vez más rápido, como en el anime
		local gaps = {0.12, 0.1, 0.08, 0.06, 0.05, 0.04}
		for i, gap in ipairs(gaps) do
			local tr = (i % 2 == 1) and 0.75 or 0.3
			for _, g in ipairs(parts) do if g.Parent then g.Transparency = tr end end
			task.wait(gap)
		end
		for _, g in ipairs(parts) do
			if g.Parent then TW(g, {Transparency = 1}, 0.25, ES.Quad, ED.In) end
		end
	end)
	streaks(folder, to, CFG.WHITE)
end

return Moves
