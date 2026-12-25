--[[
Ragdoll (ModuleScript, servidor)
Al morir, los cuerpos R15 con articulaciones físicas (AnimationConstraint + BallSocket) caen sueltos.
Los R6 / Motor6D no: su caída la anima cada cliente (Poses.collapse).

  Ragdoll.fall(char, push)   push: empujar hacia atrás (personajes que controla el servidor)
]]
local Ragdoll = {}

function Ragdoll.fall(char, push)
	local root = char:FindFirstChild("HumanoidRootPart")
	if not root then return end
	local physical = false
	for _, d in ipairs(char:GetDescendants()) do
		if d:IsA("AnimationConstraint") and d.Name ~= "Root" and d.Parent:FindFirstChild(d.Name .. "BallSocket") then
			physical = true
			d.Enabled = false
		end
	end
	if not physical then return end
	for _, p in ipairs(char:GetChildren()) do
		if p:IsA("BasePart") then
			p.CanCollide = p ~= root
			p.CollisionGroup = "Default"
		end
	end
	if push then
		local dir = -root.CFrame.LookVector
		for _, name in ipairs({"UpperTorso", "Head"}) do
			local p = char:FindFirstChild(name)
			if p then p.AssemblyLinearVelocity += dir * 16 + Vector3.new(0, 9, 0) end
		end
	end
end

return Ragdoll
