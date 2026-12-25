--[[
====================================================
Kamehameha / Main.client.lua  (LocalScript)
====================================================
Orquesta todo: remotes, input, menú de habilidades, cooldowns y los
módulos de VFX / sonido / cámara.

Habilidades (se equipan en Q / E / R / F desde el menú):
  • Kamehameha : mantén = cargar, suelta = disparar (potencia variable)
  • Genki Dama : mantén = juntar energía, suelta = lanzar la bola

Va DENTRO de la carpeta Kamehameha junto a los demás módulos.
]]

local Players           = game:GetService("Players")
local UserInputService  = game:GetService("UserInputService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService        = game:GetService("RunService")

local player = Players.LocalPlayer

local CFG    = require(script.Parent.Config)
local Sounds = require(script.Parent.Sounds)
local Camera = require(script.Parent.Camera)
local Charge = require(script.Parent.Charge)
local Beam   = require(script.Parent.Beam)
local Impact = require(script.Parent.Impact)
local UI     = require(script.Parent.UI)
local Pose   = require(script.Parent.Pose)
local Extras = require(script.Parent.Extras)
local Genki  = require(script.Parent.Genki)
require(script.Parent.AbilitiesExtra) -- registra datos y habilidades extra ANTES de que Menu lea la lista
local Menu   = require(script.Parent.Menu)
local Combat = require(script.Parent.Combat)
local LockOn = require(script.Parent.LockOn)     -- objetivo fijado
local Controls = require(script.Parent.Controls) -- teclas / botones -> acciones lógicas
local Combos = require(script.Parent.Combos)     -- doble pulsación, modificador y secuencias
local Skills = require(ReplicatedStorage:WaitForChild("SkillsConfig"))

-- Modo de gráficos: viene con las preferencias guardadas y se puede cambiar en cualquier momento
local Graficos = require(ReplicatedStorage:WaitForChild("Graficos"))
Graficos.aplicar(Controls.prefs.graficos)
Controls.onChanged(function() Graficos.aplicar(Controls.prefs.graficos) end)

Sounds.Preload() -- avisa en Output si algún ID de sonido está vacío o falló

local Utils = require(script.Parent.Utils)
local activePoses   = {} -- [character] = {fire = fn, restore = fn}   (Kamehameha)
local activeCharges = {} -- [character] = finish()                    (Kamehameha)
local activeGenki   = {} -- [character] = handle                      (Genki Dama)
local activeBeams   = {} -- [character] = {folder, cancelled}        (haz en curso; el choque lo cancela)

local remotes      = ReplicatedStorage:WaitForChild("KamehamehaRemotes")
local requestFire  = remotes:WaitForChild("RequestFire")
local releaseFire  = remotes:WaitForChild("ReleaseFire")
local startCharge  = remotes:WaitForChild("StartCharge")
local fireBeamEvt  = remotes:WaitForChild("FireBeam")
local genkiPress   = remotes:WaitForChild("GenkiPress")
local genkiRelease = remotes:WaitForChild("GenkiRelease")
local genkiCharge  = remotes:WaitForChild("GenkiCharge")
local genkiThrow   = remotes:WaitForChild("GenkiThrow")
local denied       = remotes:WaitForChild("Denied")
local chargeCancelled = remotes:WaitForChild("CancelCharge")

-- ════════════════════════════════════════════════
-- Estado del jugador local
-- ════════════════════════════════════════════════
local charging   = nil  -- id de la habilidad que está cargando (hasta que sale)
local busy       = nil  -- id de la habilidad en uso (hasta que termina del todo)
local released   = false
local chargeToken = 0
local cooldownUntil, cooldownTotal = {}, {}

local function setBusy(id)
	busy = id
	Menu.locked = (id ~= nil) -- no se puede cambiar el equipo mientras se usa
end

local function startCooldown(id, dur)
	dur = dur * Skills.cooldownMult(Menu.masteryLevel(id)) -- la maestría acorta el enfriamiento (igual que en el servidor)
	cooldownUntil[id] = tick() + dur
	cooldownTotal[id] = dur
end

-- Un solo bucle actualiza los cooldowns de todas las habilidades
RunService.Heartbeat:Connect(function()
	for id, untilT in pairs(cooldownUntil) do
		local rem = untilT - tick()
		if rem > 0 then
			Menu.SetCooldown(id, rem, cooldownTotal[id])
		else
			cooldownUntil[id] = nil
			Menu.SetCooldown(id, 0, 1)
			Menu.Ready(id)
		end
	end
end)

-- ════════════════════════════════════════════════
-- Movimiento bloqueado mientras carga / dispara
-- ════════════════════════════════════════════════
local savedWalkSpeed, savedJumpPower, savedJumpHeight
local movementLocked = false
local lockedCharacter = nil -- personaje al que se le bloqueó el movimiento

local function lockMovement(character)
	if character ~= player.Character then return end
	if movementLocked and lockedCharacter == character then return end
	local hum = character:FindFirstChildOfClass("Humanoid")
	if not hum then return end
	movementLocked = true
	lockedCharacter = character
	savedWalkSpeed  = hum.WalkSpeed
	savedJumpPower  = hum.JumpPower
	savedJumpHeight = hum.JumpHeight
	hum.WalkSpeed  = 0
	hum.JumpPower  = 0
	hum.JumpHeight = 0
end

local function unlockMovement(character)
	if not movementLocked or character ~= lockedCharacter then return end
	lockedCharacter = nil
	movementLocked = false
	local hum = character:FindFirstChildOfClass("Humanoid")
	if not hum then return end
	hum.WalkSpeed  = Combat.baseSpeed(character) -- 16, o más si está transformado
	hum.JumpPower  = (savedJumpPower and savedJumpPower > 0) and savedJumpPower or 50
	hum.JumpHeight = (savedJumpHeight and savedJumpHeight > 0) and savedJumpHeight or 7.2
end

-- ════════════════════════════════════════════════
-- KAMEHAMEHA · sílabas, niveles y MAX durante la carga
-- ════════════════════════════════════════════════
Charge.SetBeatHandler(function(character, i)
	Sounds.playBeat(character, i)
	Extras.bodyPulse(character, i)
	if character == player.Character then
		Extras.screenFlash(CFG.CYAN, 0.18, 0.02, 0.18)
		UI.SpeedLines(0.28, 0.45)
		Camera.Shake(0.25, 0.1 + i * 0.03, 1.2)
	end
end)

-- Subir de nivel (25 / 50 / 75 %): pulso del aura, destello y temblor cada vez más fuertes
Charge.SetTierHandler(function(character, tier)
	Extras.bodyPulse(character, tier + 1)
	if character == player.Character then
		Extras.screenFlash(tier == 3 and CFG.WHITE or CFG.CYAN, 0.14 + tier * 0.05, 0.02, 0.2)
		Camera.Shake(0.35, 0.14 + tier * 0.06, 1.2)
		UI.SpeedLines(0.35, 0.3 + tier * 0.15)
	end
end)

Charge.SetMaxHandler(function(character)
	Extras.bodyPulse(character, 4)
	if character == player.Character then
		Extras.screenFlash(CFG.WHITE, 0.12, 0.04, 0.25)
		UI.Shout("¡MAX!", true)
		Camera.Shake(0.4, 0.22, 1.3)
	end
end)

-- Servidor -> cliente: empieza la carga del Kamehameha (todos la ven)
startCharge.OnClientEvent:Connect(function(character)
	if not character then return end
	-- (la voz arranca junto con la esfera, cuando la animación junta las manos: ver más abajo)

	Camera.ChargeShake(character, CFG.CHARGE_TIME)
	if character == player.Character then
		Camera.CinematicCharge(CFG.CHARGE_TIME)
		Camera.ChargeGrade(CFG.CHARGE_TIME)
		Camera.DofPulse(character, CFG.CHARGE_TIME * 0.6, CFG.CHARGE_TIME * 0.4, 0.5)
		Camera.BloomChargeRamp(CFG.CHARGE_TIME)
	end

	lockMovement(character)
	Extras.bodyGlow(character, CFG.CHARGE_TIME)
	Extras.auraFlames(character, CFG.CHARGE_TIME)

	local fire, restore = Pose.Play(character, CFG.CHARGE_TIME)
	activePoses[character] = {fire = fire, restore = restore}

	local cancelled, realFinish = false, nil
	activeCharges[character] = function() -- todas las rutas de cancelación/disparo llaman a esto
		cancelled = true
		if realFinish then realFinish() end
	end
	local hum0 = character:FindFirstChildOfClass("Humanoid")
	-- R6: las manos empiezan a juntarse hacia 1.1 s de la animación; R15: hacia 0.6 s
	local startDelay = (hum0 and hum0.RigType == Enum.HumanoidRigType.R6) and 1.1 or 0.6
	task.delay(startDelay, function()
		if cancelled then return end
		Sounds.playCharge(character)
		local _, finish = Charge.Play(character, function(chargeFolder)
		task.delay(1.4, function()
			pcall(function() chargeFolder:Destroy() end)
		end)
	end)
	realFinish = finish
	end)
end)

-- Servidor -> cliente: el haz sale con una potencia (0.2 – 1)
fireBeamEvt.OnClientEvent:Connect(function(character, origin, hitPos, power)
	if not character then return end
	power = math.clamp(tonumber(power) or 1, CFG.MIN_POWER, 1)
	local dur = CFG.beamDuration(power)

	local finish = activeCharges[character]
	if finish then
		activeCharges[character] = nil
		finish()
	end

	Sounds.playBeam(character, power)

	local isMe = (character == player.Character)

	if isMe then
		chargeToken = chargeToken + 1
		charging = nil
		released = true
		UI.EndChargeBar()
		startCooldown("kamehameha", dur + CFG.cooldownAfter(power))
		Camera.StopCharge() -- corta temblor/desenfoque de carga aunque se soltara antes

		Camera.Shake(0.25, 0.2 + 0.2 * power, 1.4)
		Camera.CinematicFire(dur)
		Extras.screenFlash(CFG.WHITE, 0.10 + 0.12 * power, 0.03, 0.25)
		UI.SpeedLines(dur * 0.45, 0.5 + 0.5 * power)
		Camera.Shake(dur, 0.08 + 0.08 * power, 0.9)
		task.delay(math.max(dur - 1.1, 0.1), function() Camera.Shake(0.8, 0.12 + 0.18 * power, 1.2) end)
		Camera.BloomFireBurst(dur)
	end

	Extras.bodyGlowFire(character, dur)
	Extras.auraFire(character, dur)

	local poseHandle = activePoses[character]
	local hitDelay = 0 -- lo que tarda la animación en llegar al golpe
	if poseHandle then
		local tiro = hitPos - origin
		hitDelay = poseHandle.fire(dur, power, math.atan2(tiro.Y, math.max(Vector3.new(tiro.X, 0, tiro.Z).Magnitude, 0.1))) or 0
	end

	local beamRec = {cancelled = false}
	activeBeams[character] = beamRec
	local function spawnBeam()
	if beamRec.cancelled then return end -- mientras la animación llegaba al golpe empezó un choque: este rayo ya no sale
	local manos = Utils.getHandPos(character) -- el rayo nace en las palmas
	if poseHandle and (manos - origin).Magnitude < 3 then origin = manos + (hitPos - manos).Unit * 0.5 end
	beamRec.folder = Beam.Play(origin, hitPos, function(pos)
		if activeBeams[character] == beamRec then activeBeams[character] = nil end
		if beamRec.cancelled then return end -- terminó en choque de haces: lo cierra Combat
		Sounds.stopBeam(character)
		Sounds.playImpact(pos, power)
		Impact.Play(pos, power, nil, character:GetAttribute("KiColor"))
		Extras.beamAfterglow(origin, hitPos, power, character)
		if isMe then
			Camera.BloomFadeOut(0.8)
			Camera.CinematicEnd()
			setBusy(nil)
			released = false
		end
		if poseHandle then
			poseHandle.restore(0.35)
			if activePoses[character] == poseHandle then activePoses[character] = nil end
		end
		unlockMovement(character)
	end, character, power)
	end
	if hitDelay > 0.03 then task.delay(hitDelay, spawnBeam) else spawnBeam() end
end)

-- ════════════════════════════════════════════════
-- GENKI DAMA
-- ════════════════════════════════════════════════
genkiCharge.OnClientEvent:Connect(function(character)
	if not character then return end
	local old = activeGenki[character]
	if old then old.cancel() end

	local isMe = (character == player.Character)
	Camera.ChargeShake(character, CFG.GENKI_CHARGE_TIME)
	if isMe then
		Camera.ChargeGrade(CFG.GENKI_CHARGE_TIME)
		Camera.BloomChargeRamp(CFG.GENKI_CHARGE_TIME)
	end
	lockMovement(character)
	Extras.bodyGlow(character, CFG.GENKI_CHARGE_TIME)
	Extras.auraFlames(character, CFG.GENKI_CHARGE_TIME)

	local handle = Genki.Charge(character, CFG.GENKI_CHARGE_TIME, 0)
	if isMe and handle then
		-- la cámara se aleja a medida que crece la bola, para verla entera
		Camera.ZoomOutStart(function() return 30 + (handle.radius or 0) * 2.8 end)
	end
	activeGenki[character] = handle
end)

genkiThrow.OnClientEvent:Connect(function(character, origin, hitPos, power, travel)
	if not character then return end
	power = math.clamp(tonumber(power) or 1, CFG.GENKI_MIN_POWER, 1)
	travel = tonumber(travel) or 2

	local isMe = (character == player.Character)

	local handle = activeGenki[character]
	if not handle then
		-- no vimos empezar la carga (entró tarde): creamos la bola ya cargada
		local frac = (power - CFG.GENKI_MIN_POWER) / (1 - CFG.GENKI_MIN_POWER)
		handle = Genki.Charge(character, CFG.GENKI_CHARGE_TIME, frac)
	end
	activeGenki[character] = nil
	if not handle then return end

	if isMe then
		chargeToken = chargeToken + 1
		charging = nil
		released = true
		UI.EndChargeBar()
		startCooldown("genkidama", travel + CFG.genkiCooldown(power))
		Camera.StopCharge()
		UI.Shout("¡TOMA ESTO!", true)
		UI.SpeedLines(1.2, 0.8)
		Extras.screenFlash(CFG.WHITE, 0.5, 0.03, 0.5)
		Camera.Shake(0.5, 0.3, 1.2)
	end
	Extras.auraFire(character, 1.5)
	Extras.bodyGlowFire(character, 1.5)

	handle.throw(hitPos, travel, function(pos)
		Sounds.playImpact(pos, 1)
		Genki.Explode(pos, power)
		if isMe then
			Camera.BloomFadeOut(1.2)
			task.delay(1.5, function() Camera.ZoomOutStop(1) end) -- deja ver la explosión y vuelve
			setBusy(nil)
			released = false
		end
		unlockMovement(character)
	end)
end)

-- ════════════════════════════════════════════════
-- INPUT: cada tecla ejecuta la habilidad que tenga equipada
-- ════════════════════════════════════════════════
local function genkiHint(t)
	local p = CFG.GENKI_MIN_POWER + (1 - CFG.GENKI_MIN_POWER) * t
	return string.format("%s  ·  radio %d", t >= 1 and "¡Gigante!" or (t < 0.5 and "Pequeña") or (t < 0.8 and "Grande") or "Gigante",
		math.floor(CFG.genkiRadius(p)))
end

local function press(id)
	if Menu.isOpen or busy or charging then return end
	if (cooldownUntil[id] or 0) > tick() then return end
	if Combat.blocked() then return end      -- cargando ki o en un choque de haces
	if Combat.press(id) then return end       -- ráfaga / teletransporte: los maneja Combat
	if not Combat.hasKi(id) then return end   -- ki insuficiente (avisa en pantalla)
	Combat.faceCamera()                       -- disparas hacia donde apuntas

	charging = id
	setBusy(id)
	released = false
	Menu.activeCharge = id

	chargeToken = chargeToken + 1
	local myToken = chargeToken

	local chargeTime, maxHold
	if id == "kamehameha" then
		chargeTime, maxHold = CFG.CHARGE_TIME, CFG.MAX_HOLD or 1.5
		UI.BeginChargeBar(chargeTime)
		requestFire:FireServer()
	elseif id == "genkidama" then
		chargeTime, maxHold = CFG.GENKI_CHARGE_TIME, CFG.GENKI_MAX_HOLD or 2
		UI.BeginChargeBar(chargeTime, genkiHint)
		genkiPress:FireServer()
	else
		charging = nil
		setBusy(nil)
		return
	end

	-- seguro: si el servidor nunca responde (red caída), destraba al jugador
	task.delay(chargeTime + maxHold + 4, function()
		if myToken == chargeToken and charging == id then
			chargeToken = chargeToken + 1
			charging = nil
			setBusy(nil)
			released = false
			UI.Reset()
			Menu.SetCharge(id, nil)
			Camera.ZoomOutStop(0.5)
		end
	end)
end

local function release(id)
	if Combat.release(id) then return end
	if charging ~= id or released then return end
	released = true
	Combat.faceCamera()
	local look = LockOn.shotDir()
	if id == "kamehameha" then
		releaseFire:FireServer(look)
	elseif id == "genkidama" then
		genkiRelease:FireServer(look)
	end
end

-- Las teclas, los botones del mando y los toques en la barra llegan todos como
-- "ranura pulsada / soltada". Primero se mira si la pulsación completa un combo.
local slotHeld = {} -- [ranura] = id con la que se empezó (para soltar la misma)

local function slotBegan(slot)
	if Menu.isOpen then
		Combos.reset()
		return
	end
	local id = Menu.bindings[slot]
	if not id then return end
	local variant = Combos.check(slot, id)
	if variant then
		Combat.useVariant(variant) -- el combo sustituye a la técnica normal: nunca salen las dos
		return
	end
	slotHeld[slot] = id
	press(id)
end

local function slotEnded(slot)
	local id = slotHeld[slot]
	if id then
		slotHeld[slot] = nil
		release(id)
	end
end

Controls.onAction(function(action, began)
	if not Skills.slotIndex[action] then return end
	if began then slotBegan(action) else slotEnded(action) end
end)

-- Barra de habilidades (mouse / táctil): mismo camino que la tecla
Menu.onPress   = function(_, slot) slotBegan(slot) end
Menu.onRelease = function(_, slot) slotEnded(slot) end

Combos.Init({
	isUnlocked = function(vid) return Menu.variantUnlocked(vid) end,
	cooldownLeft = function(id) return math.max((cooldownUntil[id] or 0) - tick(), 0) end,
})
player.CharacterAdded:Connect(function() -- al morir se limpian las secuencias a medias
	Combos.reset()
	table.clear(slotHeld)
end)

-- ════════════════════════════════════════════════
-- El servidor rechaza (cooldown real, murió, personaje inválido): resetea todo
-- ════════════════════════════════════════════════
-- Limpia todo lo visual/sonoro de una habilidad a medio hacer de un personaje
-- (propio o ajeno) y suelta sus entradas en las tablas.
local function cleanupCharacter(character)
	if not character then return end
	Sounds.stopAll(character)
	Extras.clearBodyGlow(character)
	local finish = activeCharges[character]
	if finish then
		activeCharges[character] = nil
		pcall(finish)
	end
	local pose = activePoses[character]
	if pose then
		activePoses[character] = nil
		pcall(pose.restore, 0.3)
	end
	local g = activeGenki[character]
	if g then
		activeGenki[character] = nil
		g.cancel()
	end
	unlockMovement(character)
end

denied.OnClientEvent:Connect(function()
	chargeToken = chargeToken + 1
	local wasId = charging
	charging = nil
	setBusy(nil)
	released = false
	UI.Reset()
	if wasId then Menu.SetCharge(wasId, nil) end
	Camera.StopCharge()
	Camera.CinematicEnd()
	Camera.BloomFadeOut(0.4)
	Camera.ZoomOutStop(0.5)
	cleanupCharacter(player.Character)
end)

-- El servidor canceló la carga de OTRO jugador (murió, lo movieron, se fue):
-- quitamos sus efectos para que no queden colgando.
chargeCancelled.OnClientEvent:Connect(function(character)
	if character and character ~= player.Character then
		cleanupCharacter(character)
	end
end)

-- Si un personaje desaparece a mitad de una habilidad, no dejar efectos ni tablas colgando
local function watchPlayer(plr)
	plr.CharacterRemoving:Connect(cleanupCharacter)
end
for _, plr in ipairs(Players:GetPlayers()) do watchPlayer(plr) end
Players.PlayerAdded:Connect(watchPlayer)

-- ════════════════════════════════════════════════
-- Combate ampliado (ki, ráfaga, teletransporte, vuelo, SSJ, choque): ver Combat.lua
-- ════════════════════════════════════════════════
Combat.Init({
	remotes       = remotes,
	Menu          = Menu,
	activePoses   = activePoses,
	activeCharges = activeCharges,
	activeBeams   = activeBeams,
	busy          = function() return busy ~= nil or charging ~= nil end,
	charging      = function() return charging ~= nil end,
	setBusy       = setBusy,
	lock          = lockMovement,
	unlock        = unlockMovement,
	startCooldown = startCooldown,
	cooldownLeft  = function(id) return math.max((cooldownUntil[id] or 0) - tick(), 0) end,
	-- el jugador local acaba de disparar (o entró a un choque): cierra su fase de carga
	localFired = function()
		chargeToken = chargeToken + 1
		charging = nil
		released = true
		UI.EndChargeBar()
		Camera.StopCharge()
	end,
	-- la habilidad terminó del todo
	localDone = function()
		setBusy(nil)
		released = false
	end,
})

print("[Kamehameha] Listo — clic golpear · F cubrirse · Q/E/R/V/Z/X/T/B técnicas · C cargar ki · doble salto volar · G transformarse · M menú")
