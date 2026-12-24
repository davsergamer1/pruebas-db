--[[
====================================================
SkillsConfig  (ModuleScript, ReplicatedStorage)
====================================================
Fuente única de: ranuras, catálogo de ids y equipo por defecto.
La leen el SERVIDOR (valida qué está equipado / desbloqueado y guarda) y el
CLIENTE (Abilities.lua arma con esto la barra y el menú).

  - Los números de balance (daño, ki, cooldown) siguen en KamehamehaConfig.
  - Los textos del menú (nombre, descripción, cómo usarla) siguen en
    StarterPlayerScripts/Kamehameha/Abilities.

Para añadir una habilidad nueva: una línea aquí en `skills`, su ficha en
Abilities.lua y su lógica en el servidor.
]]

local S = {}

S.SCHEMA_VERSION = 3 -- 2: guardia en F, ráfaga en E, vuelo con doble salto · 3: correr (ver S.migrate)

-- Ranuras lógicas. `key` es la tecla PREDETERMINADA (F, C, G y M ya están
-- ocupadas por guardia, ki, transformación y menú, por eso las demás usan V Z X T B).
S.slots = {
	{id = "Slot1", key = "Q"},
	{id = "Slot2", key = "E"},
	{id = "Slot3", key = "R"},
	{id = "Slot4", key = "V"},
	{id = "Slot5", key = "Z"},
	{id = "Slot6", key = "X"},
	{id = "Slot7", key = "T"},
	{id = "Slot8", key = "B"},
}

-- Las transformaciones son un estado, no una técnica: tienen ranura propia.
S.TRANSFORM_SLOT = "Transform"
S.transformKey = "G"
S.TRANSFORM_CATEGORY = "transformaciones"

-- Catálogo: id -> categoría, nivel de jugador que la desbloquea y cuánta
-- maestría da cada uso (por defecto 1).
S.skills = {
	kamehameha           = {category = "ki",               level = 1},
	kiblast              = {category = "ki",               level = 1, masteryGain = 0.15},
	instant_transmission = {category = "evasivas",         level = 1},
	ki_charge            = {category = "powerups",         level = 1},
	fly                  = {category = "powerups",         level = 1},
	afterimage           = {category = "evasivas",         level = 2},
	spirit_sword         = {category = "ultimates",        level = 3},
	kaioken              = {category = "transformaciones", level = 4},
	genkidama            = {category = "ki",               level = 5},
	potential_unleashed  = {category = "powerups",         level = 6},
	final_flash          = {category = "ultimates",        level = 8},
	ssj                  = {category = "transformaciones", level = 10},

	-- ── Técnicas GENÉRICAS: todo su comportamiento sale de estos datos (ver "kind") ──
	-- kind = "beam"    rayo instantáneo (pierce = atraviesa)      pose = "one" (una mano) | "two" (dos)
	--        "blast"   esfera que viaja y estalla
	--        "rush"    embestida que daña todo lo que cruza
	--        "dash"    desplazamiento corto sin daño
	--        "barrier" escudo que anula el daño unos segundos
	--        "strike"  golpe cuerpo a cuerpo: hits = nº de golpes, launch = lanza hacia arriba, throw = arroja
	--                  hacia delante, stun = aturde, interrupt = corta la carga del rival, airOnly = solo en el aire
	--        "counter" ventana breve: si te golpean, anulas el daño y lo devuelves
	--        "regen"   recupera `heal` de vida a lo largo de `duration`
	--        "slowfall" caída controlada durante `duration`
	--        "nova"    explosión alrededor de ti; healthCost = fracción de tu vida que consume
	rising_kick     = {category = "combate",   level = 2,  kind = "strike",   ki = 8,  cooldown = 5,  damage = 22, range = 7, width = 6, launch = 55},
	slow_fall       = {category = "evasivas",  level = 3,  kind = "slowfall", ki = 4,  cooldown = 4,  duration = 5, fallSpeed = 14},
	interrupt       = {category = "combate",   level = 4,  kind = "strike",   ki = 6,  cooldown = 6,  damage = 10, range = 7, width = 5, interrupt = true, stun = 0.7},
	air_combo       = {category = "combate",   level = 5,  kind = "strike",   ki = 14, cooldown = 8,  damage = 11, hits = 4, range = 9, width = 7, airOnly = true},
	grab_throw      = {category = "combate",   level = 6,  kind = "strike",   ki = 12, cooldown = 9,  damage = 26, range = 6, width = 5, throw = 75, launch = 25, stun = 0.8},
	counter         = {category = "defensa",   level = 7,  kind = "counter",  ki = 12, cooldown = 10, duration = 0.7, damage = 40, stun = 0.8},
	regeneration    = {category = "defensa",   level = 9,  kind = "regen",    ki = 30, cooldown = 30, heal = 40, duration = 5},
	final_explosion = {category = "ultimates", level = 16, kind = "nova",     ki = 70, cooldown = 40, damage = 200, radius = 45, knock = 120, healthCost = 0.3},
	dash        = {category = "evasivas",  level = 1,  kind = "dash",    ki = 5,  cooldown = 2,  range = 22},
	ki_barrier  = {category = "defensa",   level = 2,  kind = "barrier", ki = 15, cooldown = 12, duration = 2.5},
	masenko     = {category = "ki",        level = 3,  kind = "beam",    ki = 20, cooldown = 7,  damage = 55,  range = 180, radius = 4, pose = "two"},
	death_beam  = {category = "ki",        level = 4,  kind = "beam",    ki = 10, cooldown = 3,  damage = 40,  range = 260, radius = 1.2, pierce = true, pose = "one"},
	galick_gun  = {category = "ki",        level = 7,  kind = "beam",    ki = 28, cooldown = 10, damage = 80,  range = 220, radius = 5, pose = "two"},
	big_bang    = {category = "ultimates", level = 9,  kind = "blast",   ki = 35, cooldown = 14, damage = 110, range = 240, radius = 22, speed = 140, knock = 80, pose = "one"},
	dragon_fist = {category = "ultimates", level = 12, kind = "rush",    ki = 30, cooldown = 16, damage = 90,  range = 45, radius = 5, knock = 60},

	-- ── Transformaciones nuevas: sus números están en S.forms ──
	ssj2 = {category = "transformaciones", level = 13},
	ssj3 = {category = "transformaciones", level = 15},
	ssg  = {category = "transformaciones", level = 17},
	ssb  = {category = "transformaciones", level = 19},
	ui   = {category = "transformaciones", level = 20},
}

-- Transformaciones: son ESTADOS (multiplican atributos y gastan ki mientras duran), no ataques.
-- ssj y kaioken conservan sus números de KamehamehaConfig; las demás se definen aquí.
-- Todas las doradas/divinas usan el atributo "SSJ" del personaje + "Form" con el id concreto.
S.forms = {
	ssj2 = {minKi = 40, kiPerSec = 4.0, damage = 1.70, speed = 1.70, color = Color3.fromRGB(255, 236, 130), hair = Color3.fromRGB(255, 230, 100)},
	ssj3 = {minKi = 50, kiPerSec = 5.5, damage = 1.95, speed = 1.75, color = Color3.fromRGB(255, 200, 60),  hair = Color3.fromRGB(255, 205, 70)},
	ssg  = {minKi = 55, kiPerSec = 4.5, damage = 2.10, speed = 1.90, color = Color3.fromRGB(255, 70, 48),   hair = Color3.fromRGB(220, 40, 40)},
	ssb  = {minKi = 65, kiPerSec = 5.5, damage = 2.30, speed = 1.95, color = Color3.fromRGB(70, 170, 255),  hair = Color3.fromRGB(60, 160, 255)},
	ui   = {minKi = 80, kiPerSec = 7.0, damage = 2.50, speed = 2.20, color = Color3.fromRGB(215, 225, 255), hair = Color3.fromRGB(205, 210, 225)},
}
-- Datos de una forma (CFG = KamehamehaConfig, para ssj / kaioken)
function S.formInfo(id, CFG)
	local f = S.forms[id]
	if f then return f end
	if id == "kaioken" then
		return {minKi = CFG.KAIOKEN_MIN_KI or 20, kiPerSec = CFG.KAIOKEN_KI_PER_SEC or 2, damage = CFG.KAIOKEN_DAMAGE_MULT or 1.35,
			speed = CFG.KAIOKEN_SPEED_MULT or 1.45, color = CFG.CRIMSON, hair = nil}
	end
	return {minKi = CFG.SSJ_MIN_KI, kiPerSec = CFG.SSJ_KI_PER_SEC, damage = CFG.SSJ_DAMAGE_MULT or 1.5,
		speed = CFG.SSJ_SPEED_MULT, color = CFG.GOLD, hair = CFG.GOLD}
end

-- Combate físico básico (no ocupa ranura): golpe y guardia
-- Cadena: derecha, izquierda, patada, gancho (levanta) y remate (manda a volar).
S.melee = {damage = {7, 7, 9, 10, 18}, range = 7.5, width = 6, interval = 0.27, comboWindow = 0.9,
	recover = 0.5,   -- pausa tras el remate
	windup = 0.1,    -- s entre pulsar y conectar (lo que tarda el cuerpo en llegar)
	assist = 16,     -- studs: a esta distancia el golpe te acerca solo al rival
	push = 9, launch = 42, knock = 75,
	chargeTime = 0.45, charged = 32, chargedKnock = 90} -- golpe cargado: mantener el ataque y soltar
-- guardando recibes el 35 % del daño; si te cubres justo antes del golpe (perfect), nada, y el rival queda aturdido
S.guard = {damageTaken = 0.35, walkSpeed = 6, perfect = 0.25, perfectStun = 0.7}

-- En Studio (pruebas) todo viene desbloqueado, porque sin acceso a DataStore
-- cada sesión empezaría en nivel 1. En el juego publicado SIEMPRE manda el nivel.
S.UNLOCK_ALL_IN_STUDIO = true

S.defaultLoadout = {
	Slot1 = "kamehameha",
	Slot2 = "kiblast",
	Slot3 = "genkidama",
	Slot4 = "instant_transmission",
	Slot5 = "final_flash",
	Slot6 = "spirit_sword",
	Slot7 = "afterimage",
	Slot8 = "potential_unleashed",
	Transform = "ssj",
}

function S.isTransformation(id)
	local sk = S.skills[id]
	return sk ~= nil and sk.category == S.TRANSFORM_CATEGORY
end

-- Devuelve un equipo limpio a partir de datos no confiables (cliente o guardado):
-- solo ranuras que existen, habilidades que existen y están desbloqueadas,
-- transformaciones únicamente en su ranura y ninguna técnica repetida.
function S.sanitizeLoadout(raw, unlocked)
	local out, used = {}, {}
	if type(raw) ~= "table" then return out end
	for _, slot in ipairs(S.slots) do
		local id = raw[slot.id]
		if type(id) == "string" and S.skills[id] and not S.isTransformation(id)
			and (not unlocked or unlocked[id]) and not used[id] then
			out[slot.id] = id
			used[id] = true
		end
	end
	local form = raw[S.TRANSFORM_SLOT]
	if type(form) == "string" and S.isTransformation(form) and (not unlocked or unlocked[form]) then
		out[S.TRANSFORM_SLOT] = form
	end
	return out
end

-- ¿El equipo `raw` ya era exactamente el equipo limpio `clean`?
function S.sameLoadout(raw, clean)
	if type(raw) ~= "table" then return false end
	for _, slot in ipairs(S.slots) do
		if raw[slot.id] ~= clean[slot.id] then return false end
	end
	return raw[S.TRANSFORM_SLOT] == clean[S.TRANSFORM_SLOT]
end

-- ═════════════════════════════════════════════
-- PROGRESIÓN: nivel del jugador y maestría por técnica
-- ═════════════════════════════════════════════
S.MAX_LEVEL = 100
S.XP_PER_DAMAGE = 1 -- experiencia por punto de daño hecho a otros
function S.xpForLevel(level) return 60 * level * (level - 1) end -- xp total para llegar a ese nivel
function S.levelFromXp(xp)
	local l = 1
	while l < S.MAX_LEVEL and xp >= S.xpForLevel(l + 1) do l = l + 1 end
	return l
end

-- Experiencia por derrotar a un NPC (se reparte según el daño que hizo cada jugador)
S.XP_KILL = {muneco = 25, saibaman = 150}

-- ═════ ESTADÍSTICAS: puntos que el jugador reparte al subir de nivel ═════
S.STAT_POINTS_PER_LEVEL = 3
S.STAT_MAX = 100
-- Regalo por nivel: cada BONUS_EVERY niveles, +BONUS_STATS en TODAS las estadísticas. Sale del nivel: no se guarda ni gasta puntos.
S.BONUS_EVERY, S.BONUS_STATS = 5, 2
function S.statBonus(level) return math.floor((level or 1) / S.BONUS_EVERY) * S.BONUS_STATS end
function S.withBonus(stats, level) -- lo que vale cada estadística de verdad
	local b, t = S.statBonus(level), {}
	for id in pairs(S.stats) do t[id] = (stats[id] or 0) + b end
	return t
end
S.statOrder = {"vida", "fuerza", "poder", "energia"}
S.stats = {
	vida    = {name = "Vitalidad",   desc = "Más vida máxima",             color = Color3.fromRGB(92, 200, 84)},
	fuerza  = {name = "Fuerza",      desc = "Golpes y espada pegan más",   color = Color3.fromRGB(226, 62, 44)},
	poder   = {name = "Poder de ki", desc = "Rayos y esferas pegan más",   color = Color3.fromRGB(40, 150, 240)},
	energia = {name = "Energía",     desc = "Más ki máximo, y carga más",  color = Color3.fromRGB(255, 150, 30)},
}
function S.maxHealth(stats) return 100 + 3 * (stats.vida or 0) end
function S.maxKi(stats, base) return (base or 100) + (stats.energia or 0) end
function S.meleeMult(stats) return 1 + 0.01 * (stats.fuerza or 0) end
function S.kiPowerMult(stats) return 1 + 0.01 * (stats.poder or 0) end
function S.pointsUsed(stats)
	local n = 0
	for _, id in ipairs(S.statOrder) do n = n + (stats[id] or 0) end
	return n
end
function S.pointsFree(stats, level) return math.max((level - 1) * S.STAT_POINTS_PER_LEVEL - S.pointsUsed(stats), 0) end
function S.sanitizeStats(raw, level) -- nunca más puntos de los que da el nivel
	local clean, left = {}, (level - 1) * S.STAT_POINTS_PER_LEVEL
	for _, id in ipairs(S.statOrder) do
		local v = type(raw) == "table" and tonumber(raw[id]) or 0
		if v ~= v then v = 0 end
		v = math.clamp(math.floor(v), 0, math.min(S.STAT_MAX, left))
		clean[id] = v
		left = left - v
	end
	return clean
end
function S.battlePower(level, stats) return 300 + level * 60 + (S.pointsUsed(stats) + S.statBonus(level) * #S.statOrder) * 45 end

-- Maestría: puntos de uso necesarios para cada nivel (1..5)
S.MASTERY_STEPS = {0, 6, 16, 32, 55}
function S.masteryLevel(points)
	local l = 1
	for i, need in ipairs(S.MASTERY_STEPS) do
		if (points or 0) >= need then l = i end
	end
	return l
end
-- Mejoras con tope para no desequilibrar: hasta -16 % de ki y -12 % de enfriamiento
function S.kiMult(masteryLvl) return 1 - 0.04 * (math.clamp(masteryLvl or 1, 1, #S.MASTERY_STEPS) - 1) end
function S.cooldownMult(masteryLvl) return 1 - 0.03 * (math.clamp(masteryLvl or 1, 1, #S.MASTERY_STEPS) - 1) end

-- ═════════════════════════════════════════════
-- COMBOS: variantes que se activan con una combinación
-- ═════════════════════════════════════════════
S.COMBO_WINDOW = 0.35    -- s máximos entre las dos pulsaciones de una doble pulsación
S.SEQUENCE_WINDOW = 1.5  -- s máximos entre la primera técnica de una secuencia y la segunda

-- trigger: "double" (dos toques a la ranura), "modifier" (modificador + ranura),
--          "sequence" (usar `after` y enseguida la ranura de `base`)
-- mastery: nivel de maestría de la técnica base que desbloquea la variante
S.variants = {
	kiblast_spread = {
		name = "Ráfaga dispersa", base = "kiblast", trigger = "double", mastery = 2,
		ki = 14, cooldown = 4,
		desc = "Abanico de 5 esferas de ki.",
	},
	kame_quick = {
		name = "Kamehameha relámpago", base = "kamehameha", trigger = "modifier", mastery = 2,
		ki = 22, cooldown = 9, power = 0.35,
		desc = "Dispara al instante, sin cargar, con poca potencia.",
	},
	teleport_strike = {
		name = "Teletransporte ofensivo", base = "instant_transmission", trigger = "modifier", mastery = 2,
		ki = 16, cooldown = 6, range = 70,
		desc = "Apareces a la espalda del enemigo que tengas delante.",
	},
	phantom_strike = {
		name = "Estocada fantasma", base = "spirit_sword", after = "afterimage", trigger = "sequence", mastery = 2,
		ki = 10, cooldown = 6, damageMult = 1.5, sharedCooldown = {"spirit_sword", "SWORD_COOLDOWN"},
		desc = "Tras una Imagen Residual, la Espada de Ki pega un 50 % más.",
	},
}
S.variantOrder = {"kiblast_spread", "kame_quick", "teleport_strike", "phantom_strike"}

-- ═════════════════════════════════════════════
-- CONTROLES: acciones lógicas y sus teclas / botones por defecto
-- ═════════════════════════════════════════════
-- Todos los dispositivos producen las MISMAS acciones; solo cambia cómo se activan.
S.actions = {
	{id = "Slot1", name = "Ranura 1"}, {id = "Slot2", name = "Ranura 2"},
	{id = "Slot3", name = "Ranura 3"}, {id = "Slot4", name = "Ranura 4"},
	{id = "Slot5", name = "Ranura 5"}, {id = "Slot6", name = "Ranura 6"},
	{id = "Slot7", name = "Ranura 7"}, {id = "Slot8", name = "Ranura 8"},
	{id = "Attack",    name = "Ataque básico"},
	{id = "Guard",     name = "Guardia (mantener)"},
	{id = "Sprint",    name = "Correr / volar rápido (mantener)"},
	{id = "LockOn",    name = "Fijar objetivo"},
	{id = "Transform", name = "Transformación"},
	{id = "Aura",      name = "Mostrar / ocultar el aura"},
	{id = "KiCharge",  name = "Cargar ki (mantener)"},
	{id = "Fly",       name = "Volar (además del doble salto)"},
	{id = "Modifier",  name = "Modificador de combos"},
	{id = "Page",      name = "Página 2: ranuras 5-8 (mantener)"},
	{id = "Menu",      name = "Menú de habilidades"},
}
S.slotIndex = {}
for i, slot in ipairs(S.slots) do S.slotIndex[slot.id] = i end

S.defaultControls = {
	kb = {Transform = S.transformKey, Aura = "N", KiCharge = "C", Fly = "", Modifier = "LeftAlt", Menu = "M", -- Fly: doble salto; sin tecla propia
		Attack = "MouseButton1", Guard = "F", LockOn = "MouseButton3", Sprint = "LeftShift"},
	-- Mando: A queda para saltar. Ranuras 5-8 = mantener Página + el botón de la ranura 1-4.
	pad = {Slot1 = "ButtonX", Slot2 = "ButtonY", Slot3 = "ButtonB", Slot4 = "ButtonR1", Page = "ButtonL1",
		Attack = "ButtonR2", Guard = "DPadRight", LockOn = "ButtonR3", Sprint = "ButtonL3", Modifier = "DPadDown", KiCharge = "ButtonL2", Transform = "DPadUp", Aura = "", Fly = "", Menu = "DPadLeft"},
	profile = "Clásico",
	combos = true,
}
for _, slot in ipairs(S.slots) do S.defaultControls.kb[slot.id] = slot.key end

-- Plantillas de teclado. El jugador puede partir de una y modificarla ("Personalizado").
S.profiles = {
	{name = "Clásico", desc = "Q E R V + Z X T B", kb = S.defaultControls.kb},
	{name = "Combate rápido", desc = "Q E R V + 1 2 3 4",
		kb = {Slot1 = "Q", Slot2 = "E", Slot3 = "R", Slot4 = "V", Slot5 = "One", Slot6 = "Two", Slot7 = "Three", Slot8 = "Four",
			Transform = "G", KiCharge = "C", Guard = "F", Fly = "", Modifier = "LeftAlt", Menu = "M"}},
	{name = "Avanzado", desc = "Q E R V + Z X C T, ki en B",
		kb = {Slot1 = "Q", Slot2 = "E", Slot3 = "R", Slot4 = "V", Slot5 = "Z", Slot6 = "X", Slot7 = "C", Slot8 = "T",
			Transform = "G", KiCharge = "B", Guard = "F", Fly = "Y", Modifier = "LeftAlt", Menu = "M"}},
}

-- Teclas que se pueden asignar. Quedan fuera las que ya usa Roblox o el movimiento:
-- W A S D, Espacio, Escape, Tab, /, I, O (zoom), ` (mochila), Ctrl izq. (bajar volando).
S.allowedKeys = {}
for c in ("BCEFGHJKLMNPQRTUVXYZ"):gmatch(".") do S.allowedKeys[c] = true end
for _, k in ipairs({"One", "Two", "Three", "Four", "Five", "Six", "Seven", "Eight", "Nine", "Zero",
	"LeftAlt", "RightAlt", "LeftShift", "RightShift", "RightControl", "CapsLock", "Minus", "Equals", "LeftBracket", "RightBracket",
	"Semicolon", "Quote", "Comma", "Period", "BackSlash", "MouseButton1", "MouseButton2", "MouseButton3"}) do
	S.allowedKeys[k] = true
end
-- Botones de mando asignables (A = saltar, Start/Select = menús de Roblox quedan fuera)
S.allowedPad = {}
for _, k in ipairs({"ButtonX", "ButtonY", "ButtonB", "ButtonL1", "ButtonR1", "ButtonL2", "ButtonR2", "ButtonL3", "ButtonR3",
	"DPadUp", "DPadDown", "DPadLeft", "DPadRight"}) do
	S.allowedPad[k] = true
end

-- Limpia el mapa de UN dispositivo: solo acciones y teclas válidas, sin duplicados. "" = sin asignar.
local function cleanMap(dev, src)
	local allowed = (dev == "kb") and S.allowedKeys or S.allowedPad
	local defaults = S.defaultControls[dev]
	local out, used = {}, {}
	if type(src) == "table" then
		for _, a in ipairs(S.actions) do
			local key = src[a.id]
			if defaults[a.id] and type(key) == "string" then
				if key == "" then
					out[a.id] = ""
				elseif allowed[key] and not used[key] then
					out[a.id] = key
					used[key] = true
				end
			end
		end
	end
	for _, a in ipairs(S.actions) do -- lo que falte: su tecla por defecto si sigue libre
		local d = defaults[a.id]
		if d and out[a.id] == nil then
			if not used[d] then
				out[a.id] = d
				used[d] = true
			else
				out[a.id] = ""
			end
		end
	end
	return out
end

S.MAX_CUSTOM_PROFILES = 3
local function cleanName(name)
	if type(name) ~= "string" then return nil end
	name = name:gsub("[%c]", ""):gsub("^%s+", ""):gsub("%s+$", "")
	if #name == 0 then return nil end
	return name:sub(1, 18)
end

-- Limpia unos controles no confiables (cliente o guardado), incluidos los perfiles propios.
function S.sanitizeControls(raw)
	raw = type(raw) == "table" and raw or {}
	local out = {kb = cleanMap("kb", raw.kb), pad = cleanMap("pad", raw.pad), profile = "Clásico",
		combos = raw.combos ~= false, custom = {}}
	if type(raw.custom) == "table" then
		for i = 1, math.min(#raw.custom, S.MAX_CUSTOM_PROFILES) do
			local c = raw.custom[i]
			local name = type(c) == "table" and cleanName(c.name)
			if name then
				table.insert(out.custom, {name = name, kb = cleanMap("kb", c.kb), pad = cleanMap("pad", c.pad)})
			end
		end
	end
	if raw.profile == "Personalizado" then out.profile = "Personalizado" end
	for _, p in ipairs(S.profiles) do
		if raw.profile == p.name then out.profile = p.name end
	end
	for _, c in ipairs(out.custom) do
		if raw.profile == c.name then out.profile = c.name end
	end
	return out
end
S.cleanProfileName = cleanName

-- Datos guardados con una versión vieja -> controles nuevos: guardia en F, ráfaga en la ranura 2 (E) y
-- vuelo con doble salto. Cambia `raw` y devuelve true si había algo que convertir. Respeta lo personalizado.
local function migrate2(raw)
	local function fix(kb)
		if type(kb) ~= "table" or kb.Guard == "F" then return end
		local holder
		for action, key in pairs(kb) do
			if key == "F" then holder = action end
		end
		if holder and kb.Fly == "V" then
			kb.Fly, kb[holder] = "", "V"
		elseif holder then
			kb[holder] = kb.Guard or ""
		end
		kb.Guard = "F"
	end
	if type(raw.controls) == "table" then
		local known
		for _, p in ipairs(S.profiles) do
			if raw.controls.profile == p.name then known = p end
		end
		if known then raw.controls.kb = table.clone(known.kb) else fix(raw.controls.kb) end
		if type(raw.controls.custom) == "table" then
			for _, c in pairs(raw.controls.custom) do
				if type(c) == "table" then fix(c.kb) end
			end
		end
	end
	if type(raw.equipped) == "table" then
		for _, slot in ipairs(S.slots) do
			if raw.equipped[slot.id] == "kiblast" then
				raw.equipped[slot.id], raw.equipped.Slot2 = raw.equipped.Slot2, "kiblast"
				break
			end
		end
	end
end
-- 3: en mando, L3 pasa a correr y el modificador de combos a la cruceta (volar ya va con doble salto)
local function migrate3(raw)
	local function fix(pad)
		if type(pad) == "table" and pad.Sprint == nil and pad.Modifier == "ButtonL3" and pad.Fly == "DPadDown" then
			pad.Sprint, pad.Modifier, pad.Fly = "ButtonL3", "DPadDown", ""
		end
	end
	if type(raw.controls) ~= "table" then return end
	fix(raw.controls.pad)
	if type(raw.controls.custom) == "table" then
		for _, c in pairs(raw.controls.custom) do
			if type(c) == "table" then fix(c.pad) end
		end
	end
end
function S.migrate(raw)
	if type(raw) ~= "table" then return false end
	local v = tonumber(raw.version) or 1
	if v >= 3 then return false end
	if v < 2 then migrate2(raw) end
	migrate3(raw)
	raw.version = 3
	return true
end

-- Preferencias del HUD (tamaño / transparencia / posición de los botones)
function S.sanitizePrefs(raw)
	raw = type(raw) == "table" and raw or {}
	local scale = tonumber(raw.scale) or 1
	local alpha = tonumber(raw.alpha) or 0
	if scale ~= scale then scale = 1 end
	if alpha ~= alpha then alpha = 0 end
	local pos = (raw.pos == "left" or raw.pos == "right") and raw.pos or "center"
	local out = {scale = math.clamp(math.floor(scale * 10 + 0.5) / 10, 0.7, 1.4),
		alpha = math.clamp(math.floor(alpha * 10 + 0.5) / 10, 0, 0.6), pos = pos}
	-- posición libre (arrastrando): centro de la barra (hx, hy) y de los botones de acción (ax, ay), de 0 a 1
	for _, k in ipairs({"hx", "hy", "ax", "ay"}) do
		local v = tonumber(raw[k])
		if v and v == v then out[k] = math.clamp(v, 0.04, 0.96) end
	end
	if not (out.hx and out.hy) then out.hx, out.hy = nil, nil end
	if not (out.ax and out.ay) then out.ax, out.ay = nil, nil end
	if raw.escena == "siempre" or raw.escena == "nunca" then out.escena = raw.escena end -- sin valor: mantener la tecla
	if raw.graficos == "rendimiento" or raw.graficos == "equilibrado" or raw.graficos == "maximo" then out.graficos = raw.graficos end
	return out
end

return S
