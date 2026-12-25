--[[
====================================================
Kamehameha / Fly.lua  (ModuleScript)
====================================================
Vuelo del jugador local. El servidor decide si vuelas (atributo "Flying"
del personaje, gasta ki); este módulo solo mueve el cuerpo cuando está activo.

  Avanzas hacia donde mira la cámara (stick o WASD); mira claramente arriba o abajo para subir o bajar.
  ESPACIO sube, CTRL izquierdo baja.
  Mientras cargas una habilidad (WalkSpeed = 0) te quedas flotando quieto.
]]

local Players          = game:GetService("Players")
local RunService       = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local CFG = require(script.Parent.Config)
local Skills = require(game:GetService("ReplicatedStorage"):WaitForChild("SkillsConfig"))
local player = Players.LocalPlayer

local Fly = {}
local controls
local active -- {char, conn, att, lv, ao}

local function getControls()
	if controls then return controls end
	local ok, mod = pcall(function()
		return require(player:WaitForChild("PlayerScripts"):WaitForChild("PlayerModule", 5))
	end)
	if ok and mod then controls = mod:GetControls() end
	return controls
end

local function stop()
	local a = active
	if not a then return end
	active = nil
	if a.conn then a.conn:Disconnect() end
	for _, o in ipairs({a.lv, a.ao, a.att}) do
		if o then o:Destroy() end
	end
	local hum = a.char:FindFirstChildOfClass("Humanoid")
	if hum then hum.PlatformStand = false end
end

local function start(char)
	stop()
	local hum = char:FindFirstChildOfClass("Humanoid")
	local root = char:FindFirstChild("HumanoidRootPart")
	if not hum or not root then return end

	local att = Instance.new("Attachment")
	att.Name = "FlyAttachment"
	att.Parent = root
	local lv = Instance.new("LinearVelocity")
	lv.Attachment0 = att
	lv.RelativeTo = Enum.ActuatorRelativeTo.World
	lv.VelocityConstraintMode = Enum.VelocityConstraintMode.Vector
	lv.MaxForce = 1e6
	lv.VectorVelocity = Vector3.new(0, 18, 0)
	lv.Parent = root
	local ao = Instance.new("AlignOrientation")
	ao.Mode = Enum.OrientationAlignmentMode.OneAttachment
	ao.Attachment0 = att
	ao.Responsiveness = 22
	ao.MaxTorque = 1e6
	ao.CFrame = root.CFrame.Rotation
	ao.Parent = root
	hum.PlatformStand = true

	local a = {char = char, att = att, lv = lv, ao = ao}
	active = a
	local t0 = os.clock()
	local vel = Vector3.new(0, 18, 0)
	a.conn = RunService.Heartbeat:Connect(function(dt)
		if not char.Parent or hum.Health <= 0 then stop() return end
		local cam = workspace.CurrentCamera
		local c = getControls()
		local mv = c and c:GetMoveVector() or Vector3.zero
		local locked = hum.WalkSpeed <= 0 -- cargando una habilidad o ki: flotar quieto
		local speed = CFG.FLY_SPEED * ((char:GetAttribute("SSJ") and Skills.formInfo(char:GetAttribute("Form") or "ssj", CFG).speed) or (char:GetAttribute("Kaioken") and (CFG.KAIOKEN_SPEED_MULT or 1.45)) or 1)

		local dir = Vector3.zero
		if cam and mv.Magnitude > 0.05 then
			dir = cam.CFrame:VectorToWorldSpace(Vector3.new(mv.X, 0, mv.Z))
			-- zona muerta vertical: con la cámara casi horizontal vuelas recto (si no, la
			-- inclinación normal de la cámara te estrella contra el suelo); mira claramente
			-- arriba o abajo para subir o bajar
			local y = dir.Y
			local ay = math.max(math.abs(y) - 0.38, 0) / (1 - 0.38)
			dir = Vector3.new(dir.X, (y < 0 and -ay or ay), dir.Z)
			if dir.Magnitude > 0.05 then dir = dir.Unit end
		end
		local vertical = 0
		if UserInputService:IsKeyDown(Enum.KeyCode.Space) then vertical = vertical + 1 end
		if UserInputService:IsKeyDown(Enum.KeyCode.LeftControl) then vertical = vertical - 1 end
		local target = dir * speed + Vector3.new(0, vertical * speed * 0.7, 0)
		if os.clock() - t0 < 0.35 then target = target + Vector3.new(0, 22, 0) end -- despegue

		if locked then
			vel = Vector3.zero
		else
			vel = vel:Lerp(target, math.clamp(dt * 6, 0, 1))
		end
		lv.VectorVelocity = vel

		-- orientación: mirando hacia donde avanzas (inclinado), o hacia donde mira la cámara si estás quieto
		local flat = Vector3.new(dir.X, 0, dir.Z)
		if flat.Magnitude > 0.1 and not locked then
			local tilt = math.rad(-50) * math.clamp(vel.Magnitude / speed, 0, 1)
			ao.CFrame = CFrame.lookAt(Vector3.zero, flat.Unit) * CFrame.Angles(tilt, 0, 0)
		elseif cam then
			local look = cam.CFrame.LookVector
			local lf = Vector3.new(look.X, 0, look.Z)
			if lf.Magnitude > 0.1 then ao.CFrame = CFrame.lookAt(Vector3.zero, lf.Unit) end
		end
	end)
end

function Fly.IsFlying() return active ~= nil end

function Fly.Init()
	local function onChar(char)
		stop()
		char:GetAttributeChangedSignal("Flying"):Connect(function()
			if char ~= player.Character then return end
			if char:GetAttribute("Flying") then start(char) else stop() end
		end)
	end
	player.CharacterAdded:Connect(onChar)
	if player.Character then onChar(player.Character) end
end

return Fly
