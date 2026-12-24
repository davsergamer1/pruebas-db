--[[
InvocacionDragon (LocalScript)
La aparición del dragón de los deseos, que ven todos los del servidor:
  ven      -> se hace de noche, las siete esferas brillan en el altar y el dragón sube serpenteando
  elige    -> (solo quien invoca) tarjetas con los tres deseos
  concede  -> destello, el dragón se deshace en luz, las esferas salen volando y vuelve el día
El cuerpo son tramos con escamas (DragonDeseos.Tramo) que siguen una curva calculada en cada fotograma: por eso ondula.
Solo es imagen y sonido: el deseo lo da el servidor (EsferasDragon).
]]
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Lighting = game:GetService("Lighting")
local TS = game:GetService("TweenService")
local UIS = game:GetService("UserInputService")
local GuiService = game:GetService("GuiService")
local player = Players.LocalPlayer
local remotes = RS:WaitForChild("KamehamehaRemotes")
local show, wish = remotes:WaitForChild("DragonShow"), remotes:WaitForChild("Deseo")
local parts = RS:WaitForChild("DragonDeseos")
local altar = workspace:WaitForChild("Mapa"):WaitForChild("AltarEsferas", 1e6)
local CFG = require(RS:WaitForChild("KamehamehaConfig"))
local mult = CFG.MULT -- sigue al modo de gráficos

local SUBIDA = 7.5 -- igual que en EsferasDragon
local BASE = Vector3.new(altar:GetPivot().Position.X, 4.2, altar:GetPivot().Position.Z)
local FRONT = (Vector3.new(0, 0, 0) - Vector3.new(BASE.X, 0, BASE.Z)).Unit -- mira hacia la plaza de salida
local RIGHT = FRONT:Cross(Vector3.yAxis)
local ALTO, TRAMO, GORDO = 104, 5.5, 13.5
local GREEN, BELLY, FIN = Color3.fromRGB(30, 168, 62), Color3.fromRGB(246, 226, 188), Color3.fromRGB(12, 104, 76)
local INK, CREAM, ORANGE = Color3.fromRGB(8, 9, 12), Color3.fromRGB(240, 238, 230), Color3.fromRGB(255, 124, 28)
local TITLE = Font.new("rbxasset://fonts/families/Oswald.json", Enum.FontWeight.Bold)
local BODY  = Font.new("rbxasset://fonts/families/TitilliumWeb.json", Enum.FontWeight.Bold)
local C = Vector2.new(0.5, 0.5)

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
local function part(props, parent)
	local p = Instance.new("Part")
	p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = true, false, false, false, false
	p.TopSurface, p.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
	for k, v in pairs(props) do p[k] = v end
	p.Parent = parent
	return p
end
local function sound(id, volume, speed, life)
	local s = make("Sound", {SoundId = id, Volume = volume, PlaybackSpeed = speed or 1}, workspace)
	s:Play()
	task.delay(life or 12, s.Destroy, s)
	return s
end
local THUNDER, BOOM = "rbxassetid://9120015808", "rbxassetid://9113169432"

-- ═════ La curva del cuerpo: u = 0 en el altar, u = 1 en la cabeza ═════
local function curve(u, t)
	local swell = math.sin(math.pi * math.min(u, 1))
	local a = u * math.pi * 2 * 1.6
	local reach = math.max(0, (u - 0.8) / 0.2) ^ 2 -- al final el cuello se echa hacia delante
	local side = math.sin(a) * 46 * swell + math.sin(t * 1.1 + u * 8) * 3.2 * u
	local depth = -math.cos(a) * 24 * swell + reach * 17
	local y = ALTO * u - reach * 7 + math.sin(t * 0.9 + u * 6) * 2.2 * u
	return BASE + RIGHT * side + FRONT * depth + Vector3.new(0, y, 0)
end
local SAMPLES = 180
local lengths, TOTAL = {0}, 0
do
	local last = curve(0, 0)
	for i = 1, SAMPLES do
		local p = curve(i / SAMPLES, 0)
		TOTAL += (p - last).Magnitude
		lengths[i + 1] = TOTAL
		last = p
	end
end
local function uAt(s) -- de distancia recorrida a u
	if s <= 0 then return 0 end
	if s >= TOTAL then return 1 end
	local lo, hi = 1, SAMPLES + 1
	while hi - lo > 1 do
		local mid = (lo + hi) // 2
		if lengths[mid] <= s then lo = mid else hi = mid end
	end
	return (lo - 1 + (s - lengths[lo]) / (lengths[hi] - lengths[lo])) / SAMPLES
end

-- ═════ Dragón ═════
local HIDE = CFrame.new(0, -400, 0)
local function buildDragon(folder)
	local d = {segs = {}, claws = {}}
	local n = math.floor(TOTAL / TRAMO) + 1
	for i = 1, n do
		local k = i / n
		local w = GORDO * (k < 0.12 and 0.9 + k or (k > 0.55 and 1 - (k - 0.55) * 1.55 or 1)) -- cuello algo más fino y cola afilada
		local len = TRAMO * 1.45
		w *= math.min(1, 0.8 + (i - 1) * 0.05) -- el cuello entra en la cabeza
		local seg = {w = w}
		seg.main = parts.Tramo:Clone()
		seg.main.Size = Vector3.new(w, w * 1.21, len)
		seg.main.CFrame = HIDE
		seg.main.Parent = folder
		-- vientre de bronce, melena plateada en el lomo y runas en los costados
		seg.extra = {}
		local function add(size, offset, color, material)
			local p = part({Size = size, Color = color, Material = material, CFrame = HIDE}, folder)
			make("SpecialMesh", {MeshType = Enum.MeshType.Sphere}, p)
			table.insert(seg.extra, {p = p, offset = offset})
			return p
		end
		add(Vector3.new(w * 0.92, w * 0.42, TRAMO * 2.1), CFrame.new(0, -w * 0.44, 0) * CFrame.Angles(math.rad(-7), 0, 0), Color3.fromRGB(176, 158, 128), Enum.Material.Slate)
		for j = -1, 1 do
			local h = w * (0.95 - 0.14 * math.abs(j)) * (0.85 + 0.3 * math.noise(i * 0.7, j * 3.1))
			add(Vector3.new(w * 0.07, h, w * 0.2), CFrame.new(j * w * 0.15, w * 0.42, j * TRAMO * 0.3) * CFrame.Angles(math.rad(52), 0, math.rad(-j * 20)) * CFrame.new(0, h * 0.36, 0), Color3.fromRGB(196, 206, 222), Enum.Material.Fabric)
		end
		if i % 3 == 0 and w > 5 then
			for _, x in ipairs({-1, 1}) do
				seg.runes = seg.runes or {}
				table.insert(seg.runes, add(Vector3.new(w * 0.05, w * 0.07, TRAMO * 0.8), CFrame.new(x * w * 0.49, -w * 0.08, 0) * CFrame.Angles(math.rad(24), 0, 0), Color3.fromRGB(96, 170, 255), Enum.Material.Neon))
			end
		end
		d.segs[i] = seg
	end
	d.head = parts.Cabeza:Clone()
	d.head.Parent = folder
	d.head:PivotTo(HIDE)
	d.lamp = part({Name = "LuzCara", Size = Vector3.one * 0.2, Transparency = 1, CFrame = HIDE}, folder) -- luz delante de la cara
	make("PointLight", {Color = Color3.fromRGB(255, 236, 190), Range = 60, Brightness = 3.2, Shadows = false}, d.lamp)
	for _, l in ipairs({{Vector3.new(16, 10, -22), Color3.fromRGB(255, 226, 180), 2.6}, {Vector3.new(-18, 6, 12), Color3.fromRGB(150, 180, 225), 2.4}}) do -- luz de cara y contraluz azul que viajan con la cabeza
		local a = make("Attachment", {Position = l[1]}, d.head.PrimaryPart)
		make("PointLight", {Color = l[2], Range = 44, Brightness = l[3], Shadows = false}, a)
	end
	for i = 6, n, 7 do -- y a lo largo del cuerpo
		local a = make("Attachment", {Position = Vector3.new(0, 16, 0)}, d.segs[i].main)
		make("PointLight", {Color = Color3.fromRGB(190, 208, 235), Range = 34, Brightness = 0.7, Shadows = false}, a)
	end
	for _, c in ipairs({{8, 1}, {8, -1}, {math.floor(n * 0.55), 1}, {math.floor(n * 0.55), -1}}) do
		local claw = parts.Garra:Clone()
		claw.Parent = folder
		claw:PivotTo(HIDE)
		table.insert(d.claws, {model = claw, seg = c[1], side = c[2]})
	end
	return d
end

local NECK, CUELLO = 5, 8
local function poseDragon(d, s, t)
	local plist, clist = {}, {}
	local joint
	local join = s - NECK - CUELLO * TRAMO
	if d.headCF and join > 0 then
		local neck = d.headCF * CFrame.new(0, 4, -5) * CFrame.new(0, -11, 3)
		local u3 = uAt(join)
		local p0, p3 = neck.Position, curve(u3, t)
		local t3 = (curve(math.max(u3 - 0.012, 0), t) - curve(math.min(u3 + 0.012, 1), t)).Unit
		local reach = (p3 - p0).Magnitude
		local p1, p2 = p0 - neck.UpVector * reach * 0.42, p3 - t3 * reach * 0.42
		joint = function(i)
			local k = (i - 1) / CUELLO
			local q = 1 - k
			local pos = p0 * q ^ 3 + p1 * 3 * q * q * k + p2 * 3 * q * k * k + p3 * k ^ 3
			local der = (p1 - p0) * q * q + (p2 - p1) * 2 * q * k + (p3 - p2) * k * k
			return pos, -der.Unit
		end
	end
	for i, seg in ipairs(d.segs) do
		local at = s - NECK - (i - 1) * TRAMO
		local a = HIDE
		if at > 0 then
			local u = uAt(at)
			local p = curve(u, t)
			local dir = curve(math.min(u + 0.012, 1.012), t) - curve(math.max(u - 0.012, 0), t)
			dir = dir.Unit
			if joint and i <= CUELLO then -- los primeros tramos bajan del cuello de la cabeza y se unen al cuerpo en curva
				p, dir = joint(i)
			end
			-- barriga: hacia el público y hacia abajo, siempre perpendicular al cuerpo
			local want = FRONT * 0.3 - Vector3.yAxis * 0.95
			local n = want - dir * want:Dot(dir)
			n = n.Magnitude > 0.05 and n.Unit or FRONT
			local w = seg.w
			local cf = CFrame.fromMatrix(p, dir, -n) -- X a lo largo del cuerpo, Y hacia el lomo
			seg.cf, seg.n = cf, n
			a = CFrame.lookAt(p, p + dir, -n) * CFrame.new(0, w * 0.105, 0) -- la cresta sobresale por el lomo
		else
			seg.cf = nil
		end
		table.insert(plist, seg.main)
		table.insert(clist, a)
		for _, x in ipairs(seg.extra) do
			table.insert(plist, x.p)
			table.insert(clist, at > 0 and a * x.offset or HIDE)
		end
		if seg.runes then -- un latido de luz recorre el cuerpo hacia la cabeza
			local glow = math.max(0, math.sin(t * 2.6 + i * 0.32)) ^ 3
			for _, r in ipairs(seg.runes) do r.Color = Color3.fromRGB(40, 74, 130):Lerp(Color3.fromRGB(150, 210, 255), glow) end
		end
	end
	workspace:BulkMoveTo(plist, clist, Enum.BulkMoveMode.FireCFrameChanged)
	local u = uAt(s)
	local hp = curve(u, t)
	local ahead = u < 0.9 and (curve(math.min(u + 0.03, 1), t) - hp).Unit or FRONT
	local calm = math.clamp((u - 0.8) / 0.2, 0, 1)
	local look = (ahead:Lerp((FRONT - Vector3.yAxis * 0.42).Unit, calm)).Unit
	if math.abs(look.Y) > 0.98 then look = (look + FRONT * 0.25).Unit end
	d.headCF = CFrame.lookAt(hp, hp + look) * CFrame.Angles(math.sin(t * 0.8) * 0.05, math.sin(t * 0.6) * 0.1 * calm, math.sin(t * 0.7) * 0.05)
	d.head:PivotTo(s > 4 and d.headCF * CFrame.new(0, 4, -5) or HIDE)
	d.lamp.Position = hp + look * 26 + Vector3.new(0, 14, 0)
	for _, c in ipairs(d.claws) do
		local seg = d.segs[c.seg]
		if seg.cf then
			local out = seg.cf.LookVector * c.side
			local at = seg.cf.Position + out * seg.w * 0.42 + seg.n * seg.w * 0.2 + Vector3.new(0, -4.5, 0)
			local sway = math.sin(t * 1.3 + c.seg + c.side) * 0.18
			c.model:PivotTo(CFrame.lookAt(at, at + FRONT + out * 0.45) * CFrame.Angles(0.35 + sway, 0, c.side * 0.3))
		else
			c.model:PivotTo(HIDE)
		end
	end
end

-- estrellas de una esfera (i = 7 es la del centro: la de cuatro)
local STARS = {1, 2, 3, 5, 6, 7, 4}
local function starFace(ball, i)
	local n = STARS[i]
	local bb = make("BillboardGui", {Size = UDim2.fromScale(1.9, 1.9), StudsOffset = Vector3.new(0, 0, 1.05), LightInfluence = 0}, ball)
	local ring = n >= 6 and n - 1 or n
	local size = n == 1 and 0.46 or (n <= 3 and 0.34 or 0.27)
	local rad = n == 1 and 0 or (n <= 3 and 0.19 or 0.25)
	for k = 0, ring - 1 + (n >= 6 and 1 or 0) do
		local a = -math.pi / 2 + k / ring * math.pi * 2 + ((n == 2 and math.pi / 2) or (n == 4 and math.pi / 4) or 0)
		local d = k == ring and 0 or rad
		make("TextLabel", {AnchorPoint = C, Position = UDim2.fromScale(0.5 + math.cos(a) * d, 0.5 + math.sin(a) * d), Size = UDim2.fromScale(size, size), BackgroundTransparency = 1, Text = "★", TextScaled = true,
			Font = Enum.Font.GothamBold, TextColor3 = Color3.fromRGB(150, 14, 10)}, bb)
	end
end

-- ═════ Cielo ═════
local sky -- valores de día, para devolverlos
local tint
local function night(on)
	if on then
		if sky then return end
		Lighting:SetAttribute("CieloOcupado", true) -- CieloVivo se aparta
		local atm = Lighting:FindFirstChildOfClass("Atmosphere")
		sky = {clock = Lighting.ClockTime, bright = Lighting.Brightness, out = Lighting.OutdoorAmbient, amb = Lighting.Ambient, atm = atm, density = atm and atm.Density, color = atm and atm.Color, decay = atm and atm.Decay}
		tint = make("ColorCorrectionEffect", {Name = "CieloDragon"}, Lighting)
		tween(Lighting, 2.4, {ClockTime = sky.clock > 12 and 23.9 or 0, Brightness = 2, OutdoorAmbient = Color3.fromRGB(150, 164, 196), Ambient = Color3.fromRGB(128, 138, 168)}, Enum.EasingStyle.Sine)
		if atm then tween(atm, 2.4, {Color = Color3.fromRGB(38, 52, 78), Decay = Color3.fromRGB(18, 24, 44)}) end
		tween(tint, 2.4, {TintColor = Color3.fromRGB(222, 232, 255), Contrast = -0.06})
	elseif sky then
		local s = sky
		sky = nil
		tween(Lighting, 2.6, {ClockTime = s.clock, Brightness = s.bright, OutdoorAmbient = s.out, Ambient = s.amb}, Enum.EasingStyle.Sine)
		if s.atm then tween(s.atm, 2.6, {Color = s.color, Decay = s.decay}) end
		local tt = tint
		tween(tt, 2.6, {TintColor = Color3.new(1, 1, 1), Contrast = 0})
		task.delay(2.7, function() tt:Destroy() if not sky then Lighting:SetAttribute("CieloOcupado", nil) end end)
	end
end

local function flash(strength)
	if not tint or not tint.Parent then return end
	if GuiService.ReducedMotionEnabled then strength *= 0.25 end
	tint.Brightness = strength
	tween(tint, 0.45, {Brightness = 0})
end
-- rayo que cae del cielo al altar o a su alrededor
local function bolt(folder, to)
	local from = to + Vector3.new(math.random(-40, 40), 190, math.random(-40, 40))
	local last, n = from, 9
	for i = 1, n do
		local p = from:Lerp(to, i / n) + (i < n and Vector3.new(math.random(-9, 9), 0, math.random(-9, 9)) or Vector3.zero)
		local len = (p - last).Magnitude
		local seg = part({Size = Vector3.new(0.9, 0.9, len + 0.4), Color = Color3.fromRGB(255, 246, 190), Material = Enum.Material.Neon, CFrame = CFrame.lookAt((p + last) / 2, p)}, folder)
		tween(seg, 0.35, {Transparency = 1, Size = Vector3.new(0.1, 0.1, len)}, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
		task.delay(0.4, seg.Destroy, seg)
		last = p
	end
	flash(0.28)
end

-- ═════ Cámara de quien invoca ═════
local camConn
local savedCam -- dónde estaba la cámara respecto al personaje, para devolverla igual
local hidden = {} -- interfaz que se quitó durante la escena
local KEEP = {DeseosDragon = true, BandasCine = true, KamehamehaMenuWipe = true}
local function releaseCamera()
	if not camConn then return end
	camConn:Disconnect()
	camConn = nil
	local bands = player.PlayerGui:FindFirstChild("BandasCine")
	if bands then
		for _, f in ipairs(bands:GetChildren()) do if f:IsA("Frame") then tween(f, 0.5, {Size = UDim2.fromScale(1, 0)}) end end
		task.delay(0.55, bands.Destroy, bands)
	end
	player:SetAttribute("EnEscena", nil)
	local cam = workspace.CurrentCamera
	local char = player.Character
	local root = char and char:FindFirstChild("HumanoidRootPart")
	if root and savedCam then
		cam.CFrame = savedCam + root.Position
		cam.Focus = CFrame.new(root.Position)
	end
	cam.CameraType = Enum.CameraType.Custom
	cam.FieldOfView = 70
	for _, g in ipairs(hidden) do if g.Parent then g.Enabled = true end end
	table.clear(hidden)
end
local function takeCamera(state)
	releaseCamera()
	local char = player.Character
	local root = char and char:FindFirstChild("HumanoidRootPart")
	player:SetAttribute("EnEscena", true) -- Controls no lanza técnicas mientras tanto
	savedCam = root and workspace.CurrentCamera.CFrame - root.Position or nil
	for _, g in ipairs(player.PlayerGui:GetChildren()) do
		if g:IsA("ScreenGui") and g.Enabled and not KEEP[g.Name] then g.Enabled = false table.insert(hidden, g) end
	end
	local bands = make("ScreenGui", {Name = "BandasCine", ResetOnSpawn = false, ScreenInsets = Enum.ScreenInsets.None, DisplayOrder = 40}, player.PlayerGui)
	for _, y in ipairs({0, 1}) do
		local f = make("Frame", {AnchorPoint = Vector2.new(0, y), Position = UDim2.fromScale(0, y), Size = UDim2.fromScale(1, 0), BackgroundColor3 = Color3.new(), BorderSizePixel = 0}, bands)
		tween(f, 0.8, {Size = UDim2.fromScale(1, 0.09)})
	end
	local limit = os.clock() + 60 -- pase lo que pase, la cámara vuelve
	camConn = RunService.RenderStepped:Connect(function()
		local cam = workspace.CurrentCamera
		local t = os.clock() - state.t0
		if os.clock() > limit then releaseCamera() return end
		cam.CameraType = Enum.CameraType.Scriptable
		local cf
		if t < 2.1 then -- las esferas brillan en el altar
			local k = t / 2.1
			local a = 0.9 - k * 0.7
			cf = CFrame.lookAt(BASE + (FRONT * math.cos(a) + RIGHT * math.sin(a)) * (17 - k * 3) + Vector3.new(0, 8 - k * 2, 0), BASE + Vector3.new(0, 1.5 + k * 2, 0))
			cam.FieldOfView = 58
		else
			local k = math.clamp((t - 2.1) / (SUBIDA - 2.1), 0, 1)
			local head = state.dragon and state.dragon.headCF
			local rest = CFrame.lookAt(BASE + FRONT * 128 + RIGHT * (6 + math.sin(t * 0.25) * 4) + Vector3.new(0, 18 + math.sin(t * 0.4), 0), BASE + Vector3.new(0, 60, 0))
			if t < 4 or not head then -- plano 2: a ras de suelo, la cámara sube con él
				local e = math.clamp((t - 2.1) / 1.9, 0, 1)
				cf = CFrame.lookAt(BASE + FRONT * (58 + 8 * e) + RIGHT * (20 - 6 * e) + Vector3.new(0, 4 + 5 * e, 0), BASE + Vector3.new(0, 12 + 26 * e, 0))
				cam.FieldOfView = 66
			elseif t < 6 then -- plano 3: vuela al lado de la cabeza
				local e = (t - 4) / 2
				cf = CFrame.lookAt(head.Position + FRONT * (34 + 8 * e) + RIGHT * (30 - 44 * e) + Vector3.new(0, 5 - 10 * e, 0), head.Position)
				cam.FieldOfView = 56
			elseif t < 8.2 then -- plano 4: la mirada, muy cerca
				local e = (t - 6) / 2.2
				cf = CFrame.lookAt(head.Position + head.LookVector * (52 - 8 * e) + RIGHT * (15 - 8 * e) + Vector3.new(0, 13, 0), head.Position + Vector3.new(0, 7, 0))
				cam.FieldOfView = 46 - 6 * e
			else -- plano 5: se aleja hasta verlo entero
				local e = math.clamp((t - 8.2) / 2.4, 0, 1)
				e = e * e * (3 - 2 * e)
				local near = CFrame.lookAt(head.Position + head.LookVector * 44 + RIGHT * 7 + Vector3.new(0, 13, 0), head.Position + Vector3.new(0, 7, 0))
				cf = near:Lerp(rest, e)
				cam.FieldOfView = 40 + 22 * e
			end
			local shake = (1 - k) * 0.7 * (GuiService.ReducedMotionEnabled and 0 or 1)
			cf *= CFrame.Angles(math.noise(t * 9, 1) * 0.02 * shake, math.noise(t * 9, 7) * 0.02 * shake, 0)
		end
		cam.CFrame = cf
	end)
end

-- ═════ Tarjetas de deseos ═════
local OPTIONS = {
	{id = "poder", title = "Más poder", desc = "Sube un nivel ahora mismo", color = Color3.fromRGB(255, 124, 28)},
	{id = "vida", title = "Vitalidad", desc = "Cura la vida y el ki de todos", color = Color3.fromRGB(46, 178, 82)},
	{id = "ki", title = "Ki infinito", desc = "Tu ki no se gasta en 60 segundos", color = Color3.fromRGB(40, 140, 230)},
}
local panel
local function closePanel()
	if panel then panel:Destroy() panel = nil end
end
local function openPanel(seconds)
	closePanel()
	panel = make("ScreenGui", {Name = "DeseosDragon", ResetOnSpawn = false, DisplayOrder = 60, ZIndexBehavior = Enum.ZIndexBehavior.Sibling}, player.PlayerGui)
	local mine = panel
	local root = make("Frame", {AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -22), Size = UDim2.fromOffset(780, 196), BackgroundTransparency = 1}, panel)
	local fit = make("UIScale", {}, root)
	local function resize()
		local v = workspace.CurrentCamera.ViewportSize
		fit.Scale = math.clamp(math.min((v.X - 40) / 780, v.Y / 560), 0.42, 1.15)
	end
	resize()
	local sizeConn = workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(resize)
	panel.Destroying:Connect(function() sizeConn:Disconnect() end)
	local line = make("TextLabel", {AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromScale(0.5, 0), Size = UDim2.fromOffset(780, 44), BackgroundTransparency = 1, FontFace = TITLE, TextSize = 38, TextColor3 = CREAM,
		Text = "Soy Vaelith. Dime tu deseo y te concederé uno."}, root)
	make("UIStroke", {Color = INK, Thickness = 1.8}, line)
	local sent = false
	local cards = {}
	local function choose(i)
		if sent then return end
		sent = true
		wish:FireServer(OPTIONS[i].id)
		for j, c in ipairs(cards) do
			tween(c.scale, 0.25, {Scale = j == i and 1.08 or 0.85}, Enum.EasingStyle.Back)
			if j ~= i then tween(c.card, 0.25, {GroupTransparency = 0.7}) end
		end
		task.delay(0.7, function() if panel == mine then closePanel() end end)
	end
	for i, o in ipairs(OPTIONS) do
		local holder = make("Frame", {Position = UDim2.fromOffset((i - 1) * 264, 58), Size = UDim2.fromOffset(252, 134), BackgroundTransparency = 1}, root)
		local card = make("CanvasGroup", {AnchorPoint = C, Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.fromRGB(18, 21, 28), BorderSizePixel = 0}, holder)
		make("UICorner", {CornerRadius = UDim.new(0, 6)}, card)
		make("UIStroke", {Color = Color3.fromRGB(206, 168, 92), Thickness = 1, Transparency = 0.3}, card)
		local scale = make("UIScale", {Scale = 0.4}, card)
		make("Frame", {Size = UDim2.new(1, 0, 0, 58), BackgroundColor3 = o.color:Lerp(INK, 0.4), BorderSizePixel = 0}, card)
		local tl = make("TextLabel", {Position = UDim2.fromOffset(16, 0), Size = UDim2.new(1, -32, 0, 58), BackgroundTransparency = 1, FontFace = TITLE, TextSize = 34, TextColor3 = Color3.new(1, 1, 1), Text = o.title,
			TextXAlignment = Enum.TextXAlignment.Left}, card)
		make("UIStroke", {Color = INK, Thickness = 1.35}, tl)
		make("TextLabel", {Position = UDim2.fromOffset(16, 64), Size = UDim2.new(1, -32, 0, 62), BackgroundTransparency = 1, FontFace = BODY, TextSize = 20, TextColor3 = CREAM, Text = o.desc, TextWrapped = true,
			TextXAlignment = Enum.TextXAlignment.Left}, card)
		local hit = make("TextButton", {Name = "Deseo_" .. o.id, Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Text = "", ZIndex = 5}, holder)
		cards[i] = {card = card, scale = scale}
		hit.Activated:Connect(function() choose(i) end)
		hit.MouseEnter:Connect(function() if not sent then tween(scale, 0.12, {Scale = 1.05}) end end)
		hit.MouseLeave:Connect(function() if not sent then tween(scale, 0.12, {Scale = 1}) end end)
		task.delay(0.1 * i, function() if card.Parent then tween(scale, 0.3, {Scale = 1}, Enum.EasingStyle.Back) end end)
		if i == 1 and UIS.PreferredInput == Enum.PreferredInput.Gamepad then GuiService.SelectedObject = hit end
	end
	local keys = {[Enum.KeyCode.One] = 1, [Enum.KeyCode.Two] = 2, [Enum.KeyCode.Three] = 3}
	local keyConn = UIS.InputBegan:Connect(function(input) if keys[input.KeyCode] then choose(keys[input.KeyCode]) end end)
	panel.Destroying:Connect(function() keyConn:Disconnect() end)
	task.spawn(function()
		local stop = os.clock() + seconds
		while panel == mine and not sent do
			local left = math.ceil(stop - os.clock())
			if left <= 10 then line.Text = "Dime tu deseo… " .. math.max(left, 0) end
			if left <= 0 then closePanel() break end
			task.wait(0.2)
		end
	end)
end

-- ═════ La escena ═════
local scene
local function clear(s)
	if s.conn then s.conn:Disconnect() end
	s.folder:Destroy()
	if scene == s then scene = nil end
end

local function start(who)
	if scene then clear(scene) end
	local folder = make("Folder", {Name = "DragonDeLosDeseos"}, workspace)
	local s = {folder = folder, t0 = os.clock(), who = who}
	scene = s
	night(true)
	sound(THUNDER, 0.5, 0.9, 16)
	if who == player then takeCamera(s) end

	-- las siete esferas en sus huecos
	s.balls = {}
	for i = 1, 7 do
		local a = i / 7 * math.pi * 2
		local p = i == 7 and Vector3.zero or Vector3.new(math.cos(i / 6 * math.pi * 2), 0, math.sin(i / 6 * math.pi * 2)) * 3.7
		local b = part({Shape = Enum.PartType.Ball, Size = Vector3.one * 1.9, Color = Color3.fromRGB(236, 118, 14), Material = Enum.Material.Glass, Transparency = 0.1, Reflectance = 0.2, Position = BASE + p + Vector3.new(0, 7, 0)}, folder)
		starFace(b, i)
		tween(b, 0.5 + i * 0.09, {Position = BASE + p + Vector3.new(0, 0.7, 0)}, Enum.EasingStyle.Bounce)
		s.balls[i] = b
	end
	-- columna de luz
	local pillar = part({Shape = Enum.PartType.Cylinder, Size = Vector3.new(1, 0.5, 0.5), Color = Color3.fromRGB(176, 214, 255), Material = Enum.Material.Neon, Transparency = 0.25,
		CFrame = CFrame.new(BASE) * CFrame.Angles(0, 0, math.rad(90))}, folder)
	local halo = part({Shape = Enum.PartType.Cylinder, Size = Vector3.new(1, 0.5, 0.5), Color = Color3.fromRGB(80, 140, 230), Material = Enum.Material.Neon, Transparency = 0.75,
		CFrame = CFrame.new(BASE) * CFrame.Angles(0, 0, math.rad(90))}, folder)
	s.pillar, s.halo = pillar, halo
	make("PointLight", {Color = Color3.fromRGB(255, 220, 120), Range = 46, Brightness = 0.9}, s.balls[7])
	local sparks = make("ParticleEmitter", {Texture = "rbxasset://textures/particles/sparkles_main.dds", Color = ColorSequence.new(Color3.fromRGB(255, 246, 200), Color3.fromRGB(255, 190, 60)),
		Size = NumberSequence.new({NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(0.2, 1.6), NumberSequenceKeypoint.new(1, 0)}), Lifetime = NumberRange.new(1.4, 2.6), Speed = NumberRange.new(18, 40),
		EmissionDirection = Enum.NormalId.Top, SpreadAngle = Vector2.new(24, 24), Rate = 40 * mult, LightEmission = 1}, part({Size = Vector3.new(10, 1, 10), Transparency = 1, Position = BASE}, folder))
	s.sparks = sparks

	local function step(at, fn) task.delay(at, function() if scene == s and not s.leaving then fn() end end) end
	step(1.7, function()
		local h = 260
		local up = CFrame.new(BASE + Vector3.new(0, h / 2, 0)) * CFrame.Angles(0, 0, math.rad(90))
		tween(pillar, 0.45, {Size = Vector3.new(h, 5, 5), CFrame = up}, Enum.EasingStyle.Quart)
		tween(halo, 0.55, {Size = Vector3.new(h, 11, 11), CFrame = up}, Enum.EasingStyle.Quart)
		flash(0.5)
		sound(BOOM, 0.7, 0.8)
	end)
	for i, at in ipairs({1.9, 2.8, 3.9, 5.1, 6.3}) do
		step(at, function()
			local a = i * 2.3
			bolt(folder, BASE + Vector3.new(math.cos(a) * 34, -4, math.sin(a) * 34))
			if i % 2 == 0 then sound(BOOM, 0.35, 1.2) end
		end)
	end
	step(1.8, function() -- niebla de mar alrededor del altar
		local fog = make("ParticleEmitter", {Texture = "rbxasset://textures/particles/smoke_main.dds", Color = ColorSequence.new(Color3.fromRGB(150, 176, 214)), LightInfluence = 0.6,
			Size = NumberSequence.new(10, 26), Transparency = NumberSequence.new({NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.25, 0.82), NumberSequenceKeypoint.new(1, 1)}),
			Lifetime = NumberRange.new(4, 6), Speed = NumberRange.new(6, 12), SpreadAngle = Vector2.new(180, 8), Rotation = NumberRange.new(0, 360), RotSpeed = NumberRange.new(-12, 12), Rate = 14 * mult},
			part({Size = Vector3.new(44, 1, 44), Transparency = 1, Position = BASE}, folder))
		task.delay(7, function() fog.Enabled = false end)
	end)
	step(0.6, function() -- nubes de tormenta que giran sobre el altar, con relámpagos dentro
		local storm = part({Size = Vector3.new(250, 8, 250), Transparency = 1, Position = BASE + Vector3.new(0, ALTO + 46, 0)}, folder)
		s.storm = make("ParticleEmitter", {Texture = "rbxasset://textures/particles/smoke_main.dds", Color = ColorSequence.new(Color3.fromRGB(58, 66, 88), Color3.fromRGB(30, 34, 50)), LightInfluence = 0.4,
			Size = NumberSequence.new(44, 80), Transparency = NumberSequence.new({NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.2, 0.45), NumberSequenceKeypoint.new(0.75, 0.5), NumberSequenceKeypoint.new(1, 1)}),
			Lifetime = NumberRange.new(9, 13), Speed = NumberRange.new(1, 4), SpreadAngle = Vector2.new(180, 180), Rotation = NumberRange.new(0, 360), RotSpeed = NumberRange.new(-8, 8), Rate = 9 * mult}, storm)
		task.spawn(function()
			while storm.Parent and not s.leaving do
				task.wait(0.8 + math.random() * 2.4)
				if not storm.Parent or s.leaving then break end
				local a = math.random() * math.pi * 2
				local spark = part({Size = Vector3.one, Transparency = 1, Position = BASE + Vector3.new(math.cos(a) * 80, ALTO + 34, math.sin(a) * 80)}, folder)
				local l = make("PointLight", {Color = Color3.fromRGB(170, 200, 255), Range = 60, Brightness = GuiService.ReducedMotionEnabled and 1 or 5, Shadows = false}, spark)
				tween(l, 0.4, {Brightness = 0})
				task.delay(0.5, spark.Destroy, spark)
			end
		end)
	end)
	step(2.0, function()
		s.dragon = buildDragon(folder)
		s.born = os.clock()
	end)
	step(4.6, function() sound(BOOM, 0.8, 0.5) end) -- rugido grave
	step(SUBIDA - 1, function() -- el dragón ya está arriba: la columna se afina
		tween(pillar, 1.2, {Size = Vector3.new(260, 0.8, 0.8), Transparency = 0.85})
		tween(halo, 1.2, {Size = Vector3.new(260, 6, 6), Transparency = 0.96})
	end)
	s.conn = RunService.RenderStepped:Connect(function()
		local t = os.clock() - s.t0
		for i, b in ipairs(s.balls) do
			if b.Parent then b.Color = Color3.fromRGB(255, 140, 18):Lerp(Color3.fromRGB(255, 214, 90), 0.5 + 0.5 * math.sin(t * 5 + i * 0.4)) end
		end
		if s.dragon and not s.gone then
			local k = math.clamp((os.clock() - s.born) / (SUBIDA - 2.2), 0, 1)
			local e = 1 - (1 - k) ^ 2.2
			poseDragon(s.dragon, TOTAL * e, t)
		end
	end)
	task.delay(75, function() if scene == s then night(false) releaseCamera() clear(s) end end) -- por si se pierde el aviso del final
end

local function finish(who, id)
	local s = scene
	closePanel()
	if not s then night(false) releaseCamera() return end
	s.leaving = true
	s.sparks.Enabled = false
	if s.storm then s.storm.Enabled = false s.storm.TimeScale = 3 end
	flash(0.35)
	sound(BOOM, 0.6, 0.7)
	-- los ojos se encienden y el dragón se deshace en luz dorada, de la cabeza a la cola
	if s.dragon then
		local gold = Color3.fromRGB(255, 226, 120)
		local function dissolve(p, at)
			task.delay(at, function()
				if not p.Parent then return end
				p.Material, p.Color = Enum.Material.Neon, gold
				if p:IsA("MeshPart") then p.TextureID = "" for _, c in ipairs(p:GetChildren()) do if c:IsA("SurfaceAppearance") then c:Destroy() end end end
				tween(p, 0.8, {Transparency = 1}, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
			end)
		end
		for _, p in ipairs(s.dragon.head:GetDescendants()) do if p:IsA("BasePart") then dissolve(p, 1.2) end end
		for i, seg in ipairs(s.dragon.segs) do
			dissolve(seg.main, 1.2 + i * 0.022)
			for _, x in ipairs(seg.extra) do dissolve(x.p, 1.2 + i * 0.022) end
		end
		for _, c in ipairs(s.dragon.claws) do for _, p in ipairs(c.model:GetDescendants()) do if p:IsA("BasePart") then dissolve(p, 1.3 + c.seg * 0.025) end end end
	end
	-- las esferas suben, giran y salen disparadas en siete direcciones
	task.delay(2.4, function()
		if not s.folder.Parent then return end
		for i, b in ipairs(s.balls) do
			local a = i / 7 * math.pi * 2
			local out = Vector3.new(math.cos(a), 0, math.sin(a))
			local a0, a1 = make("Attachment", {Position = Vector3.new(0, 0.8, 0)}, b), make("Attachment", {Position = Vector3.new(0, -0.8, 0)}, b)
			make("Trail", {Attachment0 = a0, Attachment1 = a1, FaceCamera = true, Lifetime = 0.7, LightEmission = 1, Color = ColorSequence.new(Color3.fromRGB(255, 220, 110), Color3.fromRGB(255, 130, 20)),
				Transparency = NumberSequence.new(0.1, 1), WidthScale = NumberSequence.new(1, 0)}, b)
			tween(b, 0.7, {Position = BASE + Vector3.new(0, 34, 0) + out * 6}, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
			task.delay(0.75, function()
				if b.Parent then tween(b, 1.1, {Position = BASE + Vector3.new(0, 120, 0) + out * 420}, Enum.EasingStyle.Quad, Enum.EasingDirection.In) end
			end)
		end
		flash(0.3)
		tween(s.pillar, 0.9, {Transparency = 1, Size = Vector3.new(260, 0.2, 0.2)})
		tween(s.halo, 0.9, {Transparency = 1, Size = Vector3.new(260, 14, 14)})
	end)
	task.delay(3.4, function() night(false) end)
	task.delay(4.2, releaseCamera)
	task.delay(4.6, function() clear(s) end)
end

show.OnClientEvent:Connect(function(kind, a, b)
	if kind == "ven" then start(a)
	elseif kind == "elige" then openPanel(a)
	elseif kind == "concede" then finish(a, b) end
end)

-- que la cabeza y las garras no aparezcan grises la primera vez
task.delay(8, function() pcall(function() game:GetService("ContentProvider"):PreloadAsync({parts}) end) end)
