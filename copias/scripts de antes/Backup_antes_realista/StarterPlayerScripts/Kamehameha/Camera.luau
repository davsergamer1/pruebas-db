--[[
====================================================
Kamehameha / Camera.lua  (ModuleScript)
====================================================
Todo lo que le da "peso" físico a la cámara y a la
pantalla: shake, FOV kick, y post-procesado (Bloom /
ColorCorrection / SunRays / DepthOfField).

Ajustado para Dragon Ball:
- Evita el blanco quemado/cegador usando Threshold alto.
- Mantiene los colores azules y cianes vibrantes y saturados.
]]

local Players    = game:GetService("Players")
local RunService = game:GetService("RunService")
local Lighting   = game:GetService("Lighting")
local Workspace  = game:GetService("Workspace")

local Utils = require(script.Parent.Utils)
local CFG   = require(script.Parent.Config)

local ES, ED, TW = Utils.ES, Utils.ED, Utils.TW

local player = Players.LocalPlayer
local camera = Workspace.CurrentCamera

local Camera = {}

-- ════════════════════════════════════════════════
-- SHAKE / FOV
-- ════════════════════════════════════════════════
function Camera.Shake(duration, strength, freqMult)
	local t0 = tick()
	local conn
	conn = RunService.RenderStepped:Connect(function()
		local el = tick() - t0
		if el > duration then
			conn:Disconnect()
			return
		end
		local falloff = 1 - (el / duration)
		local nx = math.noise(el * 18 * (freqMult or 1), 100.0, 0.0)
		local ny = math.noise(el * 18 * (freqMult or 1), 200.0, 0.0)
		local nz = math.noise(el * 18 * (freqMult or 1), 300.0, 0.0)
		local offset = Vector3.new(nx, ny, nz) * strength * falloff
		camera.CFrame = camera.CFrame * CFrame.new(offset)
	end)
end

function Camera.FovKick(amount, duration)
	local original = camera.FieldOfView
	TW(camera, {FieldOfView = original - amount}, duration * 0.35, ES.Quad, ED.Out)
	task.delay(duration * 0.35, function()
		TW(camera, {FieldOfView = original}, duration * 0.65, ES.Quad, ED.Out)
	end)
end

local chargeGen = 0 -- sube cuando la carga termina antes de tiempo (Camera.StopCharge)

function Camera.ChargeShake(character, chargeTime)
	local myGen = chargeGen
	if character ~= player.Character then return end
	local t0 = tick()
	local conn
	conn = RunService.RenderStepped:Connect(function()
		local el = tick() - t0
		local t = math.min(el / chargeTime, 1)
		if t >= 1 or myGen ~= chargeGen then conn:Disconnect(); return end
		local strength = 0.02 + t * 0.08
		local nx = math.noise(el * 14, 400.0, 0.0)
		local ny = math.noise(el * 14, 500.0, 0.0)
		camera.CFrame = camera.CFrame * CFrame.new(Vector3.new(nx, ny, 0) * strength)
	end)
end

function Camera.ImpactShake(pos, mul, range)
	range = range or 140
	local hrp = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
	if not (hrp and (hrp.Position - pos).Magnitude < range) then return end
	local dist = (hrp.Position - pos).Magnitude
	local strength = math.clamp(1 - dist/range, 0, 1) * 1.1 * (mul or 1)
	local shakeT = 0
	local shakeConn
	shakeConn = RunService.RenderStepped:Connect(function(dt)
		shakeT = shakeT + dt
		if shakeT > 0.8 then
			shakeConn:Disconnect()
			return
		end
		local falloff = 1 - (shakeT/0.8)
		local offset = Vector3.new(
			(math.random()-0.5) * strength * falloff,
			(math.random()-0.5) * strength * falloff,
			0
		)
		camera.CFrame = camera.CFrame * CFrame.new(offset)
	end)
end

-- ════════════════════════════════════════════════
-- POST-PROCESADO (Bloom / ColorCorrection / SunRays / DoF)
-- ════════════════════════════════════════════════
local function getOrCreateEffect(className, name, parent)
	local eff = parent:FindFirstChild(name)
	if not eff then
		eff = Instance.new(className)
		eff.Name = name
		eff.Parent = parent
	end
	return eff
end

local kBloom = getOrCreateEffect("BloomEffect", "KamehaBloom", Lighting)
kBloom.Intensity = 0
kBloom.Size      = 20
kBloom.Threshold = 2.4 -- Alto para evitar el blanco quemado

local kColor = getOrCreateEffect("ColorCorrectionEffect", "KamehaColorCorrection", Lighting)
kColor.Brightness = 0
kColor.Contrast   = 0.04
kColor.Saturation = 0.08
kColor.TintColor  = Color3.new(1,1,1)

local kSunRays = getOrCreateEffect("SunRaysEffect", "KamehaSunRays", Lighting)
kSunRays.Intensity = 0
kSunRays.Spread    = 0.5

local kDoF = getOrCreateEffect("DepthOfFieldEffect", "KamehaDoF", Lighting)
kDoF.FarIntensity  = 0
kDoF.NearIntensity = 0
kDoF.InFocusRadius = 24
kDoF.FocusDistance = 20

function Camera.BloomChargeRamp(duration)
	TW(kBloom, {Intensity = 0.1, Size = 18, Threshold = 2.6}, duration * 0.9, ES.Quad, ED.Out)
end

function Camera.BloomFireBurst(beamDur)
	TW(kBloom, {Intensity = 0.16, Size = 20, Threshold = 2.5}, 0.08, ES.Quad, ED.Out)
	TW(kColor, {Brightness = -0.04, Contrast = 0.14, Saturation = 0.2, TintColor = Color3.fromRGB(220, 240, 255)}, 0.06, ES.Quad, ED.Out)
	TW(kSunRays, {Intensity = 0.03, Spread = 0.4}, 0.09, ES.Quad, ED.Out)
	task.delay(0.10, function()
		TW(kBloom, {Intensity = 0.1, Size = 18, Threshold = 2.6}, (beamDur or CFG.BEAM_DURATION) * 0.8, ES.Sine, ED.Out)
		TW(kColor, {Brightness = -0.08, Contrast = 0.16, Saturation = 0.15, TintColor = Color3.fromRGB(215, 235, 255)}, 0.4, ES.Sine, ED.Out)
		TW(kSunRays, {Intensity = 0.02, Spread = 0.4}, 0.5, ES.Sine, ED.Out)
	end)
end

function Camera.BloomFadeOut(duration)
	TW(kBloom, {Intensity = 0, Size = 20, Threshold = 2.4}, duration or 0.6, ES.Sine, ED.Out)
	TW(kColor, {Brightness = 0, Contrast = 0.04, Saturation = 0.08, TintColor = Color3.new(1,1,1)}, (duration or 0.6) + 0.4, ES.Sine, ED.Out)
	TW(kSunRays, {Intensity = 0, Spread = 0.4}, duration or 0.6, ES.Sine, ED.Out)
end

function Camera.DofPulse(character, durationIn, holdTime, durationOut)
	if character ~= player.Character then return end
	local root = character:FindFirstChild("HumanoidRootPart")
	local dist = root and (camera.CFrame.Position - root.Position).Magnitude or 20
	kDoF.FocusDistance = math.max(dist - 3, 4)
	TW(kDoF, {FarIntensity = 0.45, NearIntensity = 0.15}, durationIn, ES.Quad, ED.Out)
	task.delay(holdTime, function()
		TW(kDoF, {FarIntensity = 0, NearIntensity = 0}, durationOut, ES.Sine, ED.Out)
	end)
end

-- ── Cinemática ───────────────────────────────────────────────────────
-- Al cargar: la escena se oscurece un poco (el ki resalta) y la cámara hace
-- zoom lento. Al disparar: golpe de FOV. Al impactar: otro golpe y vuelve.
function Camera.ChargeGrade(duration)
	TW(kColor, {Brightness = -0.1, Contrast = 0.16, Saturation = -0.06, TintColor = Color3.fromRGB(200, 222, 255)}, duration, ES.Quad, ED.In)
end

-- Cámara por encima del hombro mientras dura el haz (desde atrás el haz tapa todo)
local function shoulder(offset, t)
	local hum = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
	if hum then TW(hum, {CameraOffset = offset}, t, ES.Sine, ED.Out) end
end

local baseFov
local fovTween
local function setFov(target, t, style, dir)
	if fovTween then fovTween:Cancel() end
	fovTween = TW(camera, {FieldOfView = target}, t, style or ES.Quad, dir or ED.Out)
end

function Camera.CinematicCharge(duration)
	baseFov = baseFov or camera.FieldOfView
	setFov(baseFov - 10, duration, ES.Quad, ED.In)
end

function Camera.CinematicFire(beamDuration)
	shoulder(Vector3.new(7, 2.5, 0), 0.2)
	baseFov = baseFov or camera.FieldOfView
	local b = baseFov
	setFov(b + 14, 0.08, ES.Quad, ED.Out)
	task.delay(0.08, function() setFov(b + 3, beamDuration * 0.8, ES.Sine, ED.Out) end)
end

function Camera.CinematicEnd()
	shoulder(Vector3.zero, 0.6)
	if not baseFov then return end
	local b = baseFov
	setFov(b + 10, 0.05, ES.Quad, ED.Out)
	task.delay(0.05, function() setFov(b, 0.9, ES.Sine, ED.Out) end)
	task.delay(1.1, function() if baseFov == b then baseFov = nil end end)
end

-- ── Zoom forzado (Genki Dama) ────────────────────────────────────────────
-- ZoomOutStart aleja la cámara hasta getDistance() (se consulta cada frame,
-- así sigue el crecimiento de la bola). ZoomOutStop la devuelve a la
-- distancia que tenía el jugador y restaura sus límites de zoom.
local zoomConn, zoomSaved, zoomCur

function Camera.ZoomOutStart(getDistance)
	if zoomConn then zoomConn:Disconnect(); zoomConn = nil end
	if not zoomSaved then
		zoomSaved = {
			min = player.CameraMinZoomDistance,
			max = player.CameraMaxZoomDistance,
			dist = (camera.CFrame.Position - camera.Focus.Position).Magnitude,
		}
		zoomCur = zoomSaved.dist
	end
	local saved = zoomSaved
	zoomConn = RunService.RenderStepped:Connect(function(dt)
		local target = math.max(saved.dist, math.min(getDistance(), 140))
		zoomCur = zoomCur + (target - zoomCur) * math.clamp(dt * 2.5, 0, 1)
		if zoomCur > saved.max then player.CameraMaxZoomDistance = zoomCur end
		player.CameraMinZoomDistance = math.max(zoomCur, saved.min)
	end)
end

function Camera.ZoomOutStop(returnTime)
	if zoomConn then zoomConn:Disconnect(); zoomConn = nil end
	local saved = zoomSaved
	if not saved then return end
	returnTime = returnTime or 0.8
	local from = zoomCur
	local to = math.clamp(saved.dist, saved.min, math.max(saved.max, saved.min))
	local t0 = tick()
	zoomConn = RunService.RenderStepped:Connect(function()
		local a = math.clamp((tick() - t0) / returnTime, 0, 1)
		local d = from + (to - from) * (1 - (1 - a) ^ 2)
		zoomCur = d
		-- fijar min = max = d obliga a la cámara a esa distancia
		player.CameraMaxZoomDistance = math.max(d, player.CameraMinZoomDistance)
		player.CameraMinZoomDistance = d
		player.CameraMaxZoomDistance = d
		if a >= 1 then
			zoomConn:Disconnect(); zoomConn = nil
			player.CameraMinZoomDistance = saved.min
			player.CameraMaxZoomDistance = saved.max
			zoomSaved = nil
		end
	end)
end

-- La carga terminó (disparó, lanzó o se canceló): corta el temblor de carga y
-- quita el desenfoque, aunque se haya soltado mucho antes de la carga completa.
function Camera.StopCharge()
	chargeGen = chargeGen + 1
	TW(kDoF, {FarIntensity = 0, NearIntensity = 0}, 0.3, ES.Sine, ED.Out)
end

return Camera
