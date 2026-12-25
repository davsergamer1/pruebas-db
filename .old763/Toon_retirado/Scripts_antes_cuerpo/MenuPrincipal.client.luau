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
local remotes = RS:WaitForChild("PersonajeRemotes")

local NOMBRE_JUEGO = "PRUEBAS DB"
local FONDO, LLAMAS = "rbxassetid://74259913304133", "rbxassetid://100742153418449"
local TITULO = Font.new("rbxasset://fonts/families/Oswald.json", Enum.FontWeight.Bold)
local TEXTO = Font.new("rbxasset://fonts/families/TitilliumWeb.json", Enum.FontWeight.SemiBold)
local rgb, V, CFA = Color3.fromRGB, Vector3.new, CFrame.Angles
local ORO, CREMA, GRIS, BLANCO, NEGRO, ROJO = rgb(255, 196, 84), rgb(244, 238, 226), rgb(178, 180, 194), Color3.new(1, 1, 1), Color3.new(), rgb(255, 122, 100)
local BASE = CFrame.new(0, 3400, 0)

local function new(c, p, padre)
	local o = Instance.new(c)
	for k, v in pairs(p) do o[k] = v end
	o.Parent = padre
	return o
end
local function borde(o, r) return new("UICorner", {CornerRadius = UDim.new(0, r)}, o) end
local function filo(o, col, g, tr) return new("UIStroke", {Color = col, Thickness = g, Transparency = tr or 0, ApplyStrokeMode = Enum.ApplyStrokeMode.Border}, o) end
local function degradado(o, a, b, giro) return new("UIGradient", {Color = ColorSequence.new(a, b), Rotation = giro or 90}, o) end
local function tw(o, t, g, estilo) local x = TweenService:Create(o, TweenInfo.new(t, estilo or Enum.EasingStyle.Quad, Enum.EasingDirection.Out), g) x:Play() return x end
local function NS(...)
	local a, t = {...}, {}
	for i = 1, #a, 2 do t[#t + 1] = NumberSequenceKeypoint.new(a[i], a[i + 1]) end
	return NumberSequence.new(t)
end
local SONIDOS = {tocar = {"switch.wav", 0.22, 1.2}, pagina = {"swoosh.wav", 0.3, 1}, final = {"impact_explosion_03.mp3", 0.3, 1.1}}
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
local function cortina(texto, detalle)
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
		degradado(barra, rgb(214, 96, 34), rgb(255, 226, 140), 0)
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

local abierto = false
local renderizado = false -- la espera de gráficos máximos se hace una vez por sesión

local function abrir(info)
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
	local luz = {}
	for k, v in pairs({Brightness = 1.35, ExposureCompensation = -0.3, ClockTime = 15.4, Ambient = rgb(92, 86, 86), OutdoorAmbient = rgb(136, 125, 124)}) do luz[k] = Lighting[k] Lighting[k] = v end
	local function luzEstudio() Lighting.EnvironmentDiffuseScale, Lighting.EnvironmentSpecularScale = 0.2, 0.3 end -- sin el azul del cielo en el suelo
	luzEstudio()
	con(Graficos.cambiado, luzEstudio)
	local esc = new("Folder", {Name = "EscenarioMenu"}, workspace)
	local CIL, PIE, LISO = Enum.PartType.Cylinder, CFA(0, 0, math.pi / 2), Enum.Material.SmoothPlastic
	local function pieza(s, cf, col, mat, forma)
		local p = new("Part", {Anchored = true, CanCollide = false, CanQuery = false, CanTouch = false, Size = s, CFrame = BASE * cf, Color = col, Material = mat}, nil)
		if forma then p.Shape = forma end
		p.Parent = esc
		return p
	end
	pieza(V(1, 15, 15), CFrame.new(0, -0.5, 0) * PIE, rgb(150, 142, 136), Enum.Material.Granite, CIL)
	pieza(V(1, 13.4, 13.4), CFrame.new(0, -0.42, 0) * PIE, rgb(150, 112, 60), Enum.Material.Metal, CIL)
	pieza(V(1, 13, 13), CFrame.new(0, -0.38, 0) * PIE, rgb(120, 116, 116), Enum.Material.Granite, CIL)
	pieza(V(1, 7.7, 7.7), CFrame.new(0, -0.32, 0) * PIE, rgb(92, 88, 92), Enum.Material.Granite, CIL)
	for _, l in ipairs({{V(-6, 7, -9), rgb(255, 230, 204), 0.8}, {V(8, 5, -6), rgb(190, 200, 235), 0.4}, {V(0, 7, 8), rgb(255, 160, 86), 0.9}}) do
		local p = pieza(V(0.2, 0.2, 0.2), CFrame.new(l[1]), NEGRO, LISO)
		p.Transparency = 1
		new("PointLight", {Color = l[2], Brightness = l[3], Range = 22}, p)
	end
	local telon = pieza(V(10, 10, 0.1), CFrame.new(0, 0, 60), NEGRO, LISO)
	telon.CastShadow = false
	local sg = new("SurfaceGui", {Name = "MenuTelon", Face = Enum.NormalId.Front, SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud, PixelsPerStud = 12, LightInfluence = 0, Brightness = 0.9, Adornee = telon, ResetOnSpawn = false}, player:WaitForChild("PlayerGui"))
	new("ImageLabel", {Size = UDim2.fromScale(1, 1), Image = FONDO, ScaleType = Enum.ScaleType.Crop, BackgroundColor3 = rgb(40, 24, 22)}, sg)
	local anillo = pieza(V(1, 8.5, 8.5), CFrame.new(0, -0.365, 0) * PIE, ORO, Enum.Material.Neon, CIL)
	local suelo = pieza(V(6, 0.2, 6), CFrame.new(0, 0.3, 0), NEGRO, LISO)
	suelo.Transparency = 1
	local luzAura = new("PointLight", {Brightness = 0.6, Range = 12}, suelo)
	local chispas = new("ParticleEmitter", {Texture = "rbxasset://textures/particles/sparkles_main.dds", Rate = 16, Lifetime = NumberRange.new(2, 3.5), Speed = NumberRange.new(1.2, 3), SpreadAngle = Vector2.new(8, 8), EmissionDirection = Enum.NormalId.Top,
		Size = NS(0, 0, 0.3, 0.22, 1, 0), LightEmission = 1, LightInfluence = 0}, suelo)
	local tras = pieza(V(2.6, 0.4, 0.6), CFrame.new(0, 1, 1.4), NEGRO, LISO)
	tras.Transparency = 1
	local llama = new("ParticleEmitter", {Texture = LLAMAS, FlipbookLayout = Enum.ParticleFlipbookLayout.Grid2x2, FlipbookMode = Enum.ParticleFlipbookMode.Random, Orientation = Enum.ParticleOrientation.VelocityParallel, Rotation = NumberRange.new(-90),
		EmissionDirection = Enum.NormalId.Top, Lifetime = NumberRange.new(0.5, 0.85), Speed = NumberRange.new(6, 11), SpreadAngle = Vector2.new(7, 3), Acceleration = V(0, 5, 0), Drag = 0.6, Rate = 7,
		Size = NS(0, 3.4, 0.4, 6, 1, 1), Transparency = NS(0, 1, 0.15, 0.65, 0.6, 0.8, 1, 1), LightEmission = 0.4, LightInfluence = 0}, tras)
	local rocas = {}
	for i = 1, 9 do
		local t = 0.5 + (i * 37 % 10) / 9
		local r = pieza(V(t * 1.3, t, t * 1.1), CFrame.new(), rgb(120, 102, 92), Enum.Material.Rock)
		new("SpecialMesh", {MeshType = Enum.MeshType.FileMesh, MeshId = "rbxassetid://1290033", Scale = V(t, t * 0.8, t) * 0.55}, r)
		rocas[i] = {r, i / 9 * math.pi * 2, 7.5 + (i % 3) * 1.6, 0.6 + (i * 5 % 7) * 0.7}
	end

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
	local animador = hum:FindFirstChildOfClass("Animator") or new("Animator", {}, hum)
	pcall(function()
		local t = animador:LoadAnimation(new("Animation", {AnimationId = "rbxassetid://180435571"}, m))
		t.Looped = true
		t:Play()
	end)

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
	for _, l in ipairs({{0, 0, 0.5, 1, 0, 0.1}, {0.62, 0, 0.38, 1, 180, 0.4}, {0, 0.78, 1, 0.22, 270, 0.3}}) do
		local f = new("Frame", {Position = UDim2.fromScale(l[1], l[2]), Size = UDim2.fromScale(l[3], l[4]), BackgroundColor3 = rgb(8, 7, 14), BorderSizePixel = 0}, sombra)
		new("UIGradient", {Rotation = l[5], Transparency = NumberSequence.new(l[6], 1)}, f)
	end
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
	letra(izq, NOMBRE_JUEGO, 78, CREMA, 0, 0, 400, 92, TITULO)
	new("Frame", {Position = UDim2.fromOffset(2, 98), Size = UDim2.fromOffset(120, 3), BackgroundColor3 = ORO, BorderSizePixel = 0}, izq)
	local quien = letra(izq, "", 26, CREMA, 2, 112, 398, 34, TITULO)
	local datosTxt = letra(izq, "", 20, GRIS, 2, 144, 398, 28)
	local aviso = letra(izq, "", 19, ROJO, 2, 548, 398, 48)
	aviso.TextYAlignment = Enum.TextYAlignment.Top

	local derecha = new("Frame", {Name = "Panel", AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -40, 0.5, 0), Size = UDim2.fromOffset(452, 572), BackgroundColor3 = BLANCO, BackgroundTransparency = 0.08, BorderSizePixel = 0, Visible = false, Active = true}, lienzo)
	borde(derecha, 14)
	degradado(derecha, rgb(30, 31, 46), rgb(13, 13, 21))
	filo(derecha, ORO, 1.5, 0.5)
	local titulo = letra(derecha, "", 34, CREMA, 24, 14, 404, 44, TITULO)
	local sub = letra(derecha, "", 19, GRIS, 24, 56, 404, 28)
	local cuerpo = new("Frame", {Position = UDim2.fromOffset(20, 94), Size = UDim2.fromOffset(412, 464), BackgroundTransparency = 1}, derecha)

	local pagina, ocupado, turno = nil, false, 0
	local ranuraBorrar = info.activa
	local mostrar

	local function verGuerrero(conEfecto)
		local a = activo()
		if not a then return end
		Personaje.vestir(m, a.d)
		local raza = Personaje.RAZAS[a.d.raza]
		local col = Personaje.colorAura(a.d)
		anillo.Color, luzAura.Color, chispas.Color, llama.Color = col, col, ColorSequence.new(col), ColorSequence.new(col:Lerp(BLANCO, 0.25), col)
		quien.Text = player.DisplayName:upper()
		datosTxt.Text = raza.nombre .. (a.nivel and "   ·   Nivel " .. a.nivel or "") .. "   ·   Ranura " .. info.activa
		if conEfecto then
			llama:Emit(14)
			chispas:Emit(30)
			luzAura.Brightness = 3.5
			tw(luzAura, 0.9, {Brightness = 0.6})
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
		for _, o in ipairs({gui, sombra, sg, esc, molde}) do o:Destroy() end
		for g in pairs(apagadas) do if g.Parent then g.Enabled = true end end
		GuiService.TouchControlsEnabled = tactil
		for k, v in pairs(luz) do Lighting[k] = v end
		Graficos.reponerLuz()
		local cam = workspace.CurrentCamera
		cam.FieldOfView, cam.CameraType = 70, Enum.CameraType.Custom
		local c = player.Character
		local h, r = c and c:FindFirstChildOfClass("Humanoid"), c and c:FindFirstChild("HumanoidRootPart")
		if h then cam.CameraSubject = h end
		if r then r.Anchored = false end
	end
	local function jugar()
		if ocupado then return end
		ocupado = true
		sonar("final")
		llama:Emit(18)
		chispas:Emit(40)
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
		local b = new("TextButton", {Position = UDim2.fromOffset(0, y), Size = UDim2.fromOffset(412, alto), BackgroundColor3 = BLANCO, Text = "", AutoButtonColor = false, BorderSizePixel = 0}, cuerpo)
		borde(b, 12)
		local g = degradado(b, rgb(44, 46, 66), rgb(22, 23, 35))
		local f = filo(b, rgb(82, 84, 108), 1.5)
		local on = false
		local function poner(si)
			on = si
			g.Color = si and ColorSequence.new(rgb(168, 98, 26), rgb(66, 32, 16)) or ColorSequence.new(rgb(44, 46, 66), rgb(22, 23, 35))
			f.Color, f.Thickness = si and ORO or rgb(82, 84, 108), si and 2.5 or 1.5
		end
		b.MouseEnter:Connect(function() if not on then f.Color = rgb(196, 168, 118) end end)
		b.MouseLeave:Connect(function() if not on then f.Color = rgb(82, 84, 108) end end)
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
		local b = new("TextButton", {Position = UDim2.fromOffset(0, y), Size = UDim2.fromOffset(412, 84), BackgroundColor3 = rgb(58, 24, 26), Text = "", AutoButtonColor = false, BorderSizePixel = 0, ClipsDescendants = true}, cuerpo)
		borde(b, 12)
		filo(b, ROJO, 1.5, 0.35)
		local lleno = new("Frame", {Size = UDim2.fromScale(0, 1), BackgroundColor3 = rgb(196, 52, 40), BorderSizePixel = 0, ZIndex = 2}, b)
		borde(lleno, 12)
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
		personaje = {"PERSONAJE", "Tres ranuras, cada una con su propio progreso", function()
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
					letra(b, Personaje.RAZAS[r.d.raza].nombre:upper(), 27, CREMA, 124, 16, 270, 34, TITULO)
					letra(b, r.nivel and "Nivel " .. r.nivel or "Nivel sin leer", 20, GRIS, 124, 48, 270, 26)
					letra(b, n == info.activa and "EN USO" or "Pulsa para usarlo", 18, n == info.activa and ORO or GRIS, 124, 74, 270, 26, n == info.activa and TITULO or TEXTO)
				else
					letra(b, "+", 54, ORO, 8, 6, 104, 100, TITULO, Enum.TextXAlignment.Center)
					letra(b, "RANURA VACÍA", 25, CREMA, 124, 24, 270, 34, TITULO)
					letra(b, "Crea otro guerrero", 20, GRIS, 124, 58, 270, 28)
				end
			end
			local e = tarjeta(392, 62, function() abrirCreador(info.activa) end)
			e.Name = "Editar"
			letra(e, "EDITAR EL PERSONAJE EN USO", 23, CREMA, 0, 0, 412, 62, TITULO, Enum.TextXAlignment.Center)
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
		if not p then return end
		titulo.Text, sub.Text = PAGINAS[p][1], PAGINAS[p][2]
		PAGINAS[p][3]()
		if not quieto then
			derecha.Position = UDim2.new(1, 20, 0.5, 0)
			tw(derecha, 0.28, {Position = UDim2.new(1, -40, 0.5, 0)}, Enum.EasingStyle.Quint)
		end
		if UIS.PreferredInput == Enum.PreferredInput.Gamepad then GuiService.SelectedObject = cuerpo:FindFirstChildWhichIsA("TextButton", true) end
	end

	-- botones de la izquierda
	local bJugar = new("TextButton", {Name = "Jugar", Position = UDim2.fromOffset(0, 196), Size = UDim2.fromOffset(330, 84), BackgroundColor3 = BLANCO, Text = "", AutoButtonColor = false, BorderSizePixel = 0}, izq)
	borde(bJugar, 12)
	degradado(bJugar, rgb(244, 126, 36), rgb(166, 40, 20))
	local fj = filo(bJugar, ORO, 2)
	letra(bJugar, "JUGAR", 44, CREMA, 26, 0, 280, 84, TITULO)
	bJugar.MouseEnter:Connect(function() tw(fj, 0.15, {Thickness = 4}) end)
	bJugar.MouseLeave:Connect(function() tw(fj, 0.15, {Thickness = 2}) end)
	bJugar.Activated:Connect(jugar)
	for i, x in ipairs({{"personaje", "PERSONAJE"}, {"graficos", "GRÁFICOS"}, {"borrar", "BORRAR PROGRESO"}}) do
		local b = new("TextButton", {Name = x[1], Position = UDim2.fromOffset(0, 296 + (i - 1) * 74), Size = UDim2.fromOffset(330, 62), BackgroundColor3 = rgb(20, 20, 31), BackgroundTransparency = 0.2, Text = "", AutoButtonColor = false, BorderSizePixel = 0}, izq)
		borde(b, 10)
		local f = filo(b, rgb(110, 104, 110), 1.3, 0.3)
		local marca = new("Frame", {Position = UDim2.fromOffset(0, 14), Size = UDim2.fromOffset(4, 34), BackgroundColor3 = ORO, BorderSizePixel = 0, Visible = false, ZIndex = 5}, b)
		local t = letra(b, x[2], 27, CREMA, 26, 0, 290, 62, TITULO)
		local on = false
		botones[x[1]] = function(si)
			on = si
			marca.Visible, t.TextColor3, f.Color = si, si and ORO or CREMA, si and ORO or rgb(110, 104, 110)
		end
		b.MouseEnter:Connect(function() f.Color = ORO end)
		b.MouseLeave:Connect(function() if not on then f.Color = rgb(110, 104, 110) end end)
		b.Activated:Connect(function()
			if ocupado then return end
			sonar("pagina")
			decir()
			mostrar(pagina ~= x[1] and x[1] or nil)
		end)
	end
	verGuerrero(false)
	if UIS.PreferredInput == Enum.PreferredInput.Gamepad then GuiService.SelectedObject = bJugar end

	-- ═════ Giro y cámara ═════
	local giro, giroVer, arrastra, antes = 0.3, 0.3, nil, 0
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
	local dist, lado, t0 = 22, 0, os.clock()
	RunService:BindToRenderStep("MenuPrincipal", Enum.RenderPriority.Camera.Value + 5, function(dt)
		local cam = workspace.CurrentCamera
		local t = os.clock() - t0
		local k = 1 - math.exp(-(t < 1.6 and 2.4 or 6) * dt)
		dist += (12.6 - dist) * k
		giroVer += (giro - giroVer) * (1 - math.exp(-12 * dt))
		for i, r in ipairs(rocas) do
			local g = r[2] + t * 0.09
			r[1].CFrame = BASE * CFrame.new(math.cos(g) * r[3], r[4] + math.sin(t * 0.7 + i) * 0.35, math.abs(math.sin(g)) * r[3] * 0.9 + 1) * CFA(g * 2, g * 3 + i, i)
		end
		local v = cam.ViewportSize
		-- el guerrero, en el hueco que queda a la derecha de los botones
		local hueco = (pagina and -10 or 230) * escala.Scale / v.Y
		lado += (hueco - lado) * k
		cam.CameraType, cam.FieldOfView = Enum.CameraType.Scriptable, 45
		local corre = lado * 2 * dist * math.tan(math.rad(22.5))
		local sube = math.sin(t * 0.5) * 0.06
		cam.CFrame = CFrame.lookAt((BASE * CFrame.new(corre, 3.2 + sube, -dist)).Position, (BASE * CFrame.new(corre, 3, 0)).Position)
		cam.Focus = BASE
		m:PivotTo(BASE * CFrame.new(0, 3.18, 0) * CFA(0, giroVer, 0))
		local h = 2 * 70 * math.tan(math.rad(22.5)) * 1.08
		telon.Size = V(h * v.X / v.Y, h, 0.1)
		telon.CFrame = cam.CFrame * CFrame.new(0, 0, -70) * CFA(0, math.pi, 0)
	end)
end

remotes:WaitForChild("AbrirMenu").OnClientEvent:Connect(abrir)
remotes:WaitForChild("IrMenu").Event:Connect(abrir)
