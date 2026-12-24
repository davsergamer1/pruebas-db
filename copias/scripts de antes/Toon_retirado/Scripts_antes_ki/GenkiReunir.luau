--[[
Kamehameha / GenkiReunir (ModuleScript, solo cliente)
La Genki Dama junta energía de verdad: sale del mundo que hay alrededor y viaja hasta la esfera.
  · Hebras: nacen del suelo, del mar, de los árboles o de la gente; suben despacio, se curvan, dan media vuelta a la esfera y entran.
    Cada una sale del color de lo que la da (hierba, agua, arena, nieve...) y llega azul.
  · Ríos: corrientes largas que llegan desde el horizonte; aparecen de una en una según avanza la carga.
  · Motas: la energía se desprende del suelo alrededor del guerrero.
  · Al llenarse, un último latido: todo entra de golpe.
Uso:  local r = Reunir.empezar(character, folder)
      r.mover(t, centro, radio)   cada fotograma (t: 0 a 1)
      r.latido                    0 a 1, para que la esfera palpite al recibir
      r.soltar()                  deja de llamar energía; la que viene de camino acaba de llegar
Todo cuelga de `folder`: al destruirla no queda nada.
]]
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local CFG = require(script.Parent.Config)
local Utils = require(script.Parent.Utils)
local NSQ, CSQ = Utils.NSQ, Utils.CSQ
local V, rgb = Vector3.new, Color3.fromRGB
local mult = CFG.MULT -- sigue al modo de gráficos
local HUMO = "rbxasset://textures/particles/smoke_main.dds"
local BRILLO = "rbxassetid://99460286821467"
local BLANCO, LLEGA = Color3.new(1, 1, 1), rgb(120, 214, 255)
local M = Enum.Material
local COLOR = { -- lo que da cada sitio
	[M.Grass] = rgb(150, 255, 150), [M.LeafyGrass] = rgb(150, 255, 150), [M.Water] = rgb(90, 220, 255), [M.Sand] = rgb(255, 222, 130), [M.Sandstone] = rgb(255, 206, 130),
	[M.Snow] = rgb(226, 242, 255), [M.Ice] = rgb(190, 236, 255), [M.Glacier] = rgb(190, 236, 255), [M.Rock] = rgb(255, 196, 130), [M.Ground] = rgb(255, 204, 140), [M.Mud] = rgb(255, 204, 140),
	[M.CrackedLava] = rgb(255, 140, 80), [M.Basalt] = rgb(255, 160, 110),
}
local GENTE = rgb(255, 236, 170)
local MAX = 52 -- hebras a la vez con todos los efectos

local Reunir = {}

function Reunir.empezar(character, folder)
	local root = character:FindFirstChild("HumanoidRootPart")
	local r = {latido = 0}
	local cam = workspace.CurrentCamera
	local lejos = cam and (cam.CFrame.Position - root.Position).Magnitude > 320 -- la de otro, a lo lejos: versión ligera
	local cupo = math.max(6, math.floor(MAX * mult * (lejos and 0.35 or 1)))

	local base = Instance.new("Part")
	base.Name, base.Size, base.Transparency, base.Anchored = "Reunir", Vector3.one * 0.2, 1, true
	base.CanCollide, base.CanQuery, base.CanTouch, base.CastShadow = false, false, false, false
	base.CFrame = CFrame.new(root.Position)
	base.Parent = folder
	local function punto(cf)
		local a = Instance.new("Attachment")
		a.Parent = base
		if cf then a.WorldCFrame = cf end
		return a
	end

	-- ═════ De dónde sale ═════
	local rp = RaycastParams.new()
	rp.FilterType = Enum.RaycastFilterType.Include
	rp.IgnoreWater = false
	local mapa = workspace:FindFirstChild("Mapa")
	rp.FilterDescendantsInstances = {workspace.Terrain, mapa}
	local gente = {}
	do -- aldeanos, público y jugadores que estén cerca
		local function mirar(m)
			local h = m ~= character and (m:FindFirstChild("Torso") or m:FindFirstChild("UpperTorso"))
			if h and (h.Position - root.Position).Magnitude < 260 then gente[#gente + 1] = h end
		end
		for _, p in ipairs(Players:GetPlayers()) do if p.Character then mirar(p.Character) end end
		for _, n in ipairs({"Aldeanos", "Publico"}) do
			local f = mapa and mapa:FindFirstChild(n)
			if f then for _, m in ipairs(f:GetChildren()) do mirar(m) end end
		end
	end
	local function buscar(R)
		if #gente > 0 and math.random() < 0.3 then
			local h = gente[math.random(#gente)]
			if h.Parent then return h.Position, GENTE, true end
		end
		local c = workspace.CurrentCamera.CFrame
		local ang = math.random() * math.pi * 2
		if math.random() < 0.6 then -- la mayoría, donde el jugador mira
			ang = math.atan2(c.LookVector.Z, c.LookVector.X) + (math.random() - 0.5) * 2.4
		end
		local d = 26 + R * 1.2 + math.random() ^ 1.3 * 170
		local p = root.Position + V(math.cos(ang) * d, 0, math.sin(ang) * d)
		local hit = workspace:Raycast(p + V(0, 130, 0), V(0, -420, 0), rp)
		if not hit or (c.Position - hit.Position).Magnitude < 60 then return end -- pegadas a la cámara tapan la vista
		return hit.Position, COLOR[hit.Material] or rgb(190, 236, 255), false
	end

	-- ═════ Hebras ═════
	local hebras, libres, creadas = {}, {}, 0
	local function nueva()
		creadas += 1
		local h = {a = punto(), b = punto(), m = punto(), f = punto()}
		local t = Instance.new("Trail")
		t.Attachment0, t.Attachment1, t.FaceCamera = h.a, h.b, true
		t.LightEmission, t.LightInfluence, t.MinLength = 0.65, 0, 0.4
		t.Transparency = NSQ(0, 0.15, 0.35, 0.45, 1, 1)
		t.WidthScale = NSQ(0, 0.5, 0.12, 1, 1, 0)
		t.Enabled = false
		t.Parent = base
		h.estela = t
		h.luz = Utils.addParticles(h.m, {Texture = BRILLO, Lifetime = NumberRange.new(0.16), Speed = NumberRange.new(0), Rate = 24, Enabled = false, Transparency = NSQ(0, 0.25, 1, 0.8)})
		-- en el sitio de donde sale: un brillo a ras de suelo y motas que se desprenden
		h.brota = Utils.addParticles(h.f, {Texture = BRILLO, Lifetime = NumberRange.new(1.1), Speed = NumberRange.new(0), Rate = 0, Size = NSQ(0, 1, 0.35, 8, 1, 3), Transparency = NSQ(0, 1, 0.3, 0.45, 1, 1)})
		h.motas = Utils.addParticles(h.f, {Texture = BRILLO, Lifetime = NumberRange.new(0.9, 1.7), Speed = NumberRange.new(5, 14), SpreadAngle = Vector2.new(24, 24), EmissionDirection = Enum.NormalId.Top, Acceleration = V(0, 9, 0), Rate = 0,
			Size = NSQ(0, 0, 0.2, 1.1, 1, 0), Transparency = NumberSequence.new(0.1)})
		return h
	end
	local function lanzar(t, c, R)
		local desde, color, persona = buscar(R)
		if not desde then return end
		local h = table.remove(libres) or (creadas < cupo and nueva())
		if not h then return end
		local plano = V(desde.X - c.X, 0, desde.Z - c.Z)
		local d = plano.Magnitude
		local dir = d > 1 and plano / d or Vector3.xAxis
		h.desde, h.dir = desde, dir
		h.lado = dir:Cross(Vector3.yAxis) * (math.random() < 0.5 and -1 or 1)
		h.alza = 14 + math.random() * 26 + d * 0.1
		h.cae = (math.random() - 0.35) * 1.5 -- a qué altura de la esfera llega
		h.k, h.dura = 0, 1.7 + d / 130 + math.random() * 0.7
		h.ancho = (persona and 0.8 or 0.42 + math.random() ^ 2 * 0.95) * (1 + R / 26)
		local h1, s1, v1 = color:ToHSV()
		color = Color3.fromHSV(h1, math.min(1, s1 * 1.5), v1) -- la luz lo aclara: se parte de un tono más vivo
		local claro = color:Lerp(BLANCO, 0.4)
		h.estela.Color = CSQ(0, claro, 0.3, color, 1, color) -- la cola conserva el color de su origen
		h.estela.Lifetime = 1.1 + math.random() * 0.8
		h.luz.Color = ColorSequence.new(claro)
		h.luz.Size = NumberSequence.new(h.ancho * 3.4)
		h.f.WorldPosition = desde
		h.brota.Color, h.motas.Color = ColorSequence.new(color), ColorSequence.new(claro, color)
		h.brota:Emit(1)
		h.motas:Emit(math.ceil(7 * math.min(mult * 1, 1.4)))
		h.viva, h.nace = true, true
		hebras[#hebras + 1] = h
	end
	local function lugar(h, c, R)
		-- sube casi en vertical, se curva hacia la esfera, la rodea y entra
		local k = h.k
		local e = k * k * (1.6 - 0.6 * k) -- arranca despacio y acelera
		local p0 = h.desde
		local p1 = p0 + V(0, h.alza, 0)
		local alto = V(0, R * h.cae, 0)
		local p2 = c + h.dir * R * 2.4 + h.lado * R * 1.9 + alto + V(0, 6, 0)
		local p3 = c + (h.lado * 0.75 - h.dir * 0.4).Unit * R * 0.75 + alto * 0.4
		local u = 1 - e
		local p = p0 * (u * u * u) + p1 * (3 * u * u * e) + p2 * (3 * u * e * e) + p3 * (e * e * e)
		return p + V(math.noise(k * 3, h.alza, 0), math.noise(k * 3, 0, h.alza), 0) * 5 * math.sin(math.pi * e)
	end

	-- ═════ Ríos que llegan desde el horizonte ═════
	local rios = {}
	local nRios = lejos and 2 or math.clamp(math.floor(4.5 * mult + 0.5), 2, 6)
	for i = 1, nRios do
		local a0, a1 = punto(), punto()
		local rio = {a0 = a0, a1 = a1, ang = i / nRios * math.pi * 2 + math.random(), y = (i * 0.37 % 1 - 0.25) * 1.5, sale = 0.12 + 0.62 * (i - 1) / nRios, ver = 0, capas = {}}
		rio.alto = 20 + (i * 0.61 % 1) * 70
		for c = 1, 2 do
			local b = Instance.new("Beam")
			b.Attachment0, b.Attachment1, b.FaceCamera, b.Segments = a0, a1, true, 16
			b.Texture, b.TextureMode, b.TextureLength, b.TextureSpeed = HUMO, Enum.TextureMode.Wrap, c == 1 and 46 or 30, c == 1 and 1.1 or 1.9
			b.LightEmission, b.LightInfluence = 1, 0
			b.Color = c == 1 and CSQ(0, rgb(60, 130, 255), 0.7, LLEGA, 1, BLANCO) or ColorSequence.new(rgb(190, 236, 255), BLANCO)
			b.Transparency = NumberSequence.new(1)
			b.Enabled = false
			b.Parent = base
			rio.capas[c] = b
		end
		rios[i] = rio
	end

	-- ═════ Motas alrededor del guerrero ═════
	local campo = Instance.new("Part")
	campo.Name, campo.Size, campo.Transparency, campo.Anchored = "Motas", V(110, 1, 110), 1, true
	campo.CanCollide, campo.CanQuery, campo.CanTouch, campo.CastShadow = false, false, false, false
	local suelo = workspace:Raycast(root.Position, V(0, -60, 0), rp)
	campo.Position = V(root.Position.X, suelo and suelo.Position.Y + 0.5 or root.Position.Y - 6, root.Position.Z)
	campo.Parent = folder
	local tono = suelo and COLOR[suelo.Material] or LLEGA
	local polvo = Utils.addParticles(campo, {Texture = BRILLO, Shape = Enum.ParticleEmitterShape.Box, ShapeStyle = Enum.ParticleEmitterShapeStyle.Volume, EmissionDirection = Enum.NormalId.Top, SpreadAngle = Vector2.new(6, 6),
		Lifetime = NumberRange.new(2.2, 3.6), Speed = NumberRange.new(2, 6), Acceleration = V(0, 7, 0), Rate = 0, Size = NSQ(0, 0, 0.15, 0.75, 0.7, 0.5, 1, 0), Transparency = NSQ(0, 0.2, 0.7, 0.35, 1, 1), Color = CSQ(0, tono, 0.6, LLEGA, 1, BLANCO)})

	-- ═════ El cielo se apaga un poco: la luz se la lleva la esfera ═════
	local oscuro
	if not lejos then
		oscuro = Instance.new("ColorCorrectionEffect")
		oscuro.Name = "GenkiCielo"
		oscuro.Parent = game:GetService("Lighting")
	end
	local hora = game:GetService("Lighting").ClockTime
	local dia = math.clamp(math.min(hora - 6.5, 17.2 - hora), 0, 1) -- de noche ya está oscuro: apagarlo más lo dejaba todo negro
	local velo = 0

	-- ═════ Marcha ═════
	local T, C, RAD, llamando, cuenta, lleno, seg = 0, root.Position, 1.5, true, 0, false, 0
	function r.mover(t, c, radio) T, C, RAD = t, c, radio end
	function r.soltar()
		llamando = false
		polvo.Rate = 0
	end
	local con
	con = RunService.Heartbeat:Connect(function(dt)
		dt = math.min(dt, 0.1)
		seg += dt
		if oscuro then
			velo += ((llamando and folder.Parent and T or 0) - velo) * (1 - math.exp(-(llamando and 2 or 1.6) * dt))
			oscuro.Brightness, oscuro.Contrast, oscuro.Saturation = (0.03 - 0.12 * dia) * velo, 0.1 * dia * velo, 0.06 * dia * velo
			oscuro.TintColor = BLANCO:Lerp(rgb(176, 200, 255), velo * (0.35 + 0.65 * dia))
		end
		if not folder.Parent then -- la esfera ya no está: solo queda devolver la luz
			llamando = false
			if not oscuro or velo < 0.02 then
				con:Disconnect()
				if oscuro then oscuro:Destroy() end
			end
			return
		end
		r.latido *= math.exp(-7 * dt)
		if llamando then
			polvo.Rate = (12 + 60 * T) * mult * (lejos and 0.3 or 1)
			cuenta += dt * (9 + 25 * T) * mult * (lejos and 0.35 or 1)
			while cuenta >= 1 do cuenta -= 1 lanzar(T, C, RAD) end
			if T >= 1 and not lleno then -- llena: todo lo que venía entra de golpe
				lleno, r.latido = true, 2.4
				for _, h in ipairs(hebras) do h.dura = math.min(h.dura, 0.9) end
			end
		end
		for i = #hebras, 1, -1 do
			local h = hebras[i]
			if h.viva then
				h.k += dt / h.dura
				local p = lugar(h, C, RAD)
				local cerca = (workspace.CurrentCamera.CFrame.Position - p).Magnitude
				local w = h.ancho / 2 * math.clamp(cerca / 110, 0.12, 1) -- cerca de la cámara, finita
				h.a.WorldPosition, h.b.WorldPosition, h.m.WorldPosition = p + V(0, w, 0), p - V(0, w, 0), p
				if h.nace then -- ya está en su sitio: ahora sí deja estela
					h.nace = false
					h.estela:Clear()
					h.estela.Enabled, h.luz.Enabled = true, true
				end
				h.luz.Enabled = cerca > 70 -- pegado a la cámara sería un manchón blanco
				if h.k >= 1 then
					r.latido = math.min(r.latido + 0.3, 1.2)
					h.viva, h.estela.Enabled, h.luz.Enabled, h.fin = false, false, false, seg + h.estela.Lifetime
				end
			elseif seg > h.fin then
				table.remove(hebras, i)
				libres[#libres + 1] = h
			end
		end
		for i, rio in ipairs(rios) do
			local meta = llamando and T > rio.sale and 1 or 0
			rio.ver += (meta - rio.ver) * (1 - math.exp(-(llamando and 1.3 or 5) * dt))
			local on = rio.ver > 0.02
			for _, b in ipairs(rio.capas) do b.Enabled = on end
			if on then
				local g = rio.ang + seg * 0.1
				local dir = V(math.cos(g), 0, math.sin(g))
				local lado = V(-dir.Z, 0, dir.X)
				local lejosP = C + dir * (190 + RAD * 2) + V(0, rio.alto - 20 + math.sin(seg * 0.6 + i) * 8, 0)
				local toca = C + (dir * 0.55 + lado * 0.65 + V(0, rio.y * 0.6, 0)).Unit * RAD * 0.8
				rio.a0.WorldCFrame = CFrame.fromMatrix(lejosP, (-dir * 0.8 + V(0, 0.6, 0)).Unit, lado)
				-- entra en la esfera girando, de lado
				local eje = (-dir * 0.45 - lado * 0.9).Unit
				rio.a1.WorldCFrame = CFrame.fromMatrix(toca, eje, Vector3.yAxis)
				local v = rio.ver
				for c, b in ipairs(rio.capas) do
					b.CurveSize0, b.CurveSize1 = 70, 34 + RAD * 1.7
					local w = c == 1 and 1.1 or 0.32
					b.Width0, b.Width1 = (16 + RAD * 0.7) * w, (4 + RAD * 0.5) * w
					local m = c == 1 and 0.2 or 0
					b.Transparency = NSQ(0, 1, 0.3, 1 - (1 - m) * 0.55 * v, 0.85, 1 - (1 - m) * v, 1, 1)
				end
			end
		end
	end)
	return r
end

return Reunir
