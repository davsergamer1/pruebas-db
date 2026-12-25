--[[
====================================================
Kamehameha / Abilities.lua  (ModuleScript)
====================================================
Registro de habilidades con categorías.
El menú (Menu.lua) las muestra agrupadas por categoría.

Categorías: ki, evasivas, ultimates, transformaciones, powerups
]]

local CFG = require(script.Parent.Config)

local Abilities = {}

-- Ranuras y equipo por defecto: se definen UNA vez en ReplicatedStorage.SkillsConfig
-- (el servidor usa esa misma tabla para validar y guardar).
local Skills = require(game:GetService("ReplicatedStorage"):WaitForChild("SkillsConfig"))

-- id = ranura lógica ("Slot1"...), name = tecla que se muestra, code = tecla real
Abilities.slotKeys = {}
for _, slot in ipairs(Skills.slots) do
	table.insert(Abilities.slotKeys, {id = slot.id, name = slot.key, code = Enum.KeyCode[slot.key]})
end
Abilities.transformSlotId = Skills.TRANSFORM_SLOT
Abilities.transformSlot = {name = Skills.transformKey}

Abilities.categories = {
	{id = "ki",               name = "Ki",               color = Color3.fromRGB(90, 240, 255)},
	{id = "evasivas",         name = "Evasivas",         color = Color3.fromRGB(200, 180, 255)},
	{id = "combate",          name = "Combate",          color = Color3.fromRGB(255, 150, 110)},
	{id = "defensa",          name = "Defensa",          color = Color3.fromRGB(120, 200, 255)},
	{id = "ultimates",        name = "Ultimates",        color = Color3.fromRGB(255, 100, 80)},
	{id = "transformaciones", name = "Transformaciones", color = Color3.fromRGB(255, 220, 50)},
	{id = "powerups",         name = "Power Ups",        color = Color3.fromRGB(120, 255, 170)},
}

-- Equipadas al empezar: [ranura] = id. "Transform" es la ranura de transformación.
Abilities.defaultBindings = {}
for slot, id in pairs(Skills.defaultLoadout) do Abilities.defaultBindings[slot] = id end

Abilities.list = {
	-- ───────── KI ─────────
	{
		id       = "kamehameha",
		name     = "Kamehameha",
		category = "ki",
		color    = Color3.fromRGB(90, 240, 255),
		desc     = "Concentra tu ki entre las manos y libera un rayo devastador.",
		howto    = {
			"Mantén la tecla para cargar la esfera de ki entre las manos.",
			"Suéltala cuando quieras: disparo rápido, medio o completo.",
			"Más carga = más daño, más alcance, haz más grueso y explosión mayor.",
			string.format("Si llegas a MAX y sigues aguantando, dispara sola a los %.1f s.", CFG.MAX_HOLD or 1.5),
			"Si otro rayo viene de frente (Kamehameha, Final Flash, Galick Gun…), chocan: machaca las teclas y responde al ¡AHORA! para ganar.",
		},
	},
	{
		id       = "genkidama",
		name     = "Genki Dama",
		category = "ki",
		color    = Color3.fromRGB(150, 205, 255),
		desc     = "Reúne la energía de todo lo que te rodea en una bola gigante sobre tu cabeza y lánzala.",
		howto    = {
			"Mantén la tecla: levantas los brazos y la bola crece sobre ti con energía del entorno.",
			"Suéltala para lanzarla. Es lenta, pero su explosión es enorme.",
			"Más carga = bola más grande, más daño y mayor radio de explosión.",
			"Mientras cargas quedas quieto y vulnerable. Cárgala con cuidado.",
		},
	},
	{
		id       = "kiblast",
		name     = "Ráfaga de ki",
		category = "ki",
		color    = Color3.fromRGB(255, 230, 120),
		desc     = "Bolitas de energía rápidas. Poco daño, pero salen sin parar y gastan poco ki.",
		howto    = {
			"Mantén la tecla para disparar seguido hacia donde mira la cámara.",
			"Ideal para presionar mientras tus técnicas grandes están enfriándose.",
			"Cada disparo gasta ki: si te quedas sin ki, deja de disparar.",
		},
	},

	-- ───────── EVASIVAS ─────────
	{
		id       = "afterimage",
		name     = "Imagen Residual",
		category = "evasivas",
		color    = Color3.fromRGB(200, 180, 255),
		desc     = "Desapareces dejando una imagen falsa de ti y reapareces unos pasos atrás.",
		howto    = {
			string.format("Pulsa la tecla: retrocedes %d studs al instante y tu imagen se queda en el sitio.", CFG.AFTERIMAGE_DIST or 18),
			string.format("Durante %.1f s no recibes daño: úsala justo antes de que te alcance un ataque.", CFG.AFTERIMAGE_IFRAMES or 0.7),
			string.format("Enfriamiento de %d s.", CFG.AFTERIMAGE_COOLDOWN or 5),
		},
	},
	{
		id       = "instant_transmission",
		name     = "Teletransportación",
		category = "evasivas",
		color    = Color3.fromRGB(170, 140, 255),
		desc     = "Te desplazas al instante unos metros en la dirección que elijas.",
		howto    = {
			"Un toque: te mueves hacia donde caminas (o hacia donde mira la cámara si estás quieto).",
			"Ideal para salir de un rayo o del radio de una Genki Dama.",
			"Volando funciona en cualquier dirección, también hacia arriba o abajo.",
			"No atraviesa paredes: te deja justo antes.",
		},
	},

	-- ───────── ULTIMATES ─────────
	{
		id       = "final_flash",
		name     = "Final Flash",
		category = "ultimates",
		color    = Color3.fromRGB(255, 230, 50),
		desc     = "Reúnes toda tu energía en un estallido dorado y la liberas en un haz colosal.",
		howto    = {
			string.format("Mantén la tecla para cargar (hasta %.0f s) y suéltala para disparar.", CFG.FF_CHARGE_TIME or 4),
			"El haz daña sin parar a todo lo que tenga dentro y termina en una gran explosión.",
			string.format("Gasta mucho ki (%d – %d) y tarda %d s en volver a estar lista.", CFG.FF_KI_MIN or 45, CFG.FF_KI_MAX or 85, CFG.FF_COOLDOWN or 25),
		},
	},
	{
		id       = "spirit_sword",
		name     = "Espada de Ki",
		category = "ultimates",
		color    = Color3.fromRGB(255, 100, 80),
		desc     = "Materializas una hoja de energía y lanzas una estocada que atraviesa todo lo que tenga delante.",
		howto    = {
			string.format("Un toque: la hoja se extiende %d studs hacia donde mira la cámara.", CFG.SWORD_LENGTH or 48),
			"Atraviesa: daña a TODOS los enemigos en línea, no solo al primero.",
			string.format("Los deja aturdidos %.1f s.", CFG.SWORD_STUN or 0.8),
		},
	},

	-- ───────── TRANSFORMACIONES (solo en la ranura [G]) ─────────
	{
		id       = "ssj",
		name     = "Super Saiyan",
		category = "transformaciones",
		color    = Color3.fromRGB(255, 220, 50),
		desc     = "Despierta el legendario poder dorado: más fuerza y más velocidad.",
		howto    = {
			"Equípala en tu ranura única de transformación [G].",
			string.format("Un toque a [G] te transforma al instante (requiere %d de ki); mantenla para ver la animación. Otro toque te devuelve a la normalidad.", CFG.SSJ_MIN_KI or 30),
			"Aura y pelo dorados: todas tus técnicas hacen más daño y te mueves más rápido.",
			"Consume ki mientras dura; al quedarte sin ki, se acaba.",
		},
	},
	{
		id       = "kaioken",
		name     = "Kaioken",
		category = "transformaciones",
		color    = Color3.fromRGB(255, 50, 50),
		desc     = "Multiplica de golpe tus capacidades físicas con una intensa aura carmesí, a costa de tu cuerpo.",
		howto    = {
			"Equípala en tu ranura única de transformación [G].",
			string.format("Pulsa [G] para activarlo (requiere %d de ki); púlsala otra vez para cancelarlo.", CFG.KAIOKEN_MIN_KI or 20),
			string.format("Aumenta tu daño (x%.2f) y tu velocidad (x%.2f).", CFG.KAIOKEN_DAMAGE_MULT or 1.35, CFG.KAIOKEN_SPEED_MULT or 1.45),
			string.format("Consume %.1f de ki por segundo y desgasta tu salud (%.1f por segundo).", CFG.KAIOKEN_KI_PER_SEC or 2, CFG.KAIOKEN_HP_PER_SEC or 1.5),
		},
	},

	-- ───────── POWER UPS ─────────
	{
		id       = "ki_charge",
		name     = "Cargar Ki",
		category = "powerups",
		color    = Color3.fromRGB(120, 255, 170),
		desc     = "Canaliza tu energía vital para rellenar tu reserva de ki rápidamente.",
		howto    = {
			"Mantén la tecla (o [C]) para emanar aura y recuperar ki.",
			"Quedas inmóvil y vulnerable mientras dura la concentración.",
		},
	},
	{
		id       = "fly",
		name     = "Vuelo",
		category = "powerups",
		color    = Color3.fromRGB(190, 235, 255),
		desc     = "Te elevas y vuelas libremente. Gasta ki poco a poco mientras dure.",
		howto    = {
			"DOBLE SALTO para despegar (no hace falta equiparlo); dos saltos rápidos para dejar de volar.",
			"Avanzas hacia donde mira la cámara; mira claramente arriba o abajo para subir o bajar.",
			"ESPACIO sube y CTRL izquierdo baja.",
			"Si te quedas sin ki, caes.",
		},
	},
	{
		id       = "potential_unleashed",
		name     = "Potencial Desatado",
		category = "powerups",
		color    = Color3.fromRGB(255, 255, 255),
		desc     = "Desbloquea tu poder oculto sin el desgaste de las transformaciones.",
		howto    = {
			string.format("Pulsa para activarlo: durante %d s haces más daño (x%.1f) y recuperas ki mucho más rápido.", CFG.POTENTIAL_DURATION or 20, CFG.POTENTIAL_DAMAGE_MULT or 1.2),
			"No gasta ki ni salud, y se suma a una transformación activa.",
			string.format("Después tarda %d s en volver a estar disponible.", CFG.POTENTIAL_COOLDOWN or 45),
		},
	},
}

-- ───────── Técnicas genéricas y transformaciones nuevas ─────────
-- Sus números están en ReplicatedStorage.SkillsConfig (skills / forms); aquí solo el texto.
local function add(id, name, category, color, desc, howto)
	table.insert(Abilities.list, {id = id, name = name, category = category, color = color, desc = desc, howto = howto})
end
add("masenko", "Masenko", "ki", Color3.fromRGB(255, 225, 90),
	"Juntas las manos sobre la frente y sueltas un rayo amarillo inmediato.",
	{"Un toque: sale al instante hacia donde mira la cámara.", "Daña a todo lo que cruza y estalla al chocar."})
add("death_beam", "Rayo de la Muerte", "ki", Color3.fromRGB(255, 90, 200),
	"Un rayo finísimo y veloz que atraviesa a todos los enemigos en línea.",
	{"Un toque: barato y con poco enfriamiento.", "Atraviesa: no se detiene con el primer enemigo.", "Es muy fino: hay que apuntar bien."})
add("galick_gun", "Galick Gun", "ki", Color3.fromRGB(190, 110, 255),
	"Un rayo morado ancho y potente, más caro que el Masenko.",
	{"Un toque: sale al instante.", "Más daño y más ancho que el Masenko, con más enfriamiento."})
add("big_bang", "Big Bang Attack", "ultimates", Color3.fromRGB(120, 210, 255),
	"Una esfera de energía concentrada que viaja y estalla en una gran explosión.",
	{"Un toque: la esfera sale de tu palma hacia donde apuntas.", "Explota al chocar y empuja a todo lo que alcance."})
add("dragon_fist", "Puño del Dragón", "ultimates", Color3.fromRGB(255, 190, 60),
	"Te lanzas hacia delante con el puño envuelto en energía y arrasas todo lo que cruzas.",
	{"Un toque: embistes en línea recta.", "Daña y empuja a todos los enemigos del camino.", "No atraviesa paredes."})
add("ki_barrier", "Barrera de Ki", "defensa", Color3.fromRGB(120, 200, 255),
	"Una esfera de energía te envuelve y anula todo el daño durante un instante.",
	{"Un toque justo antes de recibir un ataque.", "Mientras dura no recibes daño.", "Enfriamiento largo: no se puede mantener."})
add("dash", "Dash", "evasivas", Color3.fromRGB(190, 235, 255),
	"Un impulso corto y barato para recolocarte.",
	{"Un toque: te desplazas hacia donde caminas (o hacia donde mira la cámara).", "Mucho más corto que la Teletransportación, pero casi sin enfriamiento."})
add("rising_kick", "Patada ascendente", "combate", Color3.fromRGB(255, 150, 110),
	"Una patada que lanza por los aires a quien tengas delante.",
	{"Un toque a corta distancia.", "Eleva al enemigo: buen comienzo para un Combo aéreo.", "No eleva a enemigos anclados (muñecos fijos)."})
add("air_combo", "Combo aéreo", "combate", Color3.fromRGB(255, 190, 120),
	"Una ráfaga de cuatro golpes que solo puedes hacer en el aire.",
	{"Solo funciona saltando, cayendo o volando.", "Cuatro golpes seguidos a lo que tengas delante."})
add("grab_throw", "Agarre y lanzamiento", "combate", Color3.fromRGB(255, 120, 90),
	"Agarras al enemigo que tienes delante y lo arrojas lejos.",
	{"Un toque pegado al enemigo.", "Lo lanza hacia delante y lo deja aturdido un instante."})
add("interrupt", "Interrupción", "combate", Color3.fromRGB(255, 220, 140),
	"Un golpe seco que corta la carga del rival.",
	{"Úsalo contra un jugador que esté cargando una técnica: se la cancela.", "Hace poco daño, pero aturde un momento."})
add("counter", "Contraataque", "defensa", Color3.fromRGB(235, 240, 255),
	"Durante un instante, el primer golpe que recibas se anula y se devuelve.",
	{"Púlsalo justo antes de que te golpeen: la ventana es muy corta.", "Anula ese daño, daña y aturde al atacante y le corta la carga.", "Si nadie te golpea, se desperdicia."})
add("regeneration", "Regeneración", "defensa", Color3.fromRGB(120, 255, 170),
	"Conviertes ki en vida poco a poco.",
	{"Un toque: recuperas vida durante unos segundos.", "Cuesta bastante ki y tiene un enfriamiento largo."})
add("slow_fall", "Caída controlada", "evasivas", Color3.fromRGB(190, 235, 255),
	"Frenas tu caída para aterrizar donde quieras.",
	{"Úsala en el aire: caes despacio durante unos segundos.", "Te deja recolocarte antes de tocar el suelo."})
add("final_explosion", "Explosión Final", "ultimates", Color3.fromRGB(255, 240, 170),
	"Liberas toda tu energía en una explosión enorme a tu alrededor, a costa de tu propia vida.",
	{"Un toque: explota alrededor de ti.", "Consume mucho ki y un 30 % de tu vida actual.", "No se puede usar casi sin vida."})
local FORM_HOWTO = {"Equípala en tu ranura única de transformación.", "Un toque te transforma al instante; mantén la tecla para ver la animación. Otro toque te devuelve a la normalidad.",
	"Multiplica tu daño y tu velocidad, pero gasta ki cada segundo: al quedarte sin ki, se acaba."}
add("ssj2", "Super Saiyan 2", "transformaciones", Color3.fromRGB(255, 236, 130), "El dorado se vuelve más intenso: más fuerza que el Super Saiyan, con más consumo.", FORM_HOWTO)
add("ssj3", "Super Saiyan 3", "transformaciones", Color3.fromRGB(255, 200, 60), "Poder desbordante que devora tu ki muy rápido.", FORM_HOWTO)
add("ssg", "Super Saiyan Dios", "transformaciones", Color3.fromRGB(255, 70, 95), "Aura carmesí de ki divino: gran poder con un consumo contenido.", FORM_HOWTO)
add("ssb", "Super Saiyan Blue", "transformaciones", Color3.fromRGB(70, 170, 255), "Ki divino azul: aún más fuerza y velocidad.", FORM_HOWTO)
add("ui", "Ultra Instinto", "transformaciones", Color3.fromRGB(215, 225, 255), "El cuerpo se mueve solo: la forma más rápida y poderosa, y la que más ki exige.", FORM_HOWTO)

-- Texto corto para el botón de transformación del HUD
Abilities.shortName = {ssj = "SSJ", kaioken = "KAIOKEN", ssj2 = "SSJ 2", ssj3 = "SSJ 3", ssg = "DIOS", ssb = "BLUE", ui = "U. I."}

-- Nombre para la barra (caben dos líneas cortas); las que no estén aquí usan su nombre completo
Abilities.barName = {instant_transmission = "Teletrans-\nporte", grab_throw = "Agarre", slow_fall = "Caída lenta", rising_kick = "Patada\nascendente",
	regeneration = "Regene-\nración"}

function Abilities.get(id)
	for _, a in ipairs(Abilities.list) do
		if a.id == id then return a end
	end
	return nil
end

function Abilities.getByCategory(cat)
	local result = {}
	for _, a in ipairs(Abilities.list) do
		if a.category == cat then result[#result + 1] = a end
	end
	return result
end

local function chargeAt(power, minPower)
	return math.floor(100 * (power - minPower) / (1 - minPower) + 0.5)
end

function Abilities.stats(id)
	if id == "kamehameha" then
		local lo, hi = CFG.MIN_POWER, 1
		local function cd(p) return CFG.beamDuration(p) + CFG.cooldownAfter(p) end
		return {
			{"Daño",             string.format("%d – %d", math.floor(CFG.damageFor(lo)), math.floor(CFG.damageFor(hi)))},
			{"Daño dentro del haz", string.format("%d – %d por segundo", math.floor(CFG.beamDps(lo)), math.floor(CFG.beamDps(hi)))},
			{"Alcance",          string.format("%d – %d studs", math.floor(CFG.beamLengthFor(lo)), math.floor(CFG.beamLengthFor(hi)))},
			{"Duración del haz", string.format("%.1f – %.1f s", CFG.beamDuration(lo), CFG.beamDuration(hi))},
			{"Carga completa",   string.format("%.1f s", CFG.CHARGE_TIME)},
			{"Enfriamiento",     string.format("%.1f – %.1f s", cd(lo), cd(hi))},
		}
	elseif id == "genkidama" then
		local lo = CFG.GENKI_MIN_POWER
		return {
			{"Daño",              string.format("%d – %d", math.floor(CFG.genkiDamage(lo)), math.floor(CFG.genkiDamage(1)))},
			{"Radio de explosión", string.format("%d – %d studs", math.floor(CFG.genkiRadius(lo)), math.floor(CFG.genkiRadius(1)))},
			{"Alcance",           string.format("hasta %d studs", math.floor(CFG.GENKI_RANGE))},
			{"Velocidad de la bola", string.format("%d studs/s", math.floor(CFG.GENKI_SPEED))},
			{"Carga completa",    string.format("%.1f s", CFG.GENKI_CHARGE_TIME)},
			{"Enfriamiento",      string.format("%.0f – %.0f s", CFG.genkiCooldown(lo), CFG.genkiCooldown(1))},
		}
	end
	return {}
end

function Abilities.tierData(id)
	if id == "kamehameha" then
		local c1, c2 = chargeAt(0.45, CFG.MIN_POWER), chargeAt(0.8, CFG.MIN_POWER)
		local function row(name, chargeText, p)
			return {name = name, charge = chargeText,
				rangeFrac = CFG.beamLengthFor(p) / CFG.BEAM_LENGTH, dmgFrac = CFG.damageFor(p) / CFG.DAMAGE,
				rangeText = string.format("%d studs", math.floor(CFG.beamLengthFor(p))),
				dmgText = string.format("%d daño", math.floor(CFG.damageFor(p)))}
		end
		return {
			row("Rápido",   string.format("0–%d%%", c1), 0.45),
			row("Medio",    string.format("%d–%d%%", c1, c2), 0.8),
			row("Completo", string.format("%d–100%%", c2), 1),
		}
	elseif id == "genkidama" then
		local m = CFG.GENKI_MIN_POWER
		local c1, c2 = chargeAt(0.5, m), chargeAt(0.8, m)
		local function row(name, chargeText, p)
			return {name = name, charge = chargeText,
				rangeFrac = CFG.genkiRadius(p) / CFG.GENKI_RADIUS, dmgFrac = CFG.genkiDamage(p) / CFG.GENKI_DAMAGE,
				rangeText = string.format("radio %d", math.floor(CFG.genkiRadius(p))),
				dmgText = string.format("%d daño", math.floor(CFG.genkiDamage(p)))}
		end
		return {
			row("Pequeña", string.format("0–%d%%", c1), 0.5),
			row("Grande",  string.format("%d–%d%%", c1, c2), 0.8),
			row("Gigante", string.format("%d–100%%", c2), 1),
		}
	end
	return {}
end

-- Datos de las habilidades nuevas + coste de ki de todas
local baseStats = Abilities.stats
function Abilities.stats(id)
	if id == "kiblast" then
		return {
			{"Daño",        string.format("%d por disparo", CFG.KIBLAST_DAMAGE)},
			{"Cadencia",    string.format("%.0f disparos por segundo", 1 / CFG.KIBLAST_INTERVAL)},
			{"Alcance",     string.format("%d studs", CFG.KIBLAST_RANGE)},
			{"Coste de ki", string.format("%d por disparo", CFG.KIBLAST_COST)},
		}
	elseif id == "teleport" then
		return {
			{"Distancia",    string.format("%d studs", CFG.TELEPORT_DIST)},
			{"Enfriamiento", string.format("%.1f s", CFG.TELEPORT_COOLDOWN)},
			{"Coste de ki",  string.format("%d", CFG.TELEPORT_COST)},
		}
	end
	local list = baseStats(id)
	if id == "kamehameha" then
		list[#list + 1] = {"Coste de ki", string.format("%d – %d", CFG.KI_KAME_MIN, CFG.KI_KAME_MAX)}
	elseif id == "genkidama" then
		list[#list + 1] = {"Coste de ki", string.format("%d – %d", CFG.KI_GENKI_MIN, CFG.KI_GENKI_MAX)}
	end
	return list
end

return Abilities
