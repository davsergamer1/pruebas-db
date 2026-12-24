--[[
====================================================
Kamehameha / Poses.lua  (ModuleScript)
====================================================
Poses procedurales del cuerpo (R15) para las habilidades que no tenían
animación. Las ven TODOS: cada cliente anima a cada personaje a partir de
los eventos del servidor y de los atributos que replica.

  ACCIONES (un instante, la más nueva reemplaza a la anterior)
    kiblast(side)  puñetazo de palma alternando mano
    sword          estocada con amague, embestida y recuperación
    teleport       llegada con dos dedos en la frente
    afterimage     salto hacia atrás
    potential      encogerse y estallar con los brazos abiertos
    ffFire         Final Flash: palmas juntas al frente
  ESTADOS (mientras dure, con prioridad)
    ffCharge       brazos abiertos en cruz cargando
    kiCharge       agachado con los puños apretados, temblando
    fly            vuelo: estirado al avanzar, piernas colgando al flotar

Cómo funciona (igual que Pose / Transform / Genki): el Animator reescribe
Motor6D.Transform en cada frame, así que guardamos nuestra pose en `cur`
y la mezclamos encima con un peso por articulación. Las articulaciones
que una pose no menciona siguen con su animación normal (p. ej. la ráfaga
solo mueve torso y brazos y puedes disparar caminando).

Otros módulos que mueven el cuerpo (Pose, Genki, Transform) llaman a
Poses.claim(char) y este módulo se aparta mientras tanto.
]]

local Players    = game:GetService("Players")
local RunService = game:GetService("RunService")

local A, rad = CFrame.Angles, math.rad
local ID = CFrame.new()

local Poses = {}
local recs = setmetatable({}, {__mode = "k"})
local claims = setmetatable({}, {__mode = "k"})

local JOINTS = {
	rootJoint = {"LowerTorso", "Root"},
	waist     = {"UpperTorso", "Waist"},
	neck      = {"Head", "Neck"},
	rShoulder = {"RightUpperArm", "RightShoulder"},
	lShoulder = {"LeftUpperArm", "LeftShoulder"},
	rElbow    = {"RightLowerArm", "RightElbow"},
	lElbow    = {"LeftLowerArm", "LeftElbow"},
	rWrist    = {"RightHand", "RightWrist"},
	lWrist    = {"LeftHand", "LeftWrist"},
	rHip      = {"RightUpperLeg", "RightHip"},
	lHip      = {"LeftUpperLeg", "LeftHip"},
	rKnee     = {"RightLowerLeg", "RightKnee"},
	lKnee     = {"LeftLowerLeg", "LeftKnee"},
}

local function smooth(x) x = math.clamp(x, 0, 1); return x * x * (3 - 2 * x) end
local function easeOutBack(x)
	x = math.clamp(x, 0, 1)
	return 1 + 2.7 * (x - 1) ^ 3 + 1.7 * (x - 1) ^ 2
end
local function D(x, y, z) return A(rad(x or 0), rad(y or 0), rad(z or 0)) end

local function getRec(char)
	local r = recs[char]
	if r then return r end
	local hum = char:FindFirstChildOfClass("Humanoid")
	if not (hum and hum.RigType == Enum.HumanoidRigType.R15) then return nil end
	local m = {}
	for name, pj in pairs(JOINTS) do
		local p = char:FindFirstChild(pj[1])
		local j = p and p:FindFirstChild(pj[2])
		-- los avatares nuevos usan AnimationConstraint en vez de Motor6D; ambos tienen .Transform
		if j and (j:IsA("Motor6D") or j:IsA("AnimationConstraint")) then m[name] = j end
	end
	r = {char = char, hum = hum, m = m, cur = {}, wj = {}, w = 0, states = {}, data = {}}
	for n in pairs(m) do r.cur[n] = ID; r.wj[n] = 0 end
	recs[char] = r
	return r
end

-- ───────── Definición de poses ─────────
-- Convenciones R15 MEDIDAS en este juego (sirven para Motor6D y AnimationConstraint):
--   hombro X+  = brazo al frente (90 = horizontal, 170 = arriba)
--   hombro Z   = derecho Z+ / izquierdo Z- -> brazo hacia AFUERA (al revés lo cruza por delante)
--   codo X+    = doblar           muñeca X- = mano hacia atrás (palma al frente con el brazo extendido)
--   cadera X+  = pierna al frente; derecha Z+ / izquierda Z- = abrir piernas
--   rodilla X- = doblar
--   Root / cintura X+ = inclinarse ATRÁS (X- = adelante);  Y+ = girar a la izquierda
--   cuello X+  = mirar ARRIBA
-- Para juntar las manos al frente: hombro (90, 0, -10) derecho / (90, 0, 10) izquierdo.

local ACTIONS = {}

-- Ráfaga: palmada alternando mano. side = 1 derecha, -1 izquierda
ACTIONS.kiblast = {dur = 0.26, follow = 34, fn = function(el, d)
	local side = d.side or 1
	local e
	if el < 0.05 then e = el / 0.05
	elseif el < 0.13 then e = 1
	else e = 1 - smooth((el - 0.13) / 0.13) end
	local shoot = (side == 1) and "r" or "l"
	local guard = (side == 1) and "l" or "r"
	local t = {
		waist = D(-4 * e, 24 * side * e, 0),  -- gira el hombro que dispara hacia delante
		neck  = D(0, -16 * side * e, 0),      -- la cabeza sigue mirando al frente
	}
	t[shoot .. "Shoulder"] = D(10 + 80 * e, 0, -8 * side * e)
	t[shoot .. "Elbow"]    = D(85 - 77 * e, 0, 0)
	t[shoot .. "Wrist"]    = D(-50 * e, 0, 0)
	t[guard .. "Shoulder"] = D(30, 0, -12 * side) -- puño de guardia frente al pecho
	t[guard .. "Elbow"]    = D(105, 0, 0)
	return t
end}

-- Espada de ki: amague hacia atrás, estocada con embestida y recuperación
ACTIONS.sword = {dur = 0.6, follow = 30, fn = function(el)
	if el < 0.08 then
		return {
			rootJoint = CFrame.new(0, -0.2, 0.1) * D(0, -18, 0),
			waist     = D(-4, -24, 0),
			neck      = D(0, 30, 0),
			rShoulder = D(-30, 0, 30),
			rElbow    = D(95, 0, 0),
			lShoulder = D(40, 0, 10),
			lElbow    = D(70, 0, 0),
			rHip = D(10, 0, 6), rKnee = D(-25, 0, 0),
			lHip = D(-6, 0, -6), lKnee = D(-20, 0, 0),
		}
	end
	local k = easeOutBack((el - 0.08) / 0.16)
	k = k * (1 - smooth((el - 0.38) / 0.22))
	return {
		rootJoint = CFrame.new(0, -0.5 * k, -0.4 * k) * D(-10 * k, 20 * k, 0),
		waist     = D(-8 * k, 10 * k, 0),
		neck      = D(16 * k, -28 * k, 0),
		rShoulder = D(95 * k, 0, -4 * k),
		rElbow    = D(4, 0, 0),
		rWrist    = D(-8 * k, 0, 0),
		lShoulder = D(-40 * k, 0, -35 * k),
		lElbow    = D(20 * k, 0, 0),
		rHip = D(55 * k, 0, 8 * k),   rKnee = D(-70 * k, 0, 0),
		lHip = D(-30 * k, 0, -8 * k), lKnee = D(-25 * k, 0, 0),
	}
end}

-- Teletransporte: llegada con dos dedos en la frente
ACTIONS.teleport = {dur = 0.8, follow = 26, fn = function(el)
	local k = 1 - smooth((el - 0.5) / 0.3)
	local land = math.exp(-el * 9) -- pequeño amortiguado al aparecer
	return {
		rootJoint = CFrame.new(0, -0.3 * land, 0),
		neck      = D(-8 * k, 0, 0),
		-- ángulos buscados numéricamente: la punta de los dedos queda frente a la frente
		rShoulder = D(85 * k, 30 * k, -70 * k),
		rElbow    = D(90 * k, 0, 0),
		rWrist    = D(0, 0, 0),
		lShoulder = D(-6 * k, 0, -10 * k),
		lElbow    = D(15 * k, 0, 0),
		rKnee = D(-20 * land, 0, 0), lKnee = D(-20 * land, 0, 0),
		rHip = D(12 * land, 0, 0),   lHip = D(12 * land, 0, 0),
	}
end}

-- Imagen residual: salto hacia atrás
ACTIONS.afterimage = {dur = 0.5, follow = 28, fn = function(el)
	local k = (el < 0.08) and smooth(el / 0.08) or (1 - smooth((el - 0.25) / 0.25))
	return {
		rootJoint = CFrame.new(0, -0.2 * k, 0.2 * k) * D(14 * k, 0, 0),
		waist     = D(-10 * k, 0, 0),
		neck      = D(-8 * k, 0, 0),
		rShoulder = D(45 * k, 0, 25 * k),  rElbow = D(30 * k, 0, 0),
		lShoulder = D(45 * k, 0, -25 * k), lElbow = D(30 * k, 0, 0),
		rHip = D(45 * k, 0, 0), rKnee = D(-70 * k, 0, 0),
		lHip = D(25 * k, 0, 0), lKnee = D(-50 * k, 0, 0),
	}
end}

-- Agachado tomando poder: inclinado adelante, puños apretados a los costados
local function gatherPose(p, el)
	local trem = math.noise(el * 26, 0, 0) * 0.035 * p
	local trem2 = math.noise(el * 31, 7, 0) * 0.035 * p
	return {
		rootJoint = CFrame.new(trem, -0.55 * p, 0) * D(-12 * p, 0, 0),
		lHip = D(42 * p, 0, -12 * p), rHip = D(42 * p, 0, 12 * p),
		lKnee = D(-62 * p, 0, 0),     rKnee = D(-62 * p, 0, 0),
		waist = A(rad(-14 * p), trem2, 0),
		neck  = D(20 * p, 0, 0),
		-- puños a la altura de la cadera, codos hacia afuera y atrás
		rShoulder = A(rad(-30 * p) + trem, 0, rad(26 * p) + trem2),
		lShoulder = A(rad(-30 * p) + trem, 0, rad(-26 * p) - trem2),
		rElbow = D(95 * p, 0, 0), lElbow = D(95 * p, 0, 0),
	}
end

-- Grito: erguido, pecho afuera, cabeza arriba, brazos abiertos en V hacia abajo
local function screamPose(k, el)
	local sh = math.noise(el * 34, 3, 0) * 0.03 * k
	return {
		rootJoint = CFrame.new(sh, -0.15 * k, 0) * D(4 * k, 0, 0),
		lHip = D(4 * k, 0, -12 * k), rHip = D(4 * k, 0, 12 * k),
		lKnee = D(-16 * k, 0, 0),    rKnee = D(-16 * k, 0, 0),
		waist = D(18 * k, 0, 0),
		neck  = D(22 * k, 0, 0),
		rShoulder = D(-12 * k, 0, 48 * k), lShoulder = D(-12 * k, 0, -48 * k),
		rElbow = D(30 * k, 0, 0), lElbow = D(30 * k, 0, 0),
	}
end
Poses.gatherPose, Poses.screamPose = gatherPose, screamPose

-- Potencial desatado: se encoge y estalla
ACTIONS.potential = {dur = 1.25, follow = 22, fn = function(el)
	if el < 0.35 then return gatherPose(smooth(el / 0.35), el) end
	local k = easeOutBack((el - 0.35) / 0.18) * (1 - smooth((el - 0.95) / 0.3))
	return screamPose(k, el)
end}

-- Final Flash: palmas juntas al frente, embestida y temblor sosteniendo el haz
ACTIONS.ffFire = {dur = 2.6, follow = 30, fn = function(el, d)
	local dur = d.dur or 2.6
	local k = easeOutBack(el / 0.14) * (1 - smooth((el - (dur - 0.25)) / 0.25))
	local trem = math.noise(el * 32, 4, 0) * 0.03
	return {
		rootJoint = CFrame.new(0, -0.45 * k, -0.3 * k) * D(-10 * k, 0, 0),
		waist     = D(-8 * k, 0, 0),
		neck      = D(16 * k, 0, 0),
		rShoulder = A(rad(92 * k) + trem, 0, rad(-12 * k)),
		lShoulder = A(rad(92 * k) + trem, 0, rad(12 * k)),
		rElbow = D(6, 0, 0), lElbow = D(6, 0, 0),
		rWrist = D(-60 * k, 0, 0), lWrist = D(-60 * k, 0, 0),
		lHip = D(50 * k, 0, -8 * k), lKnee = D(-66 * k, 0, 0),
		rHip = D(-26 * k, 0, 8 * k), rKnee = D(-20 * k, 0, 0),
	}
end}

local STATES = {}

-- Final Flash: brazos en cruz, piernas abiertas, temblor que crece
STATES.ffCharge = {prio = 30, follow = 10, fn = function(el, d)
	local p = math.clamp(el / (d.chargeTime or 4), 0, 1)
	local trem = math.noise(el * 28, 1, 0) * (0.01 + 0.04 * p)
	return {
		rootJoint = CFrame.new(trem, -0.35 - 0.15 * p, 0),
		waist     = D(6 + 4 * p, 0, 0),
		neck      = D(4, 0, 0),
		rShoulder = A(trem, 0, rad(88)),
		lShoulder = A(-trem, 0, rad(-88)),
		rElbow = D(4, 0, 0), lElbow = D(4, 0, 0),
		rWrist = D(0, 0, 55), lWrist = D(0, 0, -55),
		lHip = D(10, 0, -18), rHip = D(10, 0, 18),
		lKnee = D(-28 - 10 * p, 0, 0), rKnee = D(-28 - 10 * p, 0, 0),
	}
end}

-- Guardia: antebrazos cruzados frente a la cara, rodillas flexionadas
STATES.guard = {prio = 25, follow = 16, fn = function()
	return {
		waist = D(-6, 0, 0),
		neck  = D(-6, 0, 0),
		rShoulder = D(78, 0, -32), lShoulder = D(78, 0, 32),
		rElbow = D(100, 0, 0), lElbow = D(100, 0, 0),
		rHip = D(14, 0, 6), lHip = D(14, 0, -6),
		rKnee = D(-26, 0, 0), lKnee = D(-26, 0, 0),
	}
end}

-- Cargar ki: agachado, puños a los lados
STATES.kiCharge = {prio = 20, follow = 9, fn = function(el)
	return gatherPose(0.85 + 0.15 * math.sin(el * 3), el)
end}

-- Vuelo: mezcla entre flotar (piernas colgando) y avanzar (cuerpo estirado)
STATES.fly = {prio = 10, follow = 6, fn = function(el, d, r)
	local root = r.char:FindFirstChild("HumanoidRootPart")
	local v = root and root.AssemblyLinearVelocity or Vector3.zero
	local s = math.clamp(v.Magnitude / 45, 0, 1)
	local bob = math.sin(el * 2.2)
	local hover = {
		waist = D(2, 0, 0),
		neck  = D(0, 0, 0),
		rShoulder = D(8 + 3 * bob, 0, 14), lShoulder = D(8 + 3 * bob, 0, -14),
		rElbow = D(25, 0, 0), lElbow = D(25, 0, 0),
		rHip = D(20 + 4 * bob, 0, 4), lHip = D(4 - 3 * bob, 0, -4),
		rKnee = D(-40, 0, 0), lKnee = D(-14, 0, 0),
	}
	local dash = {
		waist = D(0, 0, 0),
		neck  = D(38, 0, 0), -- el cuerpo va inclinado: la cabeza mira al frente
		rShoulder = D(-22, 0, 8), lShoulder = D(-22, 0, -8),
		rElbow = D(10, 0, 0), lElbow = D(10, 0, 0),
		rHip = D(-4, 0, 3), lHip = D(6, 0, -3),
		rKnee = D(-10, 0, 0), lKnee = D(-36, 0, 0),
	}
	local out = {}
	for k, cf in pairs(hover) do out[k] = cf:Lerp(dash[k], s) end
	return out
end}

-- ───────── Motor ─────────
local function pickTarget(r, now)
	local a = r.action
	if a then
		local el = now - a.t0
		if el < a.def.dur * (a.data.durMul or 1) then
			return a.def.fn(el, a.data, r), a.def.follow
		end
		r.action = nil
	end
	local best, bestP
	for _, s in pairs(r.states) do
		if not bestP or s.def.prio > bestP then best, bestP = s, s.def.prio end
	end
	if best then
		return best.def.fn(now - best.t0, best.data, r), best.def.follow
	end
	return nil, 8
end

local conn
local function step(_, dt)
	local now = os.clock()
	local any = false
	for char, r in pairs(recs) do
		if not char.Parent or not r.hum.Parent or r.hum.Health <= 0 then
			recs[char] = nil
		else
			any = true
			local claimed = (claims[char] or 0) > 0
			local target, follow
			if not claimed then target, follow = pickTarget(r, now) end
			if claimed then
				r.w = 0 -- otro módulo controla el cuerpo: no tocamos nada
			else
				r.w = target and math.min(r.w + dt * 10, 1) or math.max(r.w - dt * 5, 0)
			end
			if r.w > 0 then
				local a = math.clamp(dt * (follow or 8), 0, 1)
				local aw = math.clamp(dt * 10, 0, 1)
				for name, j in pairs(r.m) do
					local tg = target and target[name]
					if tg then
						r.cur[name] = r.cur[name]:Lerp(tg, a)
						r.wj[name] = r.wj[name] + (1 - r.wj[name]) * aw
					else
						r.wj[name] = r.wj[name] * (1 - aw)
					end
					local w = r.w * r.wj[name]
					if w > 0.001 then
						j.Transform = j.Transform:Lerp(r.cur[name], w)
					end
				end
			else
				-- en reposo: la pose vuelve a neutro para que la próxima arranque limpia
				for name in pairs(r.m) do r.cur[name] = ID; r.wj[name] = 0 end
			end
		end
	end
	if not any and conn then conn:Disconnect(); conn = nil end
end

local function ensureLoop()
	if not conn then conn = RunService.Stepped:Connect(step) end
end

-- ───────── API ─────────
function Poses.play(char, name, data)
	local def = ACTIONS[name]
	if not (char and def) then return end
	local r = getRec(char)
	if not r then return end
	r.action = {def = def, t0 = os.clock(), data = data or {}}
	ensureLoop()
end

function Poses.hold(char, name, data)
	local def = STATES[name]
	if not (char and def) then return end
	local r = getRec(char)
	if not r then return end
	if not r.states[name] then
		r.states[name] = {def = def, t0 = os.clock(), data = data or {}}
	end
	ensureLoop()
end

function Poses.release(char, name)
	local r = char and recs[char]
	if r then r.states[name] = nil end
end

-- Para depurar / ajustar poses desde la consola
Poses._ACTIONS, Poses._STATES = ACTIONS, STATES

-- Otro módulo toma el cuerpo. Devuelve la función para soltarlo.
function Poses.claim(char)
	if not char then return function() end end
	claims[char] = (claims[char] or 0) + 1
	local done = false
	return function()
		if done then return end
		done = true
		claims[char] = math.max((claims[char] or 1) - 1, 0)
	end
end

-- ───────── Enganche a eventos y atributos ─────────
local function watchChar(char)
	local function bindState(attr, state)
		local function upd()
			if char:GetAttribute(attr) == true then Poses.hold(char, state) else Poses.release(char, state) end
		end
		char:GetAttributeChangedSignal(attr):Connect(upd)
		upd()
	end
	bindState("KiCharging", "kiCharge")
	bindState("Flying", "fly")
	bindState("Guarding", "guard")
	char:GetAttributeChangedSignal("Potential"):Connect(function()
		if char:GetAttribute("Potential") == true then Poses.play(char, "potential") end
	end)
	-- Depuración: char:SetAttribute("PoseDebug", "sword@0.25") congela esa pose en ese instante;
	-- "sword" sin @ la reproduce normal; "" la quita.
	char:GetAttributeChangedSignal("PoseDebug"):Connect(function()
		local v = char:GetAttribute("PoseDebug") or ""
		Poses.release(char, "__debug")
		local name, t = v:match("^([%w_]+)@?([%d%.]*)")
		if not name then return end
		local def = ACTIONS[name] or STATES[name]
		if not def then return end
		t = tonumber(t)
		if not t and ACTIONS[name] then Poses.play(char, name, {side = 1}) return end
		STATES.__debug = {prio = 99, follow = 40, fn = function(el, d, r) return def.fn(t or el, {side = 1}, r) end}
		Poses.hold(char, "__debug")
	end)
end

function Poses.Init(remotes, CFG)
	local function hook(name, fn)
		task.spawn(function()
			local r = remotes:WaitForChild(name, 20)
			if r then r.OnClientEvent:Connect(fn) end
		end)
	end

	hook("KiBlastFx", function(char, origin)
		local root = char and char:FindFirstChild("HumanoidRootPart")
		if not root or typeof(origin) ~= "Vector3" then return end
		local side = ((origin - root.Position):Dot(root.CFrame.RightVector) >= 0) and 1 or -1
		Poses.play(char, "kiblast", {side = side})
	end)
	hook("SpiritSwordFx", function(char) Poses.play(char, "sword") end)
	hook("TeleportFx", function(char, _, _, kind)
		Poses.play(char, kind == "afterimage" and "afterimage" or "teleport")
	end)
	hook("FinalFlashCharge", function(char)
		Poses.hold(char, "ffCharge", {chargeTime = CFG and CFG.FF_CHARGE_TIME or 4})
	end)
	hook("FinalFlashFire", function(char, _, _, _, dur)
		if not char then return end
		Poses.release(char, "ffCharge")
		dur = tonumber(dur) or 2.6
		Poses.play(char, "ffFire", {dur = dur, durMul = dur / ACTIONS.ffFire.dur})
	end)
	hook("CancelCharge", function(char) if char then Poses.release(char, "ffCharge") end end)

	local function watchPlayer(plr)
		plr.CharacterAdded:Connect(function(c) task.spawn(watchChar, c) end)
		if plr.Character then task.spawn(watchChar, plr.Character) end
	end
	for _, plr in ipairs(Players:GetPlayers()) do watchPlayer(plr) end
	Players.PlayerAdded:Connect(watchPlayer)
end

return Poses
