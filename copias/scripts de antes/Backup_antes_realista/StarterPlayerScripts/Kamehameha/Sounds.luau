--[[
====================================================
Kamehameha / Sounds.lua  (ModuleScript)  — v2 audio en capas
====================================================
Cada fase suena con VARIAS capas superpuestas en vez de un
solo sonido:

CARGA   : capa aguda (pitch sube 0.8 -> 1.5) + capa grave "sub"
          (pitch sube 0.4 -> 0.8) + reverb. Sube de volumen.
LANZAM. : golpe sub-grave (impacto a pitch bajo) + chasquido
          agudo + el haz arranca en loop con distorsión sutil.
HAZ     : loop continuo con leve vibración de pitch (se siente
          vivo) + capa grave en loop.
IMPACTO : 3 capas escalonadas (golpe seco, boom grave con
          reverb, rugido lejano), con EQ para que pegue.

Para sumar tu propia voz "KA-ME-HA-ME-HA!" o un sonido nuevo,
pon el ID en KamehamehaConfig (SOUND_VOICE / SOUND_SUB, etc.).
Si un ID queda vacío "" simplemente esa capa se omite.
]]

local Workspace    = game:GetService("Workspace")
local Debris       = game:GetService("Debris")
local TweenService = game:GetService("TweenService")
local RunService   = game:GetService("RunService")
local ContentProvider = game:GetService("ContentProvider")

local CFG = require(script.Parent.Config)

local Sounds = {}

-- activeSounds[character] = { charge = {Sound...}, beam = {Sound...}, conns = {...} }
local activeSounds = {}

local function getRoot(character)
	return character and character:FindFirstChild("HumanoidRootPart")
end

local function sid(id)
	if id == nil or id == "" then return nil end
	local num = tostring(id):match("%d+") -- acepta "123" o "rbxassetid://123"
	if not num then return nil end
	return "rbxassetid://" .. num
end

local function tw(obj, props, t, style, dir)
	local ok, tween = pcall(function()
		return TweenService:Create(obj, TweenInfo.new(t, style or Enum.EasingStyle.Sine, dir or Enum.EasingDirection.Out), props)
	end)
	if ok then tween:Play() end
	return tween
end

local function fx(sound, className, props)
	local e = Instance.new(className)
	for k, v in pairs(props) do e[k] = v end
	e.Parent = sound
	return e
end

-- Crea una capa de sonido con parámetros comunes.
local function layer(parent, id, vol, speed, looped, name, maxDist)
	local id2 = sid(id)
	if not id2 then return nil end
	local s = Instance.new("Sound")
	s.Name = name or "KiLayer"
	s.SoundId = id2
	s.Volume = vol
	s.PlaybackSpeed = speed or 1
	s.Looped = looped or false
	s.RollOffMode = Enum.RollOffMode.InverseTapered
	s.RollOffMinDistance = 12
	s.RollOffMaxDistance = maxDist or 260
	s.Parent = parent
	return s
end

local function killSound(s, fade)
	if not s then return end
	if fade and fade > 0 then
		tw(s, {Volume = 0}, fade)
		task.delay(fade + 0.05, function()
			pcall(function() s:Stop(); s:Destroy() end)
		end)
	else
		pcall(function() s:Stop(); s:Destroy() end)
	end
end

local function killList(list, fade)
	if not list then return end
	for _, s in ipairs(list) do killSound(s, fade) end
end

-- Sub-grave: usa CFG.SOUND_SUB si tiene ID; si está vacío, reutiliza otro sonido
local function subId(fallback)
	if CFG.SOUND_SUB and CFG.SOUND_SUB ~= "" then return CFG.SOUND_SUB end
	return fallback
end

local function record(character)
	if not activeSounds[character] then
		activeSounds[character] = {charge = {}, beam = {}, conns = {}}
	end
	return activeSounds[character]
end

local function disconnectAll(rec)
	for _, c in ipairs(rec.conns) do pcall(function() c:Disconnect() end) end
	rec.conns = {}
end

-- ═════════════════════════════════════════════
-- 1. CARGA: dos capas con pitch ascendente
-- ═════════════════════════════════════════════
-- ───────── MODO SIMPLE: reproduce tus audios tal cual (sin capas ni pitch) ─────────
local function plain(parent, id, vol, looped, name, maxDist)
	return layer(parent, id, vol, 1, looped, name, maxDist)
end

local function simplePlayCharge(character)
	Sounds.stopAll(character)
	local root = getRoot(character)
	if not root then return end
	local rec = record(character)
	local s = plain(root, CFG.SOUND_CHARGE, CFG.SOUND_CHARGE_VOL or 1, false, "KiCharge", 200)
	if s then s:Play(); table.insert(rec.charge, s) end
	local v = plain(root, CFG.SOUND_VOICE_CHARGE, CFG.SOUND_VOICE_CHARGE_VOL or 1.4, false, "KiVoiceCharge", 200)
	if v then v:Play(); table.insert(rec.charge, v) end
	return s
end

local function simplePlayBeam(character, power)
	local rec = record(character)
	killList(rec.charge, 0.12)   -- corta carga y voz de las sílabas si se soltó antes
	rec.charge = {}
	local root = getRoot(character)
	if not root then return end
	local launch = plain(root, CFG.SOUND_LAUNCH, (CFG.SOUND_LAUNCH_VOL or 1.3) * (0.6 + 0.4 * power), false, "KiLaunch", 320)
	if launch then launch:Play(); Debris:AddItem(launch, 6) end
	local voice = plain(root, CFG.SOUND_VOICE_FIRE, (CFG.SOUND_VOICE_FIRE_VOL or 1.5) * (0.6 + 0.4 * power), false, "KiVoiceFire", 260)
	if voice then
		voice:Play()
		-- un disparo rápido solo grita un "HA!" corto; el completo deja el "HAAAA" entero
		task.delay(0.9 + 2.2 * power, function() killSound(voice, 0.25) end)
	end
	local loop = plain(root, CFG.SOUND_BEAM, 0.01, true, "KiBeamLoop", 300)
	if loop then
		loop:Play()
		tw(loop, {Volume = (CFG.SOUND_BEAM_VOL or 1) * (0.6 + 0.4 * power)}, 0.2)
		table.insert(rec.beam, loop)
	end
	return loop
end

local function simplePlayImpact(pos, power)
	local anchor = Instance.new("Part")
	anchor.Name = "ImpactSoundAnchor"
	anchor.Size = Vector3.new(0.1, 0.1, 0.1)
	anchor.Transparency = 1
	anchor.CanCollide = false
	anchor.Anchored = true
	anchor.Position = pos
	anchor.Parent = Workspace
	local s = plain(anchor, CFG.SOUND_IMPACT, (CFG.SOUND_IMPACT_VOL or 1.4) * (0.55 + 0.45 * power), false, "KiImpact", 480)
	if s then s:Play() end
	Debris:AddItem(anchor, 8.0)
	return s
end

function Sounds.playCharge(character)
	if not character then return end
	if CFG.SOUND_SIMPLE then return simplePlayCharge(character) end
	Sounds.stopAll(character)
	local root = getRoot(character)
	if not root then return end
	local rec = record(character)

	local T = CFG.CHARGE_TIME

	-- Capa aguda: el "zumbido" de energía que sube
	local hi = layer(root, CFG.SOUND_CHARGE, 0.15, 0.8, false, "KiChargeHi", 180)
	if hi then
		fx(hi, "ReverbSoundEffect", {DecayTime = 1.6, Density = 0.7, Diffusion = 0.8, DryLevel = 0, WetLevel = -8})
		hi:Play()
		tw(hi, {Volume = (CFG.SOUND_CHARGE_VOL or 1) * 1.1}, T * 0.9, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
		tw(hi, {PlaybackSpeed = 1.5}, T, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
		table.insert(rec.charge, hi)
	end

	-- Capa grave: el ki retumbando, sube más lento
	local lo = layer(root, subId(CFG.SOUND_CHARGE), 0.1, 0.4, false, "KiChargeLo", 140)
	if lo then
		fx(lo, "EqualizerSoundEffect", {LowGain = 6, MidGain = -6, HighGain = -14})
		lo:Play()
		tw(lo, {Volume = 0.9}, T * 0.9, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
		tw(lo, {PlaybackSpeed = 0.85}, T, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
		table.insert(rec.charge, lo)
	end

	-- Voz opcional "KA-ME-HA-ME-HA"
	local voice = layer(root, CFG.SOUND_VOICE, 1.2, 1, false, "KiVoice", 160)
	if voice then voice:Play(); table.insert(rec.charge, voice) end

	return hi
end

-- ═════════════════════════════════════════════
-- 2. DISPARO: golpe + haz en loop con vida
-- ═════════════════════════════════════════════
function Sounds.playBeam(character, power)
	if not character then return end
	power = power or 1
	if CFG.SOUND_SIMPLE then return simplePlayBeam(character, power) end
	local rec = record(character)

	-- La carga se corta con un fade corto
	killList(rec.charge, 0.12)
	rec.charge = {}

	local root = getRoot(character)
	if not root then return end

	-- Golpe de lanzamiento (sub-grave) + chasquido agudo
	local boom = layer(root, CFG.SOUND_IMPACT, 1.3, 0.55, false, "KiLaunchBoom", 320)
	if boom then
		fx(boom, "ReverbSoundEffect", {DecayTime = 2.2, Density = 1, Diffusion = 1, DryLevel = -2, WetLevel = -4})
		fx(boom, "EqualizerSoundEffect", {LowGain = 8, MidGain = 0, HighGain = -6})
		boom:Play()
		Debris:AddItem(boom, 6)
	end
	local snap = layer(root, CFG.SOUND_BEAM, 1.0, 1.6, false, "KiLaunchSnap", 280)
	if snap then snap:Play(); Debris:AddItem(snap, 3) end

	-- Haz principal en loop
	local main = layer(root, CFG.SOUND_BEAM, 0.01, 1.0, true, "KiBeamMain", 300)
	if main then
		fx(main, "DistortionSoundEffect", {Level = 0.15})
		fx(main, "ReverbSoundEffect", {DecayTime = 1.2, Density = 0.6, Diffusion = 0.6, DryLevel = 0, WetLevel = -10})
		main:Play()
		tw(main, {Volume = CFG.SOUND_BEAM_VOL or 1.2}, 0.25)
		table.insert(rec.beam, main)
	end

	-- Capa grave en loop (cuerpo del haz)
	local sub = layer(root, subId(CFG.SOUND_BEAM), 0.01, 0.5, true, "KiBeamSub", 240)
	if sub then
		fx(sub, "EqualizerSoundEffect", {LowGain = 8, MidGain = -8, HighGain = -20})
		sub:Play()
		tw(sub, {Volume = 0.8}, 0.4)
		table.insert(rec.beam, sub)
	end

	-- Vibración viva del pitch mientras dura el haz
	local t0 = tick()
	local conn
	conn = RunService.Heartbeat:Connect(function()
		local el = tick() - t0
		if main and main.Parent then
			main.PlaybackSpeed = 1.0 + math.noise(el * 6, 3, 0) * 0.10 + (el / CFG.beamDuration(power)) * 0.05
		end
		if sub and sub.Parent then
			sub.PlaybackSpeed = 0.5 + math.noise(el * 3, 9, 0) * 0.05
		end
		if (not main or not main.Parent) and (not sub or not sub.Parent) then conn:Disconnect() end
	end)
	table.insert(rec.conns, conn)

	return main
end

-- 3. Fin del haz: fade suave de los loops
function Sounds.stopBeam(character)
	local rec = activeSounds[character]
	if not rec then return end
	disconnectAll(rec)
	killList(rec.beam, 0.35)
	rec.beam = {}
	if #rec.charge == 0 then activeSounds[character] = nil end
end

-- ═════════════════════════════════════════════
-- 4. IMPACTO: 3 capas escalonadas en el punto 3D
-- ═════════════════════════════════════════════
function Sounds.playImpact(pos, power)
	power = power or 1
	if CFG.SOUND_SIMPLE then return simplePlayImpact(pos, power) end
	local anchor = Instance.new("Part")
	anchor.Name = "ImpactSoundAnchor"
	anchor.Size = Vector3.new(0.1, 0.1, 0.1)
	anchor.Transparency = 1
	anchor.CanCollide = false
	anchor.Anchored = true
	anchor.Position = pos
	anchor.Parent = Workspace

	local V = CFG.SOUND_IMPACT_VOL or 1.3

	-- Capa 1: golpe seco inmediato
	local crack = layer(anchor, CFG.SOUND_IMPACT, V, 1.25, false, "KiImpactCrack", 420)
	if crack then
		fx(crack, "EqualizerSoundEffect", {LowGain = -4, MidGain = 2, HighGain = 4})
		crack:Play()
	end

	-- Capa 2: boom grave con cola de reverb
	task.delay(0.04, function()
		local boom = layer(anchor, CFG.SOUND_IMPACT, V * 1.2, 0.6, false, "KiImpactBoom", 480)
		if boom then
			fx(boom, "ReverbSoundEffect", {DecayTime = 3.2, Density = 1, Diffusion = 1, DryLevel = -3, WetLevel = -2})
			fx(boom, "EqualizerSoundEffect", {LowGain = 9, MidGain = -2, HighGain = -10})
			boom:Play()
		end
	end)

	-- Capa 3: rugido lejano / eco
	task.delay(0.22, function()
		local rumble = layer(anchor, subId(CFG.SOUND_IMPACT), V * 0.8, 0.38, false, "KiImpactRumble", 520)
		if rumble then
			fx(rumble, "ReverbSoundEffect", {DecayTime = 4.5, Density = 1, Diffusion = 1, DryLevel = -6, WetLevel = 0})
			fx(rumble, "EqualizerSoundEffect", {LowGain = 10, MidGain = -6, HighGain = -20})
			rumble:Play()
		end
	end)

	Debris:AddItem(anchor, 9.0)
	return crack
end

-- Golpe de energía por sílaba (KA / ME / HA / ME): sube de tono cada vez
function Sounds.playBeat(character, i)
	if CFG.SOUND_SIMPLE then return end -- los golpes de cada sílaba ya vienen dentro de Charge.ogg
	local root = getRoot(character)
	if not root then return end
	local s = layer(root, CFG.SOUND_IMPACT, 0.5 + i * 0.1, 1.2 + i * 0.14, false, "KiBeat", 200)
	if not s then return end
	fx(s, "ReverbSoundEffect", {DecayTime = 1.2, Density = 0.8, Diffusion = 0.8, DryLevel = 0, WetLevel = -6})
	s:Play()
	task.delay(0.5, function() killSound(s, 0.15) end)
end

-- Diagnóstico: al iniciar, avisa en Output qué sonidos no tienen ID o no se pudieron cargar
function Sounds.Preload()
	local keys = {"SOUND_CHARGE", "SOUND_VOICE_CHARGE", "SOUND_VOICE_FIRE", "SOUND_LAUNCH", "SOUND_BEAM", "SOUND_IMPACT"}
	if not CFG.SOUND_SIMPLE then keys = {"SOUND_CHARGE", "SOUND_BEAM", "SOUND_IMPACT"} end
	local list, byId = {}, {}
	for _, key in ipairs(keys) do
		local id = CFG[key]
		if id == nil or id == "" then
			warn(("[Kamehameha] %s no tiene ID en KamehamehaConfig: ese sonido NO se reproducirá."):format(key))
		else
			local s = Instance.new("Sound")
			s.SoundId = sid(id)
			list[#list + 1] = s
			byId[tostring(id)] = key
		end
	end
	if #list == 0 then return end
	task.spawn(function()
		local ok, err = pcall(function()
			ContentProvider:PreloadAsync(list, function(contentId, status)
				if status ~= Enum.AssetFetchStatus.Success then
					local which = "?"
					for id, key in pairs(byId) do
						if string.find(contentId, id, 1, true) then which = key end
					end
					warn(("[Kamehameha] %s (%s) NO se pudo cargar (%s). Suele ser un audio privado, en moderación o de otra cuenta: súbelo con la cuenta/grupo dueña del juego."):format(which, contentId, tostring(status)))
				end
			end)
		end)
		if not ok then warn("[Kamehameha] Error al precargar sonidos: " .. tostring(err)) end
		for _, s in ipairs(list) do s:Destroy() end
	end)
end

-- 5. Limpieza total
function Sounds.stopAll(character)
	local rec = activeSounds[character]
	if rec then
		disconnectAll(rec)
		killList(rec.charge, 0.1)
		killList(rec.beam, 0.1)
		activeSounds[character] = nil
	end
end

-- Sonido corto en un punto. ids = uno o varios (elige al azar); el tono varía un poco para que no canse.
function Sounds.playAt(pos, ids, vol, speed)
	if not ids then return end
	local id = type(ids) == "table" and ids[math.random(#ids)] or ids
	local anchor = Instance.new("Part")
	anchor.Name = "HitSoundAnchor"
	anchor.Size, anchor.Transparency, anchor.Anchored = Vector3.new(0.1, 0.1, 0.1), 1, true
	anchor.CanCollide, anchor.CanQuery, anchor.CanTouch = false, false, false
	anchor.Position = pos
	local s = layer(anchor, id, vol or 1, (speed or 1) * (0.94 + math.random() * 0.12), false, "KiHit", 160)
	anchor.Parent = Workspace
	if s then s:Play() end
	Debris:AddItem(anchor, 3)
end

-- Compatibilidad retroactiva
function Sounds.playOnCharacter(character, id, vol, dist)
	local root = getRoot(character)
	if not root then return nil end
	local s = layer(root, id, vol or 1, 1, false, "KiMisc", dist or 150)
	if not s then return nil end
	s:Play()
	Debris:AddItem(s, 8)
	return s
end

return Sounds
