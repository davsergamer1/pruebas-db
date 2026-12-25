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
-- giro/posición respecto a la cabeza
Personaje.PELOS = {
	{id = "calvo", nombre = "Sin pelo"},
	{id = "Heroe", nombre = "Héroe", tam = Vector3.new(3.150, 2.350, 2.300), pos = Vector3.new(0, 0.02, 0), giro = 0},
	{id = "Principe", nombre = "Príncipe", tam = Vector3.new(2.167, 2.810, 1.964), pos = Vector3.new(0, 0.02, 0), giro = 0},
	{id = "Mestizo", nombre = "Mestizo", tam = Vector3.new(2.240, 2.410, 1.980), pos = Vector3.new(0, 0.02, 0), giro = 0},
	{id = "Rebelde", nombre = "Rizado", tam = Vector3.new(2.168, 1.932, 2.360), pos = Vector3.new(0, 0.02, 0), giro = 0},
	{id = "Legendario", nombre = "Legendario", tam = Vector3.new(3.400, 3.250, 2.800), pos = Vector3.new(0, 0.02, 0), giro = 0},
	{id = "Discipulo", nombre = "Discípulo", tam = Vector3.new(2.040, 1.660, 2.030), pos = Vector3.new(0, 0.02, 0), giro = 0},
	{id = "Samurai", nombre = "Samurái", tam = Vector3.new(1.565, 2.346, 1.964), pos = Vector3.new(0, 0.02, 0), giro = 0},
	{id = "Cresta", nombre = "Cresta", tam = Vector3.new(0.610, 2.338, 2.450), pos = Vector3.new(0, 0.02, 0), giro = 0},
	{id = "Guerrero", nombre = "Guerrero", tam = Vector3.new(2.150, 3.250, 2.300), pos = Vector3.new(0, -0.42, 0.55), giro = 0},
	{id = "Puntas", nombre = "Puntas", tam = Vector3.new(1.950, 2.200, 1.750), pos = Vector3.new(0.000, 0.120, 0.100), giro = 0},
	{id = "Cortina", nombre = "Cortina", tam = Vector3.new(1.620, 1.800, 1.600), pos = Vector3.new(0.000, -0.020, 0.100), giro = 0},
	{id = "Ondas", nombre = "Ondas", tam = Vector3.new(2.200, 2.700, 1.750), pos = Vector3.new(0, -0.34, 0.14), giro = 0},
	{id = "Coletas", nombre = "Coletas", tam = Vector3.new(2.000, 2.950, 1.800), pos = Vector3.new(0, -0.3, 0.12), giro = 0},
	{id = "Salvaje", nombre = "Salvaje", tam = Vector3.new(2.55, 2.3, 2.2), pos = Vector3.new(0, 0.62, 0.14)},
	{id = "Llama", nombre = "Llama", tam = Vector3.new(1.75, 2.1, 1.6), pos = Vector3.new(0, 0.85, 0.12)},
	{id = "Melena", nombre = "Melena", tam = Vector3.new(2.1, 3.1, 1.9), pos = Vector3.new(0, -0.36, 0.42), giro = 0},
	{id = "Liso", nombre = "Liso", tam = Vector3.new(1.62, 1.95, 1.55), pos = Vector3.new(0, -0.02, 0.08), giro = 0},
	{id = "Coleta", nombre = "Coleta", tam = Vector3.new(1.9, 3, 1.75), pos = Vector3.new(0, -0.3, 0.2), giro = 0},
	{id = "Corto", nombre = "Corto", tam = Vector3.new(1.65, 1.75, 1.55), pos = Vector3.new(0, 0.1, 0.06)},
}
Personaje.COLOR_PELO = {rgb(24, 22, 26), rgb(62, 40, 30), rgb(112, 68, 40), rgb(196, 146, 70), rgb(150, 44, 32), rgb(214, 210, 214), rgb(60, 78, 150), rgb(112, 66, 140), rgb(204, 104, 146), rgb(62, 128, 98), rgb(232, 206, 120), rgb(214, 96, 40), rgb(96, 190, 220), rgb(120, 122, 130), rgb(96, 18, 34), rgb(170, 220, 150)}
Personaje.COLOR_OJOS = {rgb(40, 34, 34), rgb(104, 62, 34), rgb(52, 110, 180), rgb(48, 136, 84), rgb(214, 160, 40), rgb(188, 40, 40), rgb(130, 74, 176), rgb(90, 200, 210)}
Personaje.COLOR_ROPA = {rgb(222, 104, 34), rgb(44, 66, 130), rgb(152, 34, 36), rgb(44, 44, 50), rgb(232, 230, 224), rgb(82, 60, 124), rgb(46, 104, 74), rgb(206, 164, 62), rgb(70, 132, 170), rgb(122, 88, 60), rgb(204, 110, 146), rgb(128, 130, 138), rgb(168, 60, 24), rgb(28, 40, 74), rgb(150, 178, 90), rgb(60, 36, 30)}
Personaje.MIRADAS = {
	{nombre = "Serio", cara = "rbxassetid://120288837873662", iris = "rbxassetid://77104556080808"},
	{nombre = "Fiero", cara = "rbxassetid://102352833579036", iris = "rbxassetid://111441628772122"},
	{nombre = "Amable", cara = "rbxassetid://112421595812350", iris = "rbxassetid://83615720251978"},
	{nombre = "Frío", cara = "rbxassetid://139256092821719", iris = "rbxassetid://114891570718506"},
}
Personaje.CAMISAS = {
	{nombre = "Gi de combate", id = "rbxassetid://74190793856996"},
	{nombre = "Armadura", id = "rbxassetid://126855087000200"},
	{nombre = "Chaqueta", id = "rbxassetid://135479326387217"},
	{nombre = "Sin mangas", id = "rbxassetid://88212379754444"},
}
Personaje.PANTALONES = {
	{nombre = "Ancho", id = "rbxassetid://126899350835162"},
	{nombre = "Ajustado", id = "rbxassetid://116377511892626"},
}
Personaje.ACCESORIOS = {{nombre = "Ninguno"}, {nombre = "Rastreador"}, {nombre = "Cinta"}, {nombre = "Capa"}, {nombre = "Espada"}, {nombre = "Pendientes"}, {nombre = "Gafas"}, {nombre = "Bufanda"}, {nombre = "Hombreras"}, {nombre = "Aureola"}}
-- qué se puede elegir y cuántas opciones tiene
local CAMPOS = {raza = #Personaje.RAZAS, piel = 5, pelo = #Personaje.PELOS, colorPelo = #Personaje.COLOR_PELO, mirada = #Personaje.MIRADAS, colorOjos = #Personaje.COLOR_OJOS,
	camisa = #Personaje.CAMISAS, colorCamisa = #Personaje.COLOR_ROPA, pantalon = #Personaje.PANTALONES, colorPantalon = #Personaje.COLOR_ROPA,
	accesorio = #Personaje.ACCESORIOS, colorAccesorio = #Personaje.COLOR_ROPA}
local BASE = {raza = 1, piel = 1, pelo = 2, colorPelo = 1, mirada = 1, colorOjos = 1, camisa = 1, colorCamisa = 1, pantalon = 1, colorPantalon = 1, accesorio = 1, colorAccesorio = 3}

function Personaje.limpiar(raw)
	local d = {}
	raw = type(raw) == "table" and raw or {}
	for k, n in pairs(CAMPOS) do
		local v = raw[k]
		d[k] = (type(v) == "number" and v == v and v % 1 == 0 and v >= 1 and v <= n) and v or BASE[k]
	end
	return d
end
function Personaje.alAzar()
	local d = {}
	for k, n in pairs(CAMPOS) do d[k] = math.random(n) end
	if d.pelo == 1 then d.pelo = 2 end
	return d
end

local function pegar(p, base, cf)
	p.Anchored, p.CanCollide, p.CanTouch, p.CanQuery, p.Massless = false, false, false, false, true
	p.CFrame = base.CFrame * cf
	local w = Instance.new("Weld")
	w.Part0, w.Part1, w.C0 = base, p, cf
	w.Parent = p
end
-- tubo que se afina a lo largo de una curva (colas, cuernos, antenas)
local function tubo(padre, base, pts, r0, r1, color, material, n)
	local function en(t) -- Bezier de 4 puntos
		local u = 1 - t
		return pts[1] * u ^ 3 + pts[2] * 3 * u * u * t + pts[3] * 3 * u * t * t + pts[4] * t ^ 3
	end
	for i = 0, n do
		local t = i / n
		local a, r = en(t), r0 + (r1 - r0) * t
		local bola = Instance.new("Part")
		bola.Shape, bola.Size, bola.Color, bola.Material = Enum.PartType.Ball, Vector3.one * r * 2, color, material
		pegar(bola, base, CFrame.new(a))
		bola.Parent = padre
		if i < n then
			local b = en((i + 1) / n)
			local c = Instance.new("Part")
			c.Shape, c.Size, c.Color, c.Material = Enum.PartType.Cylinder, Vector3.new((b - a).Magnitude, r * 1.94, r * 1.94), color, material
			pegar(c, base, CFrame.lookAt((a + b) / 2, b) * CFrame.Angles(0, math.pi / 2, 0))
			c.Parent = padre
		end
	end
end
local V = Vector3.new
local function rasgos(char, raza, piel)
	local head, waist = char:FindFirstChild("Head"), char:FindFirstChild("LowerTorso") or char:FindFirstChild("Torso")
	if not (head and waist) then return end
	local m = Instance.new("Model")
	m.Name = "RasgosRaza"
	local W = waist.Name == "Torso" and Vector3.new(0, -0.75, 0.05) or Vector3.zero -- en R6 la cola sale de la parte baja del torso
	local LISO, TELA = Enum.Material.SmoothPlastic, Enum.Material.Fabric
	local oscuro = piel:Lerp(Color3.new(0, 0, 0), 0.25)
	local function orejas()
		for _, s in ipairs({-1, 1}) do tubo(m, head, {V(s * 0.55, -0.08, 0), V(s * 0.75, 0, 0.05), V(s * 0.88, 0.16, 0.14), V(s * 0.98, 0.42, 0.24)}, 0.15, 0.02, piel, LISO, 5) end
	end
	if raza == "saiyajin" then
		tubo(m, waist, {V(0, -0.05, 0.45) + W, V(0.3, -0.5, 1.6) + W, V(1.1, -1.5, 1.7) + W, V(1.5, -0.2, 2.1) + W}, 0.17, 0.1, rgb(84, 52, 34), TELA, 10)
	elseif raza == "namekiano" then
		orejas()
		for _, s in ipairs({-1, 1}) do tubo(m, head, {V(s * 0.2, 0.5, -0.42), V(s * 0.24, 0.85, -0.6), V(s * 0.3, 0.98, -0.85), V(s * 0.32, 0.8, -1.02)}, 0.06, 0.05, oscuro, LISO, 6) end
	elseif raza == "majin" then
		tubo(m, head, {V(0, 0.42, 0.05), V(0, 1.25, 0.05), V(0, 1.45, 0.9), V(0, 0.55, 1.35)}, 0.36, 0.09, piel, LISO, 10)
		for _, s in ipairs({-1, 1}) do for i = -1, 1 do tubo(m, head, {V(s * 0.56, 0.08 + i * 0.14, i * 0.1), V(s * 0.58, 0.08 + i * 0.14, i * 0.1), V(s * 0.59, 0.08 + i * 0.14, i * 0.1), V(s * 0.6, 0.08 + i * 0.14, i * 0.1)}, 0.045, 0.04, oscuro, LISO, 1) end end
	elseif raza == "frio" then
		for _, s in ipairs({-1, 1}) do tubo(m, head, {V(s * 0.5, 0.25, 0), V(s * 0.95, 0.3, 0), V(s * 1.05, 0.65, 0), V(s * 0.95, 1.05, -0.08)}, 0.17, 0.02, rgb(40, 34, 40), LISO, 7) end
		tubo(m, waist, {V(0, -0.05, 0.4) + W, V(0, -1.2, 1.4) + W, V(0.3, -2.2, 2.4) + W, V(1, -1.3, 3.6) + W}, 0.34, 0.07, piel, LISO, 11)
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
			p(head, V(0.27, 0.1, 0.12), CFrame.new(0, 1.55, 0) * g * CFrame.new(0, 0, 0.68), rgb(255, 226, 130), M.Neon)
		end
	end
	m.Parent = char
end

function Personaje.vestir(char, raw)
	local d = Personaje.limpiar(raw)
	local raza = Personaje.RAZAS[d.raza]
	local piel = raza.piel[d.piel]
	local head = char:FindFirstChild("Head")
	if not head then return end
	char:SetAttribute("RazaSinPelo", not raza.pelo or nil) -- a estas razas no les sale melena al transformarse
	-- fuera lo anterior
	for _, o in ipairs(char:GetChildren()) do
		if o:IsA("Accessory") or o:IsA("Shirt") or o:IsA("Pants") or o:IsA("ShirtGraphic") or o:IsA("BodyColors") or o.Name == "RasgosRaza" or o.Name == "AccesoriosPersonaje" or o.Name == "Cabeza" then o:Destroy() end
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
	-- pelo: un accesorio normal, así las transformaciones lo tiñen y lo ocultan como siempre
	local pelo = Personaje.PELOS[d.pelo]
	local malla = raza.pelo and pelo.tam and script.Parent.PelosPersonaje:FindFirstChild(pelo.id)
	if malla then
		local acc = Instance.new("Accessory")
		acc.Name, acc.AccessoryType = "HairPersonaje", Enum.AccessoryType.Hair
		local h = malla:Clone()
		h.Name, h.Size, h.Color = "Handle", pelo.tam, Personaje.COLOR_PELO[d.colorPelo]
		pegar(h, head, CFrame.new(pelo.pos) * CFrame.Angles(0, pelo.giro or math.pi, 0))
		h.Parent = acc
		acc.Parent = char
	end
	rasgos(char, raza.id, piel)
	accesorios(char, d.accesorio, Personaje.COLOR_ROPA[d.colorAccesorio])
	return d
end

return Personaje
