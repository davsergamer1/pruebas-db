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

-- tint (opcional): color de la explosión; sin él, celeste
function Impact.Play(pos, power, radiusOverride, tint)
	local CFG = CFG
	if tint then
		CFG = setmetatable({CYAN = tint, GLOW = tint, BLUE = tint:Lerp(Color3.new(0, 0, 0), 0.15), BLUE2 = tint:Lerp(Color3.new(0, 0, 0), 0.35)}, {__index = CFG})
	end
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
	local water = Extras.overWater(pos)

	-- Si estalla encima de la cámara (te ha dado a ti), menos blanco y menos humo:
	-- de lejos se ve entera, de cerca no debe tapar al personaje. 1 = encima, 0 = lejos
	local cam = Workspace.CurrentCamera
	local near = cam and math.clamp((75 - (cam.CFrame.Position - pos).Magnitude) / 50, 0, 1) or 0

	local flash = newBall(1, CFG.WHITE, 0, pos, folder)
	addLight(flash, 12 - 8 * near, 90, CFG.WHITE)
	TW(flash, {
		Size = Vector3.one * R * (1.3 - 0.8 * near),
		Transparency = 1,
	}, 0.18, ES.Exponential, ED.Out)
	Debris:AddItem(flash, 0.25)

	if R <= 60 then
		Extras.kiDome(folder, pos, R * 1.15, CFG.CYAN, 0.6 + 0.5 * math.min(k, 1.2))
	elseif CFG.ENERGY_DOME_ENABLED then
		VFX.spawnEnergyDome(folder, pos, (CFG.DOME_MAX_RADIUS and CFG.DOME_MAX_RADIUS * k or R * 1.3), 0.9 - 0.4 * near, CFG.CYAN)
	end
	VFX.spawnFlareBurst(folder, pos, R * (R <= 60 and 0.9 or 2) * (1 - 0.6 * near), 0.5 - 0.2 * near, CFG.WHITE)

	-- Extras v2: humo en hongo, escombros, grietas y rayos
	Extras.smokeCloud(folder, pos, Rp * (0.42 - 0.25 * near), CFG.CYAN)
	if k > 0.5 and near < 0.7 then Extras.lightPillar(folder, pos, kc, tint) end
	Extras.dustRing(folder, pos, Rp)
	Extras.embers(folder, pos, Rp)
	Extras.debris(folder, pos, math.max(8, math.floor(34 * kc)), 45 + 40 * kc, tint)
	Extras.groundCracks(folder, pos, R * 1.4, math.floor(10 + 12 * kc), tint)
	Extras.lightningBolts(folder, pos, math.floor(4 + 9 * kc), R * 1.2)

	-- Flash de pantalla si el jugador está cerca de la explosión
	do
		local ch = Players.LocalPlayer and Players.LocalPlayer.Character
		local hrp = ch and ch:FindFirstChild("HumanoidRootPart")
		if hrp then
			local d = (hrp.Position - pos).Magnitude
			if d < 140 then
				Extras.screenFlash(CFG.WHITE, math.clamp(1 - d / 140, 0.15, 0.6) * (1 - 0.55 * near), 0.04, 0.55 - 0.2 * near)
			end
		end
	end

	task.delay(0.06, function()
		if not folder.Parent or water then return end
		-- tierra que salta en cono y humo que se queda flotando (antes, varillas blancas en estrella)
		local src = newPart(Vector3.new(R * 0.6, 0.4, R * 0.6), CFG.WHITE, 1, pos, folder)
		local soil = Utils.groundColor(pos)
		soil = typeof(soil) == "Color3" and soil or Color3.fromRGB(110, 92, 74)
		local jet = addParticles(src, {
			Texture = "rbxasset://textures/particles/smoke_main.dds", Color = ColorSequence.new(soil:Lerp(Color3.new(1, 1, 1), 0.15), soil),
			Size = NSQ(0, Rp * 0.1, 0.4, Rp * 0.28, 1, Rp * 0.5), Transparency = NSQ(0, 0.35, 0.5, 0.7, 1, 1), Lifetime = NumberRange.new(0.8, 1.5),
			Rate = 0, Speed = NumberRange.new(Rp * 1.2, Rp * 2.6), Drag = 2.6, Acceleration = Vector3.new(0, -26, 0), SpreadAngle = Vector2.new(34, 34),
			EmissionDirection = Enum.NormalId.Top, Rotation = NumberRange.new(0, 360), RotSpeed = NumberRange.new(-40, 40), LightEmission = 0, LightInfluence = 1,
		})
		jet:Emit(math.floor(26 * mult * (1 - 0.6 * near)))
		local haze = addParticles(src, {
			Texture = "rbxasset://textures/particles/smoke_main.dds", Color = ColorSequence.new(Color3.fromRGB(150, 142, 134)),
			Size = NSQ(0, Rp * 0.3, 1, Rp * 0.9), Transparency = NSQ(0, 1, 0.2, 0.78, 0.6, 0.86, 1, 1), Lifetime = NumberRange.new(3, 4.6),
			Rate = 0, Speed = NumberRange.new(2, 6), Drag = 1, Acceleration = Vector3.new(0.6, 1.6, 0), SpreadAngle = Vector2.new(70, 70),
			EmissionDirection = Enum.NormalId.Top, Rotation = NumberRange.new(0, 360), RotSpeed = NumberRange.new(-10, 10), LightEmission = 0, LightInfluence = 1,
		})
		haze:Emit(math.floor(12 * mult * (1 - 0.7 * near)))
		local ember = newPart(Vector3.new(0.2, 0.2, 0.2), CFG.WHITE, 1, pos + Vector3.new(0, 2, 0), folder)
		addLight(ember, 4, 40, CFG.GLOW)
		local pl = ember:FindFirstChildWhichIsA("PointLight", true)
		if pl then TW(pl, {Brightness = 0}, 2.2, ES.Quad, ED.Out) end -- el cráter se apaga despacio
	end)

	-- Ondas expansivas: aros reales que crecen (antes eran Parts
	-- cuadradas planas — el mismo bug que en el haz).
	local swDefs = {
		{0.18, CFG.WHITE, R*2.2, 0.50},
		{0.32, CFG.CYAN,  R*3.0, 0.62},
		{0.48, CFG.BLUE,  R*3.8, 0.78},
	}
	for i = 1, (water and 1 or CFG.LOW_END and 2 or 3) do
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
		e1:Emit(math.floor(70 * mult * (0.5 + 0.5 * kc)))

		local e2 = addParticles(ep, {
			Color        = CSQ(0,CFG.WHITE, 0.45,CFG.CYAN, 1,CFG.BLUE),
			Size         = NSQ(0,0.45, 0.25,0.22, 1,0),
			Transparency = NSQ(0,0, 0.3,0.15, 1,1),
			Lifetime     = NumberRange.new(0.28, 0.95),
			Rate=0, Speed=NumberRange.new(40, 100),
			SpreadAngle  = Vector2.new(0, 180),
			LightEmission= 1,
		})
		e2:Emit(math.floor(110 * mult * (0.5 + 0.5 * kc)))

		Debris:AddItem(ep, 3.0)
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

			local subFlash = newBall(0.3, CFG.WHITE, 1, subPos, folder)
			addLight(subFlash, 5, 26, CFG.GLOW)
			VFX.spawnFlareBurst(folder, subPos, math.min(R * 0.6, 18) * (1 - 0.72 * near), 0.3, CFG.CYAN)
			Debris:AddItem(subFlash, 0.8)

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