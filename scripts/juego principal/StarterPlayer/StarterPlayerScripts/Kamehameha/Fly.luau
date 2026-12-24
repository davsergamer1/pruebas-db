--[[
====================================================
Kamehameha / Fly.lua  (ModuleScript)
====================================================
Vuelo del jugador local. El servidor decide si vuelas (atributo "Flying"
del personaje, gasta ki); este módulo solo mueve el cuerpo cuando está activo.

  Avanzas hacia donde mira la cámara (stick o WASD); mira claramente arriba o abajo para subir o bajar.
  Doble salto: despega. Volando: mantener el salto sube, CTRL izquierdo baja (al tocar el suelo aterriza)
  y dos toques rápidos de salto dejan de volar. Vale igual con teclado, mando (A) y el botón táctil.
  Mientras cargas una habilidad (WalkSpeed = 0) te quedas flotando quieto.
]]

local Players          = game:GetService("Players")
local RunService       = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local CFG = require(script.Parent.Config)
local Skills = require(game:GetService("ReplicatedStorage"):WaitForChild("SkillsConfig"))
local Sprint = require(script.Parent.Sprint)
local player = Players.LocalPlayer

local Fly = {}
local controls
local active -- {char, conn, att, lv, ao}
local jumpHeld = false
local onToggle -- function(): la pone Combat (comprueba ki, choque de haces, menú...)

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

	local a = {char = char, att = att, lv = lv, ao = ao, params = RaycastParams.new()}
	a.params.FilterType = Enum.RaycastFilterType.Exclude
	a.params.FilterDescendantsInstances = {char}
	active = a
	local t0 = os.clock()
	local vel = Vector3.new(0, 18, 0)
	a.conn = RunService.Heartbeat:Connect(function(dt)
		if not char.Parent or hum.Health <= 0 then stop() return end
		local cam = workspace.CurrentCamera
		local c = getControls()
		local mv = c and c:GetMoveVector() or Vector3.zero
		local locked = hum.WalkSpeed <= 0 -- cargando una habilidad o ki: flotar quieto
		local speed = CFG.FLY_SPEED * (game:GetService("Players").LocalPlayer:GetAttribute("VelAdmin") or 1) * require(game:GetService("ReplicatedStorage").RazasStats).de(game:GetService("Players").LocalPlayer).velocidad * Sprint.flyMult() * ((char:GetAttribute("SSJ") and Skills.formInfo(char:GetAttribute("Form") or "ssj", CFG).speed) or (char:GetAttribute("Kaioken") and (CFG.KAIOKEN_SPEED_MULT or 1.45)) or 1)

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
		if jumpHeld then vertical = vertical + 1 end
		if UserInputService:IsKeyDown(Enum.KeyCode.LeftControl) then
			vertical = vertical - 1
			if os.clock() - t0 > 0.6 and not a.landing and workspace:Raycast(root.Position, Vector3.new(0, -3.6, 0), a.params) then
				a.landing = true
				task.delay(0.5, function() a.landing = false end) -- por si el servidor no lo aceptó
				if onToggle then onToggle() end
			end
		end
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
		if a.aimUntil and os.clock() < a.aimUntil then -- acaba de atacar: el cuerpo mira hacia donde sale el golpe
			ao.CFrame = CFrame.lookAt(Vector3.zero, a.aimDir)
		elseif flat.Magnitude > 0.1 and not locked then
			local tilt = math.rad(-50) * math.clamp(vel.Magnitude / speed, 0, 1)
			ao.CFrame = CFrame.lookAt(Vector3.zero, flat.Unit) * CFrame.Angles(tilt, 0, 0)
		elseif cam then
			-- en una cinemática la cámara mira al personaje de frente: seguirla lo pondría de espaldas.
			-- Se queda mirando a donde ya miraba, y derecho.
			local cine = cam.CameraType == Enum.CameraType.Scriptable
			local look = cine and ao.CFrame.LookVector or cam.CFrame.LookVector
			local lf = Vector3.new(look.X, 0, look.Z)
			if lf.Magnitude > 0.1 then ao.CFrame = CFrame.lookAt(Vector3.zero, lf.Unit) end
		end
	end)
end

-- Volando, gira el cuerpo hacia `flat` (horizontal) un momento
function Fly.Face(flat)
	if active and flat.Magnitude > 0.05 then active.aimDir, active.aimUntil = flat.Unit, os.clock() + 0.55 end
end

function Fly.IsFlying() return active ~= nil end

-- ═════ Doble salto ═════
local DOUBLE = 0.4 -- s máximos entre los dos toques que dejan de volar
local lastPress, lastStop = 0, 0
local function jumpPressed()
	jumpHeld = true
	local char = player.Character
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	if not hum or hum.Health <= 0 or not onToggle then return end
	local now = os.clock()
	if active then
		if now - lastPress < DOUBLE then
			lastPress, lastStop = 0, now
			onToggle()
		else
			lastPress = now
		end
		return
	end
	local st = hum:GetState()
	local airborne = st == Enum.HumanoidStateType.Freefall or st == Enum.HumanoidStateType.Jumping
	if airborne and hum.FloorMaterial == Enum.Material.Air and now - lastStop > 0.5 then
		lastPress = 0 -- el toque que despega no cuenta para dejar de volar
		onToggle()
	end
end

local function hookTouchJump(button)
	if button.Name ~= "JumpButton" or not button:IsA("GuiButton") then return end
	button.InputBegan:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.Touch then jumpPressed() end
	end)
	button.InputEnded:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.Touch then jumpHeld = false end
	end)
end

local JUMP_KEYS = {[Enum.KeyCode.Space] = true, [Enum.KeyCode.ButtonA] = true}

function Fly.Init(toggle)
	onToggle = toggle
	UserInputService.InputBegan:Connect(function(input)
	if game:GetService("Players").LocalPlayer:GetAttribute("Creando") then return end
		-- sin mirar "procesado": el salto de Roblox marca así la tecla
		if JUMP_KEYS[input.KeyCode] and not UserInputService:GetFocusedTextBox() then jumpPressed() end
	end)
	UserInputService.InputEnded:Connect(function(input)
		if JUMP_KEYS[input.KeyCode] then jumpHeld = false end
	end)
	UserInputService.WindowFocusReleased:Connect(function() jumpHeld = false end)
	local pGui = player:WaitForChild("PlayerGui")
	for _, d in ipairs(pGui:GetDescendants()) do hookTouchJump(d) end
	pGui.DescendantAdded:Connect(hookTouchJump)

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
