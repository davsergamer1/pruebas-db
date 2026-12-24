--[[
====================================================
Kamehameha / Clash.lua  (ModuleScript)
====================================================
Lo visual del choque de haces: dos haces (uno desde cada lanzador) que se
encuentran en una esfera de energía. El servidor manda dónde está el punto
de choque (0 = junto a A, 1 = junto a B) y aquí se interpola y se anima.

  Clash.Start(pA, pB, t, iAmB, mine)   Clash.Update(t)   Clash.Surge(aSide)   Clash.End(aWins, onDone)   Clash.Stop()
]]

local RunService = game:GetService("RunService")
local Debris     = game:GetService("Debris")

local Utils  = require(script.Parent.Utils)
local VFX    = require(script.Parent.VFX)
local Extras = require(script.Parent.Extras)
local SpecialFX = require(script.Parent.SpecialFX)
local CFG    = require(script.Parent.Config)

local newPart, newBall, addLight, addParticles, createBeamObject, CSQ, NSQ =
	Utils.newPart, Utils.newBall, Utils.addLight, Utils.addParticles, Utils.createBeamObject, Utils.CSQ, Utils.NSQ

local Clash = {}
local current
local BLANCO = Color3.fromRGB(236, 244, 255)

Clash.BARRIDO = 0.8 -- s que tarda el rayo ganador en tragarse al otro (igual que en el servidor)

-- un haz de 3 capas entre `from` (fijo) y una pieza que se mueve con el punto de choque
local function beamSet(folder, from, toward, mid, outer, grosor)
	local a = newPart(Vector3.new(0.4, 0.4, 0.4), CFG.WHITE, 1, from, folder)
	a.CFrame = CFrame.lookAt(from, toward)
	local b = newPart(Vector3.new(0.4, 0.4, 0.4), CFG.WHITE, 1, from, folder)
	local deep = require(script.Parent.Epico).deepOf(outer)
	local beams = {}
	-- {dibujo, color, ancho, emisión, transparencia, velocidad, largo}: halo, cuerpo con el borde encendido, cuerpo claro y corazón blanco
	for i, l in ipairs({
		{CFG.TEX.COLUMN, deep, 17, 1, 0.72, 2, 60},
		{CFG.TEX.HAZ, deep, 12.5, 0.2, 0, 5, 36},
		{CFG.TEX.HAZ, mid:Lerp(CFG.WHITE, 0.45), 8.4, 0.5, 0, 8, 26},
		{CFG.TEX.COLUMN, CFG.WHITE, 4.4, 1, 0, 6, 40},
	}) do
		local beam = createBeamObject(a, b, folder, l[1], l[6], l[7])
		beam.Color, beam.LightEmission, beam.ZOffset, beam.Segments = ColorSequence.new(l[2]), l[4], (i - 1) * 0.25, 6
		beam.Transparency = NSQ(0, 1, 0.05, l[5], 0.86, l[5], 1, 1) -- nace difuminado en las manos y muere dentro de la esfera del choque
		beams[i] = {beam = beam, width = l[3] * grosor}
	end
	-- esfera de energía en las manos, de donde sale el haz
	local ball = newBall(2.6, CFG.WHITE, 1, from, folder)
	local orbe = Utils.energyOrb(ball, outer, mid:Lerp(CFG.WHITE, 0.4))
	orbe.resize(3.2)
	-- llamas de ki que corren por el rayo hacia el choque
	local fuego = Utils.kiFlames(a, outer, 5, 0.5, 110, 26 * (CFG.PART_MULT or 1), 3, -1)
	beams.fuego = fuego
	local skin = SpecialFX.orbSkin(ball, mid, outer)
	skin(1.3)
	function beams.manos(k) orbe.resize(3.2 * k) skin(1.3 * k) end -- en los primeros planos se encoge para que se vea la cara
	return b, beams, ball
end

-- ── Lo que hace que se sienta un choque de verdad: el aire que sale disparado del punto donde se encuentran ──
local function vientoDelChoque(folder, pos, axis, colA, colB)
	local mult = CFG.PART_MULT or 1
	local p = newPart(Vector3.new(0.2, 0.2, 0.2), CFG.WHITE, 1, pos, folder)
	p.Name = "Viento"
	p.CanQuery, p.CanTouch = false, false
	p.CFrame = CFrame.lookAt(pos, pos + axis)
	local v = {part = p, rayas = {}, bocanadas = {}, salpica = {}, frente = {}}
	-- corona: bocas alrededor del choque que soplan hacia afuera
	local n = CFG.LOW_END and 6 or 12
	for i = 1, n do
		local at = Instance.new("Attachment")
		at.CFrame = CFrame.Angles(0, 0, i / n * math.pi * 2) * CFrame.new(0, 2, 0) * CFrame.Angles(math.pi / 2, 0, 0)
		at.Parent = p
		v.rayas[i] = addParticles(at, {
			Texture = Utils.GLOW or "", Color = ColorSequence.new(BLANCO), Size = NSQ(0, 0.5, 0.4, 1.5, 1, 0.3), Transparency = NSQ(0, 1, 0.12, 0.35, 0.6, 0.6, 1, 1),
			Orientation = Enum.ParticleOrientation.VelocityParallel, Squash = NSQ(0, -2.6, 1, -3), EmissionDirection = Enum.NormalId.Front,
			Lifetime = NumberRange.new(0.25, 0.5), Speed = NumberRange.new(70, 150), Drag = 1.6, SpreadAngle = Vector2.new(20, 20), Rate = 11 * mult, LightEmission = 0.7,
		})
		if i % 2 == 0 then
			v.bocanadas[#v.bocanadas + 1] = addParticles(at, {
				Texture = CFG.TEX.SMOKE, Color = ColorSequence.new(BLANCO), Size = NSQ(0, 2, 0.4, 6, 1, 10), Transparency = NSQ(0, 1, 0.12, 0.7, 0.5, 0.82, 1, 1),
				EmissionDirection = Enum.NormalId.Front, Lifetime = NumberRange.new(0.45, 0.8), Speed = NumberRange.new(45, 80), Drag = 2.4,
				SpreadAngle = Vector2.new(16, 16), Rotation = NumberRange.new(0, 360), RotSpeed = NumberRange.new(-60, 60), Rate = 4 * mult,
			})
		end
	end
	-- cada rayo se aplasta contra el otro: su energía salpica hacia atrás. Y el aire le pega en la cara a su dueño
	for i, col in ipairs({colA, colB}) do
		local at = Instance.new("Attachment")
		at.CFrame = CFrame.Angles(0, i == 1 and math.pi or 0, 0)
		at.Parent = p
		local e = Utils.kiFlames(at, col, 7, 0.36, 95, 46 * mult, 66, 1)
		e.Drag = 2.5
		v.salpica[i] = e
		v.frente[i] = addParticles(at, {
			Texture = Utils.GLOW or "", Color = ColorSequence.new(BLANCO), Size = NSQ(0, 0.4, 0.5, 1.2, 1, 0.3), Transparency = NSQ(0, 1, 0.2, 0.4, 0.8, 0.6, 1, 1),
			Orientation = Enum.ParticleOrientation.VelocityParallel, Squash = NSQ(0, -3, 1, -3), EmissionDirection = Enum.NormalId.Front,
			Lifetime = NumberRange.new(0.5, 0.7), Speed = NumberRange.new(110, 170), SpreadAngle = Vector2.new(13, 13), Rate = 26 * mult, LightEmission = 0.7,
		})
	end
	function v.fuerza(k) -- 1 = normal
		for _, e in ipairs(v.rayas) do e.Rate = 11 * mult * k end
		for _, e in ipairs(v.bocanadas) do e.Rate = 4 * mult * k end
		for _, e in ipairs(v.salpica) do e.Rate = 46 * mult * k end
	end
	function v.golpe() -- una ráfaga de golpe
		for _, e in ipairs(v.rayas) do e:Emit(math.ceil(5 * mult)) end
		for _, e in ipairs(v.bocanadas) do e:Emit(math.ceil(3 * mult)) end
		for _, e in ipairs(v.salpica) do e:Emit(math.ceil(22 * mult)) end
	end
	return v
end

-- polvo que el rayo arranca del suelo al pasar por encima, abriéndose a los dos lados
local function estelaDeSuelo(folder)
	local p = newPart(Vector3.new(4, 0.2, 4), CFG.WHITE, 1, nil, folder)
	p.CanQuery, p.CanTouch = false, false
	local es = {}
	for i, cara in ipairs({Enum.NormalId.Left, Enum.NormalId.Right}) do
		es[i] = addParticles(p, {
			Texture = CFG.TEX.SMOKE, Color = ColorSequence.new(Color3.fromRGB(160, 148, 132)), Size = NSQ(0, 1.5, 0.4, 4.5, 1, 7), Transparency = NSQ(0, 1, 0.12, 0.6, 0.6, 0.78, 1, 1),
			EmissionDirection = cara, Lifetime = NumberRange.new(0.6, 1.1), Speed = NumberRange.new(16, 34), Drag = 2.2, Acceleration = Vector3.new(0, 9, 0),
			SpreadAngle = Vector2.new(24, 24), Rotation = NumberRange.new(0, 360), RotSpeed = NumberRange.new(-50, 50), Rate = 0,
		})
	end
	return p, es
end

-- ── Cámara de cine ── planos cortados como en una pelea de anime: hombro, general, tu cara, el choque desde el suelo, la cara del rival y otra vez general.
-- Franjas negras y la imagen algo más oscura para que manden los dos rayos. Solo la ve quien está en el choque.
local STEP = "KamehamehaClashCam"
local toma = nil -- {tipo, fov, franjas, tono}
local function stopCamera()
	local t = toma
	if not t then return end
	toma = nil
	RunService:UnbindFromRenderStep(STEP)
	local cam = workspace.CurrentCamera
	if cam then cam.CameraType, cam.FieldOfView = t.tipo, t.fov end
	for _, f in ipairs(t.barras) do Utils.TW(f, {Size = UDim2.fromScale(1, 0)}, 0.3) end
	Utils.TW(t.tono, {Brightness = 0, Contrast = 0, Saturation = 0}, 0.35)
	Debris:AddItem(t.gui, 0.35)
	Debris:AddItem(t.tono, 0.4)
end

local PLANOS = { -- {plano, segundos}
	{"hombro", 1.25}, {"general", 2.1}, {"miCara", 1.35}, {"choque", 1.9}, {"suCara", 1.25}, {"general2", 99},
}
local function startCamera(pA, pB, st, iAmB)
	local cortes = 0
	local cam = workspace.CurrentCamera
	if not cam or toma or cam.CameraType == Enum.CameraType.Scriptable then return end
	local calma = game:GetService("GuiService").ReducedMotionEnabled
	local gui = Instance.new("ScreenGui")
	gui.Name, gui.IgnoreGuiInset, gui.ScreenInsets, gui.DisplayOrder, gui.ResetOnSpawn = "FranjasChoque", true, Enum.ScreenInsets.None, -5, false
	local barras = {}
	for i = 0, 1 do
		local f = Instance.new("Frame")
		f.BackgroundColor3, f.BorderSizePixel = Color3.fromRGB(8, 7, 8), 0
		f.AnchorPoint, f.Position, f.Size = Vector2.new(0, i), UDim2.fromScale(0, i), UDim2.fromScale(1, 0)
		f.Parent = gui
		Utils.TW(f, {Size = UDim2.fromScale(1, 0.085)}, 0.4)
		barras[i + 1] = f
	end
	gui.Parent = game:GetService("Players").LocalPlayer:WaitForChild("PlayerGui")
	local tono = Instance.new("ColorCorrectionEffect")
	tono.Name, tono.Parent = "TonoChoque", game:GetService("Lighting")
	Utils.TW(tono, {Contrast = 0.16, Saturation = 0.1}, 0.5)
	toma = {tipo = cam.CameraType, fov = CFG.BASE_FOV or 70, gui = gui, barras = barras, tono = tono}
	cam.CameraType = Enum.CameraType.Scriptable

	local desde, sep, UP = cam.CFrame, (pB - pA).Magnitude, Vector3.yAxis
	local mio, suyo = iAmB and pB or pA, iAmB and pA or pB
	local hacia = (suyo - mio).Unit
	local plano = Vector3.new(hacia.X, 0, hacia.Z)
	plano = plano.Magnitude > 0.05 and plano.Unit or Vector3.zAxis
	local side = plano:Cross(UP) -- el jugador local sale siempre a la izquierda, como en la barra
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	local skip = {workspace:FindFirstChild("KiClash"), workspace:FindFirstChild("Efectos"), workspace:FindFirstChild("NPCs")}
	for _, p in ipairs(game:GetService("Players"):GetPlayers()) do skip[#skip + 1] = p.Character end
	params.FilterDescendantsInstances = skip
	-- desde `foco` hacia `ojo` sin meterse en paredes ni bajo el suelo
	local function libre(foco, ojo)
		local d = ojo - foco
		local h = workspace:Raycast(foco, d, params)
		if h then ojo = foco + d.Unit * math.max(h.Distance - 1.5, 2) end
		local s = workspace:Raycast(ojo + UP * 4, -UP * 5.2, params)
		if s then ojo = Vector3.new(ojo.X, math.max(ojo.Y, s.Position.Y + 1.2), ojo.Z) end
		return ojo, h ~= nil
	end
	-- el lado despejado: si a la izquierda hay un letrero, un árbol o un cerro, se graba desde la derecha
	local medio = pA:Lerp(pB, 0.5)
	local function estorbos(l)
		local n = 0
		for _, foco in ipairs({medio, mio, suyo, pA:Lerp(pB, 0.25), pA:Lerp(pB, 0.75)}) do
			if workspace:Raycast(foco, medio + side * l * sep * 0.75 + UP * 7 - foco, params) then n += 1 end
		end
		return n
	end
	if estorbos(1) > estorbos(-1) then side = -side end

	local function general(t, k, alto) -- los dos luchadores y los rayos de lado a lado
		local ancho = math.tan(math.rad(cam.FieldOfView) / 2) * math.max(cam.ViewportSize.X / math.max(cam.ViewportSize.Y, 1), 0.5)
		local dist = math.clamp((sep / 2 + 7) / ancho * 1.12, 20, 190) * k
		local foco = pA:Lerp(pB, 0.5 + (st.t - 0.5) * 0.25) + UP * 1.5
		local g = CFrame.fromAxisAngle(UP, math.rad(-16 + 9 * t))
		return foco, foco + g * side * dist + UP * dist * alto
	end
	local cara = Vector3.new(0, 1.1, 0)
	local planos = {
		hombro = function(t) return pA:Lerp(pB, st.t) + UP * 1, mio - plano * (11 - 2.4 * t) + side * 4.6 + UP * 2.6, 72 - 5 * t end,
		general = function(t) local f, o = general(t, 1 - 0.05 * t, 0.1) return f, o, 60 end,
		-- tres cuartos de frente y desde abajo: la luz del rayo le da en la cara
		miCara = function(t) return mio + cara - plano * 0.6, mio + plano * (4.6 - 0.5 * t) + side * (8 - 0.7 * t) + UP * 2.4, 38 end,
		suCara = function(t) return suyo + cara + plano * 0.6, suyo - plano * (4.6 - 0.5 * t) + side * (8 - 0.7 * t) + UP * 2.4, 38 end,
		choque = function(t) -- a ras de suelo, girando alrededor de la esfera
			local f = pA:Lerp(pB, st.t)
			return f + UP * 0.8, f + CFrame.fromAxisAngle(UP, math.rad(-34 + 24 * t)) * side * 32 - UP * 1.2, 62
		end,
		general2 = function(t) local f, o = general(t * 0.8 - 1, 0.96 - 0.05 * math.min(t, 4), 0.05) return f, o, 58 end,
	}
	local n, tp, el, golpe, anterior = 1, 0, 0, 0, nil
	RunService:BindToRenderStep(STEP, Enum.RenderPriority.Camera.Value + 2, function(dt)
		el += dt
		tp += dt
		if st.fin then -- el final: el que gana, visto desde detrás del que pierde
			tp = st.finT and tp or 0
			st.finT = true
		elseif not calma and tp > PLANOS[n][2] then
			n, tp, golpe = math.min(n + 1, #PLANOS), 0, 1
		end
		-- si la esfera ya está encima de ese luchador, taparía el primer plano: se pasa al siguiente
		local plan = PLANOS[n][1]
		local quien = plan == "miCara" and mio or plan == "suCara" and suyo
		if quien and (pA:Lerp(pB, st.t) - quien).Magnitude < 20 then n, tp, golpe = n + 1, 0, 1 quien = nil end
		st.cerca = quien and not calma and not st.fin
		local nombre = calma and "general" or PLANOS[n][1]
		local tt = tp
		local e = st.empuja
		if e and not calma and not st.fin then -- alguien acertó el ¡AHORA!: medio segundo de su cara apretando
			local desdeE = os.clock() - e[2]
			local suyoE = e[1] and pA or pB
			if desdeE < 0.72 and (pA:Lerp(pB, st.t) - suyoE).Magnitude > (cortes == e[2] and 16 or 21) then
				st.cerca = true -- la bola encoge primero; una décima después se corta a la cara
				if desdeE > 0.12 then
					nombre, tt = suyoE == mio and "miCara" or "suCara", desdeE * 2
					if cortes ~= e[2] then cortes, golpe = e[2], 1 end
				end
			elseif cortes == e[2] then
				cortes, golpe = 0, 1
				st.empuja = nil
			end
		end
		if golpe == 1 and Clash.alCortar then Clash.alCortar() end
		golpe *= math.exp(-7 * dt)
		toma.tono.Brightness = -0.1 - 0.08 * math.clamp(el / CFG.CLASH_DURATION, 0, 1) + 0.12 * st.kick -- se va oscureciendo: mandan los rayos
		local foco, ojo, fov
		if st.fin and not calma and not st.estalla then
			-- por encima del hombro del que pierde: se ve venir el rayo
			local ab = st.fin
			local viene = (medio - ab).Unit
			foco, ojo, fov = pA:Lerp(pB, st.t):Lerp(medio, 0.35) + UP * 1.5, ab - viene * (17 - 3 * tp) + side * 8 + UP * 5, 62 + 10 * tp
		elseif st.fin and not calma then
			if not st.finT2 then st.finT2, tp = true, 0 end
			local ab = st.fin -- dónde estalla
			foco, ojo, fov = ab + UP * 3, ab + side * (60 + 6 * tp) + (medio - ab).Unit * 16 + UP * (11 + 2 * tp), 66 + 6 * math.min(tp, 1)
		else
			foco, ojo, fov = planos[nombre](tt)
		end
		ojo = libre(st.fin and not st.estalla and st.fin + UP * 2 or nombre == "hombro" and not st.fin and mio + UP * 2 or foco, ojo) -- detrás del hombro se mide desde el luchador: desde el choque, una cuesta metía la cámara en el rayo
		local lejos = (ojo - foco).Magnitude
		local tension = math.clamp(el / CFG.CLASH_DURATION, 0, 1)
		local j = calma and 0 or (0.035 + 0.05 * tension + 0.13 * st.kick + 0.05 * golpe) * math.clamp(lejos / 22, 0.35, 1.6)
		local cf = CFrame.lookAt(ojo, foco) * CFrame.Angles(0, 0, calma and 0 or math.rad(2.4) * math.sin(el * 0.8))
			* CFrame.new(math.noise(el * 15, 1) * j * 5, math.noise(el * 15, 2) * j * 5, 0)
		if el < 0.35 then -- entra desde donde estaba tu cámara
			local a = el / 0.35
			cf = desde:Lerp(cf, a * a * (3 - 2 * a))
		end
		cam.FieldOfView = fov * (1 - (calma and 0 or 0.13) * st.kick) + 5 * golpe
		cam.CFrame = cf
	end)
end

function Clash.Stop()
	stopCamera()
	if not current then return end
	if current.conn then current.conn:Disconnect() end
	if current.folder then current.folder:Destroy() end
	current = nil
end

-- iAmB: el jugador local es el lado B (su haz es siempre el azul). mine: participa, así que la cámara se pone de lado.
-- estA / estB = {claro, fuerte, grosor}: cada rayo sale con el aspecto del ataque que se lanzó
function Clash.Start(pA, pB, t, iAmB, mine, estA, estB)
	Clash.Stop()
	local folder = Instance.new("Folder")
	folder.Name = "KiClash"
	folder.Parent = workspace

	local st = {t = t, target = t, speed = 8, kick = 0, boostA = 0, boostB = 0}
	local colA, colB = estA or {CFG.CYAN, CFG.BLUE, 1}, estB or {CFG.CYAN, CFG.BLUE, 1}
	do -- el mismo ataque por los dos lados: el del rival va un punto más oscuro para saber hasta dónde llega cada uno
		local h1, h2 = colA[2]:ToHSV(), colB[2]:ToHSV()
		if math.abs(h1 - h2) < 0.035 then
			local q = iAmB and colA or colB
			local h, s, v = q[2]:ToHSV()
			local otro = {q[1]:Lerp(q[2], 0.55), Color3.fromHSV((h + 0.045) % 1, math.min(1, s * 1.1), v * 0.85), q[3]}
			if iAmB then colA = otro else colB = otro end
		end
	end
	local endA, beamsA, ballA = beamSet(folder, pA, pB, colA[1], colA[2], colA[3] or 1)
	local endB, beamsB, ballB = beamSet(folder, pB, pA, colB[1], colB[2], colB[3] or 1)

	local start = pA:Lerp(pB, t)
	local core = newBall(3.2, CFG.WHITE, 1, start, folder)
	local glow = newBall(5.5, colA[1], 1, start, folder)
	local orbFx = (Utils or require(script.Parent.Utils)).energyOrb(core, colA[1], colB[1])
	local bolas = {}
	for i, col in ipairs({colA[2], colB[2]}) do
		local at = Instance.new("Attachment")
		at.Position = Vector3.zero
		at.Parent = core
		local tono = require(script.Parent.Epico).deepOf(col)
		local function capa(tex, c, z, le, rate)
			return addParticles(at, {
				Texture = tex, FlipbookLayout = Enum.ParticleFlipbookLayout.Grid4x4, FlipbookMode = Enum.ParticleFlipbookMode.OneShot, Color = ColorSequence.new(c),
				Size = NumberSequence.new(10), Transparency = NSQ(0, 1, 0.12, 0, 0.85, 0.1, 1, 1), Lifetime = NumberRange.new(0.42, 0.55), Speed = NumberRange.new(0), Rotation = NumberRange.new(0, 360),
				LockedToPart = true, LightEmission = le, LightInfluence = 0, ZOffset = z, Rate = rate,
			})
		end
		bolas[i] = {at = at, lado = i == 1 and -1 or 1, capa(CFG.TEX.DOMO, tono, 1.2, 0.3, CFG.LOW_END and 5 or 9), capa(CFG.TEX.NUCLEO, CFG.WHITE, 1.8, 0.7, CFG.LOW_END and 4 or 7)}
	end
	-- el suelo se agrieta bajo los dos luchadores
	Extras.groundCracks(folder, pA, 13, 0, colA[1])
	Extras.groundCracks(folder, pB, 13, 0, colB[1])
	Extras.dustRing(folder, pA - Vector3.new(0, 2.6, 0), 9)
	Extras.dustRing(folder, pB - Vector3.new(0, 2.6, 0), 9)
	local axis = (pB - pA).Unit
	local viento = vientoDelChoque(folder, start, axis, colA[2], colB[2])
	local surcoA, polvoA = estelaDeSuelo(folder)
	local surcoB, polvoB = estelaDeSuelo(folder)
	-- primer contacto: todo revienta a la vez
	viento.golpe()
	Extras.hitStar(folder, start, 26, colA[1], 0.4)
	for i = 0, 2 do VFX.spawnExpandingRing(folder, start, axis, i * 0.09, 26 + i * 12, 0.55, BLANCO) end
	VFX.spawnExpandingRing(folder, start, Vector3.yAxis, 0.05, 44, 0.7, BLANCO)
	local light = addLight(core, 3, 30, CFG.GLOW)
	local sparks = addParticles(core, {
		Color = CSQ(0, CFG.WHITE, 0.4, colA[1], 1, colB[1]),
		Size = NSQ(0, 0.8, 0.6, 0.5, 1, 0),
		Transparency = NSQ(0, 0, 0.7, 0.2, 1, 1),
		Lifetime = NumberRange.new(0.35, 0.9),
		Acceleration = Vector3.new(0, -30, 0), Drag = 1.5,
		Rate = 110 * (CFG.PART_MULT or 1),
		Speed = NumberRange.new(45, 120),
		SpreadAngle = Vector2.new(180, 180),
		Texture = CFG.PARTICLE_SPARK_TEXTURE or "",
	})

	local filo = addParticles(core, {
		Texture = Utils.GLOW, Color = ColorSequence.new(CFG.WHITE), Size = NSQ(0, 26, 1, 40), Squash = NSQ(0, -3, 1, -3.4), Transparency = NSQ(0, 0.25, 1, 1),
		Lifetime = NumberRange.new(0.08, 0.14), Speed = NumberRange.new(0), LockedToPart = true, LightEmission = 1, LightInfluence = 0, ZOffset = 3, Rate = CFG.LOW_END and 8 or 16,
	})
	local el, ringAcc, dustAcc, starAcc, aireAcc, surcoAcc, rocaAcc = 0, 0, 0, 0, 0, 0, 0
	local grieta, manosK = start, 1
	local ground = RaycastParams.new()
	ground.FilterType = Enum.RaycastFilterType.Exclude
	ground.FilterDescendantsInstances = {folder, workspace:FindFirstChild("Efectos"), workspace:FindFirstChild("NPCs")}
	for _, plr in ipairs(game:GetService("Players"):GetPlayers()) do ground:AddToFilter(plr.Character or {}) end
	local function suelo(p) return workspace:Raycast(p + Vector3.new(0, 2, 0), Vector3.new(0, -34, 0), ground) end
	local function surco(parte, es, a, b) -- pone la estela de polvo debajo de su tramo de rayo
		local h, d = suelo((a + b) / 2), (b - a).Magnitude
		local seco = h and h.Material ~= Enum.Material.Water and h.Distance < 16 and d > 6
		if seco then
			parte.Size = Vector3.new(3, 0.2, d * 0.9)
			parte.CFrame = CFrame.lookAt(h.Position, h.Position + axis)
			local c = Utils.groundColor(h.Position)
			if c then for _, e in ipairs(es) do e.Color = ColorSequence.new(c:Lerp(Color3.new(1, 1, 1), 0.12)) end end
		end
		for _, e in ipairs(es) do e.Rate = seco and math.clamp(d * 0.35, 6, 26) * (CFG.PART_MULT or 1) or 0 end
	end
	local conn
	conn = RunService.Heartbeat:Connect(function(dt)
		if not folder.Parent then conn:Disconnect() return end
		el = el + dt
		st.t = st.t + (st.target - st.t) * math.clamp(dt * st.speed, 0, 1)
		st.kick = st.kick * math.exp(-5 * dt)
		st.boostA, st.boostB = st.boostA * math.exp(-3 * dt), st.boostB * math.exp(-3 * dt)
		local tension = math.clamp(el / CFG.CLASH_DURATION, 0, 1) -- la esfera crece y todo se acelera
		local shake = 0.9 + 1.4 * tension + 2 * st.kick
		local jitter = Vector3.new(math.noise(el * 9, 1, 0), math.noise(el * 9, 2, 0), math.noise(el * 9, 3, 0)) * shake
		-- tira y afloja: el punto nunca está quieto, y cuanto más tiempo pasa más violento
		local tira = st.fin and 0 or (math.noise(el * 2.3, 11) * 0.05 + math.sin(el * 9) * 0.008) * (0.6 + tension)
		local pos = pA:Lerp(pB, math.clamp(st.t + tira, 0.02, 0.98)) + jitter
		filo.Size = NSQ(0, 20 + 14 * tension + 16 * st.kick, 1, 32 + 18 * tension + 22 * st.kick)
		local pulse = (1 + 0.12 * math.sin(el * (22 + 14 * tension)) + math.noise(el * 6, 7, 0) * 0.15) * (1 + 0.9 * tension + 0.6 * st.kick)
		core.Size = Vector3.one * 4 * pulse
		glow.Size = Vector3.one * 7 * pulse
		orbFx.resize(3 * math.min(pulse, 1.55)) -- pequeña a propósito: más grande, el suelo la corta en línea recta
		viento.part.Position = pos
		local gordo = 9 + 5 * tension + 4 * st.kick
		for _, bo in ipairs(bolas) do
			local suyo = bo.lado < 0 and st.t or 1 - st.t -- la del que va ganando se come a la otra
			bo.at.Position = axis * bo.lado * gordo * 0.3
			if st.fin then -- al final la del que pierde se apaga y la otra se la traga
				local gana = (bo.lado < 0) == st.ganaA
				suyo = gana and 1.2 or -1.5 + math.max(0, 1.7 - 4 * (el - st.finEl))
			end
			local d = math.max(gordo * (0.75 + 0.5 * suyo), 0.1)
			bo[1].Size, bo[2].Size = NSQ(0, d * 0.75, 0.5, d, 1, d * 1.2), NSQ(0, d * 0.4, 0.5, d * 0.55, 1, d * 0.4)
		end
		viento.fuerza(1 + 0.8 * tension + 1.5 * st.kick)
		for i, e in ipairs(viento.frente) do -- el aire llega hasta cada luchador
			local vida = math.clamp(((i == 1 and pA or pB) - pos).Magnitude / 140, 0.1, 1.2)
			e.Lifetime = NumberRange.new(vida, vida * 1.3)
		end
		for i, bs in ipairs({beamsA, beamsB}) do -- las llamas mueren justo en el choque
			local vida = math.clamp(((i == 1 and pA or pB) - pos).Magnitude / 95, 0.05, 2)
			bs.fuego.Lifetime = NumberRange.new(vida * 0.7, vida)
		end
		core.Position, glow.Position = pos, pos
		endA.Position, endB.Position = pos + axis * gordo * 0.12, pos - axis * gordo * 0.12
		light.Brightness = 2.2 + 0.8 * math.sin(el * 30) + 2 * st.kick
		sparks.Rate = 110 * (CFG.PART_MULT or 1) * (1 + 1.5 * tension)
		local k = st.cerca and 0.42 or 1
		if k ~= manosK then manosK = k beamsA.manos(k) beamsB.manos(k) end
		-- el haz de quien va ganando es más grueso
		local wob = 1 + math.noise(el * 14, 5, 0) * 0.18
		local ka, kb = wob * (0.55 + 0.9 * st.t + st.boostA), wob * (0.55 + 0.9 * (1 - st.t) + st.boostB)
		for i, b in ipairs(beamsA) do b.beam.Width0, b.beam.Width1 = b.width * ka * 0.3, b.width * ka end
		ballA.Size = Vector3.one * (1.5 + 0.6 * ka)
		for i, b in ipairs(beamsB) do b.beam.Width0, b.beam.Width1 = b.width * kb * 0.3, b.width * kb end
		ballB.Size = Vector3.one * (1.5 + 0.6 * kb)

		ringAcc = ringAcc + dt
		if ringAcc > 0.7 - 0.35 * tension then
			ringAcc = 0
			Extras.lightningBolts(folder, pos, 3 + math.floor(3 * tension), 13 + 9 * tension)
		end
		starAcc = starAcc + dt
		if starAcc > 0.2 then -- destellos dibujados en el punto de choque
			starAcc = 0
			Extras.hitStar(folder, pos, (9 + 5 * tension + 2 * st.kick) * (0.8 + math.random() * 0.4), (math.random() < 0.5) and colA[1] or colB[1], 0.18)
		end
		-- ondas de aire: una tras otra, de canto entre los dos rayos
		aireAcc = aireAcc + dt
		if aireAcc > 0.34 - 0.16 * tension then
			aireAcc = 0
			VFX.spawnExpandingRing(folder, pos, (axis + Vector3.new(math.random() - 0.5, math.random() - 0.5, math.random() - 0.5) * 0.35).Unit, 0, 20 + 16 * tension + 12 * st.kick, 0.42, BLANCO)
		end
		surcoAcc = surcoAcc + dt
		if surcoAcc > 0.2 then
			surcoAcc = 0
			surco(surcoA, polvoA, pA, pos)
			surco(surcoB, polvoB, pos, pB)
		end
		rocaAcc = rocaAcc + dt
		if rocaAcc > 0.75 - 0.3 * tension then -- piedras arrancadas y el suelo que se abre por donde pasa el choque
			rocaAcc = 0
			local h = suelo(pos)
			if h and h.Material ~= Enum.Material.Water and h.Distance < 20 then
				Extras.debris(folder, h.Position, CFG.LOW_END and 2 or 4 + math.floor(3 * tension), 46 + 20 * tension, st.t > 0.5 and colA[1] or colB[1])
				for _, d in ipairs(folder:GetDescendants()) do if d:IsA("Fire") then d:Destroy() end end -- piedras limpias, sin brasas de color
				if (pos - grieta).Magnitude > 7 then grieta = pos Extras.groundCracks(folder, pos, 15, 0, colA[1]) end
			end
		end
		dustAcc = dustAcc + dt
		if dustAcc > 0.9 - 0.3 * tension then -- el suelo se levanta debajo del choque
			dustAcc = 0
			local hit = workspace:Raycast(pos, Vector3.new(0, -40, 0), ground)
			if hit then
				Extras.dustRing(folder, hit.Position, 8 + 5 * tension)
				VFX.spawnExpandingRing(folder, hit.Position + hit.Normal * 0.4, hit.Normal, 0, 30 + 18 * tension, 0.6, BLANCO)
			end
		end
	end)

	current = {el = function() return el end, folder = folder, conn = conn, st = st, viento = viento, pA = pA, pB = pB, axis = axis, colA = colA[1], colB = colB[1]}
	if mine then startCamera(pA, pB, st, iAmB) end
end

function Clash.Update(t)
	if current then current.st.target = t end
end

-- Alguien acertó el ¡AHORA!: su haz se hincha y sale una onda hacia el rival
function Clash.Surge(aSide)
	local c = current
	if not c then return end
	c.st.kick = 1
	if aSide then c.st.boostA = 1 else c.st.boostB = 1 end
	c.st.empuja = {aSide, os.clock()}
	local pos, col = c.pA:Lerp(c.pB, c.st.t), aSide and c.colA or c.colB
	Extras.hitStar(c.folder, pos, 15, col, 0.35)
	Extras.lightningBolts(c.folder, pos, 9, 24, col)
	c.viento.golpe()
	VFX.spawnExpandingRing(c.folder, pos, c.axis, 0, 44, 0.5, BLANCO)
	VFX.spawnExpandingRing(c.folder, pos, c.axis, 0.08, 30, 0.45, col)
end

-- el haz ganador barre hasta el perdedor y luego todo desaparece
function Clash.End(aWins, onDone)
	if not current then
		if onDone then onDone() end
		return
	end
	local c = current
	c.st.target = aWins and 1 or 0
	c.st.speed = 4.2 -- se lo va tragando, no desaparece de golpe
	c.st.kick = 1
	c.st.ganaA, c.st.finEl = aWins, c.el()
	c.st.fin = aWins and c.pB or c.pA -- la cámara corta a donde va a estallar
	if aWins then c.st.boostA = 1.4 else c.st.boostB = 1.4 end
	c.viento.golpe()
	-- el rayo ganador atraviesa al otro abriendo el aire a su paso
	local fin = Instance.new("Folder")
	fin.Name = "KiClashFin"
	fin.Parent = workspace
	Debris:AddItem(fin, 2)
	local de, a = c.pA:Lerp(c.pB, c.st.t), aWins and c.pB or c.pA
	for i = 0, 3 do VFX.spawnExpandingRing(fin, de:Lerp(a, i / 3), c.axis, i * 0.18, 22 + i * 9, 0.6, i % 2 == 0 and BLANCO or (aWins and c.colA or c.colB)) end
	task.delay(Clash.BARRIDO, function()
		c.st.estalla = true
		task.wait(0.07) -- primero corta la cámara: la explosión se dibuja según lo lejos que esté
		if onDone then onDone() end
		if current ~= c then return end
		c.conn:Disconnect()
		c.folder:Destroy()
		current = nil
		task.delay(1.25, function() -- la cámara se queda un instante a ver la explosión
			if not current then stopCamera() end
		end)
	end)
end

return Clash
