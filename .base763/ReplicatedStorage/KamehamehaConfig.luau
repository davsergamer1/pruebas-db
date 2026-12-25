local CFG = {}
----------------------------------------------------
-- TIEMPOS
----------------------------------------------------
CFG.CHARGE_TIME = 8.9
CFG.BEAM_DURATION = 3.5
CFG.COOLDOWN_AFTER = 4.0
CFG.TOTAL_COOLDOWN =
	CFG.CHARGE_TIME +
	CFG.BEAM_DURATION +
	CFG.COOLDOWN_AFTER
----------------------------------------------------
-- DAÑO
----------------------------------------------------
CFG.DAMAGE = 120
CFG.BEAM_DPS = 30        -- daño por segundo a quien esté DENTRO del haz mientras dura (a potencia 1)
CFG.BEAM_HIT_RADIUS = 4  -- radio (studs) del haz para ese daño, a potencia 1
CFG.CHARGE_MOVE_TOLERANCE = 8 -- si el que carga se desplaza más que esto (studs), el servidor cancela la carga
CFG.KNOCKBACK = 70 -- empuje (studs/s) de la explosión a lo que no esté anclado; escala con la carga
CFG.BEAM_LENGTH = 300
----------------------------------------------------
-- CARGA
----------------------------------------------------
CFG.KI_RADIUS_MAX = 0.32  -- Radio del núcleo de la esfera entre las manos (halos llegan a ~2.5x)
CFG.NUM_RAYS = 24        -- 24 rayos 3D estilo DBZ canon
CFG.RAY_LEN_MAX = 10
----------------------------------------------------
-- BEAM (Capas multicapa estilo DBZ)
----------------------------------------------------
CFG.BEAM_RADIUS = 5.0
CFG.BEAM_CORE_RADIUS = 2.0
CFG.BEAM_OUTER_RADIUS = 8.0
CFG.BEAM_WAVE_SPEED = 14
CFG.BEAM_NOISE = 0.45
CFG.BEAM_WIDTH_SCALE = 1.0 -- grosor total del haz (1.0 = original, mayor = más grueso)
CFG.BODY_AURA_SPHERE_ENABLED = true
CFG.BODY_AURA_SPHERE_RADIUS = 5.2
CFG.HELIX_BEAMS_ENABLED = false -- las cintas en espiral no son de Dragon Ball
----------------------------------------------------
-- IMPACTO
----------------------------------------------------
CFG.IMP_RADIUS = 26
CFG.EXPLOSION_LIGHT = 18
CFG.SHOCKWAVE_SPEED = 1
----------------------------------------------------
-- ROCAS
----------------------------------------------------
CFG.ROCKS_ENABLED = true
CFG.ROCK_COUNT = 25
CFG.ROCK_SIZE_MIN = 0.8
CFG.ROCK_SIZE_MAX = 3
----------------------------------------------------
-- ELECTRICIDAD
----------------------------------------------------
CFG.LIGHTNING_ENABLED = true
CFG.LIGHTNING_COUNT = 18
CFG.LIGHTNING_LENGTH = 10
----------------------------------------------------
-- PLASMA
----------------------------------------------------
CFG.PLASMA_PARTICLES = 250
CFG.SPARK_PARTICLES = 180
CFG.SMOKE_PARTICLES = 90
----------------------------------------------------
-- POST FX
----------------------------------------------------
CFG.BLOOM_MAX = 0.65
-- Control de exposición: multiplica TODAS las luces y los destellos del Kamehameha
CFG.LIGHT_MULT       = 0.25
CFG.LIGHT_RANGE_MULT = 0.7
CFG.FLARE_SCALE      = 0.45 -- tamaño de los destellos en manos, cabeza y punta del haz
CFG.COLOR_BRIGHTNESS = 0.05
CFG.SUNRAYS = 0.2
----------------------------------------------------
-- SHAKE
----------------------------------------------------
CFG.CAMERA_SHAKE = 0.45
CFG.FOV_KICK = 8
----------------------------------------------------
-- COLORES DBZ CANON
----------------------------------------------------
CFG.WHITE = Color3.fromRGB(255,255,255)
CFG.CYAN  = Color3.fromRGB(90,240,255)
CFG.BLUE  = Color3.fromRGB(0,135,255)
CFG.BLUE2 = Color3.fromRGB(0,65,255)
CFG.GLOW  = Color3.fromRGB(120,225,255)
----------------------------------------------------
-- SONIDOS  (audios propios: sube los .ogg a Roblox y pega aquí los IDs)
----------------------------------------------------
-- Los audios en Roblox son PRIVADOS por defecto: solo funcionan los que subió
-- el dueño del juego (o el grupo dueño). Por eso los IDs viejos de internet no
-- suenan. Sube estos 6 archivos con la misma cuenta/grupo dueña del juego:
--   Charge.ogg      -> SOUND_CHARGE        (carga: zumbido + golpes de cada sílaba)
--   VoiceCharge.ogg -> SOUND_VOICE_CHARGE  (voz "KA - ME - HA - ME")
--   VoiceFire.ogg   -> SOUND_VOICE_FIRE    (voz "HAAAA!")
--   Launch.ogg      -> SOUND_LAUNCH        (estallido al salir el haz)
--   BeamLoop.ogg    -> SOUND_BEAM          (haz en loop)
--   Impact.ogg      -> SOUND_IMPACT        (explosión)
-- Escribe solo los números, como texto: "123456789".
CFG.SOUND_SIMPLE       = true   -- true = usar los audios propios tal cual (sin capas ni cambios de pitch)
CFG.SOUND_CHARGE       = "103129752081716"
CFG.SOUND_VOICE_CHARGE = "105708552588832"
CFG.SOUND_VOICE_FIRE   = "116584010435159"
CFG.SOUND_LAUNCH       = "9126102564" -- PROVISIONAL (ProSoundEffects: Time Warp Big Explosion Blast 9)
CFG.SOUND_BEAM         = "9119845261" -- PROVISIONAL (ProSoundEffects: Synth Tone Constant Big Pulsing Low Pitch 1)
CFG.SOUND_IMPACT       = "9126102254" -- PROVISIONAL (ProSoundEffects: Time Warp Big Explosion Blast 1)
CFG.SOUND_CHARGE_VOL       = 1.0
CFG.SOUND_VOICE_CHARGE_VOL = 1.4
CFG.SOUND_VOICE_FIRE_VOL   = 1.5
CFG.SOUND_LAUNCH_VOL       = 1.3
CFG.SOUND_BEAM_VOL         = 1.0
CFG.SOUND_IMPACT_VOL       = 1.4
-- Solo si pones CFG.SOUND_SIMPLE = false (modo antiguo de capas con cambios de pitch):
CFG.SOUND_SUB   = ""
CFG.SOUND_VOICE = ""
----------------------------------------------------
-- MESH 3D PERSONALIZADO DE BLENDER
----------------------------------------------------
CFG.USE_CUSTOM_MESH = false
CFG.CUSTOM_MESH_ID  = "" -- Coloca tu ID de Mesh subido desde Blender aquí si deseas

----------------------------------------------------
-- TEXTURAS Y VEFX AVANZADOS (Safe Public Asset IDs)
----------------------------------------------------
CFG.USE_BEAM_TEXTURES = true
CFG.BEAM_CORE_TEXTURE = ""
CFG.BEAM_MID_TEXTURE = "rbxassetid://106295420686753" -- textura de energía (ForgeGUI)
CFG.BEAM_OUTER_TEXTURE = "rbxassetid://119010986410281" -- bordes suaves
CFG.PARTICLE_FLARE_TEXTURE = "rbxassetid://101962640702037" -- destello (ForgeGUI)
CFG.PARTICLE_SPARK_TEXTURE = "rbxasset://textures/particles/sparkles_main.dds"
-- Texturas dibujadas para el juego (blancas: se tiñen con el color de cada ataque)
CFG.TEX = {
	RING = "rbxassetid://104505276596144",   -- onda de choque (HD, con vetas de aire)
	ONDA = "rbxassetid://104505276596144",
	BOOM = "rbxassetid://132110650251727",   -- explosión animada (4x4)
	HUMO = "rbxassetid://114807217487171",   -- humo animado con volumen (4x4)
	DOMO = "rbxassetid://89398619940185",    -- estallido de energía: esfera con venas y borde vivo que se rompe en jirones (4x4)
	NUCLEO = "rbxassetid://102086407844463", -- su corazón blanco (4x4)
	HAZ = "rbxassetid://101494764025480",    -- cuerpo del rayo, con el borde encendido
	RAYOS = "rbxassetid://135993149726414",  -- destello de rayos de luz (4 dibujos, 2x2)
	PLASMA = "rbxassetid://98629480468878",  -- energía que corre por los rayos
	CRACKS = "rbxassetid://75461923666633",  -- grietas en el suelo
	SCORCH = "rbxassetid://117538278030071", -- quemadura
	HITS = "rbxassetid://136053176032633",   -- golpes (4 dibujos, 2x2)
	SLASH = "rbxassetid://106247089964827",  -- corte en media luna
	HEX = "rbxassetid://122280450118906", -- placa del escudo de la Barrera
	COLUMN = "rbxassetid://119010986410281", -- energía con bordes suaves (pilares y rayos)
	SMOKE = "rbxassetid://127106533493566",  -- humo de anime (4 dibujos, 2x2)
}
CFG.BOLT_TEXTURE = "rbxassetid://134677636627464" -- rayo eléctrico (ForgeGUI)

----------------------------------------------------
-- ESPIRALES Y DOMO DE ENERGÍA
----------------------------------------------------
CFG.SPIRAL_BEAMS_ENABLED = true
CFG.SPIRAL_RADIUS = 3.2
CFG.SPIRAL_SPEED = 15
CFG.ENERGY_DOME_ENABLED = true
CFG.DOME_MAX_RADIUS = 38

----------------------------------------------------
-- RENDIMIENTO
----------------------------------------------------
CFG.LOW_END = false
CFG.PART_MULT = 1
-- MULT vale siempre lo que PART_MULT en ese momento (Graficos lo cambia en plena partida): úsalo como  30 * CFG.MULT
CFG.MULT = setmetatable({}, {__mul = function(a, b) return (type(a) == "number" and a or b) * CFG.PART_MULT end})

----------------------------------------------------
-- CARGA VARIABLE: mantén la tecla para cargar y suéltala cuando quieras
----------------------------------------------------
CFG.MIN_HOLD  = 0.35 -- carga mínima (s) antes de poder disparar; un toque rápido espera esto
CFG.MAX_HOLD  = 1.5  -- s que se puede aguantar la carga completa; luego dispara sola
CFG.MIN_POWER = 0.2  -- potencia del disparo más rápido (1.0 = carga completa)

local function clamp01(x) return math.max(0, math.min(1, x)) end

-- potencia (0.2 .. 1) según cuánto cargó
function CFG.powerFromCharge(elapsed)
	return CFG.MIN_POWER + (1 - CFG.MIN_POWER) * clamp01(elapsed / CFG.CHARGE_TIME)
end
function CFG.beamDuration(power)  return CFG.BEAM_DURATION * (0.45 + 0.55 * power) end
function CFG.cooldownAfter(power) return CFG.COOLDOWN_AFTER * (0.35 + 0.65 * power) end
function CFG.damageFor(power)     return CFG.DAMAGE * (0.15 + 0.85 * power ^ 1.3) end
function CFG.impactScale(power)   return 0.35 + 0.9 * power ^ 1.5 end -- 0.43 (toque rápido) .. 1.25 (carga completa)
function CFG.beamLengthFor(power) return CFG.BEAM_LENGTH * (0.45 + 0.55 * power) end
function CFG.beamDps(power)       return CFG.BEAM_DPS * (0.3 + 0.7 * power) end
function CFG.beamHitRadius(power) return CFG.BEAM_HIT_RADIUS * (0.55 + 0.45 * power) end
function CFG.tierName(power)
	if power < 0.45 then return "Rápido" elseif power < 0.8 then return "Medio" end
	return "Completo"
end

----------------------------------------------------
-- GENKI DAMA (bola de energía gigante: mantén, suelta para lanzarla)
----------------------------------------------------
CFG.GENKI_CHARGE_TIME = 7.0  -- s para la bola al máximo
CFG.GENKI_MIN_HOLD    = 1.5  -- carga mínima antes de poder lanzar
CFG.GENKI_MAX_HOLD    = 2.0  -- s extra que se puede aguantar al máximo; luego la lanza sola
CFG.GENKI_MIN_POWER   = 0.3
CFG.GENKI_DAMAGE      = 260
CFG.GENKI_RADIUS      = 90   -- radio de explosión a potencia 1
CFG.GENKI_SPEED       = 55   -- studs/s de la bola en vuelo (lenta y amenazante)
CFG.GENKI_RANGE       = 220
CFG.GENKI_COOLDOWN    = 14
CFG.GENKI_SPHERE_MIN  = 1.5  -- radio de la bola al empezar a cargar (studs)
CFG.GENKI_KNOCKBACK   = 130  -- empuje (studs/s) de la explosión a potencia 1
CFG.GENKI_SPHERE_MAX  = 30   -- radio de la bola a carga completa (studs) -> 60 de diámetro

function CFG.genkiPower(elapsed)    return CFG.GENKI_MIN_POWER + (1 - CFG.GENKI_MIN_POWER) * clamp01(elapsed / CFG.GENKI_CHARGE_TIME) end
function CFG.genkiDamage(power)     return CFG.GENKI_DAMAGE * (0.2 + 0.8 * power ^ 1.2) end
function CFG.genkiRadius(power)     return CFG.GENKI_RADIUS * (0.15 + 0.85 * power ^ 1.6) end
-- radio de la bola según la fracción de carga (0..1) / según la potencia
function CFG.genkiSphereRadiusAt(frac)
	return CFG.GENKI_SPHERE_MIN + (CFG.GENKI_SPHERE_MAX - CFG.GENKI_SPHERE_MIN) * clamp01(frac) ^ 0.85
end
function CFG.genkiSphereRadius(p)
	return CFG.genkiSphereRadiusAt((p - CFG.GENKI_MIN_POWER) / (1 - CFG.GENKI_MIN_POWER))
end
function CFG.genkiCooldown(power)   return CFG.GENKI_COOLDOWN * (0.5 + 0.5 * power) end

----------------------------------------------------
-- KI (energía): las habilidades gastan ki; se recarga manteniendo [C]
----------------------------------------------------
-- Sonidos del cuerpo a cuerpo (Creator Store, gratuitos)
CFG.SOUND_SWING     = {"9120972444", "9120972321"}
CFG.SOUND_HIT       = {"132504023010884", "126895218143022"}
CFG.SOUND_HIT_HEAVY = {"82235785832022"}

CFG.WALK_SPEED       = 16
CFG.KI_MAX           = 100
CFG.KI_REGEN_PASSIVE = 1.5  -- ki por segundo sin hacer nada
CFG.KI_REGEN_CHARGE  = 24   -- ki por segundo manteniendo la tecla de cargar ki (quieto y vulnerable)
CFG.KI_KAME_MIN,  CFG.KI_KAME_MAX  = 12, 40 -- coste del Kamehameha: toque rápido .. carga completa
CFG.KI_GENKI_MIN, CFG.KI_GENKI_MAX = 25, 70 -- coste de la Genki Dama

function CFG.kiCostKame(power)
	return CFG.KI_KAME_MIN + (CFG.KI_KAME_MAX - CFG.KI_KAME_MIN) * clamp01((power - CFG.MIN_POWER) / (1 - CFG.MIN_POWER))
end
function CFG.kiCostGenki(power)
	return CFG.KI_GENKI_MIN + (CFG.KI_GENKI_MAX - CFG.KI_GENKI_MIN) * clamp01((power - CFG.GENKI_MIN_POWER) / (1 - CFG.GENKI_MIN_POWER))
end

----------------------------------------------------
-- RÁFAGA DE KI (bolitas rápidas; mantén la tecla para disparar seguido)
----------------------------------------------------
CFG.KIBLAST_COST     = 4
CFG.KIBLAST_DAMAGE   = 9
CFG.KIBLAST_SPEED    = 190  -- studs/s
CFG.KIBLAST_RANGE    = 170
CFG.KIBLAST_RADIUS   = 5    -- radio del estallido
CFG.KIBLAST_INTERVAL = 0.2  -- s entre disparos
CFG.KIBLAST_KNOCK    = 20

----------------------------------------------------
-- TELETRANSPORTE corto
----------------------------------------------------
CFG.TELEPORT_COST     = 10
CFG.TELEPORT_DIST     = 32
CFG.TELEPORT_COOLDOWN = 2.5

----------------------------------------------------
-- IMAGEN RESIDUAL (esquiva hacia atrás dejando una imagen falsa)
----------------------------------------------------
CFG.AFTERIMAGE_COST     = 8
CFG.AFTERIMAGE_DIST     = 18
CFG.AFTERIMAGE_COOLDOWN = 5
CFG.AFTERIMAGE_IFRAMES  = 0.7 -- s sin recibir daño al esquivar

----------------------------------------------------
-- VUELO  [V]
----------------------------------------------------
CFG.SPRINT_MULT    = 1.9  -- correr (mantener Shift) multiplica la velocidad a pie
CFG.FLY_SPRINT_MULT = 1.8 -- y volando
CFG.FLY_SPEED      = 60
CFG.FLY_KI_PER_SEC = 2.5
CFG.FLY_MIN_KI     = 5

----------------------------------------------------
-- TRANSFORMACIÓN (Super Saiyan)  [G]
----------------------------------------------------
CFG.CICLO_CIELO    = 14   -- minutos que dura la vuelta día/noche (CieloVivo y el Gran Mono usan la misma)
CFG.SSJ_MIN_KI      = 30   -- ki mínimo para transformarse
CFG.SSJ_KI_PER_SEC  = 3    -- ki que gasta por segundo
CFG.SSJ_DAMAGE_MULT = 1.5
CFG.SSJ_SPEED_MULT  = 1.6
CFG.GOLD            = Color3.fromRGB(255, 221, 80)

----------------------------------------------------
-- CHOQUE DE HACES (dos Kamehameha de frente)
----------------------------------------------------
CFG.CLASH_DURATION    = 9     -- s máximos de forcejeo
CFG.CLASH_MASH_PUSH   = 0.018 -- cuánto empuja cada pulsación (el recorrido completo es 1)
CFG.CLASH_POWER_PUSH  = 0.003 -- empuje constante por diferencia de potencia
CFG.CLASH_TENSION     = 1.2   -- al final del tiempo cada empujón vale (1 + esto) veces más
CFG.CLASH_SURGE_GAP   = {1.3, 2.2} -- s entre un aviso de ¡AHORA! y el siguiente
CFG.CLASH_SURGE_TIME  = 0.8   -- s para responder al aviso
CFG.CLASH_SURGE_PUSH  = 0.13  -- cuánto empuja acertar el aviso
CFG.CLASH_NPC_SURGE   = 0.45  -- probabilidad de que un NPC lo acierte
CFG.CLASH_NPC_RATE    = 5     -- pulsaciones por segundo que simula un enemigo
CFG.CLASH_DAMAGE_MULT = 1.5   -- el que pierde se come la explosión con este multiplicador
CFG.CLASH_ALIGN       = 14    -- studs de tolerancia para considerar que los haces están enfrentados

----------------------------------------------------
-- DESTRUCCIÓN DEL MAPA
----------------------------------------------------
CFG.DESTRUCT_RESPAWN = 40 -- s hasta que reaparece una roca rota
CFG.CRATER_LIFETIME  = 25 -- s que dura un cráter

----------------------------------------------------
-- KAIOKEN (transformación roja: pega y corre más, pero gasta ki y vida)
----------------------------------------------------
CFG.KAIOKEN_MIN_KI      = 20
CFG.KAIOKEN_KI_PER_SEC  = 2
CFG.KAIOKEN_HP_PER_SEC  = 1.5
CFG.KAIOKEN_DAMAGE_MULT = 1.35
CFG.KAIOKEN_SPEED_MULT  = 1.45
CFG.CRIMSON             = Color3.fromRGB(255, 35, 45)

----------------------------------------------------
-- POTENCIAL DESATADO (mejora temporal sin desgaste)
----------------------------------------------------
CFG.POTENTIAL_DURATION    = 20   -- s que dura
CFG.POTENTIAL_COOLDOWN    = 45   -- s de espera después
CFG.POTENTIAL_DAMAGE_MULT = 1.2
CFG.POTENTIAL_KI_REGEN    = 6    -- ki extra por segundo mientras dura

----------------------------------------------------
-- FINAL FLASH (ultimate: carga y haz dorado colosal)
----------------------------------------------------
CFG.FF_CHARGE_TIME = 4     -- s para la carga completa
CFG.FF_MIN_HOLD    = 1.2
CFG.FF_MAX_HOLD    = 1.5
CFG.FF_MIN_POWER   = 0.4
CFG.FF_DAMAGE      = 230   -- explosión final a potencia 1
CFG.FF_DPS         = 45    -- daño por segundo dentro del haz
CFG.FF_LENGTH      = 420
CFG.FF_HIT_RADIUS  = 9
CFG.FF_DURATION    = 2.6
CFG.FF_RADIUS      = 42    -- radio de la explosión a potencia 1
CFG.FF_KNOCKBACK   = 110
CFG.FF_COOLDOWN    = 25
CFG.FF_KI_MIN, CFG.FF_KI_MAX = 45, 85
function CFG.ffPower(elapsed)
	return CFG.FF_MIN_POWER + (1 - CFG.FF_MIN_POWER) * clamp01(elapsed / CFG.FF_CHARGE_TIME)
end
function CFG.kiCostFF(power)
	return CFG.FF_KI_MIN + (CFG.FF_KI_MAX - CFG.FF_KI_MIN) * clamp01((power - CFG.FF_MIN_POWER) / (1 - CFG.FF_MIN_POWER))
end

----------------------------------------------------
-- ESPADA DE KI (estocada que atraviesa a todos los que estén en línea)
----------------------------------------------------
CFG.SWORD_COST     = 18
CFG.SWORD_DAMAGE   = 45
CFG.SWORD_LENGTH   = 48
CFG.SWORD_WIDTH    = 7
CFG.SWORD_COOLDOWN = 6
CFG.SWORD_STUN     = 0.8   -- s que deja aturdido

return CFG
