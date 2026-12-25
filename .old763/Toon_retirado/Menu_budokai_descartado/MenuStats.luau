--[[
====================================================
Kamehameha / MenuStats.lua  (ModuleScript)
====================================================
Página ESTADÍSTICAS del menú: a la izquierda tu nivel, tu experiencia y tu
poder de pelea; en el centro tu personaje con una esfera de energía por
estadística (MenuStage); a la derecha, cuántos puntos llevas en cada una y los
botones para gastar los que te queden.

  - La barra de colores de arriba enseña cómo has repartido todos tus puntos.
  - Mantener pulsado +1 sigue sumando.
El cliente solo pide gastar puntos (remote SpendStat): el servidor decide.
Las cifras están en ReplicatedStorage.SkillsConfig.
]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local GuiService = game:GetService("GuiService")
local Skills = require(ReplicatedStorage:WaitForChild("SkillsConfig"))
local CFG = require(script.Parent.Config)
local SkillIcons = require(script.Parent.SkillIcons)

local Stats = {}

local function pct(m) return math.floor((m - 1) * 100 + 0.5) end
local EFFECT = { -- lo que da ahora mismo cada estadística
	vida = function(st) return Skills.maxHealth(st) .. " de vida" end,
	fuerza = function(st) return "+" .. pct(Skills.meleeMult(st)) .. " % de daño" end,
	poder = function(st) return "+" .. pct(Skills.kiPowerMult(st)) .. " % de daño" end,
	energia = function(st) return Skills.maxKi(st, CFG.KI_MAX) .. " de ki" end,
}
local GAIN = {vida = "+3 por punto", fuerza = "+1 % por punto", poder = "+1 % por punto", energia = "+1 por punto"}
local function dots(n) -- 12345 -> 12.345
	local s = tostring(math.floor(n + 0.5))
	while true do
		local r, k = s:gsub("^(%d+)(%d%d%d)", "%1.%2", 1)
		s = r
		if k == 0 then return s end
	end
end
Stats.dots = dots

-- Medidas de cada diseño (ver LAYOUTS en Menu.lua)
local SIZES = {
	wide    = {paper = 460, pad = 18, head = 92, row = 86, orb = 50, name = 25, sub = 14, num = 50, btn = 44, bar = 15, barY = 60, points = 32},
	compact = {paper = 452, pad = 14, head = 62, row = 64, orb = 38, name = 21, sub = 14, num = 36, btn = 42, bar = 9, barY = 48, points = 24},
	tall    = {paper = 560, pad = 20, head = 98, row = 92, orb = 54, name = 28, sub = 16, num = 50, btn = 50, bar = 15, barY = 65, points = 34},
}

local Tinta = require(script.Parent.Tinta)
local AMARILLO = Color3.fromRGB(255, 196, 44)
local HUESO, RIEL = Color3.fromRGB(248, 246, 238), Color3.fromRGB(34, 54, 126)
-- barra de veinte tramos inclinados, recortada según cuánto haya
local function brocha(padre, color, z)
	local corte = Instance.new("Frame")
	corte.BackgroundTransparency, corte.ClipsDescendants, corte.BorderSizePixel, corte.Size, corte.ZIndex = 1, true, 0, UDim2.fromScale(0, 1), z
	local img = Instance.new("ImageLabel")
	img.Name, img.Image, img.ImageColor3, img.BackgroundTransparency, img.ZIndex = "Pintura", Tinta.SEGMENTOS, color, 1, z
	img.Parent, corte.Parent = corte, padre
	local function medir() -- el dibujo mide lo que la barra entera, no lo que el recorte
		img.Size = UDim2.fromOffset(padre.Size.X.Offset, padre.Size.Y.Offset)
	end
	padre:GetPropertyChangedSignal("Size"):Connect(medir)
	medir()
	return corte, img
end

function Stats.Init(Menu, env)
	local make, corner, stroke, C, F, text, Stage = env.make, env.corner, env.stroke, env.C, env.F, env.text, env.Stage
	local function TW(o, p, t, sty, dir)
		local tw = TweenService:Create(o, TweenInfo.new(t or 0.2, sty or Enum.EasingStyle.Quad, dir or Enum.EasingDirection.Out), p)
		tw:Play()
		return tw
	end
	local BACK = Enum.EasingStyle.Back
	local remote
	task.spawn(function() remote = ReplicatedStorage:WaitForChild("KamehamehaRemotes", 30):WaitForChild("SpendStat", 30) end)

	local page = make("Frame", {Name = "Estadisticas", Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Visible = false, ZIndex = 4}, env.panel)

	-- Un número que sube contando hasta su valor
	local function counter(label, fmt)
		local v = make("NumberValue", {Value = 0}, label)
		v.Changed:Connect(function(x) label.Text = fmt(x) end)
		local first = true
		return function(n)
			if first or GuiService.ReducedMotionEnabled then first = false v.Value = n label.Text = fmt(n) return end
			if v.Value ~= n then TW(v, {Value = n}, 0.45) end
		end
	end

	-- ── Izquierda: nivel, experiencia y poder de pelea ──
	local left = make("Frame", {Name = "Nivel", Size = UDim2.fromOffset(330, 330), BackgroundTransparency = 1}, page)
	local leftScale = make("UIScale", {}, left)
	local level = text(left, {Size = UDim2.new(1, 60, 0, 92), FontFace = F.title, TextSize = 92, Rotation = 0, TextColor3 = C.text})
	env.inkEdge(level, 5)
	local xpBg = make("Frame", {Position = UDim2.fromOffset(-6, 100), Size = UDim2.fromOffset(330, 18), BackgroundTransparency = 1, BackgroundColor3 = C.dark, BorderSizePixel = 0}, left)
	corner(xpBg, 12)
	brocha(xpBg, RIEL, 1).Size = UDim2.fromScale(1, 1)
	local xpFill, xpPinta = brocha(xpBg, Color3.new(1, 1, 1), 2)
	Tinta.metal(xpPinta, table.unpack(Tinta.KI))
	local xpGloss = make("Frame", {Visible = false, Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.new(1, 1, 1), BorderSizePixel = 0, ZIndex = 2}, xpFill)
	corner(xpGloss, 12)
	local xpShine = make("UIGradient", {Rotation = 20, Offset = Vector2.new(-1, 0), Transparency = NumberSequence.new({NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.4, 1),
		NumberSequenceKeypoint.new(0.5, 0.3), NumberSequenceKeypoint.new(0.6, 1), NumberSequenceKeypoint.new(1, 1)})}, xpGloss)
	local xpText = text(left, {Position = UDim2.fromOffset(4, 133), Size = UDim2.new(1, 40, 0, 22), FontFace = F.bold, TextSize = 17})
	env.inkEdge(xpText, 1.5)
	local powTitle = text(left, {Position = UDim2.fromOffset(0, 178), Size = UDim2.new(1, 0, 0, 30), Text = "PODER DE PELEA", FontFace = F.title, TextSize = 25, TextColor3 = C.cyan})
	env.inkEdge(powTitle, 3)
	local power = text(left, {Position = UDim2.fromOffset(0, 204), Size = UDim2.new(1, 0, 0, 72), FontFace = F.title, TextSize = 84, TextColor3 = Color3.new(1, 1, 1), Rotation = 0})
	Tinta.metal(power, Color3.fromRGB(255, 240, 150), Color3.fromRGB(255, 190, 40), Color3.fromRGB(238, 92, 16))
	env.inkEdge(power, 5)
	local setPower = counter(power, dots)
	local tip = text(left, {Position = UDim2.fromOffset(2, 312), Size = UDim2.new(1, 0, 0, 48), FontFace = F.bold, TextSize = 17, TextWrapped = true, TextYAlignment = Enum.TextYAlignment.Top,
		Text = ""})
	env.inkEdge(tip, 1.5)
	-- camino al próximo regalo: una muesca por nivel
	local pips = {}
	for i = 1, Skills.BONUS_EVERY do
		pips[i] = make("Frame", {Position = UDim2.fromOffset((i - 1) * 46, 292), Size = UDim2.fromOffset(40, 8), BackgroundTransparency = 1, BorderSizePixel = 0}, left)
		pips[i] = {f = pips[i], img = Tinta.franja(RIEL, 10, {Size = UDim2.new(1, 0, 0, 10)}, pips[i])}
	end

	-- ── Derecha: las estadísticas, en papel ──
	local holder = make("Frame", {Name = "Papel", AnchorPoint = Vector2.new(1, 0), Size = UDim2.fromOffset(460, 500), BackgroundTransparency = 1, ZIndex = 4}, page)
	local back = make("Frame", {Visible = false, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.new(1, 3, 1, 3), Rotation = 0, BackgroundColor3 = C.cyan, BorderSizePixel = 0}, holder)
	corner(back, 6)
	make("UIGradient", {Rotation = 90, Transparency = NumberSequence.new({NumberSequenceKeypoint.new(0, 0.15), NumberSequenceKeypoint.new(0.35, 0.8), NumberSequenceKeypoint.new(1, 0.55)})}, back) -- filo dorado que se apaga
	local paper = make("Frame", {Name = "Hoja", Size = UDim2.fromScale(1, 1), BackgroundColor3 = C.paper, BorderSizePixel = 0, ZIndex = 2}, holder)
	corner(paper, 5)
	paper.BackgroundTransparency = 0.05
	local points = text(paper, {FontFace = F.title, TextSize = 32, TextColor3 = C.cyan})
	local used = text(paper, {FontFace = F.bold, TextSize = 14, TextColor3 = C.inkSoft, TextXAlignment = Enum.TextXAlignment.Right})
	-- barra de reparto: un tramo de color por estadística, y lo que falta por gastar
	local split = make("Frame", {Name = "Reparto", Visible = false, BackgroundColor3 = Color3.fromRGB(40, 45, 56), BorderSizePixel = 0}, paper)
	corner(split, 7)
	stroke(split, C.dark, 1)
	local splitParts = {}
	for i, id in ipairs(Skills.statOrder) do
		splitParts[id] = make("Frame", {Name = id, Size = UDim2.fromScale(0, 1), BackgroundColor3 = Skills.stats[id].color, BorderSizePixel = 0}, split)
		corner(splitParts[id], 7)
	end

	local S = SIZES.wide
	local rows, last = {}, nil
	local function spend(id, n) if remote then remote:FireServer(id, n) end end
	local function canSpend(id)
		local d = Menu.data
		return (d.points or 0) > 0 and ((d.stats and d.stats[id]) or 0) < Skills.STAT_MAX
	end
	local function press(id, n, b)
		b.scale.Scale = 0.86
		TW(b.scale, {Scale = 1}, 0.2, BACK)
		if canSpend(id) then spend(id, n) else Stage.Sound("deny") end
	end
	for i, id in ipairs(Skills.statOrder) do
		local def = Skills.stats[id]
		local r = make("Frame", {Name = id, BackgroundTransparency = 1}, paper)
		local row = {frame = r, btns = {}, shown = 0}
		row.orb = make("Frame", {BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0.5)}, r)
		SkillIcons.ball(row.orb, i)
		row.orbScale = make("UIScale", {}, row.orb)
		row.name = text(r, {Text = Tinta.mayus(def.name), FontFace = F.title, TextColor3 = C.ink})
		row.effect = text(r, {FontFace = F.bold, TextColor3 = C.inkSoft, RichText = true})
		row.num = text(r, {Text = "0", FontFace = F.title, TextColor3 = C.ink, TextXAlignment = Enum.TextXAlignment.Right})
		row.max = text(r, {Text = "", FontFace = F.bold, TextColor3 = C.text, TextXAlignment = Enum.TextXAlignment.Right})
		row.setNum = counter(row.num, function(x) return tostring(math.floor(x + 0.5)) end)
		row.bar = make("Frame", {BackgroundTransparency = 1, BorderSizePixel = 0}, r)
		brocha(row.bar, RIEL, 1).Size = UDim2.fromScale(1, 1)
		row.gift = brocha(row.bar, AMARILLO, 2) -- lo que regala el nivel
		row.fill, row.paint = brocha(row.bar, C.orange, 3) -- lo que has puesto tú
		for j, n in ipairs({1, 10}) do
			local b = make("TextButton", {Name = "Mas" .. n, AnchorPoint = Vector2.new(0.5, 0.5), BackgroundTransparency = 1, Text = "", FontFace = F.title, TextColor3 = C.text, AutoButtonColor = false}, r)
			local rec = {b = b, img = Tinta.franja(C.orange, 42, {ZIndex = 1}, b),
				lab = make("TextLabel", {Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Text = "+" .. n, FontFace = F.title, TextColor3 = C.text, ZIndex = 2}, b), scale = make("UIScale", {}, b)}
			b.MouseEnter:Connect(function() TW(rec.scale, {Scale = 1.1}, 0.12, BACK) end)
			local down = 0
			local function up() down += 1 end
			b.MouseLeave:Connect(function() up() TW(rec.scale, {Scale = 1}, 0.12) end)
			b.InputBegan:Connect(function(input)
				if input.UserInputType ~= Enum.UserInputType.MouseButton1 and input.UserInputType ~= Enum.UserInputType.Touch then return end
				down += 1
				local my = down
				press(id, n, rec)
				if n ~= 1 then return end
				task.wait(0.4) -- mantener pulsado: sigue sumando
				while my == down and page.Visible and Menu.isOpen and canSpend(id) do
					press(id, 1, rec)
					task.wait(0.09)
				end
			end)
			UserInputService.InputEnded:Connect(function(input)
				if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then up() end
			end)
			b.Activated:Connect(function(input) -- con mando
				if input and input.UserInputType.Name:sub(1, 7) == "Gamepad" then press(id, n, rec) end
			end)
			row.btns[j] = rec
		end
		rows[id] = row
	end
	local reset = make("TextButton", {Name = "Reiniciar", BackgroundColor3 = C.empty, Text = "", FontFace = F.title, TextSize = 20, TextColor3 = C.text, AutoButtonColor = false}, paper)
	Tinta.inclinar(reset)
	local mode, armed = "wide", 0
	local function resetLabel(sure)
		reset.BackgroundColor3 = sure and C.red or C.empty
		reset.Text = sure and (mode == "compact" and "¿Seguro?" or "¿Seguro? Pulsa otra vez") or (mode == "compact" and "Recuperar" or "Recuperar mis puntos")
	end
	reset.Activated:Connect(function() -- pide confirmación con un segundo clic
		if os.clock() - armed < 3 then
			armed = 0
			resetLabel(false)
			spend("reset")
			return
		end
		local my = os.clock()
		armed = my
		resetLabel(true)
		task.delay(3, function() if armed == my then resetLabel(false) end end)
	end)

	-- "+10" que sale volando del número
	local function floatUp(row, n, color)
		local f = text(row.frame, {AnchorPoint = Vector2.new(0.5, 0.5), Position = row.num.Position + UDim2.fromOffset(row.num.Size.X.Offset - 22, 8), Size = UDim2.fromOffset(90, 40), Text = "+" .. n, FontFace = F.title, TextSize = S.num * 0.85,
			TextColor3 = color, TextXAlignment = Enum.TextXAlignment.Center, ZIndex = 20, Rotation = math.random(-10, 10)})
		local edge = env.inkEdge(f, 3)
		TW(f, {Position = f.Position - UDim2.fromOffset(0, 54), TextTransparency = 1}, 0.7)
		TW(edge, {Transparency = 1}, 0.7)
		task.delay(0.72, f.Destroy, f)
	end

	function Stats.Refresh()
		local d = Menu.data
		local lv, st = d.level or 1, d.stats or {}
		local free = d.points or 0
		level.Text = "NIVEL " .. lv
		if d.xpNext then
			local span = d.xpNext - d.xpCur
			TW(xpFill, {Size = UDim2.fromScale(math.clamp(((d.xp or 0) - d.xpCur) / math.max(span, 1), 0, 1), 1)}, 0.5)
			xpText.Text = string.format("Faltan %s de EXP para el nivel %d", dots(math.max(d.xpNext - (d.xp or 0), 1)), lv + 1)
		else
			TW(xpFill, {Size = UDim2.fromScale(d.level and 1 or 0, 1)}, 0.5)
			xpText.Text = d.level and "¡Nivel máximo!" or "Cargando tus datos…"
		end
		local gift, total = Skills.statBonus(lv), Skills.withBonus(st, lv)
		local top = Skills.STAT_MAX + Skills.statBonus(Skills.MAX_LEVEL)
		local nextGift = (math.floor(lv / Skills.BONUS_EVERY) + 1) * Skills.BONUS_EVERY
		local more = nextGift <= Skills.MAX_LEVEL
		for i, p in ipairs(pips) do p.f.Visible = more and mode ~= "tall" p.img.ImageColor3 = i <= lv % Skills.BONUS_EVERY and AMARILLO or RIEL end
		tip.Text = more and string.format("Al llegar al nivel %d: +%d en todas las estadísticas", nextGift, Skills.BONUS_STATS) or string.format("Tu nivel te da +%d en todas las estadísticas", gift)
		local spent = Skills.pointsUsed(st)
		setPower(Skills.battlePower(lv, st))
		points.Text = (free > 0) and string.format("%d %s para repartir", free, free == 1 and "punto" or "puntos") or "Sin puntos libres"
		points.TextColor3 = (free > 0) and C.cyan or C.inkSoft
		used.Text = string.format("%d de %d usados", spent, spent + free)
		local x = 0
		for _, id in ipairs(Skills.statOrder) do
			local share = (st[id] or 0) / math.max(spent + free, 1)
			TW(splitParts[id], {Position = UDim2.fromScale(x, 0), Size = UDim2.fromScale(share, 1)}, 0.35)
			splitParts[id].Visible = share > 0
			x += share
		end
		for id, r in pairs(rows) do
			local v, def = st[id] or 0, Skills.stats[id]
			local before = last and (last[id] or 0) or v
			r.setNum(v + gift)
			r.max.Text = gift > 0 and "+" .. gift .. " de regalo" or ""
			TW(r.gift, {Size = UDim2.fromScale((v + gift) / top, 1)}, 0.35, BACK)
			r.fill.Visible = v > 0
			TW(r.fill, {Size = UDim2.fromScale(v / top, 1)}, 0.35, BACK)
			r.effect.Text = EFFECT[id](total) .. ((mode == "compact") and "" or ('   <font color="#A6B4DC">' .. (v >= Skills.STAT_MAX and "al máximo" or GAIN[id]) .. "</font>"))
			if v > before and page.Visible and Menu.isOpen then -- acaba de subir
				Stage.Sound("spend", 0.8 + 0.9 * v / Skills.STAT_MAX)
				Stage.Spend(id, def.color)
				floatUp(r, v - before, def.color)
				r.orbScale.Scale = 1.4
				TW(r.orbScale, {Scale = 1}, 0.35, BACK)
				r.paint.ImageColor3 = Color3.new(1, 1, 1)
				TW(r.paint, {ImageColor3 = C.orange}, 0.45)
				r.num.TextSize = S.num * 1.35
				TW(r.num, {TextSize = S.num}, 0.3, BACK)
			end
			local can = free > 0 and v < Skills.STAT_MAX
			for j, b in ipairs(r.btns) do
				b.img.ImageColor3 = can and (j == 1 and C.orange or C.empty) or C.card
				b.lab.TextTransparency = can and 0 or 0.4
			end
		end
		if last and spent < Skills.pointsUsed(last) and page.Visible and Menu.isOpen then
			Stage.Sound("remove")
			Stage.Burst(C.cyan, 0.8)
		end
		last = table.clone(st)
		reset.Visible = spent > 0
	end

	-- Coloca todo según la pantalla. Devuelve el hueco que queda para el personaje: x0, y0, x1, y1
	local leftHome, holderHome = UDim2.new(), UDim2.new()
	function Stats.Layout(m, W, H, under, inset)
		mode, S = m, SIZES[m]
		local pad, inner = S.pad, S.paper - S.pad * 2
		local footer = (m == "compact") and 0 or ((m == "tall") and 58 or 52)
		local h = S.head + S.row * 4 + footer + 8
		local region
		if m == "tall" then
			holder.AnchorPoint = Vector2.new(0.5, 1)
			holderHome = UDim2.new(0.5, 0, 1, -22)
			leftHome, leftScale.Scale = UDim2.fromOffset(22, under + 8), 0.9
			region = {150, under, W, H - 22 - h - 6}
		else
			holder.AnchorPoint = Vector2.new(1, 0)
			local y = (m == "compact") and under + 2 or math.max(under + 6, (under + H - 14 - h) / 2)
			holderHome = UDim2.new(1, (m == "compact") and -14 or -34, 0, y)
			leftScale.Scale = (m == "compact") and 0.72 or 1
			leftHome = UDim2.fromOffset((m == "compact") and 22 or 40, math.max(inset + 6, (m == "compact") and 70 or 104))
			region = {(m == "compact") and 200 or 300, under - 4, W - 34 - S.paper + 10, H - 8}
		end
		tip.Visible = m ~= "tall"
		paper.BackgroundTransparency = (m == "wide") and 1 or 0.05
		left.Size = UDim2.fromOffset((m == "compact") and 250 or 330, 330)
		holder.Size, holder.Position, left.Position = UDim2.fromOffset(S.paper, h), holderHome, leftHome
		-- cabecera del papel
		points.TextSize = S.points
		points.Position, points.Size = UDim2.fromOffset(pad, pad - 8), UDim2.fromOffset(inner, S.points + 8)
		local splitY = S.head - ((m == "compact") and 20 or 30)
		split.Position, split.Size = UDim2.fromOffset(pad, splitY), UDim2.fromOffset(inner, (m == "compact") and 5 or 7)
		used.TextSize = S.sub
		if m == "compact" then -- "Recuperar" va arriba a la derecha: abajo no cabe
			reset.AnchorPoint, reset.Position, reset.Size, reset.TextSize = Vector2.new(1, 0), UDim2.new(1, -pad, 0, 6), UDim2.fromOffset(104, 30), 18
			used.Visible = false
		else
			reset.AnchorPoint, reset.Position, reset.Size, reset.TextSize = Vector2.new(0.5, 1), UDim2.new(0.5, 0, 1, -14), UDim2.new(1, -pad * 2, 0, footer - 12), 21
			used.Visible = true
			used.Position, used.Size = UDim2.fromOffset(pad, pad - 4), UDim2.fromOffset(inner, S.points)
		end
		resetLabel(false)
		-- filas
		for i, id in ipairs(Skills.statOrder) do
			local r = rows[id]
			r.frame.Position, r.frame.Size = UDim2.fromOffset(pad, S.head + (i - 1) * S.row), UDim2.fromOffset(inner, S.row)
			r.orb.Position, r.orb.Size = UDim2.fromOffset(S.orb / 2, S.orb / 2 + 2), UDim2.fromOffset(S.orb, S.orb)
			local tx = S.orb + 12
			local btnW = S.btn * 2 + 12
			local numX = inner - btnW - 12
			r.name.Position, r.name.Size, r.name.TextSize = UDim2.fromOffset(tx, 0), UDim2.fromOffset(numX - tx - 60, S.name + 4), S.name
			r.effect.Position, r.effect.Size, r.effect.TextSize = UDim2.fromOffset(tx, S.name + 4), UDim2.fromOffset(numX - tx, S.sub + 6), S.sub
			r.num.Position, r.num.Size, r.num.TextSize = UDim2.fromOffset(numX - 100, -4), UDim2.fromOffset(100, S.num * 0.86), S.num
			r.max.Position, r.max.Size, r.max.TextSize = UDim2.fromOffset(numX - 100, S.num * 0.84), UDim2.fromOffset(98, S.sub + 4), S.sub - 1
			r.bar.Position, r.bar.Size = UDim2.fromOffset(0, S.barY), UDim2.fromOffset(inner, S.bar)
			for j, b in ipairs(r.btns) do
				b.b.Size, b.lab.TextSize = UDim2.fromOffset(S.btn + ((j == 2) and 4 or 0), S.btn), S.btn * 0.54
				b.img.SliceScale = S.btn / 128
				b.b.Position = UDim2.fromOffset(inner - ((j == 1) and (S.btn * 1.5 + 12) or (S.btn / 2 + 2)), S.btn / 2 + 2)
			end
		end
		if page.Visible then Stats.Refresh() end
		return table.unpack(region)
	end

	-- Entrada: los paneles llegan por los lados y las filas caen una detrás de otra
	function Stats.Enter()
		if not page.Visible or GuiService.ReducedMotionEnabled then return end
		left.Position, holder.Position = leftHome - UDim2.fromOffset(480, 0), holderHome + ((mode == "tall") and UDim2.fromOffset(0, 640) or UDim2.fromOffset(560, 0))
		TW(left, {Position = leftHome}, 0.42, BACK)
		TW(holder, {Position = holderHome}, 0.42, BACK)
		for i, id in ipairs(Skills.statOrder) do
			local r = rows[id]
			local goal = UDim2.fromOffset(S.pad, S.head + (i - 1) * S.row)
			r.frame.Position = goal + UDim2.fromOffset(70 + i * 30, 0)
			TW(r.frame, {Position = goal}, 0.35 + i * 0.07, BACK)
			r.fill.Size, r.gift.Size = UDim2.fromScale(0, 1), UDim2.fromScale(0, 1)
		end
		xpFill.Size = UDim2.fromScale(0, 1)
		xpShine.Offset = Vector2.new(-1, 0)
		task.delay(0.5, function() TW(xpShine, {Offset = Vector2.new(1, 0)}, 0.8) end)
	end
	function Stats.Show(on)
		local was = page.Visible
		page.Visible = on
		if on then
			if not was then Stats.Enter() end
			Stats.Refresh()
		end
	end
end

return Stats
