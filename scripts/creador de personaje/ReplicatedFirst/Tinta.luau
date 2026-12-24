--[[
Tinta (ModuleScript en ReplicatedFirst): versión corta de las piezas de Shenlong, solo lo que usa el creador.
La completa está en ReplicatedFirst.Tinta del lugar del juego. Si se retoca algo allí, traerlo aquí.
]]
local TweenService = game:GetService("TweenService")
local Tinta = {
	ESCAMA = "rbxassetid://113711542686827", PAPEL = "rbxassetid://74895184508759",
	SHENFILA = "rbxassetid://134948532614463", SHENNADA = "rbxassetid://115478345456588", BARRAS = "rbxassetid://73075671784185",
	JOYA   = "rbxassetid://88870406425834", -- escamas rubí (acción principal) y jade (elegido)
	INK    = Color3.fromRGB(18, 16, 14), HUESO = Color3.fromRGB(240, 232, 214),
	JADE = Color3.fromRGB(34, 132, 82), JADE2 = Color3.fromRGB(112, 214, 150),
}
local BLANCO = Color3.new(1, 1, 1)
function Tinta.tw(o, props, t, sty, dir, espera)
	local w = TweenService:Create(o, TweenInfo.new(t, sty or Enum.EasingStyle.Quint, dir or Enum.EasingDirection.Out, 0, false, espera or 0), props)
	w:Play()
	return w
end
function Tinta.img(id, color, props, parent)
	local i = Instance.new("ImageLabel")
	i.BackgroundTransparency, i.Image, i.ImageColor3 = 1, id, color
	i.AnchorPoint, i.Position, i.Size = Vector2.new(0.5, 0.5), UDim2.fromScale(0.5, 0.5), UDim2.fromScale(1, 1)
	for k, v in pairs(props or {}) do i[k] = v end
	i.Parent = parent
	return i
end
local TILDES = {["á"]="Á", ["é"]="É", ["í"]="Í", ["ó"]="Ó", ["ú"]="Ú", ["ü"]="Ü", ["ñ"]="Ñ"}
function Tinta.mayus(s) return (tostring(s):upper():gsub("[\194-\244][\128-\191]*", TILDES)) end
-- {hoja, x, y, ancho, alto}
local DOJO = {tablon1 = {"ESCAMA", 0, 600, 500, 155}, tablon2 = {"ESCAMA", 512, 600, 500, 155}, tablonbrasa = {"ESCAMA", 512, 760, 500, 155},
	bola = {"ESCAMA", 812, 0, 210, 210}, luz = {"ESCAMA", 813, 430, 164, 164},
	laca = {"JOYA", 512, 0, 500, 155}, rubi = {"JOYA", 0, 0, 500, 155}, oscura = {"PAPEL", 512, 800, 500, 155}}
function Tinta.dojo(pieza, color, props, parent)
	local d = DOJO[pieza]
	local i = Tinta.img(Tinta[d[1]], color or BLANCO, {ImageRectOffset = Vector2.new(d[2], d[3]), ImageRectSize = Vector2.new(d[4], d[5])}, nil)
	for k, v in pairs(props or {}) do i[k] = v end
	i.Parent = parent
	return i
end
-- la misma pieza estirada sin deformar los bordes
function Tinta.tablon(pieza, color, props, parent)
	local i = Tinta.dojo(pieza, color, props)
	local s = i.ImageRectSize
	i.ScaleType, i.SliceCenter, i.SliceScale = Enum.ScaleType.Slice, Rect.new(s.X * 0.14, s.Y * 0.3, s.X * 0.86, s.Y * 0.7), 0.3
	i.Parent = parent
	return i
end
-- barra de escamas: riel de cuerno y escamas que se encienden hasta donde toca. colores = capas, de abajo arriba
function Tinta.escamas(props, colores, parent)
	local riel = Tinta.img(Tinta.BARRAS, BLANCO, {ImageRectOffset = Vector2.zero, ImageRectSize = Vector2.new(1000, 66)}, nil)
	for k, v in pairs(props) do riel[k] = v end
	local b = {riel = riel, capas = {}}
	for i, c in ipairs(colores) do
		local img = Tinta.img(Tinta.BARRAS, c, {ImageRectOffset = Vector2.new(0, 72), ImageRectSize = Vector2.new(1000, 66), ZIndex = i + 1}, riel)
		local g = Instance.new("UIGradient")
		g.Offset = Vector2.new(-0.5, 0)
		g.Transparency = NumberSequence.new({NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(0.497, 0), NumberSequenceKeypoint.new(0.503, 1), NumberSequenceKeypoint.new(1, 1)})
		g.Parent = img
		b.capas[i] = {img = img, g = g}
	end
	function b.pon(i, f, t)
		local meta = Vector2.new((f > 0 and 0.02 + 0.965 * math.min(f, 1) or 0) - 0.5, 0)
		if t then Tinta.tw(b.capas[i].g, {Offset = meta}, t) else b.capas[i].g.Offset = meta end
	end
	riel.Parent = parent
	return b
end
-- viste un botón con placas: jade encendido (o rubí) si está activo, escama oscura si no. El letrero copia el texto del botón
function Tinta.boton(b, apagada, encendida, margen)
	b.BackgroundTransparency, b.TextTransparency, b.AutoButtonColor = 1, 1, false
	local m = margen or 0
	local off = Tinta.tablon(apagada or "oscura", nil, {Name = "Placa", Size = UDim2.new(1, m, 1, 4), ZIndex = 1}, b)
	local on = Tinta.tablon(encendida or "laca", nil, {Name = "Laca", Size = UDim2.new(1, m, 1, 4), ZIndex = 1, Visible = false}, b)
	local brasa = Tinta.tablon("tablonbrasa", Color3.fromRGB(150, 255, 170), {Name = "Brasa", Size = UDim2.new(1, m, 1, 4), ZIndex = 2, ImageTransparency = 1}, b)
	local l = Instance.new("TextLabel")
	l.Name, l.BackgroundTransparency, l.AnchorPoint, l.Position, l.Size, l.ZIndex = "Letrero", 1, Vector2.new(0.5, 0.5), UDim2.fromScale(0.5, 0.5), UDim2.new(1, m - 8, 1, 0), 3
	l.TextTruncate = Enum.TextTruncate.AtEnd
	local s = Instance.new("UIStroke")
	s.Color, s.Thickness, s.Transparency, s.Parent = Tinta.INK, 1.2, 0.25, l
	local function copia()
		l.Text, l.TextSize, l.FontFace, l.TextColor3 = b.Text, b.TextSize, b.FontFace, b.TextColor3
		local c = b.BackgroundColor3
		on.Visible = c.G > 0.45 and c.R < 0.3 and c.B < 0.4 -- el color JADE
		off.Visible = not on.Visible
	end
	for _, p in ipairs({"Text", "TextSize", "FontFace", "TextColor3", "BackgroundColor3"}) do b:GetPropertyChangedSignal(p):Connect(copia) end
	copia()
	l.Parent = b
	b.MouseEnter:Connect(function() Tinta.tw(off, {ImageColor3 = Color3.fromRGB(255, 226, 196)}, 0.12) Tinta.tw(l, {TextSize = b.TextSize * 1.07}, 0.12) end)
	b.MouseLeave:Connect(function() Tinta.tw(off, {ImageColor3 = BLANCO}, 0.15) Tinta.tw(l, {TextSize = b.TextSize}, 0.15) end)
	return {letrero = l, brasa = brasa, apagada = off, encendida = on}
end
-- la barra de carga ES Shenlong: tumbado, la cabeza a la derecha, en tiras que ondulan; se enciende de la cola a la cabeza. pon(0..1)
local N, POR = 80, 40 -- tiras en total y por cada mitad de la hoja
local HOJA = {{{0, 0, 1024, 180}, {0, 256, 1024, 180}}, {{0, 512, 1024, 180}, {0, 768, 1024, 180}}} -- apagado y encendido
local vivos, reloj = {}, nil
-- el cuerpo sigue una ola que corre de la cabeza a la cola y cada tira gira con ella; la cabeza va de una pieza
local CUELLO, LOMO = 0.12, 0.23 -- dónde acaba la cabeza, y cuánto cae el centro del cuerpo respecto al centro del dibujo
local function nadar(v, calma)
	local t = v.marco.AbsoluteSize
	if t.X < 1 then return end
	local escala = t.X / math.max(v.marco.Size.X.Offset > 0 and v.marco.Size.X.Offset or t.X, 1) -- bajo un UIScale las posiciones van sin escalar
	local W, H = t.X / escala, t.Y / escala
	local alto, k, f = H * (0.2 + 0.12 * v.vuelo), 2 * math.pi * 2.4, calma and 1 or v.fase
	local function sitio(u, d) -- punto del dibujo (u a lo largo, d por debajo del centro) ya sobre la ola
		local eje, q = LOMO * math.clamp(u / 0.28, 0.2, 1) * H, math.clamp(u, CUELLO, 1)
		local a = alto * (0.4 + 0.6 * math.min(1, q * 2.2))
		local y, m = a * math.sin(f - q * k), -a * k * math.cos(f - q * k) / W
		local lx, ly = 0, (d or 0) - eje
		if u < CUELLO then lx, m = (u - q) * W, m * 0.55 end
		local g = math.atan(m)
		return UDim2.fromOffset(W - (q * W + lx * math.cos(g) - ly * math.sin(g)), H / 2 + eje + y + lx * math.sin(g) + ly * math.cos(g)), -math.deg(g)
	end
	for _, par in ipairs(v.tiras) do
		par[1].Position, par[1].Rotation = sitio(par.u)
		par[2].Position, par[2].Rotation = par[1].Position, par[1].Rotation
	end
	v.ojo.Position = sitio(0.0507, (0.471 - 0.5) * H)
end
local function mover(v, t, calma)
	v.fase += math.min(t - v.antes, 0.1) * (1.7 + 5 * v.vuelo) -- volando colea más deprisa y más fuerte
	v.antes = t
	nadar(v, calma)
	for i, par in ipairs(v.tiras) do
		local u = (i - 0.5) / N
		local function luz(q) return math.clamp((q - 1 + v.progreso * 1.03) / 0.03, 0, 1) end -- opaca: el brillo va en el color y no se notan las juntas
		local a, b = luz(i / N), luz((i - 1) / N)
		local g = math.min(1, 0.56 + 0.07 * math.sin(t * 5 + u * 16) + 0.44 * math.exp(-((u - 1 + v.progreso * 1.03) / 0.09) ^ 2))
		par[2].ImageColor3 = Color3.new(g, g, g)
		par[2].Visible = a > 0.01 or b > 0.01
		if par[2].Visible then par[3].Transparency = NumberSequence.new(1 - a, 1 - b) end
	end
	local brillo = math.clamp((v.progreso - 0.9) * 10, 0, 1)
	v.ojo.ImageTransparency = (0.62 - 0.12 * math.sin(t * 2.3)) * (1 - brillo)
	v.ojo.Size = UDim2.fromOffset(v.ojoTam * (1 + 0.9 * brillo), v.ojoTam * (1 + 0.9 * brillo))
end
function Tinta.carga(props, activo, parent)
	local f = Instance.new("Frame")
	f.Name, f.BackgroundTransparency = "Shenlong", 1
	for k, o in pairs(props) do f[k] = o end
	local v = {marco = f, tiras = {}, progreso = 0, vuelo = 0, fase = 0, antes = os.clock(), ojoTam = 26, activo = activo or function() return true end}
	for i = 1, N do
		local par, k = {}, (i - 1) % POR
		local e = k < POR - 1 and 1.45 or 1 -- al doblarse, las tiras se abren por fuera: se montan de sobra
		par.u = (i - 1 + e / 2) / N
		for c = 1, 2 do
			local r = HOJA[c][math.ceil(i / POR)]
			par[c] = Tinta.img(Tinta.SHENNADA, BLANCO, {Name = c == 1 and "Tira" or "Luz", ZIndex = c, Size = UDim2.fromScale(e / N, 1),
				ImageRectOffset = Vector2.new(r[1] + r[3] / POR * (k + e), r[2]), ImageRectSize = Vector2.new(-r[3] / POR * e, r[4])}, f)
		end
		par[3] = Instance.new("UIGradient")
		par[3].Transparency, par[3].Parent = NumberSequence.new(1), par[2]
		v.tiras[i] = par
	end
	v.ojo = Tinta.dojo("luz", Color3.fromRGB(255, 60, 24), {Name = "Ojo", Position = UDim2.fromScale(1 - 0.0507, 0.471), Size = UDim2.fromOffset(46, 46), ImageTransparency = 0.6, ZIndex = 3}, f)
	function v.tono(c, fuerzaLuz)
		for _, par in ipairs(v.tiras) do par[1].ImageColor3, par[2].ImageColor3 = c, BLANCO:Lerp(c, 1 - fuerzaLuz) end
	end
	v.tono(Color3.fromRGB(120, 128, 124), 1)
	local a = Instance.new("UIAspectRatioConstraint")
	a.AspectRatio, a.Parent = 2048 / 180, f
	local n = Instance.new("NumberValue")
	n.Name, n.Parent = "Progreso", f
	n.Changed:Connect(function(k) v.progreso = k end)
	function v.pon(k, t) Tinta.tw(n, {Value = k}, t or 0.35, Enum.EasingStyle.Quad) end
	function v.llega(tarda) -- entra volando desde la izquierda, coleteando, y se acomoda en su sitio
		local fin, w = f.Position, Instance.new("NumberValue")
		w.Name, w.Value, w.Parent = "Vuelo", 1, f
		w.Changed:Connect(function(k) v.vuelo = k end)
		v.vuelo, f.Position, f.Visible = 1, fin - UDim2.fromScale(1.15, 0), true
		Tinta.tw(f, {Position = fin}, tarda or 1.5, Enum.EasingStyle.Cubic)
		Tinta.tw(w, {Value = 0}, (tarda or 1.5) * 1.25, Enum.EasingStyle.Quad)
	end
	f.Parent = parent
	table.insert(vivos, v)
	f.Destroying:Connect(function() table.remove(vivos, table.find(vivos, v)) end)
	if not reloj then
		local ultimo, gs = 0, game:GetService("GuiService")
		reloj = game:GetService("RunService").RenderStepped:Connect(function()
			local t = os.clock()
			if t - ultimo < 1 / 40 then return end
			ultimo = t
			for _, o in ipairs(table.clone(vivos)) do if o.marco.Visible and o.activo() then mover(o, t, gs.ReducedMotionEnabled) end end
		end)
	end
	return v
end
-- lomo de Shenlong: panel de tinta inclinado con la cresta de púas en el filo. lado = "izq" o "der"; props.Position = el filo, a media altura
function Tinta.lomo(lado, props, parent)
	local izq = lado == "izq"
	local f = Instance.new("Frame")
	f.Name, f.AnchorPoint, f.Rotation = "Lomo", Vector2.new(izq and 1 or 0, 0.5), izq and 5 or -5
	f.BackgroundColor3, f.BackgroundTransparency, f.BorderSizePixel, f.Size = Tinta.INK, 0.05, 0, UDim2.fromScale(1.2, 1.6)
	for k, v in pairs(props) do f[k] = v end
	Tinta.img(Tinta.BARRAS, BLANCO, {Name = "Cresta", Rotation = izq and 90 or -90, Position = UDim2.fromScale(izq and 1 or 0, 0.5),
		SizeConstraint = Enum.SizeConstraint.RelativeYY, Size = UDim2.fromScale(1, 0.042), ImageRectOffset = Vector2.new(0, 216), ImageRectSize = Vector2.new(1010, 60), ZIndex = 2}, f)
	f.Parent = parent
	return f
end
return Tinta
