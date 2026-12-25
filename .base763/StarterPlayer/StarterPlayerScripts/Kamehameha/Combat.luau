--[[
====================================================
Kamehameha / Combat.lua  (ModuleScript)
====================================================
Todo lo nuevo del combate en el cliente, enganchado a Main con Combat.Init(ctx):

  Golpe [clic izq.] y guardia [F]  (lógica en GenericSkills)
  KI            mantener [C] (o el botón KI) para recargar; aviso si no alcanza
  Ráfaga de ki  habilidad "kiblast": mantener la tecla dispara seguido
  Teletransporte habilidad "teleport": un toque
  Vuelo (doble salto, ver Fly) y Transformación [G]  interruptores (también como botones)
  Choque de haces  machacar teclas / tocar la pantalla
  Números de daño y avisos del servidor

ctx (lo que Main presta): remotes, Menu, tablas activePoses / activeCharges /
activeBeams, y funciones busy(), setBusy(id), lock(char), unlock(char),
startCooldown(id, dur), cooldownLeft(id), localFired(), localDone().
]]

local Players          = game:GetService("Players")
local UserInputService = game:GetService("UserInputService")

local CFG    = require(script.Parent.Config)
local HUD    = require(script.Parent.HUD)
local Moves  = require(script.Parent.Moves)
local Clash  = require(script.Parent.Clash)
local Aura   = require(script.Parent.Aura)
local Fly    = require(script.Parent.Fly)
local Sprint = require(script.Parent.Sprint)
local Sounds = require(script.Parent.Sounds)
local Extras = require(script.Parent.Extras)
local Impact = require(script.Parent.Impact)
local Camera = require(script.Parent.Camera)
local Utils  = require(script.Parent.Utils)
local UI     = require(script.Parent.UI)
local Techniques = require(script.Parent.Techniques) -- Final Flash, Espada de Ki, Potencial Desatado, Kaioken
local Controls = require(script.Parent.Controls)
local Abilities = require(script.Parent.Abilities)
local Skills = require(game:GetService("ReplicatedStorage"):WaitForChild("SkillsConfig"))
local Generic = require(script.Parent.GenericSkills) -- técnicas genéricas, golpe y guardia
local Poses  = require(script.Parent.Poses) -- poses del cuerpo de las habilidades rápidas, vuelo y carga

local MotionFX = require(script.Parent.MotionFX) -- aterrizajes, estelas y subida de nivel
local LockOn = require(script.Parent.LockOn) -- objetivo fijado: manda en la puntería
local player = Players.LocalPlayer
local Combat = {}

local ctx
local kiHeld    = false
local blastHeld = false
local inClash   = nil -- {isA = bool} mientras el jugador local está en un choque

local function getKi() return player:GetAttribute("Ki") or CFG.KI_MAX end
local function myChar() return player.Character end
local function noKi() HUD.NoKi() end

function Combat.blocked() return kiHeld or inClash ~= nil end

function Combat.baseSpeed(char)
	local mult = 1
	if char and char:GetAttribute("SSJ") then
		mult = Skills.formInfo(char:GetAttribute("Form") or "ssj", CFG).speed
	elseif char and char:GetAttribute("Kaioken") then
		mult = CFG.KAIOKEN_SPEED_MULT or 1.45
	end
	local raza = require(game:GetService("ReplicatedStorage").RazasStats).de(game:GetService("Players").LocalPlayer)
	return CFG.WALK_SPEED * mult * Sprint.mult() * raza.velocidad * (game:GetService("Players").LocalPlayer:GetAttribute("VelAdmin") or 1)
end

-- ¿Alcanza el ki para empezar esta habilidad? (el servidor lo vuelve a comprobar)
function Combat.hasKi(id)
	local need = (id == "kamehameha" and CFG.KI_KAME_MIN) or (id == "genkidama" and CFG.KI_GENKI_MIN) or 0
	if getKi() < need then
		noKi()
		return false
	end
	return true
end

-- Gira al personaje hacia donde mira la cámara: así disparas a donde apuntas
function Combat.faceCamera()
	local char = myChar()
	local root = char and char:FindFirstChild("HumanoidRootPart")
	if not root then return end
	local look = LockOn.dir()
	local flat = Vector3.new(look.X, 0, look.Z)
	if flat.Magnitude < 0.05 then return end
	if char:GetAttribute("Flying") then Fly.Face(flat) return end
	root.CFrame = CFrame.lookAt(root.Position, root.Position + flat)
end

local camLook = LockOn.shotDir

local setKiHeld, toggleFly, toggleTransformation, transformKey -- se definen más abajo

-- Técnicas del menú pendientes (ninguna: todas implementadas en Techniques.lua)
local PENDING = {}

-- Habilidades de un toque / de mantener que no pasan por la carga de Main.
-- Devuelve true si la manejó.
function Combat.press(id)
	if ctx.busy() or inClash then return true end
	if id == "kiblast" then
		if blastHeld then return true end
		blastHeld = true
		task.spawn(function()
			while blastHeld and not ctx.busy() and not Combat.blocked() do
				local char = myChar()
				local hum = char and char:FindFirstChildOfClass("Humanoid")
				if not hum or hum.Health <= 0 then break end
				if getKi() < CFG.KIBLAST_COST then
					noKi()
					break
				end
				Combat.faceCamera()
				ctx.remotes.KiBlast:FireServer(camLook())
				task.wait(CFG.KIBLAST_INTERVAL)
			end
			blastHeld = false
		end)
		return true
	elseif id == "instant_transmission" then
		if ctx.cooldownLeft(id) > 0 then return true end
		if getKi() < CFG.TELEPORT_COST then
			noKi()
			return true
		end
		local char = myChar()
		local hum = char and char:FindFirstChildOfClass("Humanoid")
		local dir = LockOn.dir()
		if hum and hum.MoveDirection.Magnitude > 0.2 and not char:GetAttribute("Flying") then
			dir = hum.MoveDirection -- en el suelo: hacia donde te mueves
		end
		ctx.remotes.Teleport:FireServer(dir)
		ctx.startCooldown(id, CFG.TELEPORT_COOLDOWN)
		return true
	elseif id == "afterimage" then
		if ctx.cooldownLeft(id) > 0 then return true end
		if getKi() < CFG.AFTERIMAGE_COST then
			noKi()
			return true
		end
		ctx.remotes.Teleport:FireServer(nil, "afterimage")
		ctx.startCooldown(id, CFG.AFTERIMAGE_COOLDOWN)
		return true
	elseif Skills.isTransformation(id) then
		transformKey(true)
		return true
	elseif Generic.handles(id) then
		return Generic.press(id)
	elseif id == "fly" then
		toggleFly()
		return true
	elseif id == "ki_charge" then
		setKiHeld(true)
		return true
	elseif Techniques.handles(id) then
		return Techniques.press(id)
	end
	return false
end

function Combat.release(id)
	if Skills.isTransformation(id) then transformKey(false) return true end
	if Techniques.handles(id) then return Techniques.release(id) end
	if id == "kiblast" then
		blastHeld = false
		return true
	elseif id == "ki_charge" then
		setKiHeld(false)
		return true
	end
	return id == "instant_transmission" or id == "afterimage" or Skills.isTransformation(id) or Generic.handles(id) or id == "fly" or PENDING[id] == true
end

-- ═════ Combos: pide al servidor la variante reconocida por Combos.lua ═════
function Combat.useVariant(vid)
	local v = Skills.variants[vid]
	local char = myChar()
	if not v or not char or ctx.busy() or Combat.blocked() or ctx.cooldownLeft(vid) > 0 then return end
	if getKi() < v.ki then noKi() return end
	blastHeld = false
	Combat.faceCamera()
	ctx.remotes.UseVariant:FireServer(vid, camLook())
	ctx.startCooldown(vid, v.cooldown)
	if v.sharedCooldown then -- comparte enfriamiento con su técnica base
		ctx.startCooldown(v.sharedCooldown[1], CFG[v.sharedCooldown[2]] or v.cooldown)
	end
	HUD.Combo(v.name)
end

-- ═════ Cargar ki ═════
function setKiHeld(on)
	local char = myChar()
	if on then
		if kiHeld or ctx.busy() or inClash or ctx.Menu.isOpen or not char then return end
		local hum = char:FindFirstChildOfClass("Humanoid")
		if not hum or hum.Health <= 0 then return end
		kiHeld = true
		blastHeld = false
		ctx.lock(char)
		ctx.remotes.KiCharge:FireServer(true)
	else
		if not kiHeld then return end
		kiHeld = false
		ctx.remotes.KiCharge:FireServer(false)
		if char then ctx.unlock(char) end
	end
	HUD.SetActive("ki", kiHeld)
end

function toggleFly()
	local char = myChar()
	if not char or ctx.busy() or inClash then return end
	if char:GetAttribute("Flying") then
		ctx.remotes.FlyToggle:FireServer(false)
	elseif getKi() < CFG.FLY_MIN_KI then
		noKi()
	else
		ctx.remotes.FlyToggle:FireServer(true)
	end
end

-- escena = true: transformación con la animación completa; si no, al instante
function toggleTransformation(escena)
	local char = myChar()
	if not char or ctx.busy() or inClash then return end
	if char:GetAttribute("SSJ") or char:GetAttribute("Kaioken") then
		ctx.remotes.Transform:FireServer(false)
		return
	end
	local form = ctx.Menu and ctx.Menu.bindings and ctx.Menu.bindings["Transform"]
	if not (form and Skills.isTransformation(form)) then
		HUD.Toast("No tienes ninguna transformación equipada (equípala en el menú)", Color3.fromRGB(150, 168, 205))
		return
	end
	local need = Skills.formInfo(form, CFG).minKi
	if getKi() < need then
		HUD.Toast(string.format("Necesitas %d de ki para transformarte", need), Color3.fromRGB(255, 190, 90))
		return
	end
	ctx.remotes.Transform:FireServer(true, form, escena == true)
end

-- Un toque: transformación al instante. Mantener: con la animación completa.
-- En Controles se puede fijar que salga siempre o nunca.
local MANTENER = 0.35
local pulsada, avisado = nil, false
function transformKey(began)
	if not began then
		if pulsada then
			pulsada = nil
			toggleTransformation(false)
			if not avisado and not Controls.prefs.escena then
				avisado = true
				local tecla = Controls.label("Transform")
				HUD.Toast(tecla ~= "" and ("Mantén [" .. tecla .. "] para transformarte con la animación") or "Mantén el botón para transformarte con la animación", Color3.fromRGB(255, 220, 120))
			end
		end
		return
	end
	local char = myChar()
	if not char or inClash then return end
	local modo = Controls.prefs.escena
	if modo or char:GetAttribute("SSJ") or char:GetAttribute("Kaioken") then -- volver a la normalidad no espera
		pulsada = nil
		toggleTransformation(modo == "siempre")
		return
	end
	local mia = {}
	pulsada = mia
	task.delay(MANTENER, function()
		if pulsada ~= mia then return end
		pulsada = nil
		toggleTransformation(true)
	end)
end

-- Transformación recién desbloqueada: la escena sale sola en cuanto el jugador está libre.
local despertando = 0
local function despertar(id)
	despertando += 1
	local mio, t0, libre = despertando, os.clock(), 0
	task.wait(2.6) -- que se vea antes la subida de nivel
	while despertando == mio do
		local char = myChar()
		local hum = char and char:FindFirstChildOfClass("Humanoid")
		local puesta = ctx.Menu and ctx.Menu.bindings and ctx.Menu.bindings["Transform"] == id
		if not puesta and os.clock() - t0 > 20 then return end -- eligió otra: ésta saldrá la primera vez que la use
		local ok = puesta and hum and hum.Health > 0 and not ctx.busy() and not inClash and not kiHeld and not ctx.Menu.isOpen
			and workspace.CurrentCamera.CameraType == Enum.CameraType.Custom
			and not player.PlayerGui:FindFirstChild("MenuPrincipal")
			and not game:GetService("Lighting"):GetAttribute("CieloOcupado")
		libre = ok and libre + 1 or 0
		if libre >= 3 then
			if char:GetAttribute("SSJ") or char:GetAttribute("Kaioken") then -- venía con otra forma
				ctx.remotes.Transform:FireServer(false)
				task.wait(0.7)
			end
			local ab = Abilities.get(id)
			HUD.Toast("¡Has despertado " .. (ab and ab.name or id) .. "!", Color3.fromRGB(255, 220, 120))
			ctx.remotes.Transform:FireServer(true, id, true)
			return
		end
		task.wait(0.3)
	end
end

-- Quita o devuelve el aura de la transformación (para todos). El resto de la forma sigue igual.
local ultimaAura = 0
local function toggleAura()
	local char = myChar()
	if not char or os.clock() - ultimaAura < 0.25 then return end
	if not (char:GetAttribute("SSJ") or char:GetAttribute("Kaioken")) then
		HUD.Toast("El aura se puede quitar estando transformado", Color3.fromRGB(150, 168, 205))
		return
	end
	ultimaAura = os.clock()
	local ocultar = not char:GetAttribute("SinAura")
	game:GetService("ReplicatedStorage").KamehamehaRemotes.AuraVisible:FireServer(ocultar)
	HUD.Toast(ocultar and "Aura oculta" or "Aura visible", Color3.fromRGB(255, 220, 120))
end

-- ═════ Choque de haces ═════
local function mash()
	if not inClash then return end
	ctx.remotes.ClashMash:FireServer()
	HUD.ClashPulse()
end
-- Respuesta al ¡AHORA!: el servidor decide si entró a tiempo
local lastSurge = 0
local function surge()
	if not inClash or os.clock() - lastSurge < 0.16 then return end
	lastSurge = os.clock()
	ctx.remotes.ClashMash:FireServer("surge")
end

local MASH_KEYS = {
	[Enum.KeyCode.Q] = true, [Enum.KeyCode.E] = true, [Enum.KeyCode.R] = true, [Enum.KeyCode.F] = true,
	[Enum.KeyCode.Space] = true,
}

-- cómo se ve cada ataque en el choque: {claro, fuerte, grosor}
local GROSOR = {kamehameha = 1, final_flash = 1.3, galick_gun = 1, masenko = 0.9, death_beam = 0.5}
local function estiloDe(ch, id)
	if id == "kamehameha" then
		local k = Utils.kiFor(ch)
		return {k.CYAN, k.BLUE, GROSOR.kamehameha}
	end
	local ab = Abilities.get(id)
	local col = id == "final_flash" and CFG.GOLD or ab and ab.color or CFG.CYAN
	local h, s, v = col:ToHSV()
	return {col:Lerp(CFG.WHITE, 0.15), Color3.fromHSV(h, math.clamp(s * 1.5, 0, 1), v), GROSOR[id] or 0.9}
end
local posando = {} -- personajes con la pose de palmas del choque
local colorGana = {} -- [personaje] = color con el que estalla si gana

local function onClashStart(charA, charB, pA, pB, t, dur, powerA, powerB, idA, idB)
	if not charA or not charB then return end
	dur = tonumber(dur) or CFG.CLASH_DURATION
	for i, ch in ipairs({charA, charB}) do
		local power = (i == 1) and (tonumber(powerA) or 1) or (tonumber(powerB) or 1)
		local rec = ctx.activeBeams[ch]
		local id = (i == 1 and idA or idB) or "kamehameha"
		if rec then
			-- ya estaba disparando: su haz normal se sustituye por el del choque
			rec.cancelled = true
			ctx.activeBeams[ch] = nil
			if rec.folder then rec.folder:Destroy() end
		else
			-- estaba cargando: pasa directo a disparar
			local finish = ctx.activeCharges[ch]
			if finish then
				ctx.activeCharges[ch] = nil
				pcall(finish)
			end
			Sounds.playBeam(ch, power)
			local pose = ctx.activePoses[ch]
			if pose then pcall(pose.fire, dur + 1, power) end
		end
		if id ~= "kamehameha" then
			posando[ch] = true
			Techniques.stopCharge(ch)
			Poses.release(ch, "ffCharge")
			Poses.play(ch, "ffFire", {dur = dur + 1.2, durMul = (dur + 1.2) / 2.6}) -- palmas al frente mientras dure
		end
	end

	Camera.BloomFadeOut(0.2) -- sin brillo extra: de lado se quema la imagen y no se distinguen los dos haces
	local me = myChar()
	idA, idB = idA or "kamehameha", idB or "kamehameha"
	local estA, estB = estiloDe(charA, idA), estiloDe(charB, idB)
	colorGana = {[charA] = estA[1], [charB] = estB[1]}
	Clash.Start(pA, pB, t, me == charB, me == charA or me == charB, estA, estB)

	if me == charA or me == charB then
		inClash = {isA = (me == charA), id = me == charA and idA or idB}
		ctx.lock(me)
		blastHeld = false
		ctx.localFired()
		ctx.setBusy(inClash.id)
		local rival = (me == charA) and charB or charA
		local rp, rh = Players:GetPlayerFromCharacter(rival), rival:FindFirstChildOfClass("Humanoid")
		HUD.ClashShow(rp and rp.DisplayName or (rh and rh.DisplayName) or rival.Name, dur, {
			mio = Abilities.get(inClash.id), suyo = Abilities.get(inClash.isA and idB or idA),
			colMio = (inClash.isA and estA or estB)[2], colSuyo = (inClash.isA and estB or estA)[2],
		})
		HUD.ClashSet(inClash.isA and t or (1 - t))
		Camera.Shake(dur, 0.22, 1.2)
		UI.Shout("", false) -- quita el grito del ataque: caía encima de la barra del choque
		Extras.screenFlash(CFG.WHITE, 0.6, 0.03, 0.4)
	end
end

local function onClashUpdate(charA, t, event, who)
	if type(t) ~= "number" then return end
	Clash.Update(t)
	if event == "surge" then Clash.Surge(who == charA) end
	if not inClash or (charA == myChar()) ~= inClash.isA then return end -- es el choque de otros
	HUD.ClashSet(inClash.isA and t or (1 - t))
	if event == "open" then
		HUD.ClashPrompt(tonumber(who) or 0.8)
	elseif event == "surge" then
		local mine = (who == myChar())
		HUD.ClashResult(mine and "hit" or "rival")
		Camera.Shake(0.35, mine and 0.5 or 0.3, 1.4)
		if mine then Extras.screenFlash(CFG.WHITE, 0.3, 0.02, 0.2) end
	elseif event == "early" and who == myChar() then
		HUD.ClashResult("early")
	end
end

local function onClashEnd(charA, charB, winnerChar, pos)
	Clash.End(winnerChar == charA, function()
		if typeof(pos) == "Vector3" then
			Sounds.playImpact(pos, 1)
			Impact.Play(pos, 1, nil, winnerChar and (colorGana[winnerChar] or winnerChar:GetAttribute("KiColor"))) -- estalla con el color del que gana
		end
	end)
	-- los dos aguantan la pose hasta que el rayo ganador termina de barrer
	local este = inClash
	task.delay(Clash.BARRIDO, function()
	for _, ch in ipairs({charA, charB}) do
		if ch then
			Sounds.stopBeam(ch)
			local pose = ctx.activePoses[ch]
			if pose then
				ctx.activePoses[ch] = nil
				pcall(pose.restore, 0.35)
			end
			if posando[ch] then -- suelta la pose
				posando[ch] = nil
				Poses.play(ch, "ffFire", {dur = 0.12, durMul = 0.12 / 2.6})
			end
			ctx.unlock(ch)
		end
	end
	if inClash and inClash == este then
		local won, idMio = (winnerChar == myChar()), inClash.id
		inClash = nil
		HUD.ClashHide()
		ctx.localDone()
		if idMio == "kamehameha" then ctx.startCooldown("kamehameha", CFG.cooldownAfter(1))
		elseif idMio == "final_flash" then ctx.startCooldown("final_flash", CFG.FF_COOLDOWN) end
		Camera.BloomFadeOut(0.8)
		Camera.CinematicEnd()
		HUD.Toast(won and "¡GANASTE EL CHOQUE!" or "Perdiste el choque...", won and Color3.fromRGB(120, 255, 170) or Color3.fromRGB(255, 120, 110))
	end
	end)
end

-- ═════ Init ═════
function Combat.Init(context)
	ctx = context
	Clash.alCortar = function() UI.SpeedLines(0.45, 0.8) end
	local R = ctx.remotes

	Aura.Init(ctx)
	MotionFX.Init()
	Fly.Init(function() -- doble salto
		if ctx.Menu.isOpen or Combat.blocked() then return end
		toggleFly()
	end)
	Techniques.Init(ctx, Combat)
	Poses.Init(R, CFG)
	Generic.Init(ctx, Combat)
	HUD.onAttack = function() Generic.melee() Generic.meleeUp() end -- táctil: toque = golpe normal
	HUD.onGuard = Generic.setGuard
	R.Denied.OnClientEvent:Connect(function()
		if myChar() then Poses.release(myChar(), "ffCharge") end
	end)

	HUD.onKi  = setKiHeld
	Sprint.Init(function(char, hum)
		if hum.WalkSpeed <= 0 or Generic.isGuarding() then return end -- cargando o cubriéndose no se corre
		local want = Combat.baseSpeed(char)
		if math.abs(hum.WalkSpeed - want) > 0.05 then hum.WalkSpeed = want end
	end)
	HUD.onRun = function() -- táctil: un toque corre, otro toque para
		Sprint.set(not Sprint.active)
		HUD.SetActive("run", Sprint.active)
	end
	HUD.onSSJ = transformKey
	HUD.onAura = toggleAura
	HUD.onSurge = surge
	LockOn.wantsFace = function() return ctx.charging() or Techniques.isCharging() end
	LockOn.Init()

	local function updateTransformHUD()
		local form = ctx.Menu and ctx.Menu.bindings and ctx.Menu.bindings["Transform"]
		local ab = form and Abilities.get(form)
		if ab then
			HUD.SetTransformInfo(Abilities.shortName[form] or ab.name:upper(), ab.color)
		else
			HUD.SetTransformInfo("—", Color3.fromRGB(150, 168, 205)) -- ninguna equipada
		end
	end
	updateTransformHUD()
	if ctx.Menu then
		local oldChange = ctx.Menu.onBindingsChanged
		ctx.Menu.onBindingsChanged = function(b)
			if oldChange then oldChange(b) end
			updateTransformHUD()
		end
	end

	-- Choque de haces: cualquier tecla, botón del mando, clic o toque cuenta
	UserInputService.InputBegan:Connect(function(input)
		if not inClash then return end
		local t = input.UserInputType
		if input.KeyCode == Enum.KeyCode.Space or input.KeyCode == Enum.KeyCode.ButtonA then surge() return end
		if t == Enum.UserInputType.Keyboard or t == Enum.UserInputType.MouseButton1 or t == Enum.UserInputType.Touch
			or (t.Name:sub(1, 7) == "Gamepad" and input.KeyCode.Name:sub(1, 10) ~= "Thumbstick") then
			mash()
		end
	end)

	-- Acciones fijas (teclas / botones configurables en Controls)
	Controls.onAction(function(action, began)
		if action == "Sprint" then Sprint.set(began) return end
		if action == "Guard" and not began then Generic.setGuard(false) end
		if action == "Attack" and not began then Generic.meleeUp() end
		if action == "Transform" and not began then transformKey(false) end
		if action == "KiCharge" then
			if not began then setKiHeld(false) elseif not inClash then setKiHeld(true) end
		elseif began and not inClash then
			if ctx.Menu.isOpen then -- con el menú abierto no se pelea; G lo cierra y te transforma
				if action == "Transform" and not Controls.capturing() then
					ctx.Menu.Close()
					task.delay(0.9, function() if not ctx.Menu.isOpen then toggleTransformation(Controls.prefs.escena == "siempre") end end)
				end
			elseif action == "Fly" then toggleFly()
			elseif action == "Attack" then Generic.meleeDown()
			elseif action == "Guard" then Generic.setGuard(true)
			elseif action == "Transform" then transformKey(true)
			elseif action == "Aura" then toggleAura()
			end
		end
	end)

	-- estado del propio personaje: botones encendidos y velocidad
	local function onChar(char)
		kiHeld, blastHeld = false, false
		HUD.SetActive("ki", false)
		HUD.SetActive("ssj", false)
		local function updateTransformState()
			local active = char:GetAttribute("SSJ") == true or char:GetAttribute("Kaioken") == true
			HUD.SetActive("ssj", active)
			HUD.SetAura(active, not char:GetAttribute("SinAura"))
			if ctx.busy() ~= "transform" then
				local hum = char:FindFirstChildOfClass("Humanoid")
				if hum and hum.WalkSpeed > 0 then hum.WalkSpeed = Combat.baseSpeed(char) end
			end
		end
		char:GetAttributeChangedSignal("SSJ"):Connect(updateTransformState)
		char:GetAttributeChangedSignal("SinAura"):Connect(updateTransformState)
		char:GetAttributeChangedSignal("Kaioken"):Connect(updateTransformState)
		updateTransformState()
	end
	player.CharacterAdded:Connect(onChar)
	player:GetAttributeChangedSignal("VelAdmin"):Connect(function() -- /velocidad
		local hum = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
		if hum and hum.WalkSpeed > 0 then hum.WalkSpeed = Combat.baseSpeed(player.Character) end
	end)
	player:GetAttributeChangedSignal("Raza"):Connect(function() -- la raza puede llegar después del cuerpo
		local hum = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
		if hum and hum.WalkSpeed > 0 then hum.WalkSpeed = Combat.baseSpeed(player.Character) end
	end)
	if player.Character then onChar(player.Character) end

	R.KiBlastFx.OnClientEvent:Connect(function(char, origin, hitPos, travel)
		if typeof(origin) ~= "Vector3" or typeof(hitPos) ~= "Vector3" then return end
		local tint = char and ((char:GetAttribute("Kaioken") and (CFG.CRIMSON or Color3.fromRGB(255, 35, 45))) or (char:GetAttribute("SSJ") and Skills.formInfo(char:GetAttribute("Form") or "ssj", CFG).color) or char:GetAttribute("KiColor")) or nil
		Moves.KiBlast(origin, hitPos, tonumber(travel) or 0.2, tint)
	end)
	R.TeleportFx.OnClientEvent:Connect(function(char, from, to, kind)
		if typeof(from) ~= "Vector3" or typeof(to) ~= "Vector3" then return end
		if kind == "afterimage" then
			Moves.Afterimage(char, from, to)
		else
			Moves.Teleport(from, to, char)
		end
	end)
	R.DamageNumber.OnClientEvent:Connect(HUD.DamageNumber)
	R.Notice.OnClientEvent:Connect(function(kind, a, b, c)
		if kind == "noki" then noKi()
		elseif kind == "kill" then HUD.Kill(tostring(a), tonumber(b) or 0)
		elseif kind == "levelup" then
			local names = {}
			for _, id in ipairs(type(b) == "table" and b or {}) do
				local ab = Abilities.get(id)
				if ab then names[#names + 1] = ab.name end
			end
			local extra = {}
			if (tonumber(a) or 1) % Skills.BONUS_EVERY == 0 then extra[#extra + 1] = string.format("+%d en todas las estadísticas", Skills.BONUS_STATS) end
			if (tonumber(c) or 0) > 0 then extra[#extra + 1] = string.format("Tienes %d puntos de estadística", c) end
			if #names > 0 then extra[#extra + 1] = "Desbloqueaste: " .. table.concat(names, ", ") end
			MotionFX.levelUp(a, extra)
		elseif kind == "despertar" then task.spawn(despertar, a)
		elseif kind == "needair" then HUD.Toast("Solo se puede usar en el aire", Color3.fromRGB(255, 190, 90))
		elseif kind == "lowhealth" then HUD.Toast("Te queda muy poca vida para eso", Color3.fromRGB(255, 120, 110))
		elseif kind == "mastery" then
			local ab = Abilities.get(a)
			HUD.Toast(string.format("Maestría de %s: nivel %s", ab and ab.name or tostring(a), tostring(b)), Color3.fromRGB(120, 255, 170))
		elseif kind == "variantfail" then
			-- el servidor no ejecutó el combo: se devuelve el enfriamiento local
			if b ~= "cooldown" and type(a) == "string" then
				ctx.startCooldown(a, 0)
				local v = Skills.variants[a]
				if v and v.sharedCooldown then ctx.startCooldown(v.sharedCooldown[1], 0) end
			end
			if b == "notarget" then HUD.Toast("No hay ningún enemigo delante", Color3.fromRGB(255, 190, 90))
			elseif b == "noki" then noKi()
			elseif b == "locked" then HUD.Toast("Ese combo aún no está desbloqueado", Color3.fromRGB(255, 190, 90))
			end
		elseif kind == "notequipped" then HUD.Toast("Esa técnica no está equipada", Color3.fromRGB(255, 190, 90))
		end
	end)
	R.Denied.OnClientEvent:Connect(function(reason)
		if reason == "noki" then noKi()
		elseif reason == "notequipped" then HUD.Toast("Esa técnica no está equipada", Color3.fromRGB(255, 190, 90))
		elseif reason == "moved" then HUD.Toast("¡Te interrumpieron la carga!", Color3.fromRGB(255, 120, 110))
		end
		if kiHeld then setKiHeld(false) end
	end)
	R.ClashStart.OnClientEvent:Connect(onClashStart)
	R.ClashUpdate.OnClientEvent:Connect(onClashUpdate)
	R.ClashEnd.OnClientEvent:Connect(onClashEnd)
end

return Combat
