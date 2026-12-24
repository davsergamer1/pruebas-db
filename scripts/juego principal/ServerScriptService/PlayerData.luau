--[[
====================================================
PlayerData  (ModuleScript, ServerScriptService)
====================================================
Datos persistentes de cada jugador. El servidor es la única autoridad; el
cliente solo pide cambios y recibe el resultado.

  Progreso   : xp (-> nivel), habilidades desbloqueadas, maestría por técnica
  Equipo     : [ranura] = id
  Controles  : teclas / botones por acción, perfil, combos activados
  Preferencias del HUD

  PlayerData.waitLoaded(plr)
  PlayerData.equipped(plr) / isEquipped(plr, id) / isUnlocked(plr, id)
  PlayerData.setLoadout(plr, raw)        -> equipoLimpio, eraIgual
  PlayerData.setControls(plr, raw, rawPrefs)
  PlayerData.level(plr) / masteryLevel(plr, id)
  PlayerData.addXp(plr, cantidad)        -> subióDeNivel, {ids desbloqueados}
  PlayerData.addMastery(plr, id, puntos) -> subióDeMaestría
  PlayerData.stats(plr) / addStat(plr, id, n) / resetStats(plr)
  PlayerData.firstForm(plr, id)          true solo la primera vez que usa esa transformación
  PlayerData.payload(plr)                lo que se le envía al cliente

Guardado: DataStore "DBSkills_v1", clave "u_<UserId>", con versión de esquema.
Cada ranura de personaje (1 a 3) tiene su propio progreso: la 1 usa "u_<UserId>" (la de siempre), las otras "u_<UserId>_2" y "_3".
La ranura en uso se guarda en "u_<UserId>_ranura".
Para probar sin tocar los datos reales: workspace:SetAttribute("GuardadoPrueba", true) en Studio (usa otro almacén).
Si la lectura falla (o las API de Studio están apagadas) el jugador juega con
valores por defecto y NO se guarda, para no pisar datos reales con datos vacíos.
No se guardan cooldowns ni ki: son de la sesión.
]]

local Players           = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local DataStoreService  = game:GetService("DataStoreService")
local RunService        = game:GetService("RunService")

local Skills = require(ReplicatedStorage:WaitForChild("SkillsConfig"))

local PlayerData = {}

local UNLOCK_ALL = Skills.UNLOCK_ALL_IN_STUDIO and RunService:IsStudio()

local store
local PRUEBA = RunService:IsStudio() and workspace:GetAttribute("GuardadoPrueba") == true
pcall(function() store = DataStoreService:GetDataStore(PRUEBA and "DBSkills_prueba" or "DBSkills_v1") end)
PlayerData.RANURAS = 3
local function clave(plr, ranura) return "u_" .. plr.UserId .. (ranura > 1 and "_" .. ranura or "") end

local recs = {} -- [player] = {data, loaded, loading, canSave, dirty}

-- Desbloquea lo que corresponda al nivel. Devuelve los ids nuevos. Si una
-- técnica recién desbloqueada tiene su ranura por defecto libre, se equipa sola.
local function refreshUnlocks(d)
	local level = Skills.levelFromXp(d.xp)
	local new = {}
	for id, sk in pairs(Skills.skills) do
		if not d.unlocked[id] and (UNLOCK_ALL or level >= (sk.level or 1)) then
			d.unlocked[id] = true
			new[#new + 1] = id
		end
	end
	for slot, id in pairs(Skills.defaultLoadout) do
		if d.equipped[slot] == nil and d.unlocked[id] then
			local already = false
			for _, v in pairs(d.equipped) do
				if v == id then already = true end
			end
			if not already and table.find(new, id) then d.equipped[slot] = id end
		end
	end
	return new
end

local function defaults()
	local d = {xp = 0, unlocked = {}, equipped = {}, mastery = {}, stats = Skills.sanitizeStats(nil, 1), seen = {},
		controls = Skills.sanitizeControls(nil), prefs = Skills.sanitizePrefs(nil)}
	refreshUnlocks(d)
	return d
end

-- Convierte lo leído del DataStore (no confiable / de una versión vieja) en datos válidos
local function fromSaved(raw)
	local d = {xp = 0, unlocked = {}, equipped = {}, mastery = {}, stats = Skills.sanitizeStats(nil, 1), seen = {},
		controls = Skills.sanitizeControls(nil), prefs = Skills.sanitizePrefs(nil)}
	if type(raw) ~= "table" then
		refreshUnlocks(d)
		return d
	end
	local xp = tonumber(raw.xp)
	if xp and xp == xp then d.xp = math.clamp(xp, 0, Skills.xpForLevel(Skills.MAX_LEVEL)) end
	if type(raw.unlocked) == "table" then
		for _, id in ipairs(raw.unlocked) do
			if type(id) == "string" and Skills.skills[id] then d.unlocked[id] = true end
		end
	end
	if type(raw.mastery) == "table" then
		for id, pts in pairs(raw.mastery) do
			if Skills.skills[id] and type(pts) == "number" and pts == pts then
				d.mastery[id] = math.clamp(pts, 0, 1e5)
			end
		end
	end
	-- lo que ya se desbloqueó por nivel se marca ANTES de leer el equipo, sin auto-equipar nada
	local level = Skills.levelFromXp(d.xp)
	d.stats = Skills.sanitizeStats(raw.stats, level)
	if type(raw.seen) == "table" then -- transformaciones cuya escena ya vio
		for _, id in ipairs(raw.seen) do
			if type(id) == "string" and Skills.skills[id] then d.seen[id] = true end
		end
	end
	for id, sk in pairs(Skills.skills) do
		if UNLOCK_ALL or level >= (sk.level or 1) then d.unlocked[id] = true end
	end
	if type(raw.equipped) == "table" then
		d.equipped = Skills.sanitizeLoadout(raw.equipped, d.unlocked)
	else
		d.equipped = Skills.sanitizeLoadout(Skills.defaultLoadout, d.unlocked)
	end
	d.controls = Skills.sanitizeControls(raw.controls)
	d.prefs = Skills.sanitizePrefs(raw.prefs)
	return d
end

local function toSaved(d)
	local unlocked = {}
	for id in pairs(d.unlocked) do unlocked[#unlocked + 1] = id end
	table.sort(unlocked)
	local seen = {}
	for id in pairs(d.seen) do seen[#seen + 1] = id end
	table.sort(seen)
	return {version = Skills.SCHEMA_VERSION, xp = d.xp, unlocked = unlocked, equipped = d.equipped,
		mastery = d.mastery, controls = d.controls, prefs = d.prefs, stats = d.stats, seen = seen}
end

local function getRec(plr)
	local r = recs[plr]
	if not r then
		r = {data = defaults(), loaded = false, canSave = false, dirty = false, ranura = 1}
		recs[plr] = r
	end
	return r
end

local function load(plr)
	local r = getRec(plr)
	if r.loading then return end -- ya se está cargando (PlayerAdded + bucle inicial)
	r.loading = true
	if store and plr.UserId > 0 then
		for attempt = 1, 2 do
			local ok, result = pcall(function()
				local n = tonumber((store:GetAsync("u_" .. plr.UserId .. "_ranura")))
				r.ranura = (n == 2 or n == 3) and n or 1
				return store:GetAsync(clave(plr, r.ranura))
			end)
			if ok then
				local migrated = Skills.migrate(result) -- datos de una versión vieja: teclas y equipo nuevos
				r.data = fromSaved(result)
				r.dirty = r.dirty or migrated
				r.canSave = true
				break
			end
			if attempt == 1 then
				task.wait(0.6)
			else
				warn("[PlayerData] No se pudieron leer los datos de " .. plr.Name .. " (se usan valores por defecto y no se guardará): " .. tostring(result))
			end
		end
	end
	r.loaded = true
end

local function save(plr)
	local r = recs[plr]
	if not (r and r.canSave and r.dirty and store) then return end
	r.dirty = false
	local payload, k = toSaved(r.data), clave(plr, r.ranura)
	local ok, err = pcall(function() store:SetAsync(k, payload, {plr.UserId}) end)
	if not ok then
		r.dirty = true
		warn("[PlayerData] No se pudo guardar a " .. plr.Name .. ": " .. tostring(err))
	end
	return ok
end

function PlayerData.waitLoaded(plr)
	local r = getRec(plr)
	local t0 = os.clock()
	while not r.loaded and plr.Parent and os.clock() - t0 < 12 do task.wait(0.1) end
	return r.loaded
end

-- ═════ Ranuras de personaje ═════
function PlayerData.ranura(plr) return getRec(plr).ranura end
function PlayerData.puedeGuardar(plr) return getRec(plr).canSave end

-- Nivel guardado en una ranura (nil si no se pudo leer)
function PlayerData.nivelDe(plr, n)
	local r = getRec(plr)
	if n == r.ranura then return PlayerData.level(plr) end
	if not r.canSave then return nil end
	local ok, raw = pcall(function() return store:GetAsync(clave(plr, n)) end)
	return ok and Skills.levelFromXp(fromSaved(raw).xp) or nil
end

-- Guarda la ranura actual y pasa a otra. Si algo falla no cambia nada y devuelve false.
function PlayerData.cambiarRanura(plr, n)
	local r = getRec(plr)
	if n == r.ranura then return true end
	if not r.canSave or r.cambiando then return false end
	r.cambiando = true
	if r.dirty and not save(plr) then r.cambiando = nil return false end
	local ok, raw = pcall(function()
		local datos = store:GetAsync(clave(plr, n))
		store:SetAsync("u_" .. plr.UserId .. "_ranura", n, {plr.UserId})
		return datos
	end)
	if ok and recs[plr] == r then
		if r.dirty then save(plr) end -- lo que entrara mientras se leía
		local controles, prefs = r.data.controls, r.data.prefs -- teclas y ajustes son del jugador, no del personaje
		Skills.migrate(raw)
		r.data, r.ranura, r.dirty = fromSaved(raw), n, true
		r.data.controls, r.data.prefs = controles, prefs
	end
	r.cambiando = nil
	return ok
end

-- Deja una ranura como al empezar (conserva teclas y ajustes)
function PlayerData.borrarProgreso(plr, n)
	local r = getRec(plr)
	if not r.canSave or r.cambiando then return false end
	if n ~= r.ranura then return (pcall(function() store:RemoveAsync(clave(plr, n)) end)) end
	local antes = r.data
	r.data = defaults()
	r.data.controls, r.data.prefs = antes.controls, antes.prefs
	r.dirty = true
	if save(plr) then return true end
	r.data = antes
	return false
end

function PlayerData.equipped(plr) return getRec(plr).data.equipped end
function PlayerData.isUnlocked(plr, id) return getRec(plr).data.unlocked[id] == true end
function PlayerData.level(plr) return Skills.levelFromXp(getRec(plr).data.xp) end
function PlayerData.masteryLevel(plr, id) return Skills.masteryLevel(getRec(plr).data.mastery[id]) end

function PlayerData.isEquipped(plr, id)
	for _, v in pairs(getRec(plr).data.equipped) do
		if v == id then return true end
	end
	return false
end

function PlayerData.setLoadout(plr, raw)
	local r = getRec(plr)
	local clean = Skills.sanitizeLoadout(raw, r.data.unlocked)
	r.data.equipped = clean
	r.dirty = true
	return clean, Skills.sameLoadout(raw, clean)
end

function PlayerData.setControls(plr, raw, rawPrefs)
	local r = getRec(plr)
	r.data.controls = Skills.sanitizeControls(raw)
	r.data.prefs = Skills.sanitizePrefs(rawPrefs)
	r.dirty = true
end

function PlayerData.addXp(plr, amount)
	local r = getRec(plr)
	local d = r.data
	local cap = Skills.xpForLevel(Skills.MAX_LEVEL)
	if type(amount) ~= "number" or amount <= 0 or d.xp >= cap then return false, {} end
	local before = Skills.levelFromXp(d.xp)
	d.xp = math.min(d.xp + amount, cap)
	r.dirty = true
	if Skills.levelFromXp(d.xp) > before then
		return true, refreshUnlocks(d)
	end
	return false, {}
end

function PlayerData.stats(plr) return getRec(plr).data.stats end
function PlayerData.statsTotal(plr) -- con el regalo por nivel: es la que cuenta en combate
	local d = getRec(plr).data
	return Skills.withBonus(d.stats, Skills.levelFromXp(d.xp))
end

-- Gasta hasta n puntos libres en una estadística. Devuelve cuántos se gastaron.
function PlayerData.addStat(plr, id, n)
	local d = getRec(plr).data
	if not Skills.stats[id] or type(n) ~= "number" or n ~= n then return 0 end
	local free = Skills.pointsFree(d.stats, Skills.levelFromXp(d.xp))
	n = math.clamp(math.floor(n), 0, math.min(free, Skills.STAT_MAX - d.stats[id]))
	if n > 0 then
		d.stats[id] = d.stats[id] + n
		getRec(plr).dirty = true
	end
	return n
end

function PlayerData.resetStats(plr)
	local r = getRec(plr)
	r.data.stats = Skills.sanitizeStats(nil, 1)
	r.dirty = true
end

function PlayerData.firstForm(plr, id)
	local r = getRec(plr)
	if r.data.seen[id] then return false end
	r.data.seen[id] = true
	r.dirty = true
	return true
end

function PlayerData.formSeen(plr, id) return getRec(plr).data.seen[id] == true end

-- De las técnicas recién desbloqueadas, la transformación más alta: queda equipada y se devuelve su id (o nil)
function PlayerData.despertarForma(plr, nuevas)
	local mejor
	for _, id in ipairs(nuevas) do
		if Skills.isTransformation(id) and (not mejor or (Skills.skills[id].level or 1) > (Skills.skills[mejor].level or 1)) then mejor = id end
	end
	local r = getRec(plr)
	if not mejor or r.data.seen[mejor] then return nil end
	r.data.equipped[Skills.TRANSFORM_SLOT] = mejor
	r.dirty = true
	return mejor
end

-- Solo para pruebas en Studio (ver hookDev en KamehamehaServer)
function PlayerData.devForgetForms(plr)
	getRec(plr).data.seen = {}
	getRec(plr).dirty = true
end
function PlayerData.devSetXp(plr, xp)
	local r = getRec(plr)
	r.data.xp = math.clamp(xp, 0, Skills.xpForLevel(Skills.MAX_LEVEL))
	r.data.stats = Skills.sanitizeStats(r.data.stats, Skills.levelFromXp(r.data.xp))
	r.dirty = true
end

function PlayerData.addMastery(plr, id, points)
	local sk = Skills.skills[id]
	if not sk then return false end
	local r = getRec(plr)
	local before = Skills.masteryLevel(r.data.mastery[id])
	r.data.mastery[id] = (r.data.mastery[id] or 0) + (points or 1) * (sk.masteryGain or 1)
	r.dirty = true
	return Skills.masteryLevel(r.data.mastery[id]) > before
end

function PlayerData.unlock(plr, id)
	if not Skills.skills[id] then return false end
	local r = getRec(plr)
	if not r.data.unlocked[id] then
		r.data.unlocked[id] = true
		r.dirty = true
	end
	return true
end

-- Prueba del guardado sin DataStore: serializa los datos como se guardarían (JSON, igual que
-- DataStore), los vuelve a leer con el mismo código de carga y devuelve ambos resultados.
function PlayerData.roundTrip(plr)
	local HttpService = game:GetService("HttpService")
	local r = getRec(plr)
	local json = HttpService:JSONEncode(toSaved(r.data))
	local original = HttpService:JSONDecode(json)
	local again = HttpService:JSONDecode(HttpService:JSONEncode(toSaved(fromSaved(HttpService:JSONDecode(json)))))
	-- compara valor por valor (el orden de las claves en el JSON no importa); devuelve dónde difiere
	local function diff(a, b, path)
		if type(a) ~= type(b) then return path end
		if type(a) ~= "table" then
			if type(a) == "number" then return (math.abs(a - b) > 1e-6) and path or nil end
			return (a ~= b) and path or nil
		end
		for k, v in pairs(a) do
			local d = diff(v, b[k], path .. "." .. tostring(k))
			if d then return d end
		end
		for k in pairs(b) do
			if a[k] == nil then return path .. "." .. tostring(k) end
		end
		return nil
	end
	local where = diff(original, again, "datos")
	return where == nil, #json, where
end

-- Borra el progreso, el equipo y los controles del jugador y los deja como al empezar (se guarda)
function PlayerData.reset(plr)
	local r = getRec(plr)
	r.data = defaults()
	r.dirty = true
end

function PlayerData.payload(plr)
	local r = getRec(plr)
	local d = r.data
	local unlocked = {}
	for id in pairs(d.unlocked) do unlocked[#unlocked + 1] = id end
	local level = Skills.levelFromXp(d.xp)
	local mastery = {}
	for id in pairs(Skills.skills) do
		local pts = d.mastery[id] or 0
		local lvl = Skills.masteryLevel(pts)
		mastery[id] = {level = lvl, points = pts, cur = Skills.MASTERY_STEPS[lvl], next = Skills.MASTERY_STEPS[lvl + 1]}
	end
	return {
		unlocked = unlocked, equipped = d.equipped, saving = r.canSave,
		level = level, xp = d.xp, xpCur = Skills.xpForLevel(level),
		xpNext = (level < Skills.MAX_LEVEL) and Skills.xpForLevel(level + 1) or nil,
		mastery = mastery, controls = d.controls, prefs = d.prefs,
		stats = d.stats, points = Skills.pointsFree(d.stats, level),
	}
end

for _, plr in ipairs(Players:GetPlayers()) do task.spawn(load, plr) end
Players.PlayerAdded:Connect(load)
Players.PlayerRemoving:Connect(function(plr)
	save(plr)
	recs[plr] = nil
end)

-- autoguardado de lo que haya cambiado
task.spawn(function()
	while true do
		task.wait(60)
		for _, plr in ipairs(Players:GetPlayers()) do task.spawn(save, plr) end
	end
end)

game:BindToClose(function()
	for _, plr in ipairs(Players:GetPlayers()) do task.spawn(save, plr) end
	task.wait(1.5)
end)

return PlayerData
