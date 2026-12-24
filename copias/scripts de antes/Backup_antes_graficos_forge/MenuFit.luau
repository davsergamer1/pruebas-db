--[[
====================================================
Kamehameha / MenuFit.lua  (ModuleScript)
====================================================
Soporte de pantallas chicas (móvil) para el menú de habilidades, hecho
DESDE FUERA: no edita Menu.lua, solo ajusta la escala de la barra inferior
y del panel cuando la pantalla es pequeña. En pantallas grandes no hace nada.
Lo carga AbilitiesExtra.
]]

local Players = game:GetService("Players")
local player = Players.LocalPlayer

local function screenScale()
	local cam = workspace.CurrentCamera
	local vp = cam and cam.ViewportSize or Vector2.new(1280, 720)
	return math.clamp(math.min(vp.X / 900, vp.Y / 560), 0.55, 1)
end

task.spawn(function()
	local menuGui = player:WaitForChild("PlayerGui"):WaitForChild("KamehamehaMenu", 20)
	if not menuGui then return end
	local hotbar = menuGui:WaitForChild("Hotbar", 5)
	local panel = menuGui:WaitForChild("Panel", 5)
	local hotbarScale = hotbar and hotbar:FindFirstChildOfClass("UIScale")
	if hotbar and not hotbarScale then
		hotbarScale = Instance.new("UIScale")
		hotbarScale.Parent = hotbar
	end
	local function apply()
		local s = screenScale()
		if hotbarScale then hotbarScale.Scale = s end
		if panel and panel.Visible and s < 1 then
			local ps = panel:FindFirstChildOfClass("UIScale")
			if ps then
				task.delay(0.32, function() -- después de la animación de apertura del propio menú
					if panel.Visible then ps.Scale = s end
				end)
			end
		end
	end
	apply()
	if panel then panel:GetPropertyChangedSignal("Visible"):Connect(apply) end
	local cam = workspace.CurrentCamera
	if cam then cam:GetPropertyChangedSignal("ViewportSize"):Connect(apply) end
end)

return true
