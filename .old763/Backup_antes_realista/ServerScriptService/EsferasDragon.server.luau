--[[
EsferasDragon (Script de servidor)
Siete esferas escondidas por el mapa. Cada jugador busca las SUYAS: el servidor decide dónde están,
comprueba que de verdad está al lado al cogerlas y guarda cuáles tiene (atributo Esferas, un bit por esfera).
Con las siete, en el altar, se invoca al dragón y concede UN deseo. Después las esferas se vuelven piedra
DESCANSO segundos y reaparecen en otros escondites. No se guarda al salir del juego.
]]
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local SSS = game:GetService("ServerScriptService")
local remotes = RS:WaitForChild("KamehamehaRemotes")
local Skills = require(RS:WaitForChild("SkillsConfig"))
local PlayerData = require(SSS:WaitForChild("PlayerData"))
local altar = workspace:WaitForChild("Mapa"):WaitForChild("AltarEsferas")

local DESCANSO = 300  -- segundos hasta que vuelven a aparecer
local SUBIDA   = 7.5  -- lo que tarda el dragón en subir (igual que en InvocacionDragon)
local ELEGIR   = 30   -- tiempo para pedir el deseo
local TODAS    = 127

-- escondites: siete vueltas de siete. Sin altura = sobre el suelo
local RONDAS = {
	{{-60, 150}, {150, -30}, {-180, -60}, {0, -180}, {-320, 150}, {-70, 290}, {-170, -398, 356}},
	{{-200, 120}, {230, 150}, {120, -260}, {-500, 90}, {200, 300}, {-120, -300}, {-176, -424, 214}},
	{{-232, 262}, {330, 130}, {-60, -420}, {-300, 60}, {260, -330}, {400, 60}, {-215, -430, 356}},
	{{0, 330}, {-220, -220}, {90, -400}, {-560, 30}, {-100, -150}, {30, -340}, {-176, -436, 214}},
	{{-644, 335, 6}, {360, -165}, {-140, 40}, {214, 522}, {-90, -240}, {230, -120}, {-170, -398, 356}}, -- cueva de la cascada, nave
	{{-640, 320, 230}, {420, -185}, {-250, -20}, {100, 498}, {150, -330}, {-480, 120}, {-176, -424, 214}}, -- lo alto de la cascada
	{{-170, 306}, {404, 116, 5}, {489, 58}, {-40, -290}, {-300, -110}, {-232, 525}, {-170, -398, 356}}, -- granja (detrás del molino), islote y trasera del dojo, iglú
}
local params = RaycastParams.new()
local spots = {}
for r, list in ipairs(RONDAS) do
	spots[r] = {}
	for n, p in ipairs(list) do
		local hit = workspace:Raycast(Vector3.new(p[1], p[3] or 60, p[2]), Vector3.new(0, -120, 0), params)
		spots[r][n] = (hit and hit.Position or Vector3.new(p[1], p[3] or 3, p[2])) + Vector3.new(0, 2.6, 0)
		altar:SetAttribute(string.format("P%d_%d", r, n), spots[r][n])
	end
end

local function event(name)
	local e = Instance.new("RemoteEvent")
	e.Name = name
	e.Parent = remotes
	return e
end
local take, wish, show = event("EsferaCoger"), event("Deseo"), event("DragonShow")

local function setup(plr)
	plr:SetAttribute("Esferas", 0)
	plr:SetAttribute("EsferasRonda", math.random(#RONDAS))
	plr:SetAttribute("EsferasVuelven", 0) -- hora del servidor a la que reaparecen
end
Players.PlayerAdded:Connect(setup)
for _, plr in ipairs(Players:GetPlayers()) do setup(plr) end

local function rootOf(plr)
	local char = plr.Character
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	return hum and hum.Health > 0 and char:FindFirstChild("HumanoidRootPart") or nil
end

take.OnServerEvent:Connect(function(plr, n)
	if type(n) ~= "number" or n % 1 ~= 0 or n < 1 or n > 7 then return end
	if workspace:GetServerTimeNow() < (plr:GetAttribute("EsferasVuelven") or 0) then return end
	local mask, bit = plr:GetAttribute("Esferas") or 0, 2 ^ (n - 1)
	if bit32.band(mask, bit) ~= 0 then return end
	local root = rootOf(plr)
	if not root or (root.Position - spots[plr:GetAttribute("EsferasRonda")][n]).Magnitude > 18 then return end
	plr:SetAttribute("Esferas", mask + bit)
end)

-- ═════ Los deseos ═════
local WISHES = {
	poder = function(plr) -- exactamente lo que pide tu nivel actual para subir uno
		local lv = PlayerData.level(plr)
		SSS:WaitForChild("DarExperiencia"):Fire(plr, Skills.xpForLevel(lv + 1) - Skills.xpForLevel(lv))
	end,
	vida = function() -- para todos los que están en el servidor
		for _, p in ipairs(Players:GetPlayers()) do
			local root = rootOf(p)
			if root then
				local hum = p.Character:FindFirstChildOfClass("Humanoid")
				hum.Health = hum.MaxHealth
				p:SetAttribute("Ki", p:GetAttribute("KiMax") or 100)
				remotes.SkillFx:FireAllClients(p.Character, "regeneration", root.Position, root.Position, 3)
			end
		end
	end,
	ki = function(plr)
		task.spawn(function()
			local stop = os.clock() + 60
			while os.clock() < stop and plr.Parent do
				plr:SetAttribute("Ki", plr:GetAttribute("KiMax") or 100)
				task.wait(0.25)
			end
		end)
	end,
}

local active -- {plr, abierto, elegido}
wish.OnServerEvent:Connect(function(plr, id)
	if active and active.plr == plr and active.open and not active.choice and type(id) == "string" and WISHES[id] then active.choice = id end
end)

local stone = Instance.new("Attachment")
stone.Name = "Invocar"
stone.Parent = altar:FindFirstChildWhichIsA("BasePart", true)
stone.WorldPosition = Vector3.new(altar:GetPivot().Position.X, 4, altar:GetPivot().Position.Z)
local prompt = Instance.new("ProximityPrompt")
prompt.Name = "Altar" -- AvisosUI dice cuántas te faltan
prompt.ActionText, prompt.ObjectText = "Invocar al dragón", "Altar de las esferas"
prompt.KeyboardKeyCode = Enum.KeyCode.H
prompt.HoldDuration = 0.6
prompt.MaxActivationDistance = 20 -- el altar mide 15 de ancho
prompt.RequiresLineOfSight = false
prompt.Style = Enum.ProximityPromptStyle.Custom
prompt.Parent = stone

prompt.Triggered:Connect(function(plr)
	if active or plr:GetAttribute("Esferas") ~= TODAS or not rootOf(plr) then return end
	active = {plr = plr}
	local mine = active
	prompt.Enabled = false
	plr:SetAttribute("Esferas", 0)
	plr:SetAttribute("EsferasRonda", plr:GetAttribute("EsferasRonda") % #RONDAS + 1)
	plr:SetAttribute("EsferasVuelven", workspace:GetServerTimeNow() + DESCANSO)
	show:FireAllClients("ven", plr)
	task.wait(SUBIDA)
	mine.open = true
	if plr.Parent then show:FireClient(plr, "elige", ELEGIR) end
	local t0 = os.clock()
	while not mine.choice and plr.Parent and os.clock() - t0 < ELEGIR + 1 do task.wait(0.1) end
	mine.open = false
	local id = mine.choice or "vida" -- si no elige (o se va), cura a todos
	show:FireAllClients("concede", plr, id)
	task.wait(1.2)
	if plr.Parent or id == "vida" then
		local ok, err = pcall(WISHES[id], plr)
		if not ok then warn("[Esferas] deseo", id, err) end
	end
	task.wait(6)
	active = nil
	prompt.Enabled = true
end)
