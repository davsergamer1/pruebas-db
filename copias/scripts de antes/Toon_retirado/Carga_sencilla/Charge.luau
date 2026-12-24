--[[
====================================================
Kamehameha / Charge.lua  (ModuleScript)
====================================================
Carga del Kamehameha, sencilla a propósito (así la pidió): una esfera pequeña entre las palmas
y cinco rayos de luz rectos que giran, crecen y aceleran con la carga. Nada más: ni piedras, ni grietas,
ni aros, ni destellos de pantalla, ni oscurecer la escena.
]]

local RunService = game:GetService("RunService")
local Workspace   = game:GetService("Workspace")

local Utils = require(script.Parent.Utils)
local VFX   = require(script.Parent.VFX)
local SpecialFX = require(script.Parent.SpecialFX)
local CFG   = require(script.Parent.Config)

local newPart, newBall, addLight, addParticles, CSQ, NSQ, getHandPos =
	Utils.newPart, Utils.newBall, Utils.addLight, Utils.addParticles,
	Utils.CSQ, Utils.NSQ, Utils.getHandPos

-- La bola vive en el cuenco de las palmas: un poco más allá de las muñecas, siempre pegada a las dos manos
local function centro(character)
	local p = getHandPos(character)
	local a, b = character:FindFirstChild("Right Arm"), character:FindFirstChild("Left Arm")
	if not (a and b and character:FindFirstChild("CuerpoRightArm")) then return p end
	local d = -(a.CFrame.UpVector + b.CFrame.UpVector)
	return d.Magnitude > 0.1 and p + d.Unit * a.Size.Y * 0.08 or p
end

-- Los rayos de luz de Goku al cargar: cinco haces rectos, largos y finos, casi blancos con el borde azul,
-- que salen disparados de la esfera uno tras otro y giran juntos. Al disparar se meten de golpe en la esfera.
-- Giran de cara a la cámara para leerse desde cualquier lado.
local function rayosGiratorios(folder, CFG, esc)
	local ancla = newPart(Vector3.one * 0.1, CFG.CYAN, 1, Vector3.zero, folder)
	ancla.CanQuery, ancla.CanTouch = false, false
	local centroA = Instance.new("Attachment")
	centroA.Parent = ancla
	local function haz(punta, textura, color, tr, emision, z)
		local b = Instance.new("Beam")
		b.Attachment0, b.Attachment1 = centroA, punta
		b.Texture, b.TextureMode, b.TextureSpeed = textura, Enum.TextureMode.Stretch, 0
		b.Color, b.Transparency = color, tr
		b.LightEmission, b.LightInfluence, b.Brightness, b.ZOffset = emision, 0, 1.5, z
		b.FaceCamera, b.Segments, b.Width0, b.Width1 = true, 10, 0, 0
		b.Parent = folder
		return b
	end
	local claro = CFG.CYAN:Lerp(CFG.WHITE, 0.82)
	-- ángulos desiguales, como en el anime: nunca una estrella perfecta
	local lista = {}
	for i, grados in ipairs({28, 112, 174, 226, 317}) do
		local punta = Instance.new("Attachment")
		punta.Parent = ancla
		lista[i] = {
			punta = punta, ang = math.rad(grados + math.random(-9, 9)), fondo = (math.random() - 0.5) * 0.6,
			nace = 0.03 + ((i * 2) % 5) * 0.03, ancho = 0.8 + math.random() * 0.4, s = i * 7.3,
			brillo = haz(punta, CFG.TEX.COLUMN, ColorSequence.new(CFG.CYAN, CFG.BLUE), NSQ(0, 0.35, 0.6, 0.5, 1, 1), 1, 0),
			nucleo = haz(punta, "", ColorSequence.new(CFG.WHITE, claro), NSQ(0, 0, 0.8, 0.08, 1, 1), 0.6, 0.1),
		}
	end
	local giro = math.random() * 6
	local function mover(pos, t, kick, el, dt)
		giro += dt * (0.9 + 1.9 * t + 1.6 * kick) -- cada vez más rápido, con un empujón en cada sílaba
		local cam = Workspace.CurrentCamera
		local mira = cam and cam.CFrame.Position or pos + Vector3.zAxis
		if (mira - pos).Magnitude > 0.5 then ancla.CFrame = CFrame.lookAt(pos, mira) * CFrame.Angles(0, 0, giro) end
		for _, r in ipairs(lista) do
			local sale = math.clamp((t - r.nace) / 0.04, 0, 1)
			sale = 1 - (1 - sale) ^ 3
			local tiembla = 1 + 0.16 * math.noise(el * 11, r.s) + 0.3 * kick
			r.punta.Position = Vector3.new(math.cos(r.ang), math.sin(r.ang), r.fondo).Unit * (24 + 26 * t) * sale * esc
			local w = (0.4 + 0.75 * t) * r.ancho * tiembla * sale * esc
			r.nucleo.Width0, r.nucleo.Width1 = w * 0.16, w
			r.brillo.Width0, r.brillo.Width1 = w * 1, w * 3.6
		end
	end
	local function cerrar()
		-- se meten en la esfera justo antes del golpe de los brazos
		local ES, ED = Enum.EasingStyle.Quad, Enum.EasingDirection.In
		for _, r in ipairs(lista) do
			Utils.TW(r.punta, {Position = r.punta.Position * 0.02}, 0.14, ES, ED)
			for _, b in ipairs({r.nucleo, r.brillo}) do Utils.TW(b, {Width0 = b.Width1 * 0.6, Width1 = 0}, 0.14, ES, ED) end
		end
	end
	return mover, cerrar
end

local Charge = {}

-- Sílabas KA - ME - HA - ME: pulsos de energía en estos puntos de la carga (0..1).
-- (El "HAAA!" final es el disparo.)
local BEATS = CFG.CHARGE_BEATS or {0.12, 0.34, 0.56, 0.78} -- momentos (0-1 de la carga) de KA, ME, HA, ME
local onBeatHook
function Charge.SetBeatHandler(fn) onBeatHook = fn end
local onMaxHook
function Charge.SetMaxHandler(fn) onMaxHook = fn end
local onTierHook
function Charge.SetTierHandler(fn) onTierHook = fn end -- fn(character, nivel 1..3) al pasar 25 / 50 / 75 %

function Charge.Play(character, onFinish)
	local CFG = Utils.kiFor(character)
	local root = character:FindFirstChild("HumanoidRootPart")
	if not root then return end
	local esc = character:GetAttribute("KiEscala") or 1 -- los gigantes lanzan ki gigante

	local folder = Instance.new("Folder")
	folder.Name  = "KiCharge"
	Utils.passKi(character, folder)
	folder.Parent = Workspace

	local p0   = centro(character)

	-- ── Esfera de Ki Multicapa ──
	local orb         = newBall(0.05, CFG.WHITE, 1, p0, folder)    -- Núcleo brillante
	local innerPlasma = newBall(0.07, CFG.CYAN,  1, p0, folder)  -- Plasma interno
	local halo        = newBall(0.10, CFG.BLUE,  1, p0, folder)  -- Halo medio
	local halo2       = newBall(0.16, CFG.GLOW,  1, p0, folder)  -- Resplandor externo
	local orbFx       = Utils.energyOrb(orb, CFG.BLUE, CFG.CYAN:Lerp(CFG.WHITE, 0.4)) -- lo que se ve: la esfera dibujada
	local orbL        = addLight(orb, 0, 10, CFG.GLOW)

	-- Destello suave interno que gira (le da volumen a la esfera)
	local coreFlare = addParticles(orb, {
		Color        = CSQ(0,CFG.WHITE, 0.5,CFG.CYAN, 1,CFG.BLUE),
		Size         = NSQ(0,1, 1,1),
		Transparency = NSQ(0,0.55, 0.5,0.7, 1,1),
		Lifetime     = NumberRange.new(0.25, 0.25),
		Rate         = 14,
		Speed        = NumberRange.new(0, 0),
		LightEmission= 1,
		Texture      = Utils.GLOW or "rbxasset://textures/particles/sparkles_main.dds",
	})

	-- Energía que hierve alrededor de la esfera y destellos de estrella (dibujados)
	local skin = SpecialFX.orbSkin(orb, Color3.fromRGB(70, 190, 255), Color3.fromRGB(30, 110, 255))

	local girarRayos, cerrarRayos = rayosGiratorios(folder, CFG, esc)

	local t0   = tick()
	local done = false
	local kick, beatIdx, tierIdx = 0, 1, 1
	local conn

	local lastPos, lastOrbR = centro(character), 0.1
	local maxReached = false

	-- Cierra la carga (disparo): los rayos se meten en la esfera y se apaga el núcleo.
	-- Se llama sola al llegar al 100% de "carga completa" no: ahora la llama Main
	-- cuando el servidor confirma el disparo (a cualquier nivel de carga).
	local finish
	finish = function()
		if done then return end
		done = true
		if conn then conn:Disconnect() end
		local pos, orbR = lastPos, lastOrbR
		cerrarRayos()
		VFX.spawnFlareBurst(folder, pos, orbR * 5.0, 0.3, CFG.WHITE)
		-- A los 0.25 s se apaga la esfera; la carpeta la destruye Main
		task.delay(0.25, function()
			if not folder.Parent then return end
			orbFx.fade(0.12)
			for _, d in ipairs(folder:GetDescendants()) do
				if d:IsA("PointLight") or d:IsA("Trail") or d:IsA("ParticleEmitter") or d:IsA("Beam") then
					d.Enabled = false
				end
			end
		end)
		if onFinish then task.spawn(function() onFinish(folder, pos) end) end
	end

	conn = RunService.Heartbeat:Connect(function(dt)
		if done then return end
		if not character.Parent then
			done = true; conn:Disconnect(); pcall(function() folder:Destroy() end)
			return
		end
		local el = tick() - t0
		local t  = math.min(el / CFG.CHARGE_TIME, 1)
		local tp = t ^ 0.65

		local pos = centro(character)

		-- Cambio de nivel de potencia (25 / 50 / 75 %)
		if tierIdx <= 3 and t >= tierIdx * 0.25 then
			local ti = tierIdx
			tierIdx = tierIdx + 1
			if onTierHook then task.spawn(onTierHook, character, ti) end
		end

		-- Pulso de sílaba: la esfera y los rayos dan un golpe
		if beatIdx <= #BEATS and t >= BEATS[beatIdx] then
			local bi = beatIdx
			beatIdx = beatIdx + 1
			kick = 1
			if onBeatHook then task.spawn(onBeatHook, character, bi) end
		end
		kick = math.max(0, kick - dt * 3.5)

		-- Respiración orgánica multicapa con math.noise
		local pMg = 0.12 + t * 0.12
		local n1  = math.noise(el * 3.4, 0.0, 0.0)
		local n2  = math.noise(el * 7.5, 5.5, 0.0) * 0.5
		local pls = (n1 + n2) * pMg * t
		local orbR = (0.06 + (CFG.KI_RADIUS_MAX - 0.06) * tp) * (1 + pls) * esc
		orbR = orbR * (1 + 0.3 * kick)

		orb.Size         = Vector3.new(orbR*2, orbR*2, orbR*2)
		local plasR = orbR * (1.35 + math.noise(el*2.2, 20.0, 0.0)*0.12)
		local haloR = orbR * (2.10 + math.noise(el*1.7, 40.0, 0.0)*0.20)
		local halo2R= orbR * (2.70 + math.noise(el*1.2, 60.0, 0.0)*0.28)
		innerPlasma.Size = Vector3.new(plasR, plasR, plasR)
		orbFx.resize(orbR * 3.5)
		halo.Size        = Vector3.new(haloR, haloR, haloR)
		halo2.Size       = Vector3.new(halo2R, halo2R, halo2R)

		coreFlare.Size = NSQ(0, orbR*4.2, 1, orbR*5.2)
		orb.Position         = pos
		innerPlasma.Position = pos
		halo.Position        = pos
		halo2.Position       = pos

		orbL.Brightness = 0.9 + tp * 1.5 + 0.35 * math.noise(el * 9, 3.3) + 0.8 * kick
		orbL.Range      = math.min((5 + tp * 8) * esc, 60)

		skin(orbR * 1.5)
		girarRayos(pos, t, kick, el, dt)
		lastPos, lastOrbR = pos, orbR

		-- Carga al MÁXIMO: último empujón de los rayos; queda girando hasta soltar
		if t >= 1 and not maxReached then
			maxReached = true
			kick = 1.2
			if onMaxHook then task.spawn(onMaxHook, character) end
		end
	end)

	return folder, finish
end

return Charge
