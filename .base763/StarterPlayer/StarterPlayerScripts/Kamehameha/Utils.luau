--[[
====================================================
Kamehameha / Utils.lua  (ModuleScript)
====================================================
Helpers genéricos de bajo nivel: crear Parts, tweens,
ColorSequence/NumberSequence, luces, partículas, el
objeto Beam nativo de Roblox y la posición de la mano.
Todo lo que usan Charge/Beam/Impact/VFX sale de acá.
]]

local TweenService = game:GetService("TweenService")
local Workspace     = game:GetService("Workspace")

local CFG = require(script.Parent.Config)

local Utils = {}

Utils.GLOW   = "rbxassetid://99460286821467"  -- resplandor redondo y suave
Utils.FLAMES = "rbxassetid://100742153418449" -- llamas de ki (4 dibujos, 2x2)

Utils.ES = Enum.EasingStyle
Utils.ED = Enum.EasingDirection

-- Ki de otro color: si el personaje (o la carpeta del efecto) tiene el atributo KiColor, devuelve la
-- configuración con los celestes cambiados por ese color. Así el rayo del rival no se confunde con el tuyo.
local tinted = {}
function Utils.kiFor(inst)
	local c = inst and inst:GetAttribute("KiColor")
	if typeof(c) ~= "Color3" then return CFG end
	local key = c:ToHex()
	if not tinted[key] then
		local h, s, v = c:ToHSV()
		tinted[key] = setmetatable({CYAN = c, GLOW = c:Lerp(Color3.new(1, 1, 1), 0.15), BLUE = Color3.fromHSV(h, math.min(1, s * 1.2), v * 0.92), BLUE2 = Color3.fromHSV(h, math.min(1, s * 1.35), v * 0.8)}, {__index = CFG})
	end
	return tinted[key]
end
-- copia el color de ki de uno a otro (del personaje a la carpeta de su efecto)
function Utils.passKi(from, to)
	local c = from and from:GetAttribute("KiColor")
	if c then to:SetAttribute("KiColor", c) end
end

function Utils.newPart(size, color, transp, pos, parent)
	local p = Instance.new("Part")
	p.Size         = size
	p.Color        = color
	p.Transparency = transp or 0
	p.Anchored     = true
	p.CanCollide   = false
	p.CastShadow   = false
	p.Material     = Enum.Material.Neon
	if pos then p.Position = pos end
	p.Parent = parent or Workspace
	return p
end

function Utils.newBall(radius, color, transp, pos, parent)
	local p = Utils.newPart(Vector3.new(radius*2, radius*2, radius*2), color, transp, pos, parent)
	p.Shape = Enum.PartType.Ball
	return p
end

function Utils.TW(obj, props, t, sty, dir)
	local tw = TweenService:Create(obj, TweenInfo.new(t or 0.3, sty or Utils.ES.Quad, dir or Utils.ED.Out), props)
	tw:Play()
	return tw
end

function Utils.CSQ(...)
	local a={...}; local k={}
	for i=1,#a,2 do k[#k+1]=ColorSequenceKeypoint.new(a[i],a[i+1]) end
	return ColorSequence.new(k)
end

function Utils.NSQ(...)
	local a={...}; local k={}
	for i=1,#a,2 do k[#k+1]=NumberSequenceKeypoint.new(a[i],a[i+1]) end
	return NumberSequence.new(k)
end

function Utils.addLight(par, bright, range, col)
	local l = Instance.new("PointLight")
	l.Brightness = bright * (CFG.LIGHT_MULT or 1)
	l.Range      = range * (CFG.LIGHT_RANGE_MULT or 1)
	l.Color      = col or CFG.GLOW
	l.Parent     = par
	return l
end

-- Todo el humo del juego (el dibujado y el borroso de Roblox) sale con el humo animado propio, que recibe la luz del mapa
local SOFT_SMOKE = "rbxasset://textures/particles/smoke_main.dds"
function Utils.softSmoke(e)
	local drawn = game:GetService("ReplicatedStorage"):FindFirstChild("KamehamehaConfig")
	drawn = drawn and require(drawn).TEX
	if not drawn then return end
	local dibujado = e.Texture == drawn.SMOKE
	if not dibujado and (e.Texture ~= SOFT_SMOKE or e.Orientation ~= Enum.ParticleOrientation.FacingCamera or e.LightInfluence < 0.5) then return end
	e.Texture, e.FlipbookLayout, e.FlipbookMode = drawn.HUMO, Enum.ParticleFlipbookLayout.Grid4x4, Enum.ParticleFlipbookMode.OneShot
	e.Rotation = NumberRange.new(-40, 40) -- la luz viene pintada desde arriba
	local tam = {}
	for i, k in ipairs(e.Size.Keypoints) do tam[i] = NumberSequenceKeypoint.new(k.Time, k.Value * 1.35, k.Envelope) end
	e.Size = NumberSequence.new(tam)
	if not dibujado then return end
	e.LightEmission, e.LightInfluence = 0, 1
	local ks = {}
	for _, k in ipairs(e.Transparency.Keypoints) do ks[#ks + 1] = NumberSequenceKeypoint.new(k.Time, 1 - (1 - k.Value) * 0.7) end
	e.Transparency = NumberSequence.new(ks)
end

function Utils.addParticles(par, props)
	local e = Instance.new("ParticleEmitter")
	e.LightEmission  = 1
	e.LightInfluence = 0
	if (not props.Texture or props.Texture == CFG.PARTICLE_SPARK_TEXTURE) and not props.Orientation and (not props.Speed or props.Speed.Max > 0) then -- sin dibujo propio: rayas de luz, no estrellitas
		e.Orientation = Enum.ParticleOrientation.VelocityParallel
		e.Squash = Utils.NSQ(0, -2.4, 1, -1.4)
	end
	for k, v in pairs(props) do e[k] = v end
	if e.Squash.Keypoints[1].Value ~= 0 and (not props.Texture or props.Texture == CFG.PARTICLE_SPARK_TEXTURE) then e.Texture = Utils.GLOW end -- la estrellita estirada parecía una flor: chispa lisa
	Utils.softSmoke(e)
	e.Parent = par
	return e
end

-- Piedra de efectos (modelo facetado; si faltara, un bloque)
function Utils.rock()
	local t = game:GetService("ReplicatedStorage"):FindFirstChild("RocaFX")
	if t then return t:Clone() end
	local p = Instance.new("Part")
	p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = true, false, false, false, false
	return p
end

-- Color del terreno bajo un punto (nil si no hay)
function Utils.groundColor(pos)
	local rp = RaycastParams.new()
	rp.FilterType = Enum.RaycastFilterType.Include
	rp.FilterDescendantsInstances = {workspace.Terrain}
	local hit = workspace:Raycast(pos + Vector3.new(0, 4, 0), Vector3.new(0, -40, 0), rp)
	if hit and hit.Material ~= Enum.Material.Water then return Utils.soil(workspace.Terrain:GetMaterialColor(hit.Material)) end
end

-- Encoge una marca de suelo hasta que quepa: no asoma por bordes, acantilados ni sobre el agua
function Utils.fitRadius(pos, normal, radius, params)
	local ref = math.abs(normal.Y) < 0.99 and Vector3.yAxis or Vector3.xAxis
	local u = normal:Cross(ref).Unit
	local v = normal:Cross(u)
	for _, f in ipairs({1, 0.75, 0.55, 0.38}) do
		local r, ok = radius * f, 0
		for i = 1, 8 do
			local a = i * math.pi / 4
			local p = pos + (u * math.cos(a) + v * math.sin(a)) * r * 0.85
			local h = workspace:Raycast(p + normal * 6, -normal * (8.5 + r * 0.05), params)
			if h and h.Material ~= Enum.Material.Water then ok += 1 end
		end
		if ok >= 7 then return r end
	end
	return radius * 0.25
end

-- Lámina con una textura, tumbada sobre el plano de "normal". Devuelve la lámina y sus dos caras.
function Utils.sheet(tex, pos, normal, size, color, parent, glow)
	local p = Utils.newPart(Vector3.new(size, 0.05, size), color, 1, nil, parent)
	p.CanQuery, p.CanTouch = false, false
	local ref = math.abs(normal.Y) < 0.99 and Vector3.yAxis or Vector3.xAxis
	local right = normal:Cross(ref).Unit
	p.CFrame = CFrame.fromMatrix(pos, right, normal) * CFrame.Angles(0, math.random() * 6.28, 0)
	local g = math.min(glow or 1, 1.25)
	local faces = {}
	for i, face in ipairs({Enum.NormalId.Top, Enum.NormalId.Bottom}) do
		local d = Instance.new("Decal")
		d.Texture, d.Face = tex, face
		if glow and glow > 1 then d.Transparency = 0.5 end -- ondas de aire translúcidas
		d.Color3 = Color3.new(color.R * g, color.G * g, color.B * g)
		d.Parent = p
		faces[i] = d
	end
	return p, faces
end

-- Beam nativo de Roblox entre dos Parts (con Attachments)
function Utils.createBeamObject(partA, partB, parent, textureId, textureSpeed, textureLength, textureMode)
	local attA = Instance.new("Attachment"); attA.Parent = partA
	local attB = Instance.new("Attachment"); attB.Parent = partB

	local beam = Instance.new("Beam")
	beam.Attachment0    = attA
	beam.Attachment1    = attB
	beam.FaceCamera     = true
	beam.LightEmission  = 1
	beam.LightInfluence = 0
	beam.Transparency   = Utils.NSQ(0,0, 0.5,0, 1,0)
	beam.Width0         = CFG.BEAM_RADIUS * 2
	beam.Width1         = CFG.BEAM_RADIUS * 2
	beam.CurveSize0     = 0
	beam.CurveSize1     = 0
	beam.Segments       = 24
	if textureId and textureId ~= "" then
		beam.Texture        = textureId
		beam.TextureSpeed   = textureSpeed or 3
		beam.TextureLength  = textureLength or 10
		beam.TextureMode    = textureMode or Enum.TextureMode.Wrap
	end
	beam.Parent = parent or partA
	return beam, attA, attB
end

-- Llamas de ki que corren hacia el frente de `par` (vida, velocidad y cantidad a gusto)
function Utils.kiFlames(par, color, size, life, speed, rate, spread, z)
	return Utils.addParticles(par, {
		Texture = Utils.FLAMES, FlipbookLayout = Enum.ParticleFlipbookLayout.Grid2x2, FlipbookMode = Enum.ParticleFlipbookMode.Random,
		Rotation = NumberRange.new(-90), Orientation = Enum.ParticleOrientation.VelocityParallel, EmissionDirection = Enum.NormalId.Front,
		Color = ColorSequence.new(color), Size = Utils.NSQ(0, size * 0.6, 0.35, size, 1, size * 0.35), Transparency = Utils.NSQ(0, 0.6, 0.15, 0.15, 0.6, 0.4, 1, 1),
		Lifetime = NumberRange.new(life * 0.6, life), Speed = NumberRange.new(speed * 0.7, speed), SpreadAngle = Vector2.new(spread or 4, spread or 4),
		LightEmission = 0.45, ZOffset = z or 0, Rate = rate,
	})
end

-- Punto de la "mano": en R15 el centro de la mano; en R6 no hay manos, es el extremo del brazo
-- (el centro del brazo queda ~1 stud antes y desfasaba la esfera y el rayo de la animación).
function Utils.handPoint(part)
	if part.Name == "Right Arm" or part.Name == "Left Arm" then
		if part.Parent and part.Parent:FindFirstChild("CuerpoRightArm") then -- la palma del cuerpo con malla
			return part.CFrame * Vector3.new(0, -1.1, -0.45)
		end
		return part.CFrame:PointToWorldSpace(Vector3.new(0, -0.85, 0))
	end
	return part.Position
end

-- Punto medio ENTRE LAS DOS MANOS: ahí vive la esfera de ki (así queda
-- sostenida por ambas manos, sin importar la pose).
function Utils.getHandPos(character)
	local rhand = character:FindFirstChild("RightHand") or character:FindFirstChild("Right Arm")
	local lhand = character:FindFirstChild("LeftHand")  or character:FindFirstChild("Left Arm")
	local root  = character:FindFirstChild("HumanoidRootPart")
	if rhand and lhand and rhand.Parent and lhand.Parent then
		if character:FindFirstChild("CuerpoRightArm") and rhand.Name == "Right Arm" and lhand.Name == "Left Arm" then -- palmas del cuerpo con malla
			return (Utils.handPoint(rhand) + Utils.handPoint(lhand)) * 0.5
		end
		return (Utils.handPoint(rhand) + Utils.handPoint(lhand)) * 0.5
	end
	if rhand and rhand.Parent then return Utils.handPoint(rhand) end
	if root then return root.Position + root.CFrame.LookVector * 2.5 + Vector3.new(0, 0.5, 0) end
	return Vector3.new()
end

-- Color de lo que se levanta al romper el suelo: bajo la hierba hay tierra, no trozos verdes
function Utils.soil(c)
	local h, s, v = c:ToHSV()
	if v > 0.62 then c = Color3.fromHSV(h, math.max(s, 0.12), 0.5) end -- el empedrado es casi blanco y las piedras parecían de papel
	if h > 0.17 and h < 0.5 and s > 0.2 then return Color3.fromRGB(128, 92, 62):Lerp(Color3.new(0, 0, 0), math.clamp(0.5 - v, 0, 0.3)) end
	return c
end

-- Esfera de ki estilo Dragon Ball: núcleo blanco macizo, borde de color y rayos de luz que saltan. Nada gira ni se arremolina.
-- La lleva `part` (que debe ser invisible). Devuelve resize(diametro) y fade(segundos).
function Utils.energyOrb(part, main, plasma, halo)
	local W = Color3.new(1, 1, 1)
	local gui = Instance.new("BillboardGui")
	gui.Name = "EsferaEnergia"
	gui.LightInfluence, gui.Brightness, gui.ClipsDescendants = 0, 2, false
	gui.Size = UDim2.fromScale(1, 1)
	gui.Adornee = part
	local capas = {}
	local function poner(o, scale, z, tr)
		o.AnchorPoint, o.Position, o.Size, o.ZIndex = Vector2.new(0.5, 0.5), UDim2.fromScale(0.5, 0.5), UDim2.fromScale(scale, scale), z
		if o:IsA("ImageLabel") then o.ImageTransparency = tr else o.BackgroundTransparency = tr end
		o.Parent = gui
		capas[#capas + 1] = o
		return o
	end
	local function brillo(color, scale, z, tr)
		local im = Instance.new("ImageLabel")
		im.BackgroundTransparency, im.Image, im.ImageColor3 = 1, "rbxassetid://99460286821467", color
		return poner(im, scale, z, tr)
	end
	local function disco(color, scale, z, tr)
		local f = Instance.new("Frame")
		f.BackgroundColor3, f.BorderSizePixel = color, 0
		local c = Instance.new("UICorner")
		c.CornerRadius, c.Parent = UDim.new(0.5, 0), f
		return poner(f, scale, z, tr)
	end
	brillo(main, halo or 2.2, 0, 0.3)
	-- rayos de luz: cada uno cruza la esfera y se deshace en las dos puntas
	local rayos = {}
	for i = 1, 6 do
		local f = Instance.new("Frame")
		f.BackgroundColor3, f.BorderSizePixel = plasma:Lerp(W, 0.35), 0
		local g = Instance.new("UIGradient")
		g.Rotation = 90
		g.Transparency = Utils.NSQ(0, 1, 0.3, 0.55, 0.5, 0, 0.7, 0.55, 1, 1)
		g.Parent = f
		rayos[i] = poner(f, 1, 1, 0.25)
	end
	-- del color al blanco sin cortes: capas difuminadas sobre un borde nítido, para que tenga volumen de esfera
	disco(main, 0.62, 2, 0.5)
	brillo(plasma, 1.05, 3, 0)
	brillo(plasma:Lerp(W, 0.6), 0.9, 4, 0)
	local nucleo = disco(W, 0.3, 5, 0)
	local centro = brillo(W, 0.8, 6, 0)
	local lleno = brillo(W, 0.95, 7, 0.15) -- segunda capa: rellena el blanco y borra el canto del disco
	local fino = 1 -- en esferas enormes los rayos se afinan
	gui.Parent = part
	local t0, sig = os.clock(), 0
	local conn
	conn = game:GetService("RunService").RenderStepped:Connect(function()
		if not gui.Parent or not part.Parent then conn:Disconnect() return end
		local t = os.clock() - t0
		local k = 1 + 0.05 * math.sin(t * 31) + 0.04 * math.sin(t * 47)
		nucleo.Size, centro.Size, lleno.Size = UDim2.fromScale(0.3 * k, 0.3 * k), UDim2.fromScale(0.8 * k, 0.8 * k), UDim2.fromScale(0.95 * k, 0.95 * k)
		if t > sig then -- los rayos saltan de sitio, como en el anime
			sig = t + 0.06
			for i, f in ipairs(rayos) do
				f.Rotation = i * 30 + math.random(-13, 13)
				f.Size = UDim2.fromScale((0.012 + math.random() * 0.03) * fino, 0.95 + math.random() ^ 2 * 1.3)
			end
		end
	end)
	gui.Destroying:Once(function() conn:Disconnect() end)
	return {
		gui = gui,
		resize = function(d)
			fino = math.clamp(14 / d, 0.3, 1)
			gui.Size = UDim2.fromScale(d / 0.62, d / 0.62) -- UDim2 en escala = studs en un BillboardGui
			gui.StudsOffset = Vector3.new(0, 0, math.min(d * 0.4, 3.5)) -- hacia la cámara: lo que está dentro no asoma
		end,
		fade = function(s)
			for _, o in ipairs(capas) do Utils.TW(o, o:IsA("ImageLabel") and {ImageTransparency = 1} or {BackgroundTransparency = 1}, s) end
		end,
	}
end

return Utils
