-- Gong del dojo: cualquiera puede tocarlo (H) y lo oyen todos los que estén cerca.
local gong = workspace:WaitForChild("Mapa"):WaitForChild("Dojo"):WaitForChild("Gong")
local disco = gong:WaitForChild("Disco")

local p = Instance.new("ProximityPrompt")
p.ActionText, p.ObjectText = "Tocar", "Gong del dojo"
p.KeyboardKeyCode = Enum.KeyCode.H
p.GamepadKeyCode = Enum.KeyCode.ButtonX
p.HoldDuration, p.MaxActivationDistance, p.RequiresLineOfSight = 0, 12, false
p.Style = Enum.ProximityPromptStyle.Custom -- lo dibuja AvisosUI
p.Parent = disco

local busy = false
p.Triggered:Connect(function()
	if busy then return end
	busy = true
	p.Enabled = false
	gong:SetAttribute("Golpe", workspace:GetServerTimeNow()) -- DojoVivo (cliente) lo anima y lo hace sonar
	task.wait(4)
	p.Enabled = true
	busy = false
end)
