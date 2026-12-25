--[[
Kamehameha / SkillIcons.lua  (ModuleScript)
Un dibujo propio para cada técnica, hecho con Frames (sin imágenes que subir).

SkillIcons.draw(parent, scale, id, color) -> holder

Cada icono es una lista de trazos en un cuadro de 0 a 1 (0,0 = arriba a la izquierda):
  {"L", x1, y1, x2, y2, grosor}   línea con puntas redondas
  {"C", x, y, radio}              círculo relleno
  {"R", x, y, radio}              anillo
  {"D", x, y, radio}              círculo del color del fondo (recorta)
  {"T", x, y, alto, texto}        texto corto
Una técnica sin dibujo usa la esfera de ki. Para añadir uno: una entrada en ICONS.
]]

local SkillIcons = {}

local function rays(r1, r2, n, w, list)
	list = list or {}
	for i = 0, n - 1 do
		local a = i / n * math.pi * 2
		table.insert(list, {"L", 0.5 + math.cos(a) * r1, 0.5 + math.sin(a) * r1, 0.5 + math.cos(a) * r2, 0.5 + math.sin(a) * r2, w})
	end
	return list
end
-- cabeza con pelo en punta (transformaciones) + detalles propios de cada forma
local function hair(extra)
	local list = {{"C", 0.5, 0.57, 0.23},
		{"L", 0.5, 0.45, 0.5, 0.3, 0.2}, {"L", 0.5, 0.3, 0.5, 0.15, 0.09}, -- cada punta: base ancha y extremo fino
		{"L", 0.4, 0.47, 0.33, 0.33, 0.17}, {"L", 0.33, 0.33, 0.27, 0.21, 0.08},
		{"L", 0.6, 0.47, 0.67, 0.33, 0.17}, {"L", 0.67, 0.33, 0.73, 0.21, 0.08},
		{"L", 0.36, 0.56, 0.24, 0.47, 0.15}, {"L", 0.24, 0.47, 0.15, 0.4, 0.07},
		{"L", 0.64, 0.56, 0.76, 0.47, 0.15}, {"L", 0.76, 0.47, 0.85, 0.4, 0.07},
		{"D", 0.5, 0.67, 0.15}} -- la cara
	for _, e in ipairs(extra or {}) do table.insert(list, e) end
	return list
end

local ICONS = {
	-- ki
	kamehameha = {{"C", 0.3, 0.5, 0.16}, {"L", 0.3, 0.5, 0.84, 0.5, 0.17}, {"L", 0.54, 0.31, 0.8, 0.31, 0.05}, {"L", 0.54, 0.69, 0.8, 0.69, 0.05}},
	genkidama = {{"C", 0.5, 0.36, 0.23}, {"L", 0.5, 0.88, 0.27, 0.66, 0.08}, {"L", 0.5, 0.88, 0.73, 0.66, 0.08}},
	kiblast = {{"C", 0.27, 0.69, 0.08}, {"C", 0.48, 0.51, 0.11}, {"C", 0.73, 0.3, 0.14}},
	masenko = {{"L", 0.2, 0.24, 0.42, 0.5, 0.09}, {"L", 0.2, 0.76, 0.42, 0.5, 0.09}, {"L", 0.42, 0.5, 0.85, 0.5, 0.13}},
	death_beam = {{"C", 0.25, 0.7, 0.1}, {"L", 0.25, 0.7, 0.82, 0.25, 0.05}},
	galick_gun = {{"L", 0.22, 0.22, 0.22, 0.78, 0.08}, {"L", 0.42, 0.5, 0.76, 0.5, 0.3}},
	-- ultimates
	final_flash = {{"C", 0.24, 0.28, 0.1}, {"C", 0.24, 0.72, 0.1}, {"L", 0.24, 0.28, 0.48, 0.5, 0.07}, {"L", 0.24, 0.72, 0.48, 0.5, 0.07}, {"L", 0.5, 0.5, 0.82, 0.5, 0.2}},
	spirit_sword = {{"L", 0.32, 0.68, 0.8, 0.2, 0.1}, {"L", 0.24, 0.56, 0.44, 0.76, 0.07}, {"L", 0.32, 0.68, 0.2, 0.8, 0.07}},
	big_bang = rays(0.27, 0.38, 8, 0.07, {{"C", 0.5, 0.5, 0.18}}),
	dragon_fist = {{"L", 0.64, 0.45, 0.64, 0.55, 0.36}, {"L", 0.16, 0.34, 0.36, 0.34, 0.06}, {"L", 0.12, 0.5, 0.36, 0.5, 0.06}, {"L", 0.16, 0.66, 0.36, 0.66, 0.06}},
	final_explosion = rays(0.32, 0.41, 12, 0.05, {{"R", 0.5, 0.5, 0.23}, {"C", 0.5, 0.5, 0.1}}),
	-- evasivas
	afterimage = {{"C", 0.35, 0.3, 0.1}, {"L", 0.35, 0.53, 0.35, 0.72, 0.18}, {"R", 0.67, 0.3, 0.08}, {"L", 0.67, 0.5, 0.67, 0.78, 0.05}},
	instant_transmission = {{"R", 0.22, 0.5, 0.09}, {"L", 0.38, 0.5, 0.43, 0.5, 0.07}, {"L", 0.53, 0.5, 0.58, 0.5, 0.07}, {"C", 0.77, 0.5, 0.13}},
	dash = {{"L", 0.26, 0.26, 0.46, 0.5, 0.09}, {"L", 0.46, 0.5, 0.26, 0.74, 0.09}, {"L", 0.54, 0.26, 0.74, 0.5, 0.09}, {"L", 0.74, 0.5, 0.54, 0.74, 0.09}},
	slow_fall = {{"L", 0.26, 0.28, 0.74, 0.28, 0.14}, {"L", 0.26, 0.32, 0.5, 0.68, 0.04}, {"L", 0.74, 0.32, 0.5, 0.68, 0.04}, {"C", 0.5, 0.74, 0.1}},
	-- combate
	rising_kick = {{"L", 0.5, 0.8, 0.5, 0.24, 0.1}, {"L", 0.5, 0.22, 0.28, 0.45, 0.09}, {"L", 0.5, 0.22, 0.72, 0.45, 0.09}},
	air_combo = {{"L", 0.2, 0.68, 0.32, 0.32, 0.07}, {"L", 0.36, 0.68, 0.48, 0.32, 0.07}, {"L", 0.52, 0.68, 0.64, 0.32, 0.07}, {"L", 0.68, 0.68, 0.8, 0.32, 0.07}},
	grab_throw = {{"R", 0.32, 0.64, 0.13}, {"L", 0.46, 0.52, 0.76, 0.26, 0.08}, {"L", 0.76, 0.26, 0.56, 0.26, 0.07}, {"L", 0.76, 0.26, 0.74, 0.46, 0.07}},
	interrupt = {{"R", 0.5, 0.5, 0.27}, {"L", 0.33, 0.67, 0.67, 0.33, 0.09}},
	-- defensa
	ki_barrier = {{"R", 0.5, 0.5, 0.33}, {"C", 0.5, 0.36, 0.09}, {"L", 0.5, 0.56, 0.5, 0.66, 0.17}},
	counter = {{"L", 0.22, 0.36, 0.76, 0.36, 0.07}, {"L", 0.76, 0.36, 0.62, 0.22, 0.07}, {"L", 0.24, 0.64, 0.78, 0.64, 0.07}, {"L", 0.24, 0.64, 0.38, 0.78, 0.07}},
	regeneration = {{"L", 0.5, 0.26, 0.5, 0.74, 0.17}, {"L", 0.26, 0.5, 0.74, 0.5, 0.17}},
	-- power ups
	ki_charge = {{"L", 0.58, 0.18, 0.36, 0.52, 0.1}, {"L", 0.36, 0.52, 0.64, 0.48, 0.1}, {"L", 0.64, 0.48, 0.42, 0.82, 0.1}},
	fly = {{"L", 0.5, 0.26, 0.22, 0.52, 0.09}, {"L", 0.5, 0.26, 0.78, 0.52, 0.09}, {"L", 0.5, 0.52, 0.3, 0.72, 0.08}, {"L", 0.5, 0.52, 0.7, 0.72, 0.08}},
	potential_unleashed = {{"C", 0.5, 0.5, 0.15}, {"L", 0.5, 0.16, 0.5, 0.84, 0.06}, {"L", 0.16, 0.5, 0.84, 0.5, 0.06}},
	-- transformaciones
	kaioken = {{"L", 0.5, 0.18, 0.31, 0.52, 0.09}, {"L", 0.5, 0.18, 0.69, 0.52, 0.09}, {"L", 0.31, 0.52, 0.5, 0.8, 0.09}, {"L", 0.69, 0.52, 0.5, 0.8, 0.09}, {"C", 0.5, 0.56, 0.09}},
	ssj = hair(),
	ssj2 = hair({{"T", 0.8, 0.72, 0.36, "2"}}),
	ssj3 = hair({{"T", 0.8, 0.72, 0.36, "3"}}),
	ssg = hair({{"R", 0.5, 0.5, 0.4}}),
	ssb = hair({{"L", 0.2, 0.62, 0.2, 0.78, 0.06}, {"L", 0.8, 0.62, 0.8, 0.78, 0.06}}),
	ui = {{"L", 0.14, 0.5, 0.5, 0.27, 0.06}, {"L", 0.86, 0.5, 0.5, 0.27, 0.06}, {"L", 0.14, 0.5, 0.5, 0.73, 0.06}, {"L", 0.86, 0.5, 0.5, 0.73, 0.06}, {"C", 0.5, 0.5, 0.11}},
}
local ORB = {{"R", 0.5, 0.5, 0.26}, {"C", 0.5, 0.5, 0.14}}

function SkillIcons.has(id) return ICONS[id] ~= nil end

local BLACK, WHITE = Color3.new(0, 0, 0), Color3.new(1, 1, 1)
local CENTER = Vector2.new(0.5, 0.5)

local function round(o)
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(0.5, 0)
	c.Parent = o
end

function SkillIcons.draw(parent, scale, id, color)
	local holder = Instance.new("Frame")
	holder.Name = "Icono"
	holder.AnchorPoint = CENTER
	holder.Position = UDim2.fromScale(0.5, 0.5)
	holder.Size = UDim2.fromScale(scale, scale)
	holder.BackgroundColor3 = color:Lerp(BLACK, 0.68)
	holder.BorderSizePixel = 0
	round(holder)
	local ar = Instance.new("UIAspectRatioConstraint")
	ar.Parent = holder
	local edge = Instance.new("UIStroke")
	edge.Color, edge.Thickness, edge.Transparency = color, 1.5, 0.35
	edge.Parent = holder

	local ink = color:Lerp(WHITE, 0.45)
	for _, s in ipairs(ICONS[id] or ORB) do
		local kind = s[1]
		if kind == "T" then
			local t = Instance.new("TextLabel")
			t.AnchorPoint, t.Position, t.Size = CENTER, UDim2.fromScale(s[2], s[3]), UDim2.fromScale(s[4], s[4])
			t.BackgroundTransparency, t.Text, t.Font, t.TextScaled, t.TextColor3 = 1, s[5], Enum.Font.GothamBlack, true, WHITE
			t.Parent = holder
		else
			local f = Instance.new("Frame")
			f.AnchorPoint, f.BorderSizePixel, f.BackgroundColor3 = CENTER, 0, ink
			if kind == "L" then
				local dx, dy, w = s[4] - s[2], s[5] - s[3], s[6]
				f.Position = UDim2.fromScale((s[2] + s[4]) / 2, (s[3] + s[5]) / 2)
				f.Size = UDim2.fromScale(math.sqrt(dx * dx + dy * dy) + w, w)
				f.Rotation = math.deg(math.atan2(dy, dx))
			else
				f.Position = UDim2.fromScale(s[2], s[3])
				f.Size = UDim2.fromScale(s[4] * 2, s[4] * 2)
				if kind == "D" then f.BackgroundColor3 = holder.BackgroundColor3 end
				if kind == "R" then
					f.BackgroundTransparency = 1
					local st = Instance.new("UIStroke")
					st.Color, st.Thickness = ink, 2
					st.Parent = f
				end
			end
			round(f)
			f.Parent = holder
		end
	end
	holder.Parent = parent
	return holder
end

-- Esfera del dragón con `n` estrellas (1-7): categorías del menú y botón del HUD
function SkillIcons.ball(parent, n)
	local function new(class, props, p)
		local o = Instance.new(class)
		for k, v in pairs(props) do o[k] = v end
		o.Parent = p
		return o
	end
	local b = new("Frame", {Name = "Esfera", AnchorPoint = CENTER, Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(1, 1),
		BackgroundColor3 = WHITE, BorderSizePixel = 0}, parent)
	round(b)
	new("UIAspectRatioConstraint", {}, b)
	new("UIGradient", {Rotation = 65, Color = ColorSequence.new({ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 226, 120)),
		ColorSequenceKeypoint.new(0.45, Color3.fromRGB(255, 160, 32)), ColorSequenceKeypoint.new(1, Color3.fromRGB(196, 72, 8))})}, b)
	local ring = n >= 6 and n - 1 or n -- con 6 y 7, una va en el centro
	local size = n == 1 and 0.46 or (n <= 3 and 0.34 or 0.27)
	local r = n == 1 and 0 or (n <= 3 and 0.19 or 0.25)
	local function star(x, y)
		new("TextLabel", {AnchorPoint = CENTER, Position = UDim2.fromScale(x, y), Size = UDim2.fromScale(size, size), BackgroundTransparency = 1,
			Text = "★", TextScaled = true, Font = Enum.Font.GothamBold, TextColor3 = Color3.fromRGB(190, 28, 20), ZIndex = 2}, b)
	end
	for i = 0, ring - 1 do
		local a = -math.pi / 2 + i / ring * math.pi * 2 + ((n == 2 and math.pi / 2) or (n == 4 and math.pi / 4) or 0)
		star(0.5 + math.cos(a) * r, 0.5 + math.sin(a) * r)
	end
	if n >= 6 then star(0.5, 0.5) end
	local shine = new("Frame", {AnchorPoint = CENTER, Position = UDim2.fromScale(0.32, 0.22), Size = UDim2.fromScale(0.34, 0.18), Rotation = -32,
		BackgroundColor3 = WHITE, BackgroundTransparency = 0.35, BorderSizePixel = 0, ZIndex = 1}, b)
	round(shine)
	return b
end

return SkillIcons
