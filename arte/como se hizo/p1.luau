local K=game.StarterPlayer.StarterPlayerScripts.Kamehameha
local function cambia(m,lista) local s=m.Source for i,c in lista do local a,b=s:find(c[1],1,true) assert(a,m.Name.." no encontrado "..i..": "..c[1]:sub(1,70)) assert(not s:find(c[1],b+1,true),m.Name.." repetido "..i) s=s:sub(1,a-1)..c[2]..s:sub(b+1) end local f,e=loadstring(s) assert(f,m.Name.." no compila: "..tostring(e)) m.Source=s end
cambia(K.Tinta,{
{'SHENLONG = "rbxassetid://124988380001044", SHENFILA = "rbxassetid://112579288283578", -- retratos del Shenlong 3D del juego: de pie (607 x 1024) y tumbado (dos mitades)',
 'SHENLONG = "rbxassetid://116306518506388", SHENLUZ = "rbxassetid://115249902966468", -- retratos del Shenlong 3D del juego: de pie (607 x 1024), y el mismo con las escamas encendidas\n\tSHENFILA = "rbxassetid://134948532614463", SHENRUGE = "rbxassetid://132961650435943", SHENARO = "rbxassetid://72681853882428", -- tumbado (dos mitades), rugiendo y enroscado en aro; cada hoja trae también su versión encendida\n\tBARRAS = "rbxassetid://73075671784185", -- riel, relleno de escamas (gris, para teñir), filo de luz y cresta de púas'},
{"-- tu panel de vida va grande", [==[
-- barra de escamas: riel de cuerno y escamas que se encienden hasta donde toca. capas = colores, de abajo arriba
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
-- viste un botón con placas: laca naranja si está activo, oscura (u otra pieza) si no. El letrero copia el texto del botón
function Tinta.boton(b, apagada, encendida, margen)
	b.BackgroundTransparency, b.TextTransparency, b.AutoButtonColor = 1, 1, false
	local m = margen or 0
	local off = Tinta.tablon(apagada or "oscura", nil, {Name = "Placa", Size = UDim2.new(1, m, 1, 4), ZIndex = 1}, b)
	local on = Tinta.tablon(encendida or "laca", nil, {Name = "Laca", Size = UDim2.new(1, m, 1, 4), ZIndex = 1, Visible = false}, b)
	local brasa = Tinta.tablon("tablonbrasa", Color3.fromRGB(255, 140, 50), {Name = "Brasa", Size = UDim2.new(1, m, 1, 4), ZIndex = 2, ImageTransparency = 1}, b)
	local l = Instance.new("TextLabel")
	l.Name, l.BackgroundTransparency, l.AnchorPoint, l.Position, l.Size, l.ZIndex = "Letrero", 1, Vector2.new(0.5, 0.5), UDim2.fromScale(0.5, 0.5), UDim2.new(1, math.max(m - 16, -16), 1, 0), 3
	l.TextTruncate = Enum.TextTruncate.AtEnd
	local s = Instance.new("UIStroke")
	s.Color, s.Thickness, s.Transparency, s.Parent = Tinta.INK, 1.2, 0.25, l
	local function copia()
		l.Text, l.TextSize, l.FontFace, l.TextColor3 = b.Text, b.TextSize, b.FontFace, b.TextColor3
		local c = b.BackgroundColor3
		on.Visible = c.R > 0.6 and c.G < 0.5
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
-- hoja = {id, {trozos {x, y, w, h}}, idLuz, {trozos encendidos}}; eje = "x" (tumbado) o "y" (de pie)
Tinta.POSES = {
	pie = {hoja = {"SHENLONG", {{0, 0, 607, 1024}}, "SHENLUZ", {{0, 0, 607, 1024}}}, eje = "y", n = 28, onda = 0.013, vueltas = 7, ojo = {0.69, 0.105}},
	fila = {hoja = {"SHENFILA", {{0, 0, 802, 240}, {0, 256, 800, 240}}, "SHENFILA", {{0, 512, 802, 240}, {0, 768, 800, 240}}}, eje = "x", n = 36, onda = 0.035, vueltas = 9, ojo = {0.0765, 0.683}},
	ruge = {hoja = {"SHENRUGE", {{0, 0, 1000, 507}}, "SHENRUGE", {{0, 516, 1000, 507}}}, eje = "x", n = 34, onda = 0.016, vueltas = 4, ojo = {0.247, 0.424}},
	aro = {hoja = {"SHENARO", {{0, 0, 508, 606}}, "SHENARO", {{514, 0, 508, 606}}}, eje = "y", n = 1, onda = 0, vueltas = 0, ojo = {0.446, 0.22}},
}
local vivos, reloj = {}, nil
local function mover(v, t, calma)
	local p = v.pose
	local ola = (t - v.salida) / v.tarda -- por dónde va la luz, de la cabeza a la cola
	if ola > 1.5 and t > v.siguiente then v.salida, v.tarda, v.fuerza, v.siguiente = t, 2.6, 0.55, t + 6.5 + math.random() * 3 end
	if p.n == 1 then -- el aro respira y la luz le da la vuelta
		if not calma then v.escala.Scale, v.marco.Rotation = 1 + 0.012 * math.sin(t * 1.5), 1.1 * math.sin(t * 0.8) end
		v.giro.Rotation = (t * 70) % 360
		v.tiras[1][2].ImageTransparency = 1 - math.clamp(math.max(v.base, 0.55 + 0.2 * math.sin(t * 1.5), math.exp(-((ola - 0.4) / 0.3) ^ 2) * v.fuerza), 0, 1)
	else
		local largo = p.eje == "x" and v.marco.AbsoluteSize.Y or v.marco.AbsoluteSize.X
		local s = v.escalaPadre()
		for i, par in ipairs(v.tiras) do
			local u = (i - 0.5) / p.n
			if not calma then
				local a = p.onda * largo / s * (0.22 + 0.78 * math.min(1, u * 1.7)) * math.sin(t * 1.7 - u * p.vueltas)
				local pos = p.eje == "x" and UDim2.new((i - 1) / p.n, 0, 0, a) or UDim2.new(0, a, (i - 1) / p.n, 0)
				par[1].Position, par[2].Position = pos, pos
			end
			local luz = math.max(v.base * (0.75 + 0.25 * math.sin(t * 6 - u * 14)), math.exp(-((u - ola) / 0.11) ^ 2) * v.fuerza)
			par[2].ImageTransparency = 1 - math.clamp(luz, 0, 1) * (1 - v.transparencia)
		end
	end
	local brillo = math.exp(-((ola - 0.05) / 0.25) ^ 2) * v.fuerza
	v.ojo.ImageTransparency = (0.62 - 0.12 * math.sin(t * 2.3)) * (1 - math.clamp(math.max(brillo, v.base), 0, 1))
	v.ojo.Size = UDim2.fromOffset(v.ojoTam * (1 + 0.9 * brillo), v.ojoTam * (1 + 0.9 * brillo))
end
function Tinta.vivo(pose, props, activo, parent)
	local p = Tinta.POSES[pose]
	local f = Instance.new("Frame")
	f.Name, f.BackgroundTransparency = "Shenlong", 1
	for k, v in pairs(props) do f[k] = v end
	local v = {marco = f, pose = p, tiras = {}, base = 0, fuerza = 0, salida = -10, tarda = 1, siguiente = 0, transparencia = 0, activo = activo, ojoTam = 46}
	local trozos = p.hoja[2]
	local porTrozo = p.n / #trozos
	for i = 1, p.n do
		local par = {}
		for c = 1, 2 do
			local r = p.hoja[c * 2][math.ceil(i / porTrozo)]
			local k = (i - 1) % porTrozo
			local e = p.n > 1 and 1.03 or 1 -- las tiras se montan un pelo para que no se vea la junta
			local x = p.eje == "x"
			par[c] = Tinta.img(Tinta[p.hoja[c * 2 - 1]], Color3.new(1, 1, 1), {Name = c == 1 and "Tira" or "Luz", AnchorPoint = Vector2.zero, ZIndex = c, ImageTransparency = c - 1,
				Position = x and UDim2.fromScale((i - 1) / p.n, 0) or UDim2.fromScale(0, (i - 1) / p.n), Size = x and UDim2.fromScale(e / p.n, 1) or UDim2.fromScale(1, e / p.n),
				ImageRectOffset = x and Vector2.new(r[1] + r[3] / porTrozo * k, r[2]) or Vector2.new(r[1], r[2] + r[4] / porTrozo * k),
				ImageRectSize = x and Vector2.new(r[3] / porTrozo * (k == porTrozo - 1 and 1 or e), r[4]) or Vector2.new(r[3], r[4] / porTrozo * (k == porTrozo - 1 and 1 or e))}, f)
			if k == porTrozo - 1 and p.n > 1 then par[c].Size = x and UDim2.fromScale(1 / p.n, 1) or UDim2.fromScale(1, 1 / p.n) end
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
	v.ojo = Tinta.dojo("luz", Color3.fromRGB(255, 60, 24), {Name = "Ojo", Position = UDim2.fromScale(p.ojo[1], p.ojo[2]), Size = UDim2.fromOffset(46, 46), ImageTransparency = 0.6, ZIndex = 3}, f)
	function v.escalaPadre() return math.max(f.AbsoluteSize.X, 1) / math.max(f.Size.X.Offset > 0 and f.Size.X.Offset or f.AbsoluteSize.X, 1) end
	function v.pulso(fuerza, tarda) -- la luz sale de la cabeza y llega a la cola
		local t = os.clock()
		v.salida, v.tarda, v.fuerza, v.siguiente = t, tarda or 0.9, fuerza or 1, t + 7
	end
	function v.alfa(a)
		v.transparencia = a
		for _, par in ipairs(v.tiras) do par[1].ImageTransparency = a end
	end
	f.Parent = parent
	table.insert(vivos, v)
	if not reloj then
		local ultimo = 0
		reloj = game:GetService("RunService").RenderStepped:Connect(function()
			local t = os.clock()
			if t - ultimo < 1 / 40 then return end
			ultimo = t
			local calma = game:GetService("GuiService").ReducedMotionEnabled
			for _, x in ipairs(vivos) do if x.marco.Visible and x.activo() then mover(x, t, calma) end end
		end)
	end
	return v
end
-- el nivel del jugador, dentro de Shenlong enroscado
function Tinta.emblema(ancho, props, fuente, activo, parent)
	local v = Tinta.vivo("aro", {Size = UDim2.fromOffset(ancho, math.floor(ancho * 606 / 508))}, activo, nil)
	for k, x in pairs(props) do v.marco[k] = x end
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
-- tu panel de vida va grande]==]},
})
return "ok "..#K.Tinta.Source