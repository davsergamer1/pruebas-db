--[[
Personaje (ModuleScript): el personaje que crea cada jugador.
  Personaje.limpiar(raw)      -> datos válidos (lo usan servidor y cliente; nunca se confía en lo que llega)
  Personaje.alAzar()          -> datos al azar
  Personaje.vestir(char, d)   -> pone raza, piel, cara, pelo y ropa a un personaje R6 o R15 sin avatar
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
	{nombre = "Aventurero", grupo = 1, familia = "heroe", malla = "P12548124725", tam = V(3.36, 2.54, 2.75), pos = V(0, 0.49, 0.27), giro = 0},
	{nombre = "Príncipe", grupo = 1, familia = "principe", malla = "P560180459", tam = V(2.40, 2.61, 2.80), pos = V(0, 0.77, 0.38), giro = 0},
	{nombre = "Élite", grupo = 1, familia = "principe", malla = "P5613984297", tam = V(2.57, 2.38, 2.39), pos = V(0, 0.62, 0.33), giro = PI},
	{nombre = "Fusión", grupo = 1, familia = "principe", malla = "P560152258", tam = V(2.19, 2.34, 2.61), pos = V(0, 0.72, 0.15), giro = 0},
	{nombre = "Danza", grupo = 1, familia = "principe", malla = "P560186510", tam = V(3.18, 2.92, 3.11), pos = V(0, 0.82, 0.15), giro = 0},
	{nombre = "Mestizo", grupo = 1, familia = "mestizo", malla = "P4732238104", tam = V(2.39, 2.73, 2.24), pos = V(0, 1.06, 0.16), giro = PI},
	{nombre = "Relámpago", grupo = 1, familia = "mestizo", malla = "P4732283609", tam = V(2.84, 3.28, 3.11), pos = V(0, 1.06, 0.57), giro = PI},
	{nombre = "Legendario", grupo = 1, familia = "legendario", malla = "P550266491", tam = V(3.57, 3.40, 2.85), pos = V(0, 0.31, 0.55), giro = 0},
	{nombre = "Berserker", grupo = 1, familia = "legendario", malla = "P1428056751", tam = V(3.41, 3.11, 2.68), pos = V(0, 0.73, 0.47), giro = 0},
	{nombre = "Salvaje", grupo = 1, familia = "legendario", malla = "P16800469074", tam = V(2.56, 2.76, 2.49), pos = V(0, 0.40, 0.20), giro = 0},
	{nombre = "Rebelde", grupo = 1, familia = "heroe", malla = "P1549040109", tam = V(3.46, 2.90, 3.69), pos = V(0, 0.56, 0.75), giro = 0},
	{nombre = "Cometa", grupo = 1, familia = "heroe", malla = "P882034409", tam = V(2.83, 3.53, 3.00), pos = V(0, 0.13, 0.20), giro = PI},
	{nombre = "Tormenta", grupo = 1, familia = "heroe", malla = "P718821056", tam = V(3.34, 2.55, 2.96), pos = V(0, 0.77, 0.49), giro = PI},
	{nombre = "Erizo", grupo = 1, familia = "heroe", malla = "P749161109", tam = V(3.07, 2.34, 2.59), pos = V(0, 0.53, 0.00), giro = PI},
	{nombre = "Sereno", grupo = 1, familia = "heroe", malla = "P1450336702", tam = V(3.41, 2.71, 2.44), pos = V(0, 1.02, 0.20), giro = 0},
	{nombre = "Puntas", grupo = 1, familia = "mestizo", malla = "P459959355", tam = V(2.23, 2.63, 2.18), pos = V(0, 0.35, 0.32), giro = G},
	{nombre = "Primitivo", grupo = 2, familia = "heroe", malla = "P560196103", tam = V(2.70, 3.81, 3.16), pos = V(0, 0.02, 0.21), giro = 0},
	{nombre = "Ancestral", grupo = 2, familia = "principe", malla = "P560200113", tam = V(2.84, 4.57, 3.48), pos = V(0, -0.09, 0.32), giro = 0},
	{nombre = "Vengador", grupo = 3, familia = "principe", malla = "P743525533", tam = V(1.80, 2.46, 2.71), pos = V(0, 0.16, 0.10), giro = 0, cabeceo = G},
	{nombre = "Clan", grupo = 3, familia = "principe", malla = "P743527615", tam = V(1.99, 2.85, 3.22), pos = V(0, -0.04, 0.30), giro = 0, cabeceo = G},
	{nombre = "Sombra", grupo = 3, familia = "propio", malla = "P1004836957", tam = V(1.97, 2.69, 2.77), pos = V(0, 0.43, 0.63), giro = 0},
	{nombre = "Viento", grupo = 3, familia = "propio", malla = "P1004862461", tam = V(1.72, 2.69, 2.41), pos = V(0, 0.05, 0.55), giro = 0},
	{nombre = "Seda", grupo = 2, familia = "propio", malla = "P524417279", tam = V(2.44, 2.30, 2.15), pos = V(0, 0.02, 0.50), giro = PI},
	{nombre = "Lluvia", grupo = 2, familia = "propio", malla = "P524428225", tam = V(2.01, 2.34, 2.09), pos = V(0, 0.05, 0.21), giro = PI},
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
		ssj3 = {malla = "P437432504", tam = V(2.57, 3.14, 3.44), pos = V(0, 0.06, 0.45), giro = 0},
		ssb = {malla = "P430344159", tam = V(2.96, 3.36, 3.03), pos = V(0, 1.13, 0.50), giro = 0},
		ui = {malla = "P12645108619", tam = V(3.48, 2.24, 3.11), pos = V(0, 0.92, -0.10), giro = 0},
	},
	principe = {
		ssj = {malla = "P5613984297", tam = V(2.57, 2.38, 2.39), pos = V(0, 0.62, 0.33), giro = PI},
		ssj2 = {malla = "P133170455753960", tam = V(2.71, 2.67, 2.23), pos = V(0, 0.76, 0.20), giro = 0},
		ssj3 = {malla = "P473590288", tam = V(2.48, 3.61, 2.77), pos = V(0, 0.09, 0.01), giro = PI},
		ssb = {malla = "P5613984297", tam = V(2.57, 2.38, 2.39), pos = V(0, 0.62, 0.33), giro = PI},
		ui = {malla = "P15175902759", tam = V(2.49, 2.68, 3.51), pos = V(0, 1.01, 0.40), giro = -G},
	},
	mestizo = {
		ssj = {malla = "P4732261638", tam = V(2.16, 2.70, 2.17), pos = V(0, 0.94, 0.28), giro = PI},
		ssj2 = {malla = "P4732283609", tam = V(2.84, 3.28, 3.11), pos = V(0, 1.06, 0.57), giro = PI},
		ssj3 = {malla = "P473590288", tam = V(2.48, 3.61, 2.77), pos = V(0, 0.09, 0.01), giro = PI},
		ssb = {malla = "P4732238104", tam = V(2.39, 2.73, 2.24), pos = V(0, 1.06, 0.16), giro = PI},
		ui = {malla = "P12645108619", tam = V(3.48, 2.24, 3.11), pos = V(0, 0.92, -0.10), giro = 0},
	},
	legendario = {
		ssj = {malla = "P1428056751", tam = V(3.41, 3.11, 2.68), pos = V(0, 0.73, 0.47), giro = 0},
		ssj2 = {malla = "P550266491", tam = V(3.57, 3.40, 2.85), pos = V(0, 0.31, 0.55), giro = 0},
		ssj3 = {malla = "P550179303", tam = V(2.49, 2.94, 2.65), pos = V(0, 0.18, 0.20), giro = PI},
		ssb = {malla = "P1549025649", tam = V(3.54, 3.77, 2.92), pos = V(0, 0.59, 0.57), giro = PI},
		ui = {malla = "P16800469074", tam = V(2.56, 2.76, 2.49), pos = V(0, 0.40, 0.20), giro = 0},
	},
	propio = {
		ssj3 = {malla = "P473590288", tam = V(2.48, 3.61, 2.77), pos = V(0, 0.09, 0.01), giro = PI},
	},
}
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
-- qué se puede elegir y cuántas opciones tiene
local CAMPOS = {raza = #Personaje.RAZAS, piel = 5, pelo = #Personaje.PELOS, colorPelo = #Personaje.COLOR_PELO, mirada = #Personaje.MIRADAS, colorOjos = #Personaje.COLOR_OJOS,
	camisa = #Personaje.CAMISAS, colorCamisa = #Personaje.COLOR_ROPA, pantalon = #Personaje.PANTALONES, colorPantalon = #Personaje.COLOR_ROPA,
	cabeza = #Personaje.CABEZA, colorCabeza = #Personaje.COLOR_ROPA, espalda = #Personaje.ESPALDA, colorEspalda = #Personaje.COLOR_ROPA,
	cuerpo = #Personaje.CUERPO, colorCuerpo = #Personaje.COLOR_ROPA, colorAura = #Personaje.COLOR_AURA}
local BASE = {raza = 1, piel = 1, pelo = 2, colorPelo = 1, mirada = 1, colorOjos = 1, camisa = 1, colorCamisa = 1, pantalon = 1, colorPantalon = 1, cabeza = 1, colorCabeza = 9, espalda = 1, colorEspalda = 3, cuerpo = 1, colorCuerpo = 8, colorAura = 1}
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
	d.version = VERSION
	return d
end
function Personaje.alAzar()
	local d = {version = VERSION}
	for k, n in pairs(CAMPOS) do d[k] = math.random(n) end
	if d.pelo == 1 then d.pelo = 2 end
	if math.random() < 0.5 then d.colorPelo = math.random(4) end -- que los tonos naturales salgan más
	for _, k in ipairs({"cabeza", "espalda", "cuerpo"}) do if math.random() < 0.55 then d[k] = 1 end end
	return d
end

-- vivo = articulación que mueve FisicaPersonaje (pelo y cola); el resto va fijo
local function pegar(p, base, cf, vivo)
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
local function rasgos(char, raza, piel)
	local head, waist = char:FindFirstChild("Head"), char:FindFirstChild("LowerTorso") or char:FindFirstChild("Torso")
	if not (head and waist) then return end
	local m = Instance.new("Model")
	m.Name = "RasgosRaza"
	local W = waist.Name == "Torso" and Vector3.new(0, -0.75, 0.05) or Vector3.zero -- en R6 la cola sale de la parte baja del torso
	local LISO, TELA = Enum.Material.SmoothPlastic, Enum.Material.Fabric
	local oscuro = piel:Lerp(Color3.new(0, 0, 0), 0.25)
	local function cola(pts, r0, r1, color, material, n) -- la mueve FisicaPersonaje, tramo a tramo
		local c = Instance.new("Model")
		c.Name = "Cola"
		c:SetAttribute("Tramos", n)
		tubo(c, waist, pts, r0, r1, color, material, n, true)
		c.Parent = m
	end
	local function orejas()
		for _, s in ipairs({-1, 1}) do tubo(m, head, {V(s * 0.55, -0.08, 0), V(s * 0.75, 0, 0.05), V(s * 0.88, 0.16, 0.14), V(s * 0.98, 0.42, 0.24)}, 0.15, 0.02, piel, LISO, 5) end
	end
	if raza == "saiyajin" then
		cola({V(0, -0.05, 0.45) + W, V(0.3, -0.5, 1.6) + W, V(1.1, -1.5, 1.7) + W, V(1.5, -0.2, 2.1) + W}, 0.17, 0.1, rgb(84, 52, 34), TELA, 10)
	elseif raza == "namekiano" then
		orejas()
		for _, s in ipairs({-1, 1}) do tubo(m, head, {V(s * 0.2, 0.5, -0.42), V(s * 0.24, 0.85, -0.6), V(s * 0.3, 0.98, -0.85), V(s * 0.32, 0.8, -1.02)}, 0.06, 0.05, oscuro, LISO, 6) end
	elseif raza == "majin" then
		tubo(m, head, {V(0, 0.42, 0.05), V(0, 1.25, 0.05), V(0, 1.45, 0.9), V(0, 0.55, 1.35)}, 0.36, 0.09, piel, LISO, 10)
		for _, s in ipairs({-1, 1}) do for i = -1, 1 do tubo(m, head, {V(s * 0.56, 0.08 + i * 0.14, i * 0.1), V(s * 0.58, 0.08 + i * 0.14, i * 0.1), V(s * 0.59, 0.08 + i * 0.14, i * 0.1), V(s * 0.6, 0.08 + i * 0.14, i * 0.1)}, 0.045, 0.04, oscuro, LISO, 1) end end
	elseif raza == "frio" then
		for _, s in ipairs({-1, 1}) do tubo(m, head, {V(s * 0.5, 0.25, 0), V(s * 0.95, 0.3, 0), V(s * 1.05, 0.65, 0), V(s * 0.95, 1.05, -0.08)}, 0.17, 0.02, rgb(40, 34, 40), LISO, 7) end
		cola({V(0, -0.05, 0.4) + W, V(0, -1.2, 1.4) + W, V(0.3, -2.2, 2.4) + W, V(1, -1.3, 3.6) + W}, 0.34, 0.07, piel, LISO, 11)
		local g = Instance.new("Part") -- placa brillante de la frente
		g.Shape, g.Size, g.Color, g.Material = Enum.PartType.Ball, V(0.62, 0.62, 0.62), rgb(98, 52, 140), Enum.Material.Glass
		pegar(g, head, CFrame.new(0, 0.42, -0.26)) g.Parent = m
	elseif raza == "androide" then
		for _, s in ipairs({-1, 1}) do
			local a = Instance.new("Part")
			a.Shape, a.Size, a.Color, a.Material = Enum.PartType.Cylinder, V(0.12, 0.3, 0.3), rgb(150, 152, 158), Enum.Material.Metal
			pegar(a, head, CFrame.new(s * 0.6, 0, 0)) a.Parent = m
			local l = Instance.new("Part")
			l.Shape, l.Size, l.Color, l.Material = Enum.PartType.Cylinder, V(0.14, 0.13, 0.13), rgb(90, 200, 255), Enum.Material.Neon
			pegar(l, head, CFrame.new(s * 0.61, 0, 0)) l.Parent = m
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
		p(torso, V(0.2, 2.75, 0.05), CFrame.new(0, 0, -0.52) * A(0, 0, -0.7), rgb(92, 60, 38), M.Leather).Size = V(0.2, 2.5, 0.05)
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
	h:SetAttribute("Tam", def.tam) -- tamaño de reposo: la física lo estira con el viento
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
			local s = e:Clone()
			s.Scale, s.Parent = q[1], c
			c.Name = "Raiz"
			pegar(c, head, CFrame.new(q[2]))
			c.Parent = g
		end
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
	local g = h:FindFirstChild("Casquete")
	if not g then return end
	g.Transparency = transparencia
	for _, c in ipairs(g:GetChildren()) do if c:IsA("BasePart") then c.Transparency = transparencia end end
end
function Personaje.peloForma(char, forma)
	local f = Personaje.FORMAS_PELO[char:GetAttribute("PeloFamilia") or "heroe"]
	return f and f[forma]
end

function Personaje.vestir(char, raw)
	local d = Personaje.limpiar(raw)
	local raza = Personaje.RAZAS[d.raza]
	local piel = raza.piel[d.piel]
	local head = char:FindFirstChild("Head")
	if not head then return end
	char:SetAttribute("RazaSinPelo", not raza.pelo or nil) -- a estas razas no les sale melena al transformarse
	char:SetAttribute("PeloFamilia", raza.pelo and Personaje.PELOS[d.pelo].familia or nil)
	char:SetAttribute("ColorAura", d.colorAura ~= 1 and Personaje.COLOR_AURA[d.colorAura] or nil)
	-- fuera lo anterior
	for _, o in ipairs(char:GetChildren()) do
		if o:IsA("Accessory") or o:IsA("Shirt") or o:IsA("Pants") or o:IsA("ShirtGraphic") or o:IsA("BodyColors") or o.Name == "HairPersonaje" or o.Name == "RasgosRaza" or o.Name == "AccesoriosPersonaje" or o.Name == "Cabeza" then o:Destroy() end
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
	rasgos(char, raza.id, piel)
	char:AddTag("ConFisica") -- pelo y cola con movimiento (StarterPlayerScripts.FisicaPersonaje)
	for _, z in ipairs({{"CABEZA", "cabeza", "colorCabeza"}, {"ESPALDA", "espalda", "colorEspalda"}, {"CUERPO", "cuerpo", "colorCuerpo"}}) do
		accesorios(char, Personaje[z[1]][d[z[2]]].n, Personaje.COLOR_ROPA[d[z[3]]])
	end
	return d
end

return Personaje
