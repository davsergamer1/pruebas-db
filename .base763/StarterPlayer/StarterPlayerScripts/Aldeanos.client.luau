--[[
Aldeanos.lua (LocalScript)
Da vida a los vecinos de Workspace.Mapa.Aldeanos: se mecen un poco, se giran hacia ti
cuando te acercas y te dicen una frase. Solo presenta (cada jugador ve los suyos).
Para cambiar lo que dicen, edita FRASES (la clave es el nombre del modelo).
]]
local Players    = game:GetService("Players")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local TextService = game:GetService("TextService")
local player = Players.LocalPlayer

local FRASES = {
	Tendera    = {"¡Fruta fresca! Un guerrero tiene que comer bien.", "Mi abuelo decía que detrás de la gran cascada brilla algo azul...", "Dicen que en el cielo flota un templo...", "¡Vaya pelo! ¿Eres de los que se vuelven rubios?", "Ayer vi caer una bola naranja con estrellas.", "En la granja del molino los girasoles son más altos que yo.", "¿Has visto a los dinosaurios de la pradera? ¡Son mansos!", "Cuando sale la luna llena, algo enorme ruge en el desierto."},
	Abuelo     = {"En mis tiempos volábamos sin tanto brillo.", "El dragón del portal me quita el sueño.", "Entrena primero con los muñecos de la plaza.", "Reúne las siete esferas, llévalas al altar... y pide.", "Si ves al Ozaru, salta cuando el suelo se ponga rojo."},
	Mecanico   = {"Estas naves van como la seda.", "Si rompes algo con un Kamehameha, lo pagas tú.", "Al este hay una ciudad enorme en su propia isla. Vuela y la verás.", "En el desierto del este aterrizó una nave que no he construido yo."},
	Monje      = {"En la arena se pelea con honor.", "El dojo tiene su propia isla, al sur. Pregunta por el maestro.", "Párate en la marca dorada si buscas rival.", "Quien se cubre a tiempo, gana.", "Los soldados de la nave desaparecen al golpearlos. Fíjate a tu lado.", "El altar está en la isla grande. Sin las siete esferas no despierta."},
	MonjeCielo = {"Has llegado hasta el templo. Impresionante.", "Aquí arriba se oye hasta el ki.", "Respira. El poder viene de la calma."},
	Karin      = {"Una semilla del ermitaño y quedas como nuevo.", "¿Has subido escalando? Ah, no... por el ascensor.", "Más arriba, siguiendo el poste, está el templo.", "El dragón solo concede un deseo. Piénsalo bien."},
	Patriarca  = {"Bienvenido a nuestro valle, guerrero.", "Vinimos de muy lejos. Aquí la hierba nos recuerda a casa.", "Las esferas a veces caen junto a nuestro estanque.", "Tu ki es fuerte... pero aún puede crecer."},
	NinoVerde  = {"¡Hola! ¿Sabes volar?", "¡Las ranas saltan si te acercas!", "De mayor quiero lanzar rayos con la mano.", "El patriarca lo sabe todo."},
	Abuela     = {"¡Rábanos del huerto! Dan fuerzas para volar.", "No aterrices sobre las coles, por favor.", "Mi espantapájaros entrena más que tú.", "El molino gira hasta cuando no hay viento. Será el ki.", "Aquel muchacho del pelo rubio se comió media cosecha."},
	Maestro    = {"Bienvenido al dojo. Deja la prisa en la puerta torii.", "Toca el gong. Su eco ordena los pensamientos.", "Golpear fuerte es fácil. Golpear a tiempo, no.", "Los cerezos florecen todo el año. No preguntes, es ki.", "Cúbrete justo antes del golpe y verás qué pasa."},
	Yeti       = {"Grrr... quiero decir: ¡buenas!", "No muerdo. El helado sí, un poco.", "Por la noche el cielo baila. Quédate a verlo.", "Los pingüinos se tiran de barriga para presumir.", "Dentro de la cabaña hay sopa caliente. Es mía.", "¿Herido? Métete en las termas. Curan hasta el orgullo."},
	Gato       = {"Miau.", "Prrr...", "¡Miau miau!"},
	GatoPlaya  = {"Miau.", "(huele a pescado)", "Prrr..."},
}
-- Lo que dicen mientras llueve (atributo Lluvia de Lighting, lo pone Clima)
local LLUVIA = {
	Tendera = "¡Corre, que se moja la fruta!", Abuelo = "Mis rodillas ya me avisaron de esta tormenta.", Mecanico = "Perfecto: hoy no hay que lavar las naves.",
	Monje = "La lluvia también entrena la paciencia.", Karin = "Con agua no, por favor...", Patriarca = "La lluvia es un regalo. Nuestro mundo la echaba de menos.",
	NinoVerde = "¡Las ranas están de fiesta!", Abuela = "¡Bendita agua! Los rábanos lo agradecen.", Maestro = "Escucha: cada gota cae justo donde debe.",
	Yeti = "¿Tormenta? A esto lo llamo yo brisa.", Gato = "¡¡MIAU!! (mojado)", GatoPlaya = "(te mira empapado)",
}
local NEAR, FAR, LIVE = 13, 17, 130 -- habla al entrar en NEAR, calla al salir de FAR, se anima hasta LIVE

local folder = workspace:WaitForChild("Mapa"):WaitForChild("Aldeanos", 30)
if not folder then return end

local function bubble(part, height)
	local bb = Instance.new("BillboardGui")
	bb.Name = "Bocadillo"
	bb.StudsOffsetWorldSpace = Vector3.new(0, height / 2 + 0.7, 0)
	bb.Size = UDim2.fromOffset(260, 110)
	bb.SizeOffset = Vector2.new(0, 0.5)
	bb.MaxDistance = 60
	bb.LightInfluence = 0
	bb.Enabled = false
	local card = Instance.new("TextLabel")
	card.AnchorPoint, card.Position = Vector2.new(0.5, 1), UDim2.new(0.5, 0, 1, -10)
	card.Size = UDim2.fromOffset(120, 36)
	card.BackgroundColor3, card.TextColor3 = Color3.fromRGB(24, 26, 32), Color3.fromRGB(238, 232, 218)
	card.Font, card.TextSize, card.TextWrapped = Enum.Font.TitilliumWeb, 16, true
	card.ZIndex = 2
	local c = Instance.new("UICorner"); c.CornerRadius = UDim.new(0, 0); c.Parent = card
	local st = Instance.new("UIStroke"); st.Color, st.Thickness, st.Enabled = Color3.fromRGB(190, 150, 80), 1.5, false
	st.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	st.Parent = card
	local tail = Instance.new("Frame") -- el piquito del bocadillo
	tail.AnchorPoint, tail.Position = Vector2.new(0.5, 0.5), UDim2.new(0.5, 0, 1, -11)
	tail.Size, tail.Rotation, tail.BorderSizePixel = UDim2.fromOffset(12, 12), 45, 0
	tail.BackgroundColor3 = Color3.fromRGB(190, 150, 80)
	tail.ZIndex = 1
	tail.Parent = bb
	local sc = Instance.new("UIScale"); sc.Parent = card
	card.Parent = bb
	bb.Parent = part -- en la propia pieza: en PlayerGui se borra al aparecer el personaje
	return bb, card, sc
end

local list = {}
local function add(m)
	if not FRASES[m.Name] then return end
	local part
	for _ = 1, 60 do -- el mapa llega por partes: esperar a que esté la pieza
		part = m:FindFirstChild("HumanoidRootPart") or m:FindFirstChildWhichIsA("BasePart", true)
		if part or not m.Parent then break end
		task.wait(0.5)
	end
	if not part then return end
	local cf, size = m:GetBoundingBox()
	local feet = cf * CFrame.new(0, -size.Y / 2, 0)
	local _, yaw = cf:ToOrientation()
	local bb, card, sc = bubble(part, size.Y)
	table.insert(list, {m = m, feet = feet.Position,
		pivot = (CFrame.new(feet.Position) * CFrame.Angles(0, yaw, 0)):ToObjectSpace(m:GetPivot()),
		home = yaw, yaw = yaw, phase = math.random() * 6, n = math.random(1, 3), hop = 0, talk = false, bb = bb, card = card, sc = sc})
end
for _, m in ipairs(folder:GetChildren()) do task.spawn(add, m) end
folder.ChildAdded:Connect(add)

local function say(v)
	local lines = FRASES[v.m.Name]
	v.n = v.n % #lines + 1
	local line = lines[v.n]
	if (game:GetService("Lighting"):GetAttribute("Lluvia") or 0) > 0.5 and LLUVIA[v.m.Name] then line = LLUVIA[v.m.Name] end
	v.card.Text = line
	local t = TextService:GetTextSize(line, 16, Enum.Font.TitilliumWeb, Vector2.new(205, 200))
	v.card.Size = UDim2.fromOffset(t.X + 28, t.Y + 18)
	v.sc.Scale = 0.2
	v.bb.Enabled = true
	v.hop = os.clock()
	TweenService:Create(v.sc, TweenInfo.new(0.28, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {Scale = 1}):Play()
end

RunService.Heartbeat:Connect(function(dt)
	local cam = workspace.CurrentCamera
	local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
	if not cam then return end
	local now = os.clock()
	for _, v in ipairs(list) do
		if v.m.Parent and (cam.CFrame.Position - v.feet).Magnitude < LIVE then
			local d = root and root.Position - v.feet or Vector3.new(999, 0, 0)
			local dist = d.Magnitude
			if not v.talk and dist < NEAR then
				v.talk = true
				say(v)
			elseif v.talk and dist > FAR then
				v.talk = false
				v.bb.Enabled = false
			end
			local goal = v.talk and math.atan2(-d.X, -d.Z) or v.home
			local diff = (goal - v.yaw + math.pi) % (math.pi * 2) - math.pi
			v.yaw += diff * math.min(1, dt * 5)
			local h = now - v.hop
			local up = (h < 0.5) and math.abs(math.sin(h / 0.25 * math.pi)) * 0.35 or 0 -- dos saltitos al saludar
			local sway = math.sin(now * 1.6 + v.phase)
			v.m:PivotTo(CFrame.new(v.feet + Vector3.new(0, up, 0)) * CFrame.Angles(0, v.yaw, 0) * CFrame.Angles(math.sin(now * 1.1 + v.phase) * 0.012, 0, sway * 0.022) * v.pivot)
		end
	end
end)
