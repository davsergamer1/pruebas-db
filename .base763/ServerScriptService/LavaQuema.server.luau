--[[
LavaQuema (Script): pisar la lava del volcán quita vida poco a poco, pero nunca derrota (se queda en VIDA_MINIMA).
Para quitarlo, pon ACTIVO = false.
]]
local ACTIVO = true
local DANO, CADA, VIDA_MINIMA = 4, 0.5, 15
if not ACTIVO then return end

local Players = game:GetService("Players")
local ray = RaycastParams.new()
ray.FilterType = Enum.RaycastFilterType.Include
ray.FilterDescendantsInstances = {workspace.Terrain}
while true do
	task.wait(CADA)
	for _, plr in ipairs(Players:GetPlayers()) do
		local char = plr.Character
		local hum = char and char:FindFirstChildOfClass("Humanoid")
		local root = char and char:FindFirstChild("HumanoidRootPart")
		if hum and root and hum.Health > VIDA_MINIMA and (root.Position - Vector3.new(305, 30, -1200)).Magnitude < 120 then
			local hit = workspace:Raycast(root.Position, Vector3.new(0, -4.5, 0), ray)
			if hit and hit.Material == Enum.Material.CrackedLava then
				hum.Health = math.max(VIDA_MINIMA, hum.Health - DANO)
			end
		end
	end
end
