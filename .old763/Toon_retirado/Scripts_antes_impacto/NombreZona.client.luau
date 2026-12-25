--[[
NombreZona (LocalScript): al entrar en un lugar del mapa muestra su nombre arriba, unos segundos.
Para añadir o cambiar lugares edita ZONAS: centro (x, z), radio, nombre, frase y color.
"y" (opcional) = altura mínima y máxima. Gana la primera de la lista que te contenga.
]]
local ACTIVO = true
local REPETIR = 90 -- segundos antes de volver a anunciar el mismo lugar
if not ACTIVO then return end

local rgb = Color3.fromRGB
local ZONAS = {
	{-1202, -1190, 24, "Cámara del Tiempo", "Un día aquí fuera, una vida ahí dentro", rgb(214, 232, 255), y = {345, 400}},
	{-1202, -1150, 150, "Templo del Cielo", "Donde el aire es tan fino como la paciencia", rgb(255, 150, 170), y = {330, 600}},
	{-1186, -1128, 45, "Torre de Karin", "El camino hacia el cielo", rgb(190, 235, 255), y = {150, 330}},
	{-1282, 735, 34, "Cueva de Cristales", "Un secreto detrás del agua", rgb(120, 220, 255), y = {-20, 40}},
	{70, 78, 26, "Altar del Dragón", "Siete esferas, un deseo", rgb(255, 170, 60)},
	{0, 0, 48, "Plaza de Entrenamiento", "Aquí empieza todo", rgb(255, 190, 70)},
	{1140, -725, 250, "Dojo de los Cerezos", "Respira. Escucha. Golpea.", rgb(255, 150, 205)},
	{1950, -1600, 360, "Páramo de los Ecos", "Aquí nadie oye tus golpes", rgb(230, 170, 110)},
	{1060, 1140, 135, "Isla del Torneo", "Solo uno queda en pie", rgb(255, 90, 80)},
	{-265, 1245, 68, "Granja del Molino", "Rábanos que dan ganas de volar", rgb(255, 214, 110)},
	{-100, 1240, 72, "Pueblo Cápsula", "Casas redondas, gente tranquila", rgb(130, 200, 255)},
	{-1560, -145, 100, "Kame House", "Una casita en medio del mar", rgb(255, 160, 150)},
	{1550, 60, 235, "Ciudad del Este", "Rascacielos, tráfico y algún que otro guerrero", rgb(150, 200, 235), y = {-10, 260}},
	{-645, -1765, 245, "Zona Rocosa", "Aquí nadie te oirá pelear", rgb(235, 170, 110), y = {-10, 160}},
	{-1050, 1420, 290, "Isla Nevada", "Aquí el verano pasa de largo", rgb(170, 225, 255)},
	{-1280, 735, 125, "La Gran Cascada", "Dicen que detrás brilla algo azul", rgb(130, 215, 255)},
	-- (guardado en ServerStorage.Namek_guardado) {185, 497, 95, "Isla Namek", "Un pedazo de otro planeta", rgb(110, 235, 180)},
	{385, -1000, 85, "Nave Invasora", "Los soldados no están de visita", rgb(200, 120, 255)},
	{318, -1222, 92, "Volcán Dormido", "Duerme... con un ojo abierto", rgb(255, 130, 60), y = {-20, 130}},
	{120, -1130, 480, "Desierto del Gran Mono", "No mires la luna llena", rgb(255, 170, 110)},
	{-100, 1310, 400, "Isla del Pueblo", "Colinas, viento y olor a pan", rgb(150, 215, 140)},
	{270, 250, 110, "Lago del Valle", "El agua más quieta de la Tierra", rgb(120, 205, 235)},
	{-340, -300, 210, "Picos del Oeste", "El eco repite cada golpe", rgb(235, 165, 120), y = {-10, 260}},
	{0, 0, 640, "Valle Central", "Todas las aventuras salen de aquí", rgb(190, 225, 130), y = {-10, 200}},
}

local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")
local player = Players.LocalPlayer

local gui = Instance.new("ScreenGui")
gui.Name, gui.ResetOnSpawn, gui.IgnoreGuiInset, gui.DisplayOrder, gui.Enabled = "NombreZona", false, true, 2, true
gui.Parent = player:WaitForChild("PlayerGui")
local box = Instance.new("CanvasGroup")
box.AnchorPoint, box.Position, box.Size = Vector2.new(0.5, 0), UDim2.fromScale(0.5, 0.13), UDim2.fromOffset(760, 110)
box.BackgroundTransparency, box.GroupTransparency, box.Visible = 1, 1, false
box.Parent = gui
local scale = Instance.new("UIScale")
scale.Parent = box
local title = Instance.new("TextLabel")
title.Size, title.BackgroundTransparency = UDim2.new(1, 0, 0, 62), 1
title.Font, title.TextSize, title.TextColor3 = Enum.Font.Oswald, 46, rgb(255, 250, 240)
title.Parent = box
local stroke = Instance.new("UIStroke")
stroke.Thickness, stroke.Color = 1.2, rgb(10, 12, 16)
stroke.Parent = title
local line = Instance.new("Frame")
line.AnchorPoint, line.Position, line.BorderSizePixel = Vector2.new(0.5, 0), UDim2.new(0.5, 0, 0, 66), 0
line.BackgroundTransparency = 1
local trazo = Instance.new("ImageLabel")
trazo.AnchorPoint, trazo.Position, trazo.Size = Vector2.new(0.5, 0.5), UDim2.fromScale(0.5, 0.5), UDim2.new(1, 0, 0, 12)
trazo.Image, trazo.ImageColor3, trazo.BackgroundTransparency = "rbxassetid://79382229666719", rgb(226, 84, 24), 1
trazo.Parent = line
line.Parent = box
local grad = Instance.new("UIGradient")
grad.Transparency = NumberSequence.new({NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.3, 0), NumberSequenceKeypoint.new(0.7, 0), NumberSequenceKeypoint.new(1, 1)})
grad.Parent = line
local sub = Instance.new("TextLabel")
sub.Position, sub.Size, sub.BackgroundTransparency = UDim2.fromOffset(0, 74), UDim2.new(1, 0, 0, 24), 1
sub.Font, sub.TextSize, sub.TextColor3 = Enum.Font.TitilliumWeb, 19, rgb(255, 246, 230)
sub.Parent = box
local st2 = stroke:Clone()
st2.Thickness = 1
st2.Parent = sub

local run = 0
local function show(z)
	run += 1
	local mine = run
	local cam = workspace.CurrentCamera
	scale.Scale = math.clamp(cam.ViewportSize.Y / 760, 0.52, 1.15)
	title.Text, sub.Text, line.BackgroundColor3 = z[4], z[5], z[6]
	title.TextColor3 = rgb(240, 232, 214)
	box.Visible = true
	box.GroupTransparency = 1
	line.Size = UDim2.fromOffset(20, 3)
	title.Position = UDim2.fromOffset(0, 14)
	local out = TweenInfo.new(0.5, Enum.EasingStyle.Quint, Enum.EasingDirection.Out)
	TweenService:Create(box, TweenInfo.new(0.35), {GroupTransparency = 0}):Play()
	TweenService:Create(title, out, {Position = UDim2.fromOffset(0, 0)}):Play()
	TweenService:Create(line, TweenInfo.new(0.9, Enum.EasingStyle.Quint, Enum.EasingDirection.Out), {Size = UDim2.fromOffset(460, 3)}):Play()
	task.wait(3)
	if mine ~= run then return end
	TweenService:Create(box, TweenInfo.new(0.7), {GroupTransparency = 1}):Play()
	task.wait(0.75)
	if mine == run then box.Visible = false end
end

local function zoneAt(p)
	for _, z in ipairs(ZONAS) do
		local low, high = z.y and z.y[1] or -60, z.y and z.y[2] or 90
		if p.Y >= low and p.Y <= high and (not z.max or p.Z < z.max) and (p.X - z[1]) ^ 2 + (p.Z - z[2]) ^ 2 < z[3] ^ 2 then return z end
	end
end

local current, seen = nil, {}
task.wait(6) -- que termine la pantalla de carga
while true do
	local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
	local cam = workspace.CurrentCamera
	if root and cam and cam.CameraType ~= Enum.CameraType.Scriptable then -- nunca durante una cinemática
		local z = zoneAt(root.Position)
		if z ~= current then
			current = z
			if z and os.clock() - (seen[z] or -999) > REPETIR then
				task.wait(0.4) -- pasar rozando el borde no cuenta
				if root.Parent and zoneAt(root.Position) == z then
					seen[z] = os.clock()
					task.spawn(show, z)
				else
					current = nil
				end
			end
		end
	end
	task.wait(0.3)
end
