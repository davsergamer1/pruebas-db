-- Esferas del dragón: el modelo original (cristal con las estrellas flotando dentro).
-- Modelo: "The Dragon Balls" de Anthony Yanez (sketchfab.com/paulyanez), licencia CC BY 4.0.
-- Devuelve una copia de la esfera n. Se maneja como una sola pieza (Size, CFrame, Position): las estrellas la siguen.
local ESFERAS = game:GetService("ReplicatedStorage"):WaitForChild("DragonDeseos"):WaitForChild("Esferas")

return function(n)
	local b = ESFERAS:WaitForChild("Esfera" .. n):Clone()
	local e = b:WaitForChild("Estrellas")
	local centro, talla = e:GetAttribute("Centro"), e:GetAttribute("Talla")
	local function sigue()
		if not e.Parent then return end
		local k = b.Size.X
		e.Size, e.CFrame = talla * k, b.CFrame * CFrame.new(centro * k)
	end
	for _, p in {"CFrame", "Position", "Size"} do b:GetPropertyChangedSignal(p):Connect(sigue) end
	sigue()
	return b
end
