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

local RIVAL  = Color3.fromRGB(170, 95, 255) -- el haz del lado B se tiñe de violeta para distinguirlos
local RIVAL2 = Color3.fromRGB(95, 40, 230)

-- un haz de 3 capas entre `from` (fijo) y una pieza que se mueve con el punto de choque
local function beamSet(folder, from, toward, mid, outer)
	local a = newPart(Vector3.new(0.4, 0.4, 0.4), CFG.WHITE, 1, from, folder)
	a.CFrame = CFrame.lookAt(from, toward)
	local b = newPart(Vector3.new(0.4, 0.4, 0.4), CFG.WHITE, 1, from, folder)
	local layers = {
		{1.8, CSQ(0, CFG.WHITE, 1, CFG.WHITE), 0.6, 0.0},
		{8, CSQ(0, mid, 1, mid), 0.3, 0, CFG.TEX.COLUMN},
		{16, CSQ(0, outer, 1, outer), 0.35, 0, CFG.TEX.COLUMN}, -- resplandor con bordes suaves
	}
	local beams = {}
	for i, l in ipairs(layers) do
		local beam = createBeamObject(a, b, folder, l[5] or "", 4, 50) -- centro liso; solo el resplandor lleva textura
		beam.Width0, beam.Width1 = l[1], l[1]
		beam.Color = l[2]
		beam.LightEmission = l[3]
		-- las capas de color nacen difuminadas: sin esto se veía el corte recto del haz en las manos
		beam.Transparency = (i == 1) and NSQ(0, 0, 1, 0) or NSQ(0, 1, i == 2 and 0.07 or 0.16, l[4], 0.93, l[4], 1, 1) -- y se apagan al llegar: sin corte recto en el choque
		beam.Segments = 24
		beams[i] = {beam = beam, width = l[1]}
	end
	beams[#beams + 1] = {beam = require(script.Parent.Epico).plasma(a, b, folder, mid:Lerp(CFG.WHITE, 0.35), 11), width = 11} -- energía que corre hacia el choque
	-- esfera de energía en las manos, de donde sale el haz
	local ball = newBall(2.6, CFG.WHITE, 1, from, folder)
	Utils.energyOrb(ball, outer, mid:Lerp(CFG.WHITE, 0.4)).resize(4.6)
	-- llamas de ki que corren por el rayo hacia el choque
	local fuego = Utils.kiFlames(a, outer, 6.5, 0.5, 110, 55 * (CFG.PART_MULT or 1), 3, -1)
	beams.fuego = fuego
	local skin = SpecialFX.orbSkin(ball, mid, outer)
	skin(1.9)
	return b, beams, ball
end

-- ── Lo que hace que se sienta un choque de verdad: el aire que sale disparado del punto donde se encuentran ──
local BLANCO = Color3.fromRGB(236, 244, 255)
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
				Texture = CFG.TEX.SMOKE, Color = ColorSequence.new(BLANCO), Size = NSQ(0, 3, 0.4, 9, 1, 15), Transparency = NSQ(0, 1, 0.12, 0.45, 0.5, 0.7, 1, 1),
				EmissionDirection = Enum.NormalId.Front, Lifetime = NumberRange.new(0.45, 0.8), Speed = NumberRange.new(45, 80), Drag = 2.4,
				SpreadAngle = Vector2.new(16, 16), Rotation = NumberRange.new(0, 360), RotSpeed = NumberRange.new(-60, 60), Rate = 7 * mult,
			})
		end
	end
	-- cada rayo se aplasta contra el otro: su energía salpica hacia atrás. Y el aire le pega en la cara a su dueño
	for i, col in ipairs({colA, colB}) do
		local at = Instance.new("Attachment")
		at.CFrame = CFrame.Angles(0, i == 1 and math.pi or 0, 0)
		at.Parent = p
		local e = Utils.kiFlames(at, col, 8, 0.42, 85, 60 * mult, 62, 1)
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
		for _, e in ipairs(v.bocanadas) do e.Rate = 7 * mult * k end
		for _, e in ipairs(v.salpica) do e.Rate = 60 * mult * k end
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
			Texture = CFG.TEX.SMOKE, Color = ColorSequence.new(Color3.fromRGB(214, 200, 180)), Size = NSQ(0, 2, 0.4, 6, 1, 10), Transparency = NSQ(0, 1, 0.12, 0.35, 0.6, 0.65, 1, 1),
			EmissionDirection = cara, Lifetime = NumberRange.new(0.6, 1.1), Speed = NumberRange.new(16, 34), Drag = 2.2, Acceleration = Vector3.new(0, 9, 0),
			SpreadAngle = Vector2.new(24, 24), Rotation = NumberRange.new(0, 360), RotSpeed = NumberRange.new(-50, 50), Rate = 0,
		})
	end
	return p, es
end

-- ── Cámara: primero detrás de tu hombro, luego de lado y girando despacio ──
local STEP = "KamehamehaClashCam"
local savedType
local function stopCamera()
	if not savedType then return end
	RunService:UnbindFromRenderStep(STEP)
	local cam = workspace.CurrentCamera
	if cam then cam.CameraType = savedType end
	savedType = nil
end
local function startCamera(pA, pB, st, iAmB)
	local cam = workspace.CurrentCamera
	if not cam or savedType or cam.CameraType == Enum.CameraType.Scriptable then return end
	savedType = cam.CameraType
	cam.CameraType = Enum.CameraType.Scriptable
	local from, el = cam.CFrame, 0
	local sep = (pB - pA).Magnitude
	local calma = game:GetService("GuiService").ReducedMotionEnabled
	local mio, haciaRival = iAmB and pB or pA, (iAmB and pA - pB or pB - pA).Unit
	local side = (pB - pA).Unit:Cross(Vector3.yAxis)
	side = (side.Magnitude > 0.05) and side.Unit or Vector3.xAxis
	if iAmB then side = -side end -- el jugador local sale siempre a la izquierda, como en la barra
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	local skip = {workspace:FindFirstChild("KiClash")}
	for _, p in ipairs(game:GetService("Players"):GetPlayers()) do skip[#skip + 1] = p.Character end
	skip[#skip + 1] = workspace:FindFirstChild("NPCs")
	params.FilterDescendantsInstances = skip
	-- hombro libre: si a un lado hay un letrero o un árbol, se mira por el otro
	local hombroLado = -1
	local function tapado(l)
		local ojo = mio - haciaRival * 13 + side * 5.5 * l + Vector3.new(0, 3.2, 0)
		return workspace:Raycast(ojo, pA:Lerp(pB, 0.5) - ojo, params) or workspace:Raycast(mio, ojo - mio, params)
	end
	if tapado(-1) and not tapado(1) then hombroLado = 1 end
	RunService:BindToRenderStep(STEP, Enum.RenderPriority.Camera.Value + 2, function(dt)
		el = el + dt
		-- pantallas estrechas: hay que alejarse más para que quepan los dos
		local wide = math.tan(math.rad(cam.FieldOfView) / 2) * math.max(cam.ViewportSize.X / math.max(cam.ViewportSize.Y, 1), 0.5)
		local dist = math.clamp((sep / 2 + 16) / wide * 1.25, 30, 190) * (1 - 0.2 * math.clamp(el / 8, 0, 1)) * (1 - (calma and 0 or 0.2) * st.kick) -- se acerca poco a poco, y de golpe con cada empujón
		local focus = pA:Lerp(pB, 0.5 + (st.t - 0.5) * 0.1) + Vector3.new(0, dist * 0.08, 0)
		local giro = calma and 0 or math.rad(26) * math.sin((el - 1.2) * 0.5) * math.clamp((el - 1.2) / 2, 0, 1)
		local offset = CFrame.Angles(0, giro, 0) * (side * dist) + Vector3.new(0, dist * (0.24 + 0.07 * math.sin(el * 0.7)), 0)
		local hit = workspace:Raycast(focus, offset, params)
		local eye = hit and (hit.Position - offset.Unit * 1.5) or (focus + offset)
		local j = calma and 0 or 0.12 + 0.45 * st.kick + 0.16 * math.clamp(el / 8, 0, 1)
		local lado = CFrame.lookAt(eye, focus)
		-- arranque detrás del hombro: ves venir el rayo del otro
		local atras = -haciaRival * 13 + side * 5.5 * hombroLado + Vector3.new(0, 3.2, 0)
		local tapa = workspace:Raycast(mio, atras, params)
		local hombro = CFrame.lookAt(mio + (tapa and atras.Unit * math.max(tapa.Distance - 1, 3) or atras), pA:Lerp(pB, st.t) + Vector3.new(0, 1.5, 0))
		local q = math.clamp((el - 1.15) / 0.8, 0, 1)
		local goal = hombro:Lerp(lado, q * q * (3 - 2 * q)) * CFrame.Angles(0, 0, calma and 0 or math.rad(2.2) * math.sin(el * 0.9)) * CFrame.new(math.noise(el * 13, 1) * j * 2, math.noise(el * 13, 2) * j * 2, 0)
		local a = math.clamp(el / 0.45, 0, 1)
		cam.CFrame = from:Lerp(goal, a * a * (3 - 2 * a))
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
function Clash.Start(pA, pB, t, iAmB, mine)
	Clash.Stop()
	local folder = Instance.new("Folder")
	folder.Name = "KiClash"
	folder.Parent = workspace

	local st = {t = t, target = t, speed = 8, kick = 0, boostA = 0, boostB = 0}
	local colA, colB = {CFG.CYAN, CFG.BLUE}, {RIVAL, RIVAL2}
	if iAmB then colA, colB = colB, colA end
	local endA, beamsA, ballA = beamSet(folder, pA, pB, colA[1], colA[2])
	local endB, beamsB, ballB = beamSet(folder, pB, pA, colB[1], colB[2])

	local start = pA:Lerp(pB, t)
	local core = newBall(3.2, CFG.WHITE, 1, start, folder)
	local glow = newBall(5.5, colA[1], 1, start, folder)
	local orbFx = (Utils or require(script.Parent.Utils)).energyOrb(core, colA[1], colB[1])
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
		Size = NSQ(0, 1.4, 1, 0),
		Transparency = NSQ(0, 0, 1, 1),
		Lifetime = NumberRange.new(0.25, 0.6),
		Rate = 110 * (CFG.PART_MULT or 1),
		Speed = NumberRange.new(30, 80),
		SpreadAngle = Vector2.new(180, 180),
		Texture = CFG.PARTICLE_SPARK_TEXTURE or "",
	})

	local el, ringAcc, dustAcc, starAcc, aireAcc, surcoAcc, rocaAcc = 0, 0, 0, 0, 0, 0, 0
	local grieta = start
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
			if c then for _, e in ipairs(es) do e.Color = ColorSequence.new(c:Lerp(Color3.new(1, 1, 1), 0.35)) end end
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
		local pos = pA:Lerp(pB, st.t) + jitter
		local pulse = (1 + 0.12 * math.sin(el * (22 + 14 * tension)) + math.noise(el * 6, 7, 0) * 0.15) * (1 + 0.9 * tension + 0.6 * st.kick)
		core.Size = Vector3.one * 4 * pulse
		glow.Size = Vector3.one * 7 * pulse
		orbFx.resize(6.5 * math.min(pulse, 1.55)) -- pequeña a propósito: más grande, el suelo la corta en línea recta
		viento.part.Position = pos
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
		endA.Position, endB.Position = pos, pos
		light.Brightness = 2.2 + 0.8 * math.sin(el * 30) + 2 * st.kick
		sparks.Rate = 110 * (CFG.PART_MULT or 1) * (1 + 1.5 * tension)
		-- el haz de quien va ganando es más grueso
		local wob = 1 + math.noise(el * 14, 5, 0) * 0.18
		local ka, kb = wob * (0.55 + 0.9 * st.t + st.boostA), wob * (0.55 + 0.9 * (1 - st.t) + st.boostB)
		for i, b in ipairs(beamsA) do b.beam.Width0, b.beam.Width1 = b.width * ka * (i == 1 and 1 or 0.4), b.width * ka * 1.25 end
		ballA.Size = Vector3.one * (1.5 + 0.6 * ka)
		for i, b in ipairs(beamsB) do b.beam.Width0, b.beam.Width1 = b.width * kb * (i == 1 and 1 or 0.4), b.width * kb * 1.25 end
		ballB.Size = Vector3.one * (1.5 + 0.6 * kb)

		ringAcc = ringAcc + dt
		if ringAcc > 0.7 - 0.35 * tension then
			ringAcc = 0
			Extras.lightningBolts(folder, pos, 3 + math.floor(3 * tension), 13 + 9 * tension)
		end
		starAcc = starAcc + dt
		if starAcc > 0.12 then -- destellos dibujados en el punto de choque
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
				Extras.dustRing(folder, hit.Position, 9 + 8 * tension)
				VFX.spawnExpandingRing(folder, hit.Position + hit.Normal * 0.4, hit.Normal, 0, 30 + 18 * tension, 0.6, BLANCO)
			end
		end
	end)

	current = {folder = folder, conn = conn, st = st, viento = viento, pA = pA, pB = pB, axis = axis, colA = colA[1], colB = colB[1]}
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
	c.st.speed = 14
	c.st.kick = 1
	if aWins then c.st.boostA = 1.4 else c.st.boostB = 1.4 end
	c.viento.golpe()
	-- el rayo ganador atraviesa al otro abriendo el aire a su paso
	local fin = Instance.new("Folder")
	fin.Name = "KiClashFin"
	fin.Parent = workspace
	Debris:AddItem(fin, 1.6)
	local de, a = c.pA:Lerp(c.pB, c.st.t), aWins and c.pB or c.pA
	for i = 0, 3 do VFX.spawnExpandingRing(fin, de:Lerp(a, i / 3), c.axis, i * 0.07, 22 + i * 9, 0.6, i % 2 == 0 and BLANCO or (aWins and c.colA or c.colB)) end
	task.delay(0.3, function()
		if onDone then onDone() end
		if current ~= c then return end
		c.conn:Disconnect()
		c.folder:Destroy()
		current = nil
		task.delay(0.55, function() -- la cámara se queda un instante a ver la explosión
			if not current then stopCamera() end
		end)
	end)
end

return Clash
