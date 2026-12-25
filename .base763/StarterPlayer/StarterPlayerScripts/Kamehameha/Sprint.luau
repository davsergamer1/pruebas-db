--[[
Kamehameha / Sprint.lua  (ModuleScript)
Correr y volar rápido: mantener Shift (o L3 en mando; botón CORRER en táctil).

  Sprint.set(bool)        lo llama Combat al pulsar / soltar
  Sprint.active           ¿está pulsado?
  Sprint.mult()           multiplicador a pie      Sprint.flyMult()  volando
  Sprint.Init(apply)      apply(char, hum): pone la velocidad que toca (Combat.baseSpeed)

Aquí van también el polvo en los pies y la estela. La velocidad base la decide Combat.
]]
local Players    = game:GetService("Players")
local RunService = game:GetService("RunService")
local CFG   = require(script.Parent.Config)
local Utils = require(script.Parent.Utils)
local player = Players.LocalPlayer

local Sprint = {active = false}
local applyFn
local fx -- {char, dust, trails}

function Sprint.mult() return Sprint.active and (CFG.SPRINT_MULT or 1.9) or 1 end
function Sprint.flyMult() return Sprint.active and (CFG.FLY_SPRINT_MULT or 1.8) or 1 end

local function apply()
	local char = player.Character
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	if hum and hum.Health > 0 and applyFn then applyFn(char, hum) end
end

function Sprint.set(on)
	on = on and true or false
	if on == Sprint.active then return end
	Sprint.active = on
	apply()
end

local function buildFx(char, root)
	local feet = Instance.new("Attachment")
	feet.Name, feet.Position = "SprintFeet", Vector3.new(0, -2.8, 0.6)
	feet.Parent = root
	local dust = Utils.addParticles(feet, {
		Texture = CFG.TEX.SMOKE, FlipbookLayout = Enum.ParticleFlipbookLayout.Grid2x2, FlipbookMode = Enum.ParticleFlipbookMode.Random, Color = ColorSequence.new(Color3.fromRGB(240, 234, 224)),
		Size = Utils.NSQ(0, 0.6, 1, 2.6), ZOffset = 1.5, Transparency = Utils.NSQ(0, 0.3, 0.5, 0.5, 1, 1), Lifetime = NumberRange.new(0.35, 0.6),
		Speed = NumberRange.new(2, 5), SpreadAngle = Vector2.new(35, 35), Rate = 26, Rotation = NumberRange.new(0, 360), LightInfluence = 1,
	})
	dust.Enabled = false
	-- cuatro hilos de aire que salen de los hombros y los pies
	local trails = {}
	for _, o in ipairs({Vector3.new(-1.45, 0.7, 0.3), Vector3.new(1.45, 0.7, 0.3), Vector3.new(-0.5, -2.6, 0.3), Vector3.new(0.5, -2.6, 0.3)}) do
		local a, b = Instance.new("Attachment"), Instance.new("Attachment")
		a.Position, b.Position = o + Vector3.new(0, 0.06, 0), o - Vector3.new(0, 0.06, 0)
		a.Parent, b.Parent = root, root
		local t = Instance.new("Trail")
		t.Attachment0, t.Attachment1, t.Lifetime, t.LightEmission = a, b, 0.4, 0.7
		t.Transparency, t.FaceCamera, t.Enabled = Utils.NSQ(0, 0.5, 0.4, 0.75, 1, 1), true, false
		t.WidthScale = Utils.NSQ(0, 1, 1, 0)
		t.Parent = root
		trails[#trails + 1] = t
	end
	return {char = char, dust = dust, trails = trails}
end

-- ═════ Líneas de viento ═════
-- Rayas finas quietas en el aire por delante: al pasar volando entre ellas se nota la velocidad.
local LINES = 14
local lines, lineFolder = {}, nil
local rng = Random.new()
local function wind(root, on)
	local v = root.AssemblyLinearVelocity
	if not lineFolder then
		if not on then return end
		lineFolder = Instance.new("Folder")
		lineFolder.Name = "LineasViento"
		lineFolder.Parent = workspace
		for i = 1, LINES do
			local p = Utils.newPart(Vector3.new(0.07, 0.07, 9), CFG.WHITE, 1, Vector3.zero, lineFolder)
			p.CanQuery, p.CanTouch, p.CastShadow = false, false, false
			lines[i] = {p = p, t = 0, life = 0}
		end
	end
	local now = os.clock()
	for i, l in ipairs(lines) do
		if now - l.t >= l.life then
			if on and v.Magnitude > 45 then
				local dir = v.Unit
				local ang, rad = rng:NextNumber(0, math.pi * 2), rng:NextNumber(6, 17)
				local cf = CFrame.lookAlong(root.Position + v * rng:NextNumber(0.15, 0.45), dir)
				l.p.CFrame = cf * CFrame.new(math.cos(ang) * rad, math.sin(ang) * rad, 0)
				l.p.Size = Vector3.new(0.07, 0.07, rng:NextNumber(7, 15))
				l.t, l.life = now, rng:NextNumber(0.28, 0.5)
			else
				l.p.Transparency = 1
			end
		else
			l.p.Transparency = 1 - 0.55 * math.sin(math.pi * (now - l.t) / l.life)
		end
	end
end

function Sprint.Init(fn)
	applyFn = fn
	RunService.Heartbeat:Connect(function()
		local char = player.Character
		local root = char and char:FindFirstChild("HumanoidRootPart")
		local hum = char and char:FindFirstChildOfClass("Humanoid")
		if not root or not hum then return end
		if Sprint.active then apply() end -- otras partes del juego también tocan la velocidad (transformarse, etc.)
		if not Sprint.active and not fx then return end
		if not fx or fx.char ~= char or not fx.dust.Parent then fx = buildFx(char, root) end
		local fast = Sprint.active and root.AssemblyLinearVelocity.Magnitude > 20
		fx.dust.Enabled = fast and not char:GetAttribute("Flying") and hum.FloorMaterial ~= Enum.Material.Air
		for _, t in ipairs(fx.trails) do t.Enabled = fast end
		wind(root, fast and char:GetAttribute("Flying") == true)
	end)
end

return Sprint
