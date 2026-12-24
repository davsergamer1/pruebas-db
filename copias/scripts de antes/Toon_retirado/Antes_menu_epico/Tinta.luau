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
	PANEL  = "rbxassetid://98322874838901", -- panel del jugador (400 x 116), energía de la EXP y placas de habilidad (220 x 36)
	ESCAMA = "rbxassetid://113711542686827", PAPEL = "rbxassetid://74895184508759", -- placas de escama de Shenlong y esfera de la tecla; pergamino y laca
	SHENLONG = "rbxassetid://124988380001044", SHENFILA = "rbxassetid://112579288283578", -- retratos del Shenlong 3D del juego: de pie (607 x 1024) y tumbado (dos mitades)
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
local FILAS = {vida = {0, 67}, grave = {76, 67}, ki = {152, 49}, choquerival = {520, 67}, choquemio = {596, 67}, exp = {304, 67, true}, siluetavida = {216, 67}, siluetaexp = {216, 67}, siluetaki = {292, 49}}
function Tinta.fila(i, nombre, espejo)
	local f = FILAS[nombre]
	i.Image = f[3] and Tinta.PANEL or Tinta.ENERGIA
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
-- piezas de Shenlong: placas de escama oscura con filo de cuerno. {imagen, x, y, ancho, alto}
local DOJO = {tabla1 = {"ESCAMA", 0, 0, 269, 295}, tabla2 = {"ESCAMA", 269, 0, 269, 295}, tabla3 = {"ESCAMA", 538, 0, 269, 295}, lleno = {"ESCAMA", 0, 300, 269, 295}, brasa = {"ESCAMA", 269, 300, 269, 295},
	tablon1 = {"ESCAMA", 0, 600, 500, 155}, tablon2 = {"ESCAMA", 512, 600, 500, 155}, tablon3 = {"ESCAMA", 0, 600, 500, 155}, tablonlleno = {"ESCAMA", 0, 760, 500, 155}, tablonbrasa = {"ESCAMA", 512, 760, 500, 155},
	bola = {"ESCAMA", 812, 0, 210, 210}, aro = {"ESCAMA", 812, 215, 210, 210}, luz = {"ESCAMA", 813, 430, 164, 164},
	hoja = {"PAPEL", 0, 0, 608, 760}, laca = {"PAPEL", 0, 800, 500, 155}, oscura = {"PAPEL", 512, 800, 500, 155}}
function Tinta.dojo(pieza, color, props, parent)
	local d = DOJO[pieza]
	local i = Tinta.img(Tinta[d[1]], color or Color3.new(1, 1, 1), {ImageRectOffset = Vector2.new(d[2], d[3]), ImageRectSize = Vector2.new(d[4], d[5])}, nil)
	if pieza == "hoja" then i.ScaleType, i.SliceCenter, i.SliceScale = Enum.ScaleType.Slice, Rect.new(60, 70, 548, 690), 0.625 end
	for k, v in pairs(props or {}) do i[k] = v end
	i.Parent = parent
	return i
end
-- la misma pieza estirada sin deformar los bordes, para tablones largos y bajos
function Tinta.tablon(pieza, color, props, parent)
	local i = Tinta.dojo(pieza, color, props)
	local s = i.ImageRectSize
	i.ScaleType, i.SliceCenter, i.SliceScale = Enum.ScaleType.Slice, Rect.new(s.X * 0.14, s.Y * 0.3, s.X * 0.86, s.Y * 0.7), 0.3
	i.Parent = parent
	return i
end
-- tu panel de vida va grande (así lo pidió el jugador); habilidades, radar y ficha del rival, compactos
function Tinta.escalaPanel()
	local vp = workspace.CurrentCamera and workspace.CurrentCamera.ViewportSize or Vector2.new(1280, 720)
	return math.clamp(math.min(vp.X / 900, vp.Y / 560), 0.55, 1)
end
function Tinta.escala()
	local vp = workspace.CurrentCamera and workspace.CurrentCamera.ViewportSize or Vector2.new(1280, 720)
	return math.clamp(math.min(vp.Y / 960, vp.X / 1500), 0.54, 1.2)
end
function Tinta.tw(o, props, t, sty, dir, espera)
	local w = TweenService:Create(o, TweenInfo.new(t, sty or Enum.EasingStyle.Quint, dir or Enum.EasingDirection.Out, 0, false, espera or 0), props)
	w:Play()
	return w
end
return Tinta
