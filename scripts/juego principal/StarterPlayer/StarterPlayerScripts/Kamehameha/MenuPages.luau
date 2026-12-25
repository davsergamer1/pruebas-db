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
	local F, Tinta = env.F, env.Tinta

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
		local traje = Tinta.boton(b)
		if onClick then b.Activated:Connect(onClick) end
		return b, traje.brasa -- la brasa arde cuando ese botón espera una tecla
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
		local row = make("Frame", {LayoutOrder = i, Size = UDim2.new(1, 0, 0, 36), BackgroundTransparency = 1, ZIndex = 4}, rowsFrame)
		Tinta.tablon("tablon" .. (i % 3 + 1), nil, {Name = "Placa", Size = UDim2.new(1, 4, 1, 3), ZIndex = 0}, row)
		local name = label(row, {Position = UDim2.fromOffset(20, 0), Size = UDim2.new(0, 222, 1, 0), FontFace = F.bold, TextSize = 16, TextTruncate = Enum.TextTruncate.AtEnd})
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
		local row = make("Frame", {LayoutOrder = i, Size = UDim2.new(1, 0, 0, 36), BackgroundTransparency = 1, ZIndex = 4}, rowsFrame)
		Tinta.tablon("tablon" .. (i % 3 + 1), nil, {Name = "Placa", Size = UDim2.new(1, 4, 1, 3), ZIndex = 0}, row)
		label(row, {Position = UDim2.fromOffset(20, 0), Size = UDim2.new(0, 222, 1, 0), FontFace = F.bold, TextSize = 16, Text = f[1], TextTruncate = Enum.TextTruncate.AtEnd})
		label(row, {Position = UDim2.fromOffset(248, 0), Size = UDim2.new(0, 96, 1, 0), Text = f[2], FontFace = F.title, TextSize = 19, TextXAlignment = Enum.TextXAlignment.Center})
		label(row, {Position = UDim2.fromOffset(350, 0), Size = UDim2.new(0, 96, 1, 0), Text = Controls.keyName("pad", f[3]), FontFace = F.title, TextSize = 19, TextXAlignment = Enum.TextXAlignment.Center})
	end

	-- columna derecha
	local right = make("ScrollingFrame", {ScrollBarImageColor3 = C.cyan, Name = "Derecha", Position = UDim2.new(0, 488, 0, 0), Size = UDim2.new(1, -488, 1, 0), BackgroundTransparency = 1, ZIndex = 3,
		BorderSizePixel = 0, ScrollBarThickness = 4, CanvasSize = UDim2.new(0, 0, 0, 610)}, ctrlPage)
	make("UIPadding", {PaddingRight = UDim.new(0, 8)}, right)
	Tinta.titulo("Perfil de teclado", 20, F.title, {Position = UDim2.fromOffset(0, -8), Size = UDim2.new(1, 0, 0, 24)}, right)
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
	local comboBtn = button(right, {Position = UDim2.new(0, 0, 0, 168), Size = UDim2.new(1, 0, 0, 28), TextSize = 14}, function()
		Controls.setCombos(not Controls.combosEnabled)
	end)
	local comboList = label(right, {Position = UDim2.new(0, 0, 0, 200), Size = UDim2.new(1, 0, 0, 100), TextSize = 14, TextWrapped = true,
		RichText = true, TextYAlignment = Enum.TextYAlignment.Top, TextColor3 = C.dim})

	Tinta.titulo("Barra y botones en pantalla", 20, F.title, {Position = UDim2.fromOffset(0, 297), Size = UDim2.new(1, 0, 0, 24)}, right)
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
	for i, def in ipairs({{"left", "Izquierda"}, {"center", "Derecha"}}) do
		local b, st = button(right, {Position = UDim2.new(0, (i - 1) * 156, 0, 386), Size = UDim2.new(0, 150, 0, 26), Text = def[2], TextSize = 14}, function()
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
	Tinta.titulo("Mis perfiles (máx. " .. Skills.MAX_CUSTOM_PROFILES .. ")", 20, F.title, {Position = UDim2.fromOffset(0, 448), Size = UDim2.new(1, 0, 0, 24)}, right)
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
	Tinta.titulo("Gráficos", 20, F.title, {Position = UDim2.fromOffset(0, -2), Size = UDim2.new(1, 0, 0, 24)}, right)
	local grafBtns = {}
	for i, g in ipairs(Graficos.MODOS) do
		local b, st = button(right, {Name = "Graficos_" .. g.id, Position = UDim2.new((i - 1) / 3, 0, 0, 24), Size = UDim2.new(1 / 3, -6, 0, 28), Text = g.nombre:sub(1, 1) .. g.nombre:sub(2):lower():gsub("Á", "á"), TextSize = 14}, function()
			local p = table.clone(Controls.prefs)
			p.graficos = g.id
			Controls.setPrefs(p)
		end)
		grafBtns[g.id] = {b = b, st = st}
	end
	Tinta.titulo("Animación al transformarse", 20, F.title, {Position = UDim2.fromOffset(0, 58), Size = UDim2.new(1, 0, 0, 24)}, right)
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
				st.ImageTransparency = (isListening or isPending) and 0 or 1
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
		local lines = {}
		for _, vid in ipairs(Skills.variantOrder) do
			local v = Skills.variants[vid]
			local base = Abilities.get(v.base)
			local ok = Menu.variantUnlocked(vid)
			lines[#lines + 1] = string.format('<font color="%s"><b>%s</b></font>  %s  <font color="#A8A092">%s</font>',
				ok and "#78FFAA" or "#E8B0A0", v.name, Menu.triggerText(v),
				ok and "" or string.format("(maestría %d de %s)", v.mastery, base and base.name or v.base))
		end
		comboList.Text = table.concat(lines, "\n")
		paintScale()
		paintAlpha()
		for pos, entry in pairs(posBtns) do mark(entry, (Controls.prefs.pos == "left") == (pos == "left") and not Controls.prefs.hx) end
	end

	-- ═════════ PROGRESO ═════════
	-- a la izquierda, Shenlong enroscado con tu nivel y lo próximo que ganas; a la derecha, tus técnicas
	local lado = make("Frame", {Name = "Nivel", Size = UDim2.new(0, 280, 1, 0), BackgroundTransparency = 1, ZIndex = 4}, progPage)
	local ladoEscala = make("UIScale", {}, lado)
	local emblema = Tinta.emblema(250, {Position = UDim2.fromOffset(16, 0)}, F.title, function() return progPage.Visible and env.visible() end, lado)
	local xp = Tinta.escamas({Name = "Experiencia", AnchorPoint = Vector2.zero, Position = UDim2.fromOffset(0, 306), Size = UDim2.fromOffset(276, 22), ZIndex = 4}, {C.cyan}, lado)
	local function bajo(props) local l = label(lado, props) make("UIStroke", {Color = C.dark, Thickness = 1.4, Transparency = 0.2}, l) return l end
	local xpText = bajo({Position = UDim2.fromOffset(4, 330), Size = UDim2.fromOffset(272, 22), FontFace = F.bold, TextSize = 16, TextColor3 = C.text})
	local proxTitulo = bajo({Position = UDim2.fromOffset(4, 362), Size = UDim2.fromOffset(272, 20), FontFace = F.bold, TextSize = 14, TextColor3 = C.dim})
	local proxima = bajo({Position = UDim2.fromOffset(4, 380), Size = UDim2.fromOffset(272, 34), FontFace = F.title, TextSize = 26, TextColor3 = C.cyan, TextTruncate = Enum.TextTruncate.AtEnd})
	local tree = make("ScrollingFrame", {ScrollBarImageColor3 = C.cyan, Position = UDim2.new(0, 0, 0, 54), Size = UDim2.new(1, 0, 1, -54), BackgroundTransparency = 1,
		BorderSizePixel = 0, ScrollBarThickness = 4, CanvasSize = UDim2.new(0, 0, 0, 0), AutomaticCanvasSize = Enum.AutomaticSize.Y, ZIndex = 3}, progPage)
	corner(tree, 10)
	make("UIPadding", {PaddingTop = UDim.new(0, 8), PaddingBottom = UDim.new(0, 8), PaddingLeft = UDim.new(0, 12), PaddingRight = UDim.new(0, 12)}, tree)
	make("UIListLayout", {Padding = UDim.new(0, 4), SortOrder = Enum.SortOrder.LayoutOrder}, tree)

	local function refreshProgress()
		local d = Menu.data
		local level = d.level or 1
		emblema.numero.Text = tostring(level)
		if d.xpNext then
			local span = d.xpNext - d.xpCur
			xp.pon(1, math.clamp(((d.xp or 0) - d.xpCur) / math.max(span, 1), 0, 1), 0.7)
			local nextId, nextLv -- lo próximo que vas a desbloquear
			for id, sk in pairs(Skills.skills) do
				if Menu.unlocked and not Menu.unlocked[id] and (not nextLv or sk.level < nextLv) and Abilities.get(id) then nextId, nextLv = id, sk.level end
			end
			xpText.Text = string.format("Faltan %s de EXP para el nivel %d", Menu.stats.dots(math.max(d.xpNext - (d.xp or 0), 1)), level + 1)
			proxTitulo.Text = nextId and "Próxima técnica, en el nivel " .. nextLv or "Técnicas"
			proxima.Text = nextId and Abilities.get(nextId).name or "Las tienes todas"
		else
			xp.pon(1, d.level and 1 or 0, 0.7)
			xpText.Text = d.level and "Nivel máximo" or "Cargando tus datos…"
			proxTitulo.Text, proxima.Text = "", ""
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
			Tinta.titulo(cat.name, 24, F.title, {Size = UDim2.fromScale(1, 1), ZIndex = 4}, h)
			order = order + 1
			local grid = make("Frame", {LayoutOrder = order, Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 1, ZIndex = 4}, tree)
			make("UIGridLayout", {CellSize = narrow and UDim2.new(1, 0, 0, 84) or UDim2.new(0.5, -5, 0, 84), CellPadding = UDim2.fromOffset(10, 8), SortOrder = Enum.SortOrder.LayoutOrder}, grid)
			for i, ab in ipairs(list) do
				local sk = Skills.skills[ab.id]
				if sk then
					local unlocked = (Menu.unlocked == nil) or Menu.unlocked[ab.id] == true
					local m = (d.mastery and d.mastery[ab.id]) or {level = 1, points = 0, cur = 0, next = Skills.MASTERY_STEPS[2]}
					local card = make("Frame", {LayoutOrder = i, BackgroundTransparency = 1, BorderSizePixel = 0, ZIndex = 4}, grid)
					Tinta.tablon("tablon" .. (i % 3 + 1), unlocked and Color3.new(1, 1, 1) or Color3.fromRGB(120, 120, 120), {Name = "Placa", ZIndex = 0}, card)
					if m.level >= #Skills.MASTERY_STEPS and unlocked then Tinta.tablon("tablonbrasa", Color3.fromRGB(255, 206, 74), {Name = "Brasa", ZIndex = 1}, card) end -- dominada: el canto arde
					label(card, {Position = UDim2.fromOffset(20, 7), Size = UDim2.new(1, unlocked and -166 or -36, 0, 26), TextTruncate = Enum.TextTruncate.AtEnd, Text = ab.name, FontFace = F.title, TextSize = 21, TextColor3 = unlocked and C.text or C.dim})
					if unlocked then
						-- una esfera por nivel de maestría; la barra es lo que llevas para la siguiente
						local total = #Skills.MASTERY_STEPS
						for s = 1, total do
							Tinta.dojo("bola", s <= m.level and Color3.new(1, 1, 1) or Color3.fromRGB(38, 63, 103), {Name = "Esfera", Position = UDim2.new(1, -24 - (total - s) * 25, 0, 21), Size = UDim2.fromOffset(24, 24), ZIndex = 4}, card)
						end
						Tinta.escamas({Name = "Barra", AnchorPoint = Vector2.zero, Position = UDim2.fromOffset(16, 37), Size = UDim2.new(1, -30, 0, 15), ZIndex = 4}, {C.cyan}, card).pon(1, m.next and math.clamp((m.points - m.cur) / math.max(m.next - m.cur, 0.01), 0, 1) or 1)
						local bonus = (m.level > 1) and string.format("   -%d %% de ki,  -%d %% de espera", math.floor((1 - Skills.kiMult(m.level)) * 100 + 0.5), math.floor((1 - Skills.cooldownMult(m.level)) * 100 + 0.5)) or "   úsala para mejorarla"
						local info = "Maestría " .. m.level .. bonus
						for _, vid in ipairs(Skills.variantOrder) do
							local v = Skills.variants[vid]
							if v.base == ab.id and not Menu.variantUnlocked(vid) then info = string.format("Maestría %d   combo %s con maestría %d", m.level, v.name, v.mastery) break end
						end
						label(card, {Position = UDim2.fromOffset(20, 53), Size = UDim2.new(1, -34, 0, 22), Text = info, TextSize = 15, TextColor3 = C.dim, TextTruncate = Enum.TextTruncate.AtEnd})
					else
						label(card, {Position = UDim2.fromOffset(20, 40), Size = UDim2.new(1, -34, 0, 24), Text = "Se desbloquea en el nivel " .. (sk.level or 1), FontFace = F.bold, TextSize = 15, TextColor3 = C.warn})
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
		local k = (mode == "wide") and 1 or (mode == "compact" and 0.7 or 0.62)
		ladoEscala.Scale = k
		xpText.TextSize, proxTitulo.TextSize = k == 1 and 16 or 19, k == 1 and 14 or 18 -- en el móvil el conjunto encoge: la letra, menos
		lado.Size = UDim2.new(0, 280, 1 / k, 0)
		if narrow then
			tree.Position, tree.Size = UDim2.fromOffset(0, 270), UDim2.new(1, 0, 1, -270)
		else
			local x = 280 * k + 20
			tree.Position, tree.Size = UDim2.fromOffset(x, 0), UDim2.new(1, -x, 1, 0)
		end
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
