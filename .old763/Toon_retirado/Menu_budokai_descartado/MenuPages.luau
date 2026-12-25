--[[
====================================================
Kamehameha / MenuPages.lua  (ModuleScript)
====================================================
Páginas del administrador de habilidades, además de la de técnicas que ya
construye Menu.lua:

  CONTROLES  editor de teclas y botones (teclado y mando) con detección de
             conflictos, perfiles, restaurar, activar/desactivar combos,
             lista de combos y ajustes de los botones en pantalla.
  ESTADÍSTICAS  la dibuja MenuStats.lua.
  PROGRESO   nivel y experiencia del jugador, y por cada técnica: nivel que
             la desbloquea, maestría, mejoras y variantes de combo.

Menu.lua llama a Pages.Init(Menu, env) y a Pages.Refresh() cuando llegan datos.
Toda la lógica de controles vive en Controls.lua; aquí solo se presenta.
]]

local Skills    = require(game:GetService("ReplicatedStorage"):WaitForChild("SkillsConfig"))
local Controls  = require(script.Parent.Controls)
local Abilities = require(script.Parent.Abilities)
local HUD       = require(script.Parent.HUD)
local SkillIcons = require(script.Parent.SkillIcons)

local Pages = {}
local refreshFn = function() end
function Pages.Refresh() refreshFn() end

function Pages.Init(Menu, env)
	local make, corner, stroke, C, panel = env.make, env.corner, env.stroke, env.C, env.board
	local F = env.F

	local function label(parent, props)
		local base = {BackgroundTransparency = 1, FontFace = F.body, TextSize = 15, TextColor3 = C.text,
			TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 4, Text = ""}
		for k, v in pairs(props) do base[k] = v end
		return make("TextLabel", base, parent)
	end
	local function button(parent, props, onClick)
		local base = {BackgroundColor3 = C.card, AutoButtonColor = false, FontFace = F.bold, TextSize = 15,
			TextColor3 = C.text, ZIndex = 4, Text = ""}
		for k, v in pairs(props) do base[k] = v end
		local b = make("TextButton", base, parent)
		require(script.Parent.Tinta).inclinar(b)
		local st = stroke(b, C.empty, 1, 1)
		if onClick then b.Activated:Connect(onClick) end
		return b, st
	end

	-- ═════════ Botones de página (cabecera) ═════════
	local ctrlPage = make("Frame", {Name = "Controles", Position = UDim2.new(0, 20, 0, 18), Size = UDim2.new(1, -40, 1, -36),
		BackgroundTransparency = 1, Visible = false, ZIndex = 3}, panel)
	local progPage = make("Frame", {Name = "Progreso", Position = UDim2.new(0, 20, 0, 18), Size = UDim2.new(1, -40, 1, -36),
		BackgroundTransparency = 1, Visible = false, ZIndex = 3}, panel)

	local current = "tecnicas"
	local pageBtns = {}
	local order = {} -- páginas en orden, para pasar de una a otra con LB / RB
	local showPage
	for i, def in ipairs({{"tecnicas", "Técnicas"}, {"estadisticas", "Estadísticas"}, {"controles", "Controles"}, {"progreso", "Progreso"}}) do
		order[i] = def[1]
		pageBtns[def[1]] = env.navButton(i, def[2], function() showPage(def[1]) end)
	end

	-- ═════════ CONTROLES ═════════
	local rowsFrame = make("ScrollingFrame", {Position = UDim2.new(0, 0, 0, 0), Size = UDim2.new(0, 474, 1, -74),
		BackgroundTransparency = 1, BorderSizePixel = 0, ScrollBarThickness = 4, CanvasSize = UDim2.new(0, 0, 0, 0),
		AutomaticCanvasSize = Enum.AutomaticSize.Y, ZIndex = 3}, ctrlPage)
	corner(rowsFrame, 10)
	make("UIPadding", {PaddingTop = UDim.new(0, 8), PaddingBottom = UDim.new(0, 8), PaddingLeft = UDim.new(0, 10),
		PaddingRight = UDim.new(0, 10)}, rowsFrame)
	make("UIListLayout", {Padding = UDim.new(0, 4), SortOrder = Enum.SortOrder.LayoutOrder}, rowsFrame)

	local head = make("Frame", {LayoutOrder = 0, Size = UDim2.new(1, 0, 0, 16), BackgroundTransparency = 1, ZIndex = 4}, rowsFrame)
	label(head, {Size = UDim2.new(0, 240, 1, 0), Text = "ACCIÓN", FontFace = F.bold, TextSize = 14, TextColor3 = C.dim})
	label(head, {Position = UDim2.new(0, 248, 0, 0), Size = UDim2.new(0, 96, 1, 0), Text = "TECLADO", FontFace = F.bold,
		TextSize = 14, TextColor3 = C.dim, TextXAlignment = Enum.TextXAlignment.Center})
	label(head, {Position = UDim2.new(0, 350, 0, 0), Size = UDim2.new(0, 96, 1, 0), Text = "MANDO", FontFace = F.bold,
		TextSize = 14, TextColor3 = C.dim, TextXAlignment = Enum.TextXAlignment.Center})

	local status = label(ctrlPage, {Position = UDim2.new(0, 0, 1, -70), Size = UDim2.new(0, 474, 0, 34), TextWrapped = true,
		TextColor3 = C.dim, TextYAlignment = Enum.TextYAlignment.Top,
		Text = "Haz clic en una tecla o botón para cambiarlo. Un toque de Alt fija la cámara."})
	local function say(msg, color)
		status.Text = msg
		status.TextColor3 = color or C.dim
	end

	local listening -- {dev, action}
	local pending   -- {dev, action, key, other}  conflicto esperando decisión
	local conflictBtns = {}
	local refreshControls
	local narrow = false -- pantalla vertical: una sola columna
	-- La lista ocupa toda la altura; solo deja sitio abajo cuando salen los botones de conflicto
	local function fitRows(busy)
		if narrow then return end
		rowsFrame.Size = UDim2.new(0, 474, 1, busy and -74 or -30)
		status.Position, status.Size = UDim2.new(0, 0, 1, busy and -70 or -22), UDim2.new(0, 474, 0, busy and 34 or 22)
	end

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
		local row = make("Frame", {LayoutOrder = i, Size = UDim2.new(1, 0, 0, 36), BackgroundColor3 = C.cardHover, BackgroundTransparency = (i % 2 == 0) and 0.65 or 1, BorderSizePixel = 0, ZIndex = 4}, rowsFrame)
		corner(row, 8)
		local name = label(row, {Position = UDim2.fromOffset(8, 0), Size = UDim2.new(0, 234, 1, 0), TextSize = 16, TextTruncate = Enum.TextTruncate.AtEnd})
		local r = {action = a.id, name = name, base = a.name}
		for _, dev in ipairs({"kb", "pad"}) do
			local b, st = button(row, {Position = UDim2.new(0, dev == "kb" and 248 or 350, 0, 3), Size = UDim2.new(0, 96, 0, 30), BackgroundColor3 = C.paper, TextColor3 = C.ink, FontFace = F.title, TextSize = 19},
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
	-- teclas fijas: solo se enseñan, no se cambian
	for j, f in ipairs({{"Recoger, hablar, usar (con aviso)", "H", "ButtonX"}, {"Bajar mientras vuelas", "Ctrl izq.", ""}}) do
		local i = #Skills.actions + j
		local row = make("Frame", {LayoutOrder = i, Size = UDim2.new(1, 0, 0, 36), BackgroundColor3 = C.cardHover, BackgroundTransparency = (i % 2 == 0) and 0.65 or 1, BorderSizePixel = 0, ZIndex = 4}, rowsFrame)
		corner(row, 8)
		label(row, {Position = UDim2.fromOffset(8, 0), Size = UDim2.new(0, 234, 1, 0), TextSize = 16, Text = f[1], TextTruncate = Enum.TextTruncate.AtEnd})
		label(row, {Position = UDim2.fromOffset(248, 0), Size = UDim2.new(0, 96, 1, 0), Text = f[2], FontFace = F.title, TextSize = 19, TextXAlignment = Enum.TextXAlignment.Center})
		label(row, {Position = UDim2.fromOffset(350, 0), Size = UDim2.new(0, 96, 1, 0), Text = Controls.keyName("pad", f[3]), FontFace = F.title, TextSize = 19, TextXAlignment = Enum.TextXAlignment.Center})
	end

	-- columna derecha
	local right = make("ScrollingFrame", {Name = "Derecha", Position = UDim2.new(0, 488, 0, 0), Size = UDim2.new(1, -488, 1, 0), BackgroundTransparency = 1, ZIndex = 3,
		BorderSizePixel = 0, ScrollBarThickness = 4, CanvasSize = UDim2.new(0, 0, 0, 610)}, ctrlPage)
	make("UIPadding", {PaddingRight = UDim.new(0, 8)}, right)
	label(right, {Size = UDim2.new(1, 0, 0, 14), Text = "Perfil de teclado", FontFace = F.title, TextSize = 20, TextColor3 = C.text})
	local profileBtns = {}
	for i, p in ipairs(Skills.profiles) do
		local b, st = button(right, {Position = UDim2.new(0, 0, 0, 18 + (i - 1) * 32), Size = UDim2.new(1, 0, 0, 28),
			Text = p.name .. ": " .. p.desc, TextSize = 14}, function()
			cancelCapture()
			Controls.applyProfile(p.name)
			say("Perfil «" .. p.name .. "» aplicado. Guardado.", C.good)
		end)
		profileBtns[p.name] = {b = b, st = st}
	end
	local profileNow = label(right, {Position = UDim2.new(0, 0, 0, 114), Size = UDim2.new(1, 0, 0, 16), TextColor3 = C.dim, TextSize = 14})
	button(right, {Position = UDim2.new(0, 0, 0, 134), Size = UDim2.new(1, 0, 0, 28), Text = "Restaurar predeterminados (teclado y mando)", TextSize = 14}, function()
		cancelCapture()
		Controls.reset()
		say("Controles restaurados. Guardado.", C.good)
	end)
	local comboBtn, comboStroke = button(right, {Position = UDim2.new(0, 0, 0, 168), Size = UDim2.new(1, 0, 0, 28), TextSize = 14}, function()
		Controls.setCombos(not Controls.combosEnabled)
	end)
	local comboList = label(right, {Position = UDim2.new(0, 0, 0, 200), Size = UDim2.new(1, 0, 0, 100), TextSize = 14, TextWrapped = true,
		RichText = true, TextYAlignment = Enum.TextYAlignment.Top, TextColor3 = C.dim})

	label(right, {Position = UDim2.new(0, 0, 0, 306), Size = UDim2.new(1, 0, 0, 14), Text = "Barra y botones en pantalla", FontFace = F.title,
		TextSize = 20, TextColor3 = C.text})
	local function stepper(y, title, get, set, fmt)
		label(right, {Position = UDim2.new(0, 0, 0, y), Size = UDim2.new(0, 110, 0, 26), Text = title, TextSize = 14})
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
		local b, st = button(right, {Position = UDim2.new(0, (i - 1) * 104, 0, 386), Size = UDim2.new(0, 98, 0, 26), Text = def[2], TextSize = 14}, function()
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
	button(right, {Name = "Mover", Position = UDim2.new(0, 0, 0, 418), Size = UDim2.new(1, 0, 0, 28), Text = "Mover barra y botones (arrastrar)", TextSize = 14}, function()
		cancelCapture()
		Menu.Close()
		task.delay(0.25, function() HUD.EditLayout(env.hotbar) end)
	end)

	-- Perfiles propios con nombre
	label(right, {Position = UDim2.new(0, 0, 0, 456), Size = UDim2.new(1, 0, 0, 14), Text = "Mis perfiles (máx. " .. Skills.MAX_CUSTOM_PROFILES .. ")",
		FontFace = F.title, TextSize = 20, TextColor3 = C.text})
	local nameBox = make("TextBox", {Name = "NombrePerfil", Position = UDim2.new(0, 0, 0, 474), Size = UDim2.new(0, 180, 0, 28), BackgroundColor3 = C.card,
		BorderSizePixel = 0, Text = "", PlaceholderText = "Nombre del perfil", PlaceholderColor3 = C.dim, FontFace = F.body, TextSize = 14,
		TextColor3 = C.text, ClearTextOnFocus = false, ZIndex = 4}, right)
	corner(nameBox, 8)
	button(right, {Name = "GuardarPerfil", Position = UDim2.new(0, 186, 0, 474), Size = UDim2.new(1, -186, 0, 28), Text = "Guardar actual", TextSize = 14}, function()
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
		local b, st = button(right, {Name = "Perfil" .. i, Position = UDim2.new(0, 0, 0, 508 + (i - 1) * 32), Size = UDim2.new(1, -36, 0, 28), TextSize = 14}, function()
			cancelCapture()
			if Controls.applyCustom(i) then say("Perfil «" .. Controls.profile .. "» aplicado. Guardado.", C.good) end
		end)
		local del = button(right, {Name = "Borrar" .. i, Position = UDim2.new(1, -30, 0, 508 + (i - 1) * 32), Size = UDim2.new(0, 30, 0, 28), Text = "X", TextColor3 = C.warn}, function()
			local c = Controls.custom[i]
			if c and Controls.deleteCustom(i) then say("Perfil «" .. c.name .. "» borrado.") end
		end)
		customRows[i] = {b = b, st = st, del = del}
	end

	-- Gráficos y vuelta al menú principal, arriba del todo: lo demás baja
	local ALTO_GRAF = 162
	for _, o in ipairs(right:GetChildren()) do
		if o:IsA("GuiObject") then o.Position += UDim2.fromOffset(0, ALTO_GRAF) end
	end
	right.CanvasSize += UDim2.fromOffset(0, ALTO_GRAF)
	local Graficos = require(game:GetService("ReplicatedStorage"):WaitForChild("Graficos"))
	label(right, {Size = UDim2.new(1, 0, 0, 20), Text = "Gráficos", FontFace = F.title, TextSize = 20, TextColor3 = C.text})
	local grafBtns = {}
	for i, g in ipairs(Graficos.MODOS) do
		local b, st = button(right, {Name = "Graficos_" .. g.id, Position = UDim2.new((i - 1) / 3, 0, 0, 24), Size = UDim2.new(1 / 3, -6, 0, 28), Text = g.nombre:sub(1, 1) .. g.nombre:sub(2):lower():gsub("Á", "á"), TextSize = 14}, function()
			local p = table.clone(Controls.prefs)
			p.graficos = g.id
			Controls.setPrefs(p)
		end)
		grafBtns[g.id] = {b = b, st = st}
	end
	label(right, {Position = UDim2.new(0, 0, 0, 62), Size = UDim2.new(1, 0, 0, 20), Text = "Animación al transformarse", FontFace = F.title, TextSize = 20, TextColor3 = C.text})
	local escenaBtns = {}
	for i, def in ipairs({{"mantener", "Al mantener", "Un toque te transforma al instante; mantener la tecla muestra la animación."},
		{"siempre", "Siempre", "La animación saldrá siempre al transformarte."}, {"nunca", "Nunca", "Te transformarás siempre al instante."}}) do
		local b, st = button(right, {Name = "Escena_" .. def[1], Position = UDim2.new((i - 1) / 3, 0, 0, 86), Size = UDim2.new(1 / 3, -6, 0, 28), Text = def[2], TextSize = 14}, function()
			local p = table.clone(Controls.prefs)
			p.escena = i > 1 and def[1] or nil
			Controls.setPrefs(p)
			say(def[3], C.good)
		end)
		escenaBtns[def[1]] = {b = b, st = st}
	end
	button(right, {Name = "MenuPrincipal", Position = UDim2.new(0, 0, 0, 122), Size = UDim2.new(1, 0, 0, 28), Text = "Volver al menú principal", TextSize = 14}, function()
		cancelCapture()
		Menu.Close()
		game:GetService("ReplicatedStorage").PersonajeRemotes.AbrirMenu:FireServer()
	end)

	local function mark(entry, on, color)
		entry.b.BackgroundColor3 = on and C.equipped or C.card
		entry.st.Color = on and (color or C.cyan) or C.empty
		entry.st.Transparency = 1
	end

	refreshControls = function()
		for _, r in ipairs(rows) do
			local ab = Skills.slotIndex[r.action] and env.bindings[r.action] and Abilities.get(env.bindings[r.action])
			if r.action == Skills.TRANSFORM_SLOT then
				ab = env.bindings[r.action] and Abilities.get(env.bindings[r.action])
			end
			r.name.Text = r.base .. (ab and (", " .. ab.name) or "")
			for _, dev in ipairs({"kb", "pad"}) do
				local b, st = r[dev], r[dev .. "Stroke"]
				local isListening = listening and listening.dev == dev and listening.action == r.action
				local isPending = pending and pending.dev == dev and (pending.action == r.action or pending.other == r.action)
				if Controls.has(dev, r.action) then
					b.Text = isListening and "…" or Controls.keyName(dev, Controls[dev][r.action])
					b.TextColor3 = (Controls[dev][r.action] == "") and C.warn or C.ink
					b.BackgroundColor3 = isListening and C.cyan or C.paper
				else
					local derived = Controls.label(r.action, dev)
					b.Text = (derived ~= "") and derived or "—"
					b.TextColor3, b.BackgroundColor3 = C.dim, C.card
				end
				st.Color = isListening and C.cyan or (isPending and C.warn or C.empty)
				st.Transparency = (isListening or isPending) and 0 or 1
				st.Thickness = (isListening or isPending) and 2 or 1
			end
		end
		for i, b in ipairs(conflictBtns) do b.Visible = (pending ~= nil) or (i == 3 and listening ~= nil) end
		fitRows(pending ~= nil or listening ~= nil)
		for name, entry in pairs(profileBtns) do mark(entry, Controls.profile == name) end
		for id, entry in pairs(grafBtns) do mark(entry, (Controls.prefs.graficos or Graficos.recomendado()) == id) end
		for id, entry in pairs(escenaBtns) do mark(entry, (Controls.prefs.escena or "mantener") == id) end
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
			lines[#lines + 1] = string.format('<font color="%s"><b>%s</b></font>  %s  <font color="#A8A092">%s</font>',
				ok and "#78FFAA" or "#FFAA78", v.name, Menu.triggerText(v),
				ok and "" or string.format("(maestría %d de %s)", v.mastery, base and base.name or v.base))
		end
		comboList.Text = table.concat(lines, "\n")
		paintScale()
		paintAlpha()
		for pos, entry in pairs(posBtns) do mark(entry, Controls.prefs.pos == pos and not Controls.prefs.hx) end
	end

	-- ═════════ PROGRESO ═════════
	local levelLabel = label(progPage, {Size = UDim2.new(0, 170, 0, 44), FontFace = F.title, TextSize = 42, TextColor3 = C.text})
	local xpBg = make("Frame", {Position = UDim2.new(0, 180, 0, 6), Size = UDim2.new(1, -180, 0, 16), BackgroundColor3 = C.dark,
		BorderSizePixel = 0, ZIndex = 4}, progPage)
	corner(xpBg, 7)
	local xpFill = make("Frame", {Size = UDim2.new(0, 0, 1, 0), BackgroundColor3 = C.cyan, BorderSizePixel = 0, ZIndex = 5}, xpBg)
	corner(xpFill, 7)
	local xpText = label(progPage, {Position = UDim2.new(0, 180, 0, 25), Size = UDim2.new(1, -180, 0, 20), RichText = true, TextTruncate = Enum.TextTruncate.AtEnd, TextColor3 = C.dim, TextSize = 14})
	local tree = make("ScrollingFrame", {Position = UDim2.new(0, 0, 0, 54), Size = UDim2.new(1, 0, 1, -54), BackgroundTransparency = 1,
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
			local nextId, nextLv -- lo próximo que vas a desbloquear
			for id, sk in pairs(Skills.skills) do
				if Menu.unlocked and not Menu.unlocked[id] and (not nextLv or sk.level < nextLv) and Abilities.get(id) then nextId, nextLv = id, sk.level end
			end
			xpText.Text = string.format("Faltan %s de EXP para el nivel %d", Menu.stats.dots(math.max(d.xpNext - (d.xp or 0), 1)), level + 1)
				.. (nextId and string.format('     <font color="#EE6C2C"><b>Próxima técnica: %s, en el nivel %d</b></font>', Abilities.get(nextId).name, nextLv) or "     Tienes todas las técnicas")
		else
			xpFill.Size = UDim2.new(1, 0, 1, 0)
			xpText.Text = d.level and "Nivel máximo" or "Cargando tus datos…"
		end
		for _, ch in ipairs(tree:GetChildren()) do
			if ch:IsA("Frame") then ch:Destroy() end
		end
		local order = 0
		for _, cat in ipairs(Abilities.categories) do
			local list = Abilities.getByCategory(cat.id)
			table.sort(list, function(a, b)
				local la, lb = (Skills.skills[a.id] and Skills.skills[a.id].level) or 1, (Skills.skills[b.id] and Skills.skills[b.id].level) or 1
				if la ~= lb then return la < lb end
				return a.name < b.name
			end)
			order = order + 1
			local h = make("Frame", {LayoutOrder = order, Size = UDim2.new(1, 0, 0, 34), BackgroundTransparency = 1, ZIndex = 4}, tree)
			label(h, {Size = UDim2.new(1, 0, 1, 0), Text = cat.name, FontFace = F.title, TextSize = 24, TextColor3 = C.text})
			order = order + 1
			local grid = make("Frame", {LayoutOrder = order, Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 1, ZIndex = 4}, tree)
			make("UIGridLayout", {CellSize = narrow and UDim2.new(1, 0, 0, 84) or UDim2.new(0.5, -5, 0, 84), CellPadding = UDim2.fromOffset(10, 8), SortOrder = Enum.SortOrder.LayoutOrder}, grid)
			for i, ab in ipairs(list) do
				local sk = Skills.skills[ab.id]
				if sk then
					local unlocked = (Menu.unlocked == nil) or Menu.unlocked[ab.id] == true
					local m = (d.mastery and d.mastery[ab.id]) or {level = 1, points = 0, cur = 0, next = Skills.MASTERY_STEPS[2]}
					local card = make("Frame", {LayoutOrder = i, BackgroundTransparency = 1, BorderSizePixel = 0, ZIndex = 4}, grid)
					make("Frame", {AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 76, 1, 0), Size = UDim2.new(1, -84, 0, 1), BackgroundColor3 = C.empty, BorderSizePixel = 0, ZIndex = 4}, card) -- raya fina en vez de caja
					if unlocked then -- la maestría, en grande
						label(card, {AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -10, 0, 4), Size = UDim2.fromOffset(60, 54), Text = tostring(m.level), FontFace = F.title, TextSize = 52, TextColor3 = m.level >= #Skills.MASTERY_STEPS and C.cyan or C.text, TextTransparency = m.level > 1 and 0 or 0.65, TextXAlignment = Enum.TextXAlignment.Right})
					end
					local icon = make("Frame", {Position = UDim2.fromOffset(10, 14), Size = UDim2.fromOffset(54, 54), BackgroundTransparency = 1, ZIndex = 4}, card)
					SkillIcons.draw(icon, 1, ab.id, unlocked and ab.color or C.empty)
					label(card, {Position = UDim2.fromOffset(76, 6), Size = UDim2.new(1, -84, 0, 26), Text = ab.name, FontFace = F.title, TextSize = 21, TextColor3 = unlocked and C.text or C.dim})
					if unlocked then
						-- cinco segmentos: uno por nivel de maestría; el que está en curso se va llenando
						for s = 1, #Skills.MASTERY_STEPS do
							local seg = make("Frame", {Position = UDim2.fromOffset(76 + (s - 1) * 42, 36), Size = UDim2.fromOffset(38, 10), BackgroundColor3 = C.empty, BorderSizePixel = 0, ZIndex = 4}, card)
							corner(seg, 4)
							local part = (s <= m.level) and 1 or ((s == m.level + 1 and m.next) and math.clamp((m.points - m.cur) / math.max(m.next - m.cur, 0.01), 0, 1) or 0)
							if part > 0 then
								corner(make("Frame", {Size = UDim2.fromScale(part, 1), BackgroundColor3 = C.cyan, BorderSizePixel = 0, ZIndex = 5}, seg), 4)
							end
						end
						local bonus = (m.level > 1) and string.format("   -%d %% de ki,  -%d %% de espera", math.floor((1 - Skills.kiMult(m.level)) * 100 + 0.5), math.floor((1 - Skills.cooldownMult(m.level)) * 100 + 0.5)) or "   úsala para mejorarla"
						local info = "Maestría " .. m.level .. bonus
						for _, vid in ipairs(Skills.variantOrder) do
							local v = Skills.variants[vid]
							if v.base == ab.id and not Menu.variantUnlocked(vid) then info = string.format("Maestría %d   combo %s con maestría %d", m.level, v.name, v.mastery) break end
						end
						label(card, {Position = UDim2.fromOffset(76, 51), Size = UDim2.new(1, -84, 0, 22), Text = info, TextSize = 16, TextColor3 = C.dim, TextTruncate = Enum.TextTruncate.AtEnd})
					else
						label(card, {Position = UDim2.fromOffset(76, 36), Size = UDim2.new(1, -84, 0, 24), Text = "Se desbloquea en el nivel " .. (sk.level or 1), FontFace = F.bold, TextSize = 15, TextColor3 = C.warn})
					end
				end
			end
		end
	end

	-- ═════════ Cambio de página ═════════
	showPage = function(name)
		current = name
		cancelCapture()
		Menu.SetView(name)
		env.boardHolder.Visible = (name == "controles" or name == "progreso")
		ctrlPage.Visible = (name == "controles")
		progPage.Visible = (name == "progreso")
		for n, light in pairs(pageBtns) do light(n == name) end
		refreshFn()
	end

	refreshFn = function()
		if current == "controles" then refreshControls() end
		if current == "progreso" then refreshProgress() end
		if current == "estadisticas" then Menu.stats.Refresh() end
	end
	Controls.onChanged(function() refreshFn() end)
	Menu.ShowPage = function(name) showPage(name) end
	Menu.layoutPages = function(mode)
		narrow = (mode == "tall")
		if narrow then -- las dos columnas de Controles pasan a ir una encima de otra
			rowsFrame.Size = UDim2.new(1, 0, 0.55, -44)
			status.Position, status.Size = UDim2.new(0, 0, 0.55, -40), UDim2.new(1, 0, 0, 34)
			right.Position, right.Size = UDim2.new(0, 0, 0.55, 34), UDim2.new(1, 0, 0.45, -34)
		else
			fitRows(pending ~= nil or listening ~= nil)
			right.Position, right.Size = UDim2.new(0, 488, 0, 0), UDim2.new(1, -488, 1, 0)
		end
		for i, b in ipairs(conflictBtns) do b.Position = narrow and UDim2.new(0, (i - 1) * 160, 0.55, -2) or UDim2.new(0, (i - 1) * 160, 1, -32) end
		if Menu.isOpen then refreshFn() end
	end
	game:GetService("UserInputService").InputBegan:Connect(function(input)
		if not Menu.isOpen or Controls.capturing() then return end
		local d = (input.KeyCode == Enum.KeyCode.ButtonR1 and 1) or (input.KeyCode == Enum.KeyCode.ButtonL1 and -1)
		if not d then return end
		showPage(order[(table.find(order, current) - 1 + d) % #order + 1])
	end)
	Menu.CancelCapture = cancelCapture
	showPage("tecnicas")
end

return Pages
