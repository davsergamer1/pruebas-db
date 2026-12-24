--[[
Tinta (ModuleScript en ReplicatedFirst: la usan la pantalla de carga, el menú principal, el creador y la interfaz de pelea)
Piezas comunes de la interfaz de pelea. Estilo sobrio: planas, delgadas y translúcidas (nada de manchas de cómic).
]]
local TweenService = game:GetService("TweenService")
local Tinta = {
	DISCO  = "disco", -- círculo liso
	PLANO  = "plano", -- rectángulo liso
	MARCO  = "rbxassetid://86024762031727", -- marco de metal de la vida: 400 x 104.7, las ventanas son transparentes
	ENERGIA = "rbxassetid://117955366505475", -- relleno de las barras (vida, vida baja, ki, siluetas) y chapa del nivel
	PANEL  = "rbxassetid://108984227007201", -- panel del jugador (400 x 116), energía de la EXP y placas de habilidad (220 x 36)
	ESCAMA = "rbxassetid://113711542686827", PAPEL = "rbxassetid://74895184508759", -- placas de escama de Shenlong y esfera de la tecla; pergamino y laca
	SHENLONG = "rbxassetid://116306518506388", SHENLUZ = "rbxassetid://115249902966468", -- retratos del Shenlong 3D del juego: de pie (607 x 1024), y el mismo con las escamas encendidas
	SHENFILA = "rbxassetid://134948532614463", SHENRUGE = "rbxassetid://132961650435943", SHENARO = "rbxassetid://72681853882428", -- tumbado (dos mitades), rugiendo y enroscado en aro; cada hoja trae también su versión encendida
	SHENNADA = "rbxassetid://115478345456588", -- nadando, con garras y cuello erguido (dos mitades de 1024 x 180, y las mismas encendidas en jade)
	BARRAS = "rbxassetid://73075671784185", -- riel, relleno de escamas (gris, para teñir), filo de luz y cresta de púas
	JOYA   = "rbxassetid://88870406425834", -- escamas rubí (acción principal) y jade (elegido), chapa del nivel y logo
	ENSO   = "rbxassetid://125972890526677", -- círculo de una sola pincelada
	TRAZO  = "rbxassetid://79382229666719",  -- brochazo
	INK    = Color3.fromRGB(18, 16, 14), HUESO = Color3.fromRGB(240, 232, 214),
	JADE = Color3.fromRGB(34, 132, 82), JADE2 = Color3.fromRGB(112, 214, 150),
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
-- chapa rubí al pie del retrato
function Tinta.chapa(props, espejo, parent)
	local i = Tinta.img(Tinta.JOYA, Color3.new(1, 1, 1), {Size = UDim2.fromOffset(84, 20), ImageRectOffset = Vector2.new(espejo and 336 or 0, 180), ImageRectSize = Vector2.new(espejo and -336 or 336, 80)}, nil)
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
	hoja = {"PAPEL", 0, 0, 608, 760}, laca = {"JOYA", 512, 0, 500, 155}, rubi = {"JOYA", 0, 0, 500, 155}, oscura = {"PAPEL", 512, 800, 500, 155}}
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
-- barra de escamas: riel de cuerno y escamas que se encienden hasta donde toca. colores = capas, de abajo arriba
function Tinta.escamas(props, colores, parent)
	local riel = Tinta.img(Tinta.BARRAS, Color3.new(1, 1, 1), {ImageRectOffset = Vector2.zero, ImageRectSize = Vector2.new(1000, 66)}, nil)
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
-- título de sección seguido de la cresta de púas de Shenlong
function Tinta.titulo(texto, tam, fuente, props, parent)
	local f = Instance.new("Frame")
	f.BackgroundTransparency = 1
	for k, v in pairs(props) do f[k] = v end
	local l = Instance.new("UIListLayout")
	l.FillDirection, l.Padding, l.VerticalAlignment, l.SortOrder, l.Parent = Enum.FillDirection.Horizontal, UDim.new(0, 8), Enum.VerticalAlignment.Center, Enum.SortOrder.LayoutOrder, f
	local t = Instance.new("TextLabel")
	t.Name, t.BackgroundTransparency, t.AutomaticSize, t.Size = "Texto", 1, Enum.AutomaticSize.X, UDim2.fromScale(0, 1)
	t.Text, t.FontFace, t.TextSize, t.TextColor3, t.ZIndex, t.Parent = texto, fuente, tam, Tinta.HUESO, 4, f
	local s = Instance.new("UIStroke")
	s.Color, s.Thickness, s.Transparency, s.Parent = Tinta.INK, 1.4, 0.2, t
	local puas = Tinta.img(Tinta.BARRAS, Color3.new(1, 1, 1), {Name = "Cresta", LayoutOrder = 2, Size = UDim2.new(0, 40, 0, math.floor(tam * 0.75)), ImageRectOffset = Vector2.new(0, 216), ImageRectSize = Vector2.new(1010, 60), ZIndex = 3}, f)
	local flex = Instance.new("UIFlexItem")
	flex.FlexMode, flex.Parent = Enum.UIFlexMode.Fill, puas
	f.Parent = parent
	return f, t
end
-- viste un botón con placas: escamas de jade encendido (o rubí) si está activo, oscura (u otra pieza) si no. El letrero copia el texto del botón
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
		if c.R > 0.5 and c.G < 0.25 then on.Visible, on.ImageRectOffset = true, Vector2.zero elseif not encendida then on.ImageRectOffset = Vector2.new(512, 0) end -- rojo: pide confirmación, en rubí
		off.Visible = not on.Visible
	end
	for _, p in ipairs({"Text", "TextSize", "FontFace", "TextColor3", "BackgroundColor3"}) do b:GetPropertyChangedSignal(p):Connect(copia) end
	copia()
	l.Parent = b
	b.MouseEnter:Connect(function() Tinta.tw(off, {ImageColor3 = Color3.fromRGB(255, 226, 196)}, 0.12) Tinta.tw(l, {TextSize = b.TextSize * 1.07}, 0.12) end)
	b.MouseLeave:Connect(function() Tinta.tw(off, {ImageColor3 = Color3.new(1, 1, 1)}, 0.15) Tinta.tw(l, {TextSize = b.TextSize}, 0.15) end)
	return {letrero = l, brasa = brasa, apagada = off, encendida = on}
end
-- ═════ Shenlong vivo: el retrato va cortado en tiras que ondulan una detrás de otra, y una ola de luz le recorre las escamas ═════
-- hoja = {id, trozos {x, y, w, h}, idLuz, trozos encendidos}; eje = "x" (tumbado) o "y" (de pie)
Tinta.POSES = {
	pie = {hoja = {"SHENLONG", {{0, 0, 607, 1024}}, "SHENLUZ", {{0, 0, 607, 1024}}}, eje = "y", n = 36, onda = 0.013, vueltas = 7, ojo = {0.69, 0.105}},
	fila = {hoja = {"SHENFILA", {{0, 0, 802, 240}, {0, 256, 800, 240}}, "SHENFILA", {{0, 512, 802, 240}, {0, 768, 800, 240}}}, eje = "x", n = 64, onda = 0.035, vueltas = 9, ojo = {0.0765, 0.683}},
	nada = {hoja = {"SHENNADA", {{0, 0, 1024, 180}, {0, 256, 1024, 180}}, "SHENNADA", {{0, 512, 1024, 180}, {0, 768, 1024, 180}}}, eje = "x", n = 80, nada = true, ojo = {0.0507, 0.471}},
	ruge = {hoja = {"SHENRUGE", {{0, 0, 1000, 507}}, "SHENRUGE", {{0, 516, 1000, 507}}}, eje = "x", n = 56, onda = 0.016, vueltas = 4, ojo = {0.247, 0.424}},
	aro = {hoja = {"SHENARO", {{0, 0, 508, 606}}, "SHENARO", {{514, 0, 508, 606}}}, eje = "y", n = 1, onda = 0, vueltas = 0, ojo = {0.446, 0.22}},
}
local vivos, reloj = {}, nil
-- «nada»: el cuerpo sigue una ola que corre de la cabeza a la cola y cada tira gira con ella; la cabeza va de una pieza
local CUELLO, LOMO = 0.12, 0.23 -- dónde acaba la cabeza, y cuánto cae el centro del cuerpo respecto al centro del dibujo
local function nadar(v, calma)
	local t = v.marco.AbsoluteSize
	if t.X < 1 then return end
	local escala = t.X / math.max(v.marco.Size.X.Offset > 0 and v.marco.Size.X.Offset or t.X, 1) -- bajo un UIScale las posiciones van sin escalar
	local W, H = t.X / escala, t.Y / escala
	local alto, k, f = H * (0.2 + 0.12 * v.vuelo), 2 * math.pi * 2.4, calma and 1 or v.fase
	local function ola(u)
		local a = alto * (0.4 + 0.6 * math.min(1, u * 2.2))
		return a * math.sin(f - u * k), -a * k * math.cos(f - u * k) / W
	end
	local signo = v.espejo and -1 or 1
	local function sitio(u, d) -- punto del dibujo (u a lo largo, d por debajo del centro) ya sobre la ola
		local eje = LOMO * math.clamp(u / 0.28, 0.2, 1) * H
		local q = math.min(u, 1)
		if u < CUELLO then q = CUELLO end
		local y, m = ola(q)
		if u < CUELLO then m *= 0.55 end
		local g = math.atan(m)
		local lx, ly = (u - q) * W, (d or 0) - eje
		if u >= CUELLO then lx = 0 end
		local x = q * W + lx * math.cos(g) - ly * math.sin(g)
		return UDim2.fromOffset(v.espejo and W - x or x, H / 2 + eje + y + lx * math.sin(g) + ly * math.cos(g)), math.deg(g) * signo
	end
	for _, par in ipairs(v.tiras) do
		for c = 1, 2 do par[c].Position, par[c].Rotation = sitio(par.u[c]) end
	end
	v.ojo.Position = sitio(v.pose.ojo[1], (v.pose.ojo[2] - 0.5) * H)
end
local function mover(v, t, calma)
	local p = v.pose
	v.fase += math.min(t - v.antes, 0.1) * (1.7 + 5 * v.vuelo) -- volando (vuelo = 1) colea más deprisa y más fuerte
	v.antes = t
	local ola = v.progreso and 9 or (t - v.salida) / v.tarda -- por dónde va la luz, de la cabeza a la cola
	if ola > 1.5 and t > v.siguiente and not v.progreso then
		v.salida, v.tarda, v.fuerza, v.siguiente = t, 2.6, 0.55, t + 6.5 + math.random() * 3
		ola = 0
	end
	if p.n == 1 then -- el aro respira y la luz le da la vuelta
		if not calma then v.escala.Scale, v.marco.Rotation = 1 + 0.012 * math.sin(t * 1.5), 1.1 * math.sin(t * 0.8) end
		v.giro.Rotation = (t * 70) % 360
		v.tiras[1][2].ImageTransparency = 1 - math.clamp(math.max(v.base, 0.55 + 0.2 * math.sin(t * 1.5), math.exp(-((ola - 0.4) / 0.3) ^ 2) * v.fuerza), 0, 1)
	else
		if p.nada then nadar(v, calma) end
		for i, par in ipairs(v.tiras) do
			local u = (i - 0.5) / p.n
			if not calma and not p.nada then
				local a = p.onda * (0.22 + 0.78 * math.min(1, u * 1.7)) * math.sin(v.fase - u * p.vueltas) * (1 + 1.6 * v.vuelo)
				local pos = p.eje == "x" and UDim2.fromScale(par[4], a) or UDim2.fromScale(a, (i - 1) / p.n)
				par[1].Position, par[2].Position = pos, par[5] and p.eje == "x" and UDim2.fromScale(par[5], a) or pos
			end
			local function luz(q)
				if v.progreso then -- lo ya cargado queda en brasas y el frente va al rojo vivo
					local d = q - 1 + v.progreso * 1.03
					if p.nada then return math.clamp(d / 0.03, 0, 1) end -- opaca: así las tiras se montan sin que se note; el brillo va en el color
					return math.clamp(d / 0.03, 0, 1) * (0.42 + 0.1 * math.sin(t * 5 + q * 16) + 0.45 * math.exp(-(d / 0.07) ^ 2))
				end -- se enciende de la cola a la cabeza
				return math.clamp(math.max(v.base * (0.75 + 0.25 * math.sin(t * 6 - q * 14)), math.exp(-((q - ola) / 0.11) ^ 2) * v.fuerza), 0, 1) * (1 - v.transparencia)
			end
			local a, b = luz((i - 1) / p.n), luz(i / p.n)
			if p.nada and v.progreso then
				local g = math.min(1, 0.56 + 0.07 * math.sin(t * 5 + u * 16) + 0.44 * math.exp(-((u - 1 + v.progreso * 1.03) / 0.09) ^ 2))
				par[2].ImageColor3 = Color3.new(g, g, g)
			end
			if v.espejo then a, b = b, a end -- cada tira funde con la siguiente: la luz corre sin escalones
			par[2].Visible = a > 0.01 or b > 0.01
			if par[2].Visible then par[3].Transparency = NumberSequence.new(1 - a, 1 - b) end
		end
	end
	local brillo = v.progreso and math.clamp((v.progreso - 0.9) * 10, 0, 1) or math.exp(-((ola - 0.05) / 0.25) ^ 2) * v.fuerza
	v.ojo.ImageTransparency = (0.62 - 0.12 * math.sin(t * 2.3)) * (1 - math.clamp(math.max(brillo, v.base), 0, 1))
	v.ojo.Size = UDim2.fromOffset(v.ojoTam * (1 + 0.9 * brillo), v.ojoTam * (1 + 0.9 * brillo))
end
function Tinta.vivo(pose, props, activo, parent, espejo) -- espejo: solo para los tumbados, la cabeza a la derecha
	local p = Tinta.POSES[pose]
	local f = Instance.new("Frame")
	f.Name, f.BackgroundTransparency = "Shenlong", 1
	for k, v in pairs(props) do f[k] = v end
	local v = {marco = f, pose = p, tiras = {}, base = 0, fuerza = 0, salida = -10, tarda = 1, siguiente = 0, transparencia = 0, vuelo = 0, fase = 0, antes = os.clock(), activo = activo, ojoTam = 46, espejo = espejo}
	local trozos = p.hoja[2]
	local porTrozo = p.n / #trozos
	local x = p.eje == "x"
	for i = 1, p.n do
		local par = {}
		local k = (i - 1) % porTrozo
		local e = (p.n > 1 and k < porTrozo - 1) and 1.03 or 1 -- las tiras se montan un pelo para que no se vea la junta
		par[4] = espejo and 1 - (i - 1 + e) / p.n or (i - 1) / p.n
		for c = 1, 2 do
			if c == 2 and p.n > 1 then -- la luz no se monta: donde se pisara dos veces saldría una raya
				e = 1
				par[5] = espejo and 1 - i / p.n or (i - 1) / p.n
			end
			local r = p.hoja[c * 2][math.ceil(i / porTrozo)]
			if p.nada then
				e = (k < porTrozo - 1 or i < p.n) and 1.45 or 1 -- al doblarse, las tiras se abren por fuera: se montan más
				par.u = par.u or {}
				par.u[c] = (i - 1 + e / 2) / p.n
			end
			par[c] = Tinta.img(Tinta[p.hoja[c * 2 - 1]], Color3.new(1, 1, 1), {Name = c == 1 and "Tira" or "Luz", AnchorPoint = Vector2.zero, ZIndex = c, ImageTransparency = c - 1,
				Position = x and UDim2.fromScale(c == 2 and par[5] or par[4], 0) or UDim2.fromScale(0, (i - 1) / p.n), Size = x and UDim2.fromScale(e / p.n, 1) or UDim2.fromScale(1, e / p.n),
				ImageRectOffset = x and Vector2.new(r[1] + r[3] / porTrozo * (espejo and math.min(k + e, porTrozo) or k), r[2]) or Vector2.new(r[1], r[2] + r[4] / porTrozo * k),
				ImageRectSize = x and Vector2.new(r[3] / porTrozo * math.min(e, porTrozo - k) * (espejo and -1 or 1), r[4]) or Vector2.new(r[3], r[4] / porTrozo * e)}, f)
			if p.nada then par[c].AnchorPoint = Vector2.new(0.5, 0.5) end
		end
		if p.n > 1 then
			par[2].ImageTransparency = 0
			par[3] = Instance.new("UIGradient")
			par[3].Rotation, par[3].Transparency = x and 0 or 90, NumberSequence.new(1)
			par[3].Parent = par[2]
		end
		v.tiras[i] = par
	end
	if p.n == 1 then
		v.escala = Instance.new("UIScale")
		v.escala.Parent = f
		v.giro = Instance.new("UIGradient")
		v.giro.Transparency = NumberSequence.new({NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(0.3, 0.45), NumberSequenceKeypoint.new(0.55, 1), NumberSequenceKeypoint.new(1, 1)})
		v.giro.Parent = v.tiras[1][2]
	end
	v.ojo = Tinta.dojo("luz", Color3.fromRGB(255, 60, 24), {Name = "Ojo", Position = UDim2.fromScale(espejo and 1 - p.ojo[1] or p.ojo[1], p.ojo[2]), Size = UDim2.fromOffset(46, 46), ImageTransparency = 0.6, ZIndex = 3}, f)
	function v.pulso(fuerza, tarda) -- la luz sale de la cabeza y llega a la cola
		local t = os.clock()
		v.salida, v.tarda, v.fuerza, v.siguiente = t, tarda or 0.9, fuerza or 1, t + 7
	end
	function v.alfa(a)
		v.transparencia = a
		for _, par in ipairs(v.tiras) do par[1].ImageTransparency = a end
	end
	function v.tono(c, fuerzaLuz) -- más oscuro en vez de transparente: así no se ven las juntas
		for _, par in ipairs(v.tiras) do par[1].ImageColor3, par[2].ImageColor3 = c, Color3.new(1, 1, 1):Lerp(c, 1 - fuerzaLuz) end
		v.ojo.Visible = fuerzaLuz > 0.3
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
			local calma = gs.ReducedMotionEnabled
			for _, o in ipairs(table.clone(vivos)) do if o.marco.Visible and o.activo() then mover(o, t, calma) end end
		end)
	end
	return v
end
-- la barra de carga ES Shenlong: apagado, tumbado de lado a lado, y se enciende de la cola a la cabeza. pon(0..1)
function Tinta.carga(props, activo, parent)
	local v = Tinta.vivo("nada", props, activo or function() return true end, nil, true)
	local a = Instance.new("UIAspectRatioConstraint")
	a.AspectRatio, a.Parent = 2048 / 180, v.marco
	v.progreso, v.ojoTam = 0, 26
	v.tono(Color3.fromRGB(120, 128, 124), 1)
	local n = Instance.new("NumberValue")
	n.Name, n.Parent = "Progreso", v.marco
	n.Changed:Connect(function(k) v.progreso = k end)
	function v.pon(k, t) Tinta.tw(n, {Value = k}, t or 0.35, Enum.EasingStyle.Quad) end
	function v.llega(tarda) -- entra volando desde la izquierda, coleteando, y se acomoda en su sitio
		local f = v.marco
		local fin, w = f.Position, Instance.new("NumberValue")
		w.Name, w.Value, w.Parent = "Vuelo", 1, f
		w.Changed:Connect(function(k) v.vuelo = k end)
		v.vuelo, f.Position, f.Visible = 1, fin - UDim2.fromScale(1.15, 0), true
		Tinta.tw(f, {Position = fin}, tarda or 1.5, Enum.EasingStyle.Cubic)
		Tinta.tw(w, {Value = 0}, (tarda or 1.5) * 1.25, Enum.EasingStyle.Quad)
	end
	function v.sale(tarda) -- y sigue de largo por la derecha
		v.vuelo = 1
		Tinta.tw(v.marco, {Position = v.marco.Position + UDim2.fromScale(1.2, 0)}, tarda or 0.7, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
	end
	v.marco.Parent = parent
	return v
end
-- lomo de Shenlong: panel de tinta inclinado con la cresta de púas en el filo. lado = "izq" o "der"; props.Position = el filo, a media altura
function Tinta.lomo(lado, props, parent)
	local izq = lado == "izq"
	local f = Instance.new("Frame")
	f.Name, f.AnchorPoint, f.Rotation = "Lomo", Vector2.new(izq and 1 or 0, 0.5), izq and 5 or -5
	f.BackgroundColor3, f.BackgroundTransparency, f.BorderSizePixel, f.Size = Tinta.INK, 0.05, 0, UDim2.fromScale(1.2, 1.6)
	for k, v in pairs(props) do f[k] = v end
	local img = Tinta.img(Tinta.BARRAS, Color3.new(1, 1, 1), {Name = "Cresta", Rotation = izq and 90 or -90, Position = UDim2.fromScale(izq and 1 or 0, 0.5), AnchorPoint = Vector2.new(0.5, 0.5),
		SizeConstraint = Enum.SizeConstraint.RelativeYY, Size = UDim2.fromScale(1, 0.042), ImageRectOffset = Vector2.new(0, 216), ImageRectSize = Vector2.new(1010, 60), ZIndex = 2}, f)
	f.Parent = parent
	return f, img
end
-- telón: Shenlong cruza la pantalla de lado a lado arrastrando la oscuridad. Devuelve la función que lo retira
function Tinta.telon(gui)
	local capa = Instance.new("Frame")
	capa.Name, capa.BackgroundTransparency, capa.Size, capa.Position, capa.Active, capa.Parent = "Telon", 1, UDim2.fromScale(1, 1), UDim2.fromScale(-1.9, 0), true, gui
	Tinta.lomo("izq", {Position = UDim2.fromScale(1.25, 0.5), Size = UDim2.fromScale(1.7, 1.8), BackgroundTransparency = 0}, capa)
	local cola = Tinta.lomo("der", {Position = UDim2.fromScale(-0.3, 0.5), Size = UDim2.fromScale(0.8, 1.8), BackgroundTransparency = 0, Rotation = 5}, capa)
	cola.ZIndex = 0
	local v = Tinta.vivo("nada", {AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.fromScale(1.62, 0.5), Size = UDim2.fromScale(1.5, 1), ZIndex = 5}, function() return true end, nil, true)
	local a = Instance.new("UIAspectRatioConstraint")
	a.AspectRatio, a.Parent = 2048 / 180, v.marco
	v.siguiente, v.ojoTam, v.vuelo, v.marco.Parent = 1e18, 40, 1, capa
	Tinta.tw(capa, {Position = UDim2.new()}, 0.6, Enum.EasingStyle.Quad)
	task.wait(0.62)
	return function()
		Tinta.tw(capa, {Position = UDim2.fromScale(2, 0)}, 0.65, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
		task.delay(0.75, function() capa:Destroy() end)
	end
end
-- el nivel del jugador, dentro de Shenlong enroscado
function Tinta.emblema(ancho, props, fuente, activo, parent)
	local v = Tinta.vivo("aro", {Size = UDim2.fromOffset(ancho, math.floor(ancho * 606 / 508))}, activo, nil)
	for k, o in pairs(props) do v.marco[k] = o end
	v.ojoTam = ancho * 0.16
	Tinta.img(Tinta.DISCO, Tinta.INK, {Name = "Fondo", Position = UDim2.fromScale(0.446, 0.617), Size = UDim2.fromScale(0.7, 0.587), ImageTransparency = 0.35, ZIndex = 0}, v.marco)
	local function letra(y, alto, texto)
		local l = Instance.new("TextLabel")
		l.BackgroundTransparency, l.AnchorPoint, l.Position, l.Size = 1, Vector2.new(0.5, 0.5), UDim2.fromScale(0.446, y), UDim2.fromScale(0.56, alto)
		l.FontFace, l.TextScaled, l.TextColor3, l.Text, l.ZIndex = fuente, true, Tinta.HUESO, texto, 4
		local s = Instance.new("UIStroke")
		s.Color, s.Thickness, s.Transparency, s.Parent = Tinta.INK, 2, 0.15, l
		l.Parent = v.marco
		return l
	end
	letra(0.49, 0.085, "NIVEL")
	v.numero = letra(0.655, 0.29, "1")
	v.marco.Parent = parent
	return v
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
