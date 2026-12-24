-- Tapa la pantalla con la foto del juego hasta que se abre el creador (nunca más de 25 s)
local RF = game:GetService("ReplicatedFirst")
local TS = game:GetService("TweenService")
local pg = game:GetService("Players").LocalPlayer:WaitForChild("PlayerGui")
local g = Instance.new("ScreenGui")
g.Name, g.ScreenInsets, g.DisplayOrder, g.IgnoreGuiInset, g.ResetOnSpawn = "PantallaCarga", Enum.ScreenInsets.None, 10000, true, false
local f = Instance.new("ImageLabel")
f.Size, f.Image, f.ScaleType, f.BackgroundColor3, f.BorderSizePixel = UDim2.fromScale(1, 1), "rbxassetid://70719850324588", Enum.ScaleType.Crop, Color3.fromRGB(20, 12, 12), 0
f.ImageColor3 = Color3.fromRGB(170, 160, 160)
f.Parent = g
local t = Instance.new("TextLabel")
t.AnchorPoint, t.Position, t.Size, t.BackgroundTransparency = Vector2.new(0, 1), UDim2.fromScale(0.05, 0.92), UDim2.fromScale(0.8, 0.09), 1
t.Text, t.TextScaled, t.TextColor3, t.TextXAlignment = "PREPARANDO A TU GUERRERO…", true, Color3.fromRGB(240, 234, 220), Enum.TextXAlignment.Left
t.FontFace = Font.new("rbxasset://fonts/families/Oswald.json", Enum.FontWeight.Bold)
t.Parent = f
g.Parent = pg
RF:RemoveDefaultLoadingScreen()
pg:WaitForChild("CreadorPersonaje", 25)
task.wait(1)
t.Visible = false
local w = TS:Create(f, TweenInfo.new(0.7), {ImageTransparency = 1, BackgroundTransparency = 1})
w:Play()
w.Completed:Wait()
g:Destroy()
