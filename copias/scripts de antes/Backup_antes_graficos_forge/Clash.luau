--[[
====================================================
Kamehameha / Clash.lua  (ModuleScript)
====================================================
Lo visual del choque de haces: dos haces (uno desde cada lanzador) que se
encuentran en una esfera de energía. El servidor manda dónde está el punto
de choque (0 = junto a A, 1 = junto a B) y aquí se interpola y se anima.

  Clash.Start(pA, pB, t)   Clash.Update(t)   Clash.End(aWins, onDone)   Clash.Stop()
]]

local RunService = game:GetService("RunService")
local Debris     = game:GetService("Debris")

local Utils  = require(script.Parent.Utils)
local VFX    = require(script.Parent.VFX)
local Extras = require(script.Parent.Extras)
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
		{2.6, CSQ(0, CFG.WHITE, 1, CFG.WHITE), 1.0, 0.0, CFG.BEAM_CORE_TEXTURE},
		{6.5, CSQ(0, mid, 1, mid), 0.5, 0.1, CFG.BEAM_MID_TEXTURE},
		{12,  CSQ(0, outer, 1, outer), 0.15, 0.35, CFG.BEAM_OUTER_TEXTURE},
	}
	local beams = {}
	for i, l in ipairs(layers) do
		local beam = createBeamObject(a, b, folder, CFG.USE_BEAM_TEXTURES and l[5] or "", 5, 10)
		beam.Width0, beam.Width1 = l[1], l[1]
		beam.Color = l[2]
		beam.LightEmission = l[3]
		beam.Transparency = NSQ(0, l[4], 1, l[4])
		beams[i] = {beam = beam, width = l[1]}
	end
	return b, beams
end

function Clash.Stop()
	if not current then return end
	if current.conn then current.conn:Disconnect() end
	if current.folder then current.folder:Destroy() end
	current = nil
end

function Clash.Start(pA, pB, t)
	Clash.Stop()
	local folder = Instance.new("Folder")
	folder.Name = "KiClash"
	folder.Parent = workspace

	local st = {t = t, target = t, speed = 8}
	local endA, beamsA = beamSet(folder, pA, pB, CFG.CYAN, CFG.BLUE)
	local endB, beamsB = beamSet(folder, pB, pA, RIVAL, RIVAL2)

	local start = pA:Lerp(pB, t)
	local core = newBall(3.2, CFG.WHITE, 0, start, folder)
	local glow = newBall(5.5, CFG.CYAN, 0.55, start, folder)
	local light = addLight(core, 8, 45, CFG.GLOW)
	local sparks = addParticles(core, {
		Color = CSQ(0, CFG.WHITE, 0.4, CFG.CYAN, 1, RIVAL),
		Size = NSQ(0, 1.4, 1, 0),
		Transparency = NSQ(0, 0, 1, 1),
		Lifetime = NumberRange.new(0.25, 0.6),
		Rate = 110 * (CFG.PART_MULT or 1),
		Speed = NumberRange.new(30, 80),
		SpreadAngle = Vector2.new(180, 180),
		Texture = CFG.PARTICLE_SPARK_TEXTURE or "",
	})

	local axis = (pB - pA).Unit
	local el, ringAcc = 0, 0
	local conn
	conn = RunService.Heartbeat:Connect(function(dt)
		if not folder.Parent then conn:Disconnect() return end
		el = el + dt
		st.t = st.t + (st.target - st.t) * math.clamp(dt * st.speed, 0, 1)
		local jitter = Vector3.new(math.noise(el * 9, 1, 0), math.noise(el * 9, 2, 0), math.noise(el * 9, 3, 0)) * 0.9
		local pos = pA:Lerp(pB, st.t) + jitter
		local pulse = 1 + 0.12 * math.sin(el * 22) + math.noise(el * 6, 7, 0) * 0.15
		core.Size = Vector3.one * 6.4 * pulse
		glow.Size = Vector3.one * 11 * pulse
		core.Position, glow.Position = pos, pos
		endA.Position, endB.Position = pos, pos
		light.Brightness = 7 + 4 * math.sin(el * 30)
		local wob = 1 + math.noise(el * 14, 5, 0) * 0.18
		for _, b in ipairs(beamsA) do b.beam.Width0, b.beam.Width1 = b.width * wob, b.width * wob * 1.15 end
		for _, b in ipairs(beamsB) do b.beam.Width0, b.beam.Width1 = b.width * wob, b.width * wob * 1.15 end

		ringAcc = ringAcc + dt
		if ringAcc > 0.3 then
			ringAcc = 0
			VFX.spawnExpandingRing(folder, pos, axis, 0, 16, 0.4, (math.random() < 0.5) and CFG.WHITE or CFG.CYAN)
			Extras.lightningBolts(folder, pos, 3, 13)
		end
	end)

	current = {folder = folder, conn = conn, st = st}
end

function Clash.Update(t)
	if current then current.st.target = t end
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
	task.delay(0.3, function()
		if current == c then Clash.Stop() end
		if onDone then onDone() end
	end)
end

return Clash
