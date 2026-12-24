--[[
AguasTermales (Script): bañarse en las termas del claro nevado recupera vida y ki poco a poco.
VIDA es la parte de la vida máxima que recupera por segundo; KI, puntos por segundo.
]]
local VIDA, KI = 0.06, 6

local Players = game:GetService("Players")
local zone = workspace:WaitForChild("Mapa"):WaitForChild("Nieve"):WaitForChild("Termas")
while true do
	task.wait(0.5)
	for _, plr in ipairs(Players:GetPlayers()) do
		local char = plr.Character
		local hum = char and char:FindFirstChildOfClass("Humanoid")
		local root = char and char:FindFirstChild("HumanoidRootPart")
		if hum and root and hum.Health > 0 then
			local d = zone.CFrame:PointToObjectSpace(root.Position)
			if math.abs(d.X) < 8 and math.abs(d.Z) < 8 and d.Y > -5 and d.Y < 3.5 then
				hum.Health = math.min(hum.MaxHealth, hum.Health + hum.MaxHealth * VIDA * 0.5)
				local ki = plr:GetAttribute("Ki")
				local max = plr:GetAttribute("KiMax") or 100
				if type(ki) == "number" and ki < max then plr:SetAttribute("Ki", math.min(max, ki + KI * 0.5)) end
			end
		end
	end
end
