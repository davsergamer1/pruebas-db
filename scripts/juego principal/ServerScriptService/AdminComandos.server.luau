--[[
AdminComandos (Script)
Comandos de administración por el chat. SOLO los pueden usar el creador del juego y quien él nombre con /admin.
El permiso se comprueba siempre aquí, en el servidor: lo que diga el cliente no cuenta.

La lista de administradores se guarda (DataStore "Admins_v1", clave "lista") y vale para todos los servidores;
los que ya están abiertos la releen cada minuto. Para añadir un comando, copia uno de los bloques cmd{...}.
]]
local DUENO = 417896201 -- UserId del creador del juego: siempre es admin y nadie lo puede quitar

local Players          = game:GetService("Players")
local TextChatService  = game:GetService("TextChatService")
local TextService      = game:GetService("TextService")
local DataStoreService = game:GetService("DataStoreService")
local RunService       = game:GetService("RunService")
local Lighting         = game:GetService("Lighting")
local RS               = game:GetService("ReplicatedStorage")
local SSS              = game:GetService("ServerScriptService")
local Skills = require(RS:WaitForChild("SkillsConfig"))

local accion = SSS:WaitForChild("AccionAdmin")
local msg = Instance.new("RemoteEvent") -- servidor -> cliente: ("resp", texto, bien) / ("lista", datos) / ("anuncio", texto, autor)
msg.Name = "AdminMsg"
msg.Parent = RS

-- ═════ Quién es admin ═════
local PRUEBA = RunService:IsStudio() and workspace:GetAttribute("GuardadoPrueba") == true
local store
pcall(function() store = DataStoreService:GetDataStore(PRUEBA and "Admins_prueba" or "Admins_v1") end)
local admins = {} -- ["UserId"] = nombre

local function esAdmin(uid) return uid == DUENO or admins[tostring(uid)] ~= nil end
local function marcar()
	for _, p in ipairs(Players:GetPlayers()) do p:SetAttribute("EsAdmin", esAdmin(p.UserId) or nil) end
end
local function releer()
	if not store then return end
	local ok, lista = pcall(store.GetAsync, store, "lista")
	if ok then
		admins = type(lista) == "table" and lista or {}
		marcar()
	end
end
local function cambiarLista(uid, nombre) -- nombre nil = quitar
	if not store then return false end
	local ok, lista = pcall(store.UpdateAsync, store, "lista", function(old)
		old = type(old) == "table" and old or {}
		old[tostring(uid)] = nombre
		return old
	end)
	if ok then
		admins = lista or {}
		marcar()
	end
	return ok
end

-- ═════ Ayudas ═════
local function filtrar(texto, autor) -- lo que escribe una persona y leen otras pasa por el filtro de Roblox
	local ok, r = pcall(function() return TextService:FilterStringAsync(texto, autor):GetNonChatStringForBroadcastAsync() end)
	return ok and r or nil
end
local function buscar(texto) -- un solo jugador conectado, por nombre o apodo (vale el principio)
	texto = texto:lower():gsub("^@", "")
	local hay = {}
	for _, p in ipairs(Players:GetPlayers()) do
		if p.Name:lower() == texto then return p end
		if p.Name:lower():sub(1, #texto) == texto or p.DisplayName:lower():sub(1, #texto) == texto then hay[#hay + 1] = p end
	end
	if #hay == 1 then return hay[1] end
	if #hay == 0 then return nil, "No encuentro a «" .. texto .. "» en este servidor" end
	local n = {}
	for i, p in ipairs(hay) do n[i] = p.Name end
	return nil, "Hay varios que empiezan así: " .. table.concat(n, ", ")
end
local function objetivos(yo, texto, grupos) -- lista de jugadores: vacío o "yo", un nombre, "todos", "otros"
	local t = (texto or ""):lower()
	if t == "" or t == "yo" then return {yo} end
	if t == "todos" or t == "otros" then
		if not grupos then return nil, "Este comando es para un jugador cada vez" end
		local l = {}
		for _, p in ipairs(Players:GetPlayers()) do if t == "todos" or p ~= yo then l[#l + 1] = p end end
		return l
	end
	local p, err = buscar(texto)
	return p and {p}, err
end
local function idDe(texto) -- también sirve para quien no está conectado (nombre exacto)
	texto = texto:gsub("^@", "")
	local p = buscar(texto)
	if p then return p.UserId, p.Name end
	local ok, uid = pcall(Players.GetUserIdFromNameAsync, Players, texto)
	if ok and uid then return uid, texto end
end
local function cuerpo(p)
	local c = p.Character
	local r, h = c and c:FindFirstChild("HumanoidRootPart"), c and c:FindFirstChildOfClass("Humanoid")
	if r and h and h.Health > 0 then return c, r, h end
end
local function nombres(l)
	if #l > 3 then return #l .. " jugadores" end
	local n = {}
	for i, p in ipairs(l) do n[i] = p.Name end
	return table.concat(n, ", ")
end
local function mover(p, cf)
	local c, r = cuerpo(p)
	if not c then return false end
	pcall(p.RequestStreamAroundAsync, p, cf.Position, 4) -- que el sitio esté cargado al llegar
	if not c.Parent then return false end
	r.AssemblyLinearVelocity = Vector3.zero
	c:PivotTo(cf)
	return true
end

-- ═════ Comandos ═════
local cmds, orden = {}, {}
local function cmd(c)
	cmds[c.id] = c
	orden[#orden + 1] = c
end
-- comando que se aplica a uno o varios jugadores
local function sobre(c)
	local hacer = c.hacer
	c.run = function(yo, a)
		local l, err = objetivos(yo, a[1], c.grupos)
		if not l then return false, err end
		local bien = {}
		for _, p in ipairs(l) do
			if c.hostil and p ~= yo and yo.UserId ~= DUENO and esAdmin(p.UserId) then return false, "No puedes usar eso con otro administrador" end
			local ok, extra = hacer(p, a, yo)
			if ok == false then
				if #l == 1 then return false, extra or (p.Name .. " no está listo ahora mismo") end
			else
				bien[#bien + 1] = p
				if extra then c.ultimo = extra end
			end
		end
		return true, string.format(c.dice, nombres(bien)) .. (c.ultimo and " " .. c.ultimo or "")
	end
	local run = c.run
	c.run = function(...) c.ultimo = nil return run(...) end
	cmd(c)
end

-- Administradores
cmd{id = "comandos", alias = "cmds", grupo = "Administradores", uso = "/comandos", texto = "Abre esta lista", run = function(yo)
	local datos = {}
	for _, c in ipairs(orden) do
		if not c.dueno or yo.UserId == DUENO then datos[#datos + 1] = {c.grupo, c.uso, c.texto} end
	end
	msg:FireClient(yo, "lista", datos)
	return true, ""
end}
cmd{id = "admin", dueno = true, grupo = "Administradores", uso = "/admin <jugador>", texto = "Nombra administrador (solo tú)", run = function(_, a)
	if not a[1] then return false, "Uso: /admin <jugador>" end
	local uid, nombre = idDe(a[1])
	if not uid then return false, "No existe ese jugador" end
	if esAdmin(uid) then return false, nombre .. " ya es administrador" end
	if not cambiarLista(uid, nombre) then return false, "No se pudo guardar. Prueba otra vez" end
	local p = Players:GetPlayerByUserId(uid)
	if p then msg:FireClient(p, "resp", "Ahora eres administrador. Escribe /comandos", true) end
	return true, nombre .. " ya es administrador"
end}
cmd{id = "quitaradmin", dueno = true, grupo = "Administradores", uso = "/quitaradmin <jugador>", texto = "Le quita el permiso (solo tú)", run = function(_, a)
	if not a[1] then return false, "Uso: /quitaradmin <jugador>" end
	local t = a[1]:lower():gsub("^@", "")
	local uid, nombre
	for id, n in pairs(admins) do if n:lower() == t or id == t then uid, nombre = id, n end end
	if not uid then
		uid, nombre = idDe(a[1])
		if not uid or not admins[tostring(uid)] then return false, "Ese jugador no es administrador" end
	end
	if not cambiarLista(uid, nil) then return false, "No se pudo guardar. Prueba otra vez" end
	return true, nombre .. " ya no es administrador"
end}
cmd{id = "admins", grupo = "Administradores", uso = "/admins", texto = "Dice quiénes son administradores", run = function()
	local l = {}
	for _, n in pairs(admins) do l[#l + 1] = n end
	table.sort(l)
	return true, "Administradores: el creador" .. (#l > 0 and ", " .. table.concat(l, ", ") or " (nadie más)")
end}
cmd{id = "jugadores", grupo = "Administradores", uso = "/jugadores", texto = "Quién está en el servidor y su nivel", run = function()
	local l = {}
	for _, p in ipairs(Players:GetPlayers()) do l[#l + 1] = p.Name .. " (nivel " .. tostring(accion:Invoke(p, "nivel")) .. ")" end
	return true, table.concat(l, ", ")
end}

-- Orden en el servidor
local silenciados = {}
local function voz(uid, puede)
	for _, s in ipairs(TextChatService:GetDescendants()) do
		if s:IsA("TextSource") and s.UserId == uid then s.CanSend = puede end
	end
end
TextChatService.DescendantAdded:Connect(function(s)
	if s:IsA("TextSource") and silenciados[s.UserId] then s.CanSend = false end
end)
local function motivo(a, desde, autor)
	local t = table.concat(a, " ", desde)
	if t == "" then return "Un administrador te ha sacado de la partida" end
	return filtrar(t:sub(1, 200), autor) or "Un administrador te ha sacado de la partida"
end
sobre{id = "expulsar", hostil = true, grupo = "Orden", uso = "/expulsar <jugador> [motivo]", texto = "Lo saca del servidor (puede volver a entrar)", dice = "%s expulsado", hacer = function(p, a, yo)
	if p == yo then return false, "No te puedes expulsar a ti" end
	p:Kick(motivo(a, 2, yo.UserId))
end}
cmd{id = "banear", grupo = "Orden", uso = "/banear <jugador> <horas> [motivo]", texto = "No puede entrar en ese tiempo; 0 horas = para siempre", run = function(yo, a)
	local horas = tonumber(a[2])
	if not a[1] or not horas or horas < 0 or horas ~= horas then return false, "Uso: /banear <jugador> <horas> [motivo]   (0 = para siempre)" end
	local uid, nombre = idDe(a[1])
	if not uid then return false, "No existe ese jugador" end
	if uid == yo.UserId or uid == DUENO then return false, "A ese jugador no se le puede banear" end
	if yo.UserId ~= DUENO and esAdmin(uid) then return false, "No puedes usar eso con otro administrador" end
	local m = motivo(a, 3, yo.UserId)
	local ok, err = pcall(Players.BanAsync, Players, {UserIds = {uid}, Duration = horas == 0 and -1 or math.max(60, math.floor(math.min(horas, 87600) * 3600)), DisplayReason = m, PrivateReason = "Comando de " .. yo.UserId})
	if not ok then
		warn("[Admin] banear: " .. tostring(err))
		return false, "Roblox no aceptó el baneo (en Studio no funciona)"
	end
	return true, nombre .. (horas == 0 and " baneado para siempre" or string.format(" baneado %g h", horas))
end}
cmd{id = "desbanear", grupo = "Orden", uso = "/desbanear <nombre exacto>", texto = "Le deja volver a entrar", run = function(_, a)
	local uid, nombre
	if a[1] then uid, nombre = idDe(a[1]) end
	if not uid then return false, "Uso: /desbanear <nombre exacto>" end
	local ok = pcall(Players.UnbanAsync, Players, {UserIds = {uid}})
	return ok, ok and nombre .. " ya puede entrar" or "Roblox no aceptó el cambio (en Studio no funciona)"
end}
sobre{id = "silenciar", hostil = true, grupo = "Orden", uso = "/silenciar <jugador>", texto = "No puede escribir en el chat de este servidor", dice = "%s silenciado", hacer = function(p, _, yo)
	if p == yo then return false, "No te puedes silenciar a ti" end
	silenciados[p.UserId] = true
	voz(p.UserId, false)
end}
sobre{id = "hablar", grupo = "Orden", uso = "/hablar <jugador>", texto = "Le devuelve el chat", dice = "%s ya puede hablar", hacer = function(p)
	silenciados[p.UserId] = nil
	voz(p.UserId, true)
end}
sobre{id = "congelar", hostil = true, grupos = true, grupo = "Orden", uso = "/congelar <jugador | otros>", texto = "Lo deja quieto donde está", dice = "Congelado: %s", hacer = function(p)
	local _, r = cuerpo(p)
	if not r then return false end
	r.Anchored = true
end}
sobre{id = "descongelar", grupos = true, grupo = "Orden", uso = "/descongelar <jugador | todos>", texto = "Lo suelta", dice = "Descongelado: %s", hacer = function(p)
	local _, r = cuerpo(p)
	if not r then return false end
	r.Anchored = false
end}

-- Guerreros
sobre{id = "curar", grupos = true, grupo = "Guerreros", uso = "/curar [jugador | todos]", texto = "Vida y ki al máximo", dice = "Curado: %s", hacer = function(p) return accion:Invoke(p, "curar") end}
sobre{id = "ki", grupos = true, grupo = "Guerreros", uso = "/ki [jugador | todos]", texto = "Ki al máximo", dice = "Ki lleno: %s", hacer = function(p) return accion:Invoke(p, "ki") end}
local function escudo(p)
	local c = p.Character
	if not c then return end
	local ff = c:FindFirstChild("EscudoAdmin")
	if p:GetAttribute("Dios") and not ff then
		ff = Instance.new("ForceField")
		ff.Name, ff.Visible, ff.Parent = "EscudoAdmin", false, c
	elseif not p:GetAttribute("Dios") and ff then
		ff:Destroy()
	end
end
sobre{id = "dios", grupo = "Guerreros", uso = "/dios [jugador]", texto = "Sin daño y con ki infinito; repítelo para quitarlo", dice = "%s:", hacer = function(p)
	p:SetAttribute("Dios", not p:GetAttribute("Dios") or nil)
	escudo(p)
	accion:Invoke(p, "ki")
	return true, p:GetAttribute("Dios") and "modo dios activado" or "modo dios quitado"
end}
sobre{id = "velocidad", grupo = "Guerreros", uso = "/velocidad <jugador> <0.5 a 5>", texto = "Corre y vuela más rápido; 1 = normal", dice = "Velocidad cambiada: %s", hacer = function(p, a)
	local n = tonumber(a[2])
	if not n or n ~= n then return false, "Uso: /velocidad <jugador> <0.5 a 5>" end
	n = math.clamp(n, 0.5, 5)
	p:SetAttribute("VelAdmin", n ~= 1 and n or nil)
	return true, string.format("(x%g)", n)
end}
sobre{id = "nivel", hostil = true, grupo = "Guerreros", uso = "/nivel <jugador> <1 a " .. Skills.MAX_LEVEL .. ">", texto = "Le pone ese nivel. SE GUARDA en su partida", dice = "Nivel cambiado: %s", hacer = function(p, a)
	local n = tonumber(a[2])
	if not n or n ~= n then return false, "Uso: /nivel <jugador> <1 a " .. Skills.MAX_LEVEL .. ">" end
	local ok, nivel = accion:Invoke(p, "ponernivel", math.clamp(math.floor(n), 1, Skills.MAX_LEVEL))
	return ok, ok and "(nivel " .. nivel .. ")" or nil
end}
sobre{id = "xp", hostil = true, grupos = true, grupo = "Guerreros", uso = "/xp <jugador | todos> <cantidad>", texto = "Regala experiencia. SE GUARDA en su partida", dice = "Experiencia para %s", hacer = function(p, a)
	local n = tonumber(a[2])
	if not n or n < 1 or n ~= n then return false, "Uso: /xp <jugador | todos> <cantidad>" end
	return accion:Invoke(p, "xp", math.min(math.floor(n), 1000000)) == true, "(+" .. math.min(math.floor(n), 1000000) .. ")"
end}
sobre{id = "desbloquear", hostil = true, grupo = "Guerreros", uso = "/desbloquear <jugador> <técnica | todo>", texto = "Le da una técnica o transformación. SE GUARDA en su partida", dice = "Desbloqueado para %s", hacer = function(p, a)
	local id = (a[2] or ""):lower()
	if id ~= "todo" and not Skills.skills[id] then
		local l = {}
		for k in pairs(Skills.skills) do l[#l + 1] = k end
		table.sort(l)
		return false, "Escribe «todo» o una de estas: " .. table.concat(l, ", ")
	end
	return accion:Invoke(p, "desbloquear", id), "(" .. id .. ")"
end}
sobre{id = "matar", hostil = true, grupo = "Guerreros", uso = "/matar <jugador>", texto = "Lo derrota al instante", dice = "%s derrotado", hacer = function(p)
	local _, _, h = cuerpo(p)
	if not h then return false end
	h.Health = 0
end}
sobre{id = "reaparecer", grupo = "Guerreros", uso = "/reaparecer [jugador]", texto = "Lo vuelve a poner en el punto de inicio", dice = "Reaparece: %s", hacer = function(p)
	task.spawn(pcall, p.LoadCharacterAsync, p)
end}

-- Objetos: /dar <objeto> <todas | número> [jugador]. Para añadir uno nuevo, copia una entrada de OBJETOS:
--   dar(jugador, n) y quitar(jugador, n): n es el número escrito, o nil si se escribió «todas».
--   Devuelven false y el motivo si no se puede, o el texto de lo que se dio.
local OBJETOS = {
	esfera = {
		texto = "todas, o el número de la que quieras (1 a 7)",
		dar = function(p, n)
			if p:GetAttribute("Esferas") == nil then return false, "Todavía está cargando" end
			if n and (n < 1 or n > 7) then return false, "Las esferas van de la 1 a la 7" end
			p:SetAttribute("EsferasVuelven", 0) -- si estaban convertidas en piedra, despiertan
			p:SetAttribute("Esferas", n and bit32.bor(p:GetAttribute("Esferas"), 2 ^ (n - 1)) or 127)
			return n and "esfera " .. n or "las 7 esferas"
		end,
		quitar = function(p, n)
			if n and (n < 1 or n > 7) then return false, "Las esferas van de la 1 a la 7" end
			p:SetAttribute("Esferas", n and bit32.band(p:GetAttribute("Esferas") or 0, 127 - 2 ^ (n - 1)) or 0)
			return n and "esfera " .. n or "las 7 esferas"
		end,
	},
}
local OTROS_NOMBRES = {esferas = "esfera"}
local TODAS = {todas = true, todos = true, todo = true, toda = true}
local function objetoDe(t)
	t = (t or ""):lower()
	return OBJETOS[OTROS_NOMBRES[t] or t]
end
local function listaObjetos()
	local l = {}
	for k, o in pairs(OBJETOS) do l[#l + 1] = k .. " (" .. o.texto .. ")" end
	table.sort(l)
	return table.concat(l, "; ")
end
local function deObjetos(c, accionObjeto)
	c.grupos, c.grupo = true, "Objetos"
	c.hacer = function(p, a)
		local o, cual = objetoDe(a[2]), (a[3] or ""):lower()
		local n = tonumber(cual)
		if not o then return false, "Uso: " .. c.uso .. "   Objetos: " .. listaObjetos() end
		if not TODAS[cual] and not (n and n % 1 == 0) then return false, "Escribe cuál: " .. o.texto end
		local que, motivoNo = o[accionObjeto](p, n)
		if que == false then return false, motivoNo end
		return true, "(" .. que .. ")"
	end
	sobre(c)
	local run = c.run
	c.run = function(yo, a) -- «esfera 4 Pepe» y también «Pepe esfera 4»
		if objetoDe(a[1]) or not objetoDe(a[2]) then a = {a[3] or "yo", a[1], a[2]} end
		return run(yo, a)
	end
end
deObjetos({id = "dar", uso = "/dar esfera <todas | 1 a 7> [jugador]", texto = "Da las esferas del dragón; sin jugador, te las da a ti", dice = "Entregado a %s"}, "dar")
deObjetos({id = "quitar", hostil = true, uso = "/quitar esfera <todas | 1 a 7> [jugador]", texto = "Quita las esferas del dragón", dice = "Quitado a %s"}, "quitar")

-- Moverse
sobre{id = "traer", grupos = true, grupo = "Moverse", uso = "/traer <jugador | otros>", texto = "Lo trae a tu lado", dice = "Aquí tienes a %s", hacer = function(p, a, yo)
	local _, r = cuerpo(yo)
	if not a[1] or p == yo then return false, "Uso: /traer <jugador | otros>" end
	if not r then return false end
	return mover(p, r.CFrame * CFrame.new(math.random(-4, 4), 1, -6) * CFrame.Angles(0, math.pi, 0))
end}
cmd{id = "ir", grupo = "Moverse", uso = "/ir <jugador>", texto = "Te lleva a su lado", run = function(yo, a)
	if not a[1] then return false, "Uso: /ir <jugador>" end
	local p, err = buscar(a[1])
	if not p then return false, err end
	local _, r = cuerpo(p)
	if p == yo or not r then return false, "No se puede ir ahí ahora mismo" end
	return mover(yo, r.CFrame * CFrame.new(3, 1, 5)), "Estás con " .. p.Name
end}
local ZONAS = { -- {x, z, altura desde la que se busca el suelo}
	plaza = {0, 24, 60}, dojo = {1140, -725, 200}, torneo = {1060, 1140, 120}, pueblo = {-100, 1240, 120}, granja = {-265, 1245, 120}, kame = {-1512, -128, 60},
	ciudad = {1550, 60, 60}, rocosa = {-645, -1765, 60}, nieve = {-1050, 1420, 200}, cascada = {-1280, 735, 160}, nave = {385, -1000, 160}, volcan = {318, -1122, 160},
	mono = {20, -1040, 60}, lago = {190, 170, 80}, templo = {-1202, -1150, 480}, paramo = {1950, -1600, 200},
}
cmd{id = "zona", grupo = "Moverse", uso = "/zona <nombre>", texto = "Te lleva a un sitio del mapa; sin nombre, los dice todos", run = function(yo, a)
	local z = ZONAS[(a[1] or ""):lower()]
	if not z then
		local l = {}
		for k in pairs(ZONAS) do l[#l + 1] = k end
		table.sort(l)
		return false, "Zonas: " .. table.concat(l, ", ")
	end
	local hit = workspace:Raycast(Vector3.new(z[1], z[3], z[2]), Vector3.new(0, -z[3] - 60, 0))
	if not hit then return false, "No encuentro suelo ahí" end
	return mover(yo, CFrame.new(hit.Position + Vector3.new(0, 4, 0))), "Estás en " .. a[1]:lower()
end}

-- Mundo
local HORAS = {amanecer = 0.03, dia = 0.2, ["día"] = 0.2, atardecer = 0.61, noche = 0.78}
cmd{id = "hora", grupo = "Mundo", uso = "/hora <amanecer | dia | atardecer | noche | normal>", texto = "Fija la hora para todos; normal = vuelve a correr", run = function(_, a)
	local h = (a[1] or ""):lower()
	if h ~= "normal" and not HORAS[h] then return false, "Uso: /hora amanecer, dia, atardecer, noche o normal" end
	Lighting:SetAttribute("ProbarCielo", HORAS[h])
	return true, "Hora: " .. h
end}
cmd{id = "clima", grupo = "Mundo", uso = "/clima <lluvia | sol | normal>", texto = "Cambia el tiempo para todos", run = function(_, a)
	local c = (a[1] or ""):lower()
	local v = {lluvia = 1, sol = 0}
	if c ~= "normal" and not v[c] then return false, "Uso: /clima lluvia, sol o normal" end
	Lighting:SetAttribute("ProbarClima", v[c])
	return true, "Clima: " .. c
end}
cmd{id = "mono", grupo = "Mundo", uso = "/mono [vegeta | bardock | baby]", texto = "Llama al Ozaru en su desierto (10 minutos o hasta que caiga)", run = function(_, a)
	local npcs = workspace:FindFirstChild("NPCs")
	if npcs and npcs:FindFirstChild("GranMono") then return false, "El Ozaru ya está en el desierto" end
	local cual
	if a[1] then
		for _, v in ipairs(game:GetService("ServerStorage").Plantillas.OzaruVariantes:GetChildren()) do
			if v.Name:lower() == a[1]:lower() then cual = v end
		end
		if not cual then return false, "Uso: /mono, o /mono vegeta, bardock o baby" end
		if cual:GetAttribute("Bloqueado") and not game:GetService("RunService"):IsStudio() then return false, "Ese Ozaru sigue bloqueado: solo se prueba en Studio" end
	end
	workspace:SetAttribute("MonoVariante", cual and cual.Name or nil)
	workspace:SetAttribute("MonoAdmin", workspace:GetServerTimeNow() + 600)
	return true, "El Ozaru ha despertado (/zona mono)"
end}
cmd{id = "anuncio", grupo = "Mundo", uso = "/anuncio <texto>", texto = "Mensaje grande para todo el servidor", run = function(yo, a)
	local t = table.concat(a, " ")
	if t == "" then return false, "Uso: /anuncio <texto>" end
	t = filtrar(t:sub(1, 180), yo.UserId)
	if not t then return false, "Roblox no pudo revisar el texto. Prueba otra vez" end
	msg:FireAllClients("anuncio", t, yo.DisplayName)
	return true, "Anuncio enviado"
end}

-- ═════ Ejecutar ═════
local function ejecutar(plr, c, texto)
	-- quien no es admin no recibe NADA: ni aviso ni pista de que el comando existe
	if not esAdmin(plr.UserId) then return nil end
	if c.dueno and plr.UserId ~= DUENO then return false, "Ese comando es solo del creador" end
	local a = {}
	for w in texto:gmatch("%S+") do a[#a + 1] = w end
	table.remove(a, 1) -- el propio comando
	local ok, bien, resp = pcall(c.run, plr, a)
	if not ok then
		warn("[Admin] /" .. c.id .. ": " .. tostring(bien))
		return false, "Ese comando ha fallado"
	end
	print(string.format("[Admin] %s: %s", plr.Name, texto))
	return bien, resp or (bien and "Hecho" or "No se pudo hacer")
end

local carpeta = Instance.new("Folder")
carpeta.Name = "ComandosAdmin"
for _, c in ipairs(orden) do
	local t = Instance.new("TextChatCommand")
	t.Name, t.PrimaryAlias, t.SecondaryAlias, t.AutocompleteVisible = c.id, "/" .. c.id, c.alias and "/" .. c.alias or "", false
	t.Triggered:Connect(function(origen, texto)
		local plr = Players:GetPlayerByUserId(origen.UserId)
		if not plr then return end
		local bien, resp = ejecutar(plr, c, texto)
		if bien == nil and resp == nil then return end
		msg:FireClient(plr, "resp", resp, bien == true)
	end)
	t.Parent = carpeta
end
carpeta.Parent = TextChatService

local function alEntrar(p)
	p:SetAttribute("EsAdmin", esAdmin(p.UserId) or nil)
	p.CharacterAdded:Connect(function() escudo(p) end)
end
Players.PlayerAdded:Connect(alEntrar)
for _, p in ipairs(Players:GetPlayers()) do alEntrar(p) end

if RunService:IsStudio() then -- pruebas: Invoke(jugador, "/comando ...", quitarleElDueño)
	local f = Instance.new("BindableFunction")
	f.Name = "ProbarAdmin"
	f.OnInvoke = function(plr, texto, comoOtro)
		local c = cmds[texto:match("^/(%S+)")]
		if not c then return false, "no existe" end
		local real = DUENO
		if comoOtro then DUENO = -1 end
		local a, b = ejecutar(plr, c, texto)
		DUENO = real
		return a, b
	end
	f.Parent = script
end

while true do
	releer()
	task.wait(60)
end
