--[[
====================================================
Kamehameha / Pose.lua  (ModuleScript)  — v2
====================================================
Animación procedural en 4 tiempos, con transiciones suaves
(antes había un salto brusco de CARGA a DISPARO):

 1. CARGA      : postura baja que se va HUNDIENDO con el progreso,
                 manos en cuenco a la cadera, temblor creciente.
 2. ANTICIPA   : (último 12% de la carga) el cuerpo se echa hacia
                 atrás, brazos más atrás — como tomar impulso.
 3. DISPARO    : empuje explosivo con overshoot (los brazos se pasan
                 un poco y vuelven), embestida y retroceso vivo.
 4. RESTAURAR  : vuelve a neutro con suavizado.

v3: animación de Blender (Kameha_R15) manda; la carga variable (Q) controla en qué
punto de la animación está; la capa procedural queda solo como respaldo si la animación no carga.
Soporta R15 y R6. Si hay ANIMATION_ID válido se reproduce debajo
como base y la capa procedural se mezcla encima.
]]

local RunService = game:GetService("RunService")
local CFG = require(script.Parent.Config)
local Poses = require(script.Parent.Poses)

local Pose = {}

local ANIMATION_ID = "rbxassetid://124003388406993"
local ANIMATION_ID_R6 = "rbxassetid://108437429836783" -- animación R6 (Blender, 60 fps)
local ANIMATION_ID_R6_V2 = "rbxassetid://130395369164451" -- animación R6 nueva (Kameha_R6_v2_Blender, 60 fps); si se deja vacío se usa la anterior

local A = CFrame.Angles
local rad = math.rad

local function smooth(x) x = math.clamp(x, 0, 1); return x*x*(3 - 2*x) end
local function easeOutBack(x)
	x = math.clamp(x, 0, 1)
	local c1, c3 = 1.9, 2.9
	return 1 + c3*(x-1)^3 + c1*(x-1)^2
end

local function getMotors(character)
	local m = {}
	local hum = character:FindFirstChildOfClass("Humanoid")
	m.isR15 = (hum and hum.RigType == Enum.HumanoidRigType.R15)

	local function joint(partName, jointName)
		local p = character:FindFirstChild(partName)
		return p and p:FindFirstChild(jointName)
	end

	if m.isR15 then
		local lowerTorso = character:FindFirstChild("LowerTorso")
		local root = character:FindFirstChild("HumanoidRootPart")
		m.rootJoint = (lowerTorso and lowerTorso:FindFirstChild("Root")) or (root and root:FindFirstChild("RootJoint"))
		m.waist     = joint("UpperTorso", "Waist")
		m.neck      = joint("Head", "Neck")
		m.rShoulder = joint("RightUpperArm", "RightShoulder")
		m.lShoulder = joint("LeftUpperArm",  "LeftShoulder")
		m.rElbow    = joint("RightLowerArm", "RightElbow")
		m.lElbow    = joint("LeftLowerArm",  "LeftElbow")
		m.rWrist    = joint("RightHand", "RightWrist")
		m.lWrist    = joint("LeftHand",  "LeftWrist")
		m.rHip      = joint("RightUpperLeg", "RightHip")
		m.lHip      = joint("LeftUpperLeg",  "LeftHip")
		m.rKnee     = joint("RightLowerLeg", "RightKnee")
		m.lKnee     = joint("LeftLowerLeg",  "LeftKnee")
	else
		local torso = character:FindFirstChild("Torso")
		local root  = character:FindFirstChild("HumanoidRootPart")
		m.rootJoint = root and root:FindFirstChild("RootJoint")
		m.neck      = torso and torso:FindFirstChild("Neck")
		m.rShoulder = torso and torso:FindFirstChild("Right Shoulder")
		m.lShoulder = torso and torso:FindFirstChild("Left Shoulder")
		m.rHip      = torso and torso:FindFirstChild("Right Hip")
		m.lHip      = torso and torso:FindFirstChild("Left Hip")
	end
	return m
end

-- Mezcla dos tablas de poses {nombreDeJoint = CFrame}
local function blendPose(a, b, t)
	local out = {}
	for k, v in pairs(a) do
		out[k] = b[k] and v:Lerp(b[k], t) or v
	end
	for k, v in pairs(b) do
		if not out[k] then out[k] = v end
	end
	return out
end

-- ───────── Poses R15 ─────────
-- Postura de carga: p = 0..1 (se hunde y se tensa con el progreso)
local function chargePose(p, breath, jit)
	local depth = 0.30 + 0.30 * p
	return {
		rootJoint = CFrame.new(0, -depth + breath*0.3, 0.05*p) * A(rad(6 + 4*p), rad(20), 0),
		lHip      = A(rad(36 + 8*p), rad(-14), rad(-12)),
		lKnee     = A(rad(-54 - 10*p), 0, 0),
		rHip      = A(rad(-22 - 4*p), rad(18), rad(14)),
		rKnee     = A(rad(-40 - 6*p), 0, 0),
		waist     = A(rad(-8 - 4*p + breath*15), rad(28 + 6*p), rad(4)),
		neck      = A(rad(6), rad(-26 - 4*p), 0),
		-- BRAZOS: ángulos resueltos con cinemática directa del rig R15 para
		-- que ambas manos queden a los LADOS de la esfera de ki. Al crecer la
		-- esfera (p: 0 -> 1) las manos se separan (0.9 -> 2.5 studs) y se
		-- adelantan (1.3 -> 2.0 studs), como sosteniéndola.
		rShoulder = A(rad(-5.7 + 31.1*p + breath*10), rad(19.2 - 29.0*p), rad(-5.2 + 5.0*p + jit*8)),
		rElbow    = A(rad(106.9 - 30.5*p), 0, 0),
		rWrist    = A(rad(-10), rad(22), 0),
		lShoulder = A(rad(-5.7 + 31.1*p + breath*10), rad(-19.2 + 29.0*p), rad(5.2 - 5.0*p - jit*8)),
		lElbow    = A(rad(106.9 - 30.5*p), 0, 0),
		lWrist    = A(rad(-10), rad(-22), 0),
	}
end

-- Signos medidos en este juego (ver Poses.lua): rootJoint/cintura X+ = ATRÁS,
-- cuello X+ = arriba, hombro derecho Z- = hacia adentro.

-- Anticipación: se echa hacia atrás justo antes de soltar
local ANTICIPATE = {
	rootJoint = CFrame.new(0, -0.68, 0.22) * A(rad(6), rad(26), 0),
	lHip      = A(rad(46), rad(-14), rad(-14)),
	lKnee     = A(rad(-66), 0, 0),
	rHip      = A(rad(-30), rad(20), rad(16)),
	rKnee     = A(rad(-48), 0, 0),
	waist     = A(rad(10), rad(38), rad(4)),
	neck      = A(rad(-6), rad(-34), 0),
	-- manos recogidas hacia el cuerpo, siguen sosteniendo la esfera
	rShoulder = A(rad(-18), rad(-4), rad(-2)),
	rElbow    = A(rad(104), 0, 0),
	rWrist    = A(rad(-14), rad(22), 0),
	lShoulder = A(rad(-18), rad(4), rad(2)),
	lElbow    = A(rad(104), 0, 0),
	lWrist    = A(rad(-14), rad(-22), 0),
}

-- Disparo: doble empuje de palmas con embestida
local function firePose(recoil, rY, lunge)
	return {
		rootJoint = CFrame.new(0, -0.38, -0.50 * lunge) * A(rad(-10 * lunge + recoil*10), rY*3, 0),
		lHip      = A(rad(50), rad(-8), 0),
		lKnee     = A(rad(-64), 0, 0),
		rHip      = A(rad(-28), rad(12), 0),
		rKnee     = A(rad(-20), 0, 0),
		waist     = A(rad(-12 * lunge + recoil*12), rY*4, 0),
		neck      = A(rad(16), 0, 0),
		-- palmas juntas al frente: Z hacia adentro (derecho -, izquierdo +)
		rShoulder = A(rad(90 + recoil*8), 0, rad(-11)),
		rElbow    = A(rad(8), 0, 0),
		rWrist    = A(rad(-55), 0, 0),
		lShoulder = A(rad(90 + recoil*8), 0, rad(11)),
		lElbow    = A(rad(8), 0, 0),
		lWrist    = A(rad(-55), 0, 0),
	}
end

-- R6 simple
local R6_CHARGE = {
	rootJoint = A(0, rad(25), 0),
	rShoulder = A(rad(-45), rad(-15), rad(30)),
	lShoulder = A(rad(-25), rad(35), rad(-30)),
}
local R6_FIRE = {
	rootJoint = A(rad(15), 0, 0),
	rShoulder = A(rad(90), rad(-5), 0),
	lShoulder = A(rad(90), rad(5), 0),
}

-- Precarga de las animaciones: así la primera carga no arranca ~0.5 s tarde mientras se descargan
task.spawn(function()
	local list = {}
	for _, id in ipairs({ANIMATION_ID, ANIMATION_ID_R6, ANIMATION_ID_R6_V2}) do
		if id ~= "" then
			local a = Instance.new("Animation")
			a.AnimationId = id
			table.insert(list, a)
		end
	end
	pcall(function() game:GetService("ContentProvider"):PreloadAsync(list) end)
end)

-- Cuerpo R6: animación hecha en Blender (clips 18 a 23 de Golpes.lua)
local Golpes = require(script.Parent.Golpes)
-- Cara de pelea: dientes apretados al cargar y grito al disparar. Es una boca puesta encima de la cara que eligió el jugador.
local BOCA = {dientes = "rbxassetid://78796458474086", grito = "rbxassetid://72293049980727"}
task.spawn(function()
	local list = {}
	for _, id in BOCA do
		local d = Instance.new("Decal")
		d.Texture = id
		list[#list + 1] = d
	end
	pcall(function() game:GetService("ContentProvider"):PreloadAsync(list) end)
end)
local function ponerBoca(character)
	local iris = character:FindFirstChild("Iris", true) -- solo las caras del creador
	local cara = iris and iris.Parent
	if not (cara and cara:IsA("BasePart")) then return function() end end
	local d = Instance.new("Decal")
	d.Name, d.Face, d.ZIndex, d.Transparency, d.Texture = "BocaKi", Enum.NormalId.Front, 3, 1, BOCA.dientes
	d.Parent = cara
	return function(cual) -- nil = quitar
		if not cual then d:Destroy() return end
		if d.Texture ~= BOCA[cual] then d.Texture = BOCA[cual] end
		d.Transparency = 0
	end
end
Pose.boca = ponerBoca

local function playR6(character, m, chargeTime)
	local unclaim = Poses.claim(character)
	local root = character:FindFirstChild("HumanoidRootPart")
	local e = {t0 = os.clock(), carga = chargeTime}
	local w, conn = 0, nil
	local boca = ponerBoca(character)
	local function fin()
		if conn then boca() end
		if conn then conn:Disconnect() conn = nil unclaim() end
	end
	conn = RunService.Stepped:Connect(function(_, dt)
		if not character.Parent then fin() return end
		local now = os.clock()
		local pose = Golpes.kame(e, now, m, character:GetAttribute("Flying") == true)
		if pose and not e.tr then
			if e.tf then boca("grito") elseif now - e.t0 > 0.7 then boca("dientes") end
		elseif e.tr and now - e.tr > 0.12 then
			boca() -- vuelve a su cara
		end
		local anda = e.tr and root and (root.AssemblyLinearVelocity * Vector3.new(1, 0, 1)).Magnitude > 2
		if anda then w -= dt * 7 elseif e.tr then w = math.min(w, (e.tr + Golpes.dur(23) - now) / 0.12) else w = math.min(w + dt * 12, 1) end
		if not pose or w <= 0 then fin() return end
		for n, j in m do
			if pose[n] then j.Transform = j.Transform:Lerp(pose[n], math.min(w, 1)) end
		end
	end)
	local function fire(_, power, mira)
		if e.tf or e.tr then return 0 end
		e.tf, e.pw, e.mira = os.clock(), power or 1, math.clamp(mira or 0, -0.9, 0.9)
		return Golpes.KAME_GOLPE
	end
	local function restore()
		if not e.tr then e.tr = os.clock() end
	end
	return fire, restore
end

function Pose.Play(character, chargeTime)
	chargeTime = chargeTime or CFG.CHARGE_TIME or 4.0
	local hum6 = character:FindFirstChildOfClass("Humanoid")
	if hum6 and hum6.RigType == Enum.HumanoidRigType.R6 then
		local m6 = Poses.jointsR6(character)
		local listo = m6 ~= nil
		for _, n in {"rootJoint", "neck", "rShoulder", "lShoulder", "rHip", "lHip"} do
			if not (m6 and m6[n] and m6[n]:IsA("Motor6D")) then listo = false end
		end
		if listo then return playR6(character, m6, chargeTime) end
	end

	local humanoid = character:FindFirstChildOfClass("Humanoid")
	local animator = humanoid and humanoid:FindFirstChildOfClass("Animator")
	local m = getMotors(character)
	local unclaim = Poses.claim(character) -- Poses.lua se aparta mientras esta pose controla el cuerpo

	local track
	local ANIM = (humanoid and humanoid.RigType == Enum.HumanoidRigType.R6) and (ANIMATION_ID_R6_V2 ~= "" and ANIMATION_ID_R6_V2 or ANIMATION_ID_R6) or ANIMATION_ID
	if animator and ANIM and ANIM ~= "" then
		pcall(function()
			local animObj = Instance.new("Animation")
			animObj.AnimationId = ANIM
			track = animator:LoadAnimation(animObj)
			track.Priority = Enum.AnimationPriority.Action4
			track.Looped = false
			track:Play(0.15)
		end)
	end

	local state = "CHARGE"
	local weight, targetWeight = 0.0, 1.0
	local t0 = tick()
	local fireT0 = 0
	local firePower = 1
	local fireDur = 3
	local conn
	-- Pose procedural propia por articulación. El Animator reescribe
	-- Motor6D.Transform cada frame, así que NO se puede hacer lerp desde
	-- j.Transform (quedaba a ~20% de la pose y temblando). Se persigue la
	-- pose objetivo en `cur` y se mezcla sobre la animación con `weight`.
	local cur = {}
	for name, j in pairs(m) do
		if typeof(j) == "Instance" then cur[name] = CFrame.new() end
	end
	local function apply()
		for name, j in pairs(m) do
			if typeof(j) == "Instance" and cur[name] then
				j.Transform = j.Transform:Lerp(cur[name], weight)
			end
		end
	end

	-- ───────── v3: animación de Blender dirigida por la carga ─────────
	-- Tiempos (s) de la animación a 24 fps: frame f -> (f-1)/24
	local function T(f) return (f - 1) / 24 end
	local T_HOLD, T_COIL, T_RELEASE = T(30), T(66), T(70)   -- fin de entrada / máximo repliegue / golpe
	local T_LOOP_A, T_LOOP_B, T_RECOVER = T(85), T(118), T(120) -- tramo del haz / inicio de recuperación
	local isR6anim = not m.isR15
	local T_FREEZE = 145 / 60
	if isR6anim then
		-- animación R6 (60 fps): fin de entrada / manos juntas al costado (carga 100%) / golpe; termina en la pose de disparo
		T_HOLD, T_COIL, T_RELEASE = 55 / 60, 120 / 60, 140 / 60
		if ANIMATION_ID_R6_V2 ~= "" then
			-- animación V2 (60 fps): 0-1 s brazos al frente, 1-2.25 s los lleva al costado (carga), 2.3-3.3 s empuje
			T_HOLD, T_COIL, T_RELEASE, T_FREEZE = 60 / 60, 135 / 60, 178 / 60, 198 / 60
		end
	end
	local animTP, dir, pingpong, hitT0 = 0, 1, false, nil
	local recoverActive, speedSet = false, false
	local prevBase, prevOut = {}, {}

	local function animMode()
		return track ~= nil and (track.Length > 0 or (tick() - t0) < 1.5)
	end

	-- Suma efectos pequeños (respiración, temblor, sacudidas) SOBRE la animación sin acumularse
	local function applyAdd(add)
		for name, delta in pairs(add) do
			local j = m[name]
			if typeof(j) == "Instance" then
				local t = j.Transform
				local base = t
				if prevOut[name] and t == prevOut[name] then base = prevBase[name] end
				prevBase[name] = base
				local out = base * delta
				prevOut[name] = out
				j.Transform = out
			end
		end
	end

	local function stepAnim(dt, el)
		if track.Length <= 0 then return end
		if not track.IsPlaying then
			if state == "RESTORE" and not recoverActive then return end
			track:Play(0.1)
			speedSet = false
		end
		if not speedSet then track:AdjustSpeed(0); speedSet = true end
		local add = {}

		if state == "CHARGE" then
			-- el progreso de carga (0..1) recorre la animación: entrada, cuenco a la cadera, repliegue final
			local p = math.clamp(el / chargeTime, 0, 1)
			local goal = isR6anim and T_COIL or (T_HOLD + (T_COIL - T_HOLD) * smooth(p))
			animTP = math.min(animTP + dt, goal)
			local breath = math.sin(el * (6.5 + 4*p)) * (0.012 + 0.01*p)
			local over = math.clamp((el - chargeTime) / (CFG.MAX_HOLD or 1.5), 0, 1)
			local jit = math.noise(el * 18, 0, 0) * (0.01 + 0.025*p) * (1 + over * 3)
			local jolt = 0
			for _, th in ipairs({0.25, 0.5, 0.75, 1.0}) do
				local d = el - th * chargeTime
				if d >= 0 and d < 0.5 then jolt = math.max(jolt, math.exp(-d * 7)) end
			end
			add.rootJoint = CFrame.new(math.noise(el * 30, 1, 0) * 0.04 * over, -jolt * 0.10 + breath * 0.2, 0)
			add.waist = A(rad(breath * 12 - jolt * 5), 0, 0)
			add.rShoulder = A(rad(breath * 8 + jolt * 7), 0, rad(jit * 25))
			add.lShoulder = A(rad(breath * 8 + jolt * 7), 0, rad(-jit * 25))

		elseif state == "FIRE" then
			local pw = firePower
			if animTP < T_RELEASE and not hitT0 then
				-- desde donde esté (carga corta o larga) llega rápido al golpe
				local spd = math.clamp((T_RELEASE - animTP) / 0.10, 1, 14)
				animTP = math.min(animTP + dt * spd, T_RELEASE)
				if animTP >= T_RELEASE then hitT0 = tick() end
			else
				-- haz: avanza hasta el tramo sostenido y luego va y viene suave (sin congelarse)
				local spd = pingpong and 0.85 or 1
				if isR6anim then animTP = math.min(animTP + dt, T_FREEZE) else
				animTP = animTP + dt * dir * spd
				if animTP >= T_LOOP_B then animTP = T_LOOP_B; dir = -1; pingpong = true
				elseif animTP <= T_LOOP_A and dir == -1 then animTP = T_LOOP_A; dir = 1 end
				end
				local ht = tick() - (hitT0 or tick())
				local kick   = (1 + 3 * math.exp(-ht * 3)) * (0.5 + 0.5 * pw)
				local recoil = math.noise(ht * 28, 0, 0) * 0.035 * kick
				local rY     = math.noise(ht * 22, 5.0, 0) * 0.025 * kick
				local climax = smooth((ht - (fireDur - 1.1)) / 0.7)
				local trem   = math.noise(ht * 35, 9, 0) * (0.02 + 0.03 * climax) * pw
				local push   = smooth((ht - 0.25) / 0.9) * pw * 0.25
				add.rootJoint = CFrame.new(0, -0.04 * climax, push - 0.12 * climax * pw + recoil) * A(0, rY * 2, 0)
				add.waist = A(rad(-8 * climax * pw) + recoil * 0.5, rY * 3, 0)
				add.rShoulder = A(trem, 0, trem)
				add.lShoulder = A(trem, 0, -trem)
			end

		else -- RESTORE: reproduce la recuperación de la animación y libera el cuerpo
			if not recoverActive then return end
			if animTP < T_RECOVER then animTP = T_RECOVER end
			animTP = animTP + dt * 1.3
			if animTP >= track.Length - 0.02 then
				recoverActive = false
				track:Stop(0.25)
				task.delay(0.35, function()
					if conn then conn:Disconnect(); conn = nil end
					unclaim()
				end)
				return
			end
		end

		track.TimePosition = math.clamp(animTP, 0, track.Length - 0.01)
		if isR6anim then add.rootJoint = nil; add.waist = nil end
		applyAdd(add)
	end

	conn = RunService.Stepped:Connect(function(_, dt)
		if not character.Parent then
			if conn then conn:Disconnect() end
			unclaim()
			return
		end

		local el = tick() - t0
		weight = weight + (targetWeight - weight) * math.clamp(dt * 8, 0, 1)

		if animMode() then
			targetWeight = 0.0
			stepAnim(dt, el)
			return
		end
		if state ~= "RESTORE" then targetWeight = 1.0 end

		-- Control del AnimationTrack (congela en la pose clave)
		if track and track.IsPlaying and track.Length > 0 then
			local L = track.Length
			if state == "CHARGE" then
				local pos = math.clamp(L * 0.35, 0.2, L - 0.1)
				if track.TimePosition >= pos then track.TimePosition = pos; track:AdjustSpeed(0) end
			elseif state == "FIRE" then
				local pos = math.clamp(L * 0.88, 0.4, L - 0.05)
				if track.TimePosition >= pos then track.TimePosition = pos; track:AdjustSpeed(0) end
			end
		end

		-- RESTAURAR: cada articulación vuelve suavemente a neutro
		if state == "RESTORE" then
			-- el peso baja solo (targetWeight = 0): la pose se funde con la animación normal
			apply()
			if weight <= 0.01 and conn then conn:Disconnect(); conn = nil; unclaim() end
			return
		end

		if weight <= 0.01 then return end

		-- Elegir la pose objetivo de este frame
		local target
		local follow = 14 -- qué tan rápido persigue la pose objetivo

		if m.isR15 then
			if state == "CHARGE" or state == "RESTORE" then
				local p = math.clamp(el / chargeTime, 0, 1)
				local breath = math.sin(el * (6.5 + 4*p)) * (0.02 + 0.015*p)
				local jit = math.noise(el * 18, 0, 0) * (0.015 + 0.03*p)
				-- vibración extra si se aguanta pasado el máximo
				local over = math.clamp((el - chargeTime) / (CFG.MAX_HOLD or 1.5), 0, 1)
				jit = jit * (1 + over * 3)
				target = chargePose(smooth(p), breath, jit)
				-- sacudida al subir de nivel (25 / 50 / 75 %) y al llegar a MAX: golpe hacia abajo
				local jolt = 0
				for _, th in ipairs({0.25, 0.5, 0.75, 1.0}) do
					local d = el - th * chargeTime
					if d >= 0 and d < 0.5 then jolt = math.max(jolt, math.exp(-d * 7)) end
				end
				if jolt > 0.01 then
					target.rootJoint = target.rootJoint * CFrame.new(0, -jolt * 0.14, 0)
					target.waist = target.waist * A(rad(-jolt * 7), 0, 0)
					target.rShoulder = target.rShoulder * A(rad(jolt * 10), 0, 0)
					target.lShoulder = target.lShoulder * A(rad(jolt * 10), 0, 0)
				end
				if over > 0 then
					target.rootJoint = target.rootJoint * CFrame.new(math.noise(el * 30, 1, 0) * 0.05 * over, 0, 0)
				end
				-- Anticipación en el último 12%
				if state == "CHARGE" and p > 0.88 then
					target = blendPose(target, ANTICIPATE, smooth((p - 0.88) / 0.12))
					follow = 18
				end
			else -- FIRE
				local ft = tick() - fireT0
				local pw = firePower
				-- retroceso al salir el haz que se asienta en ~1 s (más fuerte con más potencia)
				local kick   = (1 + 3 * math.exp(-ft * 3)) * (0.5 + 0.5 * pw)
				local recoil = math.noise(ft * 28, 0, 0) * 0.035 * kick
				local rY     = math.noise(ft * 22, 5.0, 0) * 0.025 * kick
				local windup = 0.07 + 0.06 * pw
				if ft < windup then
					-- 1) toma impulso: se echa atrás un instante antes de empujar
					target = {
						rootJoint = ANTICIPATE.rootJoint * CFrame.new(0, 0, 0.12 * pw),
						lHip = ANTICIPATE.lHip, lKnee = ANTICIPATE.lKnee, rHip = ANTICIPATE.rHip, rKnee = ANTICIPATE.rKnee,
						waist = ANTICIPATE.waist * A(rad(6 * pw), 0, 0),
						neck = ANTICIPATE.neck,
						rShoulder = ANTICIPATE.rShoulder, rElbow = ANTICIPATE.rElbow, rWrist = ANTICIPATE.rWrist,
						lShoulder = ANTICIPATE.lShoulder, lElbow = ANTICIPATE.lElbow, lWrist = ANTICIPATE.lWrist,
					}
					follow = 32
				else
					-- 2) empuje explosivo con overshoot
					local k = easeOutBack((ft - windup) / 0.2)
					local base = firePose(recoil, rY, 0.35 + 0.65 * pw)
					-- postura más ancha y firme con más potencia
					base.lHip = base.lHip * A(0, 0, rad(-8 * pw))
					base.rHip = base.rHip * A(0, 0, rad(8 * pw))
					-- el cuerpo es empujado hacia atrás por la fuerza del haz
					local push = smooth((ft - 0.25) / 0.9) * pw * 0.35
					-- clímax: en el último tramo del haz se inclina y empuja con todo
					local climax = smooth((ft - (fireDur - 1.1)) / 0.7)
					base.rootJoint = base.rootJoint * CFrame.new(0, -0.05 * climax, push - 0.25 * climax * pw)
					base.waist = base.waist * A(rad(-8 * climax * pw), 0, 0)
					-- temblor de brazos sosteniendo el haz
					local trem = math.noise(ft * 35, 9, 0) * (0.02 + 0.03 * climax) * pw
					base.rShoulder = base.rShoulder * A(trem, 0, trem)
					base.lShoulder = base.lShoulder * A(trem, 0, -trem)
					target = blendPose(ANTICIPATE, base, k)
					follow = 26
				end
			end

			local alpha = math.clamp(dt * follow, 0, 1)
			for name, cf in pairs(target) do
				if cur[name] then cur[name] = cur[name]:Lerp(cf, alpha) end
			end
			apply()
		else
			local tgt = (state == "FIRE") and R6_FIRE or R6_CHARGE
			local alpha = math.clamp(dt * 10, 0, 1)
			for name, cf in pairs(tgt) do
				if cur[name] then cur[name] = cur[name]:Lerp(cf, alpha) end
			end
			apply()
		end
	end)

	local fireInner
	local function fire(duration, power)
		local hitDelay = 0
		if animMode() and track and track.Length > 0 then
			local rem = math.max(T_RELEASE - animTP, 0)
			hitDelay = 0.1 * math.log(math.max(rem / 0.1, 1)) + math.min(rem, 0.1)
		end
		fireInner(duration, power)
		return hitDelay
	end
	fireInner = function(duration, power)
		firePower = power or 1
		fireDur = duration or 3
		state = "FIRE"
		fireT0 = tick()
		if track then
			track.Looped = false
			if animMode() then
				if not track.IsPlaying then track:Play(0.1); speedSet = false end
				track:AdjustWeight(0.6 + 0.4 * firePower, 0.08)
			elseif not track.IsPlaying then track:Play(0.1) else track:AdjustSpeed(2.5) end
		end
	end

	local function restore(duration)
		local wasFire = (state == "FIRE")
		state = "RESTORE"
		targetWeight = 0.0
		if wasFire and animMode() and m.isR15 then
			recoverActive = true
			return
		end
		if track and track.IsPlaying then track:Stop(duration or 0.35) end
		task.delay((duration or 0.35) + 0.4, function()
			if conn then conn:Disconnect(); conn = nil end
			unclaim()
		end)
	end

	return fire, restore
end

return Pose
