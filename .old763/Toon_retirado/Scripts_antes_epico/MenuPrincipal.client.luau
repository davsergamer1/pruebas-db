--[[
MenuPrincipal (LocalScript): la primera pantalla del juego para quien ya tiene personaje.
JUGAR · PERSONAJE (3 ranuras) · GRÁFICOS (3 modos) · BORRAR (progreso o personaje, manteniendo pulsado)
Lo abre el servidor (PersonajeServer) al entrar, desde el espejo del guerrero o desde el menú M.
Aquí solo se enseña y se pide: cada cambio lo decide y lo guarda el servidor.
]]
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local UIS = game:GetService("UserInputService")
local GuiService = game:GetService("GuiService")
local SoundService = game:GetService("SoundService")
local Lighting = game:GetService("Lighting")
local RS = game:GetService("ReplicatedStorage")
local player = Players.LocalPlayer
local Personaje = require(RS:WaitForChild("Personaje"))
local Graficos = require(RS:WaitForChild("Graficos"))
local Escenario = require(RS:WaitForChild("EscenarioGuerrero"))
local remotes = RS:WaitForChild("PersonajeRemotes")

local FONDO = "rbxassetid://70719850324588"
local TITULO = Font.new("rbxasset://fonts/families/Oswald.json", Enum.FontWeight.Bold)
local TEXTO = Font.new("rbxasset://fonts/families/TitilliumWeb.json", Enum.FontWeight.SemiBold)
local rgb, V, CFA = Color3.fromRGB, Vector3.new, CFrame.Angles
-- tinta, hueso y un solo naranja: nada de degradados, brillos ni esquinas redondas
local ORO, CREMA, GRIS, BLANCO, NEGRO, ROJO = rgb(238, 108, 44), rgb(240, 232, 214), rgb(168, 160, 146), Color3.new(1, 1, 1), Color3.new(), rgb(255, 122, 100)
local TINTA, TINTA2, TINTA3, NARANJA = rgb(18, 16, 14), rgb(36, 32, 28), rgb(58, 52, 46), rgb(204, 68, 14)
local LOGO, TRAZO, LADO = "rbxassetid://124518377494312", "rbxassetid://79382229666719", "rbxassetid://120584299867822" -- dibujos propios

local function new(c, p, padre)
	local o = Instance.new(c)
	for k, v in pairs(p) do o[k] = v end
	o.Parent = padre
	return o
end
local function tw(o, t, g, estilo) local x = TweenService:Create(o, TweenInfo.new(t, estilo or Enum.EasingStyle.Quad, Enum.EasingDirection.Out), g) x:Play() return x end
local SONIDOS = {tocar = {"switch.wav", 0.22, 1.2}, pagina = {"swoosh.wav", 0.3, 1}, aire = {"swoosh.wav", 0.12, 1.5}, caer = {"impact_explosion_03.mp3", 0.16, 1.35}, final = {"impact_explosion_03.mp3", 0.3, 1.1}}
local function sonar(n)
	local d = SONIDOS[n]
	local o = SoundService:FindFirstChild("Menu_" .. n) or new("Sound", {Name = "Menu_" .. n, SoundId = "rbxasset://sounds/" .. d[1], Volume = d[2], PlaybackSpeed = d[3]}, SoundService)
	o:Play()
end
local function letra(padre, t, tam, col, x, y, w, h, fuente, al)
	return new("TextLabel", {Position = UDim2.fromOffset(x, y), Size = UDim2.fromOffset(w, h), BackgroundTransparency = 1, Text = t, FontFace = fuente or TEXTO, TextSize = tam, TextColor3 = col, TextWrapped = true,
		TextXAlignment = al or Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Center, ZIndex = 4}, padre)
end
local function pedir(que, n) -- habla con el servidor: éxito, datos o mensaje
	local ok, bien, r = pcall(function() return remotes.MenuAccion:InvokeServer(que, n) end)
	if not ok then return false, "Sin respuesta del servidor. Inténtalo otra vez." end
	return bien, r
end

-- Cortina: tapa la pantalla mientras se cambia de una cosa a otra. Con barra, para "renderizar".
local function cortinaTinta() -- brochazos que cruzan la pantalla; al irse siguen de largo
	local g = new("ScreenGui", {Name = "MenuCortina", ResetOnSpawn = false, DisplayOrder = 80, ScreenInsets = Enum.ScreenInsets.None}, nil)
	g:SetAttribute("Encima", true)
	local tapa = new("Frame", {Size = UDim2.fromScale(1, 1), BackgroundColor3 = TINTA, BorderSizePixel = 0, Visible = false, Active = true}, g)
	local trazos = {}
	for i = 1, 6 do
		trazos[i] = new("ImageLabel", {AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(-1.1, (i - 0.5) / 6), Size = UDim2.fromScale(1.75, 0.34), Rotation = i % 2 == 0 and -3 or 2,
			Image = TRAZO, ImageColor3 = i == 3 and NARANJA or TINTA, BackgroundTransparency = 1, ZIndex = i == 3 and 1 or 2}, g)
	end
	g.Parent = player:WaitForChild("PlayerGui")
	local ORDEN = {3, 1, 5, 2, 6, 4}
	for k, i in ipairs(ORDEN) do
		task.delay((k - 1) * 0.045, function() tw(trazos[i], 0.38, {Position = UDim2.fromScale(0.5, (i - 0.5) / 6)}, Enum.EasingStyle.Quint) end)
	end
	task.wait(0.55)
	tapa.Visible = true
	return nil, function()
		tapa.Visible = false
		for k, i in ipairs(ORDEN) do
			task.delay((k - 1) * 0.05, function() TweenService:Create(trazos[i], TweenInfo.new(0.5, Enum.EasingStyle.Quint, Enum.EasingDirection.In), {Position = UDim2.fromScale(2.1, (i - 0.5) / 6)}):Play() end)
		end
		task.delay(0.9, function() g:Destroy() end)
	end
end
local function cortina(texto, detalle)
	if not texto then return cortinaTinta() end
	local g = new("ScreenGui", {Name = "MenuCortina", ResetOnSpawn = false, DisplayOrder = 80, ScreenInsets = Enum.ScreenInsets.None}, nil)
	g:SetAttribute("Encima", true)
	local f = new("CanvasGroup", {Size = UDim2.fromScale(1, 1), BackgroundColor3 = rgb(12, 9, 14), GroupTransparency = 1, BorderSizePixel = 0, Active = true}, g)
	local avisar
	if texto then
		new("ImageLabel", {Size = UDim2.fromScale(1, 1), Image = FONDO, ScaleType = Enum.ScaleType.Crop, ImageColor3 = rgb(150, 140, 146), BackgroundTransparency = 1}, f)
		local s = new("Frame", {Size = UDim2.fromScale(1, 0.6), Position = UDim2.fromScale(0, 0.4), BackgroundColor3 = rgb(8, 6, 10), BorderSizePixel = 0}, f)
		new("UIGradient", {Rotation = 270, Transparency = NumberSequence.new(0.05, 1)}, s)
		local function linea(t, y, h, col, fuente, al)
			return new("TextLabel", {Position = UDim2.fromScale(0.05, y), Size = UDim2.fromScale(0.9, h), BackgroundTransparency = 1, Text = t, FontFace = fuente, TextScaled = true, TextColor3 = col, TextXAlignment = al, ZIndex = 3}, f)
		end
		linea(texto, 0.73, 0.085, CREMA, TITULO, Enum.TextXAlignment.Left)
		local pct = linea("0 %", 0.76, 0.055, ORO, TITULO, Enum.TextXAlignment.Right)
		linea(detalle, 0.875, 0.04, GRIS, TEXTO, Enum.TextXAlignment.Left)
		local riel = new("Frame", {Position = UDim2.fromScale(0.05, 0.845), Size = UDim2.new(0.9, 0, 0, 4), BackgroundColor3 = BLANCO, BackgroundTransparency = 0.8, BorderSizePixel = 0, ZIndex = 3}, f)
		local barra = new("Frame", {Size = UDim2.fromScale(0, 1), BackgroundColor3 = BLANCO, BorderSizePixel = 0, ZIndex = 4}, riel)
		barra.BackgroundColor3 = ORO
		avisar = function(k)
			tw(barra, 0.15, {Size = UDim2.fromScale(k, 1)})
			pct.Text = math.floor(k * 100 + 0.5) .. " %"
		end
	end
	g.Parent = player:WaitForChild("PlayerGui")
	tw(f, 0.25, {GroupTransparency = 0})
	task.wait(0.27)
	return avisar, function()
		tw(f, 0.6, {GroupTransparency = 1})
		task.delay(0.65, function() g:Destroy() end)
	end
end

-- ═════ Poses del guerrero ═════ en grados. Brazos {adelante, hacia fuera, giro}; torso {inclinado, girado, ladeado}; cabeza {abajo, girada, ladeada} respecto al mundo.
-- cuerpo = cuánto se desplaza el torso {lado, alto, fondo}. pd / pi = dónde pisa cada pie {lado, alto, fondo}: la pierna se orienta sola hacia él. El frente es -Z.
local POSE = {
	guardia  = {bd = {42, 20, 0}, bi = {76, 2, 0}, torso = {9, -34, 3}, cab = {2, -4, -4}, cuerpo = {0.05, 0, 0}, pd = {0.95, 0, 0.75}, pi = {-0.7, 0, -0.7}},
	erguido  = {bd = {-8, 10, 0}, bi = {4, 7, 0}, torso = {-3, 14, -2}, cab = {-3, 2, 3}, cuerpo = {0.12, 0, 0}, pd = {0.62, 0, 0.1}, pi = {-0.75, 0, -0.18}},
	carga    = {bd = {-14, 36, 0}, bi = {-14, 36, 0}, torso = {13, 0, 0}, cab = {-6, 0, 0}, cuerpo = {0, 0, 0}, pd = {1.15, 0, 0.1}, pi = {-1.15, 0, 0.1}},
	abatido  = {bd = {10, -1, 0}, bi = {13, 0, 0}, torso = {13, 8, 3}, cab = {40, 6, 7}, cuerpo = {-0.08, 0, 0}, pd = {0.5, 0, 0.12}, pi = {-0.55, 0, -0.05}},
	agachado = {bd = {-62, 22, 0}, bi = {-55, 24, 0}, torso = {38, 6, 0}, cab = {8, 0, 0}, cuerpo = {0, 0, 0.1}, pd = {1.25, 0, 0.7}, pi = {-1.2, 0, -0.75}},
	aterriza = {bd = {30, 12, 0}, bi = {-70, 40, 0}, torso = {46, -14, 8}, cab = {16, 0, 0}, cuerpo = {0, 0, 0}, pd = {1.3, 0, 0.9}, pi = {-1.15, 0, -0.95}},
	cayendo  = {bd = {-30, 70, 0}, bi = {-20, 78, 0}, torso = {14, -10, 0}, cab = {24, 0, 0}, cuerpo = {0, 0, 0}, pd = {0.75, 0.5, 0.9}, pi = {-0.6, 0.3, -0.5}},
	vuelo    = {bd = {176, 3, 0}, bi = {-22, 14, 0}, torso = {-9, 24, 0}, cab = {-34, 0, 0}, cuerpo = {0, 0, 0}, pd = {0.5, 0, 0.75}, pi = {-0.45, 0, 0.2}},
}
-- gestos: pasos {segundos, rapidez, lo que cambia de la pose, sonido, sacudida}. Entre uno y otro, el guerrero vuelve a su pose.
local GESTOS = {
	inicio = {
		{ -- directo, cruzado y patada alta
			{0.24, 1.5, {torso = {12, -58, 5}, bd = {-28, 34, 0}, bi = {60, 14, 0}, cuerpo = {0.1, 0, 0.15}}},
			{0.17, 3, {torso = {8, -66, 0}, bi = {97, -8, 0}, bd = {24, 26, 0}, cuerpo = {0, 0, -0.25}, pi = {-0.6, 0, -1.05}}, "aire", 0.12},
			{0.14, 2, {torso = {10, -30, 2}, bi = {48, 16, 0}, bd = {-20, 30, 0}, pi = {-0.6, 0, -1.05}}},
			{0.3, 3, {torso = {14, 44, -4}, bd = {99, -10, 0}, bi = {18, 34, 0}, cuerpo = {0, 0, -0.35}, pi = {-0.6, 0, -1.05}, pd = {0.9, 0, 0.95}}, "aire", 0.25},
			{0.26, 1.7, {torso = {4, -24, 6}, bd = {10, 42, 0}, bi = {52, 22, 0}, pd = {0.7, 0.5, 0.35}}},
			{0.34, 2.8, {torso = {-24, 48, -16}, bd = {-34, 46, 0}, bi = {34, 58, 0}, cab = {4, 0, 0}, pd = {0.35, 2.9, -2.1}, pi = {-0.45, 0, 0.1}}, "aire", 0.3},
			{0.3, 1.3, {torso = {10, 10, 0}, bd = {20, 30, 0}, pd = {0.8, 0.7, -0.3}}},
		},
		{ -- se suelta el cuello y los hombros
			{0.55, 0.9, {cab = {6, -4, -30}, torso = {5, -26, -4}, bd = {8, 14, 0}, bi = {26, 10, 0}}},
			{0.6, 0.9, {cab = {6, -4, 28}, torso = {5, -26, 5}, bd = {8, 14, 0}, bi = {26, 10, 0}}},
			{0.35, 1.2, {cab = {-8, 0, 0}, torso = {-7, -20, 0}, bd = {-26, 28, 0}, bi = {-22, 28, 0}}},
		},
		{ -- choca el puño y llama al rival
			{0.4, 1.4, {torso = {4, 12, 0}, bd = {96, -30, 0}, bi = {92, -28, 0}, cab = {10, 0, 0}}, "aire"},
			{0.35, 1.8, {torso = {6, -6, 0}, bd = {82, -36, 0}, bi = {80, -34, 0}, cab = {12, 0, 0}}, nil, 0.15},
			{0.5, 1.4, {torso = {2, -48, 4}, bi = {100, 0, 0}, bd = {-6, 24, 0}, cab = {-6, 0, -8}}},
			{0.2, 2.4, {torso = {2, -48, 4}, bi = {122, 0, 0}, bd = {-6, 24, 0}, cab = {-9, 0, -8}}},
			{0.2, 2.4, {torso = {2, -48, 4}, bi = {98, 0, 0}, bd = {-6, 24, 0}, cab = {-6, 0, -8}}},
			{0.3, 2.4, {torso = {2, -48, 4}, bi = {122, 0, 0}, bd = {-6, 24, 0}, cab = {-9, 0, -8}}},
		},
	},
	personaje = {
		{ -- se mira el puño
			{0.9, 0.9, {bd = {104, -14, 0}, torso = {0, 22, 2}, cab = {16, 14, 5}}},
			{0.5, 1.6, {bd = {112, -16, 0}, torso = {-3, 24, 2}, cab = {13, 14, 5}}},
		},
		{ -- cambia el peso y mira a los lados
			{0.9, 0.7, {torso = {-2, -16, 3}, cuerpo = {-0.22, 0, 0}, cab = {-2, -34, -3}}},
			{0.9, 0.7, {torso = {-2, 18, -3}, cuerpo = {0.22, 0, 0}, cab = {-2, 34, 3}}},
		},
	},
	borrar = {
		{ -- niega con la cabeza
			{0.4, 0.8, {cab = {38, -18, 4}}}, {0.4, 0.8, {cab = {38, 20, 8}}}, {0.4, 0.8, {cab = {40, -12, 5}}},
		},
	},
}
-- plano de cámara y pose de cada página: distancia, altura de la cámara, altura a la que mira
local PLANO = {
	inicio    = {11.6, 1.7, 3.95, "guardia"},
	personaje = {10.2, 3.6, 3.7, "erguido"},
	graficos  = {16.5, 2.2, 4.4, "carga"},
	borrar    = {12.5, 6.4, 2.7, "abatido"},
}

local abierto = false
local renderizado = false -- la espera de gráficos máximos se hace una vez por sesión

local function abrir(info)
	while player:GetAttribute("Cargando") do task.wait() end -- la pantalla de carga usa el mismo escenario: de uno en uno
	if abierto or type(info) ~= "table" then return end
	abierto = true
	local cons = {}
	local function con(senal, f) cons[#cons + 1] = senal:Connect(f) end
	local function activo() return info.ranuras[info.activa] or nil end

	-- el personaje de verdad se queda quieto donde está
	local function sujetar(char)
		local r = char:WaitForChild("HumanoidRootPart", 10)
		if r and abierto then r.Anchored = true end
	end
	if player.Character then task.spawn(sujetar, player.Character) end
	con(player.CharacterAdded, sujetar)

	-- ═════ Escenario ═════
	local escenario = Escenario.abrir("EscenarioMenu")
	local BASE, esc = escenario.base, escenario.carpeta
	con(Graficos.cambiado, escenario.reponerLuz)

	-- ═════ Muñeco: un cuerpo limpio, no una copia del jugador (que podría estar transformado) ═════
	local molde
	pcall(function() molde = Players:CreateHumanoidModelFromDescriptionAsync(Instance.new("HumanoidDescription"), Enum.HumanoidRigType.R6) end)
	if not molde then
		local ch = player.Character or player.CharacterAdded:Wait()
		ch:WaitForChild("Head")
		ch.Archivable = true
		molde = ch:Clone()
	end
	for _, o in ipairs(molde:GetDescendants()) do if o:IsA("LuaSourceContainer") or o:IsA("Sound") or o:IsA("ParticleEmitter") or o:IsA("BillboardGui") or o:IsA("ForceField") then o:Destroy() end end
	local hm = molde:FindFirstChildOfClass("Humanoid")
	hm.DisplayDistanceType, hm.HealthDisplayType = Enum.HumanoidDisplayDistanceType.None, Enum.HumanoidHealthDisplayType.AlwaysOff
	molde.HumanoidRootPart.Anchored = true
	molde.PrimaryPart = molde.HumanoidRootPart
	local m = molde:Clone()
	m.Name = "Maniqui"
	m.Parent = esc
	local hum = m:FindFirstChildOfClass("Humanoid")
	hum:ChangeState(Enum.HumanoidStateType.Physics)
	local pagina
	-- cada articulación es un muelle: arranca, se pasa un poco y se asienta. Los brazos son más lentos que el torso, así llegan tarde.
	local MUELLE = {torso = {9, 0.62}, cab = {10, 0.75}, bd = {7.6, 0.44}, bi = {7, 0.44}, cuerpo = {8, 0.7}, pd = {12, 0.85}, pi = {12, 0.85}} -- {rapidez, freno}
	local val, vel = {}, {}
	for id in pairs(MUELLE) do val[id], vel[id] = table.clone(POSE.cayendo[id]), {0, 0, 0} end
	local base, cambios, rapidez = "cayendo", nil, 1
	local golpeAura, turnoGesto, proximo, miraX, miraY = 0, 0, 1e9, 0, 0
	local function poner(nombre, prisa) -- pose de fondo; corta el gesto que hubiera
		turnoGesto += 1
		base, cambios, rapidez = nombre, nil, prisa or 1
		proximo = os.clock() + 1.5 + math.random()
	end
	local ultimo
	local function gesto(pag)
		local g = GESTOS[pag]
		if not g then proximo = 1e9 return end
		local i = ultimo and math.random(#g) or 1 -- el primero es siempre el combo
		if #g > 1 and i == ultimo then i = i % #g + 1 end
		ultimo = i
		turnoGesto += 1
		local mio = turnoGesto
		proximo = 1e9
		task.spawn(function()
			for _, p in ipairs(g[i]) do
				if mio ~= turnoGesto or not abierto then return end
				cambios, rapidez = p[3], p[2]
				if p[4] then sonar(p[4]) end
				if p[5] then golpeAura = math.max(golpeAura, p[5]) end
				task.wait(p[1])
			end
			if mio ~= turnoGesto then return end
			cambios, rapidez = nil, 1
			proximo = os.clock() + 1.4 + math.random() * 2
		end)
	end
	-- vida propia de cada pose: suma de ondas que no coinciden, para que nunca se repita igual
	local function vida(id, k, t)
		local fuerza = base == "carga" and 0.6 or base == "abatido" and 0.8 or 1
		local a = math.sin(t * 1.7) -- respiración
		local b = math.sin(t * 0.83 + 1.3) * 0.6 + math.sin(t * 1.37) * 0.4 -- cambio de peso
		if base == "carga" then a += math.sin(t * 47) * 0.35 end -- tiembla de la fuerza
		local g = base == "guardia" and 1 or 0 -- en guardia se mece adelante y atrás y da pasitos
		local c = math.sin(t * 2.3)
		if id == "torso" then return ({a * 1.8 - g * c * 4, b * 5 + g * math.sin(t * 2.3 - 0.6) * 9, b * 2 + g * math.sin(t * 1.15) * 3.5})[k] * fuerza end
		if id == "cuerpo" then return ({b * 0.16 + g * math.sin(t * 1.15) * 0.16, 0, math.sin(t * 1.1) * 0.05 - g * c * 0.2})[k] * fuerza end
		if (id == "pd" or id == "pi") and g == 1 and not cambios then
			local q = math.sin(t * 1.15 + (id == "pd" and 0 or 1.2))
			return ({0, 0, (q > 0 and 1 or -1) * math.min(math.abs(q) * 5, 1) * 0.17})[k]
		end
		if id == "cab" then return ({math.sin(t * 1.7 - 0.7) * 1.4, math.sin(t * 0.61) * 3, b * -1.6})[k] end
		local s = id == "bd" and 0 or 1.1
		if id == "bd" or id == "bi" then return ({math.sin(t * 1.7 - 0.9 - s) * 4 + b * 3 + g * math.sin(t * 4.6 - 1 - s) * 7, math.sin(t * 1.7 - 0.5 - s) * 2.5 + g * math.cos(t * 2.3 - s) * 5, 0})[k] * fuerza end
		return 0
	end
	local rebote = 0
	local function pierna(nombre, malla, lado, pie, tf) -- orienta la pierna hacia donde pisa; devuelve la altura real de la suela
		local j, p = m:FindFirstChild(nombre, true), m:FindFirstChild(malla)
		if not (j and p and j:IsA("Motor6D")) then return nil end
		local c0, c1 = j.C0.Position, j.C1.Position
		local largo = p.Size.Y / 2 + c1.Y
		local suelo = c0.Y - largo
		local cadera = tf * c0
		local w = tf:VectorToObjectSpace(V(pie[1] * math.abs(c0.X), suelo + pie[2], pie[3]) - cadera) + V(c1.X, 0, 0)
		local f, a = math.atan2(-w.Z, -w.Y), math.atan2(w.X * lado, math.sqrt(w.Y * w.Y + w.Z * w.Z))
		j.Transform = CFA(0, 0, f * lado) * CFA(-a, 0, 0)
		if pie[2] > 0.25 then return nil end -- pie en el aire: no cuenta para apoyar
		return suelo - (cadera.Y + tf:VectorToWorldSpace(w.Unit * largo).Y)
	end
	local function mover(dt, t) -- devuelve cuánto hay que subir o bajar el cuerpo para que los pies toquen el suelo
		if os.clock() > proximo then gesto(pagina or "inicio") end
		local pose = POSE[base]
		local pasos = math.clamp(math.ceil(dt * 120), 1, 12)
		local h = math.min(dt, 0.1) / pasos
		for id, mu in pairs(MUELLE) do
			local meta, v, u = cambios and cambios[id] or pose[id], val[id], vel[id]
			local w = mu[1] * rapidez
			for k = 1, 3 do
				local q = meta[k] + vida(id, k, t)
				for _ = 1, pasos do
					u[k] += ((q - v[k]) * w * w - 2 * mu[2] * w * u[k]) * h
					v[k] += u[k] * h
				end
			end
		end
		local rj = m:FindFirstChild("RootJoint", true)
		if not rj then return 0 end
		local rad = math.rad
		local T, C, P = val.torso, val.cab, val.cuerpo
		rj.Transform = CFrame.new(-P[1], P[3], 0) * CFA(0, 0, rad(T[2])) * CFA(rad(T[1]), 0, 0) * CFA(0, rad(T[3]), 0)
		local tf = rj.C0 * rj.Transform * rj.C1:Inverse()
		-- la cabeza mira a su sitio aunque el torso gire
		local cuello = m:FindFirstChild("Neck", true)
		if cuello then
			local g = math.clamp(C[2] + miraX - T[2], -72, 72)
			cuello.Transform = CFA(0, 0, rad(g)) * CFA(rad(math.clamp(C[1] + miraY - T[1] * 0.85, -42, 42)), 0, 0) * CFA(0, rad(C[3] - T[3]), 0)
		end
		for id, a in pairs({bd = {"Right Shoulder", 1}, bi = {"Left Shoulder", -1}}) do
			local j, v = m:FindFirstChild(a[1], true), val[id]
			if j then j.Transform = CFA(0, 0, rad(v[1]) * a[2]) * CFA(-rad(v[2]), 0, 0) * CFA(0, rad(v[3]) * a[2], 0) end
		end
		local s1 = pierna("Right Hip", "Right Leg", 1, val.pd, tf)
		local s2 = pierna("Left Hip", "Left Leg", -1, val.pi, tf)
		-- en guardia, botecitos de luchador
		local bota = base == "guardia" and not cambios and math.abs(math.sin(t * 4.6)) * 0.13 or 0
		rebote += (bota - rebote) * math.min(dt * 14, 1)
		return math.max(s1 or -9, s2 or -9, -1.5) + rebote
	end

	-- ═════ Nombre de la raza, enorme, por detrás del guerrero ═════
	local cartel = new("Part", {Name = "Cartel", Anchored = true, CanCollide = false, CanQuery = false, CanTouch = false, CastShadow = false, Transparency = 1, Size = V(18, 7, 0.1), CFrame = BASE * CFrame.new(-2, 7.9, 7.4)}, esc)
	local cartelGui = new("SurfaceGui", {Face = Enum.NormalId.Front, SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud, PixelsPerStud = 60, LightInfluence = 0, Brightness = 1, ClipsDescendants = false}, cartel)
	local cartelTxt = new("TextLabel", {AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Text = "", FontFace = Font.new("rbxasset://fonts/families/Oswald.json", Enum.FontWeight.Heavy), TextSize = 100, TextColor3 = CREMA, TextTransparency = 1}, cartelGui)
	local estira = new("UIScale", {}, cartelTxt)
	local function rotular(nombre)
		cartelTxt.Text = (nombre:upper():gsub("í", "Í"))
		task.defer(function() -- que ocupe siempre el mismo ancho, sea corto o largo
			local w = cartelTxt.TextBounds.X
			if w > 0 then estira.Scale = math.clamp(18 * 60 / w, 0.5, 4) end
		end)
	end
	local tono = new("ColorCorrectionEffect", {Name = "TonoMenu"}, Lighting)

	-- ═════ Interfaz ═════
	local apagadas = {}
	local function apagar(g)
		if g:IsA("ScreenGui") and g.Enabled and not g:GetAttribute("Encima") and g.Name ~= "PantallaCarga" and g.Name ~= "TouchGui" and g.Name ~= "CreadorDestello" then g.Enabled = false apagadas[g] = true end
	end
	local function vigilar(g) -- otros menús, al cerrarse, vuelven a encender lo suyo
		if not g:IsA("ScreenGui") then return end
		apagar(g)
		con(g:GetPropertyChangedSignal("Enabled"), function() task.defer(function() if abierto then apagar(g) end end) end)
	end
	for _, g in ipairs(player.PlayerGui:GetChildren()) do vigilar(g) end
	con(player.PlayerGui.ChildAdded, function(g) task.defer(function() if abierto then vigilar(g) end end) end)
	local tactil = GuiService.TouchControlsEnabled
	GuiService.TouchControlsEnabled = false
	local sombra = new("ScreenGui", {Name = "MenuSombra", ResetOnSpawn = false, DisplayOrder = 49, ScreenInsets = Enum.ScreenInsets.None}, nil)
	sombra:SetAttribute("Encima", true)
	local mancha = new("ImageLabel", {Name = "Mancha", Size = UDim2.fromScale(0.54, 1), Image = LADO, ImageColor3 = TINTA, ImageTransparency = 0.03, BackgroundTransparency = 1}, sombra)
	sombra.Parent = player.PlayerGui
	local gui = new("ScreenGui", {Name = "MenuPrincipal", ResetOnSpawn = false, DisplayOrder = 50, ScreenInsets = Enum.ScreenInsets.CoreUISafeInsets, ZIndexBehavior = Enum.ZIndexBehavior.Sibling}, nil)
	gui:SetAttribute("Encima", true)
	gui.Parent = player.PlayerGui
	local lienzo = new("Frame", {BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1)}, gui)
	local escala = new("UIScale", {}, lienzo)
	local function medir()
		local s = gui.AbsoluteSize
		escala.Scale = math.clamp(math.min(s.Y / 615, s.X / 1130), 0.45, 1.8)
		lienzo.Size = UDim2.fromScale(1 / escala.Scale, 1 / escala.Scale)
	end
	medir()
	con(gui:GetPropertyChangedSignal("AbsoluteSize"), medir)

	-- izquierda: título, guerrero y botones
	local izq = new("Frame", {AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 56, 0.5, 0), Size = UDim2.fromOffset(400, 600), BackgroundTransparency = 1}, lienzo)
	local tit = new("ImageLabel", {Name = "Titulo", Position = UDim2.fromOffset(-20, -26), Size = UDim2.fromOffset(440, 172), Image = LOGO, ScaleType = Enum.ScaleType.Fit, BackgroundTransparency = 1}, izq)
	local quien = letra(izq, "", 27, CREMA, 2, 158, 380, 32, TITULO)
	local datosTxt = letra(izq, "", 20, GRIS, 2, 189, 380, 26)
	local aviso = letra(izq, "", 19, ROJO, 2, 540, 398, 48)
	aviso.TextYAlignment = Enum.TextYAlignment.Top

	local derecha = new("Frame", {Name = "Panel", AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -28, 0.5, 0), Size = UDim2.fromOffset(452, 572), BackgroundTransparency = 1, Visible = false, Active = true}, lienzo)
	new("Frame", {Name = "Fondo", AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, -6, 0.5, 0), Size = UDim2.new(1, 400, 0, 2400), BackgroundColor3 = TINTA, BackgroundTransparency = 0.03, BorderSizePixel = 0, ZIndex = 0, Active = true}, derecha) -- hasta el borde de la pantalla
	local titulo = letra(derecha, "", 44, CREMA, 20, 2, 404, 54, TITULO)
	local sub = letra(derecha, "", 19, GRIS, 21, 56, 404, 28)
	local cuerpo = new("Frame", {Position = UDim2.fromOffset(20, 94), Size = UDim2.fromOffset(412, 464), BackgroundTransparency = 1}, derecha)

	local ocupado, turno = false, 0
	local sube, veloc, volando, aterrizado = 34, 0, false, false -- despegue
	local function despegar()
		poner("agachado", 1.6)
		escenario.estallar(false)
		tw(derecha, 0.2, {Position = UDim2.new(1, 520, 0.5, 0)})
		tw(izq, 0.35, {Position = UDim2.new(0, -520, 0.5, 0)}, Enum.EasingStyle.Quint)
		tw(mancha, 0.35, {Position = UDim2.fromScale(-0.6, 0)}, Enum.EasingStyle.Quint)
		task.wait(0.46)
		sonar("final")
		poner("vuelo", 2)
		volando = true
		escenario.estallar(true)
		golpeAura = 1
		task.wait(0.5)
	end
	local ranuraBorrar = info.activa
	local mostrar

	local function verGuerrero(conEfecto)
		local a = activo()
		if not a then return end
		Personaje.vestir(m, a.d)
		local raza = Personaje.RAZAS[a.d.raza]
		escenario.pintar(Personaje.colorAura(a.d), 7)
		rotular(raza.nombre)
		quien.Text = player.DisplayName
		datosTxt.Text = raza.nombre .. (a.nivel and ", nivel " .. a.nivel or "")
		if conEfecto then
			escenario.estallar(true)
		end
	end
	local function decir(t, bien)
		aviso.Text, aviso.TextColor3 = t or "", bien and rgb(134, 226, 120) or ROJO
	end
	-- pide algo al servidor sin dejar pulsar dos veces
	local function hacer(que, n)
		if ocupado then return false end
		ocupado = true
		decir("Un momento…", true)
		local bien, r = pedir(que, n)
		ocupado = false
		if not abierto then return false end
		decir(not bien and (r or "No se pudo. Inténtalo otra vez.") or nil)
		return bien, r
	end

	-- ═════ Cerrar: devuelve cámara, luces y pantallas ═════
	local function cerrar()
		abierto = false
		turno += 1
		RunService:UnbindFromRenderStep("MenuPrincipal")
		for _, c in ipairs(cons) do c:Disconnect() end
		GuiService.SelectedObject = nil
		for _, o in ipairs({gui, sombra, molde, tono}) do o:Destroy() end
		for g in pairs(apagadas) do if g.Parent then g.Enabled = true end end
		GuiService.TouchControlsEnabled = tactil
		escenario.cerrar()
		Graficos.reponerLuz()
		local cam = workspace.CurrentCamera
		local c = player.Character
		local h, r = c and c:FindFirstChildOfClass("Humanoid"), c and c:FindFirstChild("HumanoidRootPart")
		if r then -- la cámara del juego hereda hacia dónde mira esta: se deja detrás del personaje y casi recta
			local p = r.Position + V(0, 2, 0)
			cam.CFrame = CFrame.lookAt(p - r.CFrame.LookVector * V(1, 0, 1) * 12 + V(0, 3, 0), p)
		end
		cam.FieldOfView, cam.CameraType = 70, Enum.CameraType.Custom
		if h then cam.CameraSubject = h end
		if r then r.Anchored = false end
	end
	local function jugar()
		if ocupado then return end
		ocupado = true
		mostrar(nil)
		despegar()
		local lento = Graficos.actual == "maximo" and not renderizado
		local avisar, quitar = cortina(lento and "RENDERIZANDO EL MUNDO" or nil, "Gráficos al máximo: se cargan todos los materiales antes de empezar. Solo pasa una vez.")
		cerrar()
		if lento then
			-- el personaje sigue protegido por el servidor hasta que se pide "jugar"
			Graficos.renderizar(avisar)
			renderizado = true
		end
		local bien, r
		for _ = 1, 3 do
			bien, r = pedir("jugar")
			if bien then break end
			task.wait(0.6)
		end
		quitar()
		if not bien then abrir(info) end
	end

	-- ═════ Piezas ═════
	local function tarjeta(y, alto, alPulsar)
		local b = new("TextButton", {Position = UDim2.fromOffset(0, y), Size = UDim2.fromOffset(412, alto), BackgroundColor3 = TINTA2, Text = "", AutoButtonColor = false, BorderSizePixel = 0}, cuerpo)
		local on, textos = false, {}
		b.ChildAdded:Connect(function(t) -- sobre el naranja, todo el texto va en hueso
			if t:IsA("TextLabel") then textos[t] = t.TextColor3 if on then t.TextColor3 = CREMA end end
		end)
		local function poner(si)
			on = si and true or false
			b.BackgroundColor3 = on and NARANJA or TINTA2
			for t, col in pairs(textos) do t.TextColor3 = on and CREMA or col end
		end
		b.MouseEnter:Connect(function() if not on then b.BackgroundColor3 = TINTA3 end end)
		b.MouseLeave:Connect(function() if not on then b.BackgroundColor3 = TINTA2 end end)
		if alPulsar then b.Activated:Connect(alPulsar) end
		return b, poner
	end
	local function retrato(padre, d) -- busto del guerrero en su tarjeta
		local v = new("ViewportFrame", {Position = UDim2.fromOffset(8, 6), Size = UDim2.fromOffset(104, 104), BackgroundTransparency = 1, Ambient = rgb(150, 150, 168), LightColor = rgb(255, 240, 220), LightDirection = V(0.7, -0.8, 0.9), ZIndex = 3}, padre)
		v.CurrentCamera = new("Camera", {FieldOfView = 24, CFrame = CFrame.lookAt(V(2.2, 2, -9), V(0, 1.35, 0))}, v)
		local c = molde:Clone()
		c:PivotTo(CFrame.new())
		c.Parent = new("WorldModel", {}, v)
		Personaje.vestir(c, d)
		c:PivotTo(CFrame.new(0, 1.5 - (c.Head.Position.Y - c.HumanoidRootPart.Position.Y), 0)) -- que la cara quede centrada sea cual sea la altura
		task.spawn(function() -- una vista fija no se redibuja sola cuando llegan las texturas
			for k, t in ipairs({0.3, 0.5, 0.8, 1.5, 2.5}) do
				task.wait(t)
				if not v.Parent then return end
				v.Ambient = rgb(150, 150, 168 + k % 2)
			end
		end)
	end
	-- botón que hay que mantener pulsado: nada se borra por un toque suelto
	local AGUANTE = 2
	local function botonBorrar(y, texto, detalle, alCumplir)
		local b = new("TextButton", {Position = UDim2.fromOffset(0, y), Size = UDim2.fromOffset(412, 84), BackgroundColor3 = rgb(62, 24, 18), Text = "", AutoButtonColor = false, BorderSizePixel = 0, ClipsDescendants = true}, cuerpo)
		local lleno = new("Frame", {Size = UDim2.fromScale(0, 1), BackgroundColor3 = rgb(196, 52, 40), BorderSizePixel = 0, ZIndex = 2}, b)
		letra(b, texto, 24, BLANCO, 18, 10, 380, 32, TITULO)
		letra(b, detalle, 17, rgb(240, 208, 202), 18, 42, 380, 30)
		local vez = 0
		b.InputBegan:Connect(function(i)
			if i.UserInputType ~= Enum.UserInputType.MouseButton1 and i.UserInputType ~= Enum.UserInputType.Touch and i.KeyCode ~= Enum.KeyCode.ButtonA then return end
			if ocupado then return end
			vez += 1
			local mia = vez
			lleno.Size = UDim2.fromScale(0, 1)
			local t = TweenService:Create(lleno, TweenInfo.new(AGUANTE, Enum.EasingStyle.Linear), {Size = UDim2.fromScale(1, 1)})
			t:Play()
			local fin
			local function parar()
				if fin then fin:Disconnect() fin = nil end
				if mia ~= vez then return end
				vez += 1
				t:Cancel()
				if lleno.Parent then tw(lleno, 0.2, {Size = UDim2.fromScale(0, 1)}) end
			end
			fin = i:GetPropertyChangedSignal("UserInputState"):Connect(function()
				if i.UserInputState == Enum.UserInputState.End or i.UserInputState == Enum.UserInputState.Cancel then parar() end
			end)
			task.delay(AGUANTE, function()
				if mia ~= vez or not b.Parent then return end
				if fin then fin:Disconnect() fin = nil end
				vez += 1
				alCumplir()
				if lleno.Parent then lleno.Size = UDim2.fromScale(0, 1) end
			end)
		end)
		b.MouseLeave:Connect(function() if vez % 2 == 1 then vez += 1 tw(lleno, 0.2, {Size = UDim2.fromScale(0, 1)}) end end)
	end
	local function abrirCreador(n)
		local bien, d = hacer("editar", n)
		if not bien then return end
		local _, quitar = cortina()
		cerrar()
		remotes.IrCreador:Fire(d)
		task.wait(0.3)
		quitar()
	end

	-- ═════ Páginas ═════
	local PAGINAS = {
		personaje = {"PERSONAJE", "Cada ranura guarda su propio progreso", function()
			for n = 1, 3 do
				local r = info.ranuras[n]
				local b, poner = tarjeta((n - 1) * 126, 116, function()
					if not r then abrirCreador(n) return end
					if n == info.activa then return end
					sonar("tocar")
					local bien, nuevo = hacer("elegir", n)
					if bien then info = nuevo ranuraBorrar = info.activa verGuerrero(true) mostrar("personaje", true) end
				end)
				b.Name = "Ranura" .. n
				poner(n == info.activa)
				if r then
					retrato(b, r.d)
					letra(b, (Personaje.RAZAS[r.d.raza].nombre:upper():gsub("í", "Í")), 27, CREMA, 124, 16, 270, 34, TITULO)
					letra(b, r.nivel and "Nivel " .. r.nivel or "Nivel sin leer", 20, GRIS, 124, 48, 270, 26)
					letra(b, n == info.activa and "EN USO" or "", 18, n == info.activa and ORO or GRIS, 124, 74, 270, 26, n == info.activa and TITULO or TEXTO)
				else
					letra(b, "+", 54, GRIS, 8, 6, 104, 100, TITULO, Enum.TextXAlignment.Center)
					letra(b, "RANURA VACÍA", 25, CREMA, 124, 24, 270, 34, TITULO)
					letra(b, "Crea otro guerrero", 20, GRIS, 124, 58, 270, 28)
				end
			end
			local e = tarjeta(392, 62, function() abrirCreador(info.activa) end)
			e.Name = "Editar"
			letra(e, "EDITAR ESTE PERSONAJE", 23, CREMA, 0, 0, 412, 62, TITULO, Enum.TextXAlignment.Center)
		end},
		graficos = {"GRÁFICOS", "Puedes cambiarlo cuando quieras", function()
			local pintores = {}
			for i, g in ipairs(Graficos.MODOS) do
				local b, poner = tarjeta((i - 1) * 118, 108, function()
					if Graficos.actual == g.id then return end
					sonar("tocar")
					-- se guarda con las preferencias del jugador; Main lo aplica al cambiar
					local Controls = require(player.PlayerScripts:WaitForChild("Kamehameha"):WaitForChild("Controls"))
					local p = table.clone(Controls.prefs)
					p.graficos = g.id
					Controls.setPrefs(p)
					Graficos.aplicar(g.id)
					renderizado = false
					for _, f in ipairs(pintores) do f() end
				end)
				b.Name = g.id
				pintores[i] = function() poner(Graficos.actual == g.id) end
				pintores[i]()
				letra(b, g.nombre, 26, CREMA, 18, 8, 376, 32, TITULO)
				local t = letra(b, g.texto, 18, GRIS, 18, 40, 378, 62)
				t.TextYAlignment = Enum.TextYAlignment.Top
			end
			local q = Graficos.calidadRoblox()
			local n = letra(cuerpo, (q and q < 8 and "Tu calidad de Roblox está en " .. q .. " de 10, y eso limita la imagen. " or "")
				.. "Para verlo todo al tope, sube también la calidad gráfica en el menú de Roblox (Esc, Configuración).", 18, q and q < 8 and ORO or GRIS, 4, 362, 404, 92)
			n.TextYAlignment = Enum.TextYAlignment.Top
		end},
		borrar = {"BORRAR", "Esto no se puede deshacer", function()
			for n = 1, 3 do
				local r = info.ranuras[n]
				local b, poner = tarjeta(0, 92, function()
					if not r or ranuraBorrar == n then return end
					ranuraBorrar = n
					sonar("tocar")
					mostrar("borrar", true)
				end)
				b.Name = "Elegir" .. n
				b.Position, b.Size = UDim2.fromOffset((n - 1) * 140, 0), UDim2.fromOffset(132, 92)
				poner(r and ranuraBorrar == n)
				letra(b, "RANURA " .. n, 21, r and CREMA or GRIS, 0, 12, 132, 28, TITULO, Enum.TextXAlignment.Center)
				letra(b, r and Personaje.RAZAS[r.d.raza].nombre or "Vacía", 17, GRIS, 0, 38, 132, 22, nil, Enum.TextXAlignment.Center)
				letra(b, r and r.nivel and "Nivel " .. r.nivel or "", 17, GRIS, 0, 60, 132, 22, nil, Enum.TextXAlignment.Center)
			end
			local function trasBorrar(que, texto)
				local bien, nuevo = hacer(que, ranuraBorrar)
				if not bien then return end
				info = nuevo
				if not info.ranuras[ranuraBorrar] then ranuraBorrar = info.activa end
				verGuerrero(true)
				mostrar("borrar", true)
				decir(texto, true)
			end
			botonBorrar(116, "BORRAR EL PROGRESO", "Vuelve al nivel 1. Conserva el aspecto y las teclas.", function() trasBorrar("borrarProgreso", "Progreso borrado. Empiezas de cero.") end)
			botonBorrar(212, "BORRAR EL PERSONAJE", "Vacía la ranura entera: aspecto y progreso.", function() trasBorrar("borrarPersonaje", "Personaje borrado.") end)
			local t = letra(cuerpo, "Mantén pulsado el botón " .. AGUANTE .. " segundos para confirmar. Solo afecta a la ranura elegida arriba.", 19, GRIS, 4, 312, 404, 60)
			t.TextYAlignment = Enum.TextYAlignment.Top
		end},
	}
	local botones = {}
	function mostrar(p, quieto)
		pagina = p
		for _, o in ipairs(cuerpo:GetChildren()) do o:Destroy() end
		for id, f in pairs(botones) do f(id == p) end
		derecha.Visible = p ~= nil
		if aterrizado and not volando then poner(PLANO[p or "inicio"][4]) end
		local a = activo()
		if a then escenario.pintar(Personaje.colorAura(a.d), p == "borrar" and 0 or p == "graficos" and 13 or 7) end
		tw(tono, 0.4, {Saturation = p == "borrar" and -0.75 or 0, Brightness = p == "borrar" and -0.06 or 0})
		tw(cartelTxt, 0.35, {TextTransparency = (p == nil or p == "graficos") and 0.06 or 1})
		tw(mancha, 0.35, {Size = UDim2.fromScale(p and 0.46 or 0.54, 1)}, Enum.EasingStyle.Quint) -- deja sitio al guerrero
		if not p then return end
		titulo.Text, sub.Text = PAGINAS[p][1], PAGINAS[p][2]
		PAGINAS[p][3]()
		if not quieto then
			derecha.Position = UDim2.new(1, 520, 0.5, 0)
			tw(derecha, 0.28, {Position = UDim2.new(1, -28, 0.5, 0)}, Enum.EasingStyle.Quint)
		end
		if UIS.PreferredInput == Enum.PreferredInput.Gamepad then GuiService.SelectedObject = cuerpo:FindFirstChildWhichIsA("TextButton", true) end
	end

	-- botones de la izquierda
	-- letras sobre la tinta; lo que señalas o tienes abierto recibe un brochazo por detrás
	local function brochazo(padre, ancho, alto, x, y)
		local v = new("Frame", {Name = "Brochazo", Position = UDim2.fromOffset(x, y), Size = UDim2.fromOffset(0, alto), BackgroundTransparency = 1, ClipsDescendants = true, ZIndex = 1}, padre)
		local t = new("ImageLabel", {Size = UDim2.fromOffset(ancho, alto), Image = TRAZO, ImageColor3 = NARANJA, BackgroundTransparency = 1}, v)
		return v, t
	end
	local bJugar = new("TextButton", {Name = "Jugar", Position = UDim2.fromOffset(0, 236), Size = UDim2.fromOffset(330, 100), BackgroundTransparency = 1, Text = "", AutoButtonColor = false}, izq)
	local vJugar, tJugar = brochazo(bJugar, 340, 100, -24, 0)
	vJugar.Size = UDim2.fromOffset(340, 100)
	local txtJugar = letra(bJugar, "JUGAR", 66, CREMA, 14, 0, 280, 98, TITULO)
	local function apunta(si) -- con ratón o con mando
		if volando or ocupado then return end
		if si then escenario.estallar(false) end
		if aterrizado then poner(si and "carga" or PLANO[pagina or "inicio"][4], si and 1.5) if si then proximo = 1e9 end end
		tw(tJugar, 0.2, {Size = UDim2.fromOffset(si and 372 or 340, 100), ImageColor3 = si and rgb(232, 92, 26) or NARANJA})
		tw(vJugar, 0.2, {Size = UDim2.fromOffset(si and 372 or 340, 100)})
		tw(txtJugar, 0.2, {Position = UDim2.fromOffset(si and 26 or 14, 0)})
	end
	bJugar.MouseEnter:Connect(function() apunta(true) end)
	bJugar.MouseLeave:Connect(function() apunta(false) end)
	bJugar.SelectionGained:Connect(function() apunta(true) end)
	bJugar.SelectionLost:Connect(function() apunta(false) end)
	bJugar.Activated:Connect(jugar)
	local filas = {}
	for i, x in ipairs({{"personaje", "Personaje", 190}, {"graficos", "Gráficos", 172}, {"borrar", "Borrar", 146}}) do
		local id, ancho = x[1], x[3]
		local b = new("TextButton", {Name = id, Position = UDim2.fromOffset(0, 352 + (i - 1) * 56), Size = UDim2.fromOffset(ancho + 30, 54), BackgroundTransparency = 1, Text = "", AutoButtonColor = false}, izq)
		local v, trazo = brochazo(b, ancho, 50, -16, 3)
		local t = letra(b, x[2], 34, CREMA, 2, 0, ancho, 54, TITULO)
		local on = false
		local function ver(encima)
			local si = on or encima
			trazo.ImageColor3 = on and NARANJA or CREMA
			t.TextColor3 = (encima and not on) and TINTA or CREMA
			tw(v, si and 0.22 or 0.12, {Size = UDim2.fromOffset(si and ancho or 0, 50)}, Enum.EasingStyle.Quint)
		end
		botones[id] = function(si) on = si ver(false) end
		b.MouseEnter:Connect(function() ver(true) end)
		b.MouseLeave:Connect(function() ver(false) end)
		b.SelectionGained:Connect(function() ver(true) end)
		b.SelectionLost:Connect(function() ver(false) end)
		b.Activated:Connect(function()
			if ocupado then return end
			sonar("pagina")
			decir()
			mostrar(pagina ~= id and id or nil)
		end)
		filas[i] = b
	end
	-- entrada: la tinta barre, el título cae como un sello y las opciones llegan detrás
	mancha.Position = UDim2.fromScale(-0.6, 0)
	task.delay(0.35, function() if mancha.Parent then tw(mancha, 0.7, {Position = UDim2.new()}, Enum.EasingStyle.Quint) sonar("pagina") end end)
	do
		local pos, tam = tit.Position, tit.Size
		tit.Position, tit.Size, tit.ImageTransparency = pos - UDim2.fromOffset(150, 60), UDim2.fromOffset(740, 290), 1
		task.delay(1.15, function()
			if not tit.Parent then return end
			TweenService:Create(tit, TweenInfo.new(0.2, Enum.EasingStyle.Quad, Enum.EasingDirection.In), {Position = pos, Size = tam, ImageTransparency = 0}):Play()
			task.wait(0.2)
			if abierto then golpeAura = 0.6 escenario.estallar(false) end
		end)
	end
	for i, o in ipairs({quien, datosTxt, bJugar, filas[1], filas[2], filas[3]}) do
		local fin = o.Position
		o.Position = fin - UDim2.fromOffset(520, 0)
		task.delay(1.1 + i * 0.06, function() if o.Parent then tw(o, 0.55, {Position = fin}, Enum.EasingStyle.Quint) end end)
	end
	task.delay(0.8, function() if abierto and not pagina then tw(cartelTxt, 0.8, {TextTransparency = 0.06}) end end)
	verGuerrero(false)
	if UIS.PreferredInput == Enum.PreferredInput.Gamepad then GuiService.SelectedObject = bJugar end

	-- ═════ Giro y cámara ═════
	local giro, giroVer, arrastra, antes = -0.22, -0.22, nil, 0
	con(UIS.InputBegan, function(i, usado)
		if i.KeyCode == Enum.KeyCode.ButtonB and pagina and not ocupado then
			mostrar(nil)
			GuiService.SelectedObject = bJugar
		end
		if not usado and (i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch) then arrastra, antes = i, i.Position.X end
	end)
	con(UIS.InputChanged, function(i)
		if arrastra and (i == arrastra or i.UserInputType == Enum.UserInputType.MouseMovement) then giro += (i.Position.X - antes) * 0.012 antes = i.Position.X end
	end)
	con(UIS.InputEnded, function(i) if i == arrastra or i.UserInputType == Enum.UserInputType.MouseButton1 then arrastra = nil end end)
	local dist, alto, mira, lado, t0 = 27, 9, 3, 0, os.clock()
	local px, py, quieto = 0, 0, GuiService.ReducedMotionEnabled
	RunService:BindToRenderStep("MenuPrincipal", Enum.RenderPriority.Camera.Value + 5, function(dt)
		local cam = workspace.CurrentCamera
		local t = os.clock() - t0
		local plano = PLANO[pagina or "inicio"]
		local k = 1 - math.exp(-(t < 2 and 2.1 or 4.5) * dt) -- llega de lejos y desde arriba
		dist += (plano[1] - dist) * k
		alto += (plano[2] - alto) * k
		mira += (plano[3] - mira) * k
		giroVer += (giro - giroVer) * (1 - math.exp(-12 * dt))
		local v = cam.ViewportSize
		-- el guerrero, en el hueco que queda entre los botones y el panel
		local hueco = volando and 0 or (pagina and -10 or 200) * escala.Scale / v.Y
		lado += (hueco - lado) * k
		-- la cámara acompaña un poco al ratón y respira
		if not quieto and UIS.PreferredInput == Enum.PreferredInput.KeyboardAndMouse then
			local r = UIS:GetMouseLocation()
			local s = 1 - math.exp(-3 * dt)
			px += (math.clamp(r.X / v.X - 0.5, -0.5, 0.5) - px) * s
			py += (math.clamp(r.Y / v.Y - 0.5, -0.5, 0.5) - py) * s
		end
		if volando then
			veloc = math.min(veloc + 170 * dt, 85)
			sube += veloc * dt
		end
		if not aterrizado then -- cae del cielo y clava los pies
			local q = math.clamp(t / 0.9, 0, 1)
			sube = 34 * (1 - q * q)
			if q >= 1 then
				aterrizado, sube, golpeAura = true, 0, 1
				poner("aterriza", 2.6)
				sonar("caer")
				escenario.estallar(true)
				task.delay(0.42, function() if abierto and base == "aterriza" then poner(PLANO[pagina or "inicio"][4], 0.9) end end)
			end
		end
		-- sigue el ratón con la mirada; sin ratón, pasea la vista
		local hx, hy = px * 46, py * 26
		if UIS.PreferredInput ~= Enum.PreferredInput.KeyboardAndMouse then hx, hy = math.sin(t * 0.37) * 16, math.sin(t * 0.53) * 4 end
		if base == "abatido" or volando then hx, hy = 0, 0 end
		miraX += (hx - miraX) * (1 - math.exp(-5 * dt))
		miraY += (hy - miraY) * (1 - math.exp(-5 * dt))
		golpeAura = math.max(golpeAura - dt * 2.2, 0)
		local temblor = quieto and 0 or golpeAura * 0.12
		cam.CameraType, cam.FieldOfView = Enum.CameraType.Scriptable, 45
		local corre = lado * 2 * dist * math.tan(math.rad(22.5))
		local resp = quieto and 0 or math.sin(t * 0.5) * 0.07
		local ojo = V(corre - px * 1.5 + math.sin(t * 61) * temblor, alto + resp - py * 0.7 + math.cos(t * 53) * temblor, -dist)
		cam.CFrame = CFrame.lookAt((BASE * CFrame.new(ojo)).Position, (BASE * CFrame.new(corre, mira + (volando and math.min(sube, 14) * 0.55 or 0), 0)).Position)
		cam.Focus = BASE
		cartel.CFrame = BASE * CFrame.new((pagina and 0 or -2) - px * 0.8, 7.9, 7.4)
		local apoyo = mover(dt, t)
		m:PivotTo(BASE * CFrame.new(0, 0.18 + Personaje.alturaRaiz(m) + apoyo + sube, 0) * CFA(0, giroVer + (volando and sube * 0.11 or 0), 0))
		escenario.mover(dist)
	end)
end

remotes:WaitForChild("AbrirMenu").OnClientEvent:Connect(abrir)
remotes:WaitForChild("IrMenu").Event:Connect(abrir)
