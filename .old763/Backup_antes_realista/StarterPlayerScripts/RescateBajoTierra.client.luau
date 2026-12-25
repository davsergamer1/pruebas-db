-- Si el jugador acaba atrapado debajo del mapa, lo devuelve al último suelo seguro que pisó.
local ACTIVO = true
local FONDO  = -34 -- por debajo de esta altura no hay ninguna zona jugable
local INICIO = Vector3.new(0, 6, 20)

if not ACTIVO then return end
local plr = game:GetService("Players").LocalPlayer
local seguro, malo = nil, 0

plr.CharacterAdded:Connect(function() malo = 0 end)
while true do
	task.wait(0.5)
	local char = plr.Character
	local root = char and char:FindFirstChild("HumanoidRootPart")
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	if root and hum and hum.Health > 0 then
		if root.Position.Y < FONDO then
			malo += 1
			if malo >= 3 then
				malo = 0
				root.AssemblyLinearVelocity = Vector3.zero
				char:PivotTo(CFrame.new((seguro or INICIO) + Vector3.new(0, 3, 0)))
			end
		else
			malo = 0
			if hum.FloorMaterial ~= Enum.Material.Air then seguro = root.Position end
		end
	end
end
