--[[
Kamehameha / Epico.lua  (ModuleScript)
Los efectos HD que comparten todos los ataques (solo presenta). Dibujos propios en KamehamehaConfig.TEX:

  Epico.explosion(folder, pos, r, color)            esfera de energía que crece, enseña las venas y se rompe en jirones
  Epico.rayos(folder, pos, size, color, life, n)    destello de rayos de luz
  Epico.onda(folder, pos, r, color, life)           onda de choque redonda, de cara a la cámara (solo en el aire)
  Epico.chispas(folder, pos, r, color, n)           chispas finas que salen en arco
  Epico.plasma(partA, partB, parent, color, width)  -> Beam   energía que corre por un rayo
  Epico.rayo(folder, a, b, dur, color, width, grow) EL RAYO: corazón blanco, cuerpo de color con el borde encendido y halo; al final se suelta de las manos
  Epico.impacto(pos, range)                         un golpe de luz corto
]]
local Debris     = game:GetService("Debris")
local Lighting   = game:GetService("Lighting")
local GuiService = game:GetService("GuiService")
local CFG   = require(script.Parent.Config)
local Utils = require(script.Parent.Utils)
local NSQ, CSQ, TW, ES, ED = Utils.NSQ, Utils.CSQ, Utils.TW, Utils.ES, Utils.ED
local mult = CFG.MULT -- sigue al modo de gráficos
local WHITE = Color3.new(1, 1, 1)

local E = {}

local function deepOf(color) -- el mismo tono bien vivo: los pálidos se queman a blanco
	local h, s = color:ToHSV()
	return s > 0.08 and Color3.fromHSV(h, math.max(s, 0.85), 1) or color
end
E.deepOf = deepOf
local function brasaDe(color) -- cómo se enfría la explosión: el dorado pasa a naranja, el celeste a azul, el lila a morado
	local h, s, v = deepOf(color):ToHSV()
	if s < 0.08 then return Color3.fromRGB(150, 150, 160) end
	local giro = (h > 0.05 and h < 0.2) and -0.055 or (h > 0.45 and h < 0.62) and 0.025 or 0
	return Color3.fromHSV(h + giro, s * 0.92, v * 0.9)
end

local function punto(folder, pos, life)
	local p = Utils.newPart(Vector3.one * 0.2, WHITE, 1, pos, folder)
	p.CanQuery, p.CanTouch = false, false
	Debris:AddItem(p, life)
	return p
end

function E.rayos(folder, pos, size, color, life, n)
	life = life or 0.25
	local cam = workspace.CurrentCamera
	if cam then size = math.min(size, (cam.CFrame.Position - pos).Magnitude * 1.15) end -- pegado a la cámara no ciega
	local p = punto(folder, pos, life + 0.2)
	Utils.addParticles(p, {
		Texture = CFG.TEX.RAYOS, FlipbookLayout = Enum.ParticleFlipbookLayout.Grid2x2, FlipbookMode = Enum.ParticleFlipbookMode.Random,
		Color = ColorSequence.new(color:Lerp(WHITE, 0.45), deepOf(color)), Size = NSQ(0, size * 0.35, 0.2, size, 1, size * 1.15), Transparency = NSQ(0, 0, 0.35, 0.15, 1, 1),
		Lifetime = NumberRange.new(life * 0.7, life), Speed = NumberRange.new(0), Rotation = NumberRange.new(0, 360), LightEmission = 1, Brightness = 1.6, ZOffset = 1.5, Rate = 0,
	}):Emit(n or 1)
end

function E.onda(folder, pos, r, color, life)
	local p = punto(folder, pos, life + 0.2)
	Utils.addParticles(p, {
		Texture = CFG.TEX.ONDA, Color = ColorSequence.new(color:Lerp(WHITE, 0.6), color), Size = NSQ(0, r * 0.3, 0.12, r * 1.05, 0.35, r * 1.65, 1, r * 2.1),
		Transparency = NSQ(0, 0.15, 0.35, 0.5, 1, 1), Lifetime = NumberRange.new(life), Speed = NumberRange.new(0), Rotation = NumberRange.new(0, 360), LightEmission = 0.9, ZOffset = 1, Rate = 0,
	}):Emit(1)
end

local ultimo = 0
function E.impacto(pos, range)
	local cam = workspace.CurrentCamera
	if not cam or (cam.CFrame.Position - pos).Magnitude > range or os.clock() - ultimo < 1.5 or GuiService.ReducedMotionEnabled then return end
	ultimo = os.clock()
	local cc = Instance.new("ColorCorrectionEffect")
	cc.Name = "FotogramaImpacto"
	cc.Saturation, cc.Contrast, cc.Brightness = 0.15, 0.12, 0.07
	cc.Parent = Lighting
	task.delay(0.04, TW, cc, {Saturation = 0, Contrast = 0, Brightness = 0}, 0.2)
	Debris:AddItem(cc, 0.35)
end

-- ¿Hay suelo justo debajo? (las ondas de cara a la cámara se cortaban contra él)
local haciaSuelo = RaycastParams.new()
haciaSuelo.FilterType = Enum.RaycastFilterType.Include
haciaSuelo.FilterDescendantsInstances = {workspace.Terrain}
local function enElAire(pos, d) return workspace:Raycast(pos, Vector3.new(0, -d, 0), haciaSuelo) == nil end

function E.chispas(folder, pos, r, color, n)
	local p = punto(folder, pos, 1.6)
	local v = 26 + r * 2.6
	Utils.addParticles(p, {
		Texture = Utils.GLOW, Color = CSQ(0, WHITE, 0.35, color:Lerp(WHITE, 0.45), 1, deepOf(color)), Size = NSQ(0, 0.35 + r * 0.035, 0.5, 0.25 + r * 0.022, 1, 0), Transparency = NSQ(0, 0, 0.7, 0.15, 1, 1),
		Orientation = Enum.ParticleOrientation.VelocityParallel, Squash = NSQ(0, -2.8, 1, -1.6), Lifetime = NumberRange.new(0.45, 1.1), Speed = NumberRange.new(v * 0.5, v * 1.5), Drag = 1.8,
		Acceleration = Vector3.new(0, -34, 0), SpreadAngle = Vector2.new(180, 180), LightEmission = 1, LightInfluence = 0, Rate = 0,
	}):Emit(math.max(4, math.floor(n * mult)))
end

function E.explosion(folder, pos, r, color)
	local cam = workspace.CurrentCamera
	local lejos = cam and (cam.CFrame.Position - pos).Magnitude or 1e3
	local s, deep = r * math.clamp(lejos / (r * 2.2), 0.3, 1), deepOf(color) -- de cerca no tapa la pantalla
	local brasa, vida = brasaDe(color), math.clamp(0.7 + r * 0.018, 0.75, 1.35)
	local p = punto(folder, pos + Vector3.new(0, s * 0.3, 0), 3.4)
	local giro, D = math.random(0, 359), s * 2.9 -- el dibujo ocupa el 70 % de su cuadro
	local crece = function(k) return NSQ(0, D * 0.42 * k, 0.1, D * 0.8 * k, 0.3, D * 0.98 * k, 1, D * 1.12 * k) end
	local function capa(tex, col, tam, life, tr, le, z)
		Utils.addParticles(p, {
			Texture = tex, FlipbookLayout = Enum.ParticleFlipbookLayout.Grid4x4, FlipbookMode = Enum.ParticleFlipbookMode.OneShot, Color = col, Size = tam, Transparency = tr,
			Lifetime = NumberRange.new(life), Speed = NumberRange.new(0), Rotation = NumberRange.new(giro), LightEmission = le, LightInfluence = 0, ZOffset = z, Rate = 0,
		}):Emit(1)
	end
	-- resplandor que tiñe el aire
	Utils.addParticles(p, {
		Texture = Utils.GLOW, Color = ColorSequence.new(deep), Size = NSQ(0, D * 0.8, 0.2, D * 1.7, 1, D * 1.9), Transparency = NSQ(0, 0.35, 0.3, 0.6, 1, 1), Lifetime = NumberRange.new(vida * 0.7), Speed = NumberRange.new(0),
		LightEmission = 1, LightInfluence = 0, ZOffset = s * 0.2, Rate = 0,
	}):Emit(1)
	-- la esfera: cuerpo de color con las venas y el borde encendidos, y el corazón blanco que se consume
	capa(CFG.TEX.DOMO, CSQ(0, color:Lerp(WHITE, 0.4), 0.25, deep:Lerp(WHITE, 0.12), 0.6, deep, 1, brasa), crece(1), vida, NSQ(0, 0, 0.8, 0, 1, 0.6), 0.25, s * 0.6)
	capa(CFG.TEX.NUCLEO, CSQ(0, WHITE, 0.6, color:Lerp(WHITE, 0.75), 1, color:Lerp(WHITE, 0.4)), crece(1.12), vida * 0.72, NSQ(0, 0, 0.6, 0.1, 1, 0.8), 0.7, s * 0.7)
	-- humo: poco, del color de la tierra, y cuando la luz ya se va
	task.delay(vida * 0.35, function()
		if not folder.Parent then return end
		Utils.addParticles(p, {
			Texture = CFG.TEX.HUMO, FlipbookLayout = Enum.ParticleFlipbookLayout.Grid4x4, FlipbookMode = Enum.ParticleFlipbookMode.OneShot,
			Color = CSQ(0, deep:Lerp(Color3.fromRGB(190, 182, 174), 0.65), 0.3, Color3.fromRGB(150, 143, 136), 1, Color3.fromRGB(104, 99, 95)), Size = NSQ(0, s * 0.7, 0.4, s * 1.3, 1, s * 1.9), Transparency = NSQ(0, 1, 0.15, 0.55, 0.6, 0.72, 1, 1),
			Lifetime = NumberRange.new(1.2, 2.1), Speed = NumberRange.new(s * 0.4, s * 1.1), Drag = 2.2, Acceleration = Vector3.new(0, s * 0.25, 0), SpreadAngle = Vector2.new(70, 70), EmissionDirection = Enum.NormalId.Top,
			Rotation = NumberRange.new(-35, 35), RotSpeed = NumberRange.new(-14, 14), LightEmission = 0, LightInfluence = 1, Rate = 0,
		}):Emit(math.max(2, math.floor(5 * mult)))
	end)
	E.rayos(folder, pos, s * 4.2, color, 0.26, 1)
	E.chispas(folder, pos, r, color, 10 + math.min(r, 26))
	if enElAire(pos, s * 2.4) then E.onda(folder, pos, s * 2, color, 0.45) end
	if r >= 12 then E.impacto(pos, 60 + r * 5) end
end

function E.plasma(partA, partB, parent, color, width)
	local bm = Utils.createBeamObject(partA, partB, parent, CFG.TEX.PLASMA, 7, 26)
	bm.Color, bm.LightEmission, bm.Brightness, bm.ZOffset = ColorSequence.new(color), 0.85, 1.7, 0.35
	bm.Transparency = NSQ(0, 1, 0.04, 0, 0.96, 0, 1, 1)
	bm.Width0, bm.Width1, bm.Segments = width, width, 8
	return bm
end

function E.rayo(folder, a, b, dur, color, width, grow)
	local dist = (b - a).Magnitude
	if dist < 3 then return end
	grow = grow or 0.28
	local dir, deep = (b - a).Unit, deepOf(color)
	local pa, pb = punto(folder, a, dur + 0.6), punto(folder, a, dur + 0.6)
	TW(pb, {Position = b}, grow, ES.Cubic, ED.Out)
	local punta = math.clamp(width * 0.35 / dist, 0.01, 0.12)
	local capas = {}
	-- {dibujo, color, ancho, emisión, transparencia, velocidad, largo, z}. El color va en el borde y el blanco dentro: así se lee de día y de noche
	for i, q in ipairs({
		{CFG.TEX.COLUMN, deep, 2.3, 1, 0.6, 2, 60, 0},
		{CFG.TEX.HAZ, deep, 1.5, 0.2, 0, 4.5, width * 4.5, 0.2},
		{CFG.TEX.HAZ, color:Lerp(WHITE, 0.5), 1, 0.55, 0, 7, width * 3.2, 0.45},
		{CFG.TEX.COLUMN, WHITE, 0.72, 1, 0, 6, 40, 0.7},
	}) do
		local bm = Utils.createBeamObject(pa, pb, folder, q[1], q[6], q[7])
		bm.Color, bm.LightEmission, bm.ZOffset, bm.Segments = ColorSequence.new(q[2]), q[4], q[8], 6
		bm.Transparency = NSQ(0, 1, punta, q[5], 1 - punta, q[5], 1, 1)
		bm.Width0, bm.Width1 = 0, 0
		capas[i] = {bm, width * q[3], i * 3.7}
	end
	local t0, conn, suelta = os.clock(), nil, false
	conn = game:GetService("RunService").Heartbeat:Connect(function()
		local el = os.clock() - t0
		if not pa.Parent or el > dur + 0.3 then conn:Disconnect() for _, c in ipairs(capas) do c[1]:Destroy() end return end
		local abre = math.clamp(el / 0.16, 0, 1)
		local hincha = 1 + 0.45 * math.exp(-el * 7) * math.sin(math.min(el * 14, math.pi)) -- sale de golpe, se pasa y se asienta
		local fin = math.clamp((el - (dur - 0.25)) / 0.3, 0, 1)
		if fin > 0 and not suelta then -- el rayo se suelta de las manos y su cola corre hasta el final
			suelta = true
			TW(pa, {Position = a:Lerp(b, 0.96)}, 0.3, ES.Quad, ED.In)
		end
		for _, c in ipairs(capas) do
			local w = c[2] * abre * hincha * (1 - 0.75 * fin) * (1 + 0.07 * math.sin(el * 41 + c[3]) + 0.1 * math.noise(el * 9, c[3]))
			c[1].Width0, c[1].Width1 = w * 0.82, w
		end
	end)
	E.rayos(folder, a + dir * width * 0.3, math.min(width * 2.4, 20), color, 0.22)
	-- el aire revienta en aros al paso del rayo
	local n = math.clamp(math.floor(dist / 34), 1, CFG.LOW_END and 1 or 3)
	for i = 1, n do
		local x = (i - 0.4) / n
		task.delay(grow * (1 - (1 - x) ^ (1 / 3)), function()
			if not folder.Parent then return end
			local ring, faces = Utils.sheet(CFG.TEX.ONDA, a:Lerp(b, x), dir, width * 0.8, color:Lerp(WHITE, 0.55), folder)
			local w = width * (3 + 0.7 * (i % 2))
			TW(ring, {Size = Vector3.new(w, 0.05, w), CFrame = ring.CFrame + dir * width * 1.5}, 0.36, ES.Quart, ED.Out)
			for _, d in ipairs(faces) do -- nace invisible: el primer instante salía como un cuadro blanco
				d.Transparency = 0.985
				task.delay(0.08, function() d.Transparency = 0.35 TW(d, {Transparency = 1}, 0.28, ES.Quad, ED.In) end)
			end
			Debris:AddItem(ring, 0.4)
		end)
	end
end

return E
