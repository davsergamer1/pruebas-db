--[[
EscenarioGuerrero (ModuleScript, solo cliente): el altar de Shenlong en plena tormenta, donde se enseña al guerrero.
Columnas de basalto (RasgosPersonaje.basalto_*, esculpidas con ServerStorage.TallerBasalto) y las siete esferas encendidas detrás.
La usan la pantalla de carga, el menú principal y el creador, uno cada vez.
  local e = Escenario.abrir(nombre)   monta el decorado y pone su luz (guarda la del mapa)
  e.base            CFrame del centro del suelo; el frente del guerrero mira a -Z y a él le da el sol
  e.pintar(c, n)    color del aura y cuántas llamas por segundo
  e.estallar(si)    golpe de aura
  e.mover(dist)     cada fotograma: rocas que flotan y enfoque a esa distancia
  e.cerrar()        lo quita todo y devuelve la luz
]]
local Lighting = game:GetService("Lighting")
local TweenService = game:GetService("TweenService")
local rgb, V, CFA = Color3.fromRGB, Vector3.new, CFrame.Angles
local ALTURA = 3400
local LUZ = {ClockTime = 15.9, Brightness = 1.15, ExposureCompensation = -0.12, Ambient = rgb(50, 66, 64), OutdoorAmbient = rgb(66, 88, 84), EnvironmentDiffuseScale = 0.12, EnvironmentSpecularScale = 0.35, ShadowSoftness = 0.2}
local AIRE = {Color = rgb(74, 104, 98), Decay = rgb(24, 44, 42), Haze = 2.6, Glare = 0, Density = 0.4, Offset = 0}
local NUBES = {Cover = 0.93, Density = 0.95, Color = rgb(44, 60, 58), Enabled = true}
local BLANCO = Color3.new(1, 1, 1)

local function new(c, p, padre)
	local o = Instance.new(c)
	for k, v in pairs(p) do o[k] = v end
	o.Parent = padre
	return o
end
local function NS(...)
	local a, t = {...}, {}
	for i = 1, #a, 2 do t[#t + 1] = NumberSequenceKeypoint.new(a[i], a[i + 1]) end
	return NumberSequence.new(t)
end

local Escenario = {}
function Escenario.abrir(nombre)
	local e = {}
	-- ═════ Luz ═════ el decorado se gira para que el sol le dé al guerrero de tres cuartos
	local antes, aireAntes = {}, {}
	for k, v in pairs(LUZ) do antes[k] = Lighting[k] Lighting[k] = v end
	local aire = Lighting:FindFirstChildOfClass("Atmosphere")
	if aire then for k, v in pairs(AIRE) do aireAntes[k] = aire[k] aire[k] = v end end
	local cielo, cieloAntes = workspace.Terrain:FindFirstChildOfClass("Clouds"), {} -- que la lluvia del mapa no lo nuble
	if cielo then for k, v in pairs(NUBES) do cieloAntes[k] = cielo[k] cielo[k] = v end end
	local grado = Lighting:FindFirstChild("CieloVivo") -- tinte de la hora del mapa
	local tinte = grado and grado.TintColor
	if grado then grado.TintColor = BLANCO end
	local desenfoque = new("DepthOfFieldEffect", {Name = "EnfoqueGuerrero", FarIntensity = 0.22, NearIntensity = 0, FocusDistance = 14, InFocusRadius = 14}, Lighting)
	local tono = new("ColorCorrectionEffect", {Name = "TonoGuerrero", Contrast = 0.12, Saturation = 0.04, TintColor = rgb(240, 252, 246)}, Lighting)
	local sol = Lighting:GetSunDirection()
	local frente = CFA(0, math.rad(38), 0) * V(sol.X, 0, sol.Z).Unit
	local BASE = CFrame.lookAt(V(0, ALTURA, 0), V(0, ALTURA, 0) + frente)
	e.base = BASE

	-- ═════ Roca y plataforma ═════
	local carpeta = new("Folder", {Name = nombre}, nil)
	e.carpeta = carpeta
	local CIL, PIE, M = Enum.PartType.Cylinder, CFA(0, 0, math.pi / 2), Enum.Material
	local function pieza(s, cf, col, mat, forma, variante)
		local p = new("Part", {Anchored = true, CanCollide = false, CanQuery = false, CanTouch = false, Size = s, CFrame = BASE * cf, Color = col, Material = mat, TopSurface = 0, BottomSurface = 0}, nil)
		if forma then p.Shape = forma end
		if variante then p.MaterialVariant = variante end -- si el lugar no la tiene, queda el material normal
		p.Parent = carpeta
		return p
	end
	-- rocas esculpidas (RasgosPersonaje.basalto_*). t = tamaño respecto a la malla; cf = dónde cae su origen
	local moldes = game:GetService("ReplicatedStorage"):WaitForChild("RasgosPersonaje")
	local function roca(n, t, cf, col)
		local r = moldes:WaitForChild(n):Clone()
		r.Size *= t
		r.Color, r.CFrame = col or r.Color, BASE * cf * CFrame.new(r:GetAttribute("Centro") * t)
		r.CanQuery, r.CanTouch = false, false
		r.Parent = carpeta
		return r
	end
	-- suelo de pizarra mojada con cantos de jade
	pieza(V(1.2, 18, 18), CFrame.new(0, -0.78, 0) * PIE, rgb(96, 104, 104), M.Slate, CIL, "HD_Pizarra")
	pieza(V(1, 16.2, 16.2), CFrame.new(0, -0.5, 0) * PIE, rgb(26, 74, 54), M.Metal, CIL).Reflectance = 0.12
	pieza(V(1, 15.8, 15.8), CFrame.new(0, -0.46, 0) * PIE, rgb(74, 82, 82), M.Slate, CIL, "HD_Pizarra").Reflectance = 0.08
	pieza(V(1, 9.5, 9.5), CFrame.new(0, -0.44, 0) * PIE, rgb(26, 74, 54), M.Metal, CIL).Reflectance = 0.12
	local anillo = pieza(V(1, 9.1, 9.1), CFrame.new(0, -0.43, 0) * PIE, BLANCO, M.Neon, CIL)
	pieza(V(1, 8.96, 8.96), CFrame.new(0, -0.41, 0) * PIE, rgb(58, 66, 66), M.Marble, CIL, "HD_Marmol").Reflectance = 0.2
	-- charco de luz del aura bajo los pies
	local charco = pieza(V(12, 0.05, 12), CFrame.new(0, 0.11, 0), BLANCO, M.SmoothPlastic)
	charco.Transparency, charco.CastShadow = 1, false
	local luzSuelo = new("Decal", {Texture = "rbxassetid://99460286821467", Face = Enum.NormalId.Top, Transparency = 0.74}, charco)
	for i = 0, 11 do -- juntas de la plataforma
		local a = i * math.pi / 6
		pieza(V(0.07, 0.04, 3.4), CFA(0, a, 0) * CFrame.new(0, 0.045, 6.1), rgb(30, 84, 60), M.Metal)
	end
	roca("basalto_isla", 1, CFrame.new(0, 1.15, 0))
	-- las siete esferas, flotando en arco por detrás del guerrero
	local esferas = {}
	for n, alto in ipairs({3.1, 1.7, 2.6, 1.2, 2.4, 1.6, 3.4}) do
		local a = math.rad((n - 4) * 21)
		local cf = CFrame.new(math.sin(a) * 7.7, alto, math.cos(a) * 7.7) * CFA(0, n, 0)
		local b = pieza(V(1.25, 1.25, 1.25), cf * CFrame.new(0, 0.62, 0), rgb(236, 118, 14), M.Glass, Enum.PartType.Ball)
		b.Transparency, b.Reflectance, b.CastShadow = 0.1, 0.15, false
		local luz = new("PointLight", {Color = rgb(255, 160, 60), Range = 7, Brightness = 0.9}, b)
		local cara = new("BillboardGui", {Size = UDim2.fromScale(1.25, 1.25), StudsOffset = V(0, 0, 0.7), LightInfluence = 0, MaxDistance = 200}, b)
		local aro = n >= 6 and n - 1 or n
		local tam, r = n == 1 and 0.46 or (n <= 3 and 0.34 or 0.27), n == 1 and 0 or (n <= 3 and 0.19 or 0.25)
		local function estrella(x, y)
			new("TextLabel", {AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(x, y), Size = UDim2.fromScale(tam, tam), BackgroundTransparency = 1, Text = "★", TextScaled = true, Font = Enum.Font.GothamBold, TextColor3 = rgb(150, 14, 10)}, cara)
		end
		for i = 0, aro - 1 do
			local g = -math.pi / 2 + i / aro * math.pi * 2 + ((n == 2 and math.pi / 2) or (n == 4 and math.pi / 4) or 0)
			estrella(0.5 + math.cos(g) * r, 0.5 + math.sin(g) * r)
		end
		if n >= 6 then estrella(0.5, 0.5) end
		local halo = new("ParticleEmitter", {Texture = "rbxasset://textures/particles/sparkles_main.dds", Color = ColorSequence.new(rgb(255, 150, 40)), Size = NS(0, 2.3, 1, 2.3), Transparency = NS(0, 1, 0.5, 0.78, 1, 1), Lifetime = NumberRange.new(1.6), Speed = NumberRange.new(0), Rate = 2,
			LockedToPart = true, LightEmission = 1, LightInfluence = 0, ZOffset = -0.8}, b)
		esferas[n] = {b, luz, b.CFrame}
	end
	-- farallones que salen de la bruma: {x, y, z, tamaño}. Dejan libre el centro, por donde pasa Shenlong
	for i, q in ipairs({{-30, -34, 44, 0.8}, {40, -36, 60, 0.95}, {-62, -26, 150, 1.5}, {-128, -10, 130, 1.9}, {-96, -4, 215, 2.6}, {-22, -48, 180, 1.7}, {34, -36, 215, 2.1}, {92, -12, 170, 2.2}, {138, -8, 120, 1.7}, {158, 6, 230, 3.1}, {-178, 6, 215, 3.0}, {74, -52, 104, 1.4}}) do
		roca("basalto_aguja", q[4], CFrame.new(q[1], q[2], q[3]) * CFA(0.05 * math.sin(i * 5), i * 1.9, 0.05 * math.cos(i * 3))).CastShadow = false
	end
	-- relámpagos a lo lejos: iluminan las nubes por detrás de los farallones
	local calma = game:GetService("GuiService").ReducedMotionEnabled
	local function rayo()
		local p, partes = V(math.random(-150, 150), 120, math.random(230, 300)), {}
		local function tramo(a, b, g)
			local t = pieza(V(g, g, (b - a).Magnitude + g), CFrame.lookAt(a:Lerp(b, 0.5), b), rgb(206, 255, 232), M.Neon)
			t.CastShadow = false
			partes[#partes + 1] = t
		end
		for i = 1, 11 do
			local q = p + V(math.random(-11, 11), -math.random(9, 17), math.random(-4, 4))
			tramo(p, q, 1.25 - i * 0.07)
			if i % 4 == 2 then
				local r = q + V(math.random(-22, 22), -math.random(8, 16), 0)
				tramo(q, r, 0.5) tramo(r, r + V(math.random(-10, 10), -math.random(8, 14), 0), 0.3)
			end
			p = q
		end
		if cielo then
			cielo.Color = rgb(116, 164, 150)
			TweenService:Create(cielo, TweenInfo.new(0.7), {Color = NUBES.Color}):Play()
		end
		tono.Brightness = 0.05
		TweenService:Create(tono, TweenInfo.new(0.45), {Brightness = 0}):Play()
		for _, t in ipairs(partes) do TweenService:Create(t, TweenInfo.new(0.5, Enum.EasingStyle.Quad, Enum.EasingDirection.In), {Transparency = 1}):Play() end
		task.wait(0.55)
		for _, t in ipairs(partes) do t:Destroy() end
	end
	if not calma then task.spawn(function()
		task.wait(1.2)
		while carpeta.Parent do
			rayo()
			task.wait(3 + math.random() * 5)
		end
	end) end
	local function invisible(s, cf) local p = pieza(s, cf, Color3.new(), M.SmoothPlastic) p.Transparency, p.CastShadow = 1, false return p end
	-- mar de nubes por debajo
	local nubes = new("ParticleEmitter", {Texture = "rbxasset://textures/particles/smoke_main.dds", Rate = 5, Lifetime = NumberRange.new(16, 20), Speed = NumberRange.new(0.5, 1.5), SpreadAngle = Vector2.new(180, 10), Rotation = NumberRange.new(0, 360), RotSpeed = NumberRange.new(-2, 2),
		Shape = Enum.ParticleEmitterShape.Box, ShapeStyle = Enum.ParticleEmitterShapeStyle.Volume, Size = NS(0, 60, 1, 78), Transparency = NS(0, 1, 0.12, 0.42, 0.85, 0.42, 1, 1), Color = ColorSequence.new(rgb(104, 138, 130), rgb(70, 98, 94)), LightEmission = 0, LightInfluence = 0.15},
		invisible(V(420, 14, 260), CFrame.new(0, -62, 160)))
	-- foco propio de frente: el motor calcula el sol distinto según la calidad de imagen, y sin esto el guerrero se apagaba a los segundos
	-- relleno suave en la cara y dos contraluces del color del aura que recortan la silueta
	new("PointLight", {Color = rgb(255, 240, 224), Brightness = 0.75, Range = 24}, invisible(V(0.2, 0.2, 0.2), CFrame.new(5, 4.5, -8)))
	local contras = {}
	for i, x in ipairs({-5, 5}) do
		contras[i] = new("SpotLight", {Range = 24, Angle = 60, Brightness = 1,  Face = Enum.NormalId.Front}, invisible(V(0.2, 0.2, 0.2), CFrame.lookAt(V(x, 6, 5.5), V(0, 4, 0))))
	end

	-- ═════ Aura ═════
	local suelo = invisible(V(6, 0.2, 6), CFrame.new(0, 0.3, 0))
	local luzAura = new("PointLight", {Brightness = 0.7, Range = 12}, suelo)
	local chispas = new("ParticleEmitter", {Texture = "rbxasset://textures/particles/sparkles_main.dds", Rate = 14, Lifetime = NumberRange.new(2, 3.5), Speed = NumberRange.new(1.2, 3), SpreadAngle = Vector2.new(8, 8), EmissionDirection = Enum.NormalId.Top,
		Size = NS(0, 0, 0.3, 0.11, 1, 0), LightEmission = 1, LightInfluence = 0}, suelo)
	-- el aura arde detrás, para no tapar al guerrero
	local llama = new("ParticleEmitter", {Texture = "rbxassetid://100742153418449", FlipbookLayout = Enum.ParticleFlipbookLayout.Grid2x2, FlipbookMode = Enum.ParticleFlipbookMode.Random, Orientation = Enum.ParticleOrientation.VelocityParallel, Rotation = NumberRange.new(-90),
		EmissionDirection = Enum.NormalId.Top, Lifetime = NumberRange.new(0.5, 0.85), Speed = NumberRange.new(6, 11), SpreadAngle = Vector2.new(7, 3), Acceleration = V(0, 5, 0), Drag = 0.6, Rate = 0,
		Size = NS(0, 3.4, 0.4, 6, 1, 1), Transparency = NS(0, 1, 0.15, 0.55, 0.6, 0.72, 1, 1), LightEmission = 0.35, LightInfluence = 0}, invisible(V(2.6, 0.4, 0.6), CFrame.new(0, 1, 1.5)))
	-- bruma baja teñida por el aura, que envuelve los pies
	local bruma = new("ParticleEmitter", {Texture = "rbxasset://textures/particles/smoke_main.dds", Shape = Enum.ParticleEmitterShape.Cylinder, ShapeStyle = Enum.ParticleEmitterShapeStyle.Surface, EmissionDirection = Enum.NormalId.Top, Lifetime = NumberRange.new(2.5, 4), Speed = NumberRange.new(0.2, 0.7), Rotation = NumberRange.new(0, 360), RotSpeed = NumberRange.new(-14, 14),
		Rate = 9, Size = NS(0, 2.4, 1, 4.6), Transparency = NS(0, 1, 0.3, 0.84, 0.7, 0.88, 1, 1), LightEmission = 0.4, LightInfluence = 0.3}, invisible(V(9, 0.4, 9), CFrame.new(0, 0.5, 0.5)))
	local rocas = {} -- siempre por detrás: delante tapaban al guerrero
	for i = 1, 7 do
		local t = 0.45 + (i * 37 % 10) / 12
		rocas[i] = {roca("basalto_trozo", t * 0.5, CFrame.new()), i / 7 * math.pi * 2, 13 + (i % 3) * 3, -1 + (i * 5 % 7) * 1.5}
	end
	carpeta.Parent = workspace
	nubes:Emit(70)

	function e.pintar(c, fuego)
		anillo.Color, luzAura.Color, chispas.Color, llama.Color = c, c, ColorSequence.new(c), ColorSequence.new(c:Lerp(BLANCO, 0.25), c)
		for _, l in ipairs(contras) do l.Color = c:Lerp(BLANCO, 0.35) end
		luzSuelo.Color3, bruma.Color = c, ColorSequence.new(c:Lerp(BLANCO, 0.5))
		llama.Rate = fuego or 0
	end
	function e.estallar(fuerte)
		llama:Emit(fuerte and 16 or 7)
		chispas:Emit(30)
		luzAura.Brightness = 3.5
		TweenService:Create(luzAura, TweenInfo.new(0.9), {Brightness = 0.7}):Play()
	end
	local t0 = os.clock()
	function e.mover(dist)
		for k, v in pairs(LUZ) do if Lighting[k] ~= v then Lighting[k] = v end end -- el cielo del mapa puede seguir a medio cambio
		local t = os.clock() - t0
		for i, r in ipairs(rocas) do
			local g = r[2] + t * 0.09
			r[1].CFrame = BASE * CFrame.new(math.cos(g) * r[3], r[4] + math.sin(t * 0.7 + i) * 0.35, math.abs(math.sin(g)) * r[3] * 0.9 + 9) * CFA(g * 2, g * 3 + i, i)
		end
		for i, b in ipairs(esferas) do b[2].Brightness, b[1].CFrame = 0.9 + 0.5 * math.sin(t * 1.8 + i * 0.6), b[3] + V(0, 0.16 * math.sin(t * 1.1 + i * 1.3), 0) end -- laten y flotan una detrás de otra
		desenfoque.FocusDistance = dist
	end
	-- otro script (el modo de gráficos) puede tocar la luz con esto abierto
	function e.reponerLuz() for k, v in pairs(LUZ) do Lighting[k] = v end end
	function e.cerrar()
		carpeta:Destroy()
		desenfoque:Destroy()
		tono:Destroy()
		for k, v in pairs(antes) do Lighting[k] = v end
		if aire then for k, v in pairs(aireAntes) do aire[k] = v end end
		if cielo then for k, v in pairs(cieloAntes) do cielo[k] = v end end
		if grado then grado.TintColor = tinte end
	end
	return e
end
return Escenario
