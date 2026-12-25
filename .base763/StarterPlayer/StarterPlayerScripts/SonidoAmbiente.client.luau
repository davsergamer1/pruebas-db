--[[
SonidoAmbiente (LocalScript): sonido de fondo según la zona en la que estás.
Pájaros en la pradera, olas en la playa, agua en la fuente, público en la arena y viento
en el desierto o a gran altura, corral en la granja, estanque en el dojo, lava en el volcán
y grillos por la noche. Cada uno sube y baja poco a poco al moverte.
Para bajarlo todo a la vez cambia GENERAL; con 0 queda en silencio.
]]
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local player = Players.LocalPlayer

local GENERAL = 1

local out = Instance.new("AudioDeviceOutput")
out.Name = "SalidaAmbiente"
out.Parent = script

local function track(name, asset, speed)
	local p = Instance.new("AudioPlayer")
	p.Name = name
	p.Asset = asset
	p.Looping = true
	p.Volume = 0
	p.PlaybackSpeed = speed or 1
	p.Parent = script
	local w = Instance.new("Wire")
	w.SourceInstance, w.TargetInstance = p, out
	w.Parent = p
	return p
end

local tracks = {
	pajaros = track("Pajaros", "rbxassetid://9112832297"),
	olas = track("Olas", "rbxassetid://9120572601"),
	fuente = track("Fuente", "rbxassetid://9120557306"),
	publico = track("Publico", "rbxassetid://9114010096"),
	granja = track("Granja", "rbxassetid://9112824481"),
	estanque = track("Estanque", "rbxassetid://9120557306", 0.85),
	grillos = track("Grillos", "rbxassetid://9112764573"),
	lava = track("Lava", "rbxassetid://318794788", 0.7),
	viento = track("Viento", "rbxasset://sounds/action_falling.ogg", 0.55),
}

-- 1 dentro de `full` studs del punto, 0 a partir de `zero`
local function around(pos, x, z, full, zero)
	local d = math.sqrt((pos.X - x) ^ 2 + (pos.Z - z) ^ 2)
	return math.clamp((zero - d) / (zero - full), 0, 1)
end

local goal = {pajaros = 0, olas = 0, fuente = 0, publico = 0, viento = 0, granja = 0, estanque = 0, grillos = 0, lava = 0}
local function listen(pos)
	local ground = math.clamp(1 - (pos.Y - 40) / 90, 0, 1) -- arriba del todo solo queda el viento
	local desert = math.max(around(pos, 120, -1130, 440, 560), around(pos, 1950, -1600, 330, 430), around(pos, -645, -1765, 230, 320))
	local shore = math.max(math.clamp((Vector2.new(pos.X, pos.Z).Magnitude - 430) / 130, 0, 1) * 0.8, around(pos, -1560, -145, 90, 260))
	-- las grabaciones vienen a niveles muy distintos: estos valores las igualan (medido)
	goal.olas = 2.3 * shore * ground
	goal.fuente = 0.1 * around(pos, -100, 1240, 14, 85) * ground
	goal.publico = 1.6 * around(pos, 1060, 1140, 80, 170) * ground
	goal.pajaros = 2.4 * (1 - desert) * (1 - 0.6 * shore) * ground
	local snow = around(pos, -1050, 1420, 230, 320) * ground
	goal.pajaros *= 1 - 0.85 * snow
	local night = game.Lighting:GetAttribute("Noche") or 0
	local dry = 1 - (game.Lighting:GetAttribute("Lluvia") or 0) -- con lluvia los animales se callan
	goal.pajaros *= (1 - 0.8 * night) * (0.3 + 0.7 * dry)
	goal.grillos = 1.9 * night * dry * (1 - 0.7 * desert) * (1 - 0.7 * shore) * (1 - snow) * ground
	goal.granja = 0.65 * around(pos, -265, 1240, 40, 120) * (1 - night) * dry * ground
	goal.estanque = 0.07 * around(pos, 1116, -659, 22, 80) * ground
	goal.lava = 0.4 * around(pos, 308, -1204, 30, 110) * math.clamp(1 - (pos.Y - 80) / 90, 0, 1)
	goal.viento = math.max(1.1 * desert, 2.2 * (1 - ground), 0.8 * snow)
end

local acc = 0
RunService.Heartbeat:Connect(function(dt)
	acc += dt
	if acc < 0.1 then return end
	local step = acc
	acc = 0
	local char = player.Character
	local root = char and char:FindFirstChild("HumanoidRootPart")
	if root then listen(root.Position) end
	for id, p in pairs(tracks) do
		local want = goal[id] * GENERAL
		local v = p.Volume + (want - p.Volume) * math.min(1, step * 1.6)
		if v < 0.004 and want == 0 then
			p.Volume = 0
			if p.IsPlaying then p:Stop() end
		else
			p.Volume = v
			if not p.IsPlaying then p:Play() end
		end
	end
end)
