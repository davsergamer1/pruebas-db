--[[
Kamehameha / Tinta.lua (ModuleScript)
Piezas comunes de la interfaz de pelea. Estilo sobrio: planas, delgadas y translúcidas (nada de manchas de cómic).
]]
local TweenService = game:GetService("TweenService")
local Tinta = {
	DISCO  = "disco", -- círculo liso
	PLANO  = "plano", -- rectángulo liso
	FRANJA = "rbxassetid://114511202987245", -- franja inclinada
	SEGMENTOS = "rbxassetid://70782521028436", -- 20 tramos inclinados
	PANEL  = "rbxassetid://114472915637986", -- lado azul noche con las franjas del dogi (a color, no se tiñe)
	PAGINA = "rbxassetid://87970608775310", -- fondo entero para las páginas sin personaje
	ENSO   = "rbxassetid://125972890526677", -- círculo de una sola pincelada
	TRAZO  = "rbxassetid://79382229666719",  -- brochazo
	INK    = Color3.fromRGB(10, 18, 52), HUESO = Color3.fromRGB(248, 246, 238),
	NARANJA = Color3.fromRGB(236, 96, 18), NARANJA2 = Color3.fromRGB(255, 166, 38),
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
-- franja inclinada de cualquier ancho: los extremos conservan su ángulo. alto = píxeles; punta = cuánto se inclina (1 = lo normal)
function Tinta.franja(color, alto, props, parent, punta)
	local i = Tinta.img(Tinta.FRANJA, color, nil, nil)
	i.ScaleType, i.SliceCenter, i.SliceScale = Enum.ScaleType.Slice, Rect.new(48, 63, 464, 65), alto / 128 * (punta or 1)
	for k, v in pairs(props or {}) do i[k] = v end
	i.Parent = parent
	return i
end
-- convierte un botón o una placa rectangular en franja inclinada: sigue su color y su tamaño
function Tinta.inclinar(b)
	local f = Tinta.franja(b.BackgroundColor3, 40, {Name = "Inclinada", ZIndex = -1, ImageTransparency = math.min(b.BackgroundTransparency, 0.9)}, b)
	b.BackgroundTransparency = 1
	b:GetPropertyChangedSignal("BackgroundColor3"):Connect(function() f.ImageColor3 = b.BackgroundColor3 end)
	-- la franja taparía el texto del propio botón: se escribe en una etiqueta por encima
	local t = Instance.new("TextLabel")
	t.Name, t.BackgroundTransparency, t.Size, t.ZIndex = "Letrero", 1, UDim2.fromScale(1, 1), 2
	for _, k in ipairs({"Text", "FontFace", "TextSize", "TextColor3", "TextXAlignment", "RichText", "TextWrapped"}) do
		t[k] = b[k]
		b:GetPropertyChangedSignal(k):Connect(function() t[k] = b[k] end)
	end
	b.TextTransparency = 1
	t.Parent = b
	local function medir()
		local k, o = 1, b
		while o and o:IsA("GuiObject") do
			local u = o:FindFirstChildOfClass("UIScale")
			if u then k *= u.Scale end
			o = o.Parent
		end
		if k > 0.01 and b.AbsoluteSize.Y > 0 then f.SliceScale = b.AbsoluteSize.Y / k / 128 end
	end
	b:GetPropertyChangedSignal("AbsoluteSize"):Connect(medir)
	medir()
	return f
end
-- brillo de metal: claro arriba, encendido en medio, oscuro abajo
function Tinta.metal(o, claro, medio, oscuro)
	local g = o:FindFirstChildOfClass("UIGradient") or Instance.new("UIGradient")
	g.Rotation = 90
	g.Color = ColorSequence.new({ColorSequenceKeypoint.new(0, claro), ColorSequenceKeypoint.new(0.42, medio), ColorSequenceKeypoint.new(0.5, medio:Lerp(oscuro, 0.45)), ColorSequenceKeypoint.new(1, oscuro)})
	g.Parent = o
	return g
end
Tinta.VIDA = {Color3.fromRGB(226, 255, 150), Color3.fromRGB(122, 214, 62), Color3.fromRGB(34, 122, 40)}
Tinta.GRAVE = {Color3.fromRGB(255, 176, 130), Color3.fromRGB(232, 62, 34), Color3.fromRGB(126, 14, 18)}
Tinta.KI = {Color3.fromRGB(196, 240, 255), Color3.fromRGB(62, 170, 255), Color3.fromRGB(18, 74, 196)}
function Tinta.tw(o, props, t, sty, dir, espera)
	local w = TweenService:Create(o, TweenInfo.new(t, sty or Enum.EasingStyle.Quint, dir or Enum.EasingDirection.Out, 0, false, espera or 0), props)
	w:Play()
	return w
end
return Tinta
