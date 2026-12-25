--[[
VolcanVivo (LocalScript): brasas y pequeñas erupciones en el volcán (Mapa.Volcan). Solo es imagen.
Lo que quema es el Script de servidor LavaQuema. Para quitarlo, pon ACTIVO = false.
]]
local ACTIVO = true
if not ACTIVO then return end

local CFG = require(game:GetService("ReplicatedStorage"):WaitForChild("KamehamehaConfig"))
local mult = CFG.MULT -- sigue al modo de gráficos
local rgb = Color3.fromRGB
local lava = workspace:WaitForChild("Mapa"):WaitForChild("Volcan", 60)
lava = lava and lava:WaitForChild("Lava", 60)
if not lava then return end
local crater = lava:WaitForChild("LuzCrater")
local light = crater:WaitForChild("PointLight")

local function sparks(parent, size, speed, life, spread, gravity)
	local e = Instance.new("ParticleEmitter")
	e.Texture = "rbxasset://textures/particles/sparkles_main.dds"
	e.Color = ColorSequence.new(rgb(255, 210, 110), rgb(255, 70, 20))
	e.Size = NumberSequence.new(size, 0)
	e.Lifetime, e.Speed, e.SpreadAngle = life, speed, Vector2.new(spread, spread)
	e.Acceleration, e.LightEmission, e.LightInfluence = Vector3.new(0, gravity, 0), 1, 0
	e.Rate, e.Parent = 0, parent
	return e
end
local embers = sparks(crater, 0.9, NumberRange.new(8, 18), NumberRange.new(2.5, 4.5), 38, 1.5)
local burst = sparks(crater, 2.6, NumberRange.new(38, 62), NumberRange.new(1.8, 2.8), 26, -38)
local pool = Instance.new("Attachment")
pool.Parent = lava
pool.WorldPosition = lava:WaitForChild("R20").WorldPosition
local low = sparks(pool, 0.6, NumberRange.new(3, 8), NumberRange.new(1.5, 3), 70, 1)

local base, nextBurst = nil, os.clock() + 8
while true do
	local cam = workspace.CurrentCamera
	local d = cam and (cam.CFrame.Position - crater.WorldPosition).Magnitude or 1e4
	embers.Rate = d < 420 and 14 * mult or 0
	low.Rate = d < 260 and 9 * mult or 0
	if d < 520 and os.clock() > nextBurst then
		nextBurst = os.clock() + 14 + math.random() * 16
		base = light.Brightness
		for _ = 1, 5 do -- cinco golpes seguidos de lava
			burst:Emit(math.floor(26 * mult))
			light.Brightness = base * 2.2
			task.wait(0.14)
		end
		for i = 1, 12 do
			light.Brightness = base * (2.2 - 1.2 * i / 12)
			task.wait(0.05)
		end
		light.Brightness = base
	end
	task.wait(0.4)
end
