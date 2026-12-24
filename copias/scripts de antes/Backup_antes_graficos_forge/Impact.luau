--[[
====================================================
Kamehameha / Impact.lua  (ModuleScript)
====================================================
La explosión final: flash, pilar vertical, destellos en
estrella, ondas expansivas (aros reales, no cuadrados) y
partículas de escombros. Al final le pide a Camera.lua
que sacuda un poco la pantalla.
]]

local Workspace = game:GetService("Workspace")
local Debris    = game:GetService("Debris")

local Utils  = require(script.Parent.Utils)
local VFX    = require(script.Parent.VFX)
local Camera = require(script.Parent.Camera)
local Extras = require(script.Parent.Extras)
local Players = game:GetService("Players")
local CFG    = require(script.Parent.Config)

local newPart, newBall, addLight, addParticles, CSQ, NSQ, TW, ES, ED =
	Utils.newPart, Utils.newBall, Utils.addLight, Utils.addParticles,
	Utils.CSQ, Utils.NSQ, Utils.TW, Utils.ES, Utils.ED

local Impact = {}

function Impact.Play(pos, power, radiusOverride)
	power = power or 1
	local k = CFG.impactScale(power)   -- explosión más chica si el disparo fue flojo
	local R = CFG.IMP_RADIUS * k
	if radiusOverride then -- p. ej. Genki Dama: radio propio, mucho mayor
		R = radiusOverride
		k = R / CFG.IMP_RADIUS
	end
	local kc = math.min(k, 2)  -- para cantidades (rocas, rayos, grietas): con tope por rendimiento
	local Rp = math.min(R, 60) -- para efectos de partículas: con tope
	local folder = Instance.new("Folder")
	folder.Name  = "KiImpact"
	folder.Parent = Workspace

	local mult = CFG.LOW_END and 0.32 or 1.0

	local flash = newBall(1, CFG.WHITE, 0, pos, folder)
	addLight(flash, 40, 120, CFG.WHITE)
	TW(flash, {
		Size = Vector3.new(R*5, R*5, R*5),
		Transparency = 1,
	}, 0.18, ES.Exponential, ED.Out)
	Debris:AddItem(flash, 0.25)

	if CFG.ENERGY_DOME_ENABLED then
		VFX.spawnEnergyDome(folder, pos, (CFG.DOME_MAX_RADIUS and CFG.DOME_MAX_RADIUS * k or R * 1.3), 0.9, CFG.CYAN)
	end
	VFX.spawnFlareBurst(folder, pos, R * 2, 0.5, CFG.WHITE)

	-- Extras v2: humo en hongo, escombros, grietas y rayos
	Extras.smokeCloud(folder, pos, Rp * 0.6)
	if k > 0.5 then Extras.lightPillar(folder, pos, kc) end
	Extras.dustRing(folder, pos, Rp)
	Extras.embers(folder, pos, Rp)
	Extras.debris(folder, pos, math.max(8, math.floor(34 * kc)), 45 + 40 * kc)
	Extras.groundCracks(folder, pos, R * 1.6, math.floor(10 + 12 * kc))
	Extras.lightningBolts(folder, pos, math.floor(4 + 9 * kc), R * 1.2)

	-- Flash de pantalla si el jugador está cerca de la explosión
	do
		local ch = Players.LocalPlayer and Players.LocalPlayer.Character
		local hrp = ch and ch:FindFirstChild("HumanoidRootPart")
		if hrp then
			local d = (hrp.Position - pos).Magnitude
			if d < 140 then
				Extras.screenFlash(CFG.WHITE, math.clamp(1 - d / 140, 0.15, 0.85), 0.04, 0.55)
			end
		end
	end

	task.delay(0.06, function()
		if not folder.Parent then return end
		local oval = newPart(Vector3.new(R*0.5, R*5, R*0.3), CFG.WHITE, 0.03, pos, folder)
		addLight(oval, 24, 90, CFG.GLOW)
		TW(oval, { Size = Vector3.new(R, R*10, R*0.65) }, 0.13, ES.Exponential, ED.Out)

		local ovalC = newPart(Vector3.new(R*1.5, R*11, R), CFG.CYAN, 0.45, pos, folder)

		task.delay(0.32, function()
			TW(oval,  {Transparency=1, Size=Vector3.new(0.1,0.1,0.1)}, 0.35, ES.Sine)
			TW(ovalC, {Transparency=1, Size=Vector3.new(0.1,0.1,0.1)}, 0.45, ES.Sine)
		end)
		Debris:AddItem(oval,  0.90)
		Debris:AddItem(ovalC, 1.00)

		for i = 1, 8 do
			local ang  = (i/8) * math.pi * 2
			local main = (i%2==0)
			local L    = main and R*3.5 or R*2.0
			local W    = main and 0.45 or 0.28
			local sp   = newPart(Vector3.new(W, W, L*0.07), CFG.WHITE, 0.03, nil, folder)
			sp.CFrame  = CFrame.new(pos) * CFrame.Angles(0, ang, math.pi/2)
			TW(sp, {Size=Vector3.new(W*0.4, W*0.4, L), Transparency=0.10}, 0.11, ES.Exponential, ED.Out)
			task.delay(0.28, function()
				TW(sp, {Transparency=1, Size=Vector3.new(0.01,0.01,0.01)}, 0.30)
			end)
			Debris:AddItem(sp, 0.70)
		end
	end)

	-- Ondas expansivas: aros reales que crecen (antes eran Parts
	-- cuadradas planas — el mismo bug que en el haz).
	local swDefs = {
		{0.18, CFG.WHITE, R*2.2, 0.50},
		{0.32, CFG.CYAN,  R*3.0, 0.62},
		{0.48, CFG.BLUE,  R*3.8, 0.78},
	}
	for i = 1, (CFG.LOW_END and 2 or 3) do
		local d = swDefs[i]
		VFX.spawnExpandingRing(folder, pos, Vector3.new(0,1,0), d[1], d[3], d[4], d[2])
	end

	task.delay(0.07, function()
		if not folder.Parent then return end
		local ep = newBall(1, CFG.WHITE, 1, pos, folder)

		local e1 = addParticles(ep, {
			Color        = CSQ(0,CFG.WHITE, 0.18,CFG.CYAN, 0.55,CFG.BLUE, 1,CFG.BLUE2),
			Size         = NSQ(0,2.2, 0.2,1.2, 0.65,0.6, 1,0),
			Transparency = NSQ(0,0, 0.35,0.12, 0.8,0.5, 1,1),
			Lifetime     = NumberRange.new(0.6, 1.9),
			Rate=0, Speed=NumberRange.new(25, 65),
			SpreadAngle  = Vector2.new(0, 180),
			LightEmission= 1,
			RotSpeed     = NumberRange.new(-220, 220),
		})
		e1:Emit(math.floor(180 * mult * (0.5 + 0.5 * kc)))

		local e2 = addParticles(ep, {
			Color        = CSQ(0,CFG.WHITE, 0.45,CFG.CYAN, 1,CFG.BLUE),
			Size         = NSQ(0,0.45, 0.25,0.22, 1,0),
			Transparency = NSQ(0,0, 0.3,0.15, 1,1),
			Lifetime     = NumberRange.new(0.28, 0.95),
			Rate=0, Speed=NumberRange.new(40, 100),
			SpreadAngle  = Vector2.new(0, 180),
			LightEmission= 1,
		})
		e2:Emit(math.floor(280 * mult * (0.5 + 0.5 * kc)))

		Debris:AddItem(ep, 3.0)
	end)

	-- ── Marca de cráter temporal ─────────────────────────────────────
	-- Un disco oscuro achatado en el piso (Cylinder = círculo real, no
	-- cuadrado) que se desvanece solo después de unos segundos. No es
	-- permanente para no ensuciar el mapa.
	task.delay(0.15, function()
		if not folder.Parent then return end
		local crater = Instance.new("Part")
		crater.Shape = Enum.PartType.Cylinder
		crater.Size = Vector3.new(0.15, 0.1, 0.1)
		crater.Orientation = Vector3.new(0, 0, 90)
		crater.Color = Color3.new(0.05, 0.05, 0.06)
		crater.Material = Enum.Material.Slate
		crater.Transparency = 0.35
		crater.Anchored = true
		crater.CanCollide = false
		crater.CastShadow = false
		crater.Position = pos - Vector3.new(0, R*0.05, 0)
		crater.Parent = folder
		TW(crater, {Size = Vector3.new(0.15, R*2.2, R*2.2)}, 0.35, ES.Exponential, ED.Out)
		task.delay(2.2, function()
			TW(crater, {Transparency = 1}, 1.2, ES.Sine, ED.Out)
		end)
		Debris:AddItem(crater, 3.6)
	end)

	-- ── Explosiones secundarias ───────────────────────────────────────
	-- 3-4 estallidos más chicos alrededor del punto principal, con
	-- delay random, para que se sienta "cadena de explosiones" en vez
	-- de un solo golpe seco.
	local numSecondary = CFG.LOW_END and 2 or math.floor(2 + 4 * kc)
	for i = 1, numSecondary do
		task.delay(0.10 + math.random() * 0.35, function()
			if not folder.Parent then return end
			local ang = math.random() * math.pi * 2
			local dist = R * (0.3 + math.random() * 0.6)
			local subPos = pos + Vector3.new(math.cos(ang)*dist, math.random()*R*0.3, math.sin(ang)*dist)

			local subFlash = newBall(0.3, CFG.WHITE, 0.1, subPos, folder)
			addLight(subFlash, 14, 30, CFG.GLOW)
			TW(subFlash, {
				Size = Vector3.new(R*1.1, R*1.1, R*1.1),
				Transparency = 1,
			}, 0.16, ES.Exponential, ED.Out)
			Debris:AddItem(subFlash, 0.25)

			local subP = addParticles(subFlash, {
				Color        = CSQ(0,CFG.WHITE, 0.5,CFG.CYAN, 1,CFG.BLUE),
				Size         = NSQ(0,0.7, 0.5,0.35, 1,0),
				Transparency = NSQ(0,0.1, 0.6,0.4, 1,1),
				Lifetime     = NumberRange.new(0.25, 0.6),
				Rate = 0, Speed = NumberRange.new(6, 18),
				SpreadAngle  = Vector2.new(0, 180),
				LightEmission= 1,
			})
			subP:Emit(math.floor(24 * (CFG.LOW_END and 0.4 or 1)))
		end)
	end

	Debris:AddItem(folder, 6.5)

	Camera.ImpactShake(pos, math.min(k, 2.2), math.max(140, R * 3))
end

return Impact