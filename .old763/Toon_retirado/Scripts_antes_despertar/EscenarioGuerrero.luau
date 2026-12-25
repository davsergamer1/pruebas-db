--[[
EscenarioGuerrero (ModuleScript, solo cliente): la roca flotante sobre el cielo donde se enseña al guerrero.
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
local LUZ = {ClockTime = 15.9, Brightness = 1.5, ExposureCompensation = -0.06, Ambient = rgb(84, 80, 92), OutdoorAmbient = rgb(128, 118, 130), EnvironmentDiffuseScale = 0.35, EnvironmentSpecularScale = 0.7}
local AIRE = {Color = rgb(255, 214, 178), Decay = rgb(236, 150, 116), Haze = 1.2, Glare = 0.15, Density = 0.3, Offset = 0.1}
local NUBES = {Cover = 0.52, Density = 0.6, Color = rgb(255, 238, 228), Enabled = true}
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
	-- rocas esculpidas (RasgosPersonaje.roca_*). t = tamaño respecto a la malla
	local moldes = game:GetService("ReplicatedStorage"):WaitForChild("RasgosPersonaje")
	local function roca(n, t, cf, col)
		local r = moldes:WaitForChild(n):Clone()
		r.Size *= t
		r.Color, r.CFrame = col or rgb(166, 150, 136), BASE * cf
		r.CanQuery, r.CanTouch = false, false
		r.Parent = carpeta
		return r
	end
	pieza(V(1.2, 18, 18), CFrame.new(0, -0.78, 0) * PIE, rgb(196, 186, 176), M.Granite, CIL, "HD_Granito")
	pieza(V(1, 16.2, 16.2), CFrame.new(0, -0.5, 0) * PIE, rgb(206, 160, 84), M.Metal, CIL).Reflectance = 0.12
	pieza(V(1, 15.8, 15.8), CFrame.new(0, -0.46, 0) * PIE, rgb(176, 168, 166), M.Granite, CIL, "HD_Granito")
	local anillo = pieza(V(1, 8.7, 8.7), CFrame.new(0, -0.43, 0) * PIE, BLANCO, M.Neon, CIL)
	pieza(V(1, 8.35, 8.35), CFrame.new(0, -0.41, 0) * PIE, rgb(168, 158, 160), M.Marble, CIL, "HD_Marmol").Reflectance = 0.06
	for i = 0, 11 do -- juntas de la plataforma
		local a = i * math.pi / 6
		pieza(V(0.07, 0.04, 3.4), CFA(0, a, 0) * CFrame.new(0, 0.045, 6.1), rgb(206, 160, 84), M.Metal)
	end
	local isla = moldes:WaitForChild("roca_isla"):GetAttribute("Centro")
	roca("roca_isla", 1, CFrame.new(isla))
	-- islotes lejanos con hierba, para dar profundidad
	for i, q in ipairs({{-52, -12, 96, 1.5}, {34, 2, 118, 1.1}, {84, -20, 104, 2}, {-104, 8, 150, 1.8}, {2, -30, 150, 2.4}, {128, 14, 180, 2.1}, {-36, 26, 200, 1.3}}) do
		local cf = CFrame.new(q[1], q[2], q[3]) * CFA(0, i * 1.3, 0)
		roca("roca_isla", q[4], cf * CFrame.new(isla * q[4]), rgb(168, 138, 118)).CastShadow = false
		pieza(V(0.9 * q[4], 17.4 * q[4], 17.4 * q[4]), cf * CFrame.new(0, -0.55 * q[4], 0) * PIE, rgb(134, 176, 84), M.Grass, CIL).CastShadow = false
	end
	local function invisible(s, cf) local p = pieza(s, cf, Color3.new(), M.SmoothPlastic) p.Transparency, p.CastShadow = 1, false return p end
	-- mar de nubes por debajo
	local nubes = new("ParticleEmitter", {Texture = "rbxasset://textures/particles/smoke_main.dds", Rate = 5, Lifetime = NumberRange.new(16, 20), Speed = NumberRange.new(0.5, 1.5), SpreadAngle = Vector2.new(180, 10), Rotation = NumberRange.new(0, 360), RotSpeed = NumberRange.new(-2, 2),
		Shape = Enum.ParticleEmitterShape.Box, ShapeStyle = Enum.ParticleEmitterShapeStyle.Volume, Size = NS(0, 60, 1, 78), Transparency = NS(0, 1, 0.12, 0.42, 0.85, 0.42, 1, 1), Color = ColorSequence.new(rgb(255, 232, 220), rgb(255, 214, 200)), LightEmission = 0.1, LightInfluence = 0.2},
		invisible(V(420, 14, 260), CFrame.new(0, -62, 160)))
	-- relleno suave en la cara y dos contraluces del color del aura que recortan la silueta
	new("PointLight", {Color = rgb(255, 236, 214), Brightness = 0.22, Range = 20}, invisible(V(0.2, 0.2, 0.2), CFrame.new(5, 4.5, -8)))
	local contras = {}
	for i, x in ipairs({-5, 5}) do
		contras[i] = new("SpotLight", {Range = 22, Angle = 60, Brightness = 1.6, Face = Enum.NormalId.Front}, invisible(V(0.2, 0.2, 0.2), CFrame.lookAt(V(x, 6, 5.5), V(0, 4, 0))))
	end

	-- ═════ Aura ═════
	local suelo = invisible(V(6, 0.2, 6), CFrame.new(0, 0.3, 0))
	local luzAura = new("PointLight", {Brightness = 0.7, Range = 12}, suelo)
	local chispas = new("ParticleEmitter", {Texture = "rbxasset://textures/particles/sparkles_main.dds", Rate = 14, Lifetime = NumberRange.new(2, 3.5), Speed = NumberRange.new(1.2, 3), SpreadAngle = Vector2.new(8, 8), EmissionDirection = Enum.NormalId.Top,
		Size = NS(0, 0, 0.3, 0.18, 1, 0), LightEmission = 1, LightInfluence = 0}, suelo)
	-- el aura arde detrás, para no tapar al guerrero
	local llama = new("ParticleEmitter", {Texture = "rbxassetid://100742153418449", FlipbookLayout = Enum.ParticleFlipbookLayout.Grid2x2, FlipbookMode = Enum.ParticleFlipbookMode.Random, Orientation = Enum.ParticleOrientation.VelocityParallel, Rotation = NumberRange.new(-90),
		EmissionDirection = Enum.NormalId.Top, Lifetime = NumberRange.new(0.5, 0.85), Speed = NumberRange.new(6, 11), SpreadAngle = Vector2.new(7, 3), Acceleration = V(0, 5, 0), Drag = 0.6, Rate = 0,
		Size = NS(0, 3.4, 0.4, 6, 1, 1), Transparency = NS(0, 1, 0.15, 0.55, 0.6, 0.72, 1, 1), LightEmission = 0.35, LightInfluence = 0}, invisible(V(2.6, 0.4, 0.6), CFrame.new(0, 1, 1.5)))
	local rocas = {}
	for i = 1, 9 do
		local t = 0.55 + (i * 37 % 10) / 9
		rocas[i] = {roca(i % 2 == 0 and "roca_a" or "roca_b", t * 0.62, CFrame.new()), i / 9 * math.pi * 2, 8.6 + (i % 3) * 1.8, 0.4 + (i * 5 % 7) * 0.75}
	end
	carpeta.Parent = workspace
	nubes:Emit(70)

	function e.pintar(c, fuego)
		anillo.Color, luzAura.Color, chispas.Color, llama.Color = c, c, ColorSequence.new(c), ColorSequence.new(c:Lerp(BLANCO, 0.25), c)
		for _, l in ipairs(contras) do l.Color = c:Lerp(BLANCO, 0.35) end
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
			r[1].CFrame = BASE * CFrame.new(math.cos(g) * r[3], r[4] + math.sin(t * 0.7 + i) * 0.35, math.abs(math.sin(g)) * r[3] * 0.9 + 1) * CFA(g * 2, g * 3 + i, i)
		end
		desenfoque.FocusDistance = dist
	end
	-- otro script (el modo de gráficos) puede tocar la luz con esto abierto
	function e.reponerLuz() for k, v in pairs(LUZ) do Lighting[k] = v end end
	function e.cerrar()
		carpeta:Destroy()
		desenfoque:Destroy()
		for k, v in pairs(antes) do Lighting[k] = v end
		if aire then for k, v in pairs(aireAntes) do aire[k] = v end end
		if cielo then for k, v in pairs(cieloAntes) do cielo[k] = v end end
		if grado then grado.TintColor = tinte end
	end
	return e
end
return Escenario
