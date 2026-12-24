--[[
PersonajeServer (Script)
Quien llega sin personaje va al lugar de creación (Personaje.LUGAR_CREADOR); al terminar vuelve al juego con él puesto.
Si ese lugar aún no existe o el viaje falla, el personaje se crea aquí mismo.
Guardado: DataStore "Personajes_v1", clave "User_<UserId>". Si la lectura falla no se guarda nada, para no pisar datos.
]]
local Players = game:GetService("Players")
local DataStoreService = game:GetService("DataStoreService")
local TeleportService = game:GetService("TeleportService")
local RunService = game:GetService("RunService")
local RS = game:GetService("ReplicatedStorage")
local Personaje = require(RS:WaitForChild("Personaje"))
local remotes = RS:WaitForChild("PersonajeRemotes")

-- el lugar de creación se busca por su nombre entre los lugares de esta experiencia: no hay que copiar ningún número
if Personaje.LUGAR_CREADOR == 0 then
	local ok, err = pcall(function()
		local paginas = game:GetService("AssetService"):GetGamePlacesAsync()
		while true do
			for _, l in ipairs(paginas:GetCurrentPage()) do
				if l.PlaceId ~= Personaje.LUGAR_JUEGO and l.Name:lower():find("creador de personaje", 1, true) then Personaje.LUGAR_CREADOR = l.PlaceId end
			end
			if paginas.IsFinished or Personaje.LUGAR_CREADOR ~= 0 then break end
			paginas:AdvanceToNextPageAsync()
		end
	end)
	if not ok then warn("[Personaje] No se pudo buscar el lugar de creación: " .. tostring(err)) end
end
local EN_CREADOR = workspace:GetAttribute("EsCreador") == true or (Personaje.LUGAR_CREADOR ~= 0 and game.PlaceId == Personaje.LUGAR_CREADOR)
local store
pcall(function() store = DataStoreService:GetDataStore("Personajes_v1") end)

local datos, creando, ocupado, legible = {}, {}, {}, {}

-- la raza va en un atributo del jugador: de ahí salen sus ventajas y desventajas (RazasStats)
local function ponerRaza(plr)
	plr:SetAttribute("Raza", datos[plr] and Personaje.RAZAS[datos[plr].raza].id or nil)
end
local function escudo(plr, si) -- mientras crea el personaje no se le puede hacer daño
	local c = plr.Character
	local e = c and c:FindFirstChild("EscudoCreador")
	if si and c and not e then
		e = Instance.new("ForceField")
		e.Name, e.Visible, e.Parent = "EscudoCreador", false, c
	elseif not si and e then
		e:Destroy()
	end
end

local function poner(plr, char)
	local d = datos[plr]
	if not d then return end
	char:WaitForChild("Head", 10)
	char:WaitForChild("Humanoid", 10)
	if not (char:FindFirstChild("Torso") or char:FindFirstChild("LowerTorso")) then task.wait() end
	if char.Parent then Personaje.vestir(char, d) end
	if creando[plr] then escudo(plr, true) end
end

local function viajar(plr, lugar)
	for intento = 1, 3 do
		local ok, err = pcall(function() TeleportService:TeleportAsync(lugar, {plr}) end)
		if ok then return true end
		warn("[Personaje] Teletransporte fallido (" .. intento .. "): " .. tostring(err))
		task.wait(1)
	end
	return false
end

local function crearAqui(plr)
	if not plr.Parent then return end
	creando[plr] = true
	plr:SetAttribute("Creando", true)
	escudo(plr, true)
	remotes.Abrir:FireClient(plr, "abrir", datos[plr])
end

local function leer(plr)
	if not store or plr.UserId <= 0 then return false end
	for intento = 1, 3 do
		local ok, r = pcall(function() return store:GetAsync("User_" .. plr.UserId) end)
		if ok then return true, r end
		if RunService:IsStudio() then return false end
		task.wait(intento)
	end
	return false
end

local function entrar(plr)
	if datos[plr] or legible[plr] ~= nil then return end
	legible[plr] = false
	plr.CharacterAdded:Connect(function(c) poner(plr, c) end)
	local ok, r = leer(plr)
	legible[plr] = ok
	if ok and type(r) == "table" and not EN_CREADOR then
		datos[plr] = Personaje.limpiar(r)
		ponerRaza(plr)
		if plr.Character then poner(plr, plr.Character) end
		return
	end
	-- mientras tanto, un guerrero sencillo en vez del muñeco gris
	datos[plr] = Personaje.limpiar(r)
	if plr.Character then poner(plr, plr.Character) end
	if not ok and not RunService:IsStudio() then
		warn("[Personaje] No se pudo leer el personaje de " .. plr.Name .. "; juega con uno básico y no se guarda")
		return
	end
	if RunService:IsStudio() and workspace:GetAttribute("SaltarCreador") then return end
	if not EN_CREADOR and Personaje.LUGAR_CREADOR ~= 0 and viajar(plr, Personaje.LUGAR_CREADOR) then return end
	crearAqui(plr)
end

-- el viaje puede fallar después de empezar: entonces se crea aquí
TeleportService.TeleportInitFailed:Connect(function(plr, resultado, mensaje, lugar)
	warn("[Personaje] " .. tostring(resultado) .. ": " .. tostring(mensaje))
	if lugar == Personaje.LUGAR_CREADOR then
		crearAqui(plr)
	else
		ocupado[plr] = nil
		remotes.Abrir:FireClient(plr, "fallo")
	end
end)

remotes.Guardar.OnServerInvoke = function(plr, raw)
	if not creando[plr] or ocupado[plr] then return false end
	ocupado[plr] = true
	local d = Personaje.limpiar(raw)
	if legible[plr] then
		local ok, err = pcall(function() store:UpdateAsync("User_" .. plr.UserId, function() return d, {plr.UserId} end) end)
		if not ok then
			warn("[Personaje] No se pudo guardar: " .. tostring(err))
			ocupado[plr] = nil
			return false, "No se pudo guardar. Inténtalo otra vez."
		end
	end
	datos[plr] = d
	ponerRaza(plr)
	if EN_CREADOR then
		if not viajar(plr, Personaje.LUGAR_JUEGO) then ocupado[plr] = nil return false, "No se pudo entrar. Inténtalo otra vez." end
		return true, "viaje"
	end
	creando[plr], ocupado[plr] = nil, nil
	if plr.Character then poner(plr, plr.Character) end
	plr:SetAttribute("Creando", nil)
	escudo(plr, false)
	return true
end

-- Espejo del guerrero: junto a la salida, para rehacer el personaje cuando se quiera
local espejo = workspace:FindFirstChild("Mapa") and workspace.Mapa:FindFirstChild("EspejoGuerrero")
local aviso = espejo and espejo:FindFirstChildWhichIsA("ProximityPrompt", true)
if aviso then
	aviso.Triggered:Connect(function(plr)
		if creando[plr] or ocupado[plr] or legible[plr] == nil then return end
		creando[plr] = true
		if Personaje.LUGAR_CREADOR ~= 0 and viajar(plr, Personaje.LUGAR_CREADOR) then
			task.delay(12, function() if plr.Parent and not plr:GetAttribute("Creando") then creando[plr] = nil end end)
			return
		end
		crearAqui(plr)
	end)
end

Players.PlayerAdded:Connect(entrar)
for _, p in ipairs(Players:GetPlayers()) do task.spawn(entrar, p) end
Players.PlayerRemoving:Connect(function(p) datos[p], creando[p], ocupado[p], legible[p] = nil, nil, nil, nil end)
