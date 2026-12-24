--[[
Kamehameha / Tinta.lua (ModuleScript)
Piezas comunes de la interfaz de pelea. Estilo sobrio: planas, delgadas y translúcidas (nada de manchas de cómic).
]]
local TweenService = game:GetService("TweenService")
local Tinta = {
	DISCO  = "disco", -- círculo liso
	PLANO  = "plano", -- rectángulo liso
	ENSO   = "rbxassetid://125972890526677", -- círculo de una sola pincelada
	TRAZO  = "rbxassetid://79382229666719",  -- brochazo
	INK    = Color3.fromRGB(18, 16, 14), HUESO = Color3.fromRGB(240, 232, 214),
	NARANJA = Color3.fromRGB(204, 68, 14), NARANJA2 = Color3.fromRGB(238, 108, 44),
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
function Tinta.tw(o, props, t, sty, dir, espera)
	local w = TweenService:Create(o, TweenInfo.new(t, sty or Enum.EasingStyle.Quint, dir or Enum.EasingDirection.Out, 0, false, espera or 0), props)
	w:Play()
	return w
end
return Tinta
