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
box.AnchorPoint, box.Position, box.Size = Vector2.new(0.5, 0), UDim2.fromScale(0.5, 0.13), UDim2.fromOffset(760, 130)
box.BackgroundTransparency, box.GroupTransparency, box.Visible = 1, 1, false
box.Parent = gui
local scale = Instance.new("UIScale")
scale.Parent = box
local Tinta = require(script.Parent:WaitForChild("Kamehameha"):WaitForChild("Tinta"))
local TITULO = Font.new("rbxasset://fonts/families/Oswald.json", Enum.FontWeight.Bold)
-- el brochazo se pinta de izquierda a derecha (la ventana se abre y el dibujo no se mueve)
local ventana = Instance.new("Frame")
ventana.BackgroundTransparency, ventana.ClipsDescendants, ventana.Parent = 1, true, box
local brocha = Tinta.img(Tinta.PLANO, Tinta.INK, {ImageTransparency = 1, AnchorPoint = Vector2.zero, Position = UDim2.fromOffset(0, 0)}, ventana)
local ventana2 = ventana:Clone()
ventana2:ClearAllChildren()
ventana2.Parent = box
local raya = Tinta.img(Tinta.PLANO, Tinta.NARANJA, {AnchorPoint = Vector2.zero, Position = UDim2.fromOffset(0, 0)}, ventana2)
local title = Instance.new("TextLabel")
title.Size, title.BackgroundTransparency, title.ZIndex = UDim2.new(1, 0, 0, 84), 1, 3
title.FontFace, title.TextSize, title.TextColor3 = TITULO, 46, Tinta.HUESO
local borde = Instance.new("UIStroke")
borde.Thickness, borde.Color, borde.Parent = 1.2, Tinta.INK, title
title.Parent = box
local sub = Instance.new("TextLabel")
sub.Size, sub.BackgroundTransparency, sub.ZIndex = UDim2.new(1, 0, 0, 26), 1, 3
sub.FontFace, sub.TextColor3 = Font.new("rbxasset://fonts/families/TitilliumWeb.json", Enum.FontWeight.Bold), Tinta.HUESO
sub.Parent = box
local stroke = Instance.new("UIStroke")
stroke.Thickness, stroke.Color, stroke.Parent = 1.4, Tinta.INK, sub

local run = 0
local function show(z)
	run += 1
	local mine = run
	local alto = workspace.CurrentCamera.ViewportSize.Y
	scale.Scale = math.clamp(alto / 760, 0.58, 1.15)
	title.Text, sub.Text = Tinta.mayus(z[4]), z[5]
	sub.TextSize = alto < 500 and 25 or 20 -- en el celular la frase se leía muy pequeña
	box.Visible, box.GroupTransparency = true, 0
	local largo = math.min(title.TextBounds.X + 150, 760)
	local x = 380 - largo / 2
	ventana.Position, ventana.Size, brocha.Size = UDim2.fromOffset(x, 0), UDim2.fromOffset(0, 84), UDim2.fromOffset(largo, 84)
	ventana2.Position, ventana2.Size, raya.Size = UDim2.fromOffset(380 - largo * 0.3, 76), UDim2.fromOffset(0, 2), UDim2.fromOffset(largo * 0.6, 2)
	title.Position, title.TextTransparency = UDim2.fromOffset(-70, 0), 1
	sub.Position, sub.TextTransparency, stroke.Transparency, borde.Transparency = UDim2.fromOffset(40, 88), 1, 1, 1
	Tinta.tw(borde, {Transparency = 0.5}, 0.5, nil, nil, 0.12)
	Tinta.tw(ventana, {Size = UDim2.fromOffset(largo, 84)}, 0.45)
	Tinta.tw(title, {Position = UDim2.fromOffset(0, 0), TextTransparency = 0}, 0.6, nil, nil, 0.12)
	Tinta.tw(ventana2, {Size = UDim2.fromOffset(largo * 0.6, 2)}, 0.5, nil, nil, 0.3)
	Tinta.tw(sub, {Position = UDim2.fromOffset(0, 88), TextTransparency = 0}, 0.5, nil, nil, 0.4)
	Tinta.tw(stroke, {Transparency = 0.4}, 0.5, nil, nil, 0.4)
	task.wait(3.2)
	if mine ~= run then return end
	Tinta.tw(box, {GroupTransparency = 1}, 0.5, Enum.EasingStyle.Quad)
	task.wait(0.55)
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
