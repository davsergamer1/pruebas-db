local K=game.StarterPlayer.StarterPlayerScripts.Kamehameha
local function cambia(m,lista) local s=m.Source for i,c in lista do local a,b=s:find(c[1],1,true) assert(a,m.Name.." no encontrado "..i..": "..c[1]:sub(1,70)) assert(not s:find(c[1],b+1,true),m.Name.." repetido "..i) s=s:sub(1,a-1)..c[2]..s:sub(b+1) end local f,e=loadstring(s) assert(f,m.Name.." no compila: "..tostring(e)) m.Source=s end
cambia(K.Menu,{
-- barra
{[[local shen = Tinta.img(Tinta.SHENLONG, Color3.new(1, 1, 1), {Name = "Shenlong", AnchorPoint = Vector2.zero, Position = UDim2.fromOffset(-114, -130), Size = UDim2.fromOffset(344, 580), ZIndex = 0}, hotbar)
local ojo = Tinta.dojo("luz", Color3.fromRGB(255, 60, 24), {Name = "Ojo", Position = UDim2.fromScale(0.692, 0.119), Size = UDim2.fromOffset(46, 46), ImageTransparency = 0.6}, shen)
local function mirada() -- al usar una técnica le arden los ojos
	ojo.ImageTransparency, ojo.Size = 0, UDim2.fromOffset(84, 84)
	TW(ojo, {ImageTransparency = 0.6, Size = UDim2.fromOffset(46, 46)}, 0.8)
end]],
[[local vivo = Tinta.vivo("pie", {Position = UDim2.fromOffset(-114, -130), Size = UDim2.fromOffset(344, 580), ZIndex = 0}, function() return hotbar.Visible end, hotbar)
local shen = vivo.marco
local function mirada() vivo.pulso(1) end -- al usar una técnica le arden los ojos y la luz le baja por las escamas]]},
{"	s.fill.Offset = Vector2.new((ch and","	if ch then vivo.base = 0.65 * math.clamp(ch, 0, 1) end -- mientras cargas, se va encendiendo entero\n	s.fill.Offset = Vector2.new((ch and"},
{"	if t == nil then\n		for _, k in ipairs(keysFor(id)) do","	if t == nil then\n		vivo.base = 0\n		for _, k in ipairs(keysFor(id)) do"},
{"pagina.Visible, shen.Visible, shen.ImageTransparency = touch, not touch, prefs.alpha","pagina.Visible, shen.Visible = touch, not touch\n	vivo.alfa(prefs.alpha)"},
-- cabecera
{"nav = 25, navGap = 26, navH = 44","nav = 24, navGap = 40, navH = 42"},{"nav = 23, navGap = 20, navH = 36","nav = 20, navGap = 34, navH = 32"},{"nav = 24, navGap = 14, navH = 42","nav = 21, navGap = 30, navH = 38"},
{[[	inkEdge(b, 2.5)
	local line = make("ImageLabel", {Position = UDim2.new(-0.03, 0, 1, -8), Size = UDim2.new(0, 0, 0, 12), Image = TRAZO, ImageColor3 = C.orange, BackgroundTransparency = 1}, b)
	local grow]],[[	b.BackgroundColor3 = C.card
	local traje = Tinta.boton(b, "tablon" .. (i % 3 + 1), "laca", 34) -- cada página es una placa de escamas; la abierta, laca encendida
	local grow]]},
{[[		TW(b, {TextColor3 = C.text, TextTransparency = on and 0 or 0.35}, 0.15)
		TW(line, {Size = UDim2.new(on and 1.2 or 0, 0, 0, 12)}, 0.2)]],[[		b.BackgroundColor3 = on and C.orange or C.card
		TW(traje.letrero, {TextTransparency = on and 0 or 0.25}, 0.15)
		TW(traje.brasa, {ImageTransparency = on and 0.1 or 1}, 0.25)]]},
{[[corner(closeBtn, 23)
sheen(closeBtn, 1, 0.5)]],[[closeBtn.BackgroundTransparency, closeBtn.TextTransparency = 1, 1
Tinta.dojo("bola", nil, {Name = "Bola", Size = UDim2.fromScale(1.08, 1.08), ZIndex = 1}, closeBtn) -- cerrar es una esfera
text(closeBtn, {Text = "X", Size = UDim2.fromScale(1, 1), FontFace = F.title, TextSize = 24, TextColor3 = Color3.fromRGB(74, 10, 4), TextXAlignment = Enum.TextXAlignment.Center, ZIndex = 3})]]},
-- placa del nivel
{[[local plateRail = make("Frame", {Position = UDim2.fromScale(0, 1), Size = UDim2.new(1, 0, 0, 5), BackgroundColor3 = C.card, BorderSizePixel = 0, ZIndex = 5}, plate) -- experiencia
local plateFill = make("Frame", {Size = UDim2.fromScale(0, 1), BackgroundColor3 = C.orange, BorderSizePixel = 0, ZIndex = 6}, plateRail)]],
[[local plateBar = Tinta.escamas({Name = "Experiencia", AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 1, -3), Size = UDim2.new(1, 14, 0, 15), ZIndex = 5}, {C.cyan}, plate) -- experiencia]]},
{"	plateFill.Size = UDim2.fromScale(falta and math.clamp(1 - falta / math.max(d.xpNext - d.xpCur, 1), 0, 1) or 1, 1)","	plateBar.pon(1, falta and math.clamp(1 - falta / math.max(d.xpNext - d.xpCur, 1), 0, 1) or 1)"},
-- Shenlong tumbado
{[[local gearRail = make("Frame", {Name = "Shenlong", BackgroundTransparency = 1}, band) -- tumbado sobre tus ranuras: cabeza a la izquierda, cola a la derecha
Tinta.img(Tinta.SHENFILA, Color3.new(1, 1, 1), {Name = "Cabeza", AnchorPoint = Vector2.zero, Position = UDim2.new(), Size = UDim2.fromScale(802 / 1600, 1), ImageRectSize = Vector2.new(802, 240)}, gearRail)
Tinta.img(Tinta.SHENFILA, Color3.new(1, 1, 1), {Name = "Cola", AnchorPoint = Vector2.zero, Position = UDim2.fromScale(0.5, 0), Size = UDim2.fromScale(0.5, 1), ImageRectOffset = Vector2.new(0, 256), ImageRectSize = Vector2.new(800, 240)}, gearRail)]],
[[local vivoFila = Tinta.vivo("fila", {}, function() return panel.Visible and tech.Visible end, band) -- tumbado sobre tus ranuras: cabeza a la izquierda, cola a la derecha
local gearRail = vivoFila.marco]]},
{'		Stage.Sound("equip")\n','		Stage.Sound("equip")\n		vivoFila.pulso(1) -- al equipar, la luz le recorre el cuerpo\n'},
-- tablón
{'Menu.boardFrame = board\n',[[Menu.boardFrame = board
local vivoRuge = Tinta.vivo("ruge", {AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.52), Size = UDim2.fromOffset(1000, 507), ZIndex = 1}, function() return panel.Visible and boardHolder.Visible end, board) -- Shenlong rugiendo detrás de Controles y Progreso
vivoRuge.alfa(0.5)
]]},
{'(mode == "wide") and 960 or 860), H - under','(mode == "wide") and 1180 or 860), H - under'},
{"	paintStains()\n	if Menu.stats then",[[	do -- llena el tablón sin salirse
		local bw, bh = boardHolder.Size.X.Offset, boardHolder.Size.Y.Offset
		local w = math.min(bw * 1.06, bh * 1000 / 507 * 1.1)
		vivoRuge.marco.Size, vivoRuge.ojoTam = UDim2.fromOffset(w, w * 0.507), w * 0.08
		vivoFila.ojoTam = gearRail.Size.X.Offset * 0.03
	end
	paintStains()
	if Menu.stats then]]},
{"	board = board, boardHolder","	Tinta = Tinta, visible = function() return panel.Visible end, board = board, boardHolder"},
{"MenuStats.Init(Menu, {Stage = Stage,","MenuStats.Init(Menu, {Tinta = Tinta, Stage = Stage,"},
{"		slideIn(boardHolder, UDim2.fromOffset(0, 60), 0)","		slideIn(boardHolder, UDim2.fromOffset(0, 60), 0)\n		vivoRuge.pulso(1, 1.4)"},
})
return "ok"