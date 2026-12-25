--[[
CreadorPersonaje (LocalScript): la pantalla para crear tu guerrero. Se abre cuando lo pide el servidor.
Siete pasos, uno por esfera: Raza, Pelo, Cara, Ropa, Equipo, Aura y Listo. Para añadir opciones basta con Personaje.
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
local remotes = RS:WaitForChild("PersonajeRemotes")

local FONDO = "rbxassetid://74259913304133"
local LLAMAS = "rbxassetid://100742153418449"
local TITULO = Font.new("rbxasset://fonts/families/Oswald.json", Enum.FontWeight.Bold)
local TEXTO = Font.new("rbxasset://fonts/families/TitilliumWeb.json", Enum.FontWeight.SemiBold)
local rgb, V, CFA = Color3.fromRGB, Vector3.new, CFrame.Angles
local ORO, CREMA, GRIS, BLANCO, NEGRO = rgb(255, 196, 84), rgb(244, 238, 226), rgb(168, 170, 184), Color3.new(1, 1, 1), Color3.new()
local BASE = CFrame.new(0, 3000, 0)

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
local function NS(...)
	local a, t = {...}, {}
	for i = 1, #a, 2 do t[#t + 1] = NumberSequenceKeypoint.new(a[i], a[i + 1]) end
	return NumberSequence.new(t)
end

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
	-- luz propia, igual en los dos lugares; al cerrar se devuelve la del mapa
	local Lighting = game:GetService("Lighting")
	local luzMapa = {Brightness = Lighting.Brightness, ExposureCompensation = Lighting.ExposureCompensation}
	Lighting.Brightness, Lighting.ExposureCompensation = 1.2, -0.35
	local esc = new("Folder", {Name = "EscenarioCreador"}, workspace)
	local function pieza(s, cf, col, mat, forma2)
		local p = new("Part", {Anchored = true, CanCollide = false, Size = s, CFrame = BASE * cf, Color = col, Material = mat, TopSurface = 0, BottomSurface = 0}, nil)
		if forma2 then p.Shape = forma2 end
		p.Parent = esc
		return p
	end
	local CIL, PIE, LISO = Enum.PartType.Cylinder, CFA(0, 0, math.pi / 2), Enum.Material.SmoothPlastic
	pieza(V(1, 15, 15), CFrame.new(0, -0.5, 0) * PIE, rgb(92, 88, 84), Enum.Material.Slate, CIL)
	pieza(V(1, 13.4, 13.4), CFrame.new(0, -0.42, 0) * PIE, rgb(150, 112, 60), Enum.Material.Metal, CIL)
	pieza(V(1, 13, 13), CFrame.new(0, -0.38, 0) * PIE, rgb(70, 68, 70), Enum.Material.Slate, CIL)
	pieza(V(1, 7.7, 7.7), CFrame.new(0, -0.32, 0) * PIE, rgb(56, 54, 58), Enum.Material.Slate, CIL)
	for _, l in ipairs({{V(-6, 7, -9), rgb(255, 230, 204), 0.26}, {V(8, 5, -6), rgb(150, 180, 255), 0.16}, {V(0, 7, 8), rgb(255, 170, 96), 0.55}}) do
		local p = pieza(V(0.2, 0.2, 0.2), CFrame.new(l[1]), NEGRO, LISO)
		p.Transparency = 1
		new("PointLight", {Color = l[2], Brightness = l[3], Range = 22}, p)
	end
	local contras = {} -- contraluz del color del aura: recorta la silueta y da forma al pelo oscuro
	for i, x in ipairs({-5, 5}) do
		local p = pieza(V(0.2, 0.2, 0.2), CFrame.lookAt(V(x, 6, 5.5), V(0, 4, 0)), NEGRO, LISO)
		p.Transparency = 1
		contras[i] = new("SpotLight", {Range = 20, Angle = 60, Brightness = 0.8, Face = Enum.NormalId.Front}, p)
	end
	local telon = pieza(V(10, 10, 0.1), CFrame.new(0, 0, 60), NEGRO, LISO)
	telon.CastShadow = false
	local sg = new("SurfaceGui", {Face = Enum.NormalId.Front, SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud, PixelsPerStud = 12, LightInfluence = 0, Brightness = 0.85, Adornee = telon, ResetOnSpawn = false}, player:WaitForChild("PlayerGui"))
	new("ImageLabel", {Size = UDim2.fromScale(1, 1), Image = FONDO, ScaleType = Enum.ScaleType.Crop, BackgroundColor3 = rgb(40, 24, 22)}, sg)

	local anillo = pieza(V(1, 8.5, 8.5), CFrame.new(0, -0.365, 0) * PIE, ORO, Enum.Material.Neon, CIL)
	local suelo = pieza(V(6, 0.2, 6), CFrame.new(0, 0.3, 0), NEGRO, LISO)
	suelo.Transparency = 1
	local luzAura = new("PointLight", {Brightness = 0.55, Range = 12}, suelo)
	local chispas = new("ParticleEmitter", {Texture = "rbxasset://textures/particles/sparkles_main.dds", Rate = 16, Lifetime = NumberRange.new(2, 3.5), Speed = NumberRange.new(1.2, 3), SpreadAngle = Vector2.new(8, 8), EmissionDirection = Enum.NormalId.Top,
		Size = NS(0, 0, 0.3, 0.22, 1, 0), LightEmission = 1, LightInfluence = 0}, suelo)
	local tras = pieza(V(2.6, 0.4, 0.6), CFrame.new(0, 1, 1.4), NEGRO, LISO) -- el aura arde detrás, para no tapar al guerrero
	tras.Transparency = 1
	local llama = new("ParticleEmitter", {Texture = LLAMAS, FlipbookLayout = Enum.ParticleFlipbookLayout.Grid2x2, FlipbookMode = Enum.ParticleFlipbookMode.Random, Orientation = Enum.ParticleOrientation.VelocityParallel, Rotation = NumberRange.new(-90),
		EmissionDirection = Enum.NormalId.Top, Lifetime = NumberRange.new(0.5, 0.85), Speed = NumberRange.new(6, 11), SpreadAngle = Vector2.new(7, 3), Acceleration = V(0, 5, 0), Drag = 0.6, Rate = 0,
		Size = NS(0, 3.4, 0.4, 6, 1, 1), Transparency = NS(0, 1, 0.15, 0.6, 0.6, 0.75, 1, 1), LightEmission = 0.4, LightInfluence = 0}, tras)
	local rocas = {}
	for i = 1, 9 do
		local t = 0.5 + (i * 37 % 10) / 9
		local r = pieza(V(t * 1.3, t, t * 1.1), CFrame.new(), rgb(96, 78, 70), Enum.Material.Rock)
		new("SpecialMesh", {MeshType = Enum.MeshType.FileMesh, MeshId = "rbxassetid://1290033", Scale = V(t, t * 0.8, t) * 0.55}, r)
		rocas[i] = {r, i / 9 * math.pi * 2, 7.5 + (i % 3) * 1.6, 0.6 + (i * 5 % 7) * 0.7}
	end
	local paso = 1
	local function pintarAura()
		local c = colorAura()
		anillo.Color, luzAura.Color, chispas.Color, llama.Color = c, c, ColorSequence.new(c), ColorSequence.new(c:Lerp(BLANCO, 0.25), c)
		for _, l in ipairs(contras) do l.Color = c:Lerp(BLANCO, 0.35) end
		llama.Rate = forma.id and 13 or (paso >= 6 and 9 or 0)
	end
	local function estallar(fuerte)
		pintarAura()
		llama:Emit(fuerte and 16 or 7)
		chispas:Emit(30)
		luzAura.Brightness = 3.5
		tw(luzAura, 0.9, {Brightness = 0.55})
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
	local alto = r6 and 3 or hum.HipHeight + m.HumanoidRootPart.Size.Y / 2
	local giro, giroVer = 0.35, 0.35
	-- viste el muñeco y, si hay una transformación elegida, le cambia el pelo
	local function vestir()
		local viejo = m:FindFirstChild("PeloForma")
		if viejo then viejo:Destroy() end
		Personaje.vestir(m, d)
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
	for _, l in ipairs({{0, 0, 0.45, 1, 0, 0.15}, {0.68, 0, 0.32, 1, 180, 0.35}, {0, 0, 1, 0.22, 90, 0.35}, {0, 0.8, 1, 0.2, 270, 0.35}}) do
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

	local izq = new("Frame", {Position = UDim2.fromOffset(22, 0), Size = UDim2.new(0, 436, 1, -14), BackgroundTransparency = 1}, lienzo)
	local numero = letra(izq, "", 20, ORO, 2, 2, 1, 26, TITULO)
	local titulo = letra(izq, "", 44, CREMA, 0, 26, 1, 52, TITULO)
	local pistaTxt = letra(izq, "", 20, GRIS, 2, 78, 1, 26)
	local caja = panel({Position = UDim2.fromOffset(0, 114), Size = UDim2.new(1, 0, 1, -114)}, izq)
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
		nombre.Text, frase.Text, nombre.TextColor3, filoFicha.Color = r.nombre:upper(), r.frase, col, col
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
		local t = new("TextLabel", {Name = "Texto", AnchorPoint = Vector2.new(0, 1), Position = UDim2.fromScale(0, 1), Size = UDim2.new(1, 0, 0, 32), BackgroundTransparency = 1, Text = texto, FontFace = TITULO, TextSize = 19, TextColor3 = CREMA, ZIndex = 3}, b)
		local on
		local function poner()
			on = elegida()
			g.Color = on and ColorSequence.new(rgb(196, 118, 28), rgb(82, 36, 14)) or ColorSequence.new(AZUL1, AZUL2)
			f.Color, f.Thickness, t.TextColor3 = on and ORO or GRIS2, on and 3 or 1.5, on and BLANCO or CREMA
		end
		poner()
		local function encima(si) if not on then f.Color = si and rgb(196, 168, 118) or GRIS2 end end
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
		local familia = Personaje.FORMAS_PELO[base.familia or "heroe"]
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
			miniCabeza(b, base.malla and (f.id and familia[f.id] or base) or nil, f.pelo or Personaje.COLOR_PELO[d.colorPelo])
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
	local grupo = {[2] = Personaje.PELOS[d.pelo].grupo}
	local PASOS = {
		{"Raza", "ELIGE TU RAZA", "Cada una pelea distinto: mira su ficha", {{celda = {193, 146}, color = {"piel", function() return razaDe().piel end}, rehacerAlColor = true, pintar = function()
			for i, r in ipairs(Personaje.RAZAS) do
				miniCuerpo(opcion(i, r.nombre, "raza"), {raza = i, piel = i == d.raza and d.piel or 1, cabeza = 1, espalda = 1, cuerpo = 1}, V(2.6, 2, -9), V(0, 1.6, 0), 27)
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
			equipo("cuerpo", Personaje.CUERPO, "colorCuerpo", V(2.6, 2, -9), V(0, 0.7, 0), 28)}, {"Cabeza", "Espalda", "Cuerpo"}},
		{"Aura", "TU AURA", "El color de tu ki cuando lo cargas", {{celda = {125, 116}, pintar = function()
			for i in ipairs(Personaje.COLOR_AURA) do
				local b = opcion(i, NOMBRES_AURA[i], "colorAura")
				local c = i == 1 and Personaje.AURA[razaDe().id] or Personaje.COLOR_AURA[i]
				for k, z in ipairs({{66, 0.82}, {50, 0.6}, {34, 0}, {18, 0}}) do
					redondo(new("Frame", {AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0.5, -13), Size = UDim2.fromOffset(z[1], z[1]), BackgroundColor3 = k == 4 and c:Lerp(BLANCO, 0.75) or c, BackgroundTransparency = z[2], BorderSizePixel = 0, ZIndex = 1 + k}, b))
				end
			end
		end}}},
		{"Listo", "TU GUERRERO", "Pulsa cualquier línea para cambiarla", {{celda = {396, 48}, pintar = function()
			local r = razaDe()
			local filas = {{"Raza", r.nombre, 1}, {"Peinado", r.pelo and Personaje.PELOS[d.pelo].nombre or "Sin pelo", 2}, {"Mirada", Personaje.MIRADAS[d.mirada].nombre, 3}, {"Arriba", Personaje.CAMISAS[d.camisa].nombre, 4, 1}, {"Pantalón", Personaje.PANTALONES[d.pantalon].nombre, 4, 2},
				{"Cabeza", Personaje.CABEZA[d.cabeza].nombre, 5, 1}, {"Espalda", Personaje.ESPALDA[d.espalda].nombre, 5, 2}, {"Cuerpo", Personaje.CUERPO[d.cuerpo].nombre, 5, 3}, {"Aura", NOMBRES_AURA[d.colorAura], 6}}
			for i, f in ipairs(filas) do
				local b = tarjeta(lista, i, "", function() return false end, function() grupo[f[3]] = f[4] or grupo[f[3]] irA(f[3]) end)
				b.Texto:Destroy()
				letra(b, f[1], 20, GRIS, 16, 0, 0.4, 48)
				letra(b, f[2] .. "   ›", 22, CREMA, 0, 0, 1, 48, TITULO, Enum.TextXAlignment.Right).Size = UDim2.new(1, -16, 1, 0)
			end
		end}}},
	}
	for g, n in ipairs(Personaje.GRUPOS_PELO) do -- el pelo tiene una pestaña por grupo
		PASOS[2][5][g] = n
		PASOS[2][4][g] = {celda = {125, 134}, color = {"colorPelo", Personaje.COLOR_PELO}, pintar = function()
			for i, it in ipairs(Personaje.PELOS) do
				if it.grupo == g then
					local h = miniCabeza(opcion(i, it.nombre, "pelo"), it, Personaje.COLOR_PELO[d.colorPelo])
					if h then table.insert(refrescos, function() h.Color = Personaje.COLOR_PELO[d.colorPelo] end) end
				end
			end
		end}
	end

	local bolas = {}
	local visto = {true}
	local atras, atrasTxt, siguiente, bSig, aviso
	function pintar(quieto)
		turno += 1
		table.clear(refrescos)
		local P = PASOS[paso]
		local g = math.clamp(grupo[paso] or 1, 1, #P[4])
		local pag = P[4][g]
		local sinPelo = paso == 2 and not razaDe().pelo
		numero.Text, titulo.Text, pistaTxt.Text = "PASO " .. paso .. " DE 7", P[2], P[3]
		local antes = lista.CanvasPosition
		for _, c in ipairs({lista, subs, pie}) do for _, o in ipairs(c:GetChildren()) do if o:IsA("GuiObject") then o:Destroy() end end end
		-- pestañas de la página
		if not quieto then -- de espaldas para ver capas y espadas; de frente en lo demás
			local meta = paso == 5 and g == 2 and math.pi + 0.45 or 0.35
			giro = meta + math.floor((giro - meta) / (2 * math.pi) + 0.5) * 2 * math.pi
		end
		local conSubs = P[5] ~= nil and not sinPelo
		subs.Visible = conSubs
		if conSubs then
			for i, n in ipairs(P[5]) do
				local on = i == g
				local b = new("TextButton", {Name = "Sub" .. i, LayoutOrder = i, Size = UDim2.new(0, 60, 1, 0), BackgroundColor3 = on and rgb(204, 124, 30) or rgb(40, 42, 58), Text = n, FontFace = TITULO, TextSize = 20, TextColor3 = on and BLANCO or GRIS, BorderSizePixel = 0}, subs)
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
		if pag.color and not sinPelo then
			local campo, cols = pag.color[1], pag.color[2]
			if type(cols) == "function" then cols = cols() end
			altoPie = 34 + math.ceil(#cols / 8) * 48
			letra(pie, paso == 1 and "COLOR DE PIEL" or "COLOR", 18, ORO, 0, 0, 1, 26, TITULO)
			local f = new("Frame", {Position = UDim2.fromOffset(2, 30), Size = UDim2.new(1, 0, 1, -30), BackgroundTransparency = 1}, pie)
			new("UIGridLayout", {CellSize = UDim2.fromOffset(41, 41), CellPadding = UDim2.fromOffset(10, 7), SortOrder = Enum.SortOrder.LayoutOrder}, f)
			for i, c in ipairs(cols) do
				local b = new("TextButton", {Name = "Color" .. i, LayoutOrder = i, BackgroundColor3 = c, Text = "", BorderSizePixel = 0}, f)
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
		if sinPelo then
			rejilla.CellSize = UDim2.fromOffset(390, 90)
			letra(lista, "Los guerreros de esta raza no tienen pelo. Sigue con el siguiente paso.", 21, CREMA, 0, 0, 1, 90)
		else
			pag.pintar()
		end
		-- derecha
		ficha.Visible = paso == 1 or paso == 7
		transf.Visible = (paso == 2 or paso == 6) and razaDe().pelo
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
			b.texto.TextColor3 = on and ORO or (visto[i] and CREMA or GRIS)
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
		if p ~= 2 and p ~= 6 and forma.id then forma = FORMAS[1] vestir() end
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
		bolas[i] = {bola = bola, velo = velo, halo = filo(cristal, rgb(255, 224, 150), 3, 1), texto = letra(b, p[1], 19, GRIS, 0, 63, 1, 24, TITULO, Enum.TextXAlignment.Center)}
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
		grupo[2] = Personaje.PELOS[d.pelo].grupo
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
		local cerca = paso == 2 and 8.6 or (paso == 3 and 6.6 or 12.2)
		local mira = paso == 2 and 5.05 or (paso == 3 and 4.55 or 3.1)
		local k = 1 - math.exp(-(os.clock() - t0 < 1.6 and 2.6 or 6) * dt)
		foco += (mira - foco) * k
		dist += (cerca + lejos - dist) * k
		for i, r in ipairs(rocas) do
			local g = r[2] + (os.clock() - t0) * 0.09
			r[1].CFrame = BASE * CFrame.new(math.cos(g) * r[3], r[4] + math.sin(os.clock() * 0.7 + i) * 0.35, math.abs(math.sin(g)) * r[3] * 0.9 + 1) * CFA(g * 2, g * 3 + i, i)
		end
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
		local h = 2 * 70 * math.tan(math.rad(22.5)) * 1.06
		telon.Size = V(h * v.X / v.Y, h, 0.1)
		telon.CFrame = cam.CFrame * CFrame.new(0, 0, -70) * CFA(0, math.pi, 0)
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
		gui:Destroy() sombra:Destroy() sg:Destroy() esc:Destroy() molde:Destroy()
		for g in pairs(apagadas) do if g.Parent then g.Enabled = true end end
		GuiService.TouchControlsEnabled = tactil
		cam.FieldOfView, cam.CameraType = 70, Enum.CameraType.Custom
		for k, v in pairs(luzMapa) do Lighting[k] = v end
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
