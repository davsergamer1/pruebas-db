--[[
Personaje (ModuleScript): el personaje que crea cada jugador.
  Personaje.limpiar(raw)      -> datos válidos (lo usan servidor y cliente; nunca se confía en lo que llega)
  Personaje.alAzar()          -> datos al azar
  Personaje.vestir(char, d)   -> pone cuerpo, raza, piel, cara, pelo y ropa a un personaje R6 o R15 sin avatar
  Personaje.alturaRaiz(char)  -> a qué altura del suelo queda HumanoidRootPart con ese cuerpo
Rasgos de las razas (antenas, cuernos, cabezas...): EXTRAS y las mallas de RasgosPersonaje, llamadas <raza>_<campo>_<opción>.
Los colores se guardan como número de la paleta. Para añadir un peinado: malla en PelosPersonaje y una línea en PELOS.
]]
local Personaje = {}
local rgb = Color3.fromRGB

-- Lugar aparte donde se crea el personaje (PlaceId). 0 = PersonajeServer lo busca por el nombre "Creador de personaje"; si no existe, se crea aquí mismo.
Personaje.LUGAR_CREADOR = 73477691896547
Personaje.LUGAR_JUEGO = 113766147793554

-- color del aura de cada raza en la pantalla de creación
Personaje.AURA = {saiyajin = rgb(255, 196, 60), terricola = rgb(110, 190, 255), namekiano = rgb(120, 230, 110), majin = rgb(255, 120, 190), frio = rgb(176, 96, 255), androide = rgb(80, 235, 235)}
Personaje.RAZAS = {
	{id = "saiyajin", nombre = "Saiyajin", frase = "Raza guerrera. Cada derrota la hace más fuerte.", pelo = true,
		piel = {rgb(241, 200, 168), rgb(224, 172, 134), rgb(196, 140, 102), rgb(150, 100, 70), rgb(98, 64, 46)}},
	{id = "terricola", nombre = "Terrícola", frase = "Sin cola ni cuernos. Técnica, disciplina y corazón.", pelo = true,
		piel = {rgb(246, 212, 184), rgb(232, 184, 148), rgb(204, 150, 110), rgb(156, 106, 74), rgb(92, 60, 44)}},
	{id = "namekiano", nombre = "Namekiano", frase = "Sabio y paciente. Oye el ki a kilómetros.", pelo = false,
		piel = {rgb(112, 160, 82), rgb(86, 134, 72), rgb(134, 172, 96), rgb(70, 112, 86), rgb(150, 164, 80)}},
	{id = "majin", nombre = "Majin", frase = "Nacido de la magia. Se toma la pelea como un juego.", pelo = false,
		piel = {rgb(236, 154, 176), rgb(214, 122, 152), rgb(180, 130, 196), rgb(136, 178, 206), rgb(168, 172, 180)}},
	{id = "frio", nombre = "Raza del Frío", frase = "Viene de un mundo helado. Elegante y despiadada.", pelo = false,
		piel = {rgb(232, 230, 238), rgb(196, 188, 214), rgb(162, 178, 204), rgb(120, 112, 130), rgb(214, 178, 178)}},
	{id = "androide", nombre = "Androide", frase = "Energía sin límite bajo una piel casi humana.", pelo = true,
		piel = {rgb(244, 214, 194), rgb(226, 184, 156), rgb(198, 150, 118), rgb(142, 100, 74), rgb(96, 66, 52)}},
}
-- Peinados: tamaño, posición y giro respecto a la cabeza, medidos para que tapen el cráneo y dejen libre la cara.
-- grupo: 1 guerreros, 2 largos, 3 ninja, 4 cortos · familia: qué pelo le sale al transformarse (FORMAS_PELO)
local V, PI, G = Vector3.new, math.pi, math.pi / 2
Personaje.GRUPOS_PELO = {"Guerreros", "Largos", "Ninja", "Cortos"}
Personaje.PELOS = {
	{nombre = "Sin pelo", grupo = 4},
	{nombre = "Héroe", grupo = 1, familia = "heroe", malla = "P4732228147", tam = V(3.38, 2.33, 3.07), pos = V(0, 0.74, 0.05), giro = PI},
	{nombre = "Aventurero", grupo = 1, familia = "heroe", malla = "P12548124725", tam = V(3.36, 2.54, 2.75), pos = V(0, 0.89, -0.03), giro = 0},
	{nombre = "Príncipe", grupo = 1, familia = "principe", malla = "P560180459", tam = V(2.40, 2.61, 2.80), pos = V(0, 0.77, 0.38), giro = 0},
	{nombre = "Élite", grupo = 1, familia = "principe", malla = "P5613984297", tam = V(2.57, 2.38, 2.39), pos = V(0, 0.62, 0.33), giro = PI},
	{nombre = "Fusión", grupo = 1, familia = "principe", malla = "P560152258", tam = V(2.19, 2.34, 2.61), pos = V(0, 0.72, 0.15), giro = 0},
	{nombre = "Danza", grupo = 1, familia = "principe", malla = "P560186510", tam = V(3.18, 2.92, 3.11), pos = V(0, 0.82, 0.15), giro = 0},
	{nombre = "Mestizo", grupo = 1, familia = "mestizo", malla = "P4732238104", tam = V(2.39, 2.73, 2.24), pos = V(0, 1.06, 0.16), giro = PI},
	{nombre = "Relámpago", grupo = 1, familia = "mestizo", malla = "P4732283609", tam = V(2.84, 3.28, 3.11), pos = V(0, 1.06, 0.57), giro = PI},
	{nombre = "Legendario", grupo = 1, familia = "legendario", malla = "P550266491", tam = V(3.57, 3.40, 2.85), pos = V(0, 0.31, 0.55), giro = 0},
	{nombre = "Berserker", grupo = 1, familia = "legendario", malla = "P1428056751", tam = V(3.41, 2.95, 2.5), pos = V(0, 0.93, 0.62), giro = 0},
	{nombre = "Salvaje", grupo = 1, familia = "legendario", malla = "P16800469074", tam = V(2.56, 2.76, 2.49), pos = V(0, 0.40, 0.20), giro = 0},
	{nombre = "Rebelde", grupo = 1, familia = "heroe", malla = "P1549040109", tam = V(3.46, 2.90, 3.69), pos = V(0, 0.86, 0.2), giro = PI},
	{nombre = "Cometa", grupo = 1, familia = "heroe", malla = "P882034409", tam = V(2.83, 3.53, 3.00), pos = V(0, 0.33, 0.45), giro = PI},
	{nombre = "Tormenta", grupo = 1, familia = "heroe", malla = "P718821056", tam = V(3.34, 2.55, 2.96), pos = V(0, 0.77, 0.49), giro = PI},
	{nombre = "Erizo", grupo = 1, familia = "heroe", malla = "P749161109", tam = V(3.07, 2.34, 2.59), pos = V(0, 0.53, 0.00), giro = PI},
	{nombre = "Sereno", grupo = 1, familia = "heroe", malla = "P1450336702", tam = V(3.41, 2.71, 2.44), pos = V(0, 1.02, 0.20), giro = 0},
	{nombre = "Puntas", grupo = 1, familia = "heroe", malla = "P4732261638", tam = V(2.16, 2.70, 2.17), pos = V(0, 1.06, 0.28), giro = PI},
	{nombre = "Primitivo", grupo = 2, familia = "heroe", malla = "P560196103", tam = V(2.70, 3.81, 3.16), pos = V(0, 0.02, 0.21), giro = 0},
	{nombre = "Ancestral", grupo = 2, familia = "principe", malla = "P560200113", tam = V(2.84, 4.57, 3.48), pos = V(0, -0.09, 0.32), giro = 0},
	{nombre = "Vengador", grupo = 3, familia = "principe", malla = "P743525533", tam = V(1.80, 2.46, 2.71), pos = V(0, 0.46, -0.1), giro = 0, cabeceo = G},
	{nombre = "Clan", grupo = 3, familia = "principe", malla = "P743527615", tam = V(1.99, 2.85, 3.22), pos = V(0, -0.04, 0.30), giro = 0, cabeceo = G},
	{nombre = "Sombra", grupo = 3, familia = "propio", malla = "P1004836957", tam = V(1.97, 2.69, 2.77), pos = V(0, 0.43, 0.63), giro = 0},
	{nombre = "Viento", grupo = 3, familia = "propio", malla = "P1004862461", tam = V(1.72, 2.69, 2.41), pos = V(0, 0.05, 0.55), giro = 0},
	{nombre = "Seda", grupo = 2, familia = "propio", malla = "P524417279", tam = V(2.44, 2.30, 2.15), pos = V(0, 0.02, 0.50), giro = PI},
	{nombre = "Lluvia", grupo = 2, familia = "propio", malla = "P524428225", tam = V(2.01, 2.34, 2.09), pos = V(0, 0.3, 0.21), giro = PI},
	{nombre = "Melena", grupo = 2, familia = "propio", malla = "PMelena", tam = V(2.08, 2.85, 1.74), pos = V(0, 0.02, 0.08), giro = 0},
	{nombre = "Rebelde largo", grupo = 2, familia = "propio", malla = "P473590288", tam = V(2.48, 3.61, 2.77), pos = V(0, 0.09, 0.01), giro = PI},
	{nombre = "Coleta", grupo = 2, familia = "propio", malla = "PColeta", tam = V(2.07, 3.27, 1.91), pos = V(0, -0.25, 0.22), giro = 0},
	{nombre = "Coletas", grupo = 2, familia = "propio", malla = "PColetas", tam = V(2.38, 3.24, 1.98), pos = V(0, -0.37, 0.40), giro = 0},
	{nombre = "Ondas", grupo = 2, familia = "propio", malla = "POndas", tam = V(2.40, 2.95, 1.91), pos = V(0, -0.15, 0.14), giro = 0},
	{nombre = "Cortina", grupo = 4, familia = "propio", malla = "PCortina", tam = V(1.86, 2.14, 1.70), pos = V(0, -0.26, 0.12), giro = 0},
	{nombre = "Liso", grupo = 4, familia = "propio", malla = "PLiso", tam = V(1.54, 1.93, 1.37), pos = V(0, 0.06, 0.05), giro = 0},
	{nombre = "Samurái", grupo = 4, familia = "propio", malla = "Samurai", tam = V(1.57, 2.35, 1.96), pos = V(0, 0.02, 0.00), giro = 0},
	{nombre = "Cresta", grupo = 4, familia = "propio", malla = "Cresta", tam = V(0.61, 2.34, 2.45), pos = V(0, 0.02, 0.00), giro = 0},
}
-- pelo de cada transformación según la familia. Sin entrada: el peinado propio, teñido.
Personaje.FORMAS_PELO = {
	heroe = {
		ssj = {malla = "P430344159", tam = V(2.96, 3.36, 3.03), pos = V(0, 1.13, 0.50), giro = 0},
		ssj2 = {malla = "P14029161440", tam = V(2.70, 3.27, 2.67), pos = V(0, 1.09, 0.35), giro = PI},
		ssb = {malla = "P430344159", tam = V(2.96, 3.36, 3.03), pos = V(0, 1.13, 0.50), giro = 0},
		ui = {malla = "P12645108619", tam = V(3.48, 2.24, 3.11), pos = V(0, 0.92, -0.10), giro = 0},
	},
	principe = {
		ssj = {malla = "P5613984297", tam = V(2.57, 2.38, 2.39), pos = V(0, 0.62, 0.33), giro = PI},
		ssj2 = {malla = "P133170455753960", tam = V(2.71, 2.67, 2.23), pos = V(0, 0.76, 0.20), giro = 0},
		ssb = {malla = "P5613984297", tam = V(2.57, 2.38, 2.39), pos = V(0, 0.62, 0.33), giro = PI},
	},
	mestizo = {
		ssj = {malla = "P4732261638", tam = V(2.16, 2.70, 2.17), pos = V(0, 0.94, 0.28), giro = PI},
		ssj2 = {malla = "P4732283609", tam = V(2.84, 3.28, 3.11), pos = V(0, 1.06, 0.57), giro = PI},
		ssb = {malla = "P4732238104", tam = V(2.39, 2.73, 2.24), pos = V(0, 1.06, 0.16), giro = PI},
	},
	legendario = {
		ssj = {malla = "P1428056751", tam = V(3.41, 3.11, 2.68), pos = V(0, 0.73, 0.47), giro = 0},
		ssj2 = {malla = "P550266491", tam = V(3.57, 3.40, 2.85), pos = V(0, 0.31, 0.55), giro = 0},
		ssb = {malla = "P1549025649", tam = V(3.54, 3.77, 2.92), pos = V(0, 0.59, 0.57), giro = PI},
		ui = {malla = "P16800469074", tam = V(2.56, 2.76, 2.49), pos = V(0, 0.40, 0.20), giro = 0},
	},
	propio = {},
}
-- Peinados que cambian de malla al transformarse (su familia los calca). Todos los demás se transforman en SU PROPIO pelo, erizado.
local CALCADOS = {["Héroe"] = true, ["Aventurero"] = true, ["Príncipe"] = true, ["Élite"] = true, ["Mestizo"] = true, ["Relámpago"] = true, ["Puntas"] = true}
-- cuánto se levanta (alto) y se abre (ancho) el pelo propio en cada forma
local ERIZADO = {ssj = {1.16, 1.03}, ssj2 = {1.28, 1.05}, ssb = {1.18, 1.03}, ui = {1.07, 1.02}}
-- SSJ3: el mismo para todos, púas hacia atrás, melena hasta los muslos y frente marcada sin cejas (se esculpe en ServerStorage.TallerPeloSSJ3)
local SSJ3 = {malla = "PSSJ3", tam = V(4.040, 6.120, 2.897), pos = V(0.000, -0.940, 0.479), giro = 0, frente = {malla = "PSSJ3Frente", tam = V(1.024, 0.260, 0.334), pos = V(-0.001, 0.141, -0.502)}}
local propias = {}
local function formaPropia(n, forma)
	local def, e = Personaje.PELOS[n], ERIZADO[forma]
	if not (def and def.malla and e) then return nil end
	local clave = n .. forma
	if not propias[clave] then
		local d = table.clone(def)
		local alto = (def.familia == "propio" and def.pos.Y < 0.3) and 1 + (e[1] - 1) * 0.35 or e[1] -- los largos y lisos casi no se levantan
		-- hay mallas tumbadas (cabeceo): su eje de arriba es otro
		d.tam = def.tam * (def.cabeceo and V(e[2], e[2], alto) or V(e[2], alto, e[2]))
		d.pos = def.pos + V(0, def.tam.Y * (alto - 1) * 0.44, 0) -- crece hacia arriba: las puntas de abajo no se cierran bajo la barbilla
		propias[clave] = d
	end
	return propias[clave]
end
Personaje.COLOR_PELO = {rgb(36, 34, 42), rgb(62, 40, 30), rgb(112, 68, 40), rgb(196, 146, 70), rgb(150, 44, 32), rgb(214, 210, 214), rgb(60, 78, 150), rgb(112, 66, 140), rgb(204, 104, 146), rgb(62, 128, 98), rgb(232, 206, 120), rgb(214, 96, 40), rgb(96, 190, 220), rgb(120, 122, 130), rgb(96, 18, 34), rgb(170, 220, 150)}
Personaje.COLOR_OJOS = {rgb(40, 34, 34), rgb(104, 62, 34), rgb(52, 110, 180), rgb(48, 136, 84), rgb(214, 160, 40), rgb(188, 40, 40), rgb(130, 74, 176), rgb(90, 200, 210)}
Personaje.COLOR_ROPA = {rgb(222, 104, 34), rgb(44, 66, 130), rgb(152, 34, 36), rgb(44, 44, 50), rgb(232, 230, 224), rgb(82, 60, 124), rgb(46, 104, 74), rgb(206, 164, 62), rgb(70, 132, 170), rgb(122, 88, 60), rgb(204, 110, 146), rgb(128, 130, 138), rgb(168, 60, 24), rgb(28, 40, 74), rgb(150, 178, 90), rgb(60, 36, 30)}
Personaje.MIRADAS = {
	{nombre = "Serio", cara = "rbxassetid://120288837873662", iris = "rbxassetid://77104556080808"},
	{nombre = "Fiero", cara = "rbxassetid://102352833579036", iris = "rbxassetid://111441628772122"},
	{nombre = "Amable", cara = "rbxassetid://112421595812350", iris = "rbxassetid://83615720251978"},
	{nombre = "Frío", cara = "rbxassetid://139256092821719", iris = "rbxassetid://114891570718506"},
	{nombre = "Decidida", cara = "rbxassetid://75816259854183", iris = "rbxassetid://129748552227262"},
	{nombre = "Malvada", cara = "rbxassetid://104452121713913", iris = "rbxassetid://102293345921687"},
	{nombre = "Tranquila", cara = "rbxassetid://126654888451340", iris = "rbxassetid://114983473180215"},
	{nombre = "Veterano", cara = "rbxassetid://79092702974342", iris = "rbxassetid://103763811269040"},
}
Personaje.CAMISAS = {
	{nombre = "Gi de combate", id = "rbxassetid://74190793856996"},
	{nombre = "Armadura", id = "rbxassetid://126855087000200"},
	{nombre = "Chaqueta", id = "rbxassetid://135479326387217"},
	{nombre = "Sin mangas", id = "rbxassetid://88212379754444"},
	{nombre = "Gi de maestro", id = "rbxassetid://125123157581850"},
	{nombre = "Traje de élite", id = "rbxassetid://87296120473177"},
	{nombre = "Vendajes", id = "rbxassetid://105778910646416"},
	{nombre = "Torso al aire", id = "rbxassetid://91148451263175"},
}
Personaje.PANTALONES = {
	{nombre = "Ancho", id = "rbxassetid://126899350835162"},
	{nombre = "Ajustado", id = "rbxassetid://116377511892626"},
	{nombre = "Roto", id = "rbxassetid://76300829270374"},
	{nombre = "Con placas", id = "rbxassetid://112370251959123"},
}
-- accesorios por zonas: se puede llevar uno de cada. n = número de pieza en accesorios()
Personaje.CABEZA = {{nombre = "Nada", n = 1}, {nombre = "Rastreador", n = 2}, {nombre = "Cinta", n = 3}, {nombre = "Gafas", n = 7}, {nombre = "Pendientes", n = 6}, {nombre = "Máscara", n = 11}, {nombre = "Aureola", n = 10}}
Personaje.ESPALDA = {{nombre = "Nada", n = 1}, {nombre = "Capa", n = 4}, {nombre = "Espada", n = 5}, {nombre = "Báculo", n = 12}, {nombre = "Caparazón", n = 13}}
Personaje.CUERPO = {{nombre = "Nada", n = 1}, {nombre = "Bufanda", n = 8}, {nombre = "Hombreras", n = 9}, {nombre = "Medallón", n = 14}}
-- color del aura al cargar ki. El primero es el de la raza
Personaje.COLOR_AURA = {rgb(255, 255, 255), rgb(90, 190, 255), rgb(255, 206, 70), rgb(255, 70, 60), rgb(110, 235, 110), rgb(190, 100, 255), rgb(255, 120, 200), rgb(255, 140, 40), rgb(70, 240, 220), rgb(236, 240, 255)}
function Personaje.colorAura(d) return d.colorAura == 1 and Personaje.AURA[Personaje.RAZAS[d.raza].id] or Personaje.COLOR_AURA[d.colorAura] end
-- ═════ Cuerpo ═════
-- torso = {ancho, alto, fondo} · brazo y pierna = {grosor, largo} · cabeza = tamaño. Es solo aspecto: la fuerza la dan la raza y los puntos
Personaje.CUERPOS = {
	{nombre = "Equilibrado", torso = {1, 1, 1}, brazo = {1, 1}, pierna = {1, 1}, cabeza = 1},
	{nombre = "Esbelto", torso = {0.86, 1, 0.84}, brazo = {0.76, 1}, pierna = {0.82, 1.04}, cabeza = 0.97},
	{nombre = "Atlético", torso = {1.1, 1, 1}, brazo = {1, 1}, pierna = {0.94, 1.02}, cabeza = 1},
	{nombre = "Musculoso", torso = {1.24, 1.03, 1.2}, brazo = {1.28, 1.02}, pierna = {1.1, 0.98}, cabeza = 0.98},
	{nombre = "Corpulento", torso = {1.3, 1, 1.5}, brazo = {1.14, 0.96}, pierna = {1.24, 0.9}, cabeza = 1.05},
	{nombre = "Zancudo", torso = {0.92, 0.9, 0.9}, brazo = {0.82, 1.08}, pierna = {0.84, 1.2}, cabeza = 0.94},
	{nombre = "Compacto", torso = {1.02, 0.86, 1.05}, brazo = {0.98, 0.84}, pierna = {1, 0.74}, cabeza = 1.12},
	{nombre = "Coloso", torso = {1.34, 1.1, 1.3}, brazo = {1.4, 1.12}, pierna = {1.2, 0.96}, cabeza = 0.94},
}
-- sexo del personaje: el cuerpo es EL MISMO para todos (así cada animación vale para todos). Solo cambian los pelos y caras que ofrece el creador
Personaje.SEXOS = {"Hombre", "Mujer"}
local function juego(...) local t = {} for _, n in ipairs({...}) do t[n] = true end return t end
local PELO_MUJER = juego("Rebelde", "Cometa", "Puntas", "Primitivo", "Ancestral", "Sombra", "Viento", "Seda", "Lluvia", "Melena", "Rebelde largo", "Coleta", "Coletas", "Ondas", "Cortina", "Liso")
local SOLO_MUJER = juego("Seda", "Melena", "Coleta", "Coletas", "Ondas", "Decidida", "Malvada", "Tranquila")
local CARA_MUJER = juego("Decidida", "Malvada", "Tranquila", "Amable")
-- ¿se ofrece esta opción a este sexo? (lo ya guardado se respeta siempre)
function Personaje.ofrece(sexo, campo, i)
	local it = campo == "pelo" and Personaje.PELOS[i] or campo == "mirada" and Personaje.MIRADAS[i]
	if not it or campo == "pelo" and i == 1 then return true end
	if sexo == 2 then return (campo == "pelo" and PELO_MUJER or CARA_MUJER)[it.nombre] == true end
	return not SOLO_MUJER[it.nombre]
end
Personaje.ALTOS = {0.82, 0.88, 0.94, 1, 1.07, 1.14, 1.22}
Personaje.ANCHOS = {0.8, 0.87, 0.94, 1, 1.07, 1.15, 1.24}

-- ═════ Rasgos propios de cada raza: hasta tres campos con su pestaña en el creador ═════
Personaje.EXTRAS = {
	saiyajin = {{campo = "rasgo", tab = "Cola", color = "colorRasgo", "Suelta", "En la cintura", "Corta", "Sin cola"}},
	namekiano = {
		{campo = "rasgo", tab = "Antenas", color = "colorRasgo", "Clásicas", "Largas", "Cortas", "Hacia atrás", "En espiral", "Cuatro", "De guerrero", "Veterano", "Con bulbo"},
		{campo = "craneo", tab = "Cabeza", "Lisa", "Alta", "Con crestas", "De sabio", "Nuca larga", "Ceño marcado"},
		{campo = "marca", tab = "Orejas", color = "colorMarca", "Puntiagudas", "Largas", "Cortas", "Caídas", "Dobles"}},
	majin = {
		{campo = "rasgo", tab = "Antena", color = "colorRasgo", "Clásica", "Corta", "Larguísima", "Doble", "Corona", "Caracola", "Al frente", "Melena"},
		{campo = "craneo", tab = "Cabeza", "Lisa", "En punta", "Redonda", "Con bultos", "Cresta", "Ancha"},
		{campo = "marca", tab = "Detalles", color = "colorMarca", "Poros", "Orejas", "Aletas", "Púas", "Nada"}},
	frio = {
		{campo = "rasgo", tab = "Cuernos", color = "colorRasgo", "Curvos", "Largos", "Al frente", "Hacia atrás", "Cuatro", "Corona", "De rey", "Sin cuernos"},
		{campo = "craneo", tab = "Cabeza", "Lisa", "Alargada", "Con aletas", "Mandíbula", "Cúpula", "Placas"},
		{campo = "marca", tab = "Gemas", color = "colorMarca", "En la frente", "Casco", "Tres", "Mejillas", "Nada"}},
	androide = {{campo = "rasgo", tab = "Módulos", color = "colorRasgo", "Auriculares", "Antena", "Placas", "Núcleo", "Nada"}},
}
-- el 1 es el color natural de la raza
Personaje.COLOR_RASGO = {false, rgb(36, 32, 38), rgb(232, 228, 216), rgb(150, 34, 34), rgb(222, 104, 34), rgb(222, 176, 72), rgb(96, 170, 84), rgb(40, 96, 66), rgb(70, 170, 200), rgb(44, 78, 160), rgb(110, 62, 160), rgb(214, 100, 150), rgb(98, 62, 42), rgb(140, 144, 152), rgb(80, 235, 235), rgb(255, 80, 70)}
-- color natural de un rasgo, para la muestra "de la raza" del creador
function Personaje.colorNatural(d, campo)
	local r = Personaje.RAZAS[d.raza]
	local piel = r.piel[d.piel]
	local oscuro = piel:Lerp(Color3.new(), 0.28)
	if campo == "colorMarca" then return r.id == "frio" and rgb(98, 52, 140) or r.id == "majin" and d.marca ~= 2 and d.marca ~= 3 and oscuro or piel end
	return ({saiyajin = rgb(84, 52, 34), namekiano = oscuro, frio = rgb(46, 40, 48), androide = rgb(90, 200, 255)})[r.id] or piel
end
-- cuánto sube el rasgo (o la gema) según la forma de la cabeza, para que no quede enterrado
local ALZA = {
	namekiano = {campo = "rasgo", [2] = V(0, 0.2, 0), [3] = V(0, 0.05, -0.02), [4] = V(0, 0.34, -0.02), [5] = V(0, 0.04, 0), [6] = V(0, 0.08, -0.05)},
	majin = {campo = "rasgo", [2] = V(0, 0.32, 0), [3] = V(0, 0.32, 0.05), [4] = V(0, 0.14, 0), [5] = V(0, 0.05, 0), [6] = V(0, 0.05, 0)},
	frio = {campo = "marca", [2] = V(0, 0.06, 0), [3] = V(0, 0.1, -0.02), [4] = V(0, 0.06, 0), [5] = V(0, 0.32, 0.02), [6] = V(0, 0.06, 0)},
}
-- opciones de un campo de raza (1 si esa raza no lo tiene)
function Personaje.opcionesRaza(raza, campo)
	for _, e in ipairs(Personaje.EXTRAS[Personaje.RAZAS[raza].id] or {}) do if e.campo == campo then return #e, e end end
	return 1
end

-- qué se puede elegir y cuántas opciones tiene
local CAMPOS = {sexo = #Personaje.SEXOS, raza = #Personaje.RAZAS, piel = 5, pelo = #Personaje.PELOS, colorPelo = #Personaje.COLOR_PELO, mirada = #Personaje.MIRADAS, colorOjos = #Personaje.COLOR_OJOS,
	camisa = #Personaje.CAMISAS, colorCamisa = #Personaje.COLOR_ROPA, pantalon = #Personaje.PANTALONES, colorPantalon = #Personaje.COLOR_ROPA,
	cabeza = #Personaje.CABEZA, colorCabeza = #Personaje.COLOR_ROPA, espalda = #Personaje.ESPALDA, colorEspalda = #Personaje.COLOR_ROPA,
	cuerpo = #Personaje.CUERPO, colorCuerpo = #Personaje.COLOR_ROPA, colorAura = #Personaje.COLOR_AURA,
	tipo = #Personaje.CUERPOS, alto = #Personaje.ALTOS, ancho = #Personaje.ANCHOS, colorRasgo = #Personaje.COLOR_RASGO, colorMarca = #Personaje.COLOR_RASGO}
local DE_RAZA = {"rasgo", "craneo", "marca"} -- su número de opciones depende de la raza
local BASE = {sexo = 1, raza = 1, piel = 1, pelo = 2, colorPelo = 1, mirada = 1, colorOjos = 1, camisa = 1, colorCamisa = 1, pantalon = 1, colorPantalon = 1, cabeza = 1, colorCabeza = 9, espalda = 1, colorEspalda = 3, cuerpo = 1, colorCuerpo = 8, colorAura = 1,
	tipo = 1, alto = 4, ancho = 4, rasgo = 1, craneo = 1, marca = 1, colorRasgo = 1, colorMarca = 1}
local VERSION = 2 -- cambia cuando cambia el orden de los peinados: los personajes de antes conservan todo menos el pelo

function Personaje.limpiar(raw)
	local d = {}
	raw = type(raw) == "table" and raw or {}
	local actual = raw.version == VERSION
	for k, n in pairs(CAMPOS) do
		local v = raw[k]
		if k == "pelo" and not actual then v = nil end
		d[k] = (type(v) == "number" and v == v and v % 1 == 0 and v >= 1 and v <= n) and v or BASE[k]
	end
	for _, k in ipairs(DE_RAZA) do
		local v = raw[k]
		d[k] = (type(v) == "number" and v % 1 == 0 and v >= 1 and v <= Personaje.opcionesRaza(d.raza, k)) and v or 1
	end
	if d.sexo == 2 and d.camisa == 8 then d.camisa = 7 end -- sin torso al aire: vendajes
	d.version = VERSION
	return d
end
function Personaje.alAzar()
	local d = {version = VERSION}
	for k, n in pairs(CAMPOS) do d[k] = math.random(n) end
	for _, k in ipairs({"pelo", "mirada"}) do while k == "pelo" and d[k] == 1 or not Personaje.ofrece(d.sexo, k, d[k]) do d[k] = math.random(CAMPOS[k]) end end
	if d.sexo == 2 and d.camisa == 8 then d.camisa = 7 end
	for _, k in ipairs(DE_RAZA) do d[k] = math.random((Personaje.opcionesRaza(d.raza, k))) end
	for _, k in ipairs({"colorRasgo", "colorMarca"}) do if math.random() < 0.6 then d[k] = 1 end end
	d.alto, d.ancho = math.random(2, 6), math.random(2, 6)
	if math.random() < 0.5 then d.colorPelo = math.random(4) end -- que los tonos naturales salgan más
	for _, k in ipairs({"cabeza", "espalda", "cuerpo"}) do if math.random() < 0.55 then d[k] = 1 end end
	return d
end

-- vivo = articulación que mueve FisicaPersonaje (pelo y cola); el resto va fijo
-- Las medidas son para un cuerpo normal: si la pieza base (torso o cabeza) es más grande o más chica, se ajustan solas
local function pegar(p, base, cf, vivo)
	local e = base:GetAttribute("Escala")
	if e then
		local f = V((cf.XVector * e).Magnitude, (cf.YVector * e).Magnitude, (cf.ZVector * e).Magnitude)
		if p:IsA("Part") and p.Shape == Enum.PartType.Ball then f = V(1, 1, 1) * ((f.X + f.Y + f.Z) / 3) end
		p.Size *= f
		cf = CFrame.new(cf.Position * e) * cf.Rotation
	end
	p.Anchored, p.CanCollide, p.CanTouch, p.CanQuery, p.Massless = false, false, false, false, true
	p.CFrame = base.CFrame * cf
	local w = Instance.new(vivo and "Motor6D" or "Weld")
	w.Name = vivo and "Fisica" or "Weld"
	w.Part0, w.Part1, w.C0 = base, p, cf
	w.Parent = p
end
-- tubo que se afina a lo largo de una curva (colas, cuernos, antenas)
local function tubo(padre, base, pts, r0, r1, color, material, n, vivo)
	local function en(t) -- Bezier de 4 puntos
		local u = 1 - t
		return pts[1] * u ^ 3 + pts[2] * 3 * u * u * t + pts[3] * 3 * u * t * t + pts[4] * t ^ 3
	end
	for i = 0, n do
		local t = i / n
		local a, r = en(t), r0 + (r1 - r0) * t
		local bola = Instance.new("Part")
		bola.Shape, bola.Size, bola.Color, bola.Material = Enum.PartType.Ball, Vector3.one * r * 2, color, material
		bola.Name = "B" .. i
		pegar(bola, base, CFrame.new(a), vivo)
		bola.Parent = padre
		if i < n then
			local b = en((i + 1) / n)
			local c = Instance.new("Part")
			c.Shape, c.Size, c.Color, c.Material = Enum.PartType.Cylinder, Vector3.new((b - a).Magnitude, r * 1.94, r * 1.94), color, material
			c.Name = "C" .. i
			pegar(c, base, CFrame.lookAt((a + b) / 2, b) * CFrame.Angles(0, math.pi / 2, 0), vivo)
			c.Parent = padre
		end
	end
end
-- cuerpo R6 a medida. Siempre parte de las medidas estándar, así que se puede llamar las veces que haga falta.
-- HumanoidRootPart no cambia: los golpes y las colisiones son iguales para todos.
local function cuerpo(char, d)
	local torso, head, root = char:FindFirstChild("Torso"), char:FindFirstChild("Head"), char:FindFirstChild("HumanoidRootPart")
	if not (torso and head and root) or head:IsA("MeshPart") then return end
	local c, h, w = Personaje.CUERPOS[d.tipo], Personaje.ALTOS[d.alto], Personaje.ANCHOS[d.ancho]
	local t = V(c.torso[1] * w, c.torso[2] * h, c.torso[3] * w)
	local b, bl = c.brazo[1] * w, c.brazo[2] * h
	local p, pl = c.pierna[1] * w, c.pierna[2] * h
	local k = c.cabeza * (0.5 + 0.3 * h + 0.2 * w) -- la cabeza cambia menos que el resto
	torso.Size, head.Size = V(2, 2, 1) * t, V(2, 1, 1) * k
	torso:SetAttribute("Escala", t)
	head:SetAttribute("Escala", V(k, k, k))
	local function junta(padre, nombre, c0, c1)
		local j = padre:FindFirstChild(nombre)
		if j and j:IsA("Motor6D") then j.C0, j.C1 = CFrame.new(c0) * j.C0.Rotation, CFrame.new(c1) * j.C1.Rotation end
	end
	for _, l in ipairs({{"Left", -1}, {"Right", 1}}) do
		local n, s = l[1], l[2]
		local brazo, pierna = char:FindFirstChild(n .. " Arm"), char:FindFirstChild(n .. " Leg")
		if brazo then brazo.Size = V(b, 2 * bl, b) end
		if pierna then pierna.Size = V(p, 2 * pl, p) end
		junta(torso, n .. " Shoulder", V(s * t.X, 0.5 * t.Y, 0), V(-s * b / 2, 0.5 * bl, 0))
		junta(torso, n .. " Hip", V(s * p, -t.Y, 0), V(s * p / 2, pl, 0))
	end
	junta(torso, "Neck", V(0, t.Y, 0), V(0, -0.5 * k, 0))
	junta(root, "RootJoint", V(0, t.Y - 1, 0), Vector3.zero) -- los pies siguen tocando el suelo
end
function Personaje.alturaRaiz(char)
	local p, r, h = char:FindFirstChild("Left Leg"), char:FindFirstChild("HumanoidRootPart"), char:FindFirstChildOfClass("Humanoid")
	if p and r then return p.Size.Y + r.Size.Y / 2 end
	return r and h and h.HipHeight + r.Size.Y / 2 or 3
end

-- pone una malla de RasgosPersonaje (y su segunda pieza "_b", si la tiene)
local function malla(m, base, nombre, piel, tinte, alza)
	for i, sufijo in ipairs({"", "_b"}) do
		local molde = script.Parent.RasgosPersonaje:FindFirstChild(nombre .. sufijo)
		if molde then
			local p, rol = molde:Clone(), molde:GetAttribute("Rol")
			p.Color = rol == "piel" and piel or rol == "oscuro" and piel:Lerp(Color3.new(), 0.28) or rol == "gema" and rgb(98, 52, 140) or rgb(46, 40, 48)
			if tinte and i == 1 then p.Color = tinte elseif tinte and rol == "oscuro" then p.Color = tinte:Lerp(Color3.new(), 0.35) end
			p.Reflectance = rol == "gema" and 0.18 or rol == "hueso" and 0.05 or 0
			pegar(p, base, CFrame.new(molde:GetAttribute("Centro") + (alza or Vector3.zero)))
			p.Parent = m
		end
	end
end
local function rasgos(char, raza, piel, d)
	local head, waist = char:FindFirstChild("Head"), char:FindFirstChild("LowerTorso") or char:FindFirstChild("Torso")
	if not (head and waist) then return end
	local m = Instance.new("Model")
	m.Name = "RasgosRaza"
	local W = waist.Name == "Torso" and Vector3.new(0, -0.75, 0.05) or Vector3.zero -- en R6 la cola sale de la parte baja del torso
	local LISO, TELA = Enum.Material.SmoothPlastic, Enum.Material.Fabric
	local tinte, tinteM = Personaje.COLOR_RASGO[d.colorRasgo] or nil, Personaje.COLOR_RASGO[d.colorMarca] or nil
	local function cola(pts, r0, r1, color, material, n) -- la mueve FisicaPersonaje, tramo a tramo
		local c = Instance.new("Model")
		c.Name = "Cola"
		c:SetAttribute("Tramos", n)
		tubo(c, waist, pts, r0, r1, color, material, n, true)
		c.Parent = m
	end
	if raza == "saiyajin" then
		local pelaje = tinte or rgb(84, 52, 34)
		if d.rasgo == 1 then
			cola({V(0, -0.05, 0.45) + W, V(0.3, -0.5, 1.6) + W, V(1.1, -1.5, 1.7) + W, V(1.5, -0.2, 2.1) + W}, 0.17, 0.1, pelaje, TELA, 10)
		elseif d.rasgo == 2 and waist.Name == "Torso" then
			malla(m, waist, "saiyajin_rasgo_2", pelaje, pelaje)
			for _, p in ipairs(m:GetChildren()) do p.Material = TELA end
		elseif d.rasgo == 3 then
			cola({V(0, -0.05, 0.45) + W, V(0, -0.15, 0.9) + W, V(0.1, -0.1, 1.2) + W, V(0.2, 0.2, 1.4) + W}, 0.18, 0.13, pelaje, TELA, 5)
		end
	elseif raza == "androide" then
		local luz, metal = tinte or rgb(90, 200, 255), rgb(150, 152, 158)
		local CIL = Enum.PartType.Cylinder
		local function p(base, forma, tam, cf, col, mat)
			local o = Instance.new("Part")
			o.Shape, o.Size, o.Color, o.Material = forma, tam, col, mat
			pegar(o, base, cf)
			o.Parent = m
		end
		for _, s in ipairs({-1, 1}) do
			if d.rasgo <= 2 then
				p(head, CIL, V(0.12, 0.3, 0.3), CFrame.new(s * 0.6, 0, 0), metal, Enum.Material.Metal)
				p(head, CIL, V(0.14, 0.13, 0.13), CFrame.new(s * 0.61, 0, 0), luz, Enum.Material.Neon)
			elseif d.rasgo == 3 then -- placas en las sienes con una línea de luz
				p(head, Enum.PartType.Block, V(0.08, 0.34, 0.5), CFrame.new(s * 0.6, 0.02, -0.02), metal, Enum.Material.Metal)
				p(head, Enum.PartType.Block, V(0.1, 0.05, 0.42), CFrame.new(s * 0.605, -0.04, -0.02), luz, Enum.Material.Neon)
				p(head, Enum.PartType.Block, V(0.1, 0.05, 0.24), CFrame.new(s * 0.605, 0.08, 0.05), luz, Enum.Material.Neon)
			end
		end
		if d.rasgo == 2 then
			p(head, CIL, V(0.95, 0.06, 0.06), CFrame.new(0.68, 0.5, 0.04) * CFrame.Angles(0.12, 0, math.pi / 2), metal, Enum.Material.Metal)
			p(head, Enum.PartType.Ball, V(0.15, 0.15, 0.15), CFrame.new(0.68, 1, 0.1), luz, Enum.Material.Neon)
		elseif d.rasgo == 4 and waist.Name == "Torso" then -- núcleo de energía en el pecho
			local g = CFrame.new(0, 0.3, -0.5) * CFrame.Angles(0, math.pi / 2, 0)
			p(waist, CIL, V(0.1, 0.62, 0.62), g, metal, Enum.Material.Metal)
			p(waist, CIL, V(0.14, 0.44, 0.44), g, luz, Enum.Material.Neon)
			p(waist, CIL, V(0.17, 0.2, 0.2), g, rgb(60, 62, 70), Enum.Material.Metal)
		end
	else -- namekianos, majin y raza del frío: mallas esculpidas
		if raza == "frio" then cola({V(0, -0.05, 0.4) + W, V(0, -1.2, 1.4) + W, V(0.3, -2.2, 2.4) + W, V(1, -1.3, 3.6) + W}, 0.34, 0.07, piel, LISO, 11) end
		local alza = ALZA[raza]
		for _, e in ipairs(Personaje.EXTRAS[raza] or {}) do
			local c = e.campo
			malla(m, head, raza .. "_" .. c .. "_" .. d[c], piel, c == "rasgo" and tinte or c == "marca" and tinteM or nil, alza and alza.campo == c and alza[d.craneo])
		end
	end
	m.Parent = char
end

local function accesorios(char, n, color)
	local head, torso = char:FindFirstChild("Head"), char:FindFirstChild("Torso") or char:FindFirstChild("UpperTorso")
	if n == 1 or not (head and torso) then return end
	local m = Instance.new("Model")
	m.Name = "AccesoriosPersonaje"
	local M, A = Enum.Material, CFrame.Angles
	local function p(base, tam, cf, col, mat, forma, transp)
		local o = Instance.new("Part")
		o.Shape, o.Size, o.Color, o.Material, o.Transparency = forma or Enum.PartType.Block, tam, col, mat or M.SmoothPlastic, transp or 0
		pegar(o, base, cf)
		o.Parent = m
		return o
	end
	local CIL, BOLA = Enum.PartType.Cylinder, Enum.PartType.Ball
	local negro, gris, oro = rgb(24, 24, 28), rgb(168, 172, 180), rgb(222, 176, 72)
	if n == 2 then -- rastreador en el ojo
		p(head, V(0.22, 0.42, 0.42), CFrame.new(0.68, 0.05, 0), rgb(226, 226, 222), nil, CIL)
		p(head, V(0.26, 0.2, 0.2), CFrame.new(0.7, 0.05, 0), color, M.Neon, CIL)
		p(head, V(0.1, 0.14, 0.62), CFrame.new(0.69, 0.1, -0.36), rgb(226, 226, 222))
		p(head, V(0.46, 0.36, 0.05), CFrame.new(0.42, 0.1, -0.72) * A(0, 0.18, 0), color, M.SmoothPlastic, nil, 0.35)
	elseif n == 3 then -- cinta anudada
		p(head, V(0.17, 1.31, 1.31), CFrame.new(0, 0.3, 0) * A(0, 0, math.pi / 2), color, M.Fabric, CIL)
		p(head, V(0.2, 0.2, 0.16), CFrame.new(0, 0.3, 0.68), color, M.Fabric)
		p(head, V(0.16, 0.75, 0.04), CFrame.new(0.15, -0.05, 0.82) * A(-0.35, 0, 0.3), color, M.Fabric)
		p(head, V(0.16, 0.9, 0.04), CFrame.new(-0.13, -0.1, 0.86) * A(-0.4, 0, -0.2), color, M.Fabric)
	elseif n == 4 then -- capa en tres tramos
		p(torso, V(2.15, 0.22, 0.8), CFrame.new(0, 1, 0.28), color, M.Fabric)
		p(torso, V(2.1, 1.3, 0.09), CFrame.new(0, 0.38, 0.66) * A(-0.1, 0, 0), color, M.Fabric)
		p(torso, V(2.3, 1.3, 0.09), CFrame.new(0, -0.83, 0.86) * A(-0.22, 0, 0), color, M.Fabric)
		p(torso, V(2.5, 1.2, 0.09), CFrame.new(0, -1.95, 1.2) * A(-0.36, 0, 0), color, M.Fabric)
		for _, s in ipairs({-1, 1}) do p(torso, V(0.12, 0.34, 0.34), CFrame.new(s * 0.78, 0.82, -0.52) * A(0, math.pi / 2, 0), oro, M.Metal, CIL) end
	elseif n == 5 then -- espada cruzada a la espalda
		local g = CFrame.new(0, 0.1, 0.66) * A(0, 0, 0.7)
		p(torso, V(0.3, 2.9, 0.16), g * CFrame.new(0, -0.35, 0), color, M.Leather)
		p(torso, V(0.34, 0.2, 0.2), g * CFrame.new(0, -1.75, 0), oro, M.Metal)
		p(torso, V(0.75, 0.13, 0.24), g * CFrame.new(0, 1.16, 0), oro, M.Metal)
		p(torso, V(0.7, 0.17, 0.17), g * CFrame.new(0, 1.56, 0) * A(0, 0, math.pi / 2), negro, M.Fabric, CIL)
		p(torso, V(0.24, 0.24, 0.24), g * CFrame.new(0, 1.96, 0), oro, M.Metal, BOLA)
		p(torso, V(0.2, 2.5, 0.05), CFrame.new(0, 0, -0.52) * A(0, 0, -0.7), rgb(92, 60, 38), M.Leather)
	elseif n == 6 then
		for _, s in ipairs({-1, 1}) do
			p(head, V(0.1, 0.1, 0.1), CFrame.new(s * 0.65, -0.18, 0), oro, M.Metal, BOLA)
			p(head, V(0.2, 0.2, 0.2), CFrame.new(s * 0.67, -0.36, 0), color, M.Glass, BOLA)
		end
	elseif n == 7 then
		for _, s in ipairs({-1, 1}) do
			p(head, V(0.44, 0.26, 0.05), CFrame.new(s * 0.27, 0.1, -0.68) * A(0, -s * 0.2, 0), color:Lerp(negro, 0.6), M.Glass, nil, 0.08)
			p(head, V(0.05, 0.07, 0.7), CFrame.new(s * 0.63, 0.14, -0.3), negro, M.Metal)
		end
		p(head, V(0.16, 0.05, 0.05), CFrame.new(0, 0.15, -0.71), negro, M.Metal)
	elseif n == 8 then
		p(torso, V(0.36, 1.5, 1.5), CFrame.new(0, 1.06, 0) * A(0, 0, math.pi / 2), color, M.Fabric, CIL)
		p(torso, V(0.26, 1.34, 1.34), CFrame.new(0, 1.26, 0) * A(0.08, 0, math.pi / 2), color:Lerp(negro, 0.15), M.Fabric, CIL)
		p(torso, V(0.44, 1.5, 0.08), CFrame.new(0.4, 0.4, 0.86) * A(-0.28, 0, 0.12), color, M.Fabric)
		p(torso, V(0.44, 1.1, 0.08), CFrame.new(0.52, -0.75, 1.2) * A(-0.4, 0, 0.1), color, M.Fabric)
	elseif n == 9 then
		for _, s in ipairs({-1, 1}) do
			p(torso, V(1.15, 0.2, 1.3), CFrame.new(s * 1.4, 1.06, 0) * A(0, 0, -s * 0.22), rgb(226, 222, 210), M.Metal)
			p(torso, V(0.2, 0.22, 1.34), CFrame.new(s * 1.92, 0.94, 0) * A(0, 0, -s * 0.22), color, M.Metal)
		end
	elseif n == 10 then
		for i = 0, 17 do
			local g = CFrame.Angles(0, i * math.pi / 9, 0)
			p(head, V(0.27, 0.1, 0.12), CFrame.new(0, 2.5, 0) * g * CFrame.new(0, 0, 0.68), rgb(255, 226, 130), M.Neon)
		end
	elseif n == 11 then -- máscara de ninja: tapa boca y nariz
		p(head, V(0.46, 1.29, 1.29), CFrame.new(0, -0.32, 0) * A(0, 0, math.pi / 2), color, M.Fabric, CIL)
		p(head, V(0.06, 1.31, 1.31), CFrame.new(0, -0.1, 0) * A(0, 0, math.pi / 2), color:Lerp(negro, 0.35), M.Fabric, CIL)
	elseif n == 12 then -- báculo a la espalda
		local g = CFrame.new(0, 0.2, 0.68) * A(0, 0, -0.65)
		p(torso, V(4.4, 0.22, 0.22), g * A(0, 0, math.pi / 2), color, M.Wood, CIL)
		for _, s in ipairs({-1, 1}) do p(torso, V(0.16, 0.28, 0.28), g * CFrame.new(0, s * 2.15, 0) * A(0, 0, math.pi / 2), oro, M.Metal, CIL) end
		p(torso, V(0.2, 2.5, 0.05), CFrame.new(0, 0, -0.52) * A(0, 0, 0.65), rgb(92, 60, 38), M.Leather)
	elseif n == 13 then -- caparazón de entrenamiento
		local function bulto(tam, cf, col, mat)
			local o = p(torso, tam, cf, col, mat)
			local e = Instance.new("SpecialMesh")
			e.MeshType, e.Parent = Enum.MeshType.Sphere, o
		end
		bulto(V(2.3, 2.7, 1.5), CFrame.new(0, 0, 0.72), color, M.SmoothPlastic)
		bulto(V(2.6, 3, 0.5), CFrame.new(0, 0, 0.66), rgb(226, 206, 160), M.SmoothPlastic)
		for i = 0, 6 do -- placas
			local a = i * math.pi / 3
			local x, y = i == 6 and 0 or math.sin(a) * 0.68, i == 6 and 0 or math.cos(a) * 0.8
			local n = Vector3.new(x / 1.32, y / 1.82, math.sqrt(1 - (x / 1.15) ^ 2 - (y / 1.35) ^ 2) / 0.75).Unit -- normal del caparazón en ese punto
			local z = 0.72 + 0.75 * math.sqrt(1 - (x / 1.15) ^ 2 - (y / 1.35) ^ 2)
			bulto(V(0.62, 0.7, 0.2), CFrame.lookAt(V(x, y, z), V(x, y, z) + n), color:Lerp(negro, 0.35), M.SmoothPlastic)
		end
		for _, s in ipairs({-1, 1}) do p(torso, V(0.24, 1.9, 0.06), CFrame.new(s * 0.62, 0.05, -0.51), rgb(92, 60, 38), M.Leather) end
	elseif n == 14 then -- medallón con cadena
		for _, s in ipairs({-1, 1}) do p(torso, V(0.09, 0.95, 0.06), CFrame.new(s * 0.26, 0.6, -0.53) * A(0, 0, -s * 0.5), oro, M.Metal) end
		p(torso, V(0.12, 0.52, 0.52), CFrame.new(0, 0.14, -0.55) * A(0, math.pi / 2, 0), oro, M.Metal, CIL)
		p(torso, V(0.16, 0.3, 0.3), CFrame.new(0, 0.14, -0.57) * A(0, math.pi / 2, 0), color, M.Glass, CIL)
	end
	m.Parent = char
end

-- pieza de pelo lista para pegar en la cabeza (def: una entrada de PELOS o de FORMAS_PELO)
function Personaje.pelo(head, def, color)
	local malla = def and def.malla and script.Parent.PelosPersonaje:FindFirstChild(def.malla)
	if not malla then return nil end
	local h = malla:Clone()
	h.Size, h.Color = def.tam, color
	pegar(h, head, CFrame.new(def.pos) * CFrame.Angles(def.cabeceo or 0, def.giro, 0), true)
	h:SetAttribute("Tam", h.Size) -- tamaño de reposo: la física lo estira con el viento
	h:SetAttribute("Mechones", def.mechones ~= false and def.familia ~= "propio" and def.pos.Y > 0.3 or nil)
	if def.malla ~= "Cresta" and def.malla ~= "Samurai" then -- casquete del color del pelo: que nunca asome el cráneo entre mechones
		local g = Instance.new("Part")
		g.Name, g.Size, g.Color, g.Material = "Casquete", Vector3.new(2, 1, 1), color, Enum.Material.SmoothPlastic
		local e = Instance.new("SpecialMesh")
		e.MeshType, e.Scale, e.Parent = Enum.MeshType.Head, Vector3.new(1.28, 0.92, 1.26), g
		pegar(g, head, CFrame.new(0, 0.21, 0.07))
		g.Parent = h
		-- nacimiento del pelo en la frente y en la nuca: ahí es donde se veía calvo
		for i, q in ipairs({{V(1.33, 0.98, 0.94), V(0, 0.09, 0.24)}, {V(1.3, 0.3, 1.31), V(0, 0.5, 0)}}) do
			if i == 2 and def.familia == "propio" then break end -- los lisos ya caen por la frente
			local c = g:Clone()
			c:ClearAllChildren()
			c.Size = V(2, 1, 1)
			local s = e:Clone()
			s.Scale, s.Parent = q[1], c
			c.Name = "Raiz"
			pegar(c, head, CFrame.new(q[2]))
			c.Parent = g
		end
	end
	if def.frente then -- arco de las cejas, del color de la piel
		local q = def.frente
		local f = script.Parent.PelosPersonaje[q.malla]:Clone()
		f.Name, f.Size = "Frente", q.tam
		local cab = head.Parent and head.Parent:FindFirstChild("Cabeza")
		f.Color = (cab or head).Color
		pegar(f, head, CFrame.new(q.pos))
		f.Parent = h
	end
	return h
end
-- color y visibilidad de un pelo con su casquete
function Personaje.tenir(h, color)
	h.Color = color
	local g = h:FindFirstChild("Casquete")
	if not g then return end
	g.Color = color
	for _, c in ipairs(g:GetChildren()) do if c:IsA("BasePart") then c.Color = color end end
end
function Personaje.mostrar(h, transparencia)
	h.Transparency = transparencia
	if h:FindFirstChild("Frente") then h.Frente.Transparency = transparencia end
	local g = h:FindFirstChild("Casquete")
	if not g then return end
	g.Transparency = transparencia
	for _, c in ipairs(g:GetChildren()) do if c:IsA("BasePart") then c.Transparency = transparencia end end
end
function Personaje.peloForma(char, forma)
	if forma == "ssj3" then return SSJ3 end
	local n = char:GetAttribute("PeloNumero")
	local def = n and Personaje.PELOS[n]
	if def and not CALCADOS[def.nombre] then return formaPropia(n, forma) end
	local f = Personaje.FORMAS_PELO[char:GetAttribute("PeloFamilia") or "heroe"]
	return f and f[forma] or n and formaPropia(n, forma) or nil
end

function Personaje.vestir(char, raw)
	local d = Personaje.limpiar(raw)
	local raza = Personaje.RAZAS[d.raza]
	local piel = raza.piel[d.piel]
	local head = char:FindFirstChild("Head")
	if not head then return end
	char:SetAttribute("RazaSinPelo", not raza.pelo or nil) -- a estas razas no les sale melena al transformarse
	char:SetAttribute("PeloFamilia", raza.pelo and Personaje.PELOS[d.pelo].familia or nil)
	char:SetAttribute("PeloNumero", raza.pelo and d.pelo or nil)
	char:SetAttribute("ColorAura", d.colorAura ~= 1 and Personaje.COLOR_AURA[d.colorAura] or nil)
	cuerpo(char, d)
	-- fuera lo anterior
	for _, o in ipairs(char:GetChildren()) do
		if o:IsA("Accessory") or o:IsA("Shirt") or o:IsA("Pants") or o:IsA("ShirtGraphic") or o:IsA("BodyColors") or o:IsA("CharacterMesh") or o.Name == "HairPersonaje" or o.Name == "RasgosRaza" or o.Name == "AccesoriosPersonaje" or o.Name == "Cabeza" then o:Destroy() end
	end
	for _, o in ipairs(head:GetChildren()) do if o:IsA("Decal") then o:Destroy() end end
	local bc = Instance.new("BodyColors")
	for _, k in ipairs({"HeadColor3", "TorsoColor3", "LeftArmColor3", "RightArmColor3", "LeftLegColor3", "RightLegColor3"}) do bc[k] = piel end
	bc.Parent = char
	for _, p in ipairs(char:GetChildren()) do if p:IsA("BasePart") and p.Name ~= "HumanoidRootPart" then p.Color = piel end end
	-- cara: la cabeza R15 estándar trae su propia cara, así que se tapa con una cabeza clásica
	local cab = head
	if head:IsA("MeshPart") then
	cab = Instance.new("Part")
	cab.Name, cab.Size, cab.Color, cab.Material = "Cabeza", Vector3.new(2, 1, 1), piel, Enum.Material.SmoothPlastic
	local forma = Instance.new("SpecialMesh")
	forma.MeshType, forma.Scale = Enum.MeshType.Head, Vector3.one * 1.22
	forma.Parent = cab
	pegar(cab, head, CFrame.new(0, 0, 0))
	cab.Parent = char
	head.Transparency = 1
	end
	local mir = Personaje.MIRADAS[d.mirada]
	for i, q in ipairs({{"face", mir.cara, Color3.new(1, 1, 1)}, {"Iris", mir.iris, Personaje.COLOR_OJOS[d.colorOjos]:Lerp(Color3.new(1, 1, 1), 0.12)}}) do
		local f = Instance.new("Decal")
		f.Name, f.Texture, f.Color3, f.Face, f.ZIndex = q[1], q[2], q[3], Enum.NormalId.Front, i
		f.Parent = cab
	end
	-- ropa
	local s, p = Instance.new("Shirt"), Instance.new("Pants")
	s.ShirtTemplate, s.Color3 = Personaje.CAMISAS[d.camisa].id, Personaje.COLOR_ROPA[d.colorCamisa]
	p.PantsTemplate, p.Color3 = Personaje.PANTALONES[d.pantalon].id, Personaje.COLOR_ROPA[d.colorPantalon]
	s.Parent, p.Parent = char, char
	-- pelo: un modelo propio (los accesorios pierden sus piezas internas al ponérselos); las transformaciones lo tiñen y lo ocultan
	local h = raza.pelo and Personaje.pelo(head, Personaje.PELOS[d.pelo], Personaje.COLOR_PELO[d.colorPelo])
	if h then
		local acc = Instance.new("Model")
		acc.Name = "HairPersonaje"
		h.Name, h.Parent = "Handle", acc
		acc.Parent = char
	end
	rasgos(char, raza.id, piel, d)
	char:AddTag("ConFisica") -- pelo y cola con movimiento (StarterPlayerScripts.FisicaPersonaje)
	for _, z in ipairs({{"CABEZA", "cabeza", "colorCabeza"}, {"ESPALDA", "espalda", "colorEspalda"}, {"CUERPO", "cuerpo", "colorCuerpo"}}) do
		accesorios(char, Personaje[z[1]][d[z[2]]].n, Personaje.COLOR_ROPA[d[z[3]]])
	end
	return d
end

return Personaje
