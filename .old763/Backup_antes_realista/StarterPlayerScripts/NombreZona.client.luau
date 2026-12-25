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
	{-170, -430, 95, "Templo del Cielo", "Donde el aire es tan fino como la paciencia", rgb(255, 150, 170), y = {330, 600}},
	{-154, -408, 45, "Torre de Karin", "El camino hacia el cielo", rgb(190, 235, 255), y = {150, 330}},
	{-642, 335, 34, "Cueva de Cristales", "Un secreto detrás del agua", rgb(120, 220, 255), y = {-20, 40}},
	{70, 78, 26, "Altar del Dragón", "Siete esferas, un deseo", rgb(255, 170, 60)},
	{0, 0, 48, "Plaza de Entrenamiento", "Aquí empieza todo", rgb(255, 190, 70)},
	{420, 60, 80, "Dojo de los Cerezos", "Respira. Escucha. Golpea.", rgb(255, 150, 205)},
	{260, 60, 68, "Arena del Torneo", "Solo uno queda en pie", rgb(255, 90, 80)},
	{-165, 245, 68, "Granja del Molino", "Rábanos que dan ganas de volar", rgb(255, 214, 110)},
	{0, 240, 72, "Pueblo Cápsula", "Casas redondas, gente tranquila", rgb(130, 200, 255)},
	{-523, 55, 72, "Isla de la Playa", "Sol, palmeras y un maestro de vacaciones", rgb(255, 160, 190)},
	{-165, 500, 92, "Claro Nevado", "Aquí el verano pasa de largo", rgb(170, 225, 255)},
	{-585, 320, 75, "La Gran Cascada", "Dicen que detrás brilla algo azul", rgb(130, 215, 255)},
	{185, 497, 95, "Valle Namek", "Un pedazo de otro planeta", rgb(110, 235, 180)},
	{385, -200, 85, "Nave Invasora", "Los soldados no están de visita", rgb(200, 120, 255)},
	{-140, 10, 62, "Pradera de los Dinosaurios", "Son mansos... casi siempre", rgb(160, 230, 110)},
	{318, -422, 92, "Volcán Dormido", "Duerme... con un ojo abierto", rgb(255, 130, 60), y = {-20, 130}},
	{40, -300, 300, "Desierto del Gran Mono", "No mires la luna llena", rgb(255, 170, 110), max = -115},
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
title.Font, title.TextSize, title.TextColor3 = Enum.Font.Bangers, 54, rgb(255, 250, 240)
title.Parent = box
local stroke = Instance.new("UIStroke")
stroke.Thickness, stroke.Color = 3.5, rgb(40, 22, 20)
stroke.Parent = title
local line = Instance.new("Frame")
line.AnchorPoint, line.Position, line.BorderSizePixel = Vector2.new(0.5, 0), UDim2.new(0.5, 0, 0, 66), 0
line.BackgroundColor3 = Color3.new(1, 1, 1)
line.Parent = box
local grad = Instance.new("UIGradient")
grad.Transparency = NumberSequence.new({NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.3, 0), NumberSequenceKeypoint.new(0.7, 0), NumberSequenceKeypoint.new(1, 1)})
grad.Parent = line
local sub = Instance.new("TextLabel")
sub.Position, sub.Size, sub.BackgroundTransparency = UDim2.fromOffset(0, 74), UDim2.new(1, 0, 0, 24), 1
sub.Font, sub.TextSize, sub.TextColor3 = Enum.Font.GothamBold, 17, rgb(255, 246, 230)
sub.Parent = box
local st2 = stroke:Clone()
st2.Thickness = 1.8
st2.Parent = sub

local run = 0
local function show(z)
	run += 1
	local mine = run
	local cam = workspace.CurrentCamera
	scale.Scale = math.clamp(cam.ViewportSize.Y / 760, 0.52, 1.15)
	title.Text, sub.Text, line.BackgroundColor3 = z[4], z[5], z[6]
	title.TextColor3 = rgb(255, 252, 244):Lerp(z[6], 0.22)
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
