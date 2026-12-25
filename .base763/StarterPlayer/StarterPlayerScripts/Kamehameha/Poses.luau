--[[
====================================================
Kamehameha / Poses.lua  (ModuleScript)
====================================================
Poses procedurales del cuerpo para las habilidades que no tenían
animación. Están escritas para R15 y Poses.toR6 las traduce a cuerpos R6. Las ven TODOS: cada cliente anima a cada personaje a partir de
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

local Golpes = require(script.Parent.Golpes) -- combo cuerpo a cuerpo (cuerpos R6)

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

-- ───────── R6 ─────────
-- R6 no tiene cintura, codos ni rodillas: esos giros se reparten entre las 6 articulaciones que sí hay
local JOINTS_R6 = {
	rootJoint = {"HumanoidRootPart", "RootJoint"},
	neck      = {"Torso", "Neck"},
	rShoulder = {"Torso", "Right Shoulder"},
	lShoulder = {"Torso", "Left Shoulder"},
	rHip      = {"Torso", "Right Hip"},
	lHip      = {"Torso", "Left Hip"},
}
local HIP_Y, LEG = 1, 2 -- la cadera está 1 stud bajo el centro del torso; la pierna mide 2

local function findJoints(char, list)
	local m = {}
	for name, pj in pairs(list) do
		local p = char:FindFirstChild(pj[1])
		local j = p and p:FindFirstChild(pj[2])
		-- los avatares nuevos usan AnimationConstraint en vez de Motor6D; ambos tienen .Transform
		if j and (j:IsA("Motor6D") or j:IsA("AnimationConstraint")) then m[name] = j end
	end
	return m
end

function Poses.jointsR6(char) return findJoints(char, JOINTS_R6) end

-- Traduce una pose R15 a R6. m = articulaciones de Poses.jointsR6
function Poses.toR6(target, m)
	local out = {}
	local function limb(upper, lower)
		if not (upper or lower) then return nil end
		-- medio giro del codo/rodilla: la mano (o el pie) queda en la misma dirección que en R15
		return (upper or ID) * ID:Lerp((lower or ID).Rotation, 0.5)
	end
	out.rShoulder = limb(target.rShoulder, target.rElbow)
	out.lShoulder = limb(target.lShoulder, target.lElbow)
	out.neck = target.neck
	local rLeg, lLeg = limb(target.rHip, target.rKnee), limb(target.lHip, target.lKnee)
	local root, waist = target.rootJoint, target.waist
	if root or waist or rLeg or lLeg then
		root, waist = root or ID, waist or ID
		local pos, torso = root.Position, root.Rotation * waist
		if rLeg or lLeg then
			-- las piernas no se inclinan con el torso, y la cadera baja lo justo para que los pies sigan en el suelo
			local qr, ql = root.Rotation * (rLeg or ID), root.Rotation * (lLeg or ID)
			local reach = math.max(qr.UpVector.Y, ql.UpVector.Y)
			pos = Vector3.new(pos.X, -LEG * (1 - math.clamp(reach, 0.5, 1)), pos.Z)
			local inv = torso:Inverse()
			out.rHip, out.lHip = inv * qr, inv * ql
		else
			-- solo tren superior: menos giro, porque en R6 arrastra también las piernas
			torso = ID:Lerp(torso, 0.6)
		end
		-- el torso se inclina desde la cadera, no desde su centro
		out.rootJoint = CFrame.new(pos) * CFrame.new(0, -HIP_Y, 0) * torso * CFrame.new(0, HIP_Y, 0)
	end
	-- los Motor6D de R6 tienen los ejes girados: se pasa cada giro al eje de su articulación
	for name, cf in pairs(out) do
		local j = m[name]
		if j then
			local R = j.C0.Rotation
			out[name] = R:Inverse() * cf * R
		end
	end
	return out
end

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
	if not hum then return nil end
	local r6 = hum.RigType == Enum.HumanoidRigType.R6
	local m = findJoints(char, r6 and JOINTS_R6 or JOINTS)
	if not next(m) then return nil end
	r = {char = char, hum = hum, r6 = r6, m = m, cur = {}, wj = {}, w = 0, states = {}, data = {}}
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

-- ── Cuerpo a cuerpo ── e: -1 = brazo/pierna atrás (amague), 1 = extendido
local function strike(el, windup, reach, hold, back)
	if el < windup then return -smooth(el / windup) end
	if el < windup + reach then return -1 + 2 * smooth((el - windup) / reach) end
	if el < windup + reach + hold then return 1 end
	return 1 - smooth((el - windup - reach - hold) / back)
end

-- Puñetazo recto con todo el cuerpo. side = 1 derecha, -1 izquierda; k = fuerza (remate = más)
local function punchPose(e, side, k)
	local f, b = math.max(e, 0), math.max(-e, 0)
	local hit, guard = (side == 1) and "r" or "l", (side == 1) and "l" or "r"
	local t = {
		rootJoint = CFrame.new(0, -0.2 * f * k, -0.5 * f * k) * D(-10 * f * k, (34 * f - 26 * b) * side * k, 0),
		waist = D(-6 * f, (16 * f - 14 * b) * side, 0),
		neck  = D(8 * f, (-42 * f + 34 * b) * side, 0),
	}
	t[hit .. "Shoulder"]   = D(92 * f - 45 * b, 0, (-6 * f + 28 * b) * side)
	t[hit .. "Elbow"]      = D(8 * f + 105 * b, 0, 0)
	t[guard .. "Shoulder"] = D(35 - 60 * f, 0, (-14 - 14 * f) * side)
	t[guard .. "Elbow"]    = D(105, 0, 0)
	t[guard .. "Hip"]  = D(48 * f * k, 0, -8 * side)
	t[guard .. "Knee"] = D(-52 * f * k, 0, 0)
	t[hit .. "Hip"]    = D(-32 * f * k, 0, 8 * side)
	t[hit .. "Knee"]   = D(-18 * f, 0, 0)
	return t
end
ACTIONS.punch = {dur = 0.42, follow = 42, fn = function(el, d)
	return punchPose(strike(el, 0.06, 0.05, 0.1, 0.21), d.side or 1, 1.15)
end}
ACTIONS.heavy = {dur = 0.7, follow = 40, fn = function(el, d)
	return punchPose(strike(el, 0.09, 0.05, 0.24, 0.32), d.side or 1, 1.5)
end}

-- Patada circular con la derecha
ACTIONS.kick = {dur = 0.47, follow = 40, fn = function(el)
	local e = strike(el, 0.06, 0.06, 0.12, 0.23)
	local f, b = math.max(e, 0), math.max(-e, 0)
	return {
		rootJoint = D(16 * f, 58 * f - 30 * b, 14 * f),
		waist = D(0, -14 * f, 0),
		neck  = D(-8 * f, -46 * f + 26 * b, 0),
		rShoulder = D(-35 * f, 0, 45 * f), rElbow = D(45, 0, 0),
		lShoulder = D(55, 0, 10),          lElbow = D(100, 0, 0),
		rHip = D(98 * f - 25 * b, 0, 26 * f), rKnee = D(-8 * f - 85 * b, 0, 0),
		lHip = D(-10 * f, 0, -6 * f),         lKnee = D(-14 * f, 0, 0),
	}
end}

-- Gancho hacia arriba: se agacha y sube con el puño por delante
ACTIONS.uppercut = {dur = 0.52, follow = 40, fn = function(el)
	local e = strike(el, 0.08, 0.06, 0.15, 0.23)
	local f, b = math.max(e, 0), math.max(-e, 0)
	return {
		rootJoint = CFrame.new(0, -0.5 * b, -0.2 * f) * D(14 * f - 16 * b, 28 * f - 24 * b, 0),
		waist = D(12 * f - 10 * b, 10 * f, 0),
		neck  = D(20 * f, -30 * f + 20 * b, 0),
		rShoulder = D(168 * f - 30 * b, 0, -6 * f + 20 * b), rElbow = D(20 * f + 95 * b, 0, 0),
		lShoulder = D(-25 * f + 40 * b, 0, -20), lElbow = D(80, 0, 0),
		rHip = D(-22 * f + 35 * b, 0, 6), rKnee = D(-10 * f - 60 * b, 0, 0),
		lHip = D(40 * f + 35 * b, 0, -6), lKnee = D(-65 * f - 60 * b, 0, 0),
	}
end}

-- En R6 el combo usa las animaciones de Golpes.lua; las poses de arriba quedan para cuerpos R15
ACTIONS.punch.clip    = function(d) return d.side == -1 and 2 or 1 end
ACTIONS.kick.clip     = function() return 3 end
ACTIONS.uppercut.clip = function() return 4 end
ACTIONS.heavy.clip    = function() return 5 end

-- Recibir un golpe: el torso se dobla hacia atrás y los brazos se sueltan
ACTIONS.hitReact = {dur = 0.46, follow = 38, fn = function(el, d)
	local k = (el < 0.05) and el / 0.05 or 1 - smooth((el - 0.12) / 0.34)
	k = k * (d.k or 1) * 1.2
	local s = d.side or 1
	return {
		rootJoint = CFrame.new(0, -0.1 * k, 0.3 * k) * D(18 * k, 16 * s * k, 0),
		waist = D(12 * k, 10 * s * k, 0),
		neck  = D(16 * k, 22 * s * k, 0),
		rShoulder = D(48 * k, 0, 34 * k), rElbow = D(35 * k, 0, 0),
		lShoulder = D(40 * k, 0, -34 * k), lElbow = D(35 * k, 0, 0),
		rHip = D(-14 * k, 0, 5 * k), rKnee = D(-24 * k, 0, 0),
		lHip = D(22 * k, 0, -5 * k), lKnee = D(-30 * k, 0, 0),
	}
end}

-- Teletransporte: llegada con dos dedos en la frente
ACTIONS.teleport = {dur = 0.8, follow = 26, fn = function(el, _, r)
	local k = 1 - smooth((el - 0.5) / 0.3)
	local land = math.exp(-el * 9) -- pequeño amortiguado al aparecer
	return {
		rootJoint = CFrame.new(0, -0.3 * land, 0),
		neck      = D(-8 * k, 0, 0),
		-- ángulos buscados numéricamente: la punta de los dedos queda frente a la frente
		rShoulder = r.r6 and D(128 * k, 0, -38 * k) or D(85 * k, 30 * k, -70 * k),
		rElbow    = r.r6 and ID or D(90 * k, 0, 0),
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
ACTIONS.ffFire = {dur = 2.6, follow = 30, fn = function(el, d, r)
	local dur = d.dur or 2.6
	local inward = r.r6 and 34 or 12 -- sin codos hay que cerrar más los hombros para juntar las palmas
	local k = easeOutBack(el / 0.14) * (1 - smooth((el - (dur - 0.25)) / 0.25))
	local trem = math.noise(el * 32, 4, 0) * 0.03
	return {
		rootJoint = CFrame.new(0, -0.45 * k, -0.3 * k) * D(-10 * k, 0, 0),
		waist     = D(-8 * k, 0, 0),
		neck      = D(16 * k, 0, 0),
		rShoulder = A(rad(92 * k) + trem, 0, rad(-inward * k)),
		lShoulder = A(rad(92 * k) + trem, 0, rad(inward * k)),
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
STATES.guard = {prio = 25, follow = 16, fn = function(_, _, r)
	if r.r6 then -- sin codos: los brazos se cruzan rectos delante de la cara
		return {
			waist = D(-6, 0, 0), neck = D(-6, 0, 0),
			rShoulder = D(112, 0, -42), lShoulder = D(104, 0, 42),
			rHip = D(-10, 0, 8), lHip = D(14, 0, -8),
		}
	end
	return {
		waist = D(-6, 0, 0),
		neck  = D(-6, 0, 0),
		rShoulder = D(78, 0, -32), lShoulder = D(78, 0, 32),
		rElbow = D(100, 0, 0), lElbow = D(100, 0, 0),
		rHip = D(14, 0, 6), lHip = D(14, 0, -6),
		rKnee = D(-26, 0, 0), lKnee = D(-26, 0, 0),
	}
end}

-- Golpe parado con la guardia: la misma pose, sacudida hacia atrás
ACTIONS.blockHit = {dur = 0.22, follow = 45, fn = function(el, _, r)
	local k = (el < 0.04) and el / 0.04 or 1 - smooth((el - 0.04) / 0.18)
	local t = STATES.guard.fn(el, nil, r)
	t.rootJoint = CFrame.new(0, 0, 0.35 * k) * D(12 * k, 0, 0)
	return t
end}

ACTIONS.hitReact.clip = function(d) return d.clip or 28, d.girado end -- 28 cara, 29 estómago, 30 gancho, 31 espalda, 32 lanzado
ACTIONS.blockHit.clip = function() return 35 end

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
		if r.freezeEnd then -- congelado un instante al conectar un golpe: se siente el impacto
			if now < r.freezeEnd then
				now = r.freezeAt
			else
				a.t0 = a.t0 + (r.freezeEnd - r.freezeAt)
				r.freezeEnd = nil
			end
		end
		local el = now - a.t0
		if r.r6 and a.def.clip then
			local i, girado = a.def.clip(a.data)
			-- tras un golpe, si ya se está moviendo no espera a que termine
			local sale = i >= 28 and i <= 32 and el > (i == 32 and 1 or 0.3) and r.hum.MoveDirection.Magnitude > 0.1
			if el < Golpes.dur(i) and not sale then
				local aire = r.char:GetAttribute("Flying") == true or r.salto ~= nil and r.salto.aire ~= nil
				return Golpes.pose(i, el, r.m, girado, aire), el < 0.05 and 32 or 60, true -- entra suave desde donde esté el cuerpo
			end
		elseif el < a.def.dur * (a.data.durMul or 1) then
			return a.def.fn(el, a.data, r), a.def.follow
		end
		r.action = nil
		r.finAccion = now
	end
	local best, bestP
	for _, s in pairs(r.states) do
		if not bestP or s.def.prio > bestP then best, bestP = s, s.def.prio end
	end
	if best then
		if best.def == STATES.guard and r.r6 then -- guardia animada (Golpes.lua); en el aire solo los brazos
			local root, vuela = r.char:FindFirstChild("HumanoidRootPart"), r.states.fly
			if vuela and root then return Golpes.cubrir(Golpes.vuelo(vuela.data, root, now, r.m), now, r.m), 26, true end
			local s = r.salto and Golpes.salto(r, now)
			if s and r.salto.aire then return Golpes.cubrir(s, now, r.m), 26, true end
			if r.base then return r.base, 60, true end
			return Golpes.pose(33, (now - best.t0) % Golpes.dur(33), r.m), now - best.t0 < 0.2 and 20 or 60, true
		end
		if best.def == STATES.fly and r.r6 then
			local root = r.char:FindFirstChild("HumanoidRootPart")
			if root then -- vuelo animado (Golpes.lua); entra suave al despegar y al acabar un golpe
				local desde = now - math.max(best.t0, r.finAccion or 0)
				return Golpes.vuelo(best.data, root, now, r.m), desde < 0.3 and 12 or 60, true
			end
		end
		if best.def == STATES.kiCharge and r.r6 then -- carga de ki animada (Golpes.lua)
			local plr = Players:GetPlayerFromCharacter(r.char)
			local lleno = plr ~= nil and (plr:GetAttribute("Ki") or 0) >= (plr:GetAttribute("KiMax") or math.huge) - 0.5
			local t, f = Golpes.carga(best.data, best.t0, now, r.m, lleno, r.char:GetAttribute("Flying") == true)
			return t, f, true
		end
		if best.def.clipT then return Golpes.pose(best.def.clipT[1], best.def.clipT[2] or now - best.t0, r.m), 60, true end
		return best.def.fn(now - best.t0, best.data, r), best.def.follow
	end
	if r.soltar then
		local root = r.char:FindFirstChild("HumanoidRootPart")
		local anda = root and (root.AssemblyLinearVelocity * Vector3.new(1, 0, 1)).Magnitude > 2 or r.salto and r.salto.aire
		local t, f
		if not anda then t, f = Golpes.soltar(now - r.soltar.t0, r.soltar.lleno, r.m) end
		if t then return t, f, true end
		r.soltar = nil
	end
	if r.salto then -- salto, caída y aterrizaje (Golpes.lua)
		local t, f = Golpes.salto(r, now)
		if t then return t, f, true end
	end
	return nil, 8
end

-- Peso: la cadera manda y brazos, manos y cabeza llegan un instante después
local LAG = {rootJoint = 1.2, waist = 1.1, rHip = 1.1, lHip = 1.1, neck = 0.7, rElbow = 0.85, lElbow = 0.85, rWrist = 0.6, lWrist = 0.6}
local conn
local function step(_, dt)
	local now = os.clock()
	local any = false
	for char, r in pairs(recs) do
		if not char.Parent or not r.hum.Parent or r.hum.Health <= 0 then
			recs[char] = nil
		else
			any = true
			if r.jugador then Golpes.sentir(r, now, dt) end
			local claimed = (claims[char] or 0) > 0
			local target, follow, clip
			local base, baseA -- quieto / caminar / correr (Golpes.lua): también rellena lo que la acción no usa (las piernas al lanzar ki corriendo)
			if not claimed then
				base = r.r6 and r.jugador and Golpes.andar(r, now, dt) or nil
				r.base = base
				target, follow, clip = pickTarget(r, now)
				if target and r.r6 and not clip then target = Poses.toR6(target, r.m) end
				if base and not target then
					r.libre = r.libre or now
					target, clip = base, true
					follow = now - r.libre < 0.3 and 14 or 60
				else
					r.libre = nil
				end
				baseA = math.min(dt * (now - (r.libre or 0) < 0.3 and 14 or 60), 1)
			end
			if claimed then
				r.w = 0 -- otro módulo controla el cuerpo: no tocamos nada
			else
				r.w = target and math.min(r.w + dt * (clip and 30 or 10), 1) or math.max(r.w - dt * 5, 0)
			end
			if r.w > 0 then
				local a = math.clamp(dt * (follow or 8), 0, 1)
				local aw = math.clamp(dt * (clip and 30 or 10), 0, 1)
				for name, j in pairs(r.m) do
					local tg = target and target[name]
					local rell = not tg and base and base[name]
					if rell then
						r.cur[name] = r.cur[name]:Lerp(rell, baseA)
						r.wj[name] = r.wj[name] + (1 - r.wj[name]) * aw
					elseif tg then
						r.cur[name] = r.cur[name]:Lerp(tg, math.min(a * (clip and 1 or LAG[name] or 1), 1))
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
	r.freezeEnd = nil
	ensureLoop()
end

-- Congela la acción en curso `t` segundos (golpe conectado)
function Poses.freeze(char, t)
	local r = char and recs[char]
	if r and r.action and not r.freezeEnd then
		r.freezeAt = os.clock()
		r.freezeEnd = r.freezeAt + t
	end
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
	if not r then return end
	local s = r.states[name]
	if s and s.def == STATES.kiCharge and r.r6 then
		local now = os.clock()
		r.finAccion = now -- si vuela, vuelve suave al vuelo
		if now - s.t0 > 0.3 then r.soltar = {t0 = now, lleno = s.data.tl ~= nil} end
	end
	r.states[name] = nil
end

-- Derrota: retrocede, cae de espaldas, rebota un poco y se queda tendido (hasta que el personaje desaparece)
function Poses.collapse(char)
	local hum = char:FindFirstChildOfClass("Humanoid")
	if not hum then return end
	local r6 = hum.RigType == Enum.HumanoidRigType.R6
	local m = findJoints(char, r6 and JOINTS_R6 or JOINTS)
	if not m.rootJoint then return end
	recs[char] = nil
	if m.rootJoint:IsA("AnimationConstraint") then return end -- cuerpo físico: lo suelta el servidor (Ragdoll)
	local drop = r6 and 2.45 or 1.45 -- lo que baja la cadera para quedar a ras de suelo
	local t0, c = os.clock(), nil
	c = RunService.Stepped:Connect(function()
		if not char.Parent then c:Disconnect() return end
		local el = os.clock() - t0
		local hurt = math.min(el / 0.12, 1)
		local k = math.clamp((el - 0.14) / 0.42, 0, 1) ^ 2 -- cae acelerando
		local bounce = el > 0.56 and math.exp(-(el - 0.56) * 9) * math.abs(math.sin((el - 0.56) * 14)) or 0
		local lie = k - bounce * 0.14
		local pose = {
			rootJoint = CFrame.new(0, -drop * k + bounce * 0.7, 0.4 * hurt + 1.1 * k) * D(14 * hurt + 74 * lie, 0, 5 * k),
			neck      = D(14 * hurt - 6 * k, 18 * k, 0),
			rShoulder = D(35 * hurt - 20 * k, 0, 30 * hurt + 45 * k), lShoulder = D(35 * hurt - 25 * k, 0, -30 * hurt - 32 * k),
			rElbow = D(30 * hurt, 0, 0), lElbow = D(18 * hurt, 0, 0),
			rHip = D(8 * hurt + 14 * (k - lie), 0, 9 * hurt), lHip = D(20 * hurt - 2 * k, 0, -8 * hurt),
			rKnee = D(-10 * hurt, 0, 0), lKnee = D(-30 * hurt, 0, 0),
		}
		for name, j in pairs(m) do
			local cf = pose[name]
			if cf then
				local R = r6 and j.C0.Rotation or ID -- en R6 los ejes de cada articulación están girados
				j.Transform = r6 and R:Inverse() * cf * R or cf
			elseif not r6 then
				j.Transform = ID
			end
		end
	end)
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
local function r6Clip(char, def)
	local r = getRec(char)
	return r and r.r6 and def.clip
end
local function watchChar(char)
	local function bindState(attr, state)
		local function upd()
			if char:GetAttribute(attr) == true then Poses.hold(char, state) else Poses.release(char, state) end
		end
		char:GetAttributeChangedSignal(attr):Connect(upd)
		upd()
	end
	task.spawn(function() -- el salto necesita vigilar al personaje desde que aparece
		local torso = char:WaitForChild("Torso", 10)
		if not (torso and torso:WaitForChild("Left Hip", 10) and torso:WaitForChild("Right Hip", 10) and torso:WaitForChild("Neck", 10) and torso:WaitForChild("Left Shoulder", 10) and torso:WaitForChild("Right Shoulder", 10) and char:WaitForChild("Humanoid", 10)) then return end
		local r = getRec(char)
		if r and r.r6 then r.jugador = true ensureLoop() end
	end)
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
		if r6Clip(char, def) then STATES.__debug.clipT = {def.clip({side = tonumber(char:GetAttribute("PoseLado")) or 1}), t} end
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
