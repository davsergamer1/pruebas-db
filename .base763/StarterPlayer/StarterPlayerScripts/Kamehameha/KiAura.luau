--[[
====================================================
Kamehameha / KiAura.lua  (ModuleScript)
====================================================
Aura de CARGAR KI. Crece mientras se carga y estalla al llegar al máximo.

  local stop = KiAura.Start(char, root, color, conLlamas)
  stop()   -- se apaga con fundido

Capas: llamas que rodean el cuerpo (mismas texturas que el aura del SSJ), energía
del entorno que entra hacia el cuerpo, viento en el suelo, rayos finos y luz.
conLlamas = false en las formas con aura propia (FormAura ya hace crecer la suya).
]]

local RunService = game:GetService("RunService")
local Players    = game:GetService("Players")
local Debris     = game:GetService("Debris")

local CFG    = require(script.Parent.Config)
local Utils  = require(script.Parent.Utils)
local Camera = require(script.Parent.Camera)
local Aura2D = require(script.Parent.Aura2D) -- llamas dibujadas y animadas
local NSQ, CSQ, TW, ES, ED = Utils.NSQ, Utils.CSQ, Utils.TW, Utils.ES, Utils.ED

local ATLAS = "rbxassetid://100742153418449" -- llamas de contorno (ForgeGUI), las del SSJ
local HUM   = "rbxassetid://96091205570526"  -- zumbido del aura
local SPARK = "rbxasset://textures/particles/sparkles_main.dds"
local SMOKE = "rbxasset://textures/particles/smoke_main.dds"
local GROW  = 1.4 -- segundos hasta el tamaño completo

local KiAura = {}

function KiAura.Start(char, root, color, withFlames)
	local mult = CFG.PART_MULT or 1
	local plr = Players:GetPlayerFromCharacter(char)
	local folder = Instance.new("Folder")
	folder.Name = "KiAuraFX_" .. char.Name
	folder.Parent = workspace
	local emitters = {} -- {e, rate, base = NumberSequence del tamaño (nil = no crece)}

	local function box(size, cf)
		local p = Instance.new("Part")
		p.Size, p.Transparency = size, 1
		p.CanCollide, p.CanQuery, p.CanTouch, p.Massless, p.CastShadow = false, false, false, true, false
		p.CFrame = root.CFrame * cf
		local w = Instance.new("WeldConstraint")
		w.Part0, w.Part1 = root, p
		w.Parent = p
		p.Parent = folder
		return p
	end
	local function emitter(part, name, rate, props, grows)
		props.Rate = rate * mult
		local e = Utils.addParticles(part, props)
		e.Name = name
		table.insert(emitters, {e = e, rate = rate * mult, base = grows and e.Size or nil})
		return e
	end

	-- 1. Llamas, de atrás hacia delante: borde oscuro, cuerpo de color, punta y núcleo claro
	local aura2d
	if withFlames then
		aura2d = Aura2D.nueva(root, color, 1, folder)
		aura2d.escala = 0.5
		local h, s = color:ToHSV()
		local deep = Color3.fromHSV((h + 0.06) % 1, math.min(s + 0.3, 1), 1)
		if h < 0.08 or h > 0.92 then deep = Color3.fromRGB(200, 0, 20) end -- kaioken: el borde sigue rojo
		local pale = color:Lerp(CFG.WHITE, 0.8)
		local function flame(name, x, y, z, tilt, size, o)
			emitter(box(size, CFrame.new(x, y, z) * CFrame.Angles(0, 0, tilt)), name, o.rate, {
				Texture = ATLAS, FlipbookLayout = Enum.ParticleFlipbookLayout.Grid2x2, FlipbookMode = Enum.ParticleFlipbookMode.Random,
				Shape = Enum.ParticleEmitterShape.Box, ShapeStyle = Enum.ParticleEmitterShapeStyle.Volume,
				EmissionDirection = Enum.NormalId.Top, Orientation = Enum.ParticleOrientation.VelocityParallel,
				Rotation = NumberRange.new(-90), Lifetime = NumberRange.new(o.l0, o.l1), Speed = NumberRange.new(o.s0, o.s1),
				SpreadAngle = Vector2.new(6, 6), Acceleration = Vector3.new(0, 5, 0), Drag = 0.6,
				Size = NSQ(0, o.z * 0.55, 0.4, o.z, 1, o.z * 0.15), Transparency = NSQ(0, 1, 0.15, o.t, 0.6, o.t + 0.15, 1, 1),
				Color = o.c, LightEmission = 0.25, LightInfluence = 0.1, LockedToPart = true, ZOffset = o.zo,
			}, true)
		end
		local rim  = {rate = 7, l0 = 0.6, l1 = 0.95, s0 = 7, s1 = 11, z = 7.4, t = 0.4, c = CSQ(0, deep, 1, color), zo = -4}
		local body = {rate = 7, l0 = 0.45, l1 = 0.8, s0 = 7, s1 = 11, z = 5.8, t = 0.5, c = CSQ(0, color, 1, pale), zo = -3}
		flame("Core", 0, -0.8, 0.5, 0, Vector3.new(1.8, 2.6, 1), {rate = 5, l0 = 0.35, l1 = 0.6, s0 = 7, s1 = 10, z = 3.8, t = 0.6, c = ColorSequence.new(pale), zo = -2})
		flame("Feet", 0, -2.6, -0.3, 0, Vector3.new(3.4, 0.4, 2.4), {rate = 14, l0 = 0.25, l1 = 0.45, s0 = 5, s1 = 9, z = 2.2, t = 0.45, c = CSQ(0, color, 1, pale), zo = 1})
	end

	-- 2. Energía del entorno que entra hacia el cuerpo
	emitter(box(Vector3.new(17, 17, 17), CFrame.new()), "Absorb", 46, {
		Texture = SPARK, Color = CSQ(0, color, 1, CFG.WHITE), Size = NSQ(0, 0, 0.3, 0.55, 1, 0.15), Transparency = NSQ(0, 1, 0.25, 0.1, 0.85, 0.1, 1, 1),
		Lifetime = NumberRange.new(0.45, 0.6), Speed = NumberRange.new(12, 15), Shape = Enum.ParticleEmitterShape.Sphere,
		ShapeStyle = Enum.ParticleEmitterShapeStyle.Surface, ShapeInOut = Enum.ParticleEmitterShapeInOut.Inward,
		Orientation = Enum.ParticleOrientation.VelocityParallel, Squash = NSQ(0, -2.6, 1, -2.6), LockedToPart = true,
	})
	-- 3. Viento: polvo que sale barriendo el suelo
	local wind = emitter(box(Vector3.new(4, 0.2, 4), CFrame.new(0, -2.8, 0)), "Wind", 26, {
		Texture = SMOKE, Color = ColorSequence.new(Color3.fromRGB(215, 220, 230)), Size = NSQ(0, 0.8, 1, 3.4), Transparency = NSQ(0, 0.72, 0.5, 0.85, 1, 1),
		Lifetime = NumberRange.new(0.5, 0.8), Speed = NumberRange.new(14, 24), Drag = 2, Shape = Enum.ParticleEmitterShape.Disc,
		ShapeStyle = Enum.ParticleEmitterShapeStyle.Surface, ShapeInOut = Enum.ParticleEmitterShapeInOut.Outward, SpreadAngle = Vector2.new(0, 5),
		Rotation = NumberRange.new(0, 360), LightEmission = 0.1, LightInfluence = 1,
	})
	-- 4. Rayos finos pegados al cuerpo
	if CFG.BOLT_TEXTURE and CFG.BOLT_TEXTURE ~= "" then
		emitter(box(Vector3.new(3.2, 5, 3.2), CFrame.new()), "Arcs", 7, {
			Texture = CFG.BOLT_TEXTURE, Color = ColorSequence.new(color:Lerp(CFG.WHITE, 0.6)), Size = NSQ(0, 1.4, 1, 2.6),
			Transparency = NSQ(0, 0, 0.4, 0.5, 0.6, 0.05, 1, 1), Lifetime = NumberRange.new(0.08, 0.18), Speed = NumberRange.new(0),
			Rotation = NumberRange.new(0, 360), LockedToPart = true, Shape = Enum.ParticleEmitterShape.Box,
			ShapeStyle = Enum.ParticleEmitterShapeStyle.Surface, ZOffset = 1,
		})
	end

	local light = Instance.new("PointLight")
	light.Name, light.Color, light.Range, light.Brightness = "KiAuraLightFX", color, 20, 0
	light.Parent = root
	local hum = Instance.new("Sound")
	hum.Name, hum.SoundId, hum.Looped, hum.Volume, hum.PlaybackSpeed, hum.RollOffMaxDistance = "KiChargeLoop", HUM, true, 0, 0.9, 120
	hum.Parent = root
	hum:Play()

	-- burbuja que estalla hacia fuera
	local function shock(r, t)
		local b = Utils.newBall(1, color, 0, root.Position, folder)
		b.Material = Enum.Material.ForceField
		b.CanQuery, b.CanTouch = false, false
		TW(b, {Size = Vector3.one * r * 2}, t, ES.Quart, ED.Out)
		TW(b, {Transparency = 1}, t, ES.Quad, ED.In)
		Debris:AddItem(b, t + 0.1)
	end
	local vivo = true
	task.delay(0.33, function() -- justo cuando el cuerpo se abre de golpe
		if not vivo then return end
		shock(8, 0.45)
		if aura2d then aura2d.pulso(2.2) end
	end)

	local alive, t0, k, lastK, full, conn = true, os.clock(), 0.4, 0, false, nil
	local function cleanup()
		if not alive then return end
		alive, vivo = false, false
		conn:Disconnect()
		for _, r in ipairs(emitters) do r.e.Enabled = false end
		if aura2d then aura2d.apagar() end
		TW(light, {Brightness = 0}, 0.35)
		TW(hum, {Volume = 0}, 0.35)
		Debris:AddItem(light, 0.5)
		Debris:AddItem(hum, 0.5)
		Debris:AddItem(folder, 1.2) -- la llama más larga vive 0.95 s
	end
	conn = RunService.Heartbeat:Connect(function(dt)
		if not char.Parent or not root.Parent then cleanup() return end
		local el = os.clock() - t0
		local nowFull = plr ~= nil and (plr:GetAttribute("Ki") or 0) >= (plr:GetAttribute("KiMax") or CFG.KI_MAX) - 0.5
		if nowFull and not full and el > 0.3 then
			task.delay(0.2, function() -- con el grito
				if not alive then return end
				shock(13, 0.55)
				if aura2d then aura2d.pulso(3) end
				if char == Players.LocalPlayer.Character then Camera.Shake(0.3, 0.3, 1.2) end
			end)
		end
		full = nowFull
		local want = 0.5 + 0.5 * math.clamp(el / GROW, 0, 1) + (full and 0.2 or 0)
		k += (want - k) * (1 - math.exp(-6 * dt))
		if aura2d then aura2d.escala, aura2d.ritmo = 0.55 + 0.5 * k, 0.9 + 0.5 * k end
		if math.abs(k - lastK) > 0.03 then
			lastK = k
			for _, r in ipairs(emitters) do
				if r.base then
					local kps = {}
					for i, kp in ipairs(r.base.Keypoints) do kps[i] = NumberSequenceKeypoint.new(kp.Time, kp.Value * k) end
					r.e.Size = NumberSequence.new(kps)
				end
				r.e.Rate = r.rate * k
			end
			hum.Volume, hum.PlaybackSpeed = 0.45 * k, 0.8 + 0.35 * k
		end
		wind.Enabled = not char:GetAttribute("Flying")
		light.Brightness = (1.1 + 0.5 * math.sin(el * 13) + 0.3 * math.noise(el * 9, 2, 0)) * k * (1 + 0.8 * (game:GetService("Lighting"):GetAttribute("Noche") or 0))
	end)
	return cleanup
end

return KiAura
