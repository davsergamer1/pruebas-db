--[[
CreadorPersonaje (LocalScript): la pantalla para crear tu guerrero. Se abre cuando lo pide el servidor.
El muñeco es una copia local: los cambios se ven al momento y solo se envían al pulsar EMPEZAR.
]]
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local UIS = game:GetService("UserInputService")
local GuiService = game:GetService("GuiService")
local RS = game:GetService("ReplicatedStorage")
local player = Players.LocalPlayer
local Personaje = require(RS:WaitForChild("Personaje"))
local Razas = require(RS:WaitForChild("RazasStats"))
local remotes = RS:WaitForChild("PersonajeRemotes")
local SoundService = game:GetService("SoundService")

local FONDO = "rbxassetid://74259913304133"
local TITULO = Font.new("rbxasset://fonts/families/Oswald.json", Enum.FontWeight.Bold)
local TEXTO = Font.new("rbxasset://fonts/families/TitilliumWeb.json", Enum.FontWeight.SemiBold)
local ORO, CREMA, PANEL = Color3.fromRGB(226, 178, 84), Color3.fromRGB(240, 234, 220), Color3.fromRGB(16, 17, 23)
local BASE = CFrame.new(0, 3000, 0)

local function new(c, p, padre)
	local o = Instance.new(c)
	for k, v in pairs(p) do o[k] = v end
	o.Parent = padre
	return o
end
local function borde(o, r) new("UICorner", {CornerRadius = UDim.new(0, r)}, o) end
local function tw(o, t, g) TweenService:Create(o, TweenInfo.new(t, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), g):Play() end

local SONIDOS = {tocar = {"switch.wav", 0.22, 1.2}, pagina = {"swoosh.wav", 0.3, 1}, raza = {"swordlunge.wav", 0.35, 0.7}, final = {"impact_explosion_03.mp3", 0.3, 1.1}}
local function sonar(n)
	local d = SONIDOS[n]
	local o = SoundService:FindFirstChild("Creador_" .. n) or new("Sound", {Name = "Creador_" .. n, SoundId = "rbxasset://sounds/" .. d[1], Volume = d[2], PlaybackSpeed = d[3]}, SoundService)
	o:Play()
end

-- pantalla mientras se viaja de un lugar al otro
task.spawn(function()
	local g = new("ScreenGui", {Name = "Viaje", ScreenInsets = Enum.ScreenInsets.None, DisplayOrder = 10000}, nil)
	new("ImageLabel", {Size = UDim2.fromScale(1, 1), Image = FONDO, ScaleType = Enum.ScaleType.Crop, ImageColor3 = Color3.fromRGB(170, 160, 160), BackgroundColor3 = Color3.fromRGB(20, 12, 12), BorderSizePixel = 0}, g)
	new("TextLabel", {AnchorPoint = Vector2.new(0, 1), Position = UDim2.fromScale(0.05, 0.92), Size = UDim2.fromScale(0.8, 0.09), BackgroundTransparency = 1, Text = "VIAJANDO…", FontFace = TITULO, TextScaled = true, TextColor3 = CREMA, TextXAlignment = Enum.TextXAlignment.Left}, g)
	pcall(function() game:GetService("TeleportService"):SetTeleportGui(g) end)
end)

local POSES = {180435571, 128853357, 129423030, 128777973, 182435998}
local fallo -- lo llama el servidor si el viaje de vuelta falla
local abierto = false
local function abrir(datosPrevios)
	if abierto then return end
	abierto = true
	local char = player.Character or player.CharacterAdded:Wait()
	local root = char:WaitForChild("HumanoidRootPart")
	char:WaitForChild("Head")
	local r6 = char:WaitForChild("Humanoid").RigType == Enum.HumanoidRigType.R6
	root.Anchored = true
	local cam = workspace.CurrentCamera
	local d = Personaje.limpiar(datosPrevios)

	-- ═════ Escenario ═════
	local esc = new("Folder", {Name = "EscenarioCreador"}, workspace)
	local function pieza(s, cf, col, mat, forma)
		local p = new("Part", {Anchored = true, CanCollide = false, Size = s, CFrame = BASE * cf, Color = col, Material = mat, TopSurface = 0, BottomSurface = 0}, nil)
		if forma then p.Shape = forma end
		p.Parent = esc
		return p
	end
	local CIL, PIE = Enum.PartType.Cylinder, CFrame.Angles(0, 0, math.pi / 2)
	pieza(Vector3.new(1, 15, 15), CFrame.new(0, -0.5, 0) * PIE, Color3.fromRGB(92, 88, 84), Enum.Material.Slate, CIL)
	pieza(Vector3.new(1, 13.4, 13.4), CFrame.new(0, -0.42, 0) * PIE, Color3.fromRGB(150, 112, 60), Enum.Material.Metal, CIL)
	pieza(Vector3.new(1, 13, 13), CFrame.new(0, -0.38, 0) * PIE, Color3.fromRGB(70, 68, 70), Enum.Material.Slate, CIL)
	pieza(Vector3.new(1, 8, 8), CFrame.new(0, -0.36, 0) * PIE, Color3.fromRGB(150, 112, 60), Enum.Material.Metal, CIL)
	pieza(Vector3.new(1, 7.7, 7.7), CFrame.new(0, -0.32, 0) * PIE, Color3.fromRGB(56, 54, 58), Enum.Material.Slate, CIL)
	for _, l in ipairs({{Vector3.new(-6, 7, -9), Color3.fromRGB(255, 226, 190), 0.5}, {Vector3.new(8, 5, -6), Color3.fromRGB(150, 180, 255), 0.3}, {Vector3.new(0, 7, 8), Color3.fromRGB(255, 160, 80), 1.1}}) do
		local p = pieza(Vector3.one * 0.2, CFrame.new(l[1]), Color3.new(), Enum.Material.SmoothPlastic)
		p.Transparency = 1
		new("PointLight", {Color = l[2], Brightness = l[3], Range = 22}, p)
	end
	local telon = pieza(Vector3.new(10, 10, 0.1), CFrame.new(0, 0, 60), Color3.new(), Enum.Material.SmoothPlastic)
	telon.CastShadow = false
	local sg = new("SurfaceGui", {Face = Enum.NormalId.Front, SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud, PixelsPerStud = 12, LightInfluence = 0, Brightness = 0.9, Adornee = telon, ResetOnSpawn = false}, player:WaitForChild("PlayerGui"))
	new("ImageLabel", {Size = UDim2.fromScale(1, 1), Image = FONDO, ScaleType = Enum.ScaleType.Crop, BackgroundColor3 = Color3.fromRGB(40, 24, 22)}, sg)

	local aura = Personaje.AURA[Personaje.RAZAS[d.raza].id]
	local anillo = pieza(Vector3.new(1, 8.5, 8.5), CFrame.new(0, -0.365, 0) * PIE, aura, Enum.Material.Neon, CIL)
	local foco2 = pieza(Vector3.new(7, 0.2, 7), CFrame.new(0, 0.3, 0), Color3.new(), Enum.Material.SmoothPlastic)
	foco2.Transparency = 1
	local luzAura = new("PointLight", {Color = aura, Brightness = 1.2, Range = 12}, foco2)
	local chispas = new("ParticleEmitter", {Texture = "rbxasset://textures/particles/sparkles_main.dds", Rate = 16, Lifetime = NumberRange.new(2, 3.5), Speed = NumberRange.new(1.2, 3), SpreadAngle = Vector2.new(8, 8), EmissionDirection = Enum.NormalId.Top,
		Size = NumberSequence.new({NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(0.3, 0.22), NumberSequenceKeypoint.new(1, 0)}), LightEmission = 1, LightInfluence = 0, Color = ColorSequence.new(aura)}, foco2)
	local llama = new("ParticleEmitter", {Texture = "rbxasset://textures/particles/fire_main.dds", Rate = 0, Lifetime = NumberRange.new(0.35, 0.7), Speed = NumberRange.new(9, 17), SpreadAngle = Vector2.new(6, 6), EmissionDirection = Enum.NormalId.Top, Rotation = NumberRange.new(-20, 20),
		Size = NumberSequence.new({NumberSequenceKeypoint.new(0, 2.6), NumberSequenceKeypoint.new(1, 0.5)}), Transparency = NumberSequence.new({NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.2, 0.55), NumberSequenceKeypoint.new(1, 1)}),
		LightEmission = 0.9, LightInfluence = 0, Color = ColorSequence.new(aura)}, foco2)
	local rocas = {}
	for i = 1, 9 do
		local t = 0.5 + (i * 37 % 10) / 9
		local r = pieza(Vector3.new(t * 1.3, t, t * 1.1), CFrame.new(), Color3.fromRGB(96, 78, 70), Enum.Material.Rock)
		new("SpecialMesh", {MeshType = Enum.MeshType.FileMesh, MeshId = "rbxassetid://1290033", Scale = Vector3.new(t, t * 0.8, t) * 0.55}, r)
		rocas[i] = {r, i / 9 * math.pi * 2, 7.5 + (i % 3) * 1.6, 0.6 + (i * 5 % 7) * 0.7}
	end
	local function estallar(fuerte)
		aura = Personaje.AURA[Personaje.RAZAS[d.raza].id]
		anillo.Color, luzAura.Color, chispas.Color, llama.Color = aura, aura, ColorSequence.new(aura), ColorSequence.new(aura)
		llama:Emit(fuerte and 60 or 26)
		chispas:Emit(30)
		luzAura.Brightness = 6
		tw(luzAura, 0.9, {Brightness = 1.2})
	end

	-- ═════ Muñeco ═════
	char.Archivable = true
	local m = char:Clone()
	m.Name = "Maniqui"
	for _, o in ipairs(m:GetDescendants()) do if o:IsA("LuaSourceContainer") or o:IsA("Sound") or o:IsA("ParticleEmitter") or o:IsA("ProximityPrompt") or o:IsA("BillboardGui") then o:Destroy() end end
	local hum = m:FindFirstChildOfClass("Humanoid")
	hum.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
	hum.HealthDisplayType = Enum.HumanoidHealthDisplayType.AlwaysOff
	m.HumanoidRootPart.Anchored = true
	m.PrimaryPart = m.HumanoidRootPart -- en R6 el pivote es la cabeza
	m.Parent = esc
	local alto = r6 and 3 or hum.HipHeight + m.HumanoidRootPart.Size.Y / 2
	local giro, giroVer = 0.35, 0.35
	Personaje.vestir(m, d)
	local animador = hum:FindFirstChildOfClass("Animator") or new("Animator", {}, hum)
	local pista, pose = nil, 1
	local function posar(i, bucle)
		pose = i
		local id = r6 and POSES[i] or 507766388
		local ok, t = pcall(function() return animador:LoadAnimation(new("Animation", {AnimationId = "rbxassetid://" .. id}, m)) end)
		if not ok then return end
		if pista then pista:Stop(0.25) end
		pista = t
		t.Looped = bucle
		t:Play(0.25)
		if not bucle then t.Stopped:Once(function() if pista == t and m.Parent then posar(1, true) end end) end
	end
	posar(1, true)

	-- ═════ Interfaz ═════
	local apagadas = {}
	for _, g in ipairs(player.PlayerGui:GetChildren()) do
		if g:IsA("ScreenGui") and g.Enabled and g.Name ~= "PantallaCarga" and g.Name ~= "TouchGui" then g.Enabled = false apagadas[g] = true end
	end
	local nuevas = player.PlayerGui.ChildAdded:Connect(function(g)
		if g:IsA("ScreenGui") and g.Name ~= "CreadorPersonaje" and g.Name ~= "PantallaCarga" and g.Name ~= "TouchGui" then task.defer(function() if g.Enabled then g.Enabled = false apagadas[g] = true end end) end
	end)
	local tactil = GuiService.TouchControlsEnabled
	GuiService.TouchControlsEnabled = false
	local sombra = new("ScreenGui", {Name = "CreadorPersonaje", ResetOnSpawn = false, DisplayOrder = 49, ScreenInsets = Enum.ScreenInsets.None}, player.PlayerGui)
	for _, l in ipairs({{0, 0.42, 0}, {0.7, 0.3, 180}}) do
		local f = new("Frame", {Position = UDim2.fromScale(l[1], 0), Size = UDim2.fromScale(l[2], 1), BackgroundColor3 = Color3.new(), BorderSizePixel = 0}, sombra)
		new("UIGradient", {Rotation = l[3], Transparency = NumberSequence.new(0.25, 1)}, f)
	end
	local gui = new("ScreenGui", {Name = "CreadorPersonaje", ResetOnSpawn = false, DisplayOrder = 50, ScreenInsets = Enum.ScreenInsets.CoreUISafeInsets, ZIndexBehavior = Enum.ZIndexBehavior.Sibling}, player.PlayerGui)
	local lienzo = new("Frame", {BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1)}, gui)
	local esc2 = new("UIScale", {}, lienzo)
	local function medir()
		local s = gui.AbsoluteSize
		esc2.Scale = math.clamp(math.min(s.Y / 700, s.X / 1250), 0.62, 1.6)
		lienzo.Size = UDim2.fromScale(1 / esc2.Scale, 1 / esc2.Scale)
	end
	medir()
	gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(medir)

	local izq = new("Frame", {Position = UDim2.fromOffset(28, 14), Size = UDim2.new(0, 404, 1, -28), BackgroundTransparency = 1}, lienzo)
	new("TextLabel", {Size = UDim2.new(1, 0, 0, 46), BackgroundTransparency = 1, Text = "CREA TU GUERRERO", FontFace = TITULO, TextSize = 40, TextColor3 = CREMA, TextXAlignment = Enum.TextXAlignment.Left}, izq)
	local raya = new("Frame", {Position = UDim2.fromOffset(0, 50), Size = UDim2.new(1, 0, 0, 3), BackgroundColor3 = ORO, BorderSizePixel = 0}, izq)
	new("UIGradient", {Transparency = NumberSequence.new(0, 1)}, raya)
	local barra = new("Frame", {Position = UDim2.fromOffset(0, 64), Size = UDim2.new(1, 0, 0, 42), BackgroundTransparency = 1}, izq)
	new("UIListLayout", {FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 8), SortOrder = Enum.SortOrder.LayoutOrder}, barra)
	local caja = new("Frame", {Position = UDim2.fromOffset(0, 116), Size = UDim2.new(1, 0, 1, -116), BackgroundColor3 = PANEL, BackgroundTransparency = 0.18, BorderSizePixel = 0}, izq)
	borde(caja, 8)
	new("UIStroke", {Color = ORO, Thickness = 1.2, Transparency = 0.45}, caja)
	local lista = new("ScrollingFrame", {Size = UDim2.new(1, -8, 1, -12), Position = UDim2.fromOffset(4, 6), BackgroundTransparency = 1, BorderSizePixel = 0, ScrollBarThickness = 4, ScrollBarImageColor3 = ORO,
		CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.Y, SelectionBehaviorLeft = Enum.SelectionBehavior.Escape}, caja)
	new("UIListLayout", {Padding = UDim.new(0, 10), SortOrder = Enum.SortOrder.LayoutOrder}, lista)
	new("UIPadding", {PaddingLeft = UDim.new(0, 14), PaddingRight = UDim.new(0, 12), PaddingTop = UDim.new(0, 8), PaddingBottom = UDim.new(0, 12)}, lista)

	local der = new("Frame", {AnchorPoint = Vector2.new(1, 1), Position = UDim2.new(1, -28, 1, -14), Size = UDim2.fromOffset(330, 520), BackgroundTransparency = 1}, lienzo)
	local ficha = new("Frame", {Size = UDim2.new(1, 0, 0, 372), BackgroundColor3 = PANEL, BackgroundTransparency = 0.18, BorderSizePixel = 0}, der)
	borde(ficha, 8)
	local filoFicha = new("UIStroke", {Color = ORO, Thickness = 1.2, Transparency = 0.35}, ficha)
	new("UIPadding", {PaddingLeft = UDim.new(0, 18), PaddingRight = UDim.new(0, 18), PaddingTop = UDim.new(0, 10)}, ficha)
	local function letra(y, h, tam, col, fuente)
		return new("TextLabel", {Position = UDim2.fromOffset(0, y), Size = UDim2.new(1, 0, 0, h), BackgroundTransparency = 1, Text = "", FontFace = fuente or TEXTO, TextSize = tam, TextColor3 = col, TextWrapped = true,
			TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Top}, ficha)
	end
	local nombre = letra(0, 40, 34, ORO, TITULO)
	local frase = letra(44, 46, 18, CREMA)
	local barras = {}
	for i, n in ipairs({"Fuerza", "Ki", "Aguante", "Velocidad"}) do
		local y = 100 + (i - 1) * 30
		letra(y, 24, 18, CREMA, nil).Text = n
		barras[i] = {}
		for k = 1, 5 do
			barras[i][k] = new("Frame", {Position = UDim2.new(0, 96 + (k - 1) * 40, 0, y + 6), Size = UDim2.fromOffset(35, 11), BackgroundColor3 = ORO, BorderSizePixel = 0}, ficha)
			borde(barras[i][k], 3)
		end
	end
	letra(224, 26, 19, ORO, TITULO).Text = "Rasgos de raza"
	local rasgos = {}
	for i = 1, 4 do rasgos[i] = letra(252 + (i - 1) * 27, 26, 18, CREMA) end

	local function boton(txt, x1, ancho, y, h, col, tam)
		local b = new("TextButton", {Position = UDim2.new(x1, 0, 0, y), Size = UDim2.new(ancho, 0, 0, h), BackgroundColor3 = col, Text = txt, FontFace = TITULO, TextSize = tam, TextColor3 = CREMA, BorderSizePixel = 0}, der)
		borde(b, 8)
		new("UIStroke", {Color = ORO, Thickness = 1.4, Transparency = 0.2, ApplyStrokeMode = Enum.ApplyStrokeMode.Border}, b)
		return b
	end
	local azar = boton("AL AZAR", 0, 0.485, 384, 46, Color3.fromRGB(38, 40, 50), 21)
	local bPose = boton("POSE", 0.515, 0.485, 384, 46, Color3.fromRGB(38, 40, 50), 21)
	local listo = boton("EMPEZAR", 0, 1, 440, 62, Color3.fromRGB(176, 60, 28), 31)
	local aviso = new("TextLabel", {Position = UDim2.fromOffset(0, 503), Size = UDim2.new(1, 0, 0, 18), BackgroundTransparency = 1, Text = "", FontFace = TEXTO, TextSize = 16, TextColor3 = Color3.fromRGB(255, 150, 120)}, der)

	local pagina, pintar = "Raza", nil
	local refrescos = {} -- lo que cambia al elegir, sin volver a construir la página
	local function verRaza()
		local r = Personaje.RAZAS[d.raza]
		local col = Personaje.AURA[r.id]
		nombre.Text, frase.Text, nombre.TextColor3, filoFicha.Color = r.nombre:upper(), r.frase, col, col
		for i, n in ipairs(Razas.barras[r.id]) do
			for k = 1, 5 do barras[i][k].BackgroundColor3 = k <= n and col or Color3.fromRGB(48, 48, 58) end
		end
		for i, t in ipairs(rasgos) do
			local f = Razas.ficha[r.id][i]
			t.Text = f and ((f[2] and "▲  " or "▼  ") .. f[1]) or ""
			t.TextColor3 = f and f[2] and Color3.fromRGB(134, 220, 120) or Color3.fromRGB(255, 118, 96)
		end
	end
	local function refrescar()
		for _, f in ipairs(refrescos) do f() end
		verRaza()
	end
	local function cambiar(k, v)
		if d[k] == v then return end
		d[k] = v
		Personaje.vestir(m, d)
		if k == "raza" then
			sonar("raza")
			estallar(true)
			posar(2, false)
			pintar()
		else
			sonar("tocar")
			refrescar()
		end
	end
	local orden = 0
	local function seccion(t)
		orden += 1
		new("TextLabel", {LayoutOrder = orden, Size = UDim2.new(1, 0, 0, 24), BackgroundTransparency = 1, Text = t, FontFace = TITULO, TextSize = 20, TextColor3 = ORO, TextXAlignment = Enum.TextXAlignment.Left}, lista)
	end
	local function rejilla(ancho, altoC)
		orden += 1
		local f = new("Frame", {LayoutOrder = orden, Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 1}, lista)
		new("UIGridLayout", {CellSize = UDim2.fromOffset(ancho, altoC), CellPadding = UDim2.fromOffset(9, 9), SortOrder = Enum.SortOrder.LayoutOrder}, f)
		return f
	end
	local function marcar(b, filo, campo, i, color)
		local function f()
			local on = d[campo] == i
			filo.Color, filo.Thickness = on and ORO or (color and Color3.fromRGB(16, 16, 20) or Color3.fromRGB(80, 80, 92)), on and (color and 3.5 or 2) or 1
			if not color then b.BackgroundColor3 = on and Color3.fromRGB(96, 66, 26) or Color3.fromRGB(34, 36, 46) end
		end
		table.insert(refrescos, f)
		f()
	end
	local function opciones(t, campo, items)
		seccion(t)
		local f = rejilla(176, 46)
		for i, it in ipairs(items) do
			local b = new("TextButton", {Name = campo .. i, LayoutOrder = i, Text = it.nombre, FontFace = TITULO, TextSize = 21, TextColor3 = CREMA, BorderSizePixel = 0}, f)
			borde(b, 6)
			marcar(b, new("UIStroke", {ApplyStrokeMode = Enum.ApplyStrokeMode.Border}, b), campo, i)
			b.Activated:Connect(function() cambiar(campo, i) end)
		end
	end
	local function colores(t, campo, cols)
		seccion(t)
		local f = rejilla(46, 46)
		for i, c in ipairs(cols) do
			local b = new("TextButton", {Name = campo .. i, LayoutOrder = i, BackgroundColor3 = c, Text = "", BorderSizePixel = 0}, f)
			borde(b, 23)
			marcar(b, new("UIStroke", {ApplyStrokeMode = Enum.ApplyStrokeMode.Border}, b), campo, i, true)
			b.Activated:Connect(function() cambiar(campo, i) end)
		end
	end
	-- peinados: una miniatura de cada uno, con el color elegido
	local function peinados()
		seccion("Peinado")
		local f = rejilla(114, 122)
		for i, it in ipairs(Personaje.PELOS) do
			local b = new("TextButton", {Name = "pelo" .. i, LayoutOrder = i, Text = "", BorderSizePixel = 0}, f)
			borde(b, 6)
			marcar(b, new("UIStroke", {ApplyStrokeMode = Enum.ApplyStrokeMode.Border}, b), "pelo", i)
			local vista = new("ViewportFrame", {Size = UDim2.new(1, 0, 1, -26), BackgroundTransparency = 1, Ambient = Color3.fromRGB(170, 170, 180), LightColor = Color3.fromRGB(255, 240, 220), LightDirection = Vector3.new(0.6, -0.7, 0.8)}, b)
			vista.CurrentCamera = new("Camera", {FieldOfView = 24, CFrame = CFrame.lookAt(Vector3.new(2.2, 1.1, -7), Vector3.new(0, 0.42, 0.1))}, vista)
			local cab = new("Part", {Size = Vector3.new(2, 1, 1), Color = Personaje.RAZAS[d.raza].piel[d.piel], Material = Enum.Material.SmoothPlastic}, nil)
			new("SpecialMesh", {MeshType = Enum.MeshType.Head, Scale = Vector3.one * 1.25}, cab)
			cab.Parent = vista
			if it.tam then
				local h = RS.PelosPersonaje[it.id]:Clone()
				h.Size, h.CFrame, h.Color = it.tam, CFrame.new(it.pos) * CFrame.Angles(0, it.giro or math.pi, 0), Personaje.COLOR_PELO[d.colorPelo]
				h.Parent = vista
				table.insert(refrescos, function() h.Color = Personaje.COLOR_PELO[d.colorPelo] end)
			end
			new("TextLabel", {AnchorPoint = Vector2.new(0, 1), Position = UDim2.fromScale(0, 1), Size = UDim2.new(1, 0, 0, 26), BackgroundTransparency = 1, Text = it.nombre, FontFace = TITULO, TextSize = 17, TextColor3 = CREMA}, b)
			b.Activated:Connect(function() cambiar("pelo", i) end)
		end
	end
	local PAGINAS = {
		{"Raza", function() opciones("Raza", "raza", Personaje.RAZAS) colores("Color de piel", "piel", Personaje.RAZAS[d.raza].piel) end},
		{"Pelo", function()
			if Personaje.RAZAS[d.raza].pelo then colores("Color del pelo", "colorPelo", Personaje.COLOR_PELO) peinados()
			else seccion("Los de esta raza no tienen pelo") end
		end},
		{"Cara", function() opciones("Mirada", "mirada", Personaje.MIRADAS) colores("Color de ojos", "colorOjos", Personaje.COLOR_OJOS) end},
		{"Ropa", function()
			opciones("Parte de arriba", "camisa", Personaje.CAMISAS) colores("Color de arriba", "colorCamisa", Personaje.COLOR_ROPA)
			opciones("Pantalón", "pantalon", Personaje.PANTALONES) colores("Color del pantalón", "colorPantalon", Personaje.COLOR_ROPA)
		end},
		{"Extra", function() opciones("Accesorio", "accesorio", Personaje.ACCESORIOS) colores("Color del accesorio", "colorAccesorio", Personaje.COLOR_ROPA) end},
	}
	local pest = {}
	function pintar()
		local sel = GuiService.SelectedObject
		local quien = sel and sel:IsDescendantOf(lista) and sel.Name
		for _, o in ipairs(lista:GetChildren()) do if o:IsA("GuiObject") then o:Destroy() end end
		orden = 0
		table.clear(refrescos)
		for _, p in ipairs(PAGINAS) do
			local on, b = p[1] == pagina, pest[p[1]]
			b.BackgroundColor3 = on and Color3.fromRGB(150, 98, 30) or Color3.fromRGB(26, 28, 36)
			b.TextColor3 = on and Color3.new(1, 1, 1) or CREMA
			if on then p[2]() end
		end
		if quien then GuiService.SelectedObject = lista:FindFirstChild(quien, true) end
		verRaza()
	end
	for i, p in ipairs(PAGINAS) do
		local b = new("TextButton", {Name = "Pestana" .. p[1], LayoutOrder = i, Size = UDim2.new(0.2, -7, 1, 0), Text = p[1], FontFace = TITULO, TextSize = 21, BorderSizePixel = 0}, barra)
		borde(b, 6)
		new("UIStroke", {Color = ORO, Thickness = 1, Transparency = 0.5, ApplyStrokeMode = Enum.ApplyStrokeMode.Border}, b)
		b.Activated:Connect(function()
			if pagina == p[1] then return end
			pagina = p[1]
			sonar("pagina")
			lista.CanvasPosition = Vector2.zero
			pintar()
		end)
		pest[p[1]] = b
	end
	pintar()
	azar.Activated:Connect(function()
		d = Personaje.alAzar()
		Personaje.vestir(m, d)
		sonar("raza")
		estallar(false)
		pintar()
	end)
	bPose.Activated:Connect(function()
		local i = pose % #POSES + 1
		posar(i, i == 1 or i == 5)
	end)
	if UIS.PreferredInput == Enum.PreferredInput.Gamepad then GuiService.SelectedObject = pest.Raza end

	-- ═════ Cámara y giro ═════
	local arrastra, antes = nil, 0
	local con1 = UIS.InputBegan:Connect(function(i, usado)
		if not usado and (i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch) then arrastra, antes = i, i.Position.X end
	end)
	local con2 = UIS.InputChanged:Connect(function(i)
		if arrastra and (i == arrastra or i.UserInputType == Enum.UserInputType.MouseMovement) then giro += (i.Position.X - antes) * 0.012 antes = i.Position.X end
	end)
	local con3 = UIS.InputEnded:Connect(function(i) if i == arrastra or i.UserInputType == Enum.UserInputType.MouseButton1 then arrastra = nil end end)
	local foco, dist, lejos, t0 = 3.4, 24, 0, os.clock() -- la cámara llega desde lejos
	local con4 = UIS.InputChanged:Connect(function(i, usado)
		if not usado and i.UserInputType == Enum.UserInputType.MouseWheel then lejos = math.clamp(lejos - i.Position.Z * 0.6, -3, 3) end
	end)
	RunService:BindToRenderStep("CreadorPersonaje", Enum.RenderPriority.Camera.Value + 5, function(dt)
		cam = workspace.CurrentCamera
		local cerca = pagina == "Pelo" or pagina == "Cara"
		local k = 1 - math.exp(-(os.clock() - t0 < 1.6 and 2.6 or 6) * dt)
		foco += ((cerca and 4.35 or 2.75) - foco) * k
		dist += ((cerca and 7 or 10.8) + lejos - dist) * k
		for i, r in ipairs(rocas) do
			local g = r[2] + (os.clock() - t0) * 0.09
			r[1].CFrame = BASE * CFrame.new(math.cos(g) * r[3], r[4] + math.sin(os.clock() * 0.7 + i) * 0.35, math.abs(math.sin(g)) * r[3] * 0.9 + 1) * CFrame.Angles(g * 2, g * 3 + i, i)
		end
		giroVer += (giro - giroVer) * (1 - math.exp(-12 * dt))
		cam.CameraType, cam.FieldOfView = Enum.CameraType.Scriptable, 45
		cam.CFrame = CFrame.lookAt((BASE * CFrame.new(0, foco + 0.35, -dist)).Position, (BASE * CFrame.new(0, foco, 0)).Position)
		cam.Focus = BASE
		m:PivotTo(BASE * CFrame.new(0, 0.18 + alto, 0) * CFrame.Angles(0, giroVer, 0))
		local v = cam.ViewportSize
		local h = 2 * 70 * math.tan(math.rad(22.5)) * 1.06
		telon.Size = Vector3.new(h * v.X / v.Y, h, 0.1)
		telon.CFrame = cam.CFrame * CFrame.new(0, 0, -70) * CFrame.Angles(0, math.pi, 0)
	end)

	-- ═════ Terminar ═════
	local function cerrar()
		local tapa = new("Frame", {Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.fromRGB(255, 246, 222), BackgroundTransparency = 1, BorderSizePixel = 0, ZIndex = 50},
			new("ScreenGui", {Name = "CreadorDestello", DisplayOrder = 60, ScreenInsets = Enum.ScreenInsets.None, ResetOnSpawn = false}, nil))
		nuevas:Disconnect()
		tapa.Parent.Parent = player.PlayerGui
		tw(tapa, 0.3, {BackgroundTransparency = 0})
		task.wait(0.32)
		RunService:UnbindFromRenderStep("CreadorPersonaje")
		for _, c in ipairs({con1, con2, con3, con4}) do c:Disconnect() end
		GuiService.SelectedObject = nil
		gui:Destroy() sombra:Destroy() sg:Destroy() esc:Destroy()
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
	local enviando = false
	fallo = function()
		listo.Text, aviso.Text, enviando = "EMPEZAR", "No se pudo entrar. Inténtalo otra vez.", false
	end
	listo.Activated:Connect(function()
		if enviando then return end
		enviando = true
		listo.Text, aviso.Text = "GUARDANDO…", ""
		sonar("final")
		estallar(true)
		posar(3, false)
		local ok, bien, msg = pcall(function() return remotes.Guardar:InvokeServer(d) end)
		if ok and bien and msg == "viaje" then listo.Text = "ENTRANDO…" return end
		if ok and bien then cerrar() return end
		listo.Text, aviso.Text, enviando = "EMPEZAR", (ok and msg) or "Algo falló. Inténtalo otra vez.", false
	end)
end
remotes:WaitForChild("Abrir").OnClientEvent:Connect(function(que, previos)
	if que == "fallo" then
		if fallo then fallo() end
	else
		abrir(previos)
	end
end)
