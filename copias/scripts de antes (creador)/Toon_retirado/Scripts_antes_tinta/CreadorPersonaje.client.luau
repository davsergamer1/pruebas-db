--[[
CreadorPersonaje (LocalScript): la pantalla para crear tu guerrero. Se abre cuando lo pide el servidor.
Siete pasos, uno por esfera: Raza, Cuerpo, Pelo (o Cabeza en las razas sin pelo), Cara, Ropa, Equipo (con el aura) y Listo. Para añadir opciones basta con Personaje.
El muñeco es una copia local: los cambios se ven al momento y solo se envían al pulsar EMPEZAR.
]]
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local UIS = game:GetService("UserInputService")
local GuiService = game:GetService("GuiService")
local SoundService = game:GetService("SoundService")
local RS = game:GetService("ReplicatedStorage")
local player = Players.LocalPlayer
local Personaje = require(RS:WaitForChild("Personaje"))
local Razas = require(RS:WaitForChild("RazasStats"))
local Escenario = require(RS:WaitForChild("EscenarioGuerrero"))
local remotes = RS:WaitForChild("PersonajeRemotes")

local FONDO = "rbxassetid://70719850324588"
local TITULO = Font.new("rbxasset://fonts/families/Oswald.json", Enum.FontWeight.Bold)
local TEXTO = Font.new("rbxasset://fonts/families/TitilliumWeb.json", Enum.FontWeight.SemiBold)
local rgb, V, CFA = Color3.fromRGB, Vector3.new, CFrame.Angles
local ORO, CREMA, GRIS, BLANCO, NEGRO = rgb(255, 196, 84), rgb(244, 238, 226), rgb(168, 170, 184), Color3.new(1, 1, 1), Color3.new()

local function new(c, p, padre)
	local o = Instance.new(c)
	for k, v in pairs(p) do o[k] = v end
	o.Parent = padre
	return o
end
local function borde(o, r) return new("UICorner", {CornerRadius = UDim.new(0, r)}, o) end
local function redondo(o) return new("UICorner", {CornerRadius = UDim.new(0.5, 0)}, o) end
local function filo(o, col, g, tr) return new("UIStroke", {Color = col, Thickness = g, Transparency = tr or 0, ApplyStrokeMode = Enum.ApplyStrokeMode.Border}, o) end
local function degradado(o, a, b, giro) return new("UIGradient", {Color = ColorSequence.new(a, b), Rotation = giro or 90}, o) end
local function tw(o, t, g, estilo) TweenService:Create(o, TweenInfo.new(t, estilo or Enum.EasingStyle.Quad, Enum.EasingDirection.Out), g):Play() end

local SONIDOS = {tocar = {"switch.wav", 0.22, 1.2}, pagina = {"swoosh.wav", 0.3, 1}, raza = {"swordlunge.wav", 0.35, 0.7}, final = {"impact_explosion_03.mp3", 0.3, 1.1}}
local function sonar(n)
	local d = SONIDOS[n]
	local o = SoundService:FindFirstChild("Creador_" .. n) or new("Sound", {Name = "Creador_" .. n, SoundId = "rbxasset://sounds/" .. d[1], Volume = d[2], PlaybackSpeed = d[3]}, SoundService)
	o:Play()
end

-- pantalla mientras se viaja de un lugar al otro
task.spawn(function()
	local g = new("ScreenGui", {Name = "Viaje", ScreenInsets = Enum.ScreenInsets.None, DisplayOrder = 10000}, nil)
	new("ImageLabel", {Size = UDim2.fromScale(1, 1), Image = FONDO, ScaleType = Enum.ScaleType.Crop, ImageColor3 = rgb(170, 160, 160), BackgroundColor3 = rgb(20, 12, 12), BorderSizePixel = 0}, g)
	new("TextLabel", {AnchorPoint = Vector2.new(0, 1), Position = UDim2.fromScale(0.05, 0.92), Size = UDim2.fromScale(0.8, 0.09), BackgroundTransparency = 1, Text = "VIAJANDO…", FontFace = TITULO, TextScaled = true, TextColor3 = CREMA, TextXAlignment = Enum.TextXAlignment.Left}, g)
	pcall(function() game:GetService("TeleportService"):SetTeleportGui(g) end)
end)

-- esfera del dragón con n estrellas (la usa la barra de pasos)
local function esfera(padre, n, z)
	local b = new("Frame", {Size = UDim2.fromScale(1, 1), BackgroundColor3 = BLANCO, BorderSizePixel = 0, ZIndex = z}, padre)
	redondo(b)
	new("UIGradient", {Rotation = 62, Color = ColorSequence.new({ColorSequenceKeypoint.new(0, rgb(176, 70, 8)), ColorSequenceKeypoint.new(0.45, rgb(232, 116, 16)), ColorSequenceKeypoint.new(0.8, rgb(255, 170, 50)), ColorSequenceKeypoint.new(1, rgb(180, 80, 12))})}, b)
	local aro = n >= 6 and n - 1 or n
	local t = n == 1 and 0.44 or (n <= 3 and 0.32 or 0.26)
	local r = n == 1 and 0 or (n <= 3 and 0.18 or 0.25)
	local function estrella(x, y)
		new("TextLabel", {AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(x, y), Size = UDim2.fromScale(t, t), BackgroundTransparency = 1, Text = "★", TextScaled = true, Font = Enum.Font.GothamBold, TextColor3 = rgb(160, 16, 10), ZIndex = z + 1}, b)
	end
	for i = 0, aro - 1 do
		local a = -math.pi / 2 + i / aro * math.pi * 2 + ((n == 2 and math.pi / 2) or (n == 4 and math.pi / 4) or 0)
		estrella(0.5 + math.cos(a) * r, 0.5 + math.sin(a) * r)
	end
	if n >= 6 then estrella(0.5, 0.5) end
	redondo(new("Frame", {Position = UDim2.fromScale(0.2, 0.12), Size = UDim2.fromScale(0.3, 0.2), BackgroundColor3 = BLANCO, BackgroundTransparency = 0.45, BorderSizePixel = 0, Rotation = -28, ZIndex = z + 2}, b))
	return b
end

-- transformaciones de la vista previa: color del pelo y del aura
local FORMAS = {
	{nombre = "Normal"},
	{id = "ssj", nombre = "SSJ", pelo = rgb(255, 208, 62), aura = rgb(255, 206, 70)},
	{id = "ssj2", nombre = "SSJ 2", pelo = rgb(255, 220, 90), aura = rgb(255, 226, 110)},
	{id = "ssj3", nombre = "SSJ 3", pelo = rgb(255, 208, 62), aura = rgb(255, 196, 50)},
	{id = "ssb", nombre = "Blue", pelo = rgb(56, 156, 255), aura = rgb(70, 170, 255)},
	{id = "ui", nombre = "Instinto", pelo = rgb(222, 224, 232), aura = rgb(214, 222, 255)},
}
local NOMBRES_AURA = {"De tu raza", "Celeste", "Dorada", "Roja", "Verde", "Violeta", "Rosa", "Naranja", "Turquesa", "Blanca"}
local POSES = {180435571, 128853357, 129423030, 128777973, 182435998}
local fallo -- lo llama el servidor si el viaje de vuelta falla
local abierto = false

local function abrir(datosPrevios, desdeMenu) -- desdeMenu: se abrió desde el menú principal y se puede volver a él
	while player:GetAttribute("Cargando") do task.wait() end -- la pantalla de carga usa el mismo escenario: de uno en uno
	if abierto then return end
	abierto = true
	local char = player.Character or player.CharacterAdded:Wait()
	local root = char:WaitForChild("HumanoidRootPart")
	char:WaitForChild("Head")
	local r6 = char:WaitForChild("Humanoid").RigType == Enum.HumanoidRigType.R6
	root.Anchored = true
	local cam = workspace.CurrentCamera
	local d = Personaje.limpiar(datosPrevios)
	local forma = FORMAS[1]
	local function razaDe() return Personaje.RAZAS[d.raza] end
	local function colorAura() return forma.aura or Personaje.colorAura(d) end
	task.spawn(function() -- peinados, caras y ropa por adelantado, para que las miniaturas salgan al momento
		local t = {RS.PelosPersonaje}
		for _, l in ipairs({Personaje.MIRADAS, Personaje.CAMISAS, Personaje.PANTALONES}) do
			for _, it in ipairs(l) do
				if it.cara then t[#t + 1] = new("Decal", {Texture = it.cara}) t[#t + 1] = new("Decal", {Texture = it.iris})
				elseif l == Personaje.CAMISAS then t[#t + 1] = new("Shirt", {ShirtTemplate = it.id})
				else t[#t + 1] = new("Pants", {PantsTemplate = it.id}) end
			end
		end
		pcall(function() game:GetService("ContentProvider"):PreloadAsync(t) end)
	end)

	-- ═════ Escenario ═════
	local escenario = Escenario.abrir("EscenarioCreador")
	local BASE, esc = escenario.base, escenario.carpeta
	local paso = 1
	local grupo = {} -- pestaña abierta en cada paso
	local function pintarAura()
		escenario.pintar(colorAura(), forma.id and 13 or ((paso == 7 or paso == 6 and grupo[6] == 4) and 9 or 0))
	end
	local function estallar(fuerte)
		pintarAura()
		escenario.estallar(fuerte)
	end

	-- ═════ Muñeco ═════
	char.Archivable = true
	local m = char:Clone()
	m.Name = "Maniqui"
	for _, o in ipairs(m:GetDescendants()) do if o:IsA("LuaSourceContainer") or o:IsA("Sound") or o:IsA("ParticleEmitter") or o:IsA("ProximityPrompt") or o:IsA("BillboardGui") or o:IsA("ForceField") then o:Destroy() end end
	local hum = m:FindFirstChildOfClass("Humanoid")
	hum.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
	hum.HealthDisplayType = Enum.HumanoidHealthDisplayType.AlwaysOff
	m.HumanoidRootPart.Anchored = true
	m.PrimaryPart = m.HumanoidRootPart -- en R6 el pivote es la cabeza
	local molde = m:Clone() -- para las miniaturas de cuerpo entero, siempre en reposo
	for _, j in ipairs(molde:GetDescendants()) do if j:IsA("Motor6D") then j.Transform = CFrame.new() end end
	m.Parent = esc
	local alto, altoCab = 3, 4.5 -- altura de la raíz y de la cabeza: cambian con el cuerpo
	local giro, giroVer = 0.35, 0.35
	-- viste el muñeco y, si hay una transformación elegida, le cambia el pelo
	local function vestir()
		local viejo = m:FindFirstChild("PeloForma")
		if viejo then viejo:Destroy() end
		Personaje.vestir(m, d)
		alto = Personaje.alturaRaiz(m)
		altoCab = r6 and m["Left Leg"].Size.Y + m.Torso.Size.Y + m.Head.Size.Y / 2 or 4.5
		local acc = m:FindFirstChild("HairPersonaje")
		local h = acc and acc:FindFirstChild("Handle")
		if forma.id and h then
			local p = Personaje.pelo(m.Head, Personaje.peloForma(m, forma.id), forma.pelo)
			if p then
				p.Name, p.Parent = "PeloForma", m
				Personaje.mostrar(h, 1)
			else
				Personaje.tenir(h, forma.pelo)
			end
		end
		-- al transformarse el pelo se eriza de golpe y luego ondea con el aura
		m:SetAttribute("PeloViento", forma.id and 0.7 or nil)
		m:SetAttribute("PeloAlza", forma.id and 0.9 or nil)
		task.delay(0.35, function() if m.Parent then m:SetAttribute("PeloAlza", forma.id and 0.12 or nil) end end)
	end
	vestir()
	local animador = hum:FindFirstChildOfClass("Animator") or new("Animator", {}, hum)
	local pista, pose = nil, 1
	local function posar(i, bucle)
		pose = i
		local ok, t = pcall(function() return animador:LoadAnimation(new("Animation", {AnimationId = "rbxassetid://" .. (r6 and POSES[i] or 507766388)}, m)) end)
		if not ok then return end
		if pista then pista:Stop(0.25) end
		pista = t
		t.Looped = bucle
		t:Play(0.25)
		if not bucle then t.Stopped:Once(function() if pista == t and m.Parent then posar(1, true) end end) end
	end
	posar(1, true)

	-- ═════ Interfaz: marco ═════
	local apagadas = {}
	for _, g in ipairs(player.PlayerGui:GetChildren()) do
		if g:IsA("ScreenGui") and g.Enabled and not g:GetAttribute("Encima") and g.Name ~= "PantallaCarga" and g.Name ~= "TouchGui" then g.Enabled = false apagadas[g] = true end
	end
	local nuevas = player.PlayerGui.ChildAdded:Connect(function(g)
		if g:IsA("ScreenGui") and not g:GetAttribute("Encima") and g.Name ~= "CreadorPersonaje" and g.Name ~= "PantallaCarga" and g.Name ~= "TouchGui" then task.defer(function() if g.Enabled then g.Enabled = false apagadas[g] = true end end) end
	end)
	local tactil = GuiService.TouchControlsEnabled
	GuiService.TouchControlsEnabled = false
	local sombra = new("ScreenGui", {Name = "CreadorPersonaje", ResetOnSpawn = false, DisplayOrder = 49, ScreenInsets = Enum.ScreenInsets.None}, player.PlayerGui)
	for _, l in ipairs({{0, 0, 0.45, 1, 0, 0.15}, {0.68, 0, 0.32, 1, 180, 0.35}, {0, 0, 1, 0.3, 90, 0.05}, {0, 0.8, 1, 0.2, 270, 0.35}}) do
		local f = new("Frame", {Position = UDim2.fromScale(l[1], l[2]), Size = UDim2.fromScale(l[3], l[4]), BackgroundColor3 = rgb(8, 7, 14), BorderSizePixel = 0}, sombra)
		new("UIGradient", {Rotation = l[5], Transparency = NumberSequence.new(l[6], 1)}, f)
	end
	local gui = new("ScreenGui", {Name = "CreadorPersonaje", ResetOnSpawn = false, DisplayOrder = 50, ScreenInsets = Enum.ScreenInsets.CoreUISafeInsets, ZIndexBehavior = Enum.ZIndexBehavior.Sibling}, player.PlayerGui)
	local lienzo = new("Frame", {BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1)}, gui)
	local escala = new("UIScale", {}, lienzo)
	local function medir()
		local s = gui.AbsoluteSize
		escala.Scale = math.clamp(math.min(s.Y / 700, s.X / 1240), 0.5, 1.7)
		lienzo.Size = UDim2.fromScale(1 / escala.Scale, 1 / escala.Scale)
	end
	medir()
	gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(medir)
	local function letra(padre, t, tam, col, x, y, w, h, fuente, al)
		return new("TextLabel", {Position = UDim2.fromOffset(x, y), Size = UDim2.new(w, 0, 0, h), BackgroundTransparency = 1, Text = t, FontFace = fuente or TEXTO, TextSize = tam, TextColor3 = col, TextWrapped = true,
			TextXAlignment = al or Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Center}, padre)
	end
	local function panel(p, padre)
		local f = new("Frame", p, padre)
		f.BackgroundColor3, f.BackgroundTransparency, f.BorderSizePixel = BLANCO, 0.1, 0
		borde(f, 14)
		degradado(f, rgb(30, 31, 46), rgb(13, 13, 21))
		return f, filo(f, ORO, 1.5, 0.55)
	end
	-- línea de luz en el borde de arriba de un panel
	local function luzArriba(f, col)
		local l = new("Frame", {Name = "Luz", AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromScale(0.5, 0), Size = UDim2.new(1, -30, 0, 3), BackgroundColor3 = col, BorderSizePixel = 0, ZIndex = 5}, f)
		new("UIGradient", {Transparency = NumberSequence.new({NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.5, 0), NumberSequenceKeypoint.new(1, 1)})}, l)
		return l
	end

	local izq = new("Frame", {Position = UDim2.fromOffset(22, 0), Size = UDim2.new(0, 436, 1, -14), BackgroundTransparency = 1}, lienzo)
	local numero = letra(izq, "", 20, ORO, 2, 2, 1, 26, TITULO)
	local titulo = letra(izq, "", 48, BLANCO, 0, 24, 1, 54, TITULO)
	new("UIGradient", {Rotation = 90, Color = ColorSequence.new({ColorSequenceKeypoint.new(0, rgb(255, 252, 240)), ColorSequenceKeypoint.new(0.55, rgb(255, 226, 158)), ColorSequenceKeypoint.new(1, rgb(226, 128, 44))})}, titulo)
	local pistaTxt = letra(izq, "", 20, rgb(214, 214, 224), 2, 78, 1, 26)
	local caja = panel({Position = UDim2.fromOffset(0, 114), Size = UDim2.new(1, 0, 1, -114)}, izq)
	luzArriba(caja, ORO)
	local subs = new("Frame", {Position = UDim2.fromOffset(14, 12), Size = UDim2.new(1, -28, 0, 42), BackgroundTransparency = 1}, caja)
	new("UIListLayout", {FillDirection = Enum.FillDirection.Horizontal, HorizontalFlex = Enum.UIFlexAlignment.Fill, Padding = UDim.new(0, 7), SortOrder = Enum.SortOrder.LayoutOrder}, subs)
	local lista = new("ScrollingFrame", {BackgroundTransparency = 1, BorderSizePixel = 0, ScrollBarThickness = 5, ScrollBarImageColor3 = ORO, CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.Y}, caja)
	local rejilla = new("UIGridLayout", {CellPadding = UDim2.fromOffset(10, 10), SortOrder = Enum.SortOrder.LayoutOrder}, lista)
	new("UIPadding", {PaddingLeft = UDim.new(0, 14), PaddingRight = UDim.new(0, 6), PaddingTop = UDim.new(0, 5), PaddingBottom = UDim.new(0, 10)}, lista)
	local pie = new("Frame", {AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 14, 1, -12), Size = UDim2.new(1, -28, 0, 0), BackgroundTransparency = 1}, caja)

	-- ═════ Siete esferas: los pasos ═════
	local barra = new("Frame", {AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -26, 0, 4), Size = UDim2.fromOffset(616, 90), BackgroundTransparency = 1}, lienzo)
	new("Frame", {Position = UDim2.fromOffset(44, 29), Size = UDim2.new(1, -88, 0, 4), BackgroundColor3 = rgb(70, 60, 60), BorderSizePixel = 0}, barra)
	local avance = new("Frame", {Position = UDim2.fromOffset(44, 29), Size = UDim2.fromOffset(0, 4), BackgroundColor3 = ORO, BorderSizePixel = 0}, barra)

	-- ═════ Derecha: ficha de la raza y vista de las transformaciones ═════
	local ficha, filoFicha = panel({AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -24, 0.5, 22), Size = UDim2.fromOffset(330, 392)}, lienzo)
	new("UIPadding", {PaddingLeft = UDim.new(0, 20), PaddingRight = UDim.new(0, 18), PaddingTop = UDim.new(0, 12)}, ficha)
	local nombre = letra(ficha, "", 36, ORO, 0, 0, 1, 44, TITULO)
	local frase = letra(ficha, "", 19, CREMA, 0, 46, 1, 48)
	local barras = {}
	for i, n in ipairs({"Fuerza", "Ki", "Aguante", "Velocidad"}) do
		local y = 104 + (i - 1) * 31
		letra(ficha, n, 19, CREMA, 0, y, 0, 26).Size = UDim2.fromOffset(92, 26)
		local riel = new("Frame", {Position = UDim2.fromOffset(98, y + 7), Size = UDim2.new(1, -98, 0, 12), BackgroundColor3 = rgb(46, 46, 60), BorderSizePixel = 0}, ficha)
		borde(riel, 6)
		barras[i] = new("Frame", {Size = UDim2.fromScale(0, 1), BackgroundColor3 = ORO, BorderSizePixel = 0}, riel)
		borde(barras[i], 6)
	end
	letra(ficha, "VENTAJAS Y DESVENTAJAS", 19, ORO, 0, 236, 1, 26, TITULO)
	local rasgos = {}
	for i = 1, 4 do rasgos[i] = letra(ficha, "", 19, CREMA, 0, 263 + (i - 1) * 28, 1, 27) end
	local function verRaza()
		local r = razaDe()
		local col = Personaje.AURA[r.id]
		nombre.Text, frase.Text, nombre.TextColor3, filoFicha.Color = (r.nombre:upper():gsub("í", "Í")), r.frase, col, col
		for i, n in ipairs(Razas.barras[r.id]) do
			barras[i].BackgroundColor3 = col
			tw(barras[i], 0.45, {Size = UDim2.fromScale(n / 5, 1)})
		end
		for i, t in ipairs(rasgos) do
			local f = Razas.ficha[r.id][i]
			t.Text = f and ((f[2] and "▲  " or "▼  ") .. f[1]) or ""
			t.TextColor3 = f and f[2] and rgb(134, 226, 120) or rgb(255, 122, 100)
		end
	end
	local transf = panel({AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -24, 0.5, 22), Size = UDim2.fromOffset(292, 486), Visible = false}, lienzo)
	letra(transf, "TRANSFORMACIONES", 24, ORO, 18, 10, 1, 32, TITULO)
	letra(transf, "Mira cómo se te verá el pelo", 18, GRIS, 18, 40, 1, 24)
	local cajaF = new("Frame", {Position = UDim2.fromOffset(16, 74), Size = UDim2.new(1, -32, 1, -84), BackgroundTransparency = 1}, transf)
	new("UIGridLayout", {CellSize = UDim2.fromOffset(125, 124), CellPadding = UDim2.fromOffset(10, 10), SortOrder = Enum.SortOrder.LayoutOrder}, cajaF)

	-- ═════ Tarjetas y miniaturas ═════
	local refrescos, turno = {}, 0 -- refrescos: lo que cambia al elegir, sin rehacer la página · turno: cancela miniaturas de páginas ya cerradas
	local pintar, irA
	local function vista(padre, pos, mira, fov)
		local v = new("ViewportFrame", {Size = UDim2.new(1, 0, 1, -30), BackgroundTransparency = 1, Ambient = rgb(150, 150, 168), LightColor = rgb(255, 240, 220), LightDirection = V(0.7, -0.8, pos.Z > 0 and -0.9 or 0.9), ZIndex = 2}, padre)
		v.CurrentCamera = new("Camera", {FieldOfView = fov, CFrame = CFrame.lookAt(pos, mira)}, v)
		-- una vista fija no se vuelve a dibujar cuando terminan de llegar las texturas: se la despierta varias veces
		task.spawn(function()
			for k, t in ipairs({0.3, 0.5, 0.8, 1.5, 2.5, 4}) do
				task.wait(t)
				if not v.Parent then return end
				v.CurrentCamera.FieldOfView = fov + (k % 2) * 0.05
				v.Ambient = rgb(150, 150, 168 + k % 2)
			end
		end)
		return v
	end
	-- cabeza suelta con cara y peinado
	local function miniCabeza(padre, def, color, mirada)
		local v = vista(padre, V(2.4, 1.1, -8.2), V(0, mirada and 0.05 or 0.42, 0.2), mirada and 12 or 21)
		local cab = new("Part", {Size = V(2, 1, 1), Color = razaDe().piel[d.piel], Material = LISO}, nil)
		new("SpecialMesh", {MeshType = Enum.MeshType.Head, Scale = Vector3.one * 1.25}, cab)
		local mir = Personaje.MIRADAS[mirada or d.mirada]
		new("Decal", {Texture = mir.cara, Face = Enum.NormalId.Front, ZIndex = 1}, cab)
		local iris = new("Decal", {Texture = mir.iris, Face = Enum.NormalId.Front, ZIndex = 2, Color3 = Personaje.COLOR_OJOS[d.colorOjos]:Lerp(BLANCO, 0.12)}, cab)
		cab.Parent = v
		local h = def and Personaje.pelo(cab, def, color)
		if h then h.Parent = v end
		return h, iris
	end
	-- cuerpo entero con una opción cambiada; se monta de una en una para que la página abra sin tirones
	local function miniCuerpo(padre, cambio, pos, mira, fov, alListo)
		local v = vista(padre, pos, mira, fov)
		local yo = turno
		task.spawn(function()
			task.wait(0.03 * (padre.LayoutOrder - 1))
			if yo ~= turno or not v.Parent then return end
			local c = molde:Clone()
			c:PivotTo(CFrame.new())
			local datos = table.clone(d)
			datos.tipo, datos.alto, datos.ancho = nil, nil, nil -- las miniaturas, con cuerpo normal para que el encuadre no baile
			for k, x in pairs(cambio) do datos[k] = x end
			c.Parent = new("WorldModel", {}, v)
			Personaje.vestir(c, datos)
			if alListo then alListo(c) end
		end)
	end
	local AZUL1, AZUL2, GRIS2 = rgb(44, 46, 66), rgb(22, 23, 35), rgb(82, 84, 108)
	local function tarjeta(padre, orden, texto, elegida, alPulsar)
		local b = new("TextButton", {Name = "T" .. orden, LayoutOrder = orden, Text = "", AutoButtonColor = false, BackgroundColor3 = BLANCO, BorderSizePixel = 0}, padre)
		borde(b, 12)
		local g = degradado(b, AZUL1, AZUL2)
		local f = filo(b, GRIS2, 1.5)
		-- foco de luz detrás de la miniatura y pie oscuro para que se lea el nombre
		local foco2 = new("ImageLabel", {Name = "Foco", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0.5, -10), Size = UDim2.new(1.15, 0, 1.15, 0), SizeConstraint = Enum.SizeConstraint.RelativeYY, BackgroundTransparency = 1, Image = "rbxassetid://99460286821467", ImageColor3 = rgb(120, 140, 220), ImageTransparency = 0.72, ZIndex = 1}, b)
		b.ClipsDescendants = true
		local talla = new("UIScale", {}, b)
		local t = new("TextLabel", {Name = "Texto", AnchorPoint = Vector2.new(0, 1), Position = UDim2.fromScale(0, 1), Size = UDim2.new(1, 0, 0, 32), BackgroundTransparency = 1, Text = texto, FontFace = TITULO, TextSize = 19, TextColor3 = CREMA, ZIndex = 3}, b)
		local on
		local function poner()
			on = elegida()
			g.Color = on and ColorSequence.new(rgb(196, 118, 28), rgb(82, 36, 14)) or ColorSequence.new(AZUL1, AZUL2)
			f.Color, f.Thickness, t.TextColor3 = on and ORO or GRIS2, on and 3 or 1.5, on and BLANCO or CREMA
			foco2.ImageColor3, foco2.ImageTransparency = on and rgb(255, 206, 110) or rgb(120, 140, 220), on and 0.35 or 0.72
		end
		poner()
		local function encima(si)
			tw(talla, 0.14, {Scale = si and 1.03 or 1})
			if on then return end
			f.Color = si and rgb(226, 190, 126) or GRIS2
			foco2.ImageTransparency = si and 0.5 or 0.72
		end
		b.SelectionGained:Connect(function() encima(true) end)
		b.SelectionLost:Connect(function() encima(false) end)
		b.MouseEnter:Connect(function() encima(true) end)
		b.MouseLeave:Connect(function() encima(false) end)
		b.Activated:Connect(alPulsar)
		return b, poner
	end
	local function refrescar()
		for _, f in ipairs(table.clone(refrescos)) do f() end
	end
	local function cambiar(k, v)
		if d[k] == v then return end
		d[k] = v
		if k == "raza" then
			for _, c in ipairs({"rasgo", "craneo", "marca", "colorRasgo", "colorMarca"}) do d[c] = 1 end
			grupo[3] = razaDe().pelo and Personaje.PELOS[d.pelo].grupo or 1
		end
		vestir()
		if k == "raza" then
			sonar("raza")
			estallar(true)
			posar(2, false)
			verRaza()
			pintar(true)
		else
			sonar("tocar")
			if k == "colorAura" then estallar(false) end
			refrescar()
		end
	end
	local function opcion(i, texto, campo)
		local b, poner = tarjeta(lista, i, texto, function() return d[campo] == i end, function() cambiar(campo, i) end)
		table.insert(refrescos, poner)
		return b
	end
	local function verFormas() -- las seis tarjetas de la derecha
		for _, o in ipairs(cajaF:GetChildren()) do if o:IsA("GuiObject") then o:Destroy() end end
		local base = Personaje.PELOS[d.pelo]
		local quien = {GetAttribute = function(_, k) return k == "PeloNumero" and d.pelo or k == "PeloFamilia" and base.familia or nil end} -- la misma cuenta que en el juego
		for i, f in ipairs(FORMAS) do
			local b = tarjeta(cajaF, i, f.nombre, function() return forma == f end, function()
				if forma == f then return end
				forma = f
				vestir()
				sonar(f.id and "raza" or "tocar")
				estallar(f.id ~= nil)
				if f.id then posar(2, false) end
				verFormas()
			end)
			miniCabeza(b, base.malla and (f.id and Personaje.peloForma(quien, f.id) or base) or nil, f.pelo or Personaje.COLOR_PELO[d.colorPelo])
		end
	end

	-- ═════ Páginas ═════
	local R = Personaje.COLOR_ROPA
	local function ropa(campo, items, colorCampo, clase, mira)
		return {celda = {193, 156}, color = {colorCampo, R}, pintar = function()
			for i, it in ipairs(items) do
				miniCuerpo(opcion(i, it.nombre, campo), {[campo] = i}, V(1.6, 0.6, -9), mira, 25, function(c)
					local p = c:FindFirstChildOfClass(clase)
					table.insert(refrescos, function() if p and p.Parent then p.Color3 = R[d[colorCampo]] end end)
				end)
			end
		end}
	end
	local function equipo(campo, items, colorCampo, pos, mira, fov)
		return {celda = {125, 134}, color = {colorCampo, R}, rehacerAlColor = true, pintar = function()
			for i, it in ipairs(items) do miniCuerpo(opcion(i, it.nombre, campo), {[campo] = i}, pos, mira, fov) end
		end}
	end
	grupo[3] = razaDe().pelo and Personaje.PELOS[d.pelo].grupo or 1
	-- alto y ancho: siete barras que crecen; se pulsan o se arrastra por encima
	local function medidas(pie)
		for f, x in ipairs({{"ALTO", "alto", {"Muy bajo", "Bajo", "Algo bajo", "Medio", "Algo alto", "Alto", "Muy alto"}}, {"ANCHO", "ancho", {"Muy fino", "Fino", "Algo fino", "Medio", "Algo ancho", "Ancho", "Muy ancho"}}}) do
			local y = (f - 1) * 76
			local campo = x[2]
			letra(pie, x[1], 18, ORO, 0, y, 0.5, 26, TITULO)
			local v = letra(pie, "", 19, CREMA, 0, y, 1, 26, TITULO, Enum.TextXAlignment.Right)
			local caja2 = new("Frame", {Position = UDim2.fromOffset(0, y + 28), Size = UDim2.new(1, 0, 0, 42), BackgroundTransparency = 1}, pie)
			for i = 1, 7 do
				local b = new("TextButton", {Name = campo .. i, Position = UDim2.new((i - 1) / 7, 3, 0, 0), Size = UDim2.new(1 / 7, -6, 1, 0), BackgroundTransparency = 1, Text = ""}, caja2)
				local q = new("Frame", {AnchorPoint = Vector2.new(0, 1), Position = UDim2.fromScale(0, 1), Size = UDim2.new(1, 0, 0, 12 + i * 4), BorderSizePixel = 0, BackgroundColor3 = BLANCO}, b)
				borde(q, 6)
				local g = degradado(q, BLANCO, BLANCO)
				local s = filo(q, ORO, 2)
				local function poner()
					local n = d[campo]
					g.Color = i <= n and ColorSequence.new(rgb(255, 196, 84), rgb(198, 92, 26)) or ColorSequence.new(rgb(52, 54, 74), rgb(32, 33, 48))
					s.Transparency = i == n and 0 or 1
					v.Text = x[3][n]
				end
				poner()
				table.insert(refrescos, poner)
				b.Activated:Connect(function() cambiar(campo, i) end)
				b.MouseEnter:Connect(function() if UIS:IsMouseButtonPressed(Enum.UserInputType.MouseButton1) then cambiar(campo, i) end end)
			end
		end
		return 152
	end
	-- una pestaña por cada rasgo propio de la raza (antenas, cuernos, cola...)
	local function paginaRasgo(e)
		local cola, chapa = e.tab == "Cola", e.tab == "Módulos"
		return {celda = {125, 134}, color = e.color and {e.color, Personaje.COLOR_RASGO}, rehacerAlColor = true, detras = cola, cuerpo = cola or chapa, rasgo = true, pintar = function()
			for i, n in ipairs(e) do
				local pos = cola and V(5, 1, 9) or V(e.campo == "rasgo" and 4.4 or 3.6, 2.6, -8.6)
				if e.campo == "craneo" then pos = V(6.4, 3.4, -6.4) end
				miniCuerpo(opcion(i, n, e.campo), {[e.campo] = i}, pos, cola and V(0, -0.9, 0.6) or V(0, chapa and 1.2 or 1.95, 0.15), cola and 34 or (chapa and 30 or 25))
			end
		end}
	end
	local PASOS = {
		{"Raza", "ELIGE TU RAZA", "Cada una pelea distinto: mira su ficha", {{celda = {193, 146}, color = {"piel", function() return razaDe().piel end}, rehacerAlColor = true, pintar = function()
			for i, r in ipairs(Personaje.RAZAS) do
				miniCuerpo(opcion(i, r.nombre, "raza"), i == d.raza and {cabeza = 1, espalda = 1, cuerpo = 1} or {raza = i, piel = 1, cabeza = 1, espalda = 1, cuerpo = 1, rasgo = 1, craneo = 1, marca = 1, colorRasgo = 1, colorMarca = 1}, V(2.6, 2, -9), V(0, 1.6, 0), 27)
			end
		end}}},
		{"Cuerpo", "TU CUERPO", "Tipo, alto y ancho. Solo cambia el aspecto", {{celda = {125, 134}, pie = medidas, pintar = function()
			for i, it in ipairs(Personaje.CUERPOS) do
				miniCuerpo(opcion(i, it.nombre, "tipo"), {tipo = i, alto = 4, ancho = 4, espalda = 1}, V(3, 0.8, -12), V(0, 0.1, 0), 34)
			end
		end}}},
		{"Pelo", "TU PEINADO", "Míralo también transformado, a la derecha", {}, {}},
		{"Cara", "TU MIRADA", "La cara y el color de los ojos", {{celda = {193, 142}, color = {"colorOjos", Personaje.COLOR_OJOS}, pintar = function()
			for i, it in ipairs(Personaje.MIRADAS) do
				local _, iris = miniCabeza(opcion(i, it.nombre, "mirada"), nil, nil, i)
				table.insert(refrescos, function() iris.Color3 = Personaje.COLOR_OJOS[d.colorOjos]:Lerp(BLANCO, 0.12) end)
			end
		end}}},
		{"Ropa", "TU ROPA", "Combina la parte de arriba y el pantalón", {ropa("camisa", Personaje.CAMISAS, "colorCamisa", "Shirt", V(0, 0.15, 0)), ropa("pantalon", Personaje.PANTALONES, "colorPantalon", "Pants", V(0, -1.5, 0))}, {"Arriba", "Pantalón"}},
		{"Equipo", "TU EQUIPO", "Puedes llevar una cosa en cada zona a la vez", {
			equipo("cabeza", Personaje.CABEZA, "colorCabeza", V(3.4, 2.4, -9), V(0, 2, 0), 26),
			equipo("espalda", Personaje.ESPALDA, "colorEspalda", V(5, 2, 9), V(0, 0.1, 0), 36),
			equipo("cuerpo", Personaje.CUERPO, "colorCuerpo", V(2.6, 2, -9), V(0, 0.7, 0), 28),
			{celda = {125, 116}, pintar = function()
			for i in ipairs(Personaje.COLOR_AURA) do
				local b = opcion(i, NOMBRES_AURA[i], "colorAura")
				local c = i == 1 and Personaje.AURA[razaDe().id] or Personaje.COLOR_AURA[i]
				for k, z in ipairs({{66, 0.82}, {50, 0.6}, {34, 0}, {18, 0}}) do
					redondo(new("Frame", {AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0.5, -13), Size = UDim2.fromOffset(z[1], z[1]), BackgroundColor3 = k == 4 and c:Lerp(BLANCO, 0.75) or c, BackgroundTransparency = z[2], BorderSizePixel = 0, ZIndex = 1 + k}, b))
				end
			end
		end}}, {"Cabeza", "Espalda", "Cuerpo", "Aura"}},
		{"Listo", "TU GUERRERO", "Pulsa cualquier línea para cambiarla", {{celda = {396, 48}, pintar = function()
			local r = razaDe()
			local filas = {{"Raza", r.nombre, 1}, {"Cuerpo", Personaje.CUERPOS[d.tipo].nombre, 2}}
			if r.pelo then table.insert(filas, {"Peinado", Personaje.PELOS[d.pelo].nombre, 3, Personaje.PELOS[d.pelo].grupo}) end
			for k, e in ipairs(Personaje.EXTRAS[r.id] or {}) do table.insert(filas, {e.tab, e[d[e.campo]], 3, r.pelo and #Personaje.GRUPOS_PELO + k or k}) end
			for _, f in ipairs({{"Mirada", Personaje.MIRADAS[d.mirada].nombre, 4}, {"Arriba", Personaje.CAMISAS[d.camisa].nombre, 5, 1}, {"Pantalón", Personaje.PANTALONES[d.pantalon].nombre, 5, 2},
				{"En la cabeza", Personaje.CABEZA[d.cabeza].nombre, 6, 1}, {"En la espalda", Personaje.ESPALDA[d.espalda].nombre, 6, 2}, {"En el cuerpo", Personaje.CUERPO[d.cuerpo].nombre, 6, 3}, {"Aura", NOMBRES_AURA[d.colorAura], 6, 4}}) do table.insert(filas, f) end
			for i, f in ipairs(filas) do
				local b = tarjeta(lista, i, "", function() return false end, function() grupo[f[3]] = f[4] or grupo[f[3]] irA(f[3]) end)
				b.Texto:Destroy()
				b.Foco:Destroy()
				letra(b, f[1], 20, GRIS, 16, 0, 0.4, 48)
				letra(b, f[2] .. "   ›", 22, CREMA, 0, 0, 1, 48, TITULO, Enum.TextXAlignment.Right).Size = UDim2.new(1, -16, 1, 0)
			end
		end}}},
	}
	-- el paso 3 depende de la raza: peinados por grupos y, después, sus rasgos propios
	local PELOS = {}
	for g in ipairs(Personaje.GRUPOS_PELO) do
		PELOS[g] = {celda = {125, 134}, color = {"colorPelo", Personaje.COLOR_PELO}, pintar = function()
			for i, it in ipairs(Personaje.PELOS) do
				if it.grupo == g then
					local h = miniCabeza(opcion(i, it.nombre, "pelo"), it, Personaje.COLOR_PELO[d.colorPelo])
					if h then table.insert(refrescos, function() h.Color = Personaje.COLOR_PELO[d.colorPelo] end) end
				end
			end
		end}
	end
	local function prepararPaso3()
		local P, r = PASOS[3], razaDe()
		P[1], P[2], P[3] = r.pelo and "Pelo" or "Cabeza", r.pelo and "TU PEINADO" or "TU CABEZA", r.pelo and "Míralo también transformado, a la derecha" or "Lo que hace única a tu raza"
		P[4], P[5] = {}, {}
		if r.pelo then for g, n in ipairs(Personaje.GRUPOS_PELO) do table.insert(P[4], PELOS[g]) table.insert(P[5], n) end end
		for _, e in ipairs(Personaje.EXTRAS[r.id] or {}) do table.insert(P[4], paginaRasgo(e)) table.insert(P[5], e.tab) end
	end

	local bolas = {}
	local visto = {true}
	local actual -- la página abierta
	local atras, atrasTxt, siguiente, bSig, aviso
	function pintar(quieto)
		turno += 1
		table.clear(refrescos)
		prepararPaso3()
		bolas[3].texto.Text = PASOS[3][1]
		local P = PASOS[paso]
		local g = math.clamp(grupo[paso] or 1, 1, #P[4])
		local pag = P[4][g]
		grupo[paso] = g
		actual = pag
		numero.Text, titulo.Text, pistaTxt.Text = "PASO " .. paso .. " DE 7", P[2], P[3]
		local antes = lista.CanvasPosition
		for _, c in ipairs({lista, subs, pie}) do for _, o in ipairs(c:GetChildren()) do if o:IsA("GuiObject") then o:Destroy() end end end
		-- pestañas de la página
		if not quieto then -- de espaldas para ver capas y espadas; de frente en lo demás
			local meta = (paso == 6 and g == 2 or pag.detras) and math.pi + 0.45 or 0.35
			giro = meta + math.floor((giro - meta) / (2 * math.pi) + 0.5) * 2 * math.pi
		end
		local conSubs = P[5] ~= nil and #P[5] > 1
		subs.Visible = conSubs
		if conSubs then
			for i, n in ipairs(P[5]) do
				local on = i == g
				local b = new("TextButton", {Name = "Sub" .. i, LayoutOrder = i, Size = UDim2.new(0, 60, 1, 0), BackgroundColor3 = on and rgb(204, 124, 30) or rgb(40, 42, 58), Text = n, FontFace = TITULO, TextSize = #P[5] > 4 and 17 or 20, TextColor3 = on and BLANCO or GRIS, BorderSizePixel = 0}, subs)
				borde(b, 9)
				b.Activated:Connect(function()
					if g == i then return end
					grupo[paso] = i
					sonar("pagina")
					pintar()
				end)
			end
		end
		-- colores, siempre a la vista debajo
		local altoPie = 0
		if pag.pie then
			altoPie = pag.pie(pie)
		elseif pag.color then
			local campo, cols = pag.color[1], pag.color[2]
			if type(cols) == "function" then cols = cols() end
			altoPie = 34 + math.ceil(#cols / 8) * 48
			letra(pie, paso == 1 and "COLOR DE PIEL" or "COLOR", 18, ORO, 0, 0, 1, 26, TITULO)
			local f = new("Frame", {Position = UDim2.fromOffset(2, 30), Size = UDim2.new(1, 0, 1, -30), BackgroundTransparency = 1}, pie)
			new("UIGridLayout", {CellSize = UDim2.fromOffset(41, 41), CellPadding = UDim2.fromOffset(10, 7), SortOrder = Enum.SortOrder.LayoutOrder}, f)
			for i, c in ipairs(cols) do
				local b = new("TextButton", {Name = "Color" .. i, LayoutOrder = i, BackgroundColor3 = c or Personaje.colorNatural(d, campo), Text = c and "" or "RAZA", FontFace = TITULO, TextSize = 13, TextColor3 = BLANCO, TextStrokeTransparency = 0.4, BorderSizePixel = 0}, f)
				redondo(b)
				local s = filo(b, ORO, 1)
				local function poner() local on = d[campo] == i s.Color, s.Thickness = on and ORO or rgb(16, 16, 24), on and 4 or 1.5 end
				poner()
				table.insert(refrescos, poner)
				b.Activated:Connect(function()
					cambiar(campo, i)
					if pag.rehacerAlColor then pintar(true) end
				end)
			end
		end
		pie.Size = UDim2.new(1, -28, 0, altoPie)
		local y = conSubs and 62 or 10
		lista.Position, lista.Size = UDim2.fromOffset(0, y), UDim2.new(1, -6, 1, -y - altoPie - (altoPie > 0 and 20 or 8))
		rejilla.CellSize = UDim2.fromOffset(pag.celda[1], pag.celda[2])
		lista.CanvasPosition = quieto and antes or Vector2.zero
		pag.pintar()
		-- derecha
		ficha.Visible = paso == 1 or paso == 7
		transf.Visible = paso == 3 and razaDe().pelo and not pag.rasgo
		if transf.Visible then
			verFormas()
			local pelo, color = d.pelo, d.colorPelo
			table.insert(refrescos, function()
				if d.pelo ~= pelo or d.colorPelo ~= color then pelo, color = d.pelo, d.colorPelo verFormas() end
			end)
		end
		-- pasos y botones
		for i, b in ipairs(bolas) do
			local on = i == paso
			tw(b.bola, 0.25, {Size = UDim2.fromOffset(on and 60 or 42, on and 60 or 42)}, Enum.EasingStyle.Back)
			b.velo.BackgroundTransparency = (on or visto[i]) and 1 or 0.45
			b.texto.TextColor3 = on and ORO or (visto[i] and CREMA or rgb(206, 206, 216))
			b.halo.Transparency = on and 0.2 or 1
		end
		tw(avance, 0.3, {Size = UDim2.fromOffset((paso - 1) * 88, 4)})
		atras.Visible = paso > 1 or desdeMenu == true
		atrasTxt.Text = paso > 1 and "‹  ATRÁS" or "‹  MENÚ"
		siguiente.Text = paso == 7 and "¡EMPEZAR!" or "SIGUIENTE  ›"
		pintarAura()
		if UIS.PreferredInput == Enum.PreferredInput.Gamepad then GuiService.SelectedObject = lista:FindFirstChildWhichIsA("TextButton", true) or bSig end
	end
	local enviando = false
	function irA(p)
		p = math.clamp(p, 1, 7)
		if p == paso or enviando then return end
		paso = p
		visto[p] = true
		if p ~= 3 and forma.id then forma = FORMAS[1] vestir() end
		sonar("pagina")
		if p == 7 then estallar(true) posar(3, false) end
		pintar()
	end
	for i, p in ipairs(PASOS) do
		local b = new("TextButton", {Name = "Paso" .. i, Position = UDim2.fromOffset((i - 1) * 88, 0), Size = UDim2.fromOffset(88, 90), BackgroundTransparency = 1, Text = ""}, barra)
		local bola = new("Frame", {AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(44, 31), Size = UDim2.fromOffset(42, 42), BackgroundTransparency = 1}, b)
		local cristal = esfera(bola, i, 2)
		local velo = new("Frame", {Size = UDim2.fromScale(1, 1), BackgroundColor3 = rgb(16, 14, 24), BorderSizePixel = 0, ZIndex = 6}, bola)
		redondo(velo)
		bolas[i] = {bola = bola, velo = velo, halo = filo(cristal, rgb(255, 224, 150), 3, 1), texto = letra(b, p[1], 20, GRIS, 0, 63, 1, 24, TITULO, Enum.TextXAlignment.Center)}
		bolas[i].texto.TextStrokeTransparency = 0.45 -- se lee también sobre el fuego
		b.Activated:Connect(function() irA(i) end)
	end

	-- ═════ Botones de abajo ═════
	local abajo = new("Frame", {AnchorPoint = Vector2.new(1, 1), Position = UDim2.new(1, -24, 1, -14), Size = UDim2.fromOffset(716, 60), BackgroundTransparency = 1}, lienzo)
	new("UIListLayout", {FillDirection = Enum.FillDirection.Horizontal, HorizontalAlignment = Enum.HorizontalAlignment.Right, VerticalAlignment = Enum.VerticalAlignment.Center, Padding = UDim.new(0, 10), SortOrder = Enum.SortOrder.LayoutOrder}, abajo)
	local function boton(orden, txt, ancho, a, b, tam)
		local o = new("TextButton", {Name = "Boton" .. orden, LayoutOrder = orden, Size = UDim2.fromOffset(ancho, orden == 4 and 60 or 50), BackgroundColor3 = BLANCO, Text = "", BorderSizePixel = 0}, abajo)
		borde(o, 12)
		degradado(o, a, b)
		filo(o, ORO, 1.6, orden == 4 and 0 or 0.45)
		-- el texto va aparte: el degradado del botón también lo teñiría
		return o, new("TextLabel", {Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Text = txt, FontFace = TITULO, TextSize = tam, TextColor3 = CREMA}, o)
	end
	local OSC1, OSC2 = rgb(56, 58, 80), rgb(28, 29, 43)
	atras, atrasTxt = boton(1, "‹  ATRÁS", 122, OSC1, OSC2, 21)
	local azar = boton(2, "AL AZAR", 122, OSC1, OSC2, 21)
	local bPose = boton(3, "POSE", 98, OSC1, OSC2, 21)
	bSig, siguiente = boton(4, "", 232, rgb(240, 120, 34), rgb(168, 42, 20), 29)
	aviso = new("TextLabel", {AnchorPoint = Vector2.new(1, 1), Position = UDim2.new(1, -26, 1, -80), Size = UDim2.fromOffset(420, 24), BackgroundTransparency = 1, Text = "", FontFace = TEXTO, TextSize = 19, TextColor3 = rgb(255, 160, 130), TextXAlignment = Enum.TextXAlignment.Right}, lienzo)
	verRaza()
	pintar()
	azar.Activated:Connect(function()
		if enviando then return end
		d = Personaje.alAzar()
		grupo[3] = razaDe().pelo and Personaje.PELOS[d.pelo].grupo or 1
		vestir()
		sonar("raza")
		estallar(false)
		verRaza()
		pintar()
	end)
	bPose.Activated:Connect(function()
		local i = pose % #POSES + 1
		posar(i, i == 1 or i == 5)
	end)

	-- ═════ Cámara y giro ═════
	local arrastra, antes = nil, 0
	local con1 = UIS.InputBegan:Connect(function(i, usado)
		if i.KeyCode == Enum.KeyCode.ButtonR1 then irA(paso + 1) return end
		if i.KeyCode == Enum.KeyCode.ButtonL1 then irA(paso - 1) return end
		if not usado and (i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch) then arrastra, antes = i, i.Position.X end
	end)
	local con2 = UIS.InputChanged:Connect(function(i)
		if arrastra and (i == arrastra or i.UserInputType == Enum.UserInputType.MouseMovement) then giro += (i.Position.X - antes) * 0.012 antes = i.Position.X end
	end)
	local con3 = UIS.InputEnded:Connect(function(i) if i == arrastra or i.UserInputType == Enum.UserInputType.MouseButton1 then arrastra = nil end end)
	local foco, dist, lado, lejos, t0 = 3.4, 24, 0, 0, os.clock() -- la cámara llega desde lejos
	local con4 = UIS.InputChanged:Connect(function(i, usado)
		if not usado and i.UserInputType == Enum.UserInputType.MouseWheel then lejos = math.clamp(lejos - i.Position.Z * 0.6, -3, 3) end
	end)
	RunService:BindToRenderStep("CreadorPersonaje", Enum.RenderPriority.Camera.Value + 5, function(dt)
		cam = workspace.CurrentCamera
		-- de cuerpo entero la cámara se aleja con los altos; en pelo y cara sigue a la cabeza
		local entero = not (paso == 3 or paso == 4) or actual and actual.cuerpo
		local talla = math.clamp(altoCab / 4.5, 0.85, 1.35)
		local movil = cam.ViewportSize.Y < 500 -- ahí las bolas de los pasos caen sobre la cabeza: más lejos y más abajo
		local cerca = entero and (movil and 14.2 or 12.2) * (0.35 + 0.65 * talla) or (paso == 3 and 8.6 or 6.6)
		local mira = entero and (movil and 3.75 or 3.1) * talla or altoCab + (paso == 3 and 0.55 or 0.05)
		local k = 1 - math.exp(-(os.clock() - t0 < 1.6 and 2.6 or 6) * dt)
		foco += (mira - foco) * k
		dist += (cerca + lejos - dist) * k
		giroVer += (giro - giroVer) * (1 - math.exp(-12 * dt))
		local v = cam.ViewportSize
		-- el guerrero queda en el centro del hueco entre el panel y la ficha
		local hueco = (458 - (transf.Visible and 316 or (ficha.Visible and 354 or 0))) / 2 * escala.Scale / v.Y
		lado += (hueco - lado) * k
		cam.CameraType, cam.FieldOfView = Enum.CameraType.Scriptable, 45
		local corre = lado * 2 * dist * math.tan(math.rad(22.5))
		cam.CFrame = CFrame.lookAt((BASE * CFrame.new(corre, foco + 0.35, -dist)).Position, (BASE * CFrame.new(corre, foco, 0)).Position)
		cam.Focus = BASE
		m:PivotTo(BASE * CFrame.new(0, 0.18 + alto, 0) * CFA(0, giroVer, 0))
		escenario.mover(dist)
	end)

	-- ═════ Terminar ═════
	local function cerrar()
		local tapa = new("Frame", {Size = UDim2.fromScale(1, 1), BackgroundColor3 = rgb(255, 246, 222), BackgroundTransparency = 1, BorderSizePixel = 0, ZIndex = 50},
			new("ScreenGui", {Name = "CreadorDestello", DisplayOrder = 60, ScreenInsets = Enum.ScreenInsets.None, ResetOnSpawn = false}, nil))
		nuevas:Disconnect()
		tapa.Parent.Parent = player.PlayerGui
		tw(tapa, 0.3, {BackgroundTransparency = 0})
		task.wait(0.32)
		RunService:UnbindFromRenderStep("CreadorPersonaje")
		for _, c in ipairs({con1, con2, con3, con4}) do c:Disconnect() end
		turno += 1
		GuiService.SelectedObject = nil
		gui:Destroy() sombra:Destroy() escenario.cerrar() molde:Destroy()
		for g in pairs(apagadas) do if g.Parent then g.Enabled = true end end
		GuiService.TouchControlsEnabled = tactil
		cam.FieldOfView, cam.CameraType = 70, Enum.CameraType.Custom
		local h = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
		if h then cam.CameraSubject = h end
		local r = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
		if r then r.Anchored = false end
		tw(tapa, 0.7, {BackgroundTransparency = 1})
		task.delay(0.8, function() tapa.Parent:Destroy() end)
		abierto = false
	end
	local function falla(t)
		siguiente.Text, aviso.Text, enviando = "¡EMPEZAR!", t, false
	end
	atras.Activated:Connect(function()
		if paso > 1 then irA(paso - 1) return end
		if enviando then return end
		enviando = true
		local ok, bien, info = pcall(function() return remotes.MenuAccion:InvokeServer("volver") end)
		if not (ok and bien) then enviando = false aviso.Text = "No se pudo volver. Inténtalo otra vez." return end
		cerrar()
		remotes.IrMenu:Fire(info)
	end)
	fallo = function() falla("No se pudo entrar. Inténtalo otra vez.") end
	bSig.Activated:Connect(function()
		if enviando then return end
		if paso < 7 then irA(paso + 1) return end
		enviando = true
		siguiente.Text, aviso.Text = "GUARDANDO…", ""
		sonar("final")
		estallar(true)
		posar(3, false)
		local ok, bien, msg, info = pcall(function() return remotes.Guardar:InvokeServer(d) end)
		if ok and bien and msg == "viaje" then siguiente.Text = "ENTRANDO…" return end
		if ok and bien then
			cerrar()
			if msg == "menu" then remotes.IrMenu:Fire(info) end
			return
		end
		falla((ok and msg) or "Algo falló. Inténtalo otra vez.")
	end)
end
remotes:WaitForChild("Abrir").OnClientEvent:Connect(function(que, previos)
	if que == "fallo" then
		if fallo then fallo() end
	else
		abrir(previos)
	end
end)
local irCreador = remotes:FindFirstChild("IrCreador") -- solo existe en el lugar del juego
if irCreador then irCreador.Event:Connect(function(previos) abrir(previos, true) end) end
