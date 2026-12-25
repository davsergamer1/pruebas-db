--[[
Kamehameha / Tinta.lua (ModuleScript)
Piezas comunes de la interfaz de pelea. Estilo sobrio: planas, delgadas y translúcidas (nada de manchas de cómic).
]]
local TweenService = game:GetService("TweenService")
local Tinta = {
	DISCO  = "disco", -- círculo liso
	PLANO  = "plano", -- rectángulo liso
	MARCO  = "rbxassetid://86024762031727", -- marco de metal de la vida: 400 x 104.7, las ventanas son transparentes
	ENERGIA = "rbxassetid://117955366505475", -- relleno de las barras (vida, vida baja, ki, siluetas) y chapa del nivel
	ENSO   = "rbxassetid://125972890526677", -- círculo de una sola pincelada
	TRAZO  = "rbxassetid://79382229666719",  -- brochazo
	INK    = Color3.fromRGB(18, 16, 14), HUESO = Color3.fromRGB(240, 232, 214),
	NARANJA = Color3.fromRGB(204, 68, 14), NARANJA2 = Color3.fromRGB(238, 108, 44),
}
function Tinta.img(id, color, props, parent)
	local i = Instance.new("ImageLabel")
	local liso = id == Tinta.DISCO or id == Tinta.PLANO
	i.BackgroundTransparency, i.Image, i.ImageColor3 = 1, liso and Tinta.TRAZO or id, color
	if liso then i.ImageRectOffset, i.ImageRectSize = Vector2.new(300, 90), Vector2.new(8, 8) end -- el centro del brochazo es color liso
	if id == Tinta.DISCO then
		local c = Instance.new("UICorner")
		c.CornerRadius, c.Parent = UDim.new(0.5, 0), i
	end
	i.AnchorPoint, i.Position, i.Size = Vector2.new(0.5, 0.5), UDim2.fromScale(0.5, 0.5), UDim2.fromScale(1, 1)
	if id == Tinta.TRAZO then i.ImageRectOffset, i.ImageRectSize = Vector2.new(36, 0), Vector2.new(850, 200) end
	for k, v in pairs(props or {}) do i[k] = v end
	i.Parent = parent
	return i
end
-- mayúsculas también con tildes (string.upper las deja en minúscula)
local TILDES = {["á"]="Á", ["é"]="É", ["í"]="Í", ["ó"]="Ó", ["ú"]="Ú", ["ü"]="Ü", ["ñ"]="Ñ"}
function Tinta.mayus(s) return (tostring(s):upper():gsub("[\194-\244][\128-\191]*", TILDES)) end
-- relleno de una barra del marco. Va DEBAJO del marco y se desliza en vez de encogerse: así la punta sigue inclinada y encendida
local FILAS = {vida = {0, 67}, grave = {76, 67}, ki = {152, 49}, choquerival = {520, 67}, choquemio = {596, 67}, siluetavida = {216, 67}, siluetaki = {292, 49}}
function Tinta.fila(i, nombre, espejo)
	local f = FILAS[nombre]
	i.ImageRectOffset, i.ImageRectSize = Vector2.new(espejo and 1024 or 0, f[1]), Vector2.new(espejo and -1024 or 1024, f[2])
end
function Tinta.hasta(f, espejo) return UDim2.fromScale(espejo and 1 - f or f - 1, 0) end
function Tinta.barra(tipo, props, espejo, parent)
	local bg = Instance.new("Frame")
	bg.BackgroundTransparency, bg.ClipsDescendants = 1, true
	for k, v in pairs(props) do bg[k] = v end
	bg.Parent = parent
	local function capa(fila, color, z, tr)
		local i = Tinta.img(Tinta.ENERGIA, color, {AnchorPoint = Vector2.zero, Position = UDim2.new(), ZIndex = z, ImageTransparency = tr or 0}, bg)
		Tinta.fila(i, fila, espejo)
		return i
	end
	capa("silueta" .. tipo, Tinta.INK, 1, 0.2)
	return {bg = bg, ghost = capa("silueta" .. tipo, Tinta.HUESO, 2), fill = capa(tipo, Color3.new(1, 1, 1), 3)}
end
-- chapa naranja al pie del retrato
function Tinta.chapa(props, espejo, parent)
	local i = Tinta.img(Tinta.ENERGIA, Color3.new(1, 1, 1), {Size = UDim2.fromOffset(84, 20), ImageRectOffset = Vector2.new(espejo and 336 or 0, 360), ImageRectSize = Vector2.new(espejo and -336 or 336, 80)}, nil)
	for k, v in pairs(props) do i[k] = v end
	i.Parent = parent
	return i
end
-- retrato libre, sin cuadro: un aura detrás (solo transformado o en peligro) y los hombros que se desvanecen a los lados
function Tinta.libre(retrato, props, parent)
	local g = Instance.new("UIGradient")
	g.Transparency = NumberSequence.new({NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.2, 0), NumberSequenceKeypoint.new(0.8, 0), NumberSequenceKeypoint.new(1, 1)})
	g.Parent = retrato
	return Tinta.img(Tinta.ENERGIA, Tinta.INK, {Name = "Aura", Size = props.Size, Position = props.Position, ZIndex = props.ZIndex, ImageTransparency = 1, ImageRectOffset = Vector2.new(360, 356), ImageRectSize = Vector2.new(170, 156)}, parent)
end
function Tinta.marco(props, espejo, parent)
	local m = Tinta.img(Tinta.MARCO, Color3.new(1, 1, 1), {AnchorPoint = Vector2.zero, Size = UDim2.fromOffset(400, 104.7),
		ImageRectOffset = Vector2.new(espejo and 1024 or 0, 0), ImageRectSize = Vector2.new(espejo and -1024 or 1024, 268)}, nil)
	for k, v in pairs(props) do m[k] = v end
	m.Parent = parent
	return m
end
function Tinta.tw(o, props, t, sty, dir, espera)
	local w = TweenService:Create(o, TweenInfo.new(t, sty or Enum.EasingStyle.Quint, dir or Enum.EasingDirection.Out, 0, false, espera or 0), props)
	w:Play()
	return w
end
return Tinta
