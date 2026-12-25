--[[
Kamehameha / GenkiFinal.lua  (ModuleScript)
El remate de la Genki Dama, por fases (solo imagen; el daño lo pone el servidor):

  1. La esfera se comprime: la luz de alrededor entra hacia el punto de caída.
  2. Estalla: cúpula de ki, columna hasta el cielo con aros de nube y muro de polvo que corre.
  3. Segunda detonación, cintas de energía que suben girando y rocas que se quedan flotando y caen.
  4. El cielo se tiñe un momento y una lluvia de luces baja despacio sobre la zona.

  GenkiFinal.Play(pos, power, R, water)   water: cayó en el agua (el agua la pone AguaKi)
]]
local Debris     = game:GetService("Debris")
local Lighting   = game:GetService("Lighting")
local RunService = game:GetService("RunService")
local Workspace  = game:GetService("Workspace")

local CFG    = require(script.Parent.Config)
local Utils  = require(script.Parent.Utils)
local VFX    = require(script.Parent.VFX)
local Extras = require(script.Parent.Extras)
local Camera = require(script.Parent.Camera)
local Sounds = require(script.Parent.Sounds)
local NSQ, CSQ, TW = Utils.NSQ, Utils.CSQ, Utils.TW
local mult = CFG.MULT -- sigue al modo de gráficos
local ES, ED = Enum.EasingStyle, Enum.EasingDirection
local SOFT = "rbxasset://textures/particles/smoke_main.dds"
local DEEP, PALE = Color3.fromRGB(40, 140, 255), Color3.fromRGB(190, 240, 255)

local M = {}

local function part(folder, size, cf, life)
	local p = Utils.newPart(size, CFG.WHITE, 1, nil, folder)
	p.CanQuery, p.CanTouch, p.CFrame = false, false, cf
	Debris:AddItem(p, life)
	return p
end
local function count(n) return math.max(1, math.floor(n * mult)) end

-- 1 · la luz entra hacia el centro
local function implode(folder, pos, R, time)
	local p = part(folder, Vector3.one * R * 1.5, CFrame.new(pos), 1.5)
	p.Shape = Enum.PartType.Ball
	Utils.addParticles(p, {
		Texture = SOFT, Color = ColorSequence.new(PALE, DEEP), Size = NSQ(0, R * 0.02 + 0.4, 1, 0.1), Transparency = NSQ(0, 1, 0.3, 0.1, 1, 0),
		Lifetime = NumberRange.new(time), Speed = NumberRange.new(R * 0.75 / time), Rate = 0, Orientation = Enum.ParticleOrientation.VelocityParallel, Squash = NSQ(0, -2.4, 1, -2.4),
		Shape = Enum.ParticleEmitterShape.Sphere, ShapeStyle = Enum.ParticleEmitterShapeStyle.Surface, ShapeInOut = Enum.ParticleEmitterShapeInOut.Inward,
	}):Emit(count(90))
	VFX.spawnFlareBurst(folder, pos, R * 0.7, time * 1.6, CFG.WHITE)
end

-- muro de polvo que corre por el suelo
local function dustWall(folder, pos, R)
	local soil = Utils.groundColor(pos)
	soil = (typeof(soil) == "Color3" and soil or Color3.fromRGB(150, 135, 115)):Lerp(Color3.new(1, 1, 1), 0.35)
	local p = part(folder, Vector3.one * 0.2, CFrame.new(pos + Vector3.new(0, R * 0.04, 0)), 5)
	local n = CFG.LOW_END and 12 or 30
	for i = 1, n do -- bocas desiguales: salen hacia fuera y algo hacia arriba
		local spin = CFrame.Angles(0, (i + math.random() * 0.8) / n * math.pi * 2, 0)
		local at = Instance.new("Attachment")
		at.CFrame = spin * CFrame.new(0, 0, -R * 0.2) * CFrame.Angles(math.rad(24 + math.random() * 22), 0, 0)
		at.Parent = p
		local e = Utils.addParticles(at, {
			Texture = SOFT, Color = CSQ(0, soil:Lerp(PALE, 0.65), 0.3, soil, 1, soil:Lerp(Color3.new(), 0.25)), Size = NSQ(0, R * 0.08, 0.4, R * 0.24, 1, R * 0.42), Transparency = NSQ(0, 0.25, 0.45, 0.45, 1, 1),
			Lifetime = NumberRange.new(1.3, 2.4), Speed = NumberRange.new(R * 0.15, R * 0.42), Drag = 1.2, SpreadAngle = Vector2.new(18, 18), EmissionDirection = Enum.NormalId.Front,
			Rotation = NumberRange.new(0, 360), RotSpeed = NumberRange.new(-35, 35), LightEmission = 0.05, LightInfluence = 0.9, Rate = 9 * mult, ZOffset = R * 0.16, -- por delante del suelo: si no, se corta en línea recta
		})
		TW(at, {Position = (spin * CFrame.new(0, 0, -R * (1.1 + math.random() * 0.35))).Position}, 1.2, ES.Quart, ED.Out)
		task.delay(1, function() e.Enabled = false end)
	end
end

-- hongo de humo iluminado desde abajo por la columna
local function mushroom(folder, pos, R, water)
	local dark = water and Color3.fromRGB(170, 200, 225) or Color3.fromRGB(120, 112, 110)
	local colors = CSQ(0, CFG.WHITE, 0.2, PALE, 0.5, dark:Lerp(CFG.WHITE, 0.35), 1, dark)
	local base = part(folder, Vector3.new(R * 0.4, 1, R * 0.4), CFrame.new(pos + Vector3.new(0, R * 0.1, 0)), 8)
	local stem = Utils.addParticles(base, {
		Texture = SOFT, Color = colors, Size = NSQ(0, R * 0.16, 1, R * 0.4), Transparency = NSQ(0, 0.35, 0.5, 0.5, 1, 1), Lifetime = NumberRange.new(1.6, 2.6), Speed = NumberRange.new(R * 0.5, R * 0.8), Drag = 0.5, SpreadAngle = Vector2.new(7, 7),
		EmissionDirection = Enum.NormalId.Top, Rotation = NumberRange.new(0, 360), RotSpeed = NumberRange.new(-30, 30), LightEmission = 0.12, LightInfluence = 0.9, Rate = 24 * mult, ZOffset = R * 0.1,
	})
	task.delay(1.6, function() stem.Enabled = false end)
	task.delay(0.7, function()
		if not folder.Parent then return end
		local cap = part(folder, Vector3.one, CFrame.new(pos + Vector3.new(0, R * 1.05, 0)), 7)
		local n = CFG.LOW_END and 8 or 18
		for i = 1, n do -- la copa se abre y se enrosca hacia abajo
			local at = Instance.new("Attachment")
			at.CFrame = CFrame.Angles(0, (i + math.random() * 0.7) / n * math.pi * 2, 0) * CFrame.new(0, 0, -R * 0.12) * CFrame.Angles(math.rad(8 + math.random() * 34), 0, 0)
			at.Parent = cap
			Utils.addParticles(at, {
				Texture = SOFT, Color = colors, Size = NSQ(0, R * 0.2, 0.4, R * 0.5, 1, R * 0.7), Transparency = NSQ(0, 0.4, 0.4, 0.45, 1, 1), Lifetime = NumberRange.new(2.2, 4), Speed = NumberRange.new(R * 0.45, R * 0.85), Drag = 1.6,
				Acceleration = Vector3.new(0, -R * 0.05, 0), SpreadAngle = Vector2.new(12, 12), EmissionDirection = Enum.NormalId.Front, Rotation = NumberRange.new(0, 360), RotSpeed = NumberRange.new(-26, 26), LightEmission = 0.12, LightInfluence = 0.9, Rate = 0,
			}):Emit(count(4))
		end
	end)
end

-- el suelo se queda encendido y se apaga despacio
local function groundGlow(folder, pos, R)
	local p, faces = Utils.sheet(SOFT, pos + Vector3.new(0, 0.25, 0), Vector3.yAxis, R * 3, CFG.CYAN, folder, 2)
	Debris:AddItem(p, 8)
	for _, d in ipairs(faces) do
		d.Transparency = 0.1
		task.delay(1.6, function() TW(d, {Transparency = 1}, 5, ES.Sine) end)
	end
end

-- columna de luz: capas de cinta suave que se ensanchan, laten y se apagan
local function pillar(folder, pos, R, life)
	local top = 330 + R * 4
	local base = part(folder, Vector3.one * 0.2, CFrame.new(pos), life + 0.4)
	local a0, a1 = Instance.new("Attachment"), Instance.new("Attachment")
	a0.Position, a1.Position = Vector3.new(0, -4, 0), Vector3.new(0, top, 0)
	a0.Parent, a1.Parent = base, base
	for i, d in ipairs({{DEEP, 1.15, 0.35, 0.6}, {CFG.CYAN, 0.62, 0.25, 0.9}, {CFG.WHITE, 0.24, 0.05, 1}}) do
		local b = Instance.new("Beam")
		b.Attachment0, b.Attachment1, b.FaceCamera, b.Segments = a0, a1, true, 14
		b.Texture, b.TextureMode, b.TextureLength, b.TextureSpeed = CFG.TEX.COLUMN, Enum.TextureMode.Stretch, 1, 0
		b.Color, b.LightEmission, b.LightInfluence, b.Brightness = ColorSequence.new(d[1]), d[4], 0, 1.6
		b.Transparency = NSQ(0, d[3], 0.45, d[3] + 0.1, 0.8, 0.75, 1, 1)
		b.Width0, b.Width1, b.ZOffset = 0, 0, i
		b.Parent = base
		local w = R * d[2]
		TW(b, {Width0 = w * 1.35, Width1 = w}, 0.22, ES.Back)
		task.delay(0.24, function() TW(b, {Width0 = w, Width1 = w * 0.8}, life * 0.4, ES.Sine) end)
		task.delay(life * 0.5, function() TW(b, {Width0 = 0, Width1 = 0}, life * 0.5, ES.Quad, ED.In) end)
	end
	-- chispas que suben por dentro
	local up = Utils.addParticles(base, {
		Texture = SOFT, Color = ColorSequence.new(CFG.WHITE, CFG.CYAN), Size = NSQ(0, R * 0.03 + 0.4, 1, 0.2), Transparency = NSQ(0, 0.1, 0.8, 0.3, 1, 1), Lifetime = NumberRange.new(0.8, 1.6),
		Speed = NumberRange.new(110, 230), SpreadAngle = Vector2.new(5, 5), EmissionDirection = Enum.NormalId.Top, Rate = 70 * mult, Orientation = Enum.ParticleOrientation.VelocityParallel, Squash = NSQ(0, -2.6, 1, -1),
	})
	task.delay(life * 0.55, function() up.Enabled = false end)
end

-- aro de nube que se abre al atravesar la columna cada altura
local function cloudRing(folder, pos, r, delay)
	task.delay(delay, function()
		if not folder.Parent then return end
		local p = part(folder, Vector3.new(r * 0.5, 1, r * 0.5), CFrame.new(pos), 3.4)
		Utils.addParticles(p, {
			Texture = SOFT, Color = CSQ(0, CFG.WHITE, 0.4, PALE, 1, Color3.fromRGB(170, 200, 230)), Size = NSQ(0, r * 0.12, 1, r * 0.42), Transparency = NSQ(0, 0.4, 0.5, 0.65, 1, 1), Lifetime = NumberRange.new(1.3, 2.4),
			Speed = NumberRange.new(r * 1.1, r * 1.5), Drag = 2, SpreadAngle = Vector2.new(3, 3), Rotation = NumberRange.new(0, 360), RotSpeed = NumberRange.new(-20, 20), LightEmission = 0.45, LightInfluence = 0.5, Rate = 0,
			Shape = Enum.ParticleEmitterShape.Cylinder, ShapeStyle = Enum.ParticleEmitterShapeStyle.Surface, ShapeInOut = Enum.ParticleEmitterShapeInOut.Outward, EmissionDirection = Enum.NormalId.Top, ShapePartial = 1,
		}):Emit(count(8))
		local n = 26 -- bocas en círculo: la nube sale plana, no hacia arriba
		for i = 1, n do
			local at = Instance.new("Attachment")
			at.CFrame = CFrame.Angles(0, i / n * math.pi * 2, 0) * CFrame.new(0, 0, -r * 0.2)
			at.Parent = p
			Utils.addParticles(at, {
				Texture = SOFT, Color = CSQ(0, CFG.WHITE, 1, PALE), Size = NSQ(0, r * 0.1, 1, r * 0.36), Transparency = NSQ(0, 0.45, 0.5, 0.65, 1, 1), Lifetime = NumberRange.new(1.2, 2), Speed = NumberRange.new(r * 1.2, r * 1.5), Drag = 2,
				EmissionDirection = Enum.NormalId.Front, SpreadAngle = Vector2.new(4, 4), Rotation = NumberRange.new(0, 360), LightEmission = 0.4, LightInfluence = 0.5, Rate = 0,
			}):Emit(count(2))
		end
	end)
end

-- cintas de energía que suben girando alrededor de la columna, y rocas que flotan y caen
local function risers(folder, pos, R, water)
	local list = {}
	for i = 1, CFG.LOW_END and 3 or 6 do
		local p = part(folder, Vector3.one * 0.3, CFrame.new(pos), 4)
		local a0, a1 = Instance.new("Attachment"), Instance.new("Attachment")
		local h = R * 0.035 + 0.5
		a0.Position, a1.Position = Vector3.new(0, h, 0), Vector3.new(0, -h, 0)
		a0.Parent, a1.Parent = p, p
		local t = Instance.new("Trail")
		t.Attachment0, t.Attachment1, t.FaceCamera, t.Lifetime, t.MinLength = a0, a1, true, 0.55, 0.3
		t.Color, t.LightEmission, t.LightInfluence, t.Brightness = ColorSequence.new(CFG.WHITE, i % 2 == 0 and DEEP or CFG.CYAN), 1, 0, 2
		t.Transparency, t.WidthScale = NSQ(0, 0.05, 0.6, 0.35, 1, 1), NSQ(0, 0, 0.18, 1, 1, 0)
		t.Parent = p
		list[i] = {part = p, a = i * 2.4, spin = 5 + math.random() * 3, r = R * (0.3 + math.random() * 0.35), h = 60 + R * (1.4 + math.random()), trail = t}
	end
	local rocks = {}
	if not water then
		local soil = Utils.groundColor(pos)
		soil = typeof(soil) == "Color3" and soil or Color3.fromRGB(110, 104, 98)
		for i = 1, CFG.LOW_END and 6 or 16 do
			local s = 1.5 + math.random() * (1.5 + R * 0.05)
			local rock = Utils.rock()
			rock.Anchored, rock.CanCollide, rock.CanQuery, rock.CanTouch, rock.CastShadow = true, false, false, false, false
			rock.Size, rock.Color = Vector3.new(s, s * 0.75, s * 0.9), soil:Lerp(Color3.new(), math.random() * 0.3)
			rock.Parent = folder
			local a = math.random() * math.pi * 2
			rocks[i] = {part = rock, at = pos + Vector3.new(math.cos(a), 0, math.sin(a)) * R * (0.25 + math.random() * 0.7), h = 8 + math.random() * R * 0.55, rot = CFrame.Angles(math.random() * 6, math.random() * 6, 0), sp = math.random() * 2 - 1}
		end
	end
	local t0, conn = os.clock(), nil
	conn = RunService.Heartbeat:Connect(function()
		local t = os.clock() - t0
		if t > 3.6 or not folder.Parent then
			conn:Disconnect()
			for _, r in ipairs(rocks) do r.part:Destroy() end
			return
		end
		for _, c in ipairs(list) do
			local k = math.min(t / 2.1, 1)
			local r = c.r * (1 - 0.55 * k)
			local a = c.a + t * c.spin
			c.part.Position = pos + Vector3.new(math.cos(a) * r, c.h * k ^ 1.6, math.sin(a) * r)
			if k >= 1 then c.trail.Enabled = false end
		end
		for _, r in ipairs(rocks) do -- suben de golpe, se quedan un momento y caen
			local y = t < 2 and r.h * (1 - (1 - math.min(t / 1.3, 1)) ^ 3) or r.h - 45 * (t - 2) ^ 2
			r.part.CFrame = CFrame.new(r.at + Vector3.new(0, math.max(y, -6), 0)) * r.rot * CFrame.Angles(t * r.sp, t * r.sp * 0.7, 0)
		end
	end)
end

-- 4 · lluvia de luces
local function lights(folder, pos, R)
	local size = math.max(R * 2.2, 50)
	local p = part(folder, Vector3.new(size, 6, size), CFrame.new(pos + Vector3.new(0, 26 + R * 0.35, 0)), 11)
	local e = Utils.addParticles(p, {
		Texture = CFG.PARTICLE_SPARK_TEXTURE, Color = CSQ(0, CFG.WHITE, 0.5, PALE, 1, CFG.CYAN), Size = NSQ(0, 0, 0.12, 0.9, 0.8, 0.6, 1, 0), Transparency = NSQ(0, 0.1, 0.8, 0.25, 1, 1), Lifetime = NumberRange.new(3, 5),
		Speed = NumberRange.new(3, 9), SpreadAngle = Vector2.new(30, 30), EmissionDirection = Enum.NormalId.Bottom, Acceleration = Vector3.new(0.8, -1, 0.4), Rate = (22 + R * 0.45) * mult,
		Shape = Enum.ParticleEmitterShape.Box, ShapeStyle = Enum.ParticleEmitterShapeStyle.Volume,
	})
	task.delay(4.6, function() e.Enabled = false end)
end

-- el cielo se tiñe un momento
local grade
local function tintSky(power)
	if grade then grade:Destroy() end
	local cc = Instance.new("ColorCorrectionEffect")
	cc.Name = "GenkiCielo"
	cc.Parent = Lighting
	grade = cc
	TW(cc, {TintColor = Color3.fromRGB(150, 205, 255), Contrast = 0.16 * power, Saturation = 0.12, Brightness = 0.03}, 0.18)
	task.delay(0.9, function() TW(cc, {TintColor = Color3.new(1, 1, 1), Contrast = 0, Saturation = 0, Brightness = 0}, 2.4, ES.Sine) end)
	Debris:AddItem(cc, 3.6)
end

M.IMPLOSION = 0.2

function M.Play(pos, power, R, water)
	local folder = Instance.new("Folder")
	folder.Name = "GenkiFinal"
	folder.Parent = Workspace
	Debris:AddItem(folder, 13)
	local cam = Workspace.CurrentCamera
	local dist = cam and (cam.CFrame.Position - pos).Magnitude or 0

	implode(folder, pos, R, M.IMPLOSION)
	task.delay(M.IMPLOSION, function()
		if dist < 700 then tintSky(power) end
		local life = 2 + 1.4 * power
		pillar(folder, pos, water and R * 0.6 or R, water and life * 0.6 or life)
		if not water then
			dustWall(folder, pos, R)
			groundGlow(folder, pos, R)
		end
		if not water then mushroom(folder, pos, R, water) end -- en el mar lo tapaba: allí manda la corona de agua
		risers(folder, pos, R, water)
		for i = 1, power > 0.6 and 3 or 2 do cloudRing(folder, pos + Vector3.new(0, 24 + i * (28 + R * 0.45), 0), R * (1.25 - i * 0.2), 0.1 + i * 0.16) end
		Extras.lightningBolts(folder, pos + Vector3.new(0, R * 0.4, 0), 5 + math.floor(6 * power), R * 1.3, CFG.WHITE, CFG.CYAN)
		-- segunda detonación
		task.delay(0.55, function()
			if not folder.Parent then return end
			if not water then
				VFX.spawnFlareBurst(folder, pos + Vector3.new(0, R * 0.25, 0), R * 1.5, 0.45, CFG.WHITE)
				VFX.spawnEnergyDome(folder, pos, R * 1.5, 1.1, CFG.CYAN)
				VFX.spawnExpandingRing(folder, pos + Vector3.new(0, 1, 0), Vector3.yAxis, 0, R * 2.6, 1.1, CFG.WHITE)
			end
			Extras.lightningBolts(folder, pos, 4 + math.floor(6 * power), R * 1.6, CFG.WHITE, DEEP)
			Camera.ImpactShake(pos, 0.7 + 0.8 * power, 160 + R * 3)
			Sounds.playAt(pos, CFG.SOUND_HIT_HEAVY, 0.9, 0.42)
		end)
		task.delay(1.1, lights, folder, pos, R)
	end)
end

return M
