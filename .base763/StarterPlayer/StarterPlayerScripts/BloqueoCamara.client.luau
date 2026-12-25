--[[
BloqueoCamara (LocalScript): el "shift lock" del juego, con un TOQUE de Alt.
Mantener Alt con otra tecla sigue siendo el modificador de los combos: eso no lo activa.
Con el ratón fijo en el centro, el guerrero mira siempre hacia donde apunta la cámara.
]]
local RunService = game:GetService("RunService")
local UIS = game:GetService("UserInputService")
local player = game:GetService("Players").LocalPlayer
local modulos = script.Parent:WaitForChild("Kamehameha")
local Menu, LockOn, HUD = require(modulos:WaitForChild("Menu")), require(modulos:WaitForChild("LockOn")), require(modulos:WaitForChild("HUD"))
local TOQUE = 0.3 -- segundos: más largo ya es "mantener"
local LADO = 1.75 -- cuánto se aparta la cámara para no tapar la mira
local raton = player:GetMouse()

local activo, puesto = false, false
local bajo, solo
local function esAlt(i) return i.KeyCode == Enum.KeyCode.LeftAlt or i.KeyCode == Enum.KeyCode.RightAlt end
UIS.InputBegan:Connect(function(i)
	if esAlt(i) then bajo, solo = os.clock(), true
	elseif bajo and i.UserInputType ~= Enum.UserInputType.MouseMovement then solo = false end -- Alt + algo = combo
end)
local function puede()
	local char = player.Character
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	return hum and hum.Health > 0 and workspace.CurrentCamera.CameraType ~= Enum.CameraType.Scriptable and not Menu.isOpen and not UIS:GetFocusedTextBox() and not player.PlayerGui:FindFirstChild("MenuPrincipal")
end
UIS.InputEnded:Connect(function(i)
	if not esAlt(i) or not bajo then return end
	local toque = solo and os.clock() - bajo < TOQUE
	bajo = nil
	if toque and puede() then
		activo = not activo
		HUD.Toast(activo and "Cámara fija" or "Cámara libre")
	end
end)
UIS.WindowFocusReleased:Connect(function() bajo = nil end) -- Alt+Tab no cuenta

local ajustes = UserSettings():GetService("UserGameSettings")
RunService:BindToRenderStep("BloqueoCamara", Enum.RenderPriority.Camera.Value + 2, function()
	local si = activo and puede() == true
	if si then
		puesto = true
		UIS.MouseBehavior = Enum.MouseBehavior.LockCenter
		raton.Icon = "rbxasset://textures/MouseLockedCursor.png"
		ajustes.RotationType = Enum.RotationType.CameraRelative
		if not LockOn.target() then
			local cam = workspace.CurrentCamera
			if (cam.CFrame.Position - cam.Focus.Position).Magnitude > 2 then cam.CFrame *= CFrame.new(LADO, 0, 0) end
		end
	elseif puesto then
		puesto = false
		UIS.MouseBehavior = Enum.MouseBehavior.Default
		raton.Icon = ""
		ajustes.RotationType = Enum.RotationType.MovementRelative
	end
end)
