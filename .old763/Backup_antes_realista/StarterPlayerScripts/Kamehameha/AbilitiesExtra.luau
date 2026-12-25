--[[
====================================================
Kamehameha / AbilitiesExtra.lua  (ModuleScript)
====================================================
Añade al registro (Abilities.lua) las habilidades que tienen lógica en
Combat.lua pero que no están en esa lista, SIN editar ese archivo: así
el menú se puede rediseñar libremente sin que se pierdan.

  - Ráfaga de ki ("kiblast") y Vuelo ("fly") como habilidades equipables
  - R y F equipadas de inicio si esas teclas están libres
  - datos (coste de ki, etc.) para el panel de detalle

Main lo carga ANTES que Menu, que es quien lee la lista.
]]

local Abilities = require(script.Parent.Abilities)
local CFG = require(script.Parent.Config)

local function has(id)
	for _, a in ipairs(Abilities.list) do
		if a.id == id then return true end
	end
	return false
end

-- categoría del menú por pestañas (si existe ese sistema)
local function category(preferred)
	local cats = Abilities.categories
	if not cats then return nil end
	for _, c in ipairs(cats) do
		if c.id == preferred then return preferred end
	end
	return cats[1] and cats[1].id or nil
end

if not has("kiblast") then
	table.insert(Abilities.list, {
		id       = "kiblast",
		name     = "Ráfaga de ki",
		category = category("ki"),
		color    = Color3.fromRGB(255, 230, 120),
		desc     = "Bolitas de energía rápidas. Poco daño, pero salen sin parar y gastan poco ki.",
		howto    = {
			"Mantén la tecla para disparar seguido hacia donde mira la cámara.",
			"Ideal para presionar mientras tus técnicas grandes están enfriándose.",
			"Cada disparo gasta ki: si te quedas sin ki, deja de disparar.",
		},
	})
end

if not has("fly") then
	table.insert(Abilities.list, {
		id       = "fly",
		name     = "Vuelo",
		category = category("powerups"),
		color    = Color3.fromRGB(190, 235, 255),
		desc     = "Te elevas y vuelas libremente. Gasta ki poco a poco mientras dure.",
		howto    = {
			"Pulsa para despegar; pulsa otra vez para dejar de volar (también con [V]).",
			"Avanzas hacia donde mira la cámara; mira claramente arriba o abajo para subir o bajar.",
			"ESPACIO sube y CTRL izquierdo baja.",
			"Si te quedas sin ki, caes.",
		},
	})
end

-- R / F (o las teclas que queden libres) traen equipadas la ráfaga y la teletransportación
local function bound(id)
	for _, v in pairs(Abilities.defaultBindings) do
		if v == id then return true end
	end
	return false
end
local function firstFreeKey()
	for _, k in ipairs(Abilities.slotKeys) do
		if Abilities.defaultBindings[k.id] == nil then return k.id end
	end
	return nil
end
for _, id in ipairs({"kiblast", "instant_transmission"}) do
	if has(id) and not bound(id) then
		local key = firstFreeKey()
		if key then Abilities.defaultBindings[key] = id end
	end
end

-- Datos del panel: los que falten, y el coste de ki de las que ya tenían
local extra = {
	kiblast = function() return {
		{"Daño",        string.format("%d por disparo", CFG.KIBLAST_DAMAGE)},
		{"Cadencia",    string.format("%.0f disparos por segundo", 1 / CFG.KIBLAST_INTERVAL)},
		{"Alcance",     string.format("%d studs", CFG.KIBLAST_RANGE)},
		{"Coste de ki", string.format("%d por disparo", CFG.KIBLAST_COST)},
	} end,
	instant_transmission = function() return {
		{"Distancia",    string.format("%d studs", CFG.TELEPORT_DIST)},
		{"Enfriamiento", string.format("%.1f s", CFG.TELEPORT_COOLDOWN)},
		{"Coste de ki",  string.format("%d", CFG.TELEPORT_COST)},
	} end,
	afterimage = function() return {
		{"Retroceso",    string.format("%d studs", CFG.AFTERIMAGE_DIST)},
		{"Invulnerable", string.format("%.1f s", CFG.AFTERIMAGE_IFRAMES)},
		{"Enfriamiento", string.format("%.0f s", CFG.AFTERIMAGE_COOLDOWN)},
		{"Coste de ki",  string.format("%d", CFG.AFTERIMAGE_COST)},
	} end,
	ki_charge = function() return {
		{"Recarga",    string.format("%d de ki por segundo", CFG.KI_REGEN_CHARGE)},
		{"Sin cargar", string.format("%.1f por segundo", CFG.KI_REGEN_PASSIVE)},
	} end,
	final_flash = function() return {
		{"Daño final", string.format("%d - %d", math.floor(CFG.FF_DAMAGE * CFG.FF_MIN_POWER), CFG.FF_DAMAGE)},
		{"Daño dentro del haz",  string.format("%d por segundo", CFG.FF_DPS)},
		{"Alcance",              string.format("hasta %d studs", CFG.FF_LENGTH)},
		{"Carga completa",       string.format("%.1f s", CFG.FF_CHARGE_TIME)},
		{"Enfriamiento",         string.format("%d s", CFG.FF_COOLDOWN)},
		{"Coste de ki",          string.format("%d - %d", CFG.FF_KI_MIN, CFG.FF_KI_MAX)},
	} end,
	spirit_sword = function() return {
		{"Daño",         string.format("%d a cada objetivo en línea", CFG.SWORD_DAMAGE)},
		{"Alcance",      string.format("%d studs", CFG.SWORD_LENGTH)},
		{"Aturde",       string.format("%.1f s", CFG.SWORD_STUN)},
		{"Enfriamiento", string.format("%d s", CFG.SWORD_COOLDOWN)},
		{"Coste de ki",  string.format("%d", CFG.SWORD_COST)},
	} end,
	potential_unleashed = function() return {
		{"Daño",         string.format("x%.1f", CFG.POTENTIAL_DAMAGE_MULT)},
		{"Ki extra",     string.format("+%d por segundo", CFG.POTENTIAL_KI_REGEN)},
		{"Duración",     string.format("%d s", CFG.POTENTIAL_DURATION)},
		{"Enfriamiento", string.format("%d s", CFG.POTENTIAL_COOLDOWN)},
	} end,
	fly = function() return {
		{"Velocidad",   string.format("%d studs/s", CFG.FLY_SPEED)},
		{"Coste de ki", string.format("%.1f por segundo", CFG.FLY_KI_PER_SEC)},
	} end,
}
local kiCost = {
	kamehameha = function() return string.format("%d - %d", CFG.KI_KAME_MIN, CFG.KI_KAME_MAX) end,
	genkidama  = function() return string.format("%d - %d", CFG.KI_GENKI_MIN, CFG.KI_GENKI_MAX) end,
}

local baseStats = Abilities.stats
function Abilities.stats(id)
	local list = baseStats(id) or {}
	if #list == 0 and extra[id] then return extra[id]() end
	local Skills = require(game:GetService("ReplicatedStorage"):WaitForChild("SkillsConfig"))
	local sk = Skills.skills[id]
	if #list == 0 and sk and sk.kind then -- técnica genérica: sus datos salen de SkillsConfig
		local out = {}
		if sk.damage then out[#out + 1] = {"Daño", tostring(sk.damage)} end
		if sk.range then out[#out + 1] = {(sk.kind == "dash" or sk.kind == "rush") and "Distancia" or "Alcance", sk.range .. " studs"} end
		if sk.kind == "blast" then out[#out + 1] = {"Radio de explosión", sk.radius .. " studs"} end
		if sk.duration then out[#out + 1] = {"Duración", string.format("%.1f s", sk.duration)} end
		out[#out + 1] = {"Enfriamiento", sk.cooldown .. " s"}
		out[#out + 1] = {"Coste de ki", tostring(sk.ki)}
		out[#out + 1] = {"Activación", "pulsación"}
		return out
	end
	if #list == 0 and Skills.isTransformation(id) then
		local f = Skills.formInfo(id, CFG)
		return {
			{"Daño", string.format("x%.2f", f.damage)}, {"Velocidad", string.format("x%.2f", f.speed)},
			{"Ki para activarla", tostring(f.minKi)}, {"Consumo", string.format("%.1f de ki por segundo", f.kiPerSec)},
		}
	end
	if kiCost[id] then
		list[#list + 1] = {"Coste de ki", kiCost[id]()}
	end
	return list
end

-- Barras por nivel de carga del Final Flash
local baseTier = Abilities.tierData
function Abilities.tierData(id)
	if id == "final_flash" then
		local function row(name, charge, p)
			return {name = name, charge = charge,
				rangeFrac = 0.6 + 0.4 * p, dmgFrac = p,
				rangeText = string.format("%d studs", math.floor(CFG.FF_LENGTH * (0.6 + 0.4 * p))),
				dmgText = string.format("%d daño", math.floor(CFG.FF_DAMAGE * p))}
		end
		return {
			row("Mínimo",   "0–30%", CFG.ffPower(CFG.FF_CHARGE_TIME * 0.3)),
			row("Medio",    "30–70%", CFG.ffPower(CFG.FF_CHARGE_TIME * 0.7)),
			row("Completo", "70–100%", 1),
		}
	end
	return baseTier(id) or {}
end

-- (MenuFit ya no se carga: Menu.lua ajusta su propia escala y MenuFit la pisaba, ignorando el tamaño elegido por el jugador)

require(script.Parent.ArenaUI) -- cartel de la arena

return true
