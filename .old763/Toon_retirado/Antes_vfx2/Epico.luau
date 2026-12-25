--[[
Kamehameha / Epico.lua  (ModuleScript)
Los efectos HD que comparten todos los ataques (solo presenta). Dibujos propios en KamehamehaConfig.TEX:

  Epico.explosion(folder, pos, r, color)            bola de energía que estalla, rayos de luz, onda, humo y fragmentos
  Epico.rayos(folder, pos, size, color, life, n)    destello de rayos de luz
  Epico.onda(folder, pos, r, color, life)           onda de choque redonda, de cara a la cámara
  Epico.plasma(partA, partB, parent, color, width)  -> Beam   energía que corre por un rayo
  Epico.rayo(folder, a, b, dur, color, width, grow) plasma, estallidos de aire a lo largo del rayo y destello en las manos
  Epico.impacto(pos, range)                         fotograma de impacto: un instante en alto contraste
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
	cc.Saturation, cc.Contrast, cc.Brightness = -0.85, 0.55, -0.04
	cc.Parent = Lighting
	task.delay(0.06, TW, cc, {Saturation = 0, Contrast = 0, Brightness = 0}, 0.2)
	Debris:AddItem(cc, 0.35)
end

-- trozos de energía que salen disparados en arco y dejan estela
local function fragmentos(folder, pos, r, color, n)
	for _ = 1, n do
		local s = r * (0.03 + math.random() * 0.03) + 0.12
		local p = Utils.newPart(Vector3.one * s, color:Lerp(WHITE, 0.6), 0, pos, folder)
		p.CanQuery, p.CanTouch, p.Anchored, p.Massless = false, false, false, true
		local a0, a1 = Instance.new("Attachment"), Instance.new("Attachment")
		a0.Position, a1.Position = Vector3.new(0, s * 0.7, 0), Vector3.new(0, -s * 0.7, 0)
		a0.Parent, a1.Parent = p, p
		local t = Instance.new("Trail")
		t.Attachment0, t.Attachment1, t.FaceCamera, t.Lifetime, t.MinLength = a0, a1, true, 0.42, 0.2
		t.Color, t.LightEmission, t.LightInfluence, t.Brightness = ColorSequence.new(WHITE, color), 1, 0, 1.5
		t.Transparency, t.WidthScale = NSQ(0, 0, 0.5, 0.35, 1, 1), NSQ(0, 1, 1, 0)
		t.Parent = p
		local a, up = math.random() * math.pi * 2, 0.35 + math.random() * 0.9
		p.AssemblyLinearVelocity = Vector3.new(math.cos(a), up, math.sin(a)).Unit * (30 + r * (2 + math.random() * 1.8))
		TW(p, {Size = Vector3.one * 0.05}, 1.1, ES.Quad, ED.In)
		Debris:AddItem(p, 1.15)
	end
end

function E.explosion(folder, pos, r, color)
	local cam = workspace.CurrentCamera
	local lejos = cam and (cam.CFrame.Position - pos).Magnitude or 1e3
	local cabe = math.clamp(lejos / (r * 2.4), 0.3, 1) -- de cerca no tapa la pantalla
	local s, deep = r * cabe, deepOf(color)
	local p = punto(folder, pos + Vector3.new(0, s * 0.45, 0), 2.6) -- algo por encima del suelo: así no se corta en línea recta
	p.Size = Vector3.one * s * 0.7
	-- la bola de energía que hierve y se deshace
	local brasa = brasaDe(color)
	Utils.addParticles(p, { -- corazón al blanco, más pequeño y por delante
		Texture = CFG.TEX.BOOM, FlipbookLayout = Enum.ParticleFlipbookLayout.Grid4x4, FlipbookMode = Enum.ParticleFlipbookMode.OneShot,
		Color = CSQ(0, WHITE, 0.35, color:Lerp(WHITE, 0.7), 1, deep), Size = NSQ(0, s * 0.8, 0.25, s * 1.5, 1, s * 1.9), Transparency = NSQ(0, 0, 0.5, 0.15, 1, 1),
		Lifetime = NumberRange.new(0.4, 0.7), Speed = NumberRange.new(s * 0.2, s * 0.8), Drag = 3.5, SpreadAngle = Vector2.new(180, 180), Shape = Enum.ParticleEmitterShape.Sphere,
		Rotation = NumberRange.new(0, 360), LightEmission = 0.35, ZOffset = s * 0.9, Rate = 0,
	}):Emit(math.max(2, math.floor(4 * mult)))
	Utils.addParticles(p, {
		Texture = CFG.TEX.BOOM, FlipbookLayout = Enum.ParticleFlipbookLayout.Grid4x4, FlipbookMode = Enum.ParticleFlipbookMode.OneShot,
		Color = CSQ(0, WHITE, 0.14, color:Lerp(WHITE, 0.5), 0.34, deep:Lerp(WHITE, 0.15), 0.6, brasa:Lerp(WHITE, 0.12), 1, brasa:Lerp(Color3.fromRGB(120, 114, 110), 0.5)), Size = NSQ(0, s * 1.1, 0.2, s * 2.2, 1, s * 2.7), Transparency = NSQ(0, 0, 0.35, 0.12, 0.6, 0.45, 0.85, 1, 1, 1),
		Lifetime = NumberRange.new(0.65, 1.15), Speed = NumberRange.new(s * 0.5, s * 1.5), Drag = 3.5, SpreadAngle = Vector2.new(180, 180), Shape = Enum.ParticleEmitterShape.Sphere,
		Rotation = NumberRange.new(0, 360), RotSpeed = NumberRange.new(-25, 25), LightEmission = 0.05, Brightness = 1, ZOffset = s * 0.7, Rate = 0,
	}):Emit(math.max(4, math.floor(9 * mult)))
	-- humo que sale de dentro y sube
	Utils.addParticles(p, {
		Texture = CFG.TEX.HUMO, FlipbookLayout = Enum.ParticleFlipbookLayout.Grid4x4, FlipbookMode = Enum.ParticleFlipbookMode.OneShot,
		Color = CSQ(0, deep:Lerp(WHITE, 0.3), 0.18, Color3.fromRGB(196, 190, 184), 1, Color3.fromRGB(120, 114, 110)), Size = NSQ(0, s * 0.8, 0.3, s * 1.8, 1, s * 2.8), Transparency = NSQ(0, 1, 0.12, 0.35, 0.6, 0.5, 1, 1),
		Lifetime = NumberRange.new(1.4, 2.4), Speed = NumberRange.new(s * 0.5, s * 1.3), Drag = 2.4, Acceleration = Vector3.new(0, s * 0.28, 0), SpreadAngle = Vector2.new(180, 180), Shape = Enum.ParticleEmitterShape.Sphere,
		Rotation = NumberRange.new(-35, 35), RotSpeed = NumberRange.new(-14, 14), LightEmission = 0, LightInfluence = 0.85, ZOffset = s * 0.5, Rate = 0,
	}):Emit(math.max(2, math.floor(7 * mult)))
	E.rayos(folder, pos, s * 5, color, 0.34, 2)
	E.onda(folder, pos, s * 2.3, color, 0.5)
	if r >= 6 then
		fragmentos(folder, pos, r, deep, math.floor((5 + math.min(r * 0.25, 9)) * mult))
		task.delay(0.13, function() -- segundo latido: la onda grande sale después del estallido
			if folder.Parent then E.onda(folder, pos, s * 3.6, WHITE, 0.6) end
		end)
	end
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
	local pa, pb = punto(folder, a, dur + 0.1), punto(folder, a, dur + 0.1)
	TW(pb, {Position = b}, grow, ES.Cubic, ED.Out)
	for i, q in ipairs({{deep, 2, 5.5, 34}, {color:Lerp(WHITE, 0.65), 1.15, 9, 22}}) do -- la capa clara corre más que la de color
		local bm = E.plasma(pa, pb, folder, q[1], width * 0.3)
		bm.TextureSpeed, bm.TextureLength, bm.ZOffset = q[3], q[4], 0.2 + i * 0.25
		TW(bm, {Width0 = width * q[2] * 0.8, Width1 = width * q[2]}, grow, ES.Back, ED.Out)
		task.delay(math.max(dur - 0.35, grow), TW, bm, {Width0 = 0, Width1 = 0}, 0.3, ES.Quad, ED.In)
	end
	E.rayos(folder, a + dir * width * 0.3, math.min(width * 2.8, 24), color, 0.28)
	-- el aire revienta en aros al paso del rayo
	local n = math.clamp(math.floor(dist / 26), 1, CFG.LOW_END and 2 or 5)
	for i = 1, n do
		local x = (i - 0.4) / n
		task.delay(grow * (1 - (1 - x) ^ (1 / 3)), function()
			if not folder.Parent then return end
			local ring, faces = Utils.sheet(CFG.TEX.ONDA, a:Lerp(b, x), dir, width * 0.8, color:Lerp(WHITE, 0.55), folder)
			local w = width * (3.6 + 0.8 * (i % 2))
			TW(ring, {Size = Vector3.new(w, 0.05, w), CFrame = ring.CFrame + dir * width * 1.5}, 0.42, ES.Quart, ED.Out)
			for _, d in ipairs(faces) do -- nace invisible: el primer instante salía como un cuadro blanco
				d.Transparency = 1
				task.delay(0.05, function() d.Transparency = 0.2 TW(d, {Transparency = 1}, 0.37, ES.Quad, ED.In) end)
			end
			Debris:AddItem(ring, 0.45)
		end)
	end
end

return E
