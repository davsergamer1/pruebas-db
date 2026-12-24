local K=game.StarterPlayer.StarterPlayerScripts.Kamehameha
local function cambia(m,lista) local s=m.Source for i,c in lista do local a,b=s:find(c[1],1,true) assert(a,m.Name.." no encontrado "..i..": "..c[1]:sub(1,70)) assert(not s:find(c[1],b+1,true),m.Name.." repetido "..i) s=s:sub(1,a-1)..c[2]..s:sub(b+1) end local f,e=loadstring(s) assert(f,m.Name.." no compila: "..tostring(e)) m.Source=s end
K.MenuStats.Source=game.ServerStorage.Toon_retirado.Antes_menu_epico.MenuStats.Source local s=K.MenuStats.Source
-- fuera la barra pintada a pincel
local a=s:find("local TRAZO = ",1,true) local b=s:find("function Stats.Init",1,true) s=s:sub(1,a-1)..'local HUESO, APAGADA = Color3.fromRGB(240, 232, 214), Color3.fromRGB(70, 62, 56)\n\n'..s:sub(b) K.MenuStats.Source=s
cambia(K.MenuStats,{
{"bar = 15, barY = 60, points = 32}","bar = 19, barY = 57, points = 32}"},{"bar = 9, barY = 48, points = 24}","bar = 13, barY = 44, points = 24}"},{"bar = 15, barY = 65, points = 34}","bar = 20, barY = 62, points = 34}"},
{"	local make, corner, stroke, C, F, text, Stage = ","	local Tinta = env.Tinta\n	local make, corner, stroke, C, F, text, Stage = "},
{[[	local level = text(left, {Size = UDim2.new(1, 60, 0, 92), FontFace = F.title, TextSize = 92, Rotation = 0, TextColor3 = C.text})
	env.inkEdge(level, 5)
	local xpBg = make("Frame", {Position = UDim2.fromOffset(-6, 100), Size = UDim2.fromOffset(330, 26), BackgroundTransparency = 1, BackgroundColor3 = C.dark, BorderSizePixel = 0}, left)
	corner(xpBg, 12)
	brocha(xpBg, RIEL, 1).Size = UDim2.fromScale(1, 1)
	local xpFill = brocha(xpBg, C.orange, 2)
	local xpGloss = make("Frame", {Visible = false, Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.new(1, 1, 1), BorderSizePixel = 0, ZIndex = 2}, xpFill)
	corner(xpGloss, 12)
	local xpShine = make("UIGradient", {Rotation = 20, Offset = Vector2.new(-1, 0), Transparency = NumberSequence.new({NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.4, 1),
		NumberSequenceKeypoint.new(0.5, 0.3), NumberSequenceKeypoint.new(0.6, 1), NumberSequenceKeypoint.new(1, 1)})}, xpGloss)
	local xpText = text(left, {Position = UDim2.fromOffset(4, 133),]],
[[	-- Shenlong enroscado guarda tu nivel; debajo, la experiencia enciende las escamas
	local emblema = Tinta.emblema(236, {Position = UDim2.fromOffset(34, -30)}, F.title, function() return page.Visible and Menu.isOpen end, left)
	local xp = Tinta.escamas({Name = "Experiencia", AnchorPoint = Vector2.zero, Position = UDim2.fromOffset(-6, 258), Size = UDim2.fromOffset(326, 24)}, {C.cyan}, left)
	local xpText = text(left, {Position = UDim2.fromOffset(4, 283),]]},
{"Position = UDim2.fromOffset(0, 178), Size = UDim2.new(1, 0, 0, 30), Text = \"Poder de pelea\", FontFace = F.title, TextSize = 27","Position = UDim2.fromOffset(4, 314), Size = UDim2.fromOffset(120, 54), Text = \"PODER\\nDE PELEA\", FontFace = F.title, TextSize = 22"},
{"Position = UDim2.fromOffset(0, 204), Size = UDim2.new(1, 0, 0, 72), FontFace = F.title, TextSize = 70","Position = UDim2.fromOffset(96, 308), Size = UDim2.new(1, -90, 0, 64), FontFace = F.title, TextSize = 60"},
{"Position = UDim2.fromOffset(2, 312), Size = UDim2.new(1, 0, 0, 48)","Position = UDim2.fromOffset(4, 414), Size = UDim2.new(1, 0, 0, 44)"},
{[[make("Frame", {Position = UDim2.fromOffset((i - 1) * 46, 292), Size = UDim2.fromOffset(40, 8), BackgroundColor3 = RIEL, BorderSizePixel = 0}, left)]],[[Tinta.dojo("bola", APAGADA, {Name = "Esfera" .. i, AnchorPoint = Vector2.zero, Position = UDim2.fromOffset((i - 1) * 40, 378), Size = UDim2.fromOffset(33, 33)}, left)]]},
{"una muesca por nivel","una esfera por nivel"},
{"		SkillIcons.ball(row.orb, i)\n",[[		Tinta.tablon("tablon" .. (i % 3 + 1), nil, {Name = "Placa", Size = UDim2.new(1, 30, 1, -5), ZIndex = 0}, r)
		SkillIcons.ball(row.orb, i)
		Tinta.dojo("aro", def.color, {Name = "Aro", Size = UDim2.fromScale(1.12, 1.12), ZIndex = 3}, row.orb)
]]},
{[[		row.bar = make("Frame", {BackgroundTransparency = 1, BorderSizePixel = 0}, r)
		brocha(row.bar, RIEL, 1).Size = UDim2.fromScale(1, 1)
		row.gift = brocha(row.bar, HUESO, 2) -- lo que regala el nivel
		row.fill, row.paint = brocha(row.bar, C.orange, 3) -- lo que has puesto tú]],
[[		row.bar = Tinta.escamas({Name = "Barra", AnchorPoint = Vector2.zero}, {HUESO, def.color}, r) -- hueso: lo que regala el nivel; color: lo que has puesto tú
		row.paint = row.bar.capas[2].img]]},
{[[img = make("ImageLabel", {AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.new(1, 8, 1, 0), Image = TRAZO, ImageRectOffset = Vector2.new(20, 0), ImageRectSize = Vector2.new(860, 200), ImageColor3 = C.orange, BackgroundTransparency = 1, ZIndex = 1}, b)]],[[img = Tinta.tablon("laca", nil, {Size = UDim2.new(1, 6, 1, 0), ZIndex = 1}, b)]]},
{[[	corner(reset, 6)
]],[[	Tinta.boton(reset)
]]},
{'		level.Text = "Nivel " .. lv\n','		emblema.numero.Text = tostring(lv)\n'},
{"			TW(xpFill, {Size = UDim2.fromScale(math.clamp(((d.xp or 0) - d.xpCur) / math.max(span, 1), 0, 1), 1)}, 0.5)","			xp.pon(1, math.clamp(((d.xp or 0) - d.xpCur) / math.max(span, 1), 0, 1), 0.7)"},
{"			TW(xpFill, {Size = UDim2.fromScale(d.level and 1 or 0, 1)}, 0.5)","			xp.pon(1, d.level and 1 or 0, 0.7)"},
{"p.BackgroundColor3 = i <= lv % Skills.BONUS_EVERY and HUESO or RIEL","p.ImageColor3 = i <= lv % Skills.BONUS_EVERY and Color3.new(1, 1, 1) or APAGADA"},
{[[			TW(r.gift, {Size = UDim2.fromScale((v + gift) / top, 1)}, 0.35, BACK)
			r.fill.Visible = v > 0
			TW(r.fill, {Size = UDim2.fromScale(v / top, 1)}, 0.35, BACK)]],[[			r.bar.pon(1, (v + gift) / top, 0.6)
			r.bar.pon(2, v / top, 0.6)]]},
{"				TW(r.paint, {ImageColor3 = C.orange}, 0.45)","				TW(r.paint, {ImageColor3 = def.color}, 0.45)\n				emblema.pulso(1, 0.8)"},
{"				b.img.ImageColor3 = can and (j == 1 and C.orange or C.empty) or C.card","				b.img.ImageRectOffset, b.img.ImageColor3 = Vector2.new(can and j == 1 and 0 or 512, 800), can and Color3.new(1, 1, 1) or Color3.fromRGB(120, 120, 120)"},
{"leftHome, leftScale.Scale = UDim2.fromOffset(22, under + 8), 0.9","leftHome, leftScale.Scale = UDim2.fromOffset(22, under + 34), 0.86"},
{'leftScale.Scale = (m == "compact") and 0.72 or 1','leftScale.Scale = (m == "compact") and 0.66 or 1'},
{'(m == "compact") and 70 or 104))','(m == "compact") and 66 or 106))'},
{"r.bar.Position, r.bar.Size = ","r.bar.riel.Position, r.bar.riel.Size = "},
{"			r.fill.Size, r.gift.Size = UDim2.fromScale(0, 1), UDim2.fromScale(0, 1)\n","			r.bar.pon(1, 0) r.bar.pon(2, 0)\n"},
{[[		xpFill.Size = UDim2.fromScale(0, 1)
		xpShine.Offset = Vector2.new(-1, 0)
		task.delay(0.5, function() TW(xpShine, {Offset = Vector2.new(1, 0)}, 0.8) end)
]],"		xp.pon(1, 0)\n		emblema.pulso(1, 1.6)\n"},
})
return "ok"