--[[
====================================================
Kamehameha / MenuPages.lua  (ModuleScript)
====================================================
Páginas del administrador de habilidades, además de la de técnicas que ya
construye Menu.lua:

  CONTROLES  editor de teclas y botones (teclado y mando) con detección de
             conflictos, perfiles, restaurar, activar/desactivar combos,
             lista de combos y ajustes de los botones en pantalla.
  PROGRESO   nivel y experiencia del jugador, y por cada técnica: nivel que
             la desbloquea, maestría, mejoras y variantes de combo.

Menu.lua llama a Pages.Init(Menu, env) y a Pages.Refresh() cuando llegan datos.
Toda la lógica de controles vive en Controls.lua; aquí solo se presenta.
]]

local Skills    = require(game:GetService("ReplicatedStorage"):WaitForChild("SkillsConfig"))
local Controls  = require(script.Parent.Controls)
local Abilities = require(script.Parent.Abilities)
local HUD       = require(script.Parent.HUD)

local Pages = {}
local refreshFn = function() end
function Pages.Refresh() refreshFn() end

function Pages.Init(Menu, env)
	local make, corner, stroke, C, panel = env.make, env.corner, env.stroke, env.C, env.panel

	local function label(parent, props)
		local base = {BackgroundTransparency = 1, Font = Enum.Font.Gotham, TextSize = 13, TextColor3 = C.text,
			TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 4, Text = ""}
		for k, v in pairs(props) do base[k] = v end
		return make("TextLabel", base, parent)
	end
	local function button(parent, props, onClick)
		local base = {BackgroundColor3 = C.card, AutoButtonColor = false, Font = Enum.Font.GothamBold, TextSize = 13,
			TextColor3 = C.text, ZIndex = 4, Text = ""}
		for k, v in pairs(props) do base[k] = v end
		local b = make("TextButton", base, parent)
		corner(b, 8)
		local st = stroke(b, C.empty, 1, 0.3)
		if onClick then b.Activated:Connect(onClick) end
		return b, st
	end

	-- ═════════ Botones de página (cabecera) ═════════
	local ctrlPage = make("Frame", {Name = "Controles", Position = UDim2.new(0, 20, 0, 66), Size = UDim2.new(1, -40, 1, -106),
		BackgroundTransparency = 1, Visible = false, ZIndex = 3}, panel)
	local progPage = make("Frame", {Name = "Progreso", Position = UDim2.new(0, 20, 0, 66), Size = UDim2.new(1, -40, 1, -106),
		BackgroundTransparency = 1, Visible = false, ZIndex = 3}, panel)

	local current = "tecnicas"
	local pageBtns = {}
	local showPage
	for i, def in ipairs({{"tecnicas", "TÉCNICAS"}, {"controles", "CONTROLES"}, {"progreso", "PROGRESO"}}) do
		local b, st = button(panel, {Position = UDim2.new(0, 458 + (i - 1) * 110, 0, 14), Size = UDim2.new(0, 104, 0, 26),
			Text = def[2], TextSize = 12}, function() showPage(def[1]) end)
		pageBtns[def[1]] = {b = b, st = st}
	end

	-- ═════════ CONTROLES ═════════
	local rowsFrame = make("ScrollingFrame", {Position = UDim2.new(0, 0, 0, 0), Size = UDim2.new(0, 474, 1, -74),
		BackgroundColor3 = C.card, BorderSizePixel = 0, ScrollBarThickness = 4, CanvasSize = UDim2.new(0, 0, 0, 0),
		AutomaticCanvasSize = Enum.AutomaticSize.Y, ZIndex = 3}, ctrlPage)
	corner(rowsFrame, 10)
	make("UIPadding", {PaddingTop = UDim.new(0, 8), PaddingBottom = UDim.new(0, 8), PaddingLeft = UDim.new(0, 10),
		PaddingRight = UDim.new(0, 10)}, rowsFrame)
	make("UIListLayout", {Padding = UDim.new(0, 4), SortOrder = Enum.SortOrder.LayoutOrder}, rowsFrame)

	local head = make("Frame", {LayoutOrder = 0, Size = UDim2.new(1, 0, 0, 16), BackgroundTransparency = 1, ZIndex = 4}, rowsFrame)
	label(head, {Size = UDim2.new(0, 240, 1, 0), Text = "ACCIÓN", Font = Enum.Font.GothamBold, TextSize = 11, TextColor3 = C.cyan})
	label(head, {Position = UDim2.new(0, 248, 0, 0), Size = UDim2.new(0, 96, 1, 0), Text = "TECLADO", Font = Enum.Font.GothamBold,
		TextSize = 11, TextColor3 = C.cyan, TextXAlignment = Enum.TextXAlignment.Center})
	label(head, {Position = UDim2.new(0, 350, 0, 0), Size = UDim2.new(0, 96, 1, 0), Text = "MANDO", Font = Enum.Font.GothamBold,
		TextSize = 11, TextColor3 = C.cyan, TextXAlignment = Enum.TextXAlignment.Center})

	local status = label(ctrlPage, {Position = UDim2.new(0, 0, 1, -70), Size = UDim2.new(0, 474, 0, 34), TextWrapped = true,
		TextColor3 = C.dim, TextYAlignment = Enum.TextYAlignment.Top,
		Text = "Haz clic en una tecla o botón para cambiarlo."})
	local function say(msg, color)
		status.Text = msg
		status.TextColor3 = color or C.dim
	end

	local listening -- {dev, action}
	local pending   -- {dev, action, key, other}  conflicto esperando decisión
	local conflictBtns = {}
	local refreshControls

	local function actionName(id)
		for _, a in ipairs(Skills.actions) do
			if a.id == id then return a.name end
		end
		return id
	end

	local function cancelCapture()
		if listening then
			listening = nil
			Controls.capture(nil)
		end
		pending = nil
	end

	local function startCapture(dev, action)
		cancelCapture()
		listening = {dev = dev, action = action}
		say(string.format("Pulsa %s para «%s»…  (o pulsa Cancelar)", dev == "kb" and "una tecla" or "un botón del mando", actionName(action)), C.cyan)
		Controls.capture(function(key, keyDev)
			listening = nil
			if key == "Escape" then
				say("Cancelado. No se cambió nada.")
			elseif keyDev ~= dev then
				say(dev == "kb" and "Eso fue un botón del mando: para el teclado pulsa una tecla." or "Eso fue una tecla: para el mando pulsa un botón.", C.warn)
			elseif not Controls.validKey(dev, key) then
				say(string.format("[%s] no se puede asignar: la usa el movimiento, la cámara o Roblox.", Controls.keyName(dev, key)), C.warn)
			else
				local other = Controls.conflict(dev, action, key)
				if other then
					-- no se guarda nada hasta que el jugador decida
					pending = {dev = dev, action = action, key = key, other = other}
					say(string.format("[%s] ya se usa en «%s». ¿Qué hago?", Controls.keyName(dev, key), actionName(other)), C.warn)
				elseif Controls.assign(dev, action, key) then
					say(string.format("«%s» ahora es [%s]. Guardado.", actionName(action), Controls.keyName(dev, key)), C.good)
				end
			end
			refreshControls()
		end)
		refreshControls()
	end

	local function resolve(mode)
		local p = pending
		pending = nil
		if p and mode ~= "cancel" then
			Controls.assign(p.dev, p.action, p.key, mode == "swap")
			say(mode == "swap"
				and string.format("Intercambiadas: «%s» y «%s». Guardado.", actionName(p.action), actionName(p.other))
				or string.format("«%s» ahora es [%s]; «%s» quedó sin asignar. Guardado.", actionName(p.action), Controls.keyName(p.dev, p.key), actionName(p.other)), C.good)
		else
			cancelCapture()
			say("Cancelado. No se cambió nada.")
		end
		refreshControls()
	end
	for i, def in ipairs({{"swap", "Intercambiar"}, {"replace", "Reemplazar"}, {"cancel", "Cancelar"}}) do
		conflictBtns[i] = button(ctrlPage, {Position = UDim2.new(0, (i - 1) * 160, 1, -32), Size = UDim2.new(0, 152, 0, 28),
			Text = def[2], Visible = false}, function() resolve(def[1]) end)
	end

	local rows = {}
	for i, a in ipairs(Skills.actions) do
		local row = make("Frame", {LayoutOrder = i, Size = UDim2.new(1, 0, 0, 30), BackgroundTransparency = 1, ZIndex = 4}, rowsFrame)
		local name = label(row, {Size = UDim2.new(0, 240, 1, 0), TextTruncate = Enum.TextTruncate.AtEnd})
		local r = {action = a.id, name = name, base = a.name}
		for _, dev in ipairs({"kb", "pad"}) do
			local b, st = button(row, {Position = UDim2.new(0, dev == "kb" and 248 or 350, 0, 1), Size = UDim2.new(0, 96, 0, 28)},
				function()
					if Controls.has(dev, a.id) then
						startCapture(dev, a.id)
					elseif dev == "pad" and Skills.slotIndex[a.id] then
						say("En mando, las ranuras 5-8 son «Página 2» + el botón de las ranuras 1-4. Cambia esos.")
					else
						say("Esa acción no se usa en este dispositivo.")
					end
				end)
			r[dev], r[dev .. "Stroke"] = b, st
		end
		rows[i] = r
	end

	-- columna derecha
	local right = make("ScrollingFrame", {Name = "Derecha", Position = UDim2.new(0, 488, 0, 0), Size = UDim2.new(1, -488, 1, 0), BackgroundTransparency = 1, ZIndex = 3,
		BorderSizePixel = 0, ScrollBarThickness = 4, CanvasSize = UDim2.new(0, 0, 0, 610)}, ctrlPage)
	make("UIPadding", {PaddingRight = UDim.new(0, 8)}, right)
	label(right, {Size = UDim2.new(1, 0, 0, 14), Text = "PERFIL DE TECLADO", Font = Enum.Font.GothamBold, TextSize = 11, TextColor3 = C.cyan})
	local profileBtns = {}
	for i, p in ipairs(Skills.profiles) do
		local b, st = button(right, {Position = UDim2.new(0, 0, 0, 18 + (i - 1) * 32), Size = UDim2.new(1, 0, 0, 28),
			Text = p.name .. "   ·   " .. p.desc, TextSize = 12}, function()
			cancelCapture()
			Controls.applyProfile(p.name)
			say("Perfil «" .. p.name .. "» aplicado. Guardado.", C.good)
		end)
		profileBtns[p.name] = {b = b, st = st}
	end
	local profileNow = label(right, {Position = UDim2.new(0, 0, 0, 114), Size = UDim2.new(1, 0, 0, 16), TextColor3 = C.dim, TextSize = 12})
	button(right, {Position = UDim2.new(0, 0, 0, 134), Size = UDim2.new(1, 0, 0, 28), Text = "Restaurar predeterminados (teclado y mando)", TextSize = 12}, function()
		cancelCapture()
		Controls.reset()
		say("Controles restaurados. Guardado.", C.good)
	end)
	local comboBtn, comboStroke = button(right, {Position = UDim2.new(0, 0, 0, 168), Size = UDim2.new(1, 0, 0, 28), TextSize = 12}, function()
		Controls.setCombos(not Controls.combosEnabled)
	end)
	local comboList = label(right, {Position = UDim2.new(0, 0, 0, 200), Size = UDim2.new(1, 0, 0, 100), TextSize = 11, TextWrapped = true,
		RichText = true, TextYAlignment = Enum.TextYAlignment.Top, TextColor3 = C.dim})

	label(right, {Position = UDim2.new(0, 0, 0, 306), Size = UDim2.new(1, 0, 0, 14), Text = "BARRA Y BOTONES EN PANTALLA", Font = Enum.Font.GothamBold,
		TextSize = 11, TextColor3 = C.cyan})
	local function stepper(y, title, get, set, fmt)
		label(right, {Position = UDim2.new(0, 0, 0, y), Size = UDim2.new(0, 110, 0, 26), Text = title, TextSize = 12})
		local value = label(right, {Position = UDim2.new(0, 150, 0, y), Size = UDim2.new(0, 70, 0, 26), TextXAlignment = Enum.TextXAlignment.Center})
		button(right, {Position = UDim2.new(0, 114, 0, y), Size = UDim2.new(0, 32, 0, 26), Text = "−", TextSize = 16}, function() set(-0.1) end)
		button(right, {Position = UDim2.new(0, 224, 0, y), Size = UDim2.new(0, 32, 0, 26), Text = "+", TextSize = 16}, function() set(0.1) end)
		return function() value.Text = fmt(get()) end
	end
	local function changePref(field, delta)
		local p = table.clone(Controls.prefs)
		p[field] = p[field] + delta
		Controls.setPrefs(p)
	end
	local paintScale = stepper(324, "Tamaño", function() return Controls.prefs.scale end, function(d) changePref("scale", d) end,
		function(v) return math.floor(v * 100 + 0.5) .. " %" end)
	local paintAlpha = stepper(354, "Transparencia", function() return Controls.prefs.alpha end, function(d) changePref("alpha", d) end,
		function(v) return math.floor(v * 100 + 0.5) .. " %" end)
	local posBtns = {}
	for i, def in ipairs({{"left", "Izquierda"}, {"center", "Centro"}, {"right", "Derecha"}}) do
		local b, st = button(right, {Position = UDim2.new(0, (i - 1) * 104, 0, 386), Size = UDim2.new(0, 98, 0, 26), Text = def[2], TextSize = 12}, function()
			local p = table.clone(Controls.prefs)
			p.pos = def[1]
			Controls.setPrefs(p)
		end)
		posBtns[def[1]] = {b = b, st = st}
	end

	-- pulsar izq./centro/der. también deshace una posición arrastrada
	for pos, entry in pairs(posBtns) do
		entry.b.Activated:Connect(function()
			local p = table.clone(Controls.prefs)
			p.pos, p.hx, p.hy, p.ax, p.ay = pos, nil, nil, nil, nil
			Controls.setPrefs(p)
		end)
	end
	button(right, {Name = "Mover", Position = UDim2.new(0, 0, 0, 418), Size = UDim2.new(1, 0, 0, 28), Text = "Mover barra y botones (arrastrar)", TextSize = 12}, function()
		cancelCapture()
		Menu.Close()
		task.delay(0.25, function() HUD.EditLayout(env.hotbar) end)
	end)

	-- Perfiles propios con nombre
	label(right, {Position = UDim2.new(0, 0, 0, 456), Size = UDim2.new(1, 0, 0, 14), Text = "MIS PERFILES (máx. " .. Skills.MAX_CUSTOM_PROFILES .. ")",
		Font = Enum.Font.GothamBold, TextSize = 11, TextColor3 = C.cyan})
	local nameBox = make("TextBox", {Name = "NombrePerfil", Position = UDim2.new(0, 0, 0, 474), Size = UDim2.new(0, 180, 0, 28), BackgroundColor3 = C.card,
		BorderSizePixel = 0, Text = "", PlaceholderText = "Nombre del perfil", PlaceholderColor3 = C.dim, Font = Enum.Font.Gotham, TextSize = 12,
		TextColor3 = C.text, ClearTextOnFocus = false, ZIndex = 4}, right)
	corner(nameBox, 8)
	button(right, {Name = "GuardarPerfil", Position = UDim2.new(0, 186, 0, 474), Size = UDim2.new(1, -186, 0, 28), Text = "Guardar actual", TextSize = 12}, function()
		cancelCapture()
		local typed = nameBox.Text
		local ok, err = Controls.saveCustom(typed)
		if ok then
			say("Perfil «" .. Controls.profile .. "» guardado con los controles actuales.", C.good)
			nameBox.Text = ""
		else
			say(err, C.warn)
		end
	end)
	local customRows = {}
	for i = 1, Skills.MAX_CUSTOM_PROFILES do
		local b, st = button(right, {Name = "Perfil" .. i, Position = UDim2.new(0, 0, 0, 508 + (i - 1) * 32), Size = UDim2.new(1, -36, 0, 28), TextSize = 12}, function()
			cancelCapture()
			if Controls.applyCustom(i) then say("Perfil «" .. Controls.profile .. "» aplicado. Guardado.", C.good) end
		end)
		local del = button(right, {Name = "Borrar" .. i, Position = UDim2.new(1, -30, 0, 508 + (i - 1) * 32), Size = UDim2.new(0, 30, 0, 28), Text = "X", TextColor3 = C.warn}, function()
			local c = Controls.custom[i]
			if c and Controls.deleteCustom(i) then say("Perfil «" .. c.name .. "» borrado.") end
		end)
		customRows[i] = {b = b, st = st, del = del}
	end

	local function mark(entry, on, color)
		entry.b.BackgroundColor3 = on and C.equipped or C.card
		entry.st.Color = on and (color or C.cyan) or C.empty
		entry.st.Transparency = on and 0 or 0.3
	end

	refreshControls = function()
		for _, r in ipairs(rows) do
			local ab = Skills.slotIndex[r.action] and env.bindings[r.action] and Abilities.get(env.bindings[r.action])
			if r.action == Skills.TRANSFORM_SLOT then
				ab = env.bindings[r.action] and Abilities.get(env.bindings[r.action])
			end
			r.name.Text = r.base .. (ab and ("  ·  " .. ab.name) or "")
			for _, dev in ipairs({"kb", "pad"}) do
				local b, st = r[dev], r[dev .. "Stroke"]
				local isListening = listening and listening.dev == dev and listening.action == r.action
				local isPending = pending and pending.dev == dev and (pending.action == r.action or pending.other == r.action)
				if Controls.has(dev, r.action) then
					b.Text = isListening and "…" or Controls.keyName(dev, Controls[dev][r.action])
					b.TextColor3 = (Controls[dev][r.action] == "") and C.warn or C.text
				else
					local derived = Controls.label(r.action, dev)
					b.Text = (derived ~= "") and derived or "—"
					b.TextColor3 = C.dim
				end
				st.Color = isListening and C.cyan or (isPending and C.warn or C.empty)
				st.Transparency = (isListening or isPending) and 0 or 0.3
				st.Thickness = (isListening or isPending) and 2 or 1
			end
		end
		for i, b in ipairs(conflictBtns) do b.Visible = (pending ~= nil) or (i == 3 and listening ~= nil) end
		for name, entry in pairs(profileBtns) do mark(entry, Controls.profile == name) end
		profileNow.Text = "Perfil actual: " .. Controls.profile
		for i, row in ipairs(customRows) do
			local c = Controls.custom[i]
			row.b.Visible, row.del.Visible = c ~= nil, c ~= nil
			if c then
				row.b.Text = c.name
				mark(row, Controls.profile == c.name)
			end
		end
		comboBtn.Text = "Combos avanzados: " .. (Controls.combosEnabled and "ACTIVADOS" or "DESACTIVADOS")
		comboBtn.TextColor3 = Controls.combosEnabled and C.good or C.dim
		comboStroke.Color = Controls.combosEnabled and C.good or C.empty
		local lines = {}
		for _, vid in ipairs(Skills.variantOrder) do
			local v = Skills.variants[vid]
			local base = Abilities.get(v.base)
			local ok = Menu.variantUnlocked(vid)
			lines[#lines + 1] = string.format('<font color="%s"><b>%s</b></font>  %s  <font color="#96A8CD">%s</font>',
				ok and "#78FFAA" or "#FFAA78", v.name, Menu.triggerText(v),
				ok and "" or string.format("(maestría %d de %s)", v.mastery, base and base.name or v.base))
		end
		comboList.Text = table.concat(lines, "\n")
		paintScale()
		paintAlpha()
		for pos, entry in pairs(posBtns) do mark(entry, Controls.prefs.pos == pos and not Controls.prefs.hx) end
	end

	-- ═════════ PROGRESO ═════════
	local levelLabel = label(progPage, {Size = UDim2.new(0, 150, 0, 30), Font = Enum.Font.GothamBlack, TextSize = 24, TextColor3 = C.cyan})
	local xpBg = make("Frame", {Position = UDim2.new(0, 160, 0, 6), Size = UDim2.new(1, -160, 0, 14), BackgroundColor3 = Color3.fromRGB(10, 14, 28),
		BorderSizePixel = 0, ZIndex = 4}, progPage)
	corner(xpBg, 7)
	local xpFill = make("Frame", {Size = UDim2.new(0, 0, 1, 0), BackgroundColor3 = C.cyan, BorderSizePixel = 0, ZIndex = 5}, xpBg)
	corner(xpFill, 7)
	local xpText = label(progPage, {Position = UDim2.new(0, 160, 0, 22), Size = UDim2.new(1, -160, 0, 16), TextColor3 = C.dim, TextSize = 12})
	local tree = make("ScrollingFrame", {Position = UDim2.new(0, 0, 0, 46), Size = UDim2.new(1, 0, 1, -46), BackgroundColor3 = C.card,
		BorderSizePixel = 0, ScrollBarThickness = 4, CanvasSize = UDim2.new(0, 0, 0, 0), AutomaticCanvasSize = Enum.AutomaticSize.Y, ZIndex = 3}, progPage)
	corner(tree, 10)
	make("UIPadding", {PaddingTop = UDim.new(0, 8), PaddingBottom = UDim.new(0, 8), PaddingLeft = UDim.new(0, 12), PaddingRight = UDim.new(0, 12)}, tree)
	make("UIListLayout", {Padding = UDim.new(0, 4), SortOrder = Enum.SortOrder.LayoutOrder}, tree)

	local function refreshProgress()
		local d = Menu.data
		local level = d.level or 1
		levelLabel.Text = "NIVEL " .. level
		if d.xpNext then
			local span = d.xpNext - d.xpCur
			xpFill.Size = UDim2.new(math.clamp(((d.xp or 0) - d.xpCur) / math.max(span, 1), 0, 1), 0, 1, 0)
			xpText.Text = string.format("%d / %d de experiencia para el nivel %d   ·   ganas experiencia haciendo daño", math.floor((d.xp or 0) - d.xpCur), span, level + 1)
		else
			xpFill.Size = UDim2.new(1, 0, 1, 0)
			xpText.Text = d.level and "Nivel máximo" or "Cargando tus datos…"
		end
		for _, ch in ipairs(tree:GetChildren()) do
			if ch:IsA("Frame") then ch:Destroy() end
		end
		local order = 0
		for _, cat in ipairs(Abilities.categories) do
			order = order + 1
			local h = make("Frame", {LayoutOrder = order, Size = UDim2.new(1, 0, 0, 22), BackgroundTransparency = 1, ZIndex = 4}, tree)
			label(h, {Size = UDim2.new(1, 0, 1, 0), Text = "RAMA: " .. cat.name:upper(), Font = Enum.Font.GothamBold, TextSize = 12, TextColor3 = cat.color})
			local list = Abilities.getByCategory(cat.id)
			table.sort(list, function(a, b)
				local la, lb = (Skills.skills[a.id] and Skills.skills[a.id].level) or 1, (Skills.skills[b.id] and Skills.skills[b.id].level) or 1
				if la ~= lb then return la < lb end
				return a.name < b.name
			end)
			for _, ab in ipairs(list) do
				local sk = Skills.skills[ab.id]
				if sk then
					order = order + 1
					local unlocked = (Menu.unlocked == nil) or Menu.unlocked[ab.id] == true
					local m = (d.mastery and d.mastery[ab.id]) or {level = 1, points = 0, cur = 0, next = Skills.MASTERY_STEPS[2]}
					local variants = {}
					for _, vid in ipairs(Skills.variantOrder) do
						local v = Skills.variants[vid]
						if v.base == ab.id then
							variants[#variants + 1] = string.format("%s %s (maestría %d): %s", Menu.variantUnlocked(vid) and "✔" or "✖", v.name, v.mastery, v.desc)
						end
					end
					local row = make("Frame", {LayoutOrder = order, Size = UDim2.new(1, 0, 0, (#variants > 0) and 44 or 26), BackgroundTransparency = 1, ZIndex = 4}, tree)
					label(row, {Size = UDim2.new(0, 190, 0, 22), Text = ab.name, Font = Enum.Font.GothamBold, TextSize = 14,
						TextColor3 = unlocked and C.text or C.dim})
					label(row, {Position = UDim2.new(0, 194, 0, 0), Size = UDim2.new(0, 170, 0, 22), TextSize = 12,
						Text = unlocked and "✔ Desbloqueada" or ("✖ Se desbloquea en el nivel " .. (sk.level or 1)),
						TextColor3 = unlocked and C.good or C.warn})
					label(row, {Position = UDim2.new(0, 372, 0, 0), Size = UDim2.new(0, 96, 0, 22), TextSize = 12,
						Text = string.format("Maestría %d / %d", m.level, #Skills.MASTERY_STEPS)})
					local bg = make("Frame", {Position = UDim2.new(0, 470, 0, 8), Size = UDim2.new(0, 110, 0, 6), BackgroundColor3 = Color3.fromRGB(10, 14, 28),
						BorderSizePixel = 0, ZIndex = 4}, row)
					corner(bg, 3)
					local frac = m.next and math.clamp((m.points - m.cur) / math.max(m.next - m.cur, 0.01), 0, 1) or 1
					local fl = make("Frame", {Size = UDim2.new(frac, 0, 1, 0), BackgroundColor3 = ab.color, BorderSizePixel = 0, ZIndex = 5}, bg)
					corner(fl, 3)
					label(row, {Position = UDim2.new(0, 590, 0, 0), Size = UDim2.new(1, -590, 0, 22), TextSize = 12, TextColor3 = C.dim,
						Text = (m.level <= 1) and "sin mejoras todavía: úsala" or string.format("-%d %% ki  ·  -%d %% enfriam.", math.floor((1 - Skills.kiMult(m.level)) * 100 + 0.5),
							math.floor((1 - Skills.cooldownMult(m.level)) * 100 + 0.5))})
					if #variants > 0 then
						label(row, {Position = UDim2.new(0, 14, 0, 22), Size = UDim2.new(1, -14, 0, 18), TextSize = 11, TextColor3 = C.dim,
							TextTruncate = Enum.TextTruncate.AtEnd, Text = table.concat(variants, "   ")})
					end
				end
			end
		end
	end

	-- ═════════ Cambio de página ═════════
	showPage = function(name)
		current = name
		cancelCapture()
		for _, o in ipairs(env.technique) do o.Visible = (name == "tecnicas") end
		ctrlPage.Visible = (name == "controles")
		progPage.Visible = (name == "progreso")
		for n, entry in pairs(pageBtns) do
			local on = (n == name)
			entry.b.BackgroundColor3 = on and C.cyan or C.card
			entry.b.TextColor3 = on and C.panel or C.text
			entry.st.Transparency = on and 1 or 0.3
		end
		refreshFn()
	end

	refreshFn = function()
		if current == "controles" then refreshControls() end
		if current == "progreso" then refreshProgress() end
	end
	Controls.onChanged(function() refreshFn() end)
	Menu.ShowPage = function(name) showPage(name) end
	Menu.CancelCapture = cancelCapture
	showPage("tecnicas")
end

return Pages
