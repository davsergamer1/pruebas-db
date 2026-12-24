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
		beam.Transparency = (i == 1) and NSQ(0, 0, 1, 0) or NSQ(0, 1, i == 2 and 0.07 or 0.16, l[4], 1, l[4])
		beam.Segments = 24
		beams[i] = {beam = beam, width = l[1]}
	end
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

-- ── Cámara de lado: se ven los dos luchadores y el punto de choque ──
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
	local side = (pB - pA).Unit:Cross(Vector3.yAxis)
	side = (side.Magnitude > 0.05) and side.Unit or Vector3.xAxis
	if iAmB then side = -side end -- el jugador local sale siempre a la izquierda, como en la barra
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	local skip = {workspace:FindFirstChild("KiClash")}
	for _, p in ipairs(game:GetService("Players"):GetPlayers()) do skip[#skip + 1] = p.Character end
	skip[#skip + 1] = workspace:FindFirstChild("NPCs")
	params.FilterDescendantsInstances = skip
	RunService:BindToRenderStep(STEP, Enum.RenderPriority.Camera.Value + 2, function(dt)
		el = el + dt
		-- pantallas estrechas: hay que alejarse más para que quepan los dos
		local wide = math.tan(math.rad(cam.FieldOfView) / 2) * math.max(cam.ViewportSize.X / math.max(cam.ViewportSize.Y, 1), 0.5)
		local dist = math.clamp((sep / 2 + 12) / wide, 22, 170) * (1 - 0.12 * math.clamp(el / 8, 0, 1)) -- se acerca poco a poco
		local focus = pA:Lerp(pB, 0.5 + (st.t - 0.5) * 0.1) + Vector3.new(0, dist * 0.08, 0)
		local offset = side * dist + Vector3.new(0, dist * 0.16, 0)
		local hit = workspace:Raycast(focus, offset, params)
		local eye = hit and (hit.Position - offset.Unit * 1.5) or (focus + offset)
		local j = 0.12 + 0.35 * st.kick + 0.1 * math.clamp(el / 8, 0, 1)
		local goal = CFrame.lookAt(eye, focus) * CFrame.new(math.noise(el * 13, 1) * j * 2, math.noise(el * 13, 2) * j * 2, 0)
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

	local axis = (pB - pA).Unit
	local el, ringAcc, dustAcc, starAcc = 0, 0, 0, 0
	local ground = RaycastParams.new()
	ground.FilterType = Enum.RaycastFilterType.Exclude
	ground.FilterDescendantsInstances = {folder, workspace:FindFirstChild("Efectos"), workspace:FindFirstChild("NPCs")}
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
		orbFx.resize(9 * pulse)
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
			Extras.hitStar(folder, pos, (20 + 16 * tension + 10 * st.kick) * (0.8 + math.random() * 0.4), (math.random() < 0.5) and colA[1] or colB[1], 0.18)
		end
		dustAcc = dustAcc + dt
		if dustAcc > 1.6 then -- el suelo se levanta debajo del choque
			dustAcc = 0
			local hit = workspace:Raycast(pos, Vector3.new(0, -40, 0), ground)
			if hit then Extras.dustRing(folder, hit.Position, 6 + 6 * tension) end
		end
	end)

	current = {folder = folder, conn = conn, st = st, pA = pA, pB = pB, axis = axis, colA = colA[1], colB = colB[1]}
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
	Extras.hitStar(c.folder, pos, 46, col, 0.35)
	Extras.lightningBolts(c.folder, pos, 9, 24, col)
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
