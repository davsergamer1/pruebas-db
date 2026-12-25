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
local Animador = require(RS:WaitForChild("AnimadorGuerrero"))
local remotes = RS:WaitForChild("PersonajeRemotes")
local Tinta = require(game:GetService("ReplicatedFirst"):WaitForChild("Tinta")) -- las piezas de Shenlong

local FONDO = "rbxassetid://89700384337053"
local TITULO = Font.new("rbxasset://fonts/families/Oswald.json", Enum.FontWeight.Bold)
local TEXTO = Font.new("rbxasset://fonts/families/TitilliumWeb.json", Enum.FontWeight.SemiBold)
local rgb, V, CFA = Color3.fromRGB, Vector3.new, CFrame.Angles
-- los colores de Shenlong: tinta, hueso, jade y rubí: colores planos y esquinas rectas
local ORO, CREMA, GRIS, BLANCO, NEGRO = rgb(255, 196, 54), rgb(255, 244, 212), rgb(187, 204, 229), Color3.new(1, 1, 1), Color3.new()
local TINTA, TINTA2, TINTA3, JADE = rgb(9, 19, 43), rgb(19, 39, 74), rgb(38, 63, 103), rgb(34, 132, 82)

local function new(c, p, padre)
	local o = Instance.new(c)
	for k, v in pairs(p) do o[k] = v end
	o.Parent = padre
	return o
end
local function redondo(o) return new("UICorner", {CornerRadius = UDim.new(0.5, 0)}, o) end
local function filo(o, col, g, tr, curvo) return new("UIStroke", {Color = col, Thickness = g, Transparency = tr or 0, LineJoinMode = curvo and Enum.LineJoinMode.Round or Enum.LineJoinMode.Miter, ApplyStrokeMode = Enum.ApplyStrokeMode.Border}, o) end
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
	for i, y in ipairs({768, 512}) do -- Shenlong encendido, de lado a lado (aquí no corre ningún código: va quieto)
		new("ImageLabel", {AnchorPoint = Vector2.new(0, 1), Position = UDim2.fromScale(0.04 + (i - 1) * 0.46, 0.82), Size = UDim2.fromScale(0.46, 0.46 * 240 / 802), SizeConstraint = Enum.SizeConstraint.RelativeXX, BackgroundTransparency = 1,
			Image = Tinta.SHENFILA, ImageRectOffset = Vector2.new(802, y), ImageRectSize = Vector2.new(-802, 240)}, g)
	end
	pcall(function() game:GetService("TeleportService"):SetTeleportGui(g) end)
end)

-- las caras se piden nada más entrar: así las miniaturas ya las tienen
local CARAS = {}
task.spawn(function()
	for _, it in ipairs(Personaje.MIRADAS) do
		CARAS[#CARAS + 1] = new("ImageLabel", {Image = it.cara})
		CARAS[#CARAS + 1] = new("ImageLabel", {Image = it.iris})
	end
	pcall(function() game:GetService("ContentProvider"):PreloadAsync(CARAS) end)
end)

-- esfera del dragón con n estrellas (la usa la barra de pasos)
local function esfera(padre, n, z)
	local b = Tinta.dojo("bola", nil, {ZIndex = z}, padre)
	redondo(b)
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
local GESTOS = {"kame", "victoria", "combo", "poder", "reto", "cuello"} -- los que recorre el botón POSE
local POSE_PASO = {{"guardia", "inicio", 1}, {"erguido", "personaje", 1}, {"erguido", "retrato", 0.4}, {"erguido", "retrato", 0.35}, {"erguido", "personaje", 0.9}, {"erguido", "personaje", 0.9}, {"guardia", "inicio", 1}} -- pose, gestos y cuánto se mece en cada paso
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
		local t = {}
		for _, l in ipairs({Personaje.MIRADAS, Personaje.CAMISAS, Personaje.PANTALONES}) do
			for _, it in ipairs(l) do
				if it.cara then t[#t + 1] = new("Decal", {Texture = it.cara}) t[#t + 1] = new("Decal", {Texture = it.iris})
				elseif l == Personaje.CAMISAS then t[#t + 1] = new("Shirt", {ShirtTemplate = it.id})
				else t[#t + 1] = new("Pants", {PantsTemplate = it.id}) end
			end
		end
		pcall(function() game:GetService("ContentProvider"):PreloadAsync(t) end) -- primero las caras y la ropa, que son ligeras
		pcall(function() game:GetService("ContentProvider"):PreloadAsync({RS.PelosPersonaje}) end)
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
	local temblor = 0
	local anima = Animador.nuevo(m, {golpe = function(k) temblor = math.max(temblor, k) end})
	local function posarPaso()
		local p = POSE_PASO[paso]
		local aura = paso == 6 and grupo[6] == 4
		anima.grupo, anima.brio = not aura and p[2] or nil, p[3]
		anima.poner(aura and "carga" or p[1])
	end
	posarPaso()

	-- ═════ Nombre de la raza, enorme, detrás del guerrero ═════
	local cartel = new("Part", {Name = "Cartel", Anchored = true, CanCollide = false, CanQuery = false, CanTouch = false, CastShadow = false, Transparency = 1, Size = V(10, 6, 0.1), CFrame = BASE * CFrame.new(0, 7.9, 7.4)}, esc)
	local cartelGui = new("SurfaceGui", {Face = Enum.NormalId.Front, SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud, PixelsPerStud = 60, LightInfluence = 0, Brightness = 1, ClipsDescendants = false}, cartel)
	local cartelTxt = new("TextLabel", {AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Text = "", FontFace = Font.new("rbxasset://fonts/families/Oswald.json", Enum.FontWeight.Heavy), TextSize = 260, TextColor3 = CREMA, TextTransparency = 1}, cartelGui)
	cartelTxt:SetAttribute("Tam", 330) -- TextSize no pasa de 100
	Tinta.rotula(cartelTxt)
	local estira = new("UIScale", {}, cartelTxt)
	local function rotular(golpe)
		cartelTxt.Text = (razaDe().nombre:upper():gsub("í", "Í"))
		estira.Scale = golpe and 1.4 or 1
		if golpe then tw(estira, 0.35, {Scale = 1}, Enum.EasingStyle.Back) end
	end

	-- ═════ Interfaz: marco ═════
	local apagadas = {}
	for _, g in ipairs(player.PlayerGui:GetChildren()) do
		if g:IsA("ScreenGui") and g.Enabled and not g:GetAttribute("Encima") and g.Name ~= "PantallaCarga" and g.Name ~= "TouchGui" then g.Enabled = false apagadas[g] = true end
	end
	local nuevas = player.PlayerGui.ChildAdded:Connect(function(g)
		if g:IsA("ScreenGui") and not g:GetAttribute("Encima") and g.Name ~= "SombraCreador" and g.Name ~= "CreadorPersonaje" and g.Name ~= "PantallaCarga" and g.Name ~= "TouchGui" then task.defer(function() if g.Enabled then g.Enabled = false apagadas[g] = true end end) end
	end)
	local tactil = GuiService.TouchControlsEnabled
	GuiService.TouchControlsEnabled = false
	local sombra = new("ScreenGui", {Name = "SombraCreador", ResetOnSpawn = false, DisplayOrder = 49, ScreenInsets = Enum.ScreenInsets.None}, player.PlayerGui)
	for _, l in ipairs({{0, 0, 1, 0.3, 90, 0.25}, {0, 0.8, 1, 0.2, 270, 0.35}}) do
		local f = new("Frame", {Position = UDim2.fromScale(l[1], l[2]), Size = UDim2.fromScale(l[3], l[4]), BackgroundColor3 = TINTA, BorderSizePixel = 0}, sombra)
		new("UIGradient", {Rotation = l[5], Transparency = NumberSequence.new(l[6], 1)}, f)
	end
	local gui = new("ScreenGui", {Name = "CreadorPersonaje", ResetOnSpawn = false, DisplayOrder = 50, ScreenInsets = Enum.ScreenInsets.CoreUISafeInsets, ClipToDeviceSafeArea = false, ZIndexBehavior = Enum.ZIndexBehavior.Sibling}, player.PlayerGui)
	local lienzo = new("Frame",{Name="Lienzo",AnchorPoint=Vector2.new(.5,.5),Position=UDim2.fromScale(.5,.5),BackgroundTransparency=1,Size=UDim2.fromOffset(1500,840)},gui)
	local escala = new("UIScale", {}, lienzo)
	local function medir()
		local s = gui.AbsoluteSize
		escala.Scale = math.min(s.Y/840,s.X/1500)

	end
	medir()
	local LETRA = 1
	lienzo.DescendantAdded:Connect(function(o)
		if LETRA > 1 and (o:IsA("TextLabel") or o:IsA("TextButton")) and o.TextSize <= 24 then o.TextSize = math.round(o.TextSize * LETRA) end
	end)
	gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(medir)
	local function letra(padre, t, tam, col, x, y, w, h, fuente, al)
		return new("TextLabel", {Position = UDim2.fromOffset(x, y), Size = UDim2.new(w, 0, 0, h), BackgroundTransparency = 1, Text = t, FontFace = fuente or TEXTO, TextSize = tam, TextColor3 = col, TextWrapped = true,
			TextXAlignment = al or Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Center}, padre)
	end
	local function panel(p, padre)
		local f = new("Frame", p, padre)
		f.BackgroundColor3, f.BackgroundTransparency, f.BorderSizePixel = TINTA, 0.04, 0
		return f
	end
	local function marco(x,y,w,h,texto,trans)
		local f=panel({Name=texto,Position=UDim2.fromOffset(x,y),Size=UDim2.fromOffset(w,h)},lienzo)
		f.BackgroundTransparency=trans or .04
		filo(f,ORO,3,0)
		local banda=new("Frame",{Size=UDim2.new(1,0,0,54),BackgroundColor3=rgb(113,19,42),BorderSizePixel=0},f)
		filo(banda,ORO,2,0)
		Tinta.rotula(letra(banda,texto,31,CREMA,0,0,1,54,TITULO,Enum.TextXAlignment.Center))
		return f
	end
	local nav=marco(16,124,250,602,"CREAR PERSONAJE")
	local ventana=marco(282,124,370,602,"VISTA PREVIA",1)
	-- Una abertura al escenario 3D. Las cuatro bandas cubren solamente el exterior.
	local function paisaje()
		local fondo=new("Frame",{Name="Cielo",Size=UDim2.fromScale(1,1),BackgroundTransparency=1},sombra)
		local bandas={}
		for i=1,4 do
			local f=new("Frame",{BorderSizePixel=0,BackgroundColor3=BLANCO},fondo)
			local g=new("UIGradient",{Rotation=90,Color=ColorSequence.new({
				ColorSequenceKeypoint.new(0,rgb(9,57,150)),ColorSequenceKeypoint.new(.38,rgb(22,125,223)),
				ColorSequenceKeypoint.new(.72,rgb(104,202,248)),ColorSequenceKeypoint.new(1,rgb(18,79,158))})},f)
			bandas[i]=f
		end
		local function ajustar()
			local p=ventana.AbsolutePosition-fondo.AbsolutePosition
			local s=ventana.AbsoluteSize
			local w,h=fondo.AbsoluteSize.X,fondo.AbsoluteSize.Y
			local function zona(i,x,y,an,al)
				local f=bandas[i]
				f.Position=UDim2.fromOffset(x,y)
				f.Size=UDim2.fromOffset(math.max(0,an),math.max(0,al))
				if i==2 or i==3 then
					local function tono(t)
						local puntos=bandas[1].UIGradient.Color.Keypoints
						for k=2,#puntos do
							local a,b=puntos[k-1],puntos[k]
							if t<=b.Time then return a.Value:Lerp(b.Value,math.clamp((t-a.Time)/(b.Time-a.Time),0,1)) end
						end
						return puntos[#puntos].Value
					end
					f.UIGradient.Color=ColorSequence.new(tono(y/math.max(1,h)),tono((y+al)/math.max(1,h)))
				end
			end
			zona(1,0,0,p.X,h)
			zona(2,p.X-1,0,s.X+3,p.Y)
			zona(3,p.X-1,p.Y+s.Y,s.X+3,h-p.Y-s.Y)
			zona(4,p.X+s.X,0,w-p.X-s.X,h)
			
		end
		ventana:GetPropertyChangedSignal("AbsolutePosition"):Connect(ajustar)
		ventana:GetPropertyChangedSignal("AbsoluteSize"):Connect(ajustar)
		fondo:GetPropertyChangedSignal("AbsoluteSize"):Connect(ajustar)
		ajustar()
		local borde=new("Frame",{Position=UDim2.fromOffset(6,6),Size=UDim2.new(1,-12,1,-12),BackgroundTransparency=1},fondo)
		filo(borde,ORO,4,0)
	end
	paisaje()
	letra(ventana,"Arrastra para girar",20,CREMA,0,563,1,32,TEXTO,Enum.TextXAlignment.Center)
	local perfil=marco(1120,634,364,92,"NOMBRE")
	letra(perfil,player.DisplayName,24,CREMA,0,54,1,36,TITULO,Enum.TextXAlignment.Center)
	local marca=letra(lienzo,"SHENKAI",100,ORO,365,1,.29,112,TITULO,Enum.TextXAlignment.Right)
	Tinta.rotula(marca)
	Tinta.rotula(letra(lienzo,"DB",100,rgb(248,62,45),812,1,.15,112,TITULO))
	esfera(new("Frame",{Position=UDim2.fromOffset(348,13),Size=UDim2.fromOffset(86,86),BackgroundTransparency=1},lienzo),4,2)

	local izq = new("Frame", {Position = UDim2.fromOffset(668, 121), Size = UDim2.new(0, 436, 0, 605), BackgroundTransparency = 1}, lienzo)
	local titulo = letra(izq, "", 58, CREMA, 16, 4, 0.94, 66, TITULO)
	local cabecera = new("Frame", {Name="Cabecera", BackgroundColor3=rgb(115,21,45), BorderSizePixel=0, Position=UDim2.fromOffset(0,3), Size=UDim2.new(0,436,0,66), ZIndex=0}, titulo.Parent)
	new("UIStroke", {Color=ORO, Thickness=2}, cabecera)
	Tinta.rotula(titulo)
	local pistaTxt = letra(izq, "", 20, GRIS, 2, 74, 1, 26)
	local caja = panel({Position = UDim2.fromOffset(0, 114), Size = UDim2.new(1, 0, 1, -114)}, izq)
	caja.BackgroundTransparency = 0.18
	new("UIStroke", {Color=ORO,Thickness=2},caja) -- el fondo es el lomo de Shenlong
	local subs = new("Frame", {Position = UDim2.fromOffset(14, 12), Size = UDim2.new(1, -28, 0, 42), BackgroundTransparency = 1}, caja)
	new("UIListLayout", {FillDirection = Enum.FillDirection.Horizontal, HorizontalFlex = Enum.UIFlexAlignment.Fill, Padding = UDim.new(0, 7), SortOrder = Enum.SortOrder.LayoutOrder}, subs)
	local lista = new("ScrollingFrame", {BackgroundTransparency = 1, BorderSizePixel = 0, ScrollBarThickness = 5, ScrollBarImageColor3 = ORO, CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.Y}, caja)
	local rejilla = new("UIGridLayout", {CellPadding = UDim2.fromOffset(10, 10), SortOrder = Enum.SortOrder.LayoutOrder}, lista)
	new("UIPadding", {PaddingLeft = UDim.new(0, 14), PaddingRight = UDim.new(0, 6), PaddingTop = UDim.new(0, 5), PaddingBottom = UDim.new(0, 10)}, lista)
	local pie = new("Frame", {AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 14, 1, -12), Size = UDim2.new(1, -28, 0, 0), BackgroundTransparency = 1}, caja)

	-- ═════ Siete esferas: los pasos ═════
	local barra=new("Frame",{Name="Pasos",BackgroundTransparency=1,Position=UDim2.fromOffset(9,65),Size=UDim2.fromOffset(232,530)},nav)
	-- Shenlong lleva las siete esferas en el lomo y se enciende según avanzas
	local dragon = Tinta.carga({AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.fromOffset(955, 63), Size = UDim2.fromOffset(515, 88), ZIndex = 0}, function() return abierto end, lienzo)
	dragon.ojoTam = 30
	dragon.tono(rgb(150, 158, 154), 1)

	-- ═════ Derecha: ficha de la raza y vista de las transformaciones ═════
	local ficha=panel({Position=UDim2.fromOffset(1120,124),Size=UDim2.fromOffset(364,494)},lienzo)
	new("UIPadding", {PaddingLeft = UDim.new(0, 20), PaddingRight = UDim.new(0, 18), PaddingTop = UDim.new(0, 12)}, ficha)
	ficha.BackgroundTransparency = 0.12
	new("UIStroke", {Color=ORO, Thickness=3}, ficha)
	new("Frame",{Position=UDim2.fromOffset(-19,-11),Size=UDim2.new(1,36,0,58),BackgroundColor3=rgb(115,21,45),BorderSizePixel=0,ZIndex=0},ficha) -- el fondo es el lomo
	local nombre = letra(ficha, "", 40, CREMA, 0, 0, 1, 44, TITULO)
	Tinta.rotula(nombre)
	local frase = letra(ficha, "", 19, CREMA, 0, 46, 1, 48)
	local barras = {}
	for i, n in ipairs({"Fuerza", "Ki", "Aguante", "Velocidad"}) do
		local y=113+(i-1)*43
		letra(ficha, n, 19, CREMA, 0, y, 0, 26).Size = UDim2.fromOffset(92, 26)
		local celdas={}
		for j=1,5 do
			celdas[j]=new("Frame",{Position=UDim2.fromOffset(104+(j-1)*43,y+2),Size=UDim2.fromOffset(36,22),Rotation=0,BackgroundColor3=TINTA3,BorderSizePixel=0},ficha)
			filo(celdas[j],TINTA,2,0)
		end
		barras[i]={pon=function(_,v) for j,c in ipairs(celdas) do c.BackgroundColor3=j<=math.round(v*5) and ORO or TINTA3 end end}
	end
	Tinta.rotula(letra(ficha, "VENTAJAS Y DESVENTAJAS", 19, ORO, 0, 294, 1, 26, TITULO))
	local rasgos = {}
	for i = 1, 4 do rasgos[i] = letra(ficha, "", 19, CREMA, 0, 330 + (i - 1) * 34, 1, 27) end
	local function verRaza()
		local r = razaDe()
		nombre.Text, frase.Text = (r.nombre:upper():gsub("í", "Í")), r.frase
		for i, n in ipairs(Razas.barras[r.id]) do
			barras[i].pon(1, 0)
			barras[i].pon(1, n / 5, 0.4 + i * 0.1)
		end
		for i, t in ipairs(rasgos) do
			local f = Razas.ficha[r.id][i]
			t.Text = f and ((f[2] and "▲  " or "▼  ") .. f[1]) or ""
			t.TextColor3 = f and f[2] and rgb(150, 200, 104) or rgb(240, 112, 84)
		end
	end
	local transf=panel({Position=UDim2.fromOffset(1120,124),Size=UDim2.fromOffset(364,494),Visible=false},lienzo)
	transf.BackgroundTransparency = 0.12
	new("UIStroke", {Color=ORO, Thickness=3}, transf)
	Tinta.rotula(letra(transf, "TRANSFORMACIONES", 26, CREMA, 18, 10, 0.88, 32, TITULO))
	letra(transf, "Mira cómo se te verá el pelo", 18, GRIS, 18, 40, 1, 24)
	local cajaF = new("Frame", {Position = UDim2.fromOffset(16, 74), Size = UDim2.new(1, -32, 1, -84), BackgroundTransparency = 1}, transf)
	new("UIGridLayout", {CellSize = UDim2.fromOffset(157, 124), CellPadding = UDim2.fromOffset(10, 10), SortOrder = Enum.SortOrder.LayoutOrder}, cajaF)

	-- ═════ Tarjetas y miniaturas ═════
	local refrescos, turno = {}, 0 -- refrescos: lo que cambia al elegir, sin rehacer la página · turno: cancela miniaturas de páginas ya cerradas
	local pintar, irA
	local function vista(padre, pos, mira, fov)
		local v = new("ViewportFrame", {Size = UDim2.new(1, 0, 1, -30), BackgroundTransparency = 1, Ambient = rgb(150, 150, 168), LightColor = rgb(255, 240, 220), LightDirection = V(0.7, -0.8, pos.Z > 0 and -0.9 or 0.9), ZIndex = 2}, padre)
		v.CurrentCamera = new("Camera", {FieldOfView = fov, CFrame = CFrame.lookAt(pos, mira)}, v)
		-- una vista fija no se vuelve a dibujar cuando terminan de llegar las texturas: se la despierta varias veces
		task.spawn(function()
			for k, t in ipairs({0.05, 0.08, 0.12, 0.2, 0.3, 0.45, 0.8, 1.5, 2.5, 4}) do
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
		local v = vista(padre, mirada and V(0, 0.05, -8.4) or V(2.4, 1.1, -8.2), V(0, mirada and 0.05 or 0.42, 0.2), mirada and 12 or 21)
		local cab = new("Part", {Size = V(2, 1, 1), Color = razaDe().piel[d.piel], Material = LISO}, nil)
		new("SpecialMesh", {MeshType = Enum.MeshType.Head, Scale = Vector3.one * 1.25}, cab)
		local mir = Personaje.MIRADAS[mirada or d.mirada]
		if mirada then -- de frente y con la cara como imagen: en el visor 3D tardaba segundos en salir
			local function capa(id, z) return new("ImageLabel", {AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.52), Size = UDim2.fromScale(0.7, 0.7), SizeConstraint = Enum.SizeConstraint.RelativeYY, BackgroundTransparency = 1, Image = id, ZIndex = z}, v) end
			capa(mir.cara, 3)
			local iris = capa(mir.iris, 4)
			iris.ImageColor3 = Personaje.COLOR_OJOS[d.colorOjos]:Lerp(BLANCO, 0.12)
			cab.Parent = v
			return nil, iris
		end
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
	local FONDO_T = rgb(58, 79, 115) -- gris cálido: se distinguen el pelo negro y la ropa oscura
	local function tarjeta(padre, orden, texto, elegida, alPulsar)
		local b = new("TextButton", {Name = "T" .. orden, LayoutOrder = orden, Text = "", AutoButtonColor = false, BackgroundTransparency = 1, BorderSizePixel = 0}, padre)
		-- placa plana con un foco de luz detrás de la miniatura; la elegida lleva filo de jade y el nombre sobre una placa
		local placa = Tinta.placa("placa", rgb(19, 39, 74), {Name = "Placa", ZIndex = 0}, b)
		local foco2 = new("ImageLabel", {Name = "Foco", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0.5, -12), Size = UDim2.new(1.05, 0, 1.05, 0), SizeConstraint = Enum.SizeConstraint.RelativeYY, BackgroundTransparency = 1, Image = "rbxassetid://99460286821467", ImageColor3 = FONDO_T, ImageTransparency = 0.1, ZIndex = 1}, b)
		local brasa = Tinta.placa("filo", rgb(210, 156, 48), {Name = "Filo", ZIndex = 5}, b)
		local laca = Tinta.placa("placa", ORO, {Name = "PlacaNombre", AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -4), Size = UDim2.new(1, -28, 0, 25), ZIndex = 3}, b)
		b.ClipsDescendants = true
		local talla = new("UIScale", {}, b)
		local t = new("TextLabel", {Name = "Texto", AnchorPoint = Vector2.new(0, 1), Position = UDim2.fromScale(0, 1), Size = UDim2.new(1, 0, 0, 32), BackgroundTransparency = 1, Text = texto, FontFace = TITULO, TextSize = 19, TextColor3 = CREMA, ZIndex = 4}, b)
		local trazo = new("UIStroke", {Color = TINTA, Thickness = 1.4, Transparency = 0.2}, t)
		local on
		local function poner()
			on = elegida()
			t.TextColor3 = on and TINTA or CREMA
			trazo.Enabled = not on
			laca.Visible, brasa.ImageColor3 = on, on and ORO or rgb(143, 111, 58)
		end
		poner()
		local function encima(si)
			tw(talla, 0.14, {Scale = si and 1.03 or 1})
			if on then return end
			placa.ImageColor3, brasa.ImageColor3 = si and rgb(41, 71, 119) or rgb(19, 39, 74), si and CREMA or rgb(143, 111, 58)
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
			anima.hacer("poder")
			rotular(true)
			verRaza()
			pintar(true)
		else
			sonar("tocar")
			if k == "colorAura" then estallar(false) end
			if k == "cuerpo" or k == "camisa" or k == "tipo" then anima.hacer("poder") end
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
				if f.id then anima.hacer("poder") end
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
				if campo == "camisa" and i == 8 and d.sexo == 2 then continue end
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
			letra(pie, x[1], 18, GRIS, 0, y, 0.5, 26, TITULO)
			local v = letra(pie, "", 19, CREMA, 0, y, 1, 26, TITULO, Enum.TextXAlignment.Right)
			local caja2 = new("Frame", {Position = UDim2.fromOffset(0, y + 28), Size = UDim2.new(1, 0, 0, 42), BackgroundTransparency = 1}, pie)
			for i = 1, 7 do
				local b = new("TextButton", {Name = campo .. i, Position = UDim2.new((i - 1) / 7, 3, 0, 0), Size = UDim2.new(1 / 7, -6, 1, 0), BackgroundTransparency = 1, Text = ""}, caja2)
				local q = new("Frame", {AnchorPoint = Vector2.new(0, 1), Position = UDim2.fromScale(0, 1), Size = UDim2.new(1, 0, 0, 12 + i * 4), BorderSizePixel = 0, BackgroundColor3 = BLANCO}, b)
				local s = filo(q, CREMA, 2)
				local function poner()
					local n = d[campo]
					q.BackgroundColor3 = i <= n and ORO or TINTA3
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
		{"Raza", "ELIGE TU RAZA", "Cada una pelea distinto: mira su ficha", {{sexo = true, celda = {193, 146}, color = {"piel", function() return razaDe().piel end}, rehacerAlColor = true, pintar = function()
			for i, r in ipairs(Personaje.RAZAS) do
				miniCuerpo(opcion(i, r.nombre, "raza"), i == d.raza and {cabeza = 1, espalda = 1, cuerpo = 1} or {raza = i, piel = 1, cabeza = 1, espalda = 1, cuerpo = 1, rasgo = 1, craneo = 1, marca = 1, colorRasgo = 1, colorMarca = 1}, V(2.6, 2, -9), V(0, 1.6, 0), 27)
			end
		end}}},
		{"Cuerpo", "TU CUERPO", "Sexo, tipo, alto y ancho. Solo cambia el aspecto", {{sexo = true, celda = {125, 134}, pie = medidas, pintar = function()
			for i, it in ipairs(Personaje.CUERPOS) do
				miniCuerpo(opcion(i, it.nombre, "tipo"), {tipo = i, alto = 4, ancho = 4, espalda = 1}, V(3, 0.8, -12), V(0, 0.1, 0), 34)
			end
		end}}},
		{"Pelo", "TU PEINADO", "Míralo también transformado, a la derecha", {}, {}},
		{"Cara", "TU MIRADA", "La cara y el color de los ojos", {{celda = {193, 142}, color = {"colorOjos", Personaje.COLOR_OJOS}, pintar = function()
			for i, it in ipairs(Personaje.MIRADAS) do
				if not (Personaje.ofrece(d.sexo, "mirada", i) or d.mirada == i) then continue end
				local _, iris = miniCabeza(opcion(i, it.nombre, "mirada"), nil, nil, i)
				table.insert(refrescos, function() iris.ImageColor3 = Personaje.COLOR_OJOS[d.colorOjos]:Lerp(BLANCO, 0.12) end)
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
			local filas = {{"Raza", r.nombre, 1}, {"Sexo", Personaje.SEXOS[d.sexo], 2}, {"Cuerpo", Personaje.CUERPOS[d.tipo].nombre, 2}}
			if r.pelo then table.insert(filas, {"Peinado", Personaje.PELOS[d.pelo].nombre, 3, Personaje.PELOS[d.pelo].grupo}) end
			for k, e in ipairs(Personaje.EXTRAS[r.id] or {}) do table.insert(filas, {e.tab, e[d[e.campo]], 3, r.pelo and #Personaje.GRUPOS_PELO + k or k}) end
			for _, f in ipairs({{"Mirada", Personaje.MIRADAS[d.mirada].nombre, 4}, {"Arriba", Personaje.CAMISAS[d.camisa].nombre, 5, 1}, {"Pantalón", Personaje.PANTALONES[d.pantalon].nombre, 5, 2},
				{"En la cabeza", Personaje.CABEZA[d.cabeza].nombre, 6, 1}, {"En la espalda", Personaje.ESPALDA[d.espalda].nombre, 6, 2}, {"En el cuerpo", Personaje.CUERPO[d.cuerpo].nombre, 6, 3}, {"Aura", NOMBRES_AURA[d.colorAura], 6, 4}}) do table.insert(filas, f) end
			for i, f in ipairs(filas) do
				local b = tarjeta(lista, i, "", function() return false end, function() grupo[f[3]] = f[4] or grupo[f[3]] irA(f[3]) end)
				b.Texto:Destroy()
				b.Foco:Destroy()
				letra(b, f[1], 20, GRIS, 20, 0, 0.4, 48).ZIndex = 4
				local v = letra(b, f[2], 22, CREMA, 0, 0, 1, 48, TITULO, Enum.TextXAlignment.Right)
				v.Size, v.ZIndex = UDim2.new(1, -20, 1, 0), 4
			end
		end}}},
	}
	-- el paso 3 depende de la raza: peinados por grupos y, después, sus rasgos propios
	local PELOS = {}
	for g in ipairs(Personaje.GRUPOS_PELO) do
		PELOS[g] = {celda = {125, 134}, color = {"colorPelo", Personaje.COLOR_PELO}, pintar = function()
			for i, it in ipairs(Personaje.PELOS) do
				if it.grupo == g and (Personaje.ofrece(d.sexo, "pelo", i) or d.pelo == i) then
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
		titulo.Text, pistaTxt.Text = P[2], P[3]
		titulo.TextSize = 50
		if paso == 7 then -- al final, tu nombre
			titulo.Text = Tinta.mayus(player.DisplayName)
			titulo.TextSize = math.floor(58 * math.min(1, 15 / utf8.len(player.DisplayName)))
		end
		local antes = lista.CanvasPosition
		for _, c in ipairs({lista, subs, pie}) do for _, o in ipairs(c:GetChildren()) do if o:IsA("GuiObject") then o:Destroy() end end end
		-- pestañas de la página
		if not quieto then -- de espaldas para ver capas y espadas; de frente en lo demás
			local meta = (paso == 6 and g == 2 or pag.detras) and math.pi + 0.45 or 0.35
			giro = meta + math.floor((giro - meta) / (2 * math.pi) + 0.5) * 2 * math.pi
		end
		local conSubs = pag.sexo or P[5] ~= nil and #P[5] > 1
		subs.Visible = conSubs
		if pag.sexo then
			for i, n in ipairs(Personaje.SEXOS) do
				local on = d.sexo == i
				local b = new("TextButton", {Name = "Sexo" .. i, LayoutOrder = i, Size = UDim2.new(0, 60, 1, 0), BackgroundColor3 = on and JADE or TINTA2, Text = n, FontFace = TITULO, TextSize = 20, TextColor3 = on and CREMA or GRIS, BorderSizePixel = 0}, subs)
				Tinta.corte(b, {templo = true})
				b.Activated:Connect(function()
					if d.sexo == i then return end
					-- el cuerpo es el mismo: solo cambian el pelo y la cara, si los que lleva no son de los que se ofrecen
					local a = i == 2 and {29, 5} or {2, 1}
					if not Personaje.ofrece(i, "pelo", d.pelo) or i == 2 and d.pelo == 2 then d.pelo = a[1] grupo[3] = Personaje.PELOS[d.pelo].grupo end
					if not Personaje.ofrece(i, "mirada", d.mirada) then d.mirada = a[2] end
					if i == 2 and d.camisa == 8 then d.camisa = 7 end
					cambiar("sexo", i)
					estallar(true)
					anima.hacer("poder")
					pintar(true)
				end)
			end
		elseif conSubs then
			for i, n in ipairs(P[5]) do
				local on = i == g
				local b = new("TextButton", {Name = "Sub" .. i, LayoutOrder = i, Size = UDim2.new(0, 60, 1, 0), BackgroundColor3 = on and JADE or TINTA2, Text = n, FontFace = TITULO, TextSize = #P[5] > 4 and 17 or 20, TextColor3 = on and CREMA or GRIS, BorderSizePixel = 0}, subs)
				Tinta.corte(b, {templo = true})
				b.Activated:Connect(function()
					if g == i then return end
					grupo[paso] = i
					posarPaso()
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
			letra(pie, paso == 1 and "COLOR DE PIEL" or "COLOR", 18, GRIS, 0, 0, 1, 26, TITULO)
			local f = new("Frame", {Position = UDim2.fromOffset(2, 30), Size = UDim2.new(1, 0, 1, -30), BackgroundTransparency = 1}, pie)
			new("UIGridLayout", {CellSize = UDim2.fromOffset(41, 41), CellPadding = UDim2.fromOffset(10, 7), SortOrder = Enum.SortOrder.LayoutOrder}, f)
			for i, c in ipairs(cols) do
				local b = new("TextButton", {Name = "Color" .. i, LayoutOrder = i, BackgroundColor3 = c or Personaje.colorNatural(d, campo), Text = c and "" or "RAZA", FontFace = TITULO, TextSize = 13, TextColor3 = BLANCO, TextStrokeTransparency = 0.4, BorderSizePixel = 0}, f)
				local s = filo(b, CREMA, 3, 1)
				local function poner() s.Transparency = d[campo] == i and 0 or 1 end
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

		transf.Visible = paso == 3 and razaDe().pelo and not pag.rasgo
		ficha.Visible = not transf.Visible
		cartelGui.Enabled = false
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
			b.texto.TextColor3,b.texto.TextSize=on and TINTA or CREMA,29
			b.texto.Parent.BackgroundColor3=on and ORO or TINTA2
			b.halo.Transparency = on and 0 or 1
		end
		dragon.pon(paso == 7 and 1 or 0.08 + (paso - 0.5) / 7 * 0.8, 0.5)
		atras.Visible = paso > 1 or desdeMenu == true
		atrasTxt.Text = paso > 1 and "ATRÁS" or "MENÚ"
		siguiente.Text = paso == 7 and "¡EMPEZAR!" or "SIGUIENTE"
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
		posarPaso()
		if p == 7 then estallar(true) anima.hacer("victoria") end
		pintar()
	end
	for i, p in ipairs(PASOS) do
		local b=new("TextButton",{Name="Paso"..i,AutoButtonColor=false,Position=UDim2.fromOffset(0,(i-1)*76),Size=UDim2.fromOffset(232,69),BackgroundColor3=TINTA2,BorderSizePixel=0,Text=""},barra)
		local bola = new("Frame", {AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(37, 34), Size = UDim2.fromOffset(42, 42), BackgroundTransparency = 1}, b)
		local cristal = esfera(bola, i, 2)
		local velo = new("Frame", {Size = UDim2.fromScale(1, 1), BackgroundColor3 = rgb(16, 14, 24), BorderSizePixel = 0, ZIndex = 6}, bola)
		redondo(velo)
		bolas[i] = {bola = bola, velo = velo, halo = filo(cristal, CREMA, 3, 1, true), texto = letra(b, p[1], 20, GRIS, 76, 0, .66, 69, TITULO, Enum.TextXAlignment.Left)}
		bolas[i].texto.TextStrokeTransparency=1
		b.Activated:Connect(function() irA(i) end)
	end

	-- ═════ Botones de abajo ═════
	local abajo = new("Frame", {Name="Acciones", AnchorPoint = Vector2.new(1, 1), Position = UDim2.new(1, -24, 1, -14), Size = UDim2.fromOffset(1450, 76), BackgroundTransparency = 1}, lienzo)
	new("UIListLayout", {FillDirection = Enum.FillDirection.Horizontal, HorizontalAlignment = Enum.HorizontalAlignment.Center, VerticalAlignment = Enum.VerticalAlignment.Center, Padding = UDim.new(0, 32), SortOrder = Enum.SortOrder.LayoutOrder}, abajo)
	local function boton(orden, txt, ancho, a, tam)
		local o = new("TextButton", {Name = "Boton" .. orden, LayoutOrder = orden, Size = UDim2.fromOffset(ancho, orden == 4 and 60 or 50), BackgroundColor3 = a, Text = "", BorderSizePixel = 0}, abajo)
		local piezas = Tinta.corte(o, orden == 4 and {templo = true, bola = 4, color = rgb(255, 210, 32)} or {templo=true,color=orden==1 and rgb(119,23,43) or rgb(19,66,127)})
		if orden == 4 then 			piezas.brasa.ImageColor3 = rgb(255, 230, 105)
			o.MouseEnter:Connect(function() tw(piezas.brasa, 0.15, {ImageTransparency = 0}) end)
			o.MouseLeave:Connect(function() tw(piezas.brasa, 0.15, {ImageTransparency = 1}) end)
		end
		return o, Tinta.rotula(new("TextLabel", {Position = UDim2.fromOffset(orden == 4 and 66 or 8, 0), Size = UDim2.new(1, orden == 4 and -78 or -16, 1, 0), BackgroundTransparency = 1, Text = txt, FontFace = TITULO, TextSize = tam, TextColor3 = orden == 4 and TINTA or CREMA, ZIndex = 4}, o))
	end
	atras, atrasTxt = boton(1, "ATRÁS", 260, TINTA2, 21)
	local azar = boton(2, "AL AZAR", 260, TINTA2, 21)
	local bPose = boton(3, "POSE", 260, TINTA2, 21)
	bSig, siguiente = boton(4, "", 320, JADE, 29)
	aviso = new("TextLabel", {AnchorPoint = Vector2.new(1, 1), Position = UDim2.new(1, -26, 1, -80), Size = UDim2.fromOffset(420, 24), BackgroundTransparency = 1, Text = "", FontFace = TEXTO, TextSize = 19, TextColor3 = rgb(255, 160, 130), TextXAlignment = Enum.TextXAlignment.Right}, lienzo)
	verRaza()
	rotular(false)
	pintar()
	azar.Activated:Connect(function()
		if enviando then return end
		d = Personaje.alAzar()
		grupo[3] = razaDe().pelo and Personaje.PELOS[d.pelo].grupo or 1
		vestir()
		sonar("raza")
		estallar(false)
		anima.hacer("poder")
		rotular(true)
		verRaza()
		pintar()
	end)
	local gesto = 0
	bPose.Activated:Connect(function()
		gesto = gesto % #GESTOS + 1
		sonar("tocar")
		anima.hacer(GESTOS[gesto])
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
		local cerca = entero and (16.5*cam.ViewportSize.Y/(840*escala.Scale)) * (0.35 + 0.65 * talla) or (paso == 3 and 12.8 or 10.2)*cam.ViewportSize.Y/(840*escala.Scale)
		local mira = entero and 3.65 * talla or altoCab + (paso == 3 and 0.8 or 0.48)
		local k = 1 - math.exp(-(os.clock() - t0 < 1.6 and 2.6 or 6) * dt)
		foco += (mira - foco) * k
		dist += (cerca + lejos - dist) * k
		giroVer += (giro - giroVer) * (1 - math.exp(-12 * dt))
		local v = cam.ViewportSize
		-- el guerrero queda en el centro del hueco entre el panel y la ficha
		local hueco=(ventana.AbsolutePosition.X+ventana.AbsoluteSize.X*.5-v.X*.5)/v.Y
		lado += (hueco - lado) * k
		cam.CameraType, cam.FieldOfView = Enum.CameraType.Scriptable, 45
		local corre = lado * 2 * dist * math.tan(math.rad(22.5))
		cam.CFrame = CFrame.lookAt((BASE * CFrame.new(corre, foco + 0.35, -dist)).Position, (BASE * CFrame.new(corre, foco, 0)).Position)
		cam.Focus = BASE
		temblor = math.max(temblor - dt * 1.6, 0)
		if temblor > 0 and not GuiService.ReducedMotionEnabled then cam.CFrame *= CFrame.new(math.sin(os.clock() * 61) * temblor * 0.1, math.cos(os.clock() * 53) * temblor * 0.1, 0) end
		if UIS.PreferredInput == Enum.PreferredInput.KeyboardAndMouse then -- sigue el ratón con la mirada
			local r, q = UIS:GetMouseLocation(), 1 - math.exp(-5 * dt)
			anima.miraX += (math.clamp(r.X / v.X - 0.5, -0.5, 0.5) * 40 - anima.miraX) * q
			anima.miraY += (math.clamp(r.Y / v.Y - 0.5, -0.5, 0.5) * 20 - anima.miraY) * q
		end
		local apoyo = anima.mover(dt, os.clock())
		m:PivotTo(BASE * CFrame.new(0, 0.18 + alto + apoyo, 0) * CFA(0, giroVer, 0))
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
		anima.parar()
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
		anima.hacer("victoria")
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
