--[[
GranMonoCliente (LocalScript)
Lo que se ve y se oye del Ozaru (ServerScriptService.GranMono decide lo demás):
postura en cada fotograma según el atributo "Accion", cola, avisos rojos en el suelo,
polvo y temblor, rugidos, barra de vida y carteles.
]]
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TS = game:GetService("TweenService")
local Debris = game:GetService("Debris")
local player = Players.LocalPlayer
local kame = script.Parent:WaitForChild("Kamehameha")
local Extras = require(kame:WaitForChild("Extras"))
local VFX = require(kame:WaitForChild("VFX"))
local Camera = require(kame:WaitForChild("Camera"))
local aviso = RS:WaitForChild("KamehamehaRemotes"):WaitForChild("JefeAviso", 60)
if not aviso then return end

local INK, CREAM, RED = Color3.fromRGB(35, 20, 20), Color3.fromRGB(255, 243, 214), Color3.fromRGB(235, 48, 38)
local TITLE = Font.new("rbxasset://fonts/families/Oswald.json", Enum.FontWeight.Bold)
local BODY = Font.new("rbxasset://fonts/families/TitilliumWeb.json", Enum.FontWeight.Bold)
local ROAR, GROWL, THUD = 9113987603, 9113980644, 9113169432

local function make(class, props, parent)
	local o = Instance.new(class)
	for k, v in pairs(props) do o[k] = v end
	o.Parent = parent
	return o
end
local function tween(o, t, goal, style, dir)
	local tw = TS:Create(o, TweenInfo.new(t, style or Enum.EasingStyle.Quad, dir or Enum.EasingDirection.Out), goal)
	tw:Play()
	return tw
end
local function sound(id, pos, volume, speed, far)
	local at = make("Attachment", {WorldPosition = pos}, workspace.Terrain)
	local s = make("Sound", {SoundId = "rbxassetid://" .. id, Volume = volume, PlaybackSpeed = speed or 1, RollOffMinDistance = 40, RollOffMaxDistance = far or 420}, at)
	s:Play()
	Debris:AddItem(at, 8)
end

-- ═════ Interfaz: barra de vida arriba y cartel ═════
local gui = make("ScreenGui", {Name = "Jefe", ResetOnSpawn = false, DisplayOrder = 6, IgnoreGuiInset = true, ZIndexBehavior = Enum.ZIndexBehavior.Sibling}, player:WaitForChild("PlayerGui"))
local bar = make("Frame", {AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 10), Size = UDim2.fromOffset(500, 66), BackgroundTransparency = 1, Visible = false}, gui)
local barScale = make("UIScale", {}, bar)
local title = make("TextLabel", {Size = UDim2.new(1, 0, 0, 34), BackgroundTransparency = 1, FontFace = TITLE, TextSize = 34, TextColor3 = CREAM, Text = "OZARU"}, bar)
make("UIStroke", {Color = INK, Thickness = 1.8}, title)
local back = make("Frame", {Position = UDim2.fromOffset(0, 38), Size = UDim2.new(1, 0, 0, 24), BackgroundColor3 = INK, BorderSizePixel = 0}, bar)
make("UICorner", {CornerRadius = UDim.new()}, back)
make("UIStroke", {Color = INK, Thickness = 1.8}, back)
local lost = make("Frame", {Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.fromRGB(255, 226, 150), BorderSizePixel = 0}, back)
make("UICorner", {CornerRadius = UDim.new()}, lost)
local fill = make("Frame", {Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.new(1, 1, 1), BorderSizePixel = 0, ZIndex = 2}, back)
make("UICorner", {CornerRadius = UDim.new()}, fill)
make("UIGradient", {Rotation = 90, Color = ColorSequence.new(Color3.fromRGB(196, 40, 28))}, fill)

local function screenScale()
	local v = workspace.CurrentCamera.ViewportSize
	return math.clamp(math.min(v.X / 1100, v.Y / 620), 0.55, 1)
end
local function banner(big, small, color)
	local old = gui:FindFirstChild("Cartel")
	if old then old:Destroy() end
	local box = make("CanvasGroup", {Name = "Cartel", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, workspace.CurrentCamera.ViewportSize.Y < 500 and 0.42 or 0.3), Size = UDim2.fromOffset(1000, 130), BackgroundTransparency = 1, GroupTransparency = 1}, gui)
	local sc = make("UIScale", {Scale = 1.5 * screenScale()}, box)
	local a = make("TextLabel", {Size = UDim2.new(1, 0, 0, 78), BackgroundTransparency = 1, FontFace = TITLE, TextSize = 68, TextColor3 = color, Text = big}, box)
	make("UIStroke", {Color = INK, Thickness = 2.7}, a)
	local b = make("TextLabel", {Position = UDim2.fromOffset(0, 80), Size = UDim2.new(1, 0, 0, 36), BackgroundTransparency = 1, FontFace = BODY, TextSize = 26, TextColor3 = CREAM, Text = small}, box)
	make("UIStroke", {Color = INK, Thickness = 1.35}, b)
	tween(box, 0.2, {GroupTransparency = 0})
	tween(sc, 0.35, {Scale = screenScale()}, Enum.EasingStyle.Back)
	task.delay(4.2, function()
		if not box.Parent then return end
		tween(box, 0.5, {GroupTransparency = 1})
		Debris:AddItem(box, 0.6)
	end)
end
aviso.OnClientEvent:Connect(function(what)
	if what == "aparece" then banner("¡EL OZARU HA DESPERTADO!", "Está en el desierto. Derrótalo antes de que amanezca.", Color3.fromRGB(255, 92, 60))
	elseif what == "cae" then
		task.wait(3.4) -- antes sale el cartel de subir de nivel
		banner("¡EL OZARU HA CAÍDO!", "La experiencia se reparte entre quienes pelearon.", Color3.fromRGB(255, 208, 60))
	elseif what == "vase" then banner("AMANECE", "El Ozaru se ha marchado. Volverá con la luna llena.", Color3.fromRGB(255, 208, 60)) end
end)

-- durante un choque de poderes manda su propia barra: la del jefe se aparta
local clashUntil = 0
local remotes = aviso.Parent
remotes:WaitForChild("ClashStart").OnClientEvent:Connect(function(a, b)
	if a == player.Character or b == player.Character then clashUntil = os.clock() + 15 end
end)
remotes:WaitForChild("ClashEnd").OnClientEvent:Connect(function() clashUntil = math.min(clashUntil, os.clock() + 1.2) end)

-- ═════ Efectos ═════
local function fxFolder(life)
	local f = make("Folder", {Name = "MonoFX"}, workspace)
	Debris:AddItem(f, life or 6)
	return f
end
local function slam(pos, R, power)
	local f = fxFolder(7)
	Extras.groundCracks(f, pos, R * 2, 0, Color3.fromRGB(255, 140, 60))
	Extras.dustRing(f, pos, R)
	Extras.debris(f, pos, math.floor(14 * power), 40 + 25 * power)
	-- si te cae encima, menos humo: no debe taparte la vista
	local near = math.clamp((R * 2.2 - (workspace.CurrentCamera.CFrame.Position - pos).Magnitude) / R, 0, 1)
	if near < 0.9 then Extras.smokeCloud(f, pos, R * 0.32 * (1 - 0.75 * near), Color3.fromRGB(196, 150, 110)) end
	VFX.spawnExpandingRing(f, pos + Vector3.new(0, 0.6, 0), Vector3.yAxis, 0, R * 1.3, 0.5, Color3.fromRGB(255, 226, 190))
	VFX.spawnExpandingRing(f, pos + Vector3.new(0, 0.6, 0), Vector3.yAxis, 0.08, R * 1.7, 0.7, Color3.fromRGB(255, 160, 90))
	Camera.ImpactShake(pos, 1.4 * power, 220)
	sound(THUD, pos, 1.1, 0.75 + math.random() * 0.1)
end
-- Círculo rojo en el suelo: se llena justo cuando llega el golpe
local function warn(pos, R, seconds)
	local f = fxFolder(seconds + 0.4)
	local function disc(r, y, tr)
		return make("Part", {Shape = Enum.PartType.Cylinder, Material = Enum.Material.Neon, Color = RED, Transparency = tr, Anchored = true, CanCollide = false, CanQuery = false, CanTouch = false, CastShadow = false,
			Size = Vector3.new(0.12, r * 2, r * 2), CFrame = CFrame.new(pos + Vector3.new(0, y, 0)) * CFrame.Angles(0, 0, math.pi / 2)}, f)
	end
	local base, inner = disc(R, 0.25, 0.86), disc(1, 0.4, 0.62)
	tween(inner, seconds, {Size = Vector3.new(0.12, R * 2, R * 2)}, Enum.EasingStyle.Linear)
	task.delay(seconds, function() tween(base, 0.2, {Transparency = 1}) tween(inner, 0.2, {Transparency = 1}) end)
end
local function roar(rig, long)
	local mouth = rig.m:FindFirstChild("LeftHand")
	local pos = mouth and mouth.Position or rig.root.Position
	sound(long and ROAR or GROWL, pos, long and 1.6 or 1.1, long and 0.78 or 0.7, 520)
	local f = fxFolder(3)
	local dir = rig.smooth.LookVector
	for i = 0, long and 5 or 2 do
		task.delay(i * 0.16, function()
			if f.Parent then VFX.spawnTravelingRing(f, pos, pos + dir * 46, dir, 0, 0.5, Color3.fromRGB(255, 236, 214)) end
		end)
	end
	if long then Camera.ImpactShake(pos, 1.1, 260) task.delay(0.5, Camera.ImpactShake, pos, 0.9, 260) end
end

-- ═════ Posturas ═════
-- cada una rellena ángulos (radianes) y desplazamientos según el tiempo t de la acción
local function ramp(t, a, b) -- 0 antes de a, 1 después de b, suave
	local k = math.clamp((t - a) / (b - a), 0, 1)
	return k * k * (3 - 2 * k)
end
-- lean: tronco (negativo = hacia delante); a: brazo hacia delante y arriba; o: brazo hacia fuera; e: codo; leg: pierna adelante; f: pie en el aire;
-- abre: pies separados; jaw: boca (0 a 1); down: cuánto se agacha (los pies siguen plantados); cola: la levanta
local POSE = {}
function POSE.quieto(t, p)
	local s = math.sin(t * 1.7)
	p.lean, p.aL, p.aR, p.oL, p.oR, p.down, p.head = -0.14 + s * 0.03, 0.14 + s * 0.05, 0.14 - s * 0.05, 0.16, 0.16, 1.1 + s * 0.25, 0.08
	p.eL, p.eR, p.jaw = 0.5 + s * 0.05, 0.5 - s * 0.05, 0.12 + 0.05 * s
end
function POSE.anda(t, p, rig)
	local w = rig.walk
	local a, b = math.sin(w), math.cos(w)
	p.legL, p.legR, p.fL, p.fR = a * 0.45, -a * 0.45, math.max(0, b) * 2.6, math.max(0, -b) * 2.6
	p.aL, p.aR, p.eL, p.eR = -a * 0.5 + 0.2, a * 0.5 + 0.2, 0.6 - a * 0.25, 0.6 + a * 0.25
	p.lean, p.twist, p.roll, p.head = -0.26, a * 0.14, -b * 0.07, 0.12
	p.down = 1.3 + math.abs(a) * 0.9
	p.oL, p.oR, p.jaw = 0.2, 0.2, 0.15
end
function POSE.rugido(t, p) -- puños en alto y boca al cielo, como en la luna llena
	local coge = ramp(t, 0, 0.22) - ramp(t, 0.22, 0.5) -- coge aire encogiéndose
	local up = ramp(t, 0.18, 0.55) - ramp(t, 1.55, 1.9)
	local tiembla = math.sin(t * 34) * 0.04 * up
	p.lean, p.head = 0.24 * up - 0.4 * coge, 0.62 * up - 0.2 * coge
	p.aL, p.aR, p.oL, p.oR = 1.5 * up + 0.3 * coge + tiembla, 1.5 * up + 0.3 * coge - tiembla, 0.14 + 1.3 * up, 0.14 + 1.3 * up
	p.eL, p.eR = 0.4 + 1.35 * up + 0.8 * coge, 0.4 + 1.35 * up + 0.8 * coge
	p.jaw, p.abre, p.down, p.cola = up, 1.6 * up, 2.2 * up + 2.5 * coge, up
	p.shake = up * 0.3
	if t > 1.7 then -- se golpea el pecho
		local k = ramp(t, 1.7, 2) - ramp(t, 3.1, 3.4)
		local b = math.sin(t * 17)
		p.aL, p.aR = (0.95 + 0.35 * b) * k, (0.95 - 0.35 * b) * k
		p.oL, p.oR, p.eL, p.eR = 0.14 + 0.25 * k, 0.14 + 0.25 * k, 0.4 + (1.55 + 0.3 * b) * k, 0.4 + (1.55 - 0.3 * b) * k
		p.head, p.jaw, p.lean, p.twist = 0.25 * k, 0.6 * k, 0.08 * k, 0.08 * b * k
		p.abre, p.down = 1.6 * k, 1.4 * k
	end
end
function POSE.entrada(t, p)
	if t < 1.1 then
		p.lift = 170 * (1 - t / 1.1)
		p.aL, p.aR, p.oL, p.oR, p.legL, p.legR, p.fL, p.fR = 2.4, 2.4, 0.5, 0.5, 0.5, -0.3, 4, 2
		p.eL, p.eR, p.jaw, p.cola = 0.9, 0.9, 0.7, 1
	else
		local k = 1 - ramp(t, 1.15, 1.75)
		p.down, p.lean, p.aL, p.aR, p.abre = 6.5 * k, -0.7 * k, 0.8 * k, 0.8 * k, 2 * k
		p.eL, p.eR = 0.4, 0.4
		if t > 1.6 then POSE.rugido(t - 1.6, p) end
	end
end
POSE.furia = POSE.rugido
function POSE.pisoton(t, p)
	local up, hit, out = ramp(t, 0, 0.7), ramp(t, 0.86, 1.0), 1 - ramp(t, 1.35, 1.9)
	p.aL = (2.9 * up - 1.75 * hit) * out
	p.aR = p.aL
	p.eL = 0.4 + (0.75 * up - 0.95 * hit) * out
	p.eR = p.eL
	p.lean = (0.3 * up - 1.15 * hit) * out
	p.down = (1.5 * up + 4 * hit) * out
	p.head = (0.25 * up + 0.2 * hit) * out
	p.legL, p.abre, p.jaw = 0.25 * hit * out, 1.4 * up * out, (0.9 * up - 0.5 * hit) * out
end
function POSE.golpe(t, p)
	local back, hit, out = ramp(t, 0, 0.5), ramp(t, 0.55, 0.72), 1 - ramp(t, 1.0, 1.4)
	p.aR = (-0.7 * back + 2.2 * hit) * out
	p.oR = (0.9 * back - 1.1 * hit) * out + 0.14
	p.eR = 0.4 + (1.3 * back - 1.55 * hit) * out
	p.aL = (0.6 * back - 1.0 * hit) * out
	p.oL, p.eL = 0.14 + 0.3 * back * out, 0.4 + 0.9 * back * out
	p.twist = (-0.6 * back + 1.25 * hit) * out
	p.lean = (-0.1 * back - 0.45 * hit) * out
	p.down = (1 + 1.6 * hit) * out
	p.legL, p.legR, p.jaw = 0.4 * hit * out, -0.3 * hit * out, 0.7 * hit * out
end
function POSE.salto(t, p)
	if t < 0.7 then
		local k = ramp(t, 0, 0.5)
		p.down, p.lean, p.aL, p.aR, p.eL, p.eR = 6.5 * k, -0.5 * k, -0.9 * k, -0.9 * k, 0.5, 0.5
	elseif t < 1.8 then
		local k = ramp(t, 0.7, 1.0)
		p.aL, p.aR, p.oL, p.oR, p.eL, p.eR = 2.7 * k, 2.7 * k, 0.4, 0.4, 0.8, 0.8
		p.legL, p.legR, p.fL, p.fR, p.lean, p.jaw, p.cola = 0.6 * k, -0.1 * k, 5 * k, 3 * k, 0.1, 0.8 * k, k
	else
		local k = 1 - ramp(t, 2.0, 2.8)
		p.down, p.lean, p.aL, p.aR, p.abre, p.jaw = 6.5 * k, -0.8 * k, 0.9 * k, 0.9 * k, 2 * k, 0.4 * k
		p.eL, p.eR = 0.4, 0.4
	end
end
function POSE.boca(t, p) -- junta el ki en la boca
	local k = ramp(t, 0, 0.6)
	p.lean, p.head, p.aL, p.aR, p.oL, p.oR = 0.2 * k, 0.1 * k, -0.45 * k, -0.45 * k, 0.7 * k, 0.7 * k
	p.eL, p.eR, p.jaw, p.abre, p.down, p.cola = 0.4 + 0.9 * k, 0.4 + 0.9 * k, 0.85 * k, 1.8 * k, 2 * k, k
	p.shake = 0.12 * k * math.min(t / 2, 1)
end
function POSE.rayo(t, p)
	local k = ramp(t, 0, 0.12)
	p.lean, p.head, p.aL, p.aR, p.oL, p.oR, p.down = -0.32 * k, 0.12 * k, -0.7 * k, -0.7 * k, 0.75 * k, 0.75 * k, 3 * k
	p.eL, p.eR, p.jaw, p.abre, p.cola = 1.1, 1.1, 1, 2, 1
	p.shake = 0.22
end
function POSE.caer(t, p)
	local stagger, fall = ramp(t, 0, 0.6), ramp(t, 0.8, 1.7)
	p.head, p.aL, p.aR, p.oL, p.oR = 0.4 * stagger, 0.5 + 0.8 * fall, 0.5 + 0.8 * fall, 0.4 + 0.7 * fall, 0.4 + 0.7 * fall
	p.lean, p.jaw, p.eL, p.eR = 0.15 * stagger, 0.8 * stagger - 0.4 * fall, 0.8 - 0.4 * fall, 0.8 - 0.4 * fall
	p.legL, p.fL, p.down = 0.3 * fall, 3 * fall, 1.5 * stagger * (1 - fall)
	p.fall = math.clamp((t - 0.8) / 0.9, 0, 1) ^ 2 * 1.45
end
function POSE.irse(t, p)
	if t < 0.7 then
		local k = ramp(t, 0, 0.5)
		p.down, p.lean, p.aL, p.aR = 6.5 * k, -0.5 * k, -0.9 * k, -0.9 * k
	else
		p.lift = 260 * ((t - 0.7) / 1.7)
		p.aL, p.aR, p.lean, p.legL, p.fL = -0.4, -0.4, 0.05, 0.3, 3
	end
end

-- ═════ Sucesos que ocurren una vez en cada acción: {segundo, función} ═════
local function eachPart(r, fn)
	for _, d in ipairs(r.m:GetDescendants()) do if d:IsA("BasePart") and d.Transparency < 1 then fn(d) end end
end
local EVENTS = {
	entrada = {{1.1, function(r) slam(r.feet, 34, 1.7) end}, {1.7, function(r) roar(r, true) end}},
	furia = {{0.1, function(r) roar(r, true) end}},
	pisoton = {{0, function(r) warn(r.pos, 27, 1.0) roar(r, false) end}, {1.0, function(r) slam(r.pos, 27, 1.2) end}},
	golpe = {{0, function(r) warn(r.pos, 15, 0.7) end}, {0.7, function(r) slam(r.pos, 13, 0.7) end}},
	salto = {{0, function(r) warn(r.pos, 29, 1.8) roar(r, false) end}, {0.7, function(r) slam(r.feet, 14, 0.6) end}, {1.8, function(r) slam(r.pos, 29, 1.5) end}},
	boca = {{0.1, function(r) roar(r, false) end}},
	caer = {{0.05, function(r) roar(r, true) end}, {1.7, function(r) slam(r.feet - r.smooth.LookVector * 14, 30, 1.6) end},
		{3.6, function(r)
			eachPart(r, function(d)
				if d.Name == "Cuerpo" then
					make("ParticleEmitter", {Texture = "rbxasset://textures/particles/sparkles_main.dds", Color = ColorSequence.new(Color3.fromRGB(255, 220, 120), Color3.fromRGB(190, 130, 255)), LightEmission = 1, LightInfluence = 0,
						Size = NumberSequence.new(1.6, 0), Lifetime = NumberRange.new(0.9, 1.7), Speed = NumberRange.new(4, 14), SpreadAngle = Vector2.new(180, 180), Acceleration = Vector3.new(0, 14, 0), Rate = 170,
						Shape = Enum.ParticleEmitterShape.Box, ShapeStyle = Enum.ParticleEmitterShapeStyle.Volume}, d)
				end
				tween(d, 1.6, {Transparency = 1})
			end)
		end}},
	irse = {{0.7, function(r) slam(r.feet, 24, 1.1) end}, {1.2, function(r) eachPart(r, function(d) tween(d, 1, {Transparency = 1}) end) end}},
}
local LENGTH = {pisoton = 1.9, golpe = 1.4, salto = 2.8, entrada = 5.1, furia = 3.5} -- después, postura de reposo

-- ═════ El mono en pantalla ═════
local FIELDS = {"lean", "twist", "roll", "head", "aL", "aR", "oL", "oR", "legL", "legR", "down", "eL", "eR", "fL", "fR", "abre", "jaw", "cola"}
local FROM_ROOT, FROM_TORSO = {"Cadera", "MusloIzq", "MusloDer"}, {"Cuello", "HombroIzq", "HombroDer"}
-- El cuerpo que se ve (modelo "Ozaru") son mallas con huesos sueltos: aquí se calcula dónde va cada hueso, en el espacio de la raíz.
-- Las piezas viejas siguen ahí, invisibles, para recibir los golpes. Cada modelo trae sus medidas en atributos:
-- R_<hueso> (articulación en reposo, con los pies en y = 0), Paso (tramo de cola), BrazoReposo, BocaCierra y BocaAbre
local OFF = Vector3.new(0, -30.2, 6.2)
local HUESOS = {"Cadera", "Pecho", "Cabeza", "Mandibula", "C0"}
for _, n in ipairs({"Hombro", "Codo", "Mano", "Muslo", "Rodilla", "Pie"}) do table.insert(HUESOS, n .. "D") table.insert(HUESOS, n .. "I") end
local NCOLA = 10
local ANG = CFrame.Angles
local GIRO = ANG(0, math.pi, 0) -- las mallas importadas miran hacia atrás
local VUELTA = GIRO:Inverse()
local SIGUE = {{"Cadera", "Pecho"}, {"Cuello", "Cabeza", "Cadera"}, {"HombroIzq", "HombroI", "Cadera"}, {"HombroDer", "HombroD", "Cadera"}, {"MusloIzq", "MusloI"}, {"MusloDer", "MusloD"}} -- pieza invisible: hueso al que sigue y articulación madre
local function marcoHueso(dir, polo) -- base con -Y a lo largo del hueso y -Z hacia donde dobla
	local z = -(polo - dir * polo:Dot(dir)).Unit
	return CFrame.fromMatrix(Vector3.zero, (-dir):Cross(z), -dir, z)
end
local rig
local function attach(m)
	local root, torso, hum, vis = m:WaitForChild("HumanoidRootPart", 20), m:WaitForChild("Torso", 20), m:WaitForChild("Humanoid", 20), m:WaitForChild("Ozaru", 20)
	if not (root and torso and hum and vis) then return end
	local J, reposo, R = {}, {}, {}
	for _, n in ipairs(HUESOS) do
		local p = vis:GetAttribute("R_" .. n)
		if not p then print("GranMonoCliente: al Ozaru le falta la medida R_" .. n) return end
		R[n] = p + OFF
	end
	local paso = vis:GetAttribute("Paso") or 3
	for _, n in ipairs(FROM_ROOT) do J[n] = root:WaitForChild(n, 10) if not J[n] then return end end
	for _, n in ipairs(FROM_TORSO) do J[n] = torso:WaitForChild(n, 10) if not J[n] then return end end
	for _, s in ipairs(SIGUE) do
		local j = J[s[1] ]
		reposo[s[1] ] = (s[3] and reposo[s[3] ] or CFrame.identity) * j.C0 * j.C1:Inverse()
	end
	local r = {R = R, paso = paso, brazo = vis:GetAttribute("BrazoReposo") or 0.35, cierra = vis:GetAttribute("BocaCierra") or 0, abre = vis:GetAttribute("BocaAbre") or 0.9, m = m, vis = vis, root = root, hum = hum, J = J, reposo = reposo, B = {}, bones = {}, smooth = root.CFrame, feet = root.Position, walk = 0, pose = {}, action = "", t0 = 0, done = 0, shown = 1, legs = m:GetAttribute("Pies") or 30}
	for _, k in ipairs(FIELDS) do r.pose[k] = 0 end
	local function hueso(b)
		if not b:IsA("Bone") or b.Name == "Raiz" then return end
		local n = tonumber(b.Name:match("^C(%d+)$"))
		local p = n and R.C0 + Vector3.new(0, 0, n * paso) or R[b.Name]
		if p then table.insert(r.bones, {b, b.Name, VUELTA * CFrame.new(-p)}) end
	end
	for _, b in ipairs(vis:GetDescendants()) do hueso(b) end
	vis.DescendantAdded:Connect(hueso)
	rig = r
end
-- mueve los huesos. W = dónde está el cuerpo entero respecto a la raíz, sin contar lo agachado
local function posar(r, p, W, now)
	local B, REPOSO = r.B, r.R
	local body = W * CFrame.new(0, -p.down, 0)
	B.Cadera = body * CFrame.new(REPOSO.Cadera) * ANG(p.lean * 0.45, p.twist * 0.4, p.roll)
	B.Pecho = B.Cadera * CFrame.new(REPOSO.Pecho - REPOSO.Cadera) * ANG(p.lean * 0.55 + math.sin(now * 1.7) * 0.012, p.twist * 0.6, 0)
	B.Cabeza = B.Pecho * CFrame.new(REPOSO.Cabeza - REPOSO.Pecho) * ANG(p.head - p.lean * 0.6, -p.twist * 0.6, 0)
	B.Mandibula = B.Cabeza * CFrame.new(REPOSO.Mandibula - REPOSO.Cabeza) * ANG(r.cierra - r.abre * p.jaw, 0, 0)
	for _, k in ipairs({"D", "I"}) do
		local s, R = k == "D" and 1 or -1, k == "D" and "R" or "L"
		local hombro, codo, mano = REPOSO["Hombro" .. k], REPOSO["Codo" .. k], REPOSO["Mano" .. k]
		B["Hombro" .. k] = B.Pecho * CFrame.new(hombro - REPOSO.Pecho) * ANG(p["a" .. R], 0, 0) * ANG(0, 0, s * (p["o" .. R] - r.brazo))
		B["Codo" .. k] = B["Hombro" .. k] * CFrame.new(codo - hombro) * ANG(p["e" .. R], 0, 0)
		B["Mano" .. k] = B["Codo" .. k] * CFrame.new(mano - codo) * ANG(0.12, 0, 0)
		-- pierna: el pie manda y la rodilla se dobla lo que haga falta
		local muslo, rodilla, pie = REPOSO["Muslo" .. k], REPOSO["Rodilla" .. k], REPOSO["Pie" .. k]
		local aire = p["f" .. R]
		local H = (B.Cadera * CFrame.new(muslo - REPOSO.Cadera)).Position
		local A = W * (pie + Vector3.new(s * p.abre, aire, -13 * math.sin(p["leg" .. R])))
		local L1, L2 = (rodilla - muslo).Magnitude, (pie - rodilla).Magnitude
		local d = A - H
		local L = math.clamp(d.Magnitude, 3, L1 + L2 - 0.05)
		d = d.Unit
		local polo = W:VectorToWorldSpace(Vector3.new(s * 0.45, 0, -1))
		local lado = (polo - d * polo:Dot(d)).Unit
		local x = (L1 * L1 - L2 * L2 + L * L) / (2 * L)
		local K = H + d * x + lado * math.sqrt(math.max(L1 * L1 - x * x, 0))
		A = H + d * L
		local p0 = Vector3.new(s * 0.45, 0, -1)
		B["Muslo" .. k] = CFrame.new(H) * marcoHueso((K - H).Unit, polo) * marcoHueso((rodilla - muslo).Unit, p0):Inverse()
		B["Rodilla" .. k] = CFrame.new(K) * marcoHueso((A - K).Unit, polo) * marcoHueso((pie - rodilla).Unit, p0):Inverse()
		B["Pie" .. k] = CFrame.new(A) * W.Rotation * ANG(-0.12 * aire, 0, 0)
	end
	-- cola: sale hacia atrás, cae un poco y se riza hacia arriba; se mece como un látigo lento
	local c = B.Cadera * CFrame.new(REPOSO.C0 - REPOSO.Cadera) * ANG(0.55 - 0.7 * p.cola, 0, 0)
	for i = 0, NCOLA do
		B["C" .. i] = c
		c = c * CFrame.new(0, 0, r.paso) * ANG(-0.13 - 0.05 * p.cola - 0.012 * i + 0.06 * math.sin(now * 1.3 - i * 0.55), (0.05 + 0.012 * i) * math.sin(now * 1.8 - i * 0.5), 0)
	end
	for _, b in ipairs(r.bones) do b[1].Transform = b[3] * B[b[2] ] * GIRO end
	-- las piezas invisibles siguen a los huesos
	local puesta = {}
	for _, s in ipairs(SIGUE) do
		local j = r.J[s[1] ]
		local meta = B[s[2] ] * CFrame.new(-REPOSO[s[2] ]) * r.reposo[s[1] ]
		puesta[s[1] ] = meta
		j.Transform = j.C0:Inverse() * (s[3] and puesta[s[3] ]:Inverse() or CFrame.identity) * meta * j.C1
	end
end

local function read(r) -- la acción que manda el servidor
	local raw = r.m:GetAttribute("Accion")
	if raw == r.raw or not raw then return end
	r.raw = raw
	local p = string.split(raw, "|")
	r.action, r.t0, r.pos, r.done = p[1], tonumber(p[2]), Vector3.new(tonumber(p[3]), tonumber(p[4]), tonumber(p[5])), 0
end

RunService.PreSimulation:Connect(function(dt)
	local r = rig
	if not r then bar.Visible = false return end
	if not r.m.Parent or not r.root.Parent then
		rig = nil
		return
	end
	read(r)
	local t = workspace:GetServerTimeNow() - r.t0
	-- posición suavizada (el servidor la manda a saltitos)
	local old = r.smooth.Position
	local far = (old - r.root.Position).Magnitude > 90
	r.smooth = far and r.root.CFrame or r.smooth:Lerp(r.root.CFrame, 1 - math.exp(-dt * (r.action == "salto" and 22 or 11)))
	local moved = far and 0 or Vector3.new(r.smooth.X - old.X, 0, r.smooth.Z - old.Z).Magnitude
	r.feet = r.smooth * Vector3.new(0, -r.legs, 5.6)
	if r.action == "anda" or r.action == "quieto" then
		local before = math.floor(r.walk / math.pi)
		r.walk += moved * 0.17
		local now = math.floor(r.walk / math.pi)
		if now ~= before then -- pisada
			local foot = r.feet + r.smooth.RightVector * 4.8 * (now % 2 == 0 and 1 or -1)
			Camera.ImpactShake(foot, 0.35, 130)
			Extras.dustRing(fxFolder(3), foot, 9)
			sound(THUD, foot, 0.45, 1.25, 220)
		end
	end

	local want = {lift = 0, fall = 0, shake = 0}
	for _, f in ipairs(FIELDS) do want[f] = 0 end
	want.eL, want.eR, want.oL, want.oR = 0.4, 0.4, 0.14, 0.14
	r.vel = (r.vel or 0) + (moved / math.max(dt, 1 / 240) - (r.vel or 0)) * (1 - math.exp(-dt * 8))
	local pose = r.action
	if pose == "quieto" or pose == "anda" then pose = r.vel > 2 and "anda" or "quieto" end -- parado, con los dos pies en el suelo
	if (LENGTH[pose] or math.huge) < t then pose = "quieto" end
	if POSE[pose] then POSE[pose](t, want, r) end
	local p = r.pose
	local q = 1 - math.exp(-dt * 20)
	for _, f in ipairs(FIELDS) do p[f] += (want[f] - p[f]) * q end
	local list = EVENTS[r.action]
	while list and list[r.done + 1] and t >= list[r.done + 1][1] do
		r.done += 1
		if t - list[r.done][1] < 0.6 then task.spawn(list[r.done][2], r) end
	end

	-- cuerpo entero: agacharse, elevarse, caer de espaldas
	local sh = want.shake
	local world = r.smooth + Vector3.new(math.noise(t * 22, 1) * sh, want.lift, math.noise(t * 22, 5) * sh)
	if want.fall > 0 then
		local pivot = CFrame.new(r.feet) * r.smooth.Rotation
		world = pivot * CFrame.Angles(want.fall, 0, 0) * pivot:ToObjectSpace(r.smooth) + Vector3.new(0, want.fall * 4, 0)
	end
	posar(r, p, r.root.CFrame:ToObjectSpace(world), os.clock())

	-- furia: contorno rojo
	if r.m:GetAttribute("Furia") and not r.glow then
		r.glow = make("Highlight", {FillColor = RED, FillTransparency = 0.82, OutlineColor = Color3.fromRGB(255, 90, 60), DepthMode = Enum.HighlightDepthMode.Occluded, Adornee = r.vis}, r.vis)
	end

	-- barra
	local me = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
	local near = me and (me.Position - r.root.Position).Magnitude < 260
	bar.Visible = near and os.clock() > clashUntil and r.action ~= "irse" and not (r.action == "caer" and t > 3) or false
	if bar.Visible then
		barScale.Scale = screenScale()
		local h = math.clamp(r.hum.Health / math.max(r.hum.MaxHealth, 1), 0, 1)
		r.shown += (h - r.shown) * math.min(1, dt * 2.5)
		fill.Size = UDim2.fromScale(h, 1)
		lost.Size = UDim2.fromScale(math.max(r.shown, h), 1)
	end
end)

local folder = workspace:WaitForChild("NPCs")
local function check(m) if m.Name == "GranMono" and m:IsA("Model") then attach(m) end end
folder.ChildAdded:Connect(function(m) task.spawn(check, m) end)
for _, m in ipairs(folder:GetChildren()) do task.spawn(check, m) end
