--[[
====================================================
Arena.server.lua  (Script, ServerScriptService)
====================================================
Arena de combate por RONDAS (Workspace.Arena):

  - Párate en la marca dorada "Entrada". A los 5 s empieza el combate.
  - Si hay DOS jugadores en la marca, pelean entre ellos (PvP).
    Si hay uno solo, su rival es un Saibaman.
  - Cada ronda: los dos aparecen en lados opuestos con vida y ki al máximo.
    Pierde quien muere, quien se sale del ring, o quien tenga menos vida
    cuando se acaba el tiempo.
  - Gana el combate quien llega primero a WINS_NEEDED rondas. Las victorias
    de combate se guardan en la tabla de jugadores ("Victorias").

Los avisos (cuenta atrás, ronda, ganador) van por el remote ArenaMsg y los
dibuja ArenaUI en el cliente.
]]

local Players             = game:GetService("Players")
local ReplicatedStorage   = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local CFG = require(ReplicatedStorage:WaitForChild("KamehamehaConfig"))
local Api = require(ServerScriptService:WaitForChild("AbilityApi"))
while not (Api.ready and Api.spawnEnemyAt) do task.wait(0.1) end

local remotes = ReplicatedStorage:WaitForChild("KamehamehaRemotes")
local msg = remotes:FindFirstChild("ArenaMsg")
if not msg then
	msg = Instance.new("RemoteEvent")
	msg.Name = "ArenaMsg"
	msg.Parent = remotes
end

local arena  = workspace:WaitForChild("Arena")
local floor  = arena:WaitForChild("Piso")
local pad    = arena:WaitForChild("Entrada")
local spawnA = arena:WaitForChild("SpawnA")
local spawnB = arena:WaitForChild("SpawnB")

-- ═════ Ajustes ═════
local COUNTDOWN   = 5    -- s en la marca antes de empezar
local ROUND_TIME  = 90   -- s por ronda
local WINS_NEEDED = 2    -- rondas para ganar el combate (al mejor de 3)
local RING_MARGIN = 25   -- studs fuera del ring antes de perder por salirse
local PAD_RADIUS  = 9

local center = floor.Position
local ringRadius = floor.Size.Y / 2

-- ═════ Tabla de victorias ═════
local function onPlayer(plr)
	if plr:FindFirstChild("leaderstats") then return end
	local ls = Instance.new("Folder")
	ls.Name = "leaderstats"
	local wins = Instance.new("IntValue")
	wins.Name = "Victorias"
	wins.Parent = ls
	ls.Parent = plr
end
for _, plr in ipairs(Players:GetPlayers()) do onPlayer(plr) end
Players.PlayerAdded:Connect(onPlayer)

-- info (opcional): {kind = "round" | "fight" | "roundEnd" | "win", ...} para que el cliente ponga su presentación
local function announce(title, sub, seconds, info)
	msg:FireAllClients(title, sub or "", seconds or 2.5, info)
end

local function parts(model)
	local hum = model and model.Parent and model:FindFirstChildOfClass("Humanoid")
	local root = model and model:FindFirstChild("HumanoidRootPart")
	if hum and root and hum.Health > 0 then return hum, root end
	return nil
end

local function flatDist(a, b)
	return Vector3.new(a.X - b.X, 0, a.Z - b.Z).Magnitude
end

local function playersOnPad()
	local list = {}
	for _, plr in ipairs(Players:GetPlayers()) do
		local hum, root = parts(plr.Character)
		if hum and flatDist(root.Position, pad.Position) < PAD_RADIUS then
			list[#list + 1] = plr
		end
	end
	return list
end

-- Un luchador es un jugador ({plr}) o el Saibaman de la arena ({npc = true})
local function fighterName(f) return f.plr and f.plr.DisplayName or "Samurái errante" end
local function fighterModel(f)
	if f.plr then return f.plr.Character end
	return f.model
end

-- Coloca al luchador en su lado, con vida y ki al máximo. false si ya no está.
local function prepare(f, spot, lookAt)
	local pos = spot.Position + Vector3.new(0, 4, 0)
	if f.plr then
		if not f.plr.Parent then return false end
		local t0 = os.clock()
		while not parts(f.plr.Character) do -- puede estar reapareciendo de la ronda anterior
			if not f.plr.Parent or os.clock() - t0 > 12 then return false end
			task.wait(0.2)
		end
		local char = f.plr.Character
		local hum = parts(char)
		char:PivotTo(CFrame.lookAt(pos, Vector3.new(lookAt.X, pos.Y, lookAt.Z)))
		hum.Health = hum.MaxHealth
		f.plr:SetAttribute("Ki", f.plr:GetAttribute("KiMax") or CFG.KI_MAX)
		return true
	else
		if f.model then f.model:Destroy() end
		f.model = Api.spawnEnemyAt(spot.Position)
		return f.model ~= nil
	end
end

-- Devuelve 1 o 2 (quién gana la ronda) y el motivo
local function playRound(f1, f2)
	local t0 = os.clock()
	local lastShown
	while true do
		task.wait(0.25)
		local h1, r1 = parts(fighterModel(f1))
		local h2, r2 = parts(fighterModel(f2))
		if not h1 and not h2 then return 2, "los dos cayeron" end
		if not h1 then return 2, "K.O." end
		if not h2 then return 1, "K.O." end
		if flatDist(r1.Position, center) > ringRadius + RING_MARGIN then return 2, "salida del ring" end
		if flatDist(r2.Position, center) > ringRadius + RING_MARGIN then return 1, "salida del ring" end
		local left = ROUND_TIME - (os.clock() - t0)
		if left <= 0 then
			local a, b = h1.Health / h1.MaxHealth, h2.Health / h2.MaxHealth
			return (a >= b) and 1 or 2, "tiempo"
		end
		local shown = math.ceil(left)
		if shown <= 10 and shown ~= lastShown then
			lastShown = shown
			announce(tostring(shown), "", 1)
		end
	end
end

local function runMatch(p1, p2)
	local f1 = {plr = p1}
	local f2 = p2 and {plr = p2} or {npc = true}
	local score = {0, 0}
	local n1, n2 = fighterName(f1), fighterName(f2)
	local winner

	for round = 1, WINS_NEEDED * 2 - 1 do
		if not prepare(f1, spawnA, center) then winner = 2 break end
		if not prepare(f2, spawnB, center) then winner = 1 break end
		announce("RONDA " .. round, n1 .. "  vs  " .. n2, 2.4, {kind = "round", round = round, score = {score[1], score[2]}, need = WINS_NEEDED,
			a = {name = n1, plr = p1, model = fighterModel(f1)}, b = {name = n2, plr = p2, model = fighterModel(f2)}})
		task.wait(2.4)
		announce("¡PELEA!", "", 1.2, {kind = "fight"})

		local w, reason = playRound(f1, f2)
		score[w] = score[w] + 1
		announce((w == 1 and n1 or n2) .. " gana la ronda", string.format("%s  ·  %d - %d", reason, score[1], score[2]), 3, {kind = "roundEnd"})
		task.wait(3.5)
		if score[w] >= WINS_NEEDED then winner = w break end
	end

	winner = winner or ((score[1] >= score[2]) and 1 or 2)
	if f2.model then f2.model:Destroy() end
	local wf = (winner == 1) and f1 or f2
	announce("¡" .. fighterName(wf) .. " GANA EL COMBATE!", string.format("%d - %d", score[1], score[2]), 5, {kind = "win", center = center, plr = wf.plr})
	if wf.plr and wf.plr.Parent then
		local ls = wf.plr:FindFirstChild("leaderstats")
		local wins = ls and ls:FindFirstChild("Victorias")
		if wins then wins.Value = wins.Value + 1 end
	end
	task.wait(5)
end

-- ═════ Bucle principal ═════
task.spawn(function()
	while true do
		task.wait(0.5)
		if #playersOnPad() > 0 then
			local cancelled = false
			for i = COUNTDOWN, 1, -1 do
				announce("ARENA", "El combate empieza en " .. i .. "…  (sal de la marca para cancelar)", 1.2)
				task.wait(1)
				if #playersOnPad() == 0 then cancelled = true break end
			end
			if cancelled then
				announce("ARENA", "Cancelado", 1.5)
			else
				local queued = playersOnPad()
				if queued[1] then
					local ok, err = pcall(runMatch, queued[1], queued[2])
					if not ok then warn("[Arena] " .. tostring(err)) end
				end
			end
		end
	end
end)

print("[Arena] Lista: párate en la marca dorada para pelear")
