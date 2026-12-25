--[[
GranMono (Script)
Jefe gigante que aparece en el desierto cuando sale la luna llena y se va al amanecer.
Una vez por noche. El servidor decide por dónde anda, qué ataque hace y a quién da;
la animación, los efectos y la barra de vida los dibuja cada jugador (GranMonoCliente).

Cada ataque se anuncia en el atributo "Accion" del modelo: "nombre|hora del servidor|x|y|z".
Los tiempos de golpe de aquí (T) tienen que ser los mismos que en GranMonoCliente.
Para probarlo en Studio: workspace:SetAttribute("ForzarMono", true)
El que sale es el Clásico. Vegeta, Bardock y Baby esperan en ServerStorage.Plantillas.OzaruVariantes:
mientras tengan el atributo Bloqueado solo se pueden ver en Studio, con workspace.MonoVariante = "Vegeta"
]]
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local SSS = game:GetService("ServerScriptService")
local RunService = game:GetService("RunService")

local Api = require(SSS:WaitForChild("AbilityApi"))
while not (Api.ready and Api.hurt and Api.beamFired) do task.wait(0.2) end
local CFG = require(RS:WaitForChild("KamehamehaConfig"))
local template = game:GetService("ServerStorage"):WaitForChild("Plantillas"):WaitForChild("GranMono")
local variantes = template.Parent:WaitForChild("OzaruVariantes")
local npcs = workspace:WaitForChild("NPCs")
local remotes = RS:WaitForChild("KamehamehaRemotes")
local skillFx = remotes:WaitForChild("SkillFx")
local aviso = Instance.new("RemoteEvent")
aviso.Name = "JefeAviso"
aviso.Parent = remotes

-- ═════ Ajustes ═════
local CASA        = Vector3.new(20, 0, -1130)
local TERRENO     = 78     -- no se aleja más que esto de su sitio
local VISTA       = 170    -- a esta distancia te ve
local VIDA        = 1100   -- con un jugador cerca
local VIDA_EXTRA  = 600    -- por cada jugador más
local XP          = 700    -- se reparte según el daño de cada uno
local PASO        = 13     -- studs por segundo
local NOCHE       = {0.712, 0.862} -- momento de la vuelta del cielo (ver CieloVivo)
local DANO        = {pisoton = 20, golpe = 15, salto = 25}
local T           = {pisoton = {1.0, 1.9}, golpe = {0.7, 1.4}, salto = {1.8, 2.8}} -- {cuándo pega, cuándo acaba}

local function phase()
	return workspace:GetServerTimeNow() / ((CFG.CICLO_CIELO or 14) * 60)
end
local function forced() return RunService:IsStudio() and workspace:GetAttribute("ForzarMono") == true end
-- /mono lo llama a cualquier hora: el atributo guarda hasta cuándo se queda
local function pedido()
	local t = workspace:GetAttribute("MonoAdmin")
	return type(t) == "number" and workspace:GetServerTimeNow() < t
end
local function isNight()
	local x = phase() % 1
	return forced() or pedido() or (x >= NOCHE[1] and x < NOCHE[2])
end

local ray = RaycastParams.new()
ray.FilterType = Enum.RaycastFilterType.Include
ray.FilterDescendantsInstances = {workspace.Terrain}
local function ground(x, z)
	local hit = workspace:Raycast(Vector3.new(x, 26, z), Vector3.new(0, -60, 0), ray)
	return hit and hit.Material ~= Enum.Material.Water and hit.Position.Y or nil
end

local function victims(pos, range)
	local list = {}
	for _, plr in ipairs(Players:GetPlayers()) do
		local char = plr.Character
		local hum = char and char:FindFirstChildOfClass("Humanoid")
		local root = char and char:FindFirstChild("HumanoidRootPart")
		if hum and root and hum.Health > 0 then
			local d = (Vector3.new(root.Position.X, 0, root.Position.Z) - Vector3.new(pos.X, 0, pos.Z)).Magnitude
			if d < range then table.insert(list, {char = char, hum = hum, root = root, d = d}) end
		end
	end
	table.sort(list, function(a, b) return a.d < b.d end)
	return list
end

-- cambia el cuerpo que se ve por el de una variante; las bloqueadas solo en Studio
local function vestir(m)
	local nombre = workspace:GetAttribute("MonoVariante")
	local v = type(nombre) == "string" and variantes:FindFirstChild(nombre)
	if not v or (v:GetAttribute("Bloqueado") and not RunService:IsStudio()) then return end
	local vis, root = v:Clone(), m.HumanoidRootPart
	vis.Name = "Ozaru"
	m.Ozaru:Destroy()
	for _, p in ipairs(vis:GetChildren()) do
		if p:IsA("BasePart") then
			p.CFrame = root.CFrame * p.Weld.C0
			p.Weld.Part0 = root
		end
	end
	vis.Parent = m
end

local function spawnBoss()
	local m = template:Clone()
	m.Name = "GranMono"
	vestir(m)
	local hum, root = m:WaitForChild("Humanoid"), m:WaitForChild("HumanoidRootPart")
	local feet = m:GetAttribute("Pies")
	local body = Vector3.new(CASA.X, ground(CASA.X, CASA.Z) or 0, CASA.Z) -- punto del suelo bajo su cuerpo
	local look = Vector3.new(0, 0, 1)
	local function place()
		root.CFrame = CFrame.lookAt(body, body + look) * CFrame.new(0, feet, -5.6)
	end
	place()
	local life = VIDA + VIDA_EXTRA * math.max(0, #victims(CASA, 300) - 1)
	hum.MaxHealth, hum.Health = life, life
	m:SetAttribute("XpKill", XP)
	m:SetAttribute("KiEscala", 2.4) -- tamaño de su bola y su rayo
	m:SetAttribute("KiColor", Color3.fromRGB(170, 95, 255))
	local alive, charging, fireNow = true, false, false

	local function act(name, pos)
		pos = pos or body
		m:SetAttribute("Accion", string.format("%s|%.3f|%.1f|%.1f|%.1f", name, workspace:GetServerTimeNow(), pos.X, pos.Y, pos.Z))
	end
	act("entrada")
	m.Parent = npcs
	aviso:FireAllClients("aparece")

	local last = hum.Health
	hum.HealthChanged:Connect(function(h)
		if last - h >= 0.5 then Api.damageNumber(root.Position + root.CFrame.LookVector * 3 + Vector3.new(math.random(-3, 3), 3, 0), last - h) end
		last = h
		if h <= 0 and alive then
			alive = false
			act("caer")
			aviso:FireAllClients("cae")
		end
	end)

	-- si le lanzas un Kamehameha mientras carga el suyo, responde y hay choque
	local before = Api.beamFired
	Api.beamFired = function(char, origin, dir, power)
		if before then before(char, origin, dir, power) end
		if charging and char ~= m then
			local sep = root.Position - origin
			local along = sep:Dot(dir)
			if along > 0 and (sep - dir * along).Magnitude < 16 then fireNow = true end
		end
	end

	local function turn(to, dt, speed)
		local flat = Vector3.new(to.X - body.X, 0, to.Z - body.Z)
		if flat.Magnitude < 1 then return 0 end
		flat = flat.Unit
		local a = math.atan2(look:Cross(flat).Y, look:Dot(flat))
		look = (CFrame.Angles(0, math.clamp(a, -speed * dt, speed * dt), 0) * look).Unit
		return math.abs(a)
	end
	local function step(dir, dist)
		local to = body + dir * dist
		if (Vector3.new(to.X, 0, to.Z) - Vector3.new(CASA.X, 0, CASA.Z)).Magnitude > TERRENO then return end
		local y = ground(to.X, to.Z)
		if y and math.abs(y - body.Y) < 3 then body = Vector3.new(to.X, body.Y + (y - body.Y) * 0.5, to.Z) end
	end

	-- Golpe en área: solo a quien esté cerca del suelo (volando o saltando a tiempo te libras)
	local function strike(center, radius, damage, height)
		for _, v in ipairs(victims(center, radius)) do
			local up = v.root.Position.Y - center.Y
			if up < height and up > -12 then
				local guarded = v.char:GetAttribute("Guarding") == true
				Api.hurt(m, v.hum, damage * (1 - 0.4 * v.d / radius))
				local out = Vector3.new(v.root.Position.X - center.X, 0, v.root.Position.Z - center.Z)
				out = out.Magnitude > 0.5 and out.Unit or look
				skillFx:FireAllClients(m, "melee_hit", v.root.Position - out * 2, v.root.Position,
					{n = 5, guard = guarded, victim = v.char, vel = guarded and out * 14 or out * 52 + Vector3.new(0, 34, 0)})
			end
		end
	end

	local function hold(seconds) -- espera quieto, mientras siga vivo
		local stop = os.clock() + seconds
		while alive and os.clock() < stop do task.wait() end
		return alive
	end

	local attacks = {}
	function attacks.pisoton()
		local c = body + look * 9
		act("pisoton", c)
		if hold(T.pisoton[1]) then strike(c, 27, DANO.pisoton, 9) hold(T.pisoton[2] - T.pisoton[1]) end
	end
	function attacks.golpe()
		local c = body + look * 17
		act("golpe", c)
		if hold(T.golpe[1]) then strike(c, 15, DANO.golpe, 26) hold(T.golpe[2] - T.golpe[1]) end
	end
	function attacks.salto(target)
		local to = Vector3.new(target.root.Position.X, 0, target.root.Position.Z)
		local off = to - Vector3.new(CASA.X, 0, CASA.Z)
		if off.Magnitude > TERRENO then to = Vector3.new(CASA.X, 0, CASA.Z) + off.Unit * TERRENO end
		local y = ground(to.X, to.Z)
		if not y or math.abs(y - body.Y) > 8 then return attacks.boca(target) end
		to = Vector3.new(to.X, y, to.Z)
		act("salto", to)
		if not hold(0.7) then return end
		local from, t0 = body, os.clock()
		while alive and os.clock() - t0 < 1.1 do
			local k = (os.clock() - t0) / 1.1
			body = from:Lerp(to, k) + Vector3.new(0, 42 * 4 * k * (1 - k), 0)
			place()
			task.wait()
		end
		body = to
		place()
		if alive then strike(to, 29, DANO.salto, 9) hold(T.salto[2] - T.salto[1]) end
	end
	function attacks.boca()
		act("boca")
		charging, fireNow = true, false
		local aiming = true
		task.spawn(function()
			while aiming and alive do
				local dt = task.wait(1 / 20)
				local v = victims(body, VISTA * 1.4)[1]
				if v then turn(v.root.Position, dt, 2.4) place() end
			end
		end)
		Api.kame(m, 2.4, function()
			aiming, charging = false, false
			local v = victims(body, VISTA * 1.4)[1]
			if not v or not alive then return nil end
			act("rayo", v.root.Position)
			return v.root.Position - (root.Position + Vector3.new(0, 0.6, 0))
		end, function() return fireNow end)
		aiming, charging = false, false
	end

	task.spawn(function()
		hold(4.4) -- cae del cielo y ruge
		local nextAttack, nextMouth, nextJump = os.clock() + 1, os.clock() + 5, os.clock() + 3
		local rage, walking, lastSeen = false, false, os.clock()
		while alive and isNight() do
			local dt = task.wait(1 / 20)
			local near = victims(body, VISTA)
			local t = near[1]
			if not rage and hum.Health < hum.MaxHealth * 0.45 then
				rage = true
				m:SetAttribute("Furia", true)
				act("furia")
				hold(2.6)
			elseif not t then
				if walking then act("quieto") walking = false end
				if os.clock() - lastSeen > 8 and hum.Health < hum.MaxHealth then hum.Health = math.min(hum.MaxHealth, hum.Health + 40 * dt) end
				local home = Vector3.new(CASA.X - body.X, 0, CASA.Z - body.Z)
				if home.Magnitude > 6 then turn(CASA, dt, 1.4) step(look, PASO * 0.6 * dt) place() end
			else
				lastSeen = os.clock()
				local angle = turn(t.root.Position, dt, rage and 2.6 or 1.9)
				local high = t.root.Position.Y - body.Y > 16 -- está volando: solo le llegan el rayo y el zarpazo
				if t.d > 20 and angle < 0.9 then step(look, PASO * (rage and 1.35 or 1) * dt) end
				place()
				if not walking then act("anda") walking = true end
				if os.clock() >= nextAttack then
					local pick
					if t.d < 34 and not high and angle < 1.1 then pick = math.random() < 0.55 and "pisoton" or "golpe"
					elseif t.d < 32 and high and t.root.Position.Y - body.Y < 40 and angle < 0.7 and math.random() < 0.5 then pick = "golpe"
					elseif os.clock() >= nextJump and not high and t.d > 34 and t.d < 120 then pick = "salto"
					elseif os.clock() >= nextMouth and t.d > 24 and angle < 0.6 then pick = "boca" end
					if RunService:IsStudio() and workspace:GetAttribute("MonoAtaque") then pick = workspace:GetAttribute("MonoAtaque") end -- para probar uno en concreto
					if pick then
						attacks[pick](t)
						walking = false
						local wait = rage and 1.1 or 1.9
						nextAttack = os.clock() + wait + math.random()
						if pick == "boca" then nextMouth = os.clock() + (rage and 8 or 12) end
						if pick == "salto" then nextJump = os.clock() + (rage and 6 or 9) end
					end
				end
			end
		end
		if alive then -- amanece: se marcha de un salto
			alive = false
			act("irse")
			aviso:FireAllClients("vase")
			task.wait(2.4)
		else
			task.wait(5.6)
		end
		Api.beamFired = before
		m:Destroy()
	end)
	return m
end

local boss, doneNight
while true do
	task.wait(1)
	local night = math.floor(phase())
	if boss and not boss.Parent then
		boss = nil
		workspace:SetAttribute("MonoAdmin", nil)
	end
	if (not boss or not boss.Parent) and isNight() and #Players:GetPlayers() > 0 and (doneNight ~= night or pedido() or (forced() and not workspace:GetAttribute("MonoHecho"))) then
		if not pedido() then doneNight = night end
		if forced() then workspace:SetAttribute("MonoHecho", true) end
		boss = spawnBoss()
	end
end
