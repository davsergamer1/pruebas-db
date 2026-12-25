--[[
AguaKi (LocalScript)
El agua reacciona al ki. Solo es imagen y sonido: no toca el daño ni a nadie.

  · Un rayo que pasa rozando el agua la abre en dos: paredes de agua, espuma y olas que se separan.
  · Un ataque que cae en el agua levanta una columna con su ola, su lluvia y su vapor.
  · Cargar ki o una técnica cerca del agua la hunde, la hace girar y levanta gotas.
  · Volar bajo deja una estela de espuma con alas de agua. Entrar o salir del agua salpica.
  · La Genki Dama abre el mar hasta el fondo, lanza una ola gigante y el agua se cierra de golpe con un chorro.
  · TODOS los ataques pasan por aquí: los nuevos de SkillsConfig también, según su "kind", sin tocar este script.
  · sea(): mueve de verdad el agua del terreno (solo en la pantalla de cada uno) y luego la deja como estaba.

Para quitarlo, pon ACTIVO = false.
]]
local ACTIVO = true
local LEJOS = 420     -- más lejos que esto de la cámara no se dibuja nada
local VUELO = 38      -- altura hasta la que el vuelo marca el agua
local CARGA = 34      -- altura hasta la que se nota una carga de ki
if not ACTIVO then return end

local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Debris = game:GetService("Debris")
local TweenService = game:GetService("TweenService")
local CFG = require(RS:WaitForChild("KamehamehaConfig"))
local remotes = RS:WaitForChild("KamehamehaRemotes")
local mult = CFG.MULT -- sigue al modo de gráficos
local SMOKE = "rbxasset://textures/particles/smoke_main.dds"
local RING = CFG.TEX and CFG.TEX.RING
local WHITE, BLUE = Color3.fromRGB(245, 252, 255), Color3.fromRGB(150, 214, 250)
local UP = Vector3.yAxis
local BOX, VOLUME = Enum.ParticleEmitterShape.Box, Enum.ParticleEmitterShapeStyle.Volume

-- el mar de cerca es agua del terreno; el del horizonte son piezas llamadas "Mar"
local ray = RaycastParams.new()
ray.FilterType = Enum.RaycastFilterType.Include
ray.FilterDescendantsInstances = {workspace.Terrain}
ray.IgnoreWater = false
task.spawn(function()
	local mapa = workspace:WaitForChild("Mapa", 60)
	local oceano = mapa and mapa:WaitForChild("Oceano", 60)
	if oceano then ray.FilterDescendantsInstances = {workspace.Terrain, oceano} end
end)

local function K(...)
	local v, out = {...}, {}
	for i = 1, #v, 2 do out[#out + 1] = NumberSequenceKeypoint.new(v[i], v[i + 1]) end
	return NumberSequence.new(out)
end
local function waterUnder(p, reach)
	local hit = workspace:Raycast(p + Vector3.new(0, 1.5, 0), Vector3.new(0, -reach - 1.5, 0), ray)
	return hit and (hit.Material == Enum.Material.Water or hit.Instance.Name == "Mar") and hit.Position or nil
end
local function near(p, d)
	local cam = workspace.CurrentCamera
	return cam ~= nil and (cam.CFrame.Position - p).Magnitude < (d or LEJOS)
end
local function kiColor(char)
	local c = char and char:GetAttribute("KiColor")
	return typeof(c) == "Color3" and c or CFG.CYAN
end
local function holder(cf, life, size)
	local p = Instance.new("Part")
	p.Name, p.Size, p.Transparency, p.CFrame = "AguaFX", size or Vector3.new(2, 0.2, 2), 1, cf
	p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = true, false, false, false, false
	p.Parent = workspace
	if life then Debris:AddItem(p, life) end
	return p
end
local function emitter(p, props)
	local e = Instance.new("ParticleEmitter")
	e.Texture, e.Color, e.LightEmission, e.LightInfluence, e.Rate = SMOKE, ColorSequence.new(WHITE:Lerp(BLUE, 0.25), BLUE), 0.08, 0.85, 0
	e.Rotation = NumberRange.new(0, 360)
	e.EmissionDirection = Enum.NormalId.Top
	e.ZOffset = 4 -- por delante de la superficie: si no, el agua corta la nube en línea recta
	for k, v in pairs(props) do e[k] = v end
	e.Parent = p
	return e
end
local function burst(p, n, props) emitter(p, props):Emit(math.max(1, math.floor(n * mult))) end
-- gotas alargadas en la dirección en que vuelan
local function streak(props)
	props.Orientation, props.Squash = Enum.ParticleOrientation.VelocityParallel, K(0, -1.6, 1, -0.6)
	props.Rotation, props.LightEmission = NumberRange.new(0), 0.5
	return props
end
local function tween(o, t, props, style, dir)
	TweenService:Create(o, TweenInfo.new(t, style or Enum.EasingStyle.Quad, dir or Enum.EasingDirection.Out), props):Play()
end

local function ripple(pos, size, time, color, alpha)
	if not RING then return end
	local p = holder(CFrame.new(pos + Vector3.new(0, 0.2, 0)), time + 0.1, Vector3.new(size * 0.2, 0.05, size * 0.2))
	local d = Instance.new("Decal")
	d.Texture, d.Face, d.Color3, d.Transparency = RING, Enum.NormalId.Top, color or WHITE, alpha or 0.15
	d.Parent = p
	tween(p, time, {Size = Vector3.new(size, 0.05, size)})
	tween(d, time, {Transparency = 1}, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
end

-- Chapuzón: suena desde el agua, más grave cuanto más grande
local function splash(p, k, vol)
	local a = Instance.new("AudioPlayer")
	a.Asset, a.Volume, a.PlaybackSpeed = "rbxasset://sounds/impact_water.mp3", (0.5 + 0.6 * k) * (vol or 1), (1.15 - 0.45 * k) * (0.94 + math.random() * 0.12)
	a.Parent = p
	local e = Instance.new("AudioEmitter")
	e:SetDistanceAttenuation({[0] = 1, [25] = 0.9, [120] = 0.45, [320] = 0})
	e.Parent = p
	local w = Instance.new("Wire")
	w.SourceInstance, w.TargetInstance = a, e
	w.Parent = p
	a:Play()
end

-- corona de bocas que echan agua hacia arriba y hacia fuera (lean: grados respecto a la vertical)
local function crown(p, n, r, lean, make)
	local list = {}
	for i = 1, n do
		local at = Instance.new("Attachment")
		local spin = CFrame.Angles(0, (i + math.random() * 0.8 - 0.4) / n * math.pi * 2, 0) -- desiguales: si no, se ven bolas en fila
		at.CFrame = spin * CFrame.new(0, 0, -r) * CFrame.Angles(-math.rad(lean), 0, 0)
		at.Parent = p
		list[i] = {at = at, spin = spin, e = make(at)}
	end
	return list
end
-- Muro de agua redondo que corre hacia fuera
local function wall(pos, r0, r1, time, high)
	local p = holder(CFrame.new(pos), time + 2)
	local n = CFG.LOW_END and 10 or math.clamp(math.floor(r1 * 0.8), 16, 34)
	local each = math.clamp(r1 * 6 / n, 1, 3) / 2 -- con el aro grande, bocas más anchas
	local a = crown(p, n, r0, 28, function(at)
		return emitter(at, {Size = K(0, high * 0.12, 0.5, high * 0.34 * each, 1, high * 0.5 * each), Transparency = K(0, 0.2, 0.5, 0.45, 1, 1), Lifetime = NumberRange.new(0.6, 1.1),
			Speed = NumberRange.new(high * 0.8, high * 1.7), Acceleration = Vector3.new(0, -high * 1.9, 0), SpreadAngle = Vector2.new(26, 26), Rate = 17 * mult, ZOffset = high * 0.45, RotSpeed = NumberRange.new(-50, 50)})
	end)
	local b = crown(p, n, r0, 22, function(at)
		return emitter(at, streak({Size = K(0, 0.5 + high * 0.02, 1, 0.2), Transparency = K(0, 0.05, 0.8, 0.2, 1, 1), Lifetime = NumberRange.new(0.6, 1.2),
			Speed = NumberRange.new(high * 1.1, high * 2.2), Acceleration = Vector3.new(0, -high * 2.4, 0), SpreadAngle = Vector2.new(18, 18), Rate = 16 * mult}))
	end)
	for _, l in ipairs({a, b}) do
		for _, c in ipairs(l) do tween(c.at, time, {Position = (c.spin * CFrame.new(0, 0, -r1 * (0.86 + math.random() * 0.22))).Position}) end
	end
	task.delay(time * 0.85, function()
		for _, l in ipairs({a, b}) do for _, c in ipairs(l) do c.e.Enabled = false end end
	end)
end

-- ═════ Mover el mar ═════
-- steps = {{segundo, forma}, ...}: forma(r) da cuánto baja (-) la superficie a r studs del centro; false = como estaba.
-- Pocos pasos a propósito: Roblox redibuja el agua del terreno a trozos y a cada fotograma se ven pedazos sueltos.
-- Se guarda el agua original y al acabar se repone igual. Solo se tocan columnas que ya eran mar.
local seas = {} -- {pos, R}
local function sea(pos, R, steps)
	if CFG.LOW_END or #seas >= 3 or not near(pos, 380) then return end
	for _, z in ipairs(seas) do if (z.pos - pos).Magnitude < z.R + R + 8 then return end end
	local T = workspace.Terrain
	local lo = Vector3.new(math.floor((pos.X - R) / 4) * 4, math.floor((pos.Y - 32) / 4) * 4, math.floor((pos.Z - R) / 4) * 4)
	local n, ny = math.ceil(R * 2 / 4) + 1, 10
	local region = Region3.new(lo, lo + Vector3.new(n * 4, ny * 4, n * 4))
	local ok, ch = pcall(T.ReadVoxelChannels, T, region, 4, {"LiquidOccupancy"})
	if not ok then return end
	local liq = ch.LiquidOccupancy
	local work, cols = table.create(n), {}
	for x = 1, n do
		work[x] = table.create(ny)
		for y = 1, ny do work[x][y] = table.clone(liq[x][y]) end
		for z = 1, n do
			local top, bottom -- de qué celda a qué celda hay agua
			for y = ny, 1, -1 do
				if liq[x][y][z] > 0 then top = top or y bottom = y elseif top then break end
			end
			local r = math.sqrt((lo.X + x * 4 - 2 - pos.X) ^ 2 + (lo.Z + z * 4 - 2 - pos.Z) ^ 2)
			if top and r <= R and math.abs(lo.Y + top * 4 - pos.Y) < 9 then
				cols[#cols + 1] = {x, z, r, bottom, top, top - 1 + liq[x][top][z], (math.random() - 0.5) * 2}
			end
		end
	end
	if #cols < 6 then return end
	local entry = {pos = pos, R = R}
	seas[#seas + 1] = entry
	task.spawn(function()
		local t0 = os.clock()
		for _, st in ipairs(steps) do
			local left = st[1] - (os.clock() - t0)
			if left > 0 then task.wait(left) end
			if st[2] then
				for _, c in ipairs(cols) do
					local d = st[2](c[3])
					local h = c[6] + (d + (d < -1 and c[7] or 0)) / 4
					local plane, z = work[c[1]], c[2]
					for y = c[4], c[5] do plane[y][z] = math.clamp(h - y + 1, 0, 1) end
				end
				pcall(T.WriteVoxelChannels, T, region, 4, {LiquidOccupancy = work})
			end
		end
		pcall(T.WriteVoxelChannels, T, region, 4, {LiquidOccupancy = liq})
		table.remove(seas, table.find(seas, entry))
	end)
end
local function smooth(t, a, b)
	local x = math.clamp((t - a) / (b - a), 0, 1)
	return x * x * (3 - 2 * x)
end
local function bowl(r0, deep) return function(r) return -deep * (1 - smooth(r, r0 * 0.7, r0 + 4)) end end

-- ═════ Agua con forma ═════ (modelos de ReplicatedStorage.AguaModelos; la base del dibujo está en el centro de la pieza)
local models = RS:WaitForChild("AguaModelos", 30)
local function shaped(name, pos, life)
	local m = models and models:FindFirstChild(name)
	if not m then return end
	local p = m:Clone()
	p.Name, p.CFrame = "AguaFX", CFrame.new(pos) * CFrame.Angles(0, math.random() * 6.28, 0)
	Debris:AddItem(p, life)
	return p, m.MeshSize
end
-- Corona: pared de agua con lenguas que sube de golpe, se abre y cae
local function splashCrown(pos, r, high, up, down)
	local p, u = shaped("Corona", pos - Vector3.new(0, 0.8, 0), up + down + 0.1)
	if not p then return end
	p.Size = u * Vector3.new(r * 0.55, high * 0.05, r * 0.55)
	p.Parent = workspace
	tween(p, up, {Size = u * Vector3.new(r, high, r)}, Enum.EasingStyle.Quart)
	task.delay(up, function()
		if not p.Parent then return end
		tween(p, down, {Size = u * Vector3.new(r * 1.4, high * 0.12, r * 1.4)}, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
		tween(p, down, {Transparency = 1}, Enum.EasingStyle.Cubic, Enum.EasingDirection.In)
	end)
end
-- Ola redonda que corre hacia fuera (el modelo mide 8 de radio)
local function swell(pos, r0, r1, high, time)
	local p, u = shaped("Ola", pos - Vector3.new(0, 0.6, 0), time + 0.1)
	if not p then return end
	p.Size = u * Vector3.new(r0 / 8, high * 0.2, r0 / 8)
	p.Parent = workspace
	local mid = r0 + (r1 - r0) * 0.5
	tween(p, time * 0.35, {Size = u * Vector3.new(mid / 8, high, mid / 8)}, Enum.EasingStyle.Sine)
	task.delay(time * 0.35, function()
		if not p.Parent then return end
		tween(p, time * 0.65, {Size = u * Vector3.new(r1 / 8, high * 0.4, r1 / 8)}, Enum.EasingStyle.Sine)
		tween(p, time * 0.5, {Transparency = 1}, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
	end)
end
-- lo que hace cualquier ataque fuerte al caer: hoyo, corona y ola
local function dent(pos, k)
	sea(pos, 16 + 22 * k, {{0.05, bowl(7 + 11 * k, 8 + 14 * k)}, {0.75, false}})
	splashCrown(pos, 5 + 9 * k, 14 + 34 * k, 0.28 + 0.12 * k, 0.6 + 0.3 * k)
	swell(pos, 6 + 6 * k, 26 + 44 * k, 3 + 6 * k, 1.2 + 0.5 * k)
end

-- Columna donde el ki golpea el agua (k: 0 a 1; por encima de 1, la Genki Dama)
local function geyser(pos, k, color)
	if not near(pos) then return end
	color = color or CFG.CYAN
	local p = holder(CFrame.new(pos), 7, Vector3.new(2 + 5 * k, 0.2, 2 + 5 * k))
	local h = 34 + 62 * k
	splash(p, math.min(k, 1))
	-- el tronco de la columna, iluminado por el ki desde abajo
	local lit = ColorSequence.new({ColorSequenceKeypoint.new(0, WHITE:Lerp(color, 0.55)), ColorSequenceKeypoint.new(0.35, WHITE), ColorSequenceKeypoint.new(1, BLUE)})
	burst(p, 30 + 34 * k, {Color = lit, Size = K(0, 2 + 3 * k, 0.5, 5 + 7 * k, 1, 7 + 10 * k), Transparency = K(0, 0.05, 0.6, 0.35, 1, 1), Lifetime = NumberRange.new(0.8, 1.7),
		Speed = NumberRange.new(h * 0.35, h * 1.05), Acceleration = Vector3.new(0, -62, 0), SpreadAngle = Vector2.new(6, 6), RotSpeed = NumberRange.new(-60, 60)})
	-- la corona que se abre
	burst(p, 24 + 30 * k, {Size = K(0, 1.2 + k, 1, 4 + 6 * k), Transparency = K(0, 0.15, 0.7, 0.5, 1, 1), Lifetime = NumberRange.new(0.6, 1.2),
		Speed = NumberRange.new(h * 0.35, h * 0.65), Acceleration = Vector3.new(0, -70, 0), SpreadAngle = Vector2.new(44, 44)})
	burst(p, 50 + 80 * k, streak({Size = K(0, 0.7 + 0.5 * k, 1, 0.25), Transparency = K(0, 0, 0.8, 0.1, 1, 1), Lifetime = NumberRange.new(0.9, 2), Speed = NumberRange.new(h * 0.45, h * 1.1),
		Acceleration = Vector3.new(0, -72, 0), SpreadAngle = Vector2.new(34, 34)}))
	local light = Instance.new("PointLight")
	light.Color, light.Range, light.Brightness = color, math.min(20 + 40 * k, 60), 1.2 + 0.8 * k
	light.Parent = p
	tween(light, 1.1, {Brightness = 0})
	for i = 0, k > 1 and 0 or 3 do -- la Genki pone sus propias olas
		task.delay(i * 0.17, ripple, pos, (16 + 40 * k) * (1 + i * 0.4), 1 + i * 0.25, i == 0 and color:Lerp(WHITE, 0.5) or WHITE, 0.1 + i * 0.1)
	end
	if k < 0.3 then return end
	if k <= 1 then dent(pos, k) end
	wall(pos, 2 + 3 * k, 14 + 26 * k, 0.9 + 0.3 * k, 10 + 14 * k)
	-- lo que subió vuelve a caer como lluvia y queda vapor
	local top = holder(CFrame.new(pos + Vector3.new(0, h * 0.42, 0)), 5, Vector3.new(16 + 30 * k, 1, 16 + 30 * k))
	local rain = emitter(top, streak({Size = K(0, 0.34, 1, 0.34), Transparency = K(0, 1, 0.15, 0.25, 0.9, 0.3, 1, 1), Lifetime = NumberRange.new(0.6, 1.0), Speed = NumberRange.new(14, 30),
		EmissionDirection = Enum.NormalId.Bottom, Acceleration = Vector3.new(0, -60, 0), SpreadAngle = Vector2.new(4, 4), Shape = BOX, ShapeStyle = VOLUME, Enabled = false, Rate = (80 + 110 * k) * mult}))
	task.delay(0.8, function() rain.Enabled = true end)
	task.delay(2 + 0.8 * k, function()
		rain.Enabled = false
		if p.Parent then splash(p, 0.2, 0.35) end
	end)
	burst(p, 10 + 8 * k, {Size = K(0, 5 + 6 * k, 1, 14 + 16 * k), Transparency = K(0, 1, 0.2, 0.72, 0.6, 0.82, 1, 1), Lifetime = NumberRange.new(2.6, 4.4), Speed = NumberRange.new(4, 12 + 8 * k),
		Drag = 1.2, Acceleration = Vector3.new(0, 2.5, 0), SpreadAngle = Vector2.new(75, 75), RotSpeed = NumberRange.new(-12, 12), LightEmission = 0.1})
end

-- cinta tumbada sobre el agua entre dos puntos (espuma, brillo del ki, olas)
local function ribbon(part, side, w, color, alpha, glow)
	local a0, a1 = Instance.new("Attachment"), Instance.new("Attachment")
	local half = Vector3.new(part.Size.X / 2, 0, 0)
	-- el eje Y del enganche mira arriba: con FaceCamera apagado la cinta queda plana
	a0.CFrame = CFrame.new(-half + Vector3.new(0, 0, side)) * CFrame.Angles(math.rad(90), 0, 0)
	a1.CFrame = CFrame.new(half + Vector3.new(0, 0, side)) * CFrame.Angles(math.rad(90), 0, 0)
	a0.Parent, a1.Parent = part, part
	local b = Instance.new("Beam")
	b.Attachment0, b.Attachment1, b.FaceCamera, b.Segments = a0, a1, false, 12
	b.Texture, b.TextureMode, b.TextureLength, b.TextureSpeed = CFG.TEX.COLUMN, Enum.TextureMode.Stretch, 1, 0
	b.Color, b.LightEmission, b.LightInfluence = ColorSequence.new(color), glow, glow > 0.5 and 0 or 0.7
	b.Transparency, b.Width0, b.Width1 = K(0, 1, 0.08, alpha, 0.9, alpha, 1, 1), w, w
	b.Parent = part
	return b, a0, a1
end
local function fadeRibbon(b, from, time)
	local v = Instance.new("NumberValue")
	v.Value = from
	v.Changed:Connect(function(x) b.Transparency = K(0, 1, 0.08, x, 0.9, x, 1, 1) end)
	v.Parent = b
	tween(v, time, {Value = 1})
end

-- El rayo abre el agua en dos mientras dura
local function trench(a, b, k, dur, color)
	local d = b - a
	local len = d.Magnitude
	if len < 6 then return end
	local dir = d.Unit
	local side = dir:Cross(UP)
	if side.Magnitude < 0.3 then return end -- casi vertical
	side = side.Unit
	local step = math.max(7, len / (CFG.LOW_END and 10 or 22))
	local first, last
	for s = step * 0.5, len, step do
		local w = waterUnder(a + dir * s, 26 + 14 * k)
		if w then
			first, last = first or w, w
			local close = 1 - math.clamp((a + dir * s - w).Y / (40 + 14 * k), 0, 0.5) -- cuanto más cerca pasa, más levanta
			task.delay(s / len * 0.16, function()
				for _, sg in ipairs({-1, 1}) do
					local up = (UP + side * sg * 0.5).Unit
					local p = holder(CFrame.fromMatrix(w + side * sg * (2 + 3.5 * k), dir, up), dur + 1.6, Vector3.new(step, 0.2, 0.8))
					local high = (18 + 30 * k) * close
					local mist = emitter(p, {Size = K(0, 1 + 1.2 * k, 1, 4 + 4 * k), Transparency = K(0, 0.2, 0.6, 0.5, 1, 1), Lifetime = NumberRange.new(0.5, 0.95),
						Speed = NumberRange.new(high * 0.6, high * 1.1), Acceleration = Vector3.new(0, -56, 0), SpreadAngle = Vector2.new(9, 9),
						Color = ColorSequence.new(WHITE:Lerp(color, 0.35), BLUE), Shape = BOX, ShapeStyle = VOLUME, Rate = (18 + 14 * k) * mult})
					local drops = emitter(p, streak({Size = K(0, 0.5 + 0.35 * k, 1, 0.2), Transparency = K(0, 0.05, 0.8, 0.15, 1, 1), Lifetime = NumberRange.new(0.5, 1.1),
						Speed = NumberRange.new(high * 0.9, high * 1.6), Acceleration = Vector3.new(0, -66, 0), SpreadAngle = Vector2.new(14, 14), Shape = BOX, ShapeStyle = VOLUME, Rate = (16 + 14 * k) * mult}))
					task.delay(dur, function() mist.Enabled, drops.Enabled = false, false end)
				end
			end)
		end
	end
	if not first or (last - first).Magnitude < 4 then return end
	-- surco: brillo del ki dentro, espuma a los lados y dos olas que se apartan
	local mid = (first + last) / 2
	local flat = Vector3.new(last.X - first.X, 0, last.Z - first.Z)
	local surf = holder(CFrame.fromMatrix(mid + Vector3.new(0, 0.25, 0), flat.Unit, UP), dur + 3.6, Vector3.new(flat.Magnitude + step, 0.05, 1))
	local glow = ribbon(surf, 0, 7 + 9 * k, color, 0.25, 1)
	task.delay(dur, fadeRibbon, glow, 0.25, 0.5)
	for _, sg in ipairs({-1, 1}) do
		local foam, f0, f1 = ribbon(surf, sg * (3 + 3 * k), 5 + 5 * k, WHITE, 0, 0.45)
		local out = sg * (16 + 26 * k)
		for _, at in ipairs({f0, f1}) do tween(at, dur + 2.6, {Position = Vector3.new(at.Position.X, 0, out)}) end
		tween(foam, dur + 2.6, {Width0 = 10 + 12 * k, Width1 = 10 + 12 * k})
		task.delay(dur, fadeRibbon, foam, 0, 2.6)
	end
	task.delay(dur * 0.7, function() -- vapor que queda flotando
		if not surf.Parent then return end
		burst(surf, math.clamp(flat.Magnitude / 9, 4, 22), {Size = K(0, 5 + 3 * k, 1, 12 + 8 * k), Transparency = K(0, 1, 0.25, 0.74, 0.6, 0.84, 1, 1), Lifetime = NumberRange.new(1.8, 2.8), Speed = NumberRange.new(2, 5),
			Drag = 1, Acceleration = Vector3.new(0, 2, 0), SpreadAngle = Vector2.new(40, 40), Shape = BOX, ShapeStyle = VOLUME, LightEmission = 0.1})
	end)
end

local function beam(char, a, b, k, dur, color)
	if typeof(a) ~= "Vector3" or typeof(b) ~= "Vector3" then return end
	if not near(a) and not near(b) then return end
	color = color or kiColor(char)
	local from = waterUnder(a, CARGA)
	if from and k > 0.2 then -- el disparo empuja el agua bajo los pies
		ripple(from, 30 + 50 * k, 0.9, WHITE, 0.05)
		wall(from, 3, 12 + 20 * k, 0.6, 8 + 10 * k)
		splash(holder(CFrame.new(from), 3), k * 0.8, 0.7)
	end
	trench(a, b, k, dur, color)
	local w = waterUnder(b, 3)
	if w then
		task.delay(0.16, geyser, w, k, color)
		if k > 0.5 and dur > 0.6 then task.delay(dur * 0.75, geyser, w, k * 0.6, color) end -- el rayo sigue empujando
	end
end

-- ═════ Maremoto de la Genki Dama ═════
local Kame = script.Parent:WaitForChild("Kamehameha")
local function shake(pos, force, reach)
	local ok, cam = pcall(require, Kame:WaitForChild("Camera"))
	if ok then cam.ImpactShake(pos, force, reach) end
end
-- cortina de agua que sube de golpe por todo el borde y se abre como una corola
local function curtain(pos, r, high, time, color)
	local p = holder(CFrame.new(pos), time + 3)
	local n = CFG.LOW_END and 12 or 30
	local lit = ColorSequence.new({ColorSequenceKeypoint.new(0, WHITE:Lerp(color, 0.6)), ColorSequenceKeypoint.new(0.3, WHITE), ColorSequenceKeypoint.new(1, BLUE)})
	local g = high * 1.15
	local list = crown(p, n, r, 9, function(at)
		return emitter(at, {Color = lit, Size = K(0, high * 0.07, 0.4, high * 0.17, 1, high * 0.3), Transparency = K(0, 0.05, 0.55, 0.3, 1, 1), Lifetime = NumberRange.new(1.2, 2),
			Speed = NumberRange.new(high * 0.7, high * 1.5), Acceleration = Vector3.new(0, -g, 0), SpreadAngle = Vector2.new(7, 7), RotSpeed = NumberRange.new(-40, 40), Rate = 15 * mult, ZOffset = high * 0.12})
	end)
	for _, c in ipairs(crown(p, n, r, 16, function(at)
		return emitter(at, streak({Size = K(0, high * 0.014 + 0.5, 1, 0.3), Transparency = K(0, 0, 0.8, 0.15, 1, 1), Lifetime = NumberRange.new(1.3, 2.4),
			Speed = NumberRange.new(high * 0.9, high * 1.8), Acceleration = Vector3.new(0, -g, 0), SpreadAngle = Vector2.new(10, 10), Rate = 20 * mult}))
	end)) do list[#list + 1] = c end
	for _, c in ipairs(list) do tween(c.at, time, {Position = c.at.Position * 1.35}) end
	task.delay(time, function() for _, c in ipairs(list) do c.e.Enabled = false end end)
end
-- chorro central: masas de agua blancas que suben muy alto, se frenan y se deshacen
local function jet(pos, wide, high, amount, color)
	local p = holder(CFrame.new(pos), 7, Vector3.new(wide * 0.5, 0.2, wide * 0.5))
	local g = high * 0.9
	local v = math.sqrt(2 * g * high)
	burst(p, amount, {Color = ColorSequence.new(WHITE:Lerp(BLUE, 0.55), WHITE:Lerp(BLUE, 0.2)), LightEmission = 0, LightInfluence = 0.9, Size = K(0, wide * 0.35, 0.4, wide * 0.65, 1, wide * 1.2), Transparency = K(0, 0.35, 0.6, 0.55, 1, 1), Lifetime = NumberRange.new(1.5, 2.8),
		Speed = NumberRange.new(v * 0.15, v), Acceleration = Vector3.new(0, -g, 0), SpreadAngle = Vector2.new(4, 4), RotSpeed = NumberRange.new(-45, 45), ZOffset = wide * 0.3})
	burst(p, amount * 1.8, streak({Size = K(0, 1.4, 1, 0.4), Transparency = K(0, 0, 0.8, 0.1, 1, 1), Lifetime = NumberRange.new(1.6, 3), Speed = NumberRange.new(v * 0.4, v * 1.15),
		Acceleration = Vector3.new(0, -g, 0), SpreadAngle = Vector2.new(13, 13)}))
end
local function tidal(pos, k, color)
	if not near(pos, 700) then return end
	local R = CFG.genkiRadius(k)
	local hole = math.clamp(R * 0.75, 16, 58)   -- hasta dónde se ve el fondo
	local zone = math.clamp(R * 2, 48, 132)     -- hasta dónde corre la ola
	local crest = 7 + 13 * k                    -- altura de la ola
	local CLOSE = 1.5 + 0.7 * k                 -- cuándo se cierra el mar
	-- 1 · el mar se abre hasta el fondo, sube la corona y la ola corre
	sea(pos, hole + 10, {{0.02, bowl(hole * 0.6, 40)}, {0.2, bowl(hole, 40)}, {CLOSE - 0.25, bowl(hole * 0.6, 26)}, {CLOSE, false}})
	splashCrown(pos, hole * 0.95, 46 + 74 * k, 0.55, 1.5)
	task.delay(0.12, splashCrown, pos, hole * 0.55, 66 + 104 * k, 0.65, 1.3)
	swell(pos, hole, zone * 1.25, crest, 3)
	splash(holder(CFrame.new(pos), 6), 1.5, 1.6)
	geyser(pos, 1.05 + 0.6 * k, color)
	curtain(pos, hole * 0.8, 38 + 62 * k, 0.75, color)
	wall(pos, hole, zone * 0.95, 2.1, 14 + 22 * k)
	-- luz del ki desde el fondo abierto
	local deep = holder(CFrame.new(pos - Vector3.new(0, 10, 0)), CLOSE + 1)
	local l = Instance.new("PointLight")
	l.Color, l.Range, l.Brightness = color, 60, 9
	l.Parent = deep
	tween(l, CLOSE, {Brightness = 1.5}, Enum.EasingStyle.Sine)
	-- 2 · el mar se cierra de golpe: chorro hasta el cielo
	task.delay(CLOSE, function()
		splash(holder(CFrame.new(pos), 6), 1.3, 1.5)
		shake(pos, 0.5 + 0.6 * k, 150 + R * 2)
		splashCrown(pos, 9 + 9 * k, 80 + 110 * k, 0.6, 1.5) -- cerrada y altísima: la columna
		splashCrown(pos, 20 + 18 * k, 24 + 34 * k, 0.4, 1.1)
		swell(pos, 14, zone * 0.6, crest * 0.7, 1.7)
		jet(pos, 14 + 16 * k, 75 + 115 * k, 46 + 34 * k, color)
		wall(pos, 5, hole * 1.3, 1, 12 + 14 * k)
	end)
	-- 4 · todo lo que subió cae como un aguacero sobre la zona
	local top = holder(CFrame.new(pos + Vector3.new(0, 44 + 26 * k, 0)), 10, Vector3.new(zone * 1.5, 4, zone * 1.5))
	local rain = emitter(top, streak({Size = K(0, 0.42, 1, 0.42), Transparency = K(0, 1, 0.1, 0.2, 0.9, 0.3, 1, 1), Lifetime = NumberRange.new(0.9, 1.2), Speed = NumberRange.new(40, 60),
		EmissionDirection = Enum.NormalId.Bottom, Acceleration = Vector3.new(0, -40, 0), SpreadAngle = Vector2.new(4, 4), Shape = BOX, ShapeStyle = VOLUME, Enabled = false, Rate = (170 + 230 * k) * mult}))
	task.delay(1.4, function() rain.Enabled = true end)
	task.delay(CLOSE + 1, function() rain.Rate *= 0.5 end)
	task.delay(CLOSE + 3.2, function() rain.Enabled = false end)
	-- mar de espuma que tarda en calmarse y bruma
	local foam = holder(CFrame.new(pos), 11, Vector3.new(zone * 1.3, 0.3, zone * 1.3))
	local e = emitter(foam, {Size = K(0, 3, 0.4, 9 + 7 * k, 1, 12 + 10 * k), Transparency = K(0, 1, 0.2, 0.5, 0.6, 0.7, 1, 1), Lifetime = NumberRange.new(1.6, 2.8), Speed = NumberRange.new(1, 6),
		SpreadAngle = Vector2.new(60, 60), Shape = BOX, ShapeStyle = VOLUME, Rate = (24 + 30 * k) * mult})
	task.delay(CLOSE + 2.5, function() e.Enabled = false end)
end

-- ═════ Cargar ki cerca del agua ═════
local charging = {} -- [personaje] = {t0, dura, fuerza}
local rigs = {}     -- [personaje] = {...}

local function buildCharge(color, k)
	local p = holder(CFrame.new(), nil, Vector3.new(16, 0.2, 16))
	local r = {part = p, wave = 0, turn = 0, k = k, list = {}}
	local function add(props)
		local e = emitter(p, props)
		r.list[e] = props.Rate
		e.Rate = 0
		return e
	end
	-- gotas que se despegan del agua y flotan hacia el guerrero
	r.drops = add({Texture = CFG.PARTICLE_SPARK_TEXTURE, Color = ColorSequence.new(WHITE, color:Lerp(WHITE, 0.35)), Size = K(0, 0, 0.15, 0.55, 0.8, 0.4, 1, 0), Transparency = K(0, 0.1, 0.8, 0.2, 1, 1),
		Lifetime = NumberRange.new(1.1, 2), Speed = NumberRange.new(4, 11), Acceleration = Vector3.new(0, 5, 0), SpreadAngle = Vector2.new(8, 8), LightEmission = 0.8, Shape = BOX, ShapeStyle = VOLUME, Rate = 40})
	-- agua que salta alrededor, empujada hacia fuera
	r.push, r.jets = {}, {}
	r.crown = crown(p, CFG.LOW_END and 8 or 14, 6, 38, function(at)
		local mist = emitter(at, {Size = K(0, 0.9, 1, 6), Transparency = K(0, 0.35, 0.4, 0.65, 1, 1), Lifetime = NumberRange.new(0.5, 0.9), Acceleration = Vector3.new(0, -34, 0), SpreadAngle = Vector2.new(16, 16)})
		local jet = emitter(at, streak({Size = K(0, 0.5, 1, 0.18), Transparency = K(0, 0.05, 0.8, 0.2, 1, 1), Lifetime = NumberRange.new(0.5, 0.9), Acceleration = Vector3.new(0, -46, 0), SpreadAngle = Vector2.new(18, 18)}))
		r.push[#r.push + 1], r.jets[#r.jets + 1] = mist, jet
		r.list[mist], r.list[jet] = 11, 9
		return mist
	end)
	-- el ki ilumina el agua desde abajo: mancha de luz que gira
	r.rings = {}
	for i = 1, 2 do
		local d = holder(CFrame.new(), nil, Vector3.new(1, 0.05, 1))
		local img = Instance.new("Decal")
		img.Texture, img.Face, img.Color3, img.Transparency = SMOKE, Enum.NormalId.Top, i == 1 and color or color:Lerp(WHITE, 0.6), 1
		img.Parent = d
		r.rings[i] = {part = d, img = img}
	end
	local l = Instance.new("PointLight")
	l.Color, l.Range, l.Brightness = color, 26, 0
	l.Parent = p
	r.light = l
	return r
end
local function dropCharge(char)
	local r = rigs[char]
	rigs[char] = nil
	if not r then return end
	for e in pairs(r.list) do e.Enabled = false end
	tween(r.light, 0.4, {Brightness = 0})
	for _, g in ipairs(r.rings) do
		tween(g.img, 0.5, {Transparency = 1})
		Debris:AddItem(g.part, 0.6)
	end
	Debris:AddItem(r.part, 2.2)
end
local function stepCharge(char, root, now, dt)
	local c = charging[char]
	if c and now - c.t0 > c.dura + (c.extra or 6) then charging[char], c = nil, nil end
	if not c and char:GetAttribute("KiCharging") then c = {t0 = now, dura = 3, fuerza = 0.45, ki = true} charging[char] = c end
	if c and c.extra and char:GetAttribute("KiCharging") then charging[char], c = nil, nil end
	if c and c.ki and not char:GetAttribute("KiCharging") then charging[char], c = nil, nil end
	if c and c.ki then c.t0 = math.max(c.t0, now - 6) end -- mientras siga cargando no caduca
	local w = c and near(root.Position) and waterUnder(root.Position, CARGA)
	if not w then dropCharge(char) return end
	local r = rigs[char]
	if not r then
		r = buildCharge(kiColor(char), c.fuerza)
		rigs[char] = r
	end
	local t = math.clamp((now - c.t0) / c.dura, 0, 1)
	local high = 1 - math.clamp((root.Position.Y - w.Y - 4) / CARGA, 0, 0.4)
	local f = (0.35 + 0.65 * t) * high * (0.55 + 0.75 * c.fuerza)
	local size = 9 + 26 * f
	r.part.Size = Vector3.new(size, 0.2, size)
	r.part.CFrame = CFrame.new(w + Vector3.new(0, 0.2, 0))
	for e, rate in pairs(r.list) do e.Rate = rate * (0.4 + 1.3 * f) * mult end
	for i, c in ipairs(r.crown) do
		c.at.Position = (c.spin * CFrame.new(0, 0, -size * 0.45)).Position
		r.push[i].Speed, r.jets[i].Speed = NumberRange.new(9 + 12 * f, 16 + 22 * f), NumberRange.new(13 + 18 * f, 22 + 36 * f)
	end
	r.light.Brightness, r.light.Range = 1 + 2.4 * f, 18 + 26 * f
	r.turn += dt * (1.6 + 4 * f)
	for i, g in ipairs(r.rings) do
		local s = size * (i == 1 and 2.4 or 1.3) * (1 + 0.04 * math.sin(now * 9 + i))
		g.part.Size = Vector3.new(s, 0.05, s)
		g.part.CFrame = CFrame.new(w + Vector3.new(0, 0.2 + i * 0.05, 0)) * CFrame.Angles(0, r.turn * (i == 1 and 1 or 1.4), 0)
		g.img.Transparency = i == 1 and 0.5 - 0.2 * f or 0.6 - 0.3 * f
	end
	if now - r.wave > 0.95 - 0.4 * f then
		r.wave = now
		ripple(w, size * 2.8 + 12 * f, 1.5, WHITE, 0.62)
	end
end

-- ═════ Volar a ras del agua ═════
local wakes, under = {}, {}
local function buildWake()
	local p = holder(CFrame.new(), nil, Vector3.new(1, 0.2, 1))
	p.Name = "EstelaAgua"
	local w = {part = p, wings = {}, trails = {}, points = {}}
	for _, sg in ipairs({-1, 1}) do -- las dos alas de agua
		local at = Instance.new("Attachment")
		at.CFrame = CFrame.new(sg * 2.6, 0, 1) * CFrame.Angles(0, 0, math.rad(-sg * 40))
		at.Parent = p
		w.points[at] = at.Position
		w.wings[#w.wings + 1] = {
			mist = emitter(at, {Size = K(0, 1.2, 1, 7.5), Transparency = K(0, 0.15, 0.5, 0.45, 1, 1), Lifetime = NumberRange.new(0.6, 1.1), Acceleration = Vector3.new(0, -44, 0), SpreadAngle = Vector2.new(12, 12), Enabled = false}),
			drops = emitter(at, streak({Size = K(0, 0.8, 1, 0.25), Transparency = K(0, 0.05, 0.8, 0.15, 1, 1), Lifetime = NumberRange.new(0.6, 1.2), Acceleration = Vector3.new(0, -52, 0), SpreadAngle = Vector2.new(16, 16), Enabled = false})),
		}
	end
	-- espuma tendida sobre el agua: una ancha en el centro y dos líneas que se abren
	for _, x in ipairs({{-2.4, 2.4, 0.35, 1.5}, {-4.4, -2.6, 0.2, 1.1}, {2.6, 4.4, 0.2, 1.1}}) do
		local a0, a1 = Instance.new("Attachment"), Instance.new("Attachment")
		a0.Position, a1.Position = Vector3.new(x[1], 0.1, 0), Vector3.new(x[2], 0.1, 0)
		a0.Parent, a1.Parent = p, p
		w.points[a0], w.points[a1] = a0.Position, a1.Position
		local t = Instance.new("Trail")
		t.Attachment0, t.Attachment1, t.FaceCamera, t.Lifetime, t.MinLength, t.Enabled = a0, a1, false, x[4], 0.6, false
		t.Color, t.LightEmission, t.LightInfluence = ColorSequence.new(WHITE), 0.2, 0.7
		t.Transparency, t.WidthScale = K(0, 1, 0.06, x[3], 0.5, 0.6, 1, 1), K(0, 0.5, 1, 1)
		t.Texture, t.TextureMode = CFG.TEX.COLUMN, Enum.TextureMode.Stretch
		t.Parent = p
		w.trails[#w.trails + 1] = t
	end
	return w
end
local function wakeOn(w, on)
	for _, g in ipairs(w.wings) do g.mist.Enabled, g.drops.Enabled = on, on end
	for _, t in ipairs(w.trails) do t.Enabled = on end
end
local function stepFlight(char, root, now)
	local v = root.AssemblyLinearVelocity
	local flat = Vector3.new(v.X, 0, v.Z)
	local speed = flat.Magnitude
	local pos = root.Position
	local w = wakes[char]
	local hit = (speed > 30 or under[char]) and near(pos) and waterUnder(pos, VUELO)
	local fast = hit and speed > 30 and char:GetAttribute("Flying") == true
	if fast then
		if not w then
			w = buildWake()
			wakes[char] = w
		end
		local h = 1 - math.clamp((pos.Y - hit.Y - 3) / VUELO, 0, 0.6) -- cuanto más bajo, más agua
		local f = math.clamp((speed - 30) / 110, 0, 1)
		local up = math.max(pos.Y - hit.Y - 5, 0)
		-- volando alto, la ola va más ancha y por delante: así la ve también quien vuela
		local at = hit + Vector3.new(0, 0.15, 0) + flat * 0.05 + flat.Unit * up * 2
		if not waterUnder(at + Vector3.new(0, 3, 0), 6) then at = hit + Vector3.new(0, 0.15, 0) end
		local wide = 1 + up / 9 + f * 0.6
		for point, base in pairs(w.points) do point.Position = Vector3.new(base.X * wide, base.Y, base.Z) end
		if not w.on then -- primero se coloca y luego se enciende: si no, la estela cruza el mapa
			w.part.CFrame = CFrame.lookAt(at, at + flat)
			for _, t in ipairs(w.trails) do t:Clear() end
			wakeOn(w, true)
			w.on = true
			ripple(hit, 16 + 14 * f, 0.8, WHITE, 0.2)
		end
		w.part.CFrame = CFrame.lookAt(at, at + flat)
		local high = (20 + 36 * f) * h
		for _, g in ipairs(w.wings) do
			g.mist.Speed, g.drops.Speed = NumberRange.new(high * 0.6, high), NumberRange.new(high * 0.8, high * 1.5)
			g.mist.Rate, g.drops.Rate = (46 + 60 * f) * h * mult, (40 + 70 * f) * h * mult
		end
	elseif w and w.on then
		w.on = false
		wakeOn(w, false)
	end
	-- entrar y salir del agua a velocidad
	local head = workspace:Raycast(pos + Vector3.new(0, 14, 0), Vector3.new(0, -14, 0), ray)
	local inside = head ~= nil and (head.Material == Enum.Material.Water or head.Instance.Name == "Mar")
	if under[char] ~= nil and inside ~= under[char] and math.abs(v.Y) + speed * 0.5 > 34 and near(pos) then
		local top = inside and head.Position or waterUnder(pos, 14)
		if top then geyser(top, math.clamp((v.Magnitude - 40) / 400, 0, 0.28), kiColor(char)) end
	end
	under[char] = inside
end

local function forget(char)
	dropCharge(char)
	charging[char], under[char] = nil, nil
	local w = wakes[char]
	wakes[char] = nil
	if w then
		wakeOn(w, false)
		Debris:AddItem(w.part, 2)
	end
end
RunService.Heartbeat:Connect(function(dt)
	local now = os.clock()
	for _, plr in ipairs(Players:GetPlayers()) do
		local char = plr.Character
		local root = char and char:FindFirstChild("HumanoidRootPart")
		if root then
			stepCharge(char, root, now, dt)
			stepFlight(char, root, now)
		end
	end
	for _, set in ipairs({rigs, wakes, charging, under}) do
		for char in pairs(set) do
			if not char:IsDescendantOf(workspace) or not char:FindFirstChild("HumanoidRootPart") then forget(char) end
		end
	end
end)

-- ═════ Avisos del servidor ═════
local function num(v, default) return math.clamp(tonumber(v) or default, 0, 1) end
local function on(name, fn)
	task.spawn(function()
		local r = remotes:WaitForChild(name, 60)
		if r then r.OnClientEvent:Connect(fn) end
	end)
end
local function starts(name, dura, fuerza)
	on(name, function(char) if typeof(char) == "Instance" then charging[char] = {t0 = os.clock(), dura = dura, fuerza = fuerza} end end)
end
local function stops(char) if typeof(char) == "Instance" then charging[char] = nil end end
starts("StartCharge", CFG.CHARGE_TIME or 3, 0.8)
starts("GenkiCharge", CFG.GENKI_CHARGE_TIME or 7, 1.3)
starts("FinalFlashCharge", 3, 0.9)
on("CancelCharge", stops)
on("FireBeam", function(char, a, b, power)
	stops(char)
	beam(char, a, b, num(power, 0.5), CFG.beamDuration(num(power, 0.5))) -- lo que dura el rayo de verdad
end)
on("FinalFlashFire", function(char, a, b, power, dur)
	stops(char)
	beam(char, a, b, num(power, 0.8), math.min(tonumber(dur) or 1, 2), CFG.GOLD)
end)
-- Bola de ki que viaja a ras del agua: la va partiendo por debajo mientras pasa
local function skim(a, b, travel, k, color)
	if CFG.LOW_END and k < 0.2 then return end
	local reach = 14 + 26 * k
	local list = {}
	for i = 0, 6 do list[i] = waterUnder(a:Lerp(b, i / 6), reach) end
	local dir = Vector3.new(b.X - a.X, 0, b.Z - a.Z)
	if dir.Magnitude < 6 or travel < 0.08 or not (near(a) or near(b)) then return end
	for i = 0, 5 do
		local p0, p1 = list[i], list[i + 1]
		if p0 and p1 then
			task.delay(travel * i / 6, function()
				local p = holder(CFrame.lookAt(p0, p0 + dir), travel / 6 + 1.6)
				local high = 13 + 34 * k
				for _, sg in ipairs({-1, 1}) do
					local at = Instance.new("Attachment")
					at.CFrame = CFrame.new(sg * (0.8 + 7 * k), 0, 0) * CFrame.Angles(0, 0, math.rad(-sg * 32))
					at.Parent = p
					local mist = emitter(at, {Size = K(0, 0.7 + 2 * k, 1, 3 + 8 * k), Transparency = K(0, 0.2, 0.6, 0.5, 1, 1), Color = ColorSequence.new(WHITE:Lerp(color, 0.35), BLUE), Lifetime = NumberRange.new(0.4, 0.9),
						Speed = NumberRange.new(high * 0.6, high), Acceleration = Vector3.new(0, -44, 0), SpreadAngle = Vector2.new(12, 12), Rate = (45 + 30 * k) * mult})
					local drops = emitter(at, streak({Size = K(0, 0.5 + 0.5 * k, 1, 0.2), Transparency = K(0, 0.05, 0.8, 0.15, 1, 1), Lifetime = NumberRange.new(0.5, 1),
						Speed = NumberRange.new(high * 0.8, high * 1.4), Acceleration = Vector3.new(0, -56, 0), SpreadAngle = Vector2.new(15, 15), Rate = (40 + 30 * k) * mult}))
					task.delay(travel / 6, function() mist.Enabled, drops.Enabled = false, false end)
				end
				tween(p, travel / 6, {CFrame = CFrame.lookAt(p1, p1 + dir)}, Enum.EasingStyle.Linear)
			end)
		end
	end
end
-- Golpe seco que empuja el agua de abajo (puños, patadas, defensas, estallidos). k: 0 a 1
local lastPuff = 0
local function puff(p, k, color, reach)
	if typeof(p) ~= "Vector3" or not near(p) then return end
	local w = waterUnder(p, reach or 12 + 22 * k)
	if not w then return end
	if k < 0.35 then
		if os.clock() - lastPuff < 0.07 then return end
		lastPuff = os.clock()
	end
	ripple(w, 14 + 46 * k, 0.7 + 0.5 * k, k > 0.3 and color:Lerp(WHITE, 0.5) or WHITE, 0.15)
	local h = holder(CFrame.new(w), 2.4, Vector3.new(2 + 5 * k, 0.2, 2 + 5 * k))
	burst(h, 8 + 14 * k, {Size = K(0, 1 + k, 1, 3.5 + 5 * k), Transparency = K(0, 0.2, 0.6, 0.5, 1, 1), Lifetime = NumberRange.new(0.5, 0.9), Speed = NumberRange.new(10 + 16 * k, 20 + 30 * k), Acceleration = Vector3.new(0, -50, 0), SpreadAngle = Vector2.new(38, 38)})
	burst(h, 14 + 30 * k, streak({Size = K(0, 0.5 + 0.4 * k, 1, 0.2), Transparency = K(0, 0, 0.8, 0.15, 1, 1), Lifetime = NumberRange.new(0.6, 1.1), Speed = NumberRange.new(16 + 20 * k, 30 + 40 * k), Acceleration = Vector3.new(0, -62, 0), SpreadAngle = Vector2.new(34, 34)}))
	splash(h, k * 0.5, 0.45 + 0.4 * k)
	if k >= 0.35 then
		wall(w, 3, 10 + 26 * k, 0.6 + 0.3 * k, 7 + 13 * k)
		if k >= 0.6 then dent(w, k * 0.8) end
	end
end
-- técnica que dura un rato pegada al cuerpo: el agua se agita debajo todo ese tiempo
local function stir(char, dura, fuerza)
	if typeof(char) == "Instance" and not charging[char] then charging[char] = {t0 = os.clock(), dura = dura, fuerza = fuerza, extra = 0} end
end

on("KiBlastFx", function(char, a, b, travel)
	if typeof(a) ~= "Vector3" or typeof(b) ~= "Vector3" then return end
	travel = tonumber(travel) or 0.2
	skim(a, b, travel, 0, kiColor(char))
	local w = waterUnder(b, 5)
	if w then task.delay(travel, geyser, w, 0, kiColor(char)) end
end)
on("GenkiThrow", function(char, a, b, power, travel)
	stops(char)
	if typeof(a) ~= "Vector3" or typeof(b) ~= "Vector3" then return end
	power, travel = num(power, 0.5), tonumber(travel) or 1
	skim(a, b, travel, 0.5 + 0.5 * power, kiColor(char)) -- la esfera hunde el agua a su paso
	local w = waterUnder(b, 10)
	if w then task.delay(travel + 0.18, tidal, w, power, kiColor(char))
	else task.delay(travel + 0.18, puff, b, 1, kiColor(char), CFG.genkiRadius(power) * 0.8) end -- estalla en el aire sobre el mar
end)
on("SpiritSwordFx", function(char, origin, dir, len)
	if typeof(origin) ~= "Vector3" or typeof(dir) ~= "Vector3" then return end
	trench(origin, origin + dir * (tonumber(len) or 30), 0.25, 0.3, kiColor(char))
	puff(origin, 0.2, kiColor(char))
end)
on("TeleportFx", function(char, from, to)
	puff(from, 0.2, kiColor(char))
	puff(to, 0.4, kiColor(char))
end)

-- choque de rayos: el mar se abre entre los dos y revienta al acabar
local clash = {}
on("ClashStart", function(a, b, pa, pb, _, dura)
	if typeof(a) ~= "Instance" or typeof(pa) ~= "Vector3" or typeof(pb) ~= "Vector3" then return end
	stops(a) stops(b)
	local c = {}
	clash[a] = c
	task.spawn(function()
		local stop = os.clock() + math.min(tonumber(dura) or 9, 12)
		while clash[a] == c and os.clock() < stop do
			if near(pa) or near(pb) then
				trench(pa, pb, 0.6, 0.9, kiColor(a))
				puff((pa + pb) / 2, 0.45, kiColor(b), 30)
			end
			task.wait(1)
		end
		if clash[a] == c then clash[a] = nil end
	end)
end)
on("ClashEnd", function(a, _, winner, at)
	if typeof(a) == "Instance" then clash[a] = nil end
	if typeof(at) == "Vector3" then
		local w = waterUnder(at, 30)
		if w then geyser(w, 1, kiColor(typeof(winner) == "Instance" and winner or nil)) end
	end
end)

-- Técnicas de SkillsConfig y golpes. Fuerza propia para algunas; las demás la sacan de su radio.
local FORCE = {masenko = 0.35, galick_gun = 0.6, death_beam = 0, big_bang = 0.75, dragon_fist = 0.6}
local TINT = {galick_gun = Color3.fromRGB(190, 110, 255)}
local KIND = {}
function KIND.beam(char, a, b, k, color, sk) beam(char, a, b, k, sk.pierce and 0.2 or 0.8, color) end
function KIND.blast(_, a, b, k, color, _, travel)
	travel = tonumber(travel) or 0.5
	skim(a, b, travel, k, color)
	task.delay(travel, function()
		local w = waterUnder(b, 8)
		if w then geyser(w, k, color) else puff(b, k, color) end
	end)
end
function KIND.rush(_, a, b, k, color)
	puff(a, k * 0.6, color)
	trench(a, b, k, 0.45, color)
	task.delay(0.15, puff, b, k, color)
end
function KIND.dash(_, a, b, _, color)
	puff(a, 0.25, color)
	trench(a, b, 0.12, 0.25, color)
end
function KIND.strike(_, a, b, _, color) puff(b, 0.3, color) end
function KIND.nova(_, a, _, _, color)
	local w = waterUnder(a, 45)
	if w then geyser(w, 1, color) end
end
function KIND.barrier(char, a, _, _, color, sk)
	puff(a, 0.4, color)
	stir(char, sk.duration or 2, 0.4)
end
function KIND.counter(_, a, _, _, color) puff(a, 0.25, color) end
function KIND.regen(char, _, _, _, _, sk) stir(char, sk.duration or 3, 0.3) end
KIND.slowfall = KIND.regen
local Skills = require(RS:WaitForChild("SkillsConfig"))
on("SkillFx", function(char, id, a, b, extra)
	if typeof(a) ~= "Vector3" or typeof(b) ~= "Vector3" then return end
	local color = TINT[id] or kiColor(typeof(char) == "Instance" and char or nil)
	if id == "melee" then return end -- al aire: solo mueve el agua el que conecta
	if id == "melee_hit" then
		local n = type(extra) == "table" and tonumber(extra.n) or 1
		puff(b, n >= 5 and 0.4 or 0.12, color)
	elseif id == "guard_hit" or id == "guard_perfect" or id == "counter_hit" then
		puff(a, id == "guard_hit" and 0.12 or 0.36, color)
	else
		local sk = Skills.skills[id]
		if not sk then puff(a, 0.25, color) return end
		local k = FORCE[id] or math.clamp((sk.radius or 4) / (sk.kind == "blast" and 32 or 9), 0.1, 1)
		local fn = KIND[sk.kind]
		if fn then fn(char, a, b, k, color, sk, extra) else puff(a, k, color) end
	end
end)

-- transformarse o desatar el poder encima del agua
local function watch(char)
	for _, name in ipairs({"SSJ", "Form", "Kaioken", "Potential"}) do
		char:GetAttributeChangedSignal(name):Connect(function()
			local root = char:FindFirstChild("HumanoidRootPart")
			if not char:GetAttribute(name) or not root then return end
			if char:GetAttribute("FormIntro") then stir(char, 5, 1.1) end -- la escena entera agita el mar
			puff(root.Position, name == "Form" and 0.9 or 0.6, kiColor(char), 40)
		end)
	end
end
local function player(plr)
	plr.CharacterAdded:Connect(watch)
	if plr.Character then watch(plr.Character) end
end
Players.PlayerAdded:Connect(player)
for _, plr in ipairs(Players:GetPlayers()) do player(plr) end
