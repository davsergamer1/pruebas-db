--[[
====================================================
Kamehameha / Beam.lua  (ModuleScript)
====================================================
El haz de Kamehameha. El rayo en sí lo dibuja Epico.rayo (corazón blanco, cuerpo de color con el borde encendido y halo);
aquí se junta con lo demás: tubo macizo para que tenga volumen visto desde atrás, cabeza redonda, manos, suelo e impacto.
]]

local RunService = game:GetService("RunService")
local Workspace   = game:GetService("Workspace")

local Utils = require(script.Parent.Utils)
local VFX   = require(script.Parent.VFX)
local Extras = require(script.Parent.Extras)
local CFG   = require(script.Parent.Config)
local Epico = require(script.Parent.Epico)

local newPart, newBall, addLight, addParticles, createBeamObject, CSQ, NSQ, TW, ES, ED =
	Utils.newPart, Utils.newBall, Utils.addLight, Utils.addParticles, Utils.createBeamObject,
	Utils.CSQ, Utils.NSQ, Utils.TW, Utils.ES, Utils.ED

local Beam = {}

function Beam.Play(origin, hitPos, onHit, character, power)
	local CFG = Utils.kiFor(character)
	power = power or 1
	local DUR = CFG.beamDuration(power)       -- los disparos flojos duran menos...
	local esc = character and character:GetAttribute("KiEscala") or 1 -- gigantes: haz gigante
	local WM  = (0.55 + 0.45 * power) * esc   -- ...y son más delgados
	Extras.setPower((WM - 0.55) / 0.45)
	local folder = Instance.new("Folder")
	folder.Name  = "KiBeam"
	Utils.passKi(character, folder)
	folder.Parent = Workspace

	local mult = CFG.LOW_END and 0.35 or 1.0
	-- El haz nace en el punto medio de las dos manos (donde estaba la esfera)
	local base = origin
	if character then base = Utils.getHandPos(character) end
	local direction = (hitPos - base).Unit
	local handPos = base + direction * 1.4

	-- Aura corporal envolvente durante el disparo
	if character and CFG.BODY_AURA_SPHERE_ENABLED then
		VFX.spawnBodyAuraSphere(folder, character, DUR)
	end

	-- Onda expansiva terrestre al momento del lanzamiento
	VFX.spawnShockwaveWave(folder, handPos)

	-- Estallido de lanzamiento: anillos hacia adelante, onda de aire,
	-- grietas en el suelo y cabeza de energía que viaja con el haz
	Extras.launchBurst(folder, handPos, direction)
	Extras.groundCracks(folder, Vector3.new(origin.X, origin.Y - 2.8, origin.Z), 6 + 4 * power, 14)
	Extras.beamHead(folder, handPos, hitPos, 0.28, DUR, 1.4 * WM)
	Extras.beamSparks(folder, handPos, hitPos, DUR)
	-- Volumen real del haz: tubo 3D sólido + bandas que viajan + hilos ondulantes
	Extras.beamTube(folder, handPos, hitPos, DUR)
	Epico.rayo(folder, handPos, hitPos, DUR, CFG.BLUE, 8.5 * WM)
	-- Surco de polvo y rocas siguiendo el avance del haz por el suelo
	Extras.beamGroundTrail(folder, handPos, hitPos, 0.28, {folder, character})
	-- Resplandor en mano y punta + destrucción continua donde pega el haz
	Extras.beamFlares(folder, handPos, hitPos, DUR)
	Extras.skidDust(folder, base, -direction, {folder, character})
	Extras.beamImpactLoop(folder, hitPos, DUR)

	-- Soporte para Mesh 3D personalizado desde Blender (si está activo)
	if CFG.USE_CUSTOM_MESH and CFG.CUSTOM_MESH_ID ~= "" then
		local beamDist = (hitPos - handPos).Magnitude
		local meshPart = newPart(Vector3.new(CFG.BEAM_RADIUS * 2, CFG.BEAM_RADIUS * 2, beamDist), CFG.WHITE, 0, handPos, folder)
		meshPart.Material = Enum.Material.Neon
		meshPart.CFrame = CFrame.lookAt(handPos, hitPos) * CFrame.new(0, 0, -beamDist * 0.5)

		local specMesh = Instance.new("SpecialMesh")
		specMesh.MeshType = Enum.MeshType.FileMesh
		specMesh.MeshId = CFG.CUSTOM_MESH_ID
		specMesh.Scale = Vector3.new(CFG.BEAM_RADIUS, CFG.BEAM_RADIUS, beamDist)
		specMesh.Parent = meshPart
	end

	local partOrigin = newPart(Vector3.new(0.5,0.5,0.5), CFG.WHITE, 1, handPos, folder)
	partOrigin.CFrame = CFrame.lookAt(handPos, hitPos)

	-- ── Ráfaga 3D de Plasma en movimiento a lo largo del haz (Volumen 3D) ──
	local streamEmitter = addParticles(partOrigin, {
		Color        = CSQ(0,CFG.WHITE, 0.25,CFG.CYAN, 0.70,CFG.BLUE, 1,CFG.BLUE2),
		Size         = NSQ(0,0.6, 0.3,1.2, 0.8,0.8, 1,0),
		Squash       = NSQ(0,-2.5, 1,-2),
		Transparency = NSQ(0,0.25, 0.3,0.45, 0.8,0.7, 1,1),
		Lifetime     = NumberRange.new(0.3, 0.55),
		Rate         = 140 * mult,
		Speed        = NumberRange.new(120, 180),
		SpreadAngle  = Vector2.new(3, 3),
		LightEmission= 0.6,
		Orientation  = Enum.ParticleOrientation.VelocityParallel,
		EmissionDirection = Enum.NormalId.Front, -- a lo largo del haz (antes salía de costado)
		Texture      = Utils.GLOW or "rbxasset://textures/particles/sparkles_main.dds",
	})

	-- Muzzle flash en las manos (Luz controlada para no quemar al personaje)
	local muzzleCore = newBall(1.0 * esc, CFG.WHITE, 1, handPos, folder)
	local muzzleGlow = newBall(1.8 * esc, CFG.CYAN, 1, handPos, folder)
	local bulbo = Utils.energyOrb(muzzleCore, CFG.BLUE, CFG.CYAN) -- la esfera de la carga sigue en las manos y de ella sale el rayo
	bulbo.resize(4.4 * WM)
	-- llamarada que se abre alrededor de las manos
	local boca = newPart(Vector3.new(0.3, 0.3, 0.3), CFG.WHITE, 1, handPos, folder)
	boca.CFrame = CFrame.lookAt(handPos, hitPos)
	local llamas = Utils.kiFlames(boca, CFG.BLUE, 3.4 * WM, 0.24, 30, 26 * mult, 38, -1)
	task.delay(DUR - 0.45, function() if llamas.Parent then llamas.Enabled = false end end)
	addLight(muzzleCore, 1.2, 12, CFG.GLOW)
	VFX.spawnFlareBurst(folder, handPos, 2.6 * esc * (CFG.FLARE_SCALE or 1), 0.4, CFG.CYAN)
	addParticles(muzzleCore, {
		Color        = CSQ(0,CFG.WHITE, 0.3,CFG.CYAN, 0.7,CFG.BLUE, 1,CFG.BLUE2),
		Size         = NSQ(0,0.9, 0.3,0.5, 0.7,0.25, 1,0),
		Transparency = NSQ(0,0.05, 0.5,0.3, 1,1),
		Lifetime     = NumberRange.new(0.18, 0.50),
		Rate         = 85 * mult,
		Speed        = NumberRange.new(6, 22),
		SpreadAngle  = Vector2.new(75, 75),
		LightEmission= 0.6,
	})

	local midPos   = origin + direction * ((hitPos-origin).Magnitude * 0.5)
	local midLight = newPart(Vector3.new(0.5,0.5,0.5), CFG.CYAN, 1, midPos, folder)
	addLight(midLight, 1.4, 34, CFG.GLOW)

	-- Punto de impacto anticipado con luz y partículas
	local impPart = newBall(CFG.BEAM_RADIUS * 0.6, CFG.WHITE, 0.4, hitPos, folder)
	addLight(impPart, 1.8, 24, CFG.GLOW)
	addParticles(impPart, {
		Color        = CSQ(0,CFG.WHITE, 0.4,CFG.CYAN, 1,CFG.BLUE),
		Size         = NSQ(0,1.2, 0.4,0.6, 1,0),
		Transparency = NSQ(0,0.1, 0.5,0.4, 1,1),
		Lifetime     = NumberRange.new(0.2, 0.6),
		Rate         = 60 * mult,
		Speed        = NumberRange.new(8, 25),
		SpreadAngle  = Vector2.new(0, 360),
		LightEmission= 0.8,
	})

	-- Arcos eléctricos con textura propia en las manos y en la punta del haz
	if CFG.BOLT_TEXTURE and CFG.BOLT_TEXTURE ~= "" then
		for _, d in ipairs({{part = muzzleCore, size = 4.5, rate = 14}, {part = impPart, size = 8, rate = 18}}) do
			addParticles(d.part, {
				Texture      = CFG.BOLT_TEXTURE,
				Color        = CSQ(0,CFG.WHITE, 0.4,CFG.CYAN, 1,CFG.BLUE),
				Size         = NSQ(0,d.size, 1,d.size * 0.6),
				Transparency = NSQ(0,0, 0.6,0.2, 1,1),
				Lifetime     = NumberRange.new(0.08, 0.18),
				Rate         = d.rate * mult,
				Speed        = NumberRange.new(0, 1),
				Rotation     = NumberRange.new(0, 360),
				LightEmission= 0.8,
				ZOffset      = 1,
			})
		end
	end

	-- Fase de disipación previa al impacto
	task.delay(DUR - 0.40, function()
		if muzzleCore.Parent then bulbo.fade(0.25) TW(muzzleCore, {Transparency=1, Size=Vector3.new(0.01,0.01,0.01)}, 0.2) end
		if muzzleGlow.Parent then TW(muzzleGlow, {Transparency=1, Size=Vector3.new(0.01,0.01,0.01)}, 0.25) end
	end)

	task.delay(DUR, function()
		pcall(function() folder:Destroy() end)
		if onHit then task.spawn(function() onHit(hitPos) end) end
	end)

	return folder
end

return Beam
