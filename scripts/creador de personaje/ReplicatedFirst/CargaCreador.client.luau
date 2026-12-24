-- Tapa la pantalla con la foto del juego y Shenlong encendiéndose hasta que se abre el creador (nunca más de 25 s)
local RF = game:GetService("ReplicatedFirst")
local Tinta = require(RF:WaitForChild("Tinta"))
local TS = game:GetService("TweenService")
local pg = game:GetService("Players").LocalPlayer:WaitForChild("PlayerGui")
local g = Instance.new("ScreenGui")
g.Name, g.ScreenInsets, g.DisplayOrder, g.IgnoreGuiInset, g.ResetOnSpawn = "PantallaCarga", Enum.ScreenInsets.None, 10000, true, false
local f = Instance.new("ImageLabel")
f.Size, f.Image, f.ScaleType, f.BackgroundColor3, f.BorderSizePixel = UDim2.fromScale(1, 1), "rbxassetid://70719850324588", Enum.ScaleType.Crop, Color3.fromRGB(18, 16, 14), 0
f.ImageColor3 = Color3.fromRGB(170, 160, 160)
f.Parent = g
local t = Instance.new("TextLabel")
t.AnchorPoint, t.Position, t.Size, t.BackgroundTransparency = Vector2.new(0, 1), UDim2.fromScale(0.05, 0.7), UDim2.fromScale(0.8, 0.09), 1
t.Text, t.TextScaled, t.TextColor3, t.TextXAlignment = "CARGANDO", true, Color3.fromRGB(240, 232, 214), Enum.TextXAlignment.Left
t.FontFace = Font.new("rbxasset://fonts/families/Oswald.json", Enum.FontWeight.Bold)
t.Parent = f
g.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
local dragon = Tinta.carga({AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.fromScale(0.5, 0.95), Size = UDim2.fromScale(0.92, 0.3)}, nil, f)
g.Parent = pg
RF:RemoveDefaultLoadingScreen()
dragon.marco.Visible = false
task.spawn(function() -- llega volando en cuanto su dibujo está listo
	local d = Instance.new("ImageLabel")
	d.Image = Tinta.SHENNADA
	pcall(function() game:GetService("ContentProvider"):PreloadAsync({d}) end)
	dragon.llega()
end)
dragon.pon(0.85, 6) -- avanza mientras llega todo; la cabeza se enciende cuando de verdad está listo
pg:WaitForChild("CreadorPersonaje", 25)
dragon.pon(1, 0.8)
task.wait(1.5)
t.Visible = false
Tinta.tw(dragon.marco, {Position = UDim2.fromScale(1.7, 0.95)}, 0.7, Enum.EasingStyle.Quad, Enum.EasingDirection.In) -- y sigue de largo
local w = TS:Create(f, TweenInfo.new(0.7), {ImageTransparency = 1, BackgroundTransparency = 1})
w:Play()
w.Completed:Wait()
g:Destroy()
