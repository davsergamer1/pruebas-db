--[[
PersonajeServer (Script)
Quien llega sin personaje lo crea AQUÍ MISMO, sin cambiar de lugar: a un jugador nuevo se le cerraba Roblox en ese viaje.
Para volver a mandarlo al lugar de creación (Personaje.LUGAR_CREADOR), pon VIAJAR = true.
Quien ya tiene personaje ve al entrar el MENÚ PRINCIPAL (MenuPrincipal): jugar, elegir entre 3 ranuras, editar y borrar.
Guardado: DataStore "Personajes_v1", clave "User_<UserId>" (ranura 1; las otras añaden "_2" y "_3"). El progreso de cada ranura
lo lleva PlayerData. Si la lectura falla no se guarda nada, para no pisar datos.
]]
local Players = game:GetService("Players")
local DataStoreService = game:GetService("DataStoreService")
local TeleportService = game:GetService("TeleportService")
local RunService = game:GetService("RunService")
local HttpService = game:GetService("HttpService")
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
local PRUEBA = RunService:IsStudio() and workspace:GetAttribute("GuardadoPrueba") == true
pcall(function() store = DataStoreService:GetDataStore(PRUEBA and "Personajes_prueba" or "Personajes_v1") end)
local RANURAS = 3
local VIAJAR = false -- true = los nuevos van al lugar «Creador de personaje»
local PlayerData = not EN_CREADOR and require(script.Parent:WaitForChild("PlayerData")) or nil -- en el lugar de creación no hay progreso
local function clave(plr, n) return "User_" .. plr.UserId .. (n > 1 and "_" .. n or "") end

local datos, creando, ocupado, legible = {}, {}, {}, {}
local ranuras = {}  -- [jugador] = {[1..3] = datos del personaje, o false si está vacía}
local editando = {} -- [jugador] = ranura que se está creando o cambiando desde el menú

-- la raza va en un atributo del jugador: de ahí salen sus ventajas y desventajas (RazasStats)
-- "Aspecto" es su personaje completo, para que la pantalla de carga lo enseñe ("" = aún no tiene)
local function ponerRaza(plr)
	plr:SetAttribute("Aspecto", datos[plr] and HttpService:JSONEncode(datos[plr]) or "")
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

local function leer(plr, n)
	if not store or plr.UserId <= 0 then return false end
	for intento = 1, 3 do
		local ok, r = pcall(function() return store:GetAsync(clave(plr, n)) end)
		if ok then return true, r end
		if RunService:IsStudio() then return false end
		task.wait(intento)
	end
	return false
end

-- lo que enseña el menú principal
local function resumen(plr)
	local lista = {}
	for n = 1, RANURAS do
		local d = ranuras[plr] and ranuras[plr][n]
		lista[n] = d and {d = d, nivel = PlayerData.nivelDe(plr, n)} or false
	end
	return {activa = PlayerData.ranura(plr), ranuras = lista}
end
local function abrirMenu(plr)
	creando[plr] = true
	plr:SetAttribute("Creando", true)
	escudo(plr, true)
	remotes.AbrirMenu:FireClient(plr, resumen(plr))
end
local function salirAJugar(plr)
	creando[plr], editando[plr] = nil, nil
	plr:SetAttribute("Creando", nil)
	escudo(plr, false)
end

-- pone en uso otra ranura: progreso, raza y aspecto. El cuerpo se renueva para no arrastrar transformaciones.
local function usarRanura(plr, n)
	if PlayerData.ranura(plr) ~= n and not PlayerData.cambiarRanura(plr, n) then return false end
	datos[plr] = ranuras[plr][n]
	ponerRaza(plr)
	script.Parent.RecargarDatos:Fire(plr)
	pcall(function() plr:LoadCharacterAsync() end)
	return true
end

local function entrar(plr)
	if datos[plr] or legible[plr] ~= nil then return end
	legible[plr] = false
	plr.CharacterAdded:Connect(function(c) poner(plr, c) end)
	local ok, r = leer(plr, 1)
	if PlayerData and ok then
		PlayerData.waitLoaded(plr)
		local lista = {type(r) == "table" and Personaje.limpiar(r) or false}
		for n = 2, RANURAS do
			local bien, x = leer(plr, n)
			if not bien then ok = false break end
			lista[n] = type(x) == "table" and Personaje.limpiar(x) or false
		end
		ranuras[plr] = lista
	end
	if not plr.Parent then return end
	legible[plr] = ok
	if ok and PlayerData then
		local lista = ranuras[plr]
		local n = PlayerData.ranura(plr)
		if not lista[n] then -- la ranura en uso se borró: vale la primera que tenga personaje
			for i = 1, RANURAS do
				if lista[i] and PlayerData.cambiarRanura(plr, i) then
					n = i
					script.Parent:WaitForChild("RecargarDatos"):Fire(plr)
					break
				end
			end
		end
		if lista[n] then
			datos[plr] = lista[n]
			ponerRaza(plr)
			if plr.Character then poner(plr, plr.Character) end
			if RunService:IsStudio() and workspace:GetAttribute("SaltarCreador") then return end
			local viaje = plr:GetJoinData()
			if viaje and viaje.SourcePlaceId == Personaje.LUGAR_CREADOR and Personaje.LUGAR_CREADOR ~= 0 then return end -- acaba de crearlo: directo a jugar
			abrirMenu(plr)
			return
		end
	end
	-- mientras tanto, un guerrero sencillo en vez del muñeco gris
	plr:SetAttribute("Aspecto", "")
	datos[plr] = Personaje.limpiar(r)
	if plr.Character then poner(plr, plr.Character) end
	if not ok and not RunService:IsStudio() then
		warn("[Personaje] No se pudo leer el personaje de " .. plr.Name .. "; juega con uno básico y no se guarda")
		return
	end
	if RunService:IsStudio() and workspace:GetAttribute("SaltarCreador") then return end
	if VIAJAR and not EN_CREADOR and not RunService:IsStudio() and Personaje.LUGAR_CREADOR ~= 0 and viajar(plr, Personaje.LUGAR_CREADOR) then return end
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
	local n = editando[plr] or (PlayerData and PlayerData.ranura(plr)) or 1
	if legible[plr] then
		local ok, err = pcall(function() store:UpdateAsync(clave(plr, n), function() return d, {plr.UserId} end) end)
		if not ok then
			warn("[Personaje] No se pudo guardar: " .. tostring(err))
			ocupado[plr] = nil
			return false, "No se pudo guardar. Inténtalo otra vez."
		end
	end
	if editando[plr] then -- venía del menú principal: vuelve a él con la ranura ya en uso
		ranuras[plr][n] = d
		local bien = usarRanura(plr, n)
		editando[plr], ocupado[plr] = nil, nil
		if not bien then return false, "Personaje guardado, pero no se pudo cambiar de ranura. Inténtalo otra vez." end
		return true, "menu", resumen(plr)
	end
	if ranuras[plr] then ranuras[plr][n] = d end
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

-- ═════ Menú principal: todo lo decide el servidor ═════
-- Devuelve: éxito, mensaje de error o datos
local ACCIONES = {
	jugar = function(plr)
		if not datos[plr] then return false, "Crea antes un personaje." end
		salirAJugar(plr)
		return true
	end,
	elegir = function(plr, n)
		if not ranuras[plr][n] then return false, "Esa ranura está vacía." end
		if not usarRanura(plr, n) then return false, "No se pudo cambiar de personaje. Inténtalo otra vez." end
		return true, resumen(plr)
	end,
	editar = function(plr, n) -- también sirve para crear en una ranura vacía
		editando[plr] = n
		return true, ranuras[plr][n] or nil
	end,
	volver = function(plr) -- salir del creador sin guardar
		editando[plr] = nil
		return true, resumen(plr)
	end,
	borrarProgreso = function(plr, n)
		if not ranuras[plr][n] then return false, "Esa ranura está vacía." end
		if not PlayerData.borrarProgreso(plr, n) then return false, "No se pudo borrar. No se ha cambiado nada." end
		if n == PlayerData.ranura(plr) then script.Parent.RecargarDatos:Fire(plr) end
		return true, resumen(plr)
	end,
	borrarPersonaje = function(plr, n)
		if not ranuras[plr][n] then return false, "Esa ranura está vacía." end
		local otra
		for i = 1, RANURAS do if i ~= n and ranuras[plr][i] then otra = otra or i end end
		if not otra then return false, "Es tu único personaje. Puedes editarlo o borrar su progreso." end
		if n == PlayerData.ranura(plr) and not usarRanura(plr, otra) then return false, "No se pudo borrar. No se ha cambiado nada." end
		if not PlayerData.borrarProgreso(plr, n) then return false, "No se pudo borrar. No se ha cambiado nada." end
		if not pcall(function() store:RemoveAsync(clave(plr, n)) end) then return false, "Se borró su progreso, pero no el personaje. Inténtalo otra vez." end
		ranuras[plr][n] = false
		return true, resumen(plr)
	end,
}
remotes.MenuAccion.OnServerInvoke = function(plr, que, n)
	local f = type(que) == "string" and ACCIONES[que]
	if not f or not creando[plr] or not ranuras[plr] or ocupado[plr] then return false, "Espera un momento." end
	if que ~= "jugar" and que ~= "volver" then
		if n ~= 1 and n ~= 2 and n ~= 3 then return false end
		if not legible[plr] or not PlayerData.puedeGuardar(plr) then return false, "Ahora no se puede guardar. Vuelve a entrar en un rato." end
	end
	ocupado[plr] = true
	local ok, bien, r = pcall(f, plr, n)
	ocupado[plr] = nil
	if not ok then warn("[Personaje] Menú, " .. que .. ": " .. tostring(bien)) return false, "Algo falló. Inténtalo otra vez." end
	return bien, r
end

-- Volver al menú en plena partida: desde el espejo del guerrero o desde el menú M
local function volverAlMenu(plr)
	if creando[plr] or ocupado[plr] or not ranuras[plr] or not datos[plr] then return end
	local h = plr.Character and plr.Character:FindFirstChildOfClass("Humanoid")
	if not h or h.Health <= 0 then return end
	abrirMenu(plr)
end
remotes.AbrirMenu.OnServerEvent:Connect(volverAlMenu)
local espejo = workspace:FindFirstChild("Mapa") and workspace.Mapa:FindFirstChild("EspejoGuerrero")
local aviso = espejo and espejo:FindFirstChildWhichIsA("ProximityPrompt", true)
if aviso then aviso.Triggered:Connect(volverAlMenu) end

Players.PlayerAdded:Connect(entrar)
for _, p in ipairs(Players:GetPlayers()) do task.spawn(entrar, p) end
Players.PlayerRemoving:Connect(function(p) datos[p], creando[p], ocupado[p], legible[p], ranuras[p], editando[p] = nil, nil, nil, nil, nil, nil end)
