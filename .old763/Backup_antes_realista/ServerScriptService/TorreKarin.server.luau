--[[
TorreKarin (Script de servidor)
La torre del desierto: un ascensor base <-> Karin <-> templo del cielo, para quien aún no vuela,
y las semillas del ermitaño de Karin, que curan toda la vida y el ki una vez cada DESCANSO segundos.
]]
local remotes = game:GetService("ReplicatedStorage"):WaitForChild("KamehamehaRemotes")
local tower = workspace:WaitForChild("Mapa"):WaitForChild("TorreKarin")

local DESCANSO = 90
local busy, eaten = {}, {}

local function prompt(part, action, object, range)
	local p = Instance.new("ProximityPrompt")
	p.ActionText, p.ObjectText = action, object
	p.KeyboardKeyCode = Enum.KeyCode.H -- la E ya es de una técnica
	p.HoldDuration = 0.25
	p.MaxActivationDistance = range or 8
	p.RequiresLineOfSight = false
	p.Style = Enum.ProximityPromptStyle.Custom -- lo dibuja AvisosUI
	p.Parent = part
	return p
end

local function alive(plr)
	local char = plr.Character
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	local root = char and char:FindFirstChild("HumanoidRootPart")
	if hum and hum.Health > 0 and root then return char, hum, root end
end

local function lift(fromName, toName, action, object)
	local pad, dest = tower:WaitForChild(fromName), tower:WaitForChild(toName)
	prompt(pad, action, object).Triggered:Connect(function(plr)
		local char, _, root = alive(plr)
		if not char or busy[plr] or root.Anchored then return end -- anclado: está en una animación o un choque
		busy[plr] = true
		local from, to = root.Position, dest.Position + Vector3.new(0, 4, 0)
		pcall(function() plr:RequestStreamAroundAsync(to, 3) end)
		if char.Parent and root.Parent and not root.Anchored then
			char:PivotTo(CFrame.new(to) * root.CFrame.Rotation)
			root.AssemblyLinearVelocity = Vector3.zero
			remotes.TeleportFx:FireAllClients(char, from, to, nil)
		end
		task.wait(1)
		busy[plr] = nil
	end)
end
lift("Base", "KarinSube", "Subir con Karin", "Torre de Karin")
lift("KarinSube", "Templo", "Subir al templo", "Poste sagrado")
lift("KarinBaja", "Base", "Bajar al desierto", "Torre de Karin")
lift("Templo", "KarinBaja", "Bajar con Karin", "Poste sagrado")

local jar = tower:WaitForChild("TarroSemillas"):FindFirstChildWhichIsA("BasePart", true)
local seeds = prompt(jar, "Comer una", "Semillas del ermitaño", 7)
seeds.Name = "Semillas"
seeds.Triggered:Connect(function(plr)
	local char, hum, root = alive(plr)
	if not char then return end
	local left = DESCANSO - (os.clock() - (eaten[plr] or -DESCANSO))
	if left > 0 then return end
	eaten[plr] = os.clock()
	hum.Health = hum.MaxHealth
	plr:SetAttribute("Ki", plr:GetAttribute("KiMax") or 100)
	plr:SetAttribute("SemillaLista", workspace:GetServerTimeNow() + DESCANSO) -- el cliente lo usa para avisar
	remotes.SkillFx:FireAllClients(char, "regeneration", root.Position, root.Position, 2)
end)

game:GetService("Players").PlayerRemoving:Connect(function(plr) busy[plr], eaten[plr] = nil, nil end)
