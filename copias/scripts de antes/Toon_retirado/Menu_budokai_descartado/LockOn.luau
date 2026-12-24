--[[
====================================================
Kamehameha / LockOn.lua  (ModuleScript)
====================================================
Fijar objetivo (acción "LockOn": rueda del ratón por defecto, se cambia en Controles).

  - Fija al jugador o NPC que tengas bajo el cursor; si no hay ninguno, al más
    cercano al cursor. Con mando o táctil cuenta el centro de la pantalla.
  - Pulsar otra vez suelta; si el cursor está sobre OTRO objetivo, cambia a ese.
  - Mientras está fijado, la cámara lo sigue y las técnicas salen hacia él.
  - Se suelta solo si muere, desaparece, se aleja demasiado o mueres tú.

  LockOn.toggle() / LockOn.release() / LockOn.target()
  LockOn.dir()      dirección hacia el objetivo, o la de la cámara si no hay
  LockOn.shotDir()  igual, para disparar (la que se manda al servidor)
]]

local Players          = game:GetService("Players")
local RunService       = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local StarterGui       = game:GetService("StarterGui")

local Controls = require(script.Parent.Controls)
local HUD      = require(script.Parent.HUD)
local Panel    = require(script.Parent.TargetPanel)

local player = Players.LocalPlayer
local LockOn = {}
LockOn.wantsFace = nil -- function() -> bool: ¿está cargando algo y debe mirar al objetivo? (lo pone Combat)

-- ═════ Ajustes ═════
local MAX_RANGE   = 250            -- hasta dónde se puede fijar (studs)
local BREAK_RANGE = 320            -- más lejos que esto, se suelta
local PICK_PIXELS = 60             -- margen alrededor del cuerpo que cuenta como "bajo el cursor"
local FOLLOW      = 9              -- rapidez con la que la cámara sigue al objetivo
local CAM_DOWN    = math.rad(14)   -- la cámara va un poco por encima: tu personaje no tapa al objetivo
local MAX_PITCH   = math.rad(65)
local COLOR       = Color3.fromRGB(248, 246, 238)

local target -- {char, hum, root}

local function rootOf(char) return char and char:FindFirstChild("HumanoidRootPart") end
local function myRoot() return rootOf(player.Character) end

-- ═════ Marca sobre el objetivo ═════
local markerGui = Instance.new("ScreenGui")
markerGui.Name = "KamehamehaLockMarker"
markerGui.IgnoreGuiInset, markerGui.ResetOnSpawn, markerGui.DisplayOrder = true, false, 1
local ring = Instance.new("Frame")
ring.Name = "Marca"
ring.AnchorPoint, ring.BackgroundTransparency, ring.Visible = Vector2.new(0.5, 0.5), 1, false
ring.Parent = markerGui
-- marca discreta: cuatro esquinas finas de largo fijo que se cierran sobre el objetivo
for i = 0, 3 do
	local sx, sy = i % 2, i // 2
	for _, size in ipairs({UDim2.fromOffset(11, 1), UDim2.fromOffset(1, 11)}) do
		local f = Instance.new("Frame")
		f.AnchorPoint, f.Position, f.Size = Vector2.new(sx, sy), UDim2.fromScale(sx, sy), size
		f.BackgroundColor3, f.BorderSizePixel = COLOR, 0
		f.Parent = ring
		local st = Instance.new("UIStroke") -- sombra leve: se distingue también sobre explosiones
		st.Color, st.Transparency, st.Thickness = Color3.new(0, 0, 0), 0.7, 1
		st.Parent = f
	end
end
markerGui.Parent = player:WaitForChild("PlayerGui")
local zoomIn = 1 -- al fijar empieza grande y se cierra sobre el objetivo

local function placeMarker(cam, root)
	local v = cam:WorldToViewportPoint(root.Position)
	ring.Visible = v.Z > 0
	if v.Z <= 0 then return end
	local pxPerStud = cam.ViewportSize.Y / (2 * math.tan(math.rad(cam.FieldOfView) / 2)) / v.Z
	local s = math.clamp(6.5 * pxPerStud, 34, 260) * zoomIn
	ring.Position, ring.Size = UDim2.fromOffset(v.X, v.Y), UDim2.fromOffset(s, s)
end

-- ═════ Lista de jugadores de Roblox: ocupa la misma esquina que la ficha ═════
local listWasOn = false
local function hidePlayerList()
	pcall(function()
		if StarterGui:GetCoreGuiEnabled(Enum.CoreGuiType.PlayerList) then
			listWasOn = true
			StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.PlayerList, false)
		end
	end)
end
local function restorePlayerList()
	task.spawn(function()
		-- la cinemática de transformación esconde toda la interfaz: se espera a que termine
		while workspace.CurrentCamera.CameraType == Enum.CameraType.Scriptable do task.wait(0.2) end
		task.wait()
		if listWasOn and not target then
			listWasOn = false
			pcall(function() StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.PlayerList, true) end)
		end
	end)
end

-- ═════ Elegir objetivo ═════
local function candidates()
	local list, me = {}, myRoot()
	if not me then return list end
	local function add(char)
		if not char or char == player.Character then return end
		local hum, root = char:FindFirstChildOfClass("Humanoid"), rootOf(char)
		if hum and root and hum.Health > 0 and (root.Position - me.Position).Magnitude <= MAX_RANGE then
			table.insert(list, {char = char, hum = hum, root = root})
		end
	end
	for _, p in ipairs(Players:GetPlayers()) do add(p.Character) end
	local npcs = workspace:FindFirstChild("NPCs")
	if npcs then
		for _, m in ipairs(npcs:GetChildren()) do add(m) end
	end
	return list
end

-- Devuelve el objetivo bajo el cursor (o nil) y el mejor de los que están en pantalla
local function pick(exclude)
	local cam = workspace.CurrentCamera
	local vp = cam.ViewportSize
	local point = Controls.device == "keyboard" and UserInputService:GetMouseLocation() or vp / 2
	local pxPerStud = vp.Y / (2 * math.tan(math.rad(cam.FieldOfView) / 2))
	local under, underD, best, bestScore
	for _, c in ipairs(candidates()) do
		if c.char ~= exclude then
			local v, on = cam:WorldToViewportPoint(c.root.Position)
			if on and v.Z > 0 then
				local px = math.max((Vector2.new(v.X, v.Y) - point).Magnitude - 3 * pxPerStud / v.Z, 0)
				if px <= PICK_PIXELS and (not underD or px + v.Z < underD) then under, underD = c, px + v.Z end
				local score = px + v.Z * 1.5
				if not bestScore or score < bestScore then best, bestScore = c, score end
			end
		end
	end
	return under, best
end

local lockEvt -- el servidor necesita saber a quién fijas: es él quien apunta los ataques
task.spawn(function()
	lockEvt = game:GetService("ReplicatedStorage"):WaitForChild("KamehamehaRemotes"):WaitForChild("LockTarget")
end)
local function set(c)
	target = c
	if lockEvt then lockEvt:FireServer(c and c.char or nil) end
	if c then
		zoomIn = 2.2
		hidePlayerList()
		Panel.show(c.char)
	else
		ring.Visible = false
		Panel.hide()
		restorePlayerList()
	end
	HUD.SetActive("lock", c ~= nil)
end

function LockOn.target() return target and target.char or nil end
function LockOn.release() if target then set(nil) end end
function LockOn.toggle()
	local cam = workspace.CurrentCamera
	if not cam or cam.CameraType == Enum.CameraType.Scriptable then return end
	if target then
		set((pick(target.char))) -- otro bajo el cursor -> cambia; nadie -> suelta
		return
	end
	local under, best = pick()
	if under or best then set(under or best) else HUD.Toast("No hay nadie a quien fijar", Color3.fromRGB(255, 190, 90)) end
end

-- ═════ Puntería ═════
function LockOn.dir()
	local me = myRoot()
	if target and me then
		local d = target.root.Position - me.Position
		if d.Magnitude > 0.5 then return d.Unit end
	end
	local cam = workspace.CurrentCamera
	return cam and cam.CFrame.LookVector or Vector3.new(0, 0, -1)
end

function LockOn.shotDir()
	local d = LockOn.dir()
	local me = myRoot()
	-- sin objetivo y con la cámara muy inclinada se dispara recto: mirar al suelo no debe gastar el tiro
	if not target and me and math.abs(d.Y) > math.sin(math.rad(35)) then return me.CFrame.LookVector end
	return d
end

-- ═════ Cada fotograma ═════
-- Cuánto puede mirar hacia arriba sin que la cámara (que baja al hacerlo) toque el suelo
local floorRay = RaycastParams.new()
floorRay.FilterType = Enum.RaycastFilterType.Exclude
local function maxUp(focus, dist)
	floorRay.FilterDescendantsInstances = {player.Character, workspace:FindFirstChild("NPCs")}
	local hit = workspace:Raycast(focus, Vector3.new(0, -40, 0), floorRay)
	if not hit then return MAX_PITCH end
	return math.min(MAX_PITCH, math.asin(math.clamp((hit.Distance - 1.4) / math.max(dist, 13), 0.05, 1))) -- 13: el zoom normal; con la distancia ya encogida por una pared se quedaba atascada
end

local function step(dt)
	if not target then return end
	local me, t = myRoot(), target
	local myHum = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
	if not me or not myHum or myHum.Health <= 0 or not t.char:IsDescendantOf(workspace) or not t.root:IsDescendantOf(workspace)
		or t.hum.Health <= 0 or (t.root.Position - me.Position).Magnitude > BREAK_RANGE then
		set(nil)
		return
	end
	zoomIn += (1 - zoomIn) * (1 - math.exp(-14 * dt))
	Panel.step(dt)

	local cam = workspace.CurrentCamera
	if cam.CameraType == Enum.CameraType.Scriptable then return end -- cinemática en curso

	local focus = cam.Focus.Position
	local to = t.root.Position - focus
	local flat = Vector3.new(to.X, 0, to.Z)
	if flat.Magnitude > 2.5 then -- pegado o justo encima/debajo: no se gira, daría vueltas
		local dist = (cam.CFrame.Position - focus).Magnitude
		local pitch = math.max(math.atan2(to.Y, flat.Magnitude) - CAM_DOWN, -MAX_PITCH)
		if pitch > 0 then pitch = math.min(pitch, maxUp(focus, dist)) end
		local want = flat.Unit * math.cos(pitch) + Vector3.new(0, math.sin(pitch), 0)
		local rot = cam.CFrame.Rotation:Lerp(CFrame.lookAlong(Vector3.zero, want), 1 - math.exp(-FOLLOW * dt))
		local look = rot.LookVector
		cam.CFrame = CFrame.lookAlong(focus - look * dist, look)
	end
	placeMarker(cam, t.root)

	-- cargando una técnica: el cuerpo sigue al objetivo, para que salga hacia él al soltar
	if LockOn.wantsFace and LockOn.wantsFace() and not player.Character:GetAttribute("Flying") then
		local d = t.root.Position - me.Position
		d = Vector3.new(d.X, 0, d.Z)
		if d.Magnitude > 1 then
			me.CFrame = me.CFrame:Lerp(CFrame.lookAlong(me.Position, d.Unit), 1 - math.exp(-12 * dt))
		end
	end
end

function LockOn.Init()
	HUD.onLock = LockOn.toggle
	Controls.onAction(function(action, began)
		if action == "LockOn" and began then LockOn.toggle() end
	end)
	player.CharacterRemoving:Connect(LockOn.release)
	-- justo después de la cámara de Roblox: se conserva su zoom y su choque con paredes
	RunService:BindToRenderStep("KamehamehaLockOn", Enum.RenderPriority.Camera.Value + 1, step)
end

return LockOn
