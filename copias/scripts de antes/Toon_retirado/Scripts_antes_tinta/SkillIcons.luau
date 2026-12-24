--[[
Kamehameha / SkillIcons.lua  (ModuleScript)
El icono de cada técnica: un medallón oscuro con el dibujo encendido en el color de la técnica.

SkillIcons.draw(parent, scale, id, color) -> holder

Los dibujos van en una sola imagen (HOJA) de 8 x 8 casillas de 128 px, en el orden de ORDEN:
cada técnica ocupa dos casillas seguidas, el resplandor y el dibujo, ambas en blanco para teñirlas.
Una técnica que no esté en ORDEN usa una esfera de ki.
]]

local SkillIcons = {}

local HOJA, CASILLA = "rbxassetid://138031905683026", 128
local ORDEN = {"kamehameha", "genkidama", "kiblast", "masenko", "death_beam", "galick_gun", "final_flash", "spirit_sword", "big_bang", "dragon_fist",
	"final_explosion", "afterimage", "instant_transmission", "dash", "slow_fall", "rising_kick", "air_combo", "grab_throw", "interrupt", "ki_barrier",
	"counter", "regeneration", "ki_charge", "fly", "potential_unleashed", "kaioken", "ssj", "ssj2", "ssj3", "ssg", "ssb", "ui"}
local NUM = {}
for i, id in ipairs(ORDEN) do NUM[id] = i - 1 end

function SkillIcons.has(id) return NUM[id] ~= nil end

local BLACK, WHITE = Color3.new(0, 0, 0), Color3.new(1, 1, 1)
local CENTER = Vector2.new(0.5, 0.5)

local function round(o)
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(0.5, 0)
	c.Parent = o
end

local GLOW = "rbxassetid://99460286821467"  -- halo suave
local FLARE = "rbxassetid://101962640702037" -- destello

local function new(class, props, p)
	local o = Instance.new(class)
	for k, v in pairs(props) do o[k] = v end
	o.Parent = p
	return o
end
local function glow(p, x, y, d, col, tr, z, img)
	return new("ImageLabel", {AnchorPoint = CENTER, Position = UDim2.fromScale(x, y), Size = UDim2.fromScale(d, d), BackgroundTransparency = 1, Image = img or GLOW,
		ImageColor3 = col, ImageTransparency = tr, ZIndex = z or 1}, p)
end

-- Mancha de luz redonda y suave: círculos translúcidos uno dentro de otro (de fuera a dentro, hacia x2,y2)
local function soft(p, x, y, d, x2, y2, d2, col, tr, z, n)
	n = n or 7
	for i = 0, n - 1 do
		local k = i / (n - 1)
		round(new("Frame", {AnchorPoint = CENTER, Position = UDim2.fromScale(x + (x2 - x) * k, y + (y2 - y) * k), Size = UDim2.fromScale(d + (d2 - d) * k, d + (d2 - d) * k),
			BackgroundColor3 = col, BackgroundTransparency = tr, BorderSizePixel = 0, ZIndex = z}, p))
	end
end

function SkillIcons.draw(parent, scale, id, color)
	local night = Color3.fromRGB(7, 8, 13)
	local holder = new("Frame", {Name = "Icono", AnchorPoint = CENTER, Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(scale, scale),
		BackgroundColor3 = WHITE, BorderSizePixel = 0}, nil)
	round(holder)
	new("UIAspectRatioConstraint", {}, holder)
	new("UIGradient", {Rotation = 70, Color = ColorSequence.new({ColorSequenceKeypoint.new(0, color:Lerp(night, 0.78)), ColorSequenceKeypoint.new(0.45, color:Lerp(night, 0.95)),
		ColorSequenceKeypoint.new(1, color:Lerp(night, 0.6))})}, holder)
	glow(holder, 0.5, 0.55, 1, color, 0.5, 1) -- energía al fondo
	local rim = new("UIStroke", {Color = WHITE, Thickness = 1.6}, holder)
	new("UIGradient", {Rotation = 60, Color = ColorSequence.new({ColorSequenceKeypoint.new(0, color:Lerp(WHITE, 0.6)), ColorSequenceKeypoint.new(0.45, color:Lerp(night, 0.45)),
		ColorSequenceKeypoint.new(1, color)})}, rim)

	local n = NUM[id]
	if n then
		local function cell(k, col, tr, z)
			return new("ImageLabel", {AnchorPoint = CENTER, Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(0.8, 0.8), BackgroundTransparency = 1, Image = HOJA,
				ImageRectSize = Vector2.new(CASILLA, CASILLA), ImageRectOffset = Vector2.new(k % 8, k // 8) * CASILLA, ImageColor3 = col, ImageTransparency = tr, ZIndex = z}, holder)
		end
		cell(n * 2, color, 0.1, 2)
		local art = cell(n * 2 + 1, WHITE, 0, 3)
		new("UIGradient", {Rotation = 75, Color = ColorSequence.new({ColorSequenceKeypoint.new(0, WHITE), ColorSequenceKeypoint.new(0.45, color:Lerp(WHITE, 0.82)),
			ColorSequenceKeypoint.new(1, color:Lerp(WHITE, 0.35))})}, art)
	else
		glow(holder, 0.5, 0.5, 0.9, color, 0.1, 2)
		round(new("Frame", {AnchorPoint = CENTER, Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(0.34, 0.34), BackgroundColor3 = color:Lerp(WHITE, 0.85), BorderSizePixel = 0, ZIndex = 3}, holder))
		glow(holder, 0.5, 0.5, 0.95, color:Lerp(WHITE, 0.55), 0.15, 4, FLARE)
	end
	-- reflejo del borde de arriba
	local top = new("Frame", {Size = UDim2.fromScale(1, 1), BackgroundColor3 = WHITE, BorderSizePixel = 0, ZIndex = 8}, holder)
	round(top)
	new("UIGradient", {Rotation = 90, Transparency = NumberSequence.new({NumberSequenceKeypoint.new(0, 0.86), NumberSequenceKeypoint.new(0.35, 1), NumberSequenceKeypoint.new(1, 1)})}, top)
	holder.Parent = parent
	return holder
end

-- Esfera del dragón con `n` estrellas (1-7): cristal ámbar con la luz atravesándolo
function SkillIcons.ball(parent, n)
	local b = new("Frame", {Name = "Esfera", AnchorPoint = CENTER, Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1}, parent)
	round(b)
	new("UIAspectRatioConstraint", {}, b)
	local body = new("Frame", {Name = "Cristal", Size = UDim2.fromScale(1, 1), BackgroundColor3 = WHITE, BorderSizePixel = 0}, b)
	round(body)
	new("UIGradient", {Rotation = 62, Color = ColorSequence.new({ColorSequenceKeypoint.new(0, Color3.fromRGB(150, 58, 6)), ColorSequenceKeypoint.new(0.45, Color3.fromRGB(206, 96, 12)),
		ColorSequenceKeypoint.new(0.8, Color3.fromRGB(236, 142, 32)), ColorSequenceKeypoint.new(1, Color3.fromRGB(150, 60, 8))})}, body)
	soft(body, 0.5, 0.5, 0.96, 0.64, 0.7, 0.24, Color3.fromRGB(255, 176, 52), 0.87, 1, 10) -- la luz que sale por el lado contrario
	soft(body, 0.36, 0.32, 0.56, 0.3, 0.24, 0.16, Color3.fromRGB(255, 232, 190), 0.92, 4, 7) -- reflejo ancho
	local ring = n >= 6 and n - 1 or n -- con 6 y 7, una va en el centro
	local size = n == 1 and 0.36 or (n <= 3 and 0.26 or 0.21)
	local r = n == 1 and 0 or (n <= 3 and 0.16 or 0.21)
	local function star(x, y)
		for i, c in ipairs({{0.018, Color3.fromRGB(255, 190, 90), 0.55}, {0, Color3.fromRGB(150, 14, 10), 0.08}}) do -- borde iluminado y estrella hundida
			new("TextLabel", {AnchorPoint = CENTER, Position = UDim2.fromScale(x + c[1], y + c[1]), Size = UDim2.fromScale(size, size), BackgroundTransparency = 1,
				Text = "★", TextScaled = true, Font = Enum.Font.GothamBold, TextColor3 = c[2], TextTransparency = c[3], ZIndex = 1 + i}, body)
		end
	end
	for i = 0, ring - 1 do
		local a = -math.pi / 2 + i / ring * math.pi * 2 + ((n == 2 and math.pi / 2) or (n == 4 and math.pi / 4) or 0)
		star(0.5 + math.cos(a) * r, 0.5 + math.sin(a) * r)
	end
	if n >= 6 then star(0.5, 0.5) end
	soft(body, 0.29, 0.23, 0.15, 0.285, 0.225, 0.07, WHITE, 0.45, 5, 4) -- brillo de la luz
	new("UIStroke", {Color = Color3.fromRGB(70, 22, 2), Thickness = 1.5, Transparency = 0.35}, body) -- borde oscuro del cristal
	return b
end

return SkillIcons
