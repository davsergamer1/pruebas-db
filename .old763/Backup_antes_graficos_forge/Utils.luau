--[[
====================================================
Kamehameha / Utils.lua  (ModuleScript)
====================================================
Helpers genéricos de bajo nivel: crear Parts, tweens,
ColorSequence/NumberSequence, luces, partículas, el
objeto Beam nativo de Roblox y la posición de la mano.
Todo lo que usan Charge/Beam/Impact/VFX sale de acá.
]]

local TweenService = game:GetService("TweenService")
local Workspace     = game:GetService("Workspace")

local CFG = require(script.Parent.Config)

local Utils = {}

Utils.ES = Enum.EasingStyle
Utils.ED = Enum.EasingDirection

function Utils.newPart(size, color, transp, pos, parent)
	local p = Instance.new("Part")
	p.Size         = size
	p.Color        = color
	p.Transparency = transp or 0
	p.Anchored     = true
	p.CanCollide   = false
	p.CastShadow   = false
	p.Material     = Enum.Material.Neon
	if pos then p.Position = pos end
	p.Parent = parent or Workspace
	return p
end

function Utils.newBall(radius, color, transp, pos, parent)
	local p = Utils.newPart(Vector3.new(radius*2, radius*2, radius*2), color, transp, pos, parent)
	p.Shape = Enum.PartType.Ball
	return p
end

function Utils.TW(obj, props, t, sty, dir)
	local tw = TweenService:Create(obj, TweenInfo.new(t or 0.3, sty or Utils.ES.Quad, dir or Utils.ED.Out), props)
	tw:Play()
	return tw
end

function Utils.CSQ(...)
	local a={...}; local k={}
	for i=1,#a,2 do k[#k+1]=ColorSequenceKeypoint.new(a[i],a[i+1]) end
	return ColorSequence.new(k)
end

function Utils.NSQ(...)
	local a={...}; local k={}
	for i=1,#a,2 do k[#k+1]=NumberSequenceKeypoint.new(a[i],a[i+1]) end
	return NumberSequence.new(k)
end

function Utils.addLight(par, bright, range, col)
	local l = Instance.new("PointLight")
	l.Brightness = bright
	l.Range      = range
	l.Color      = col or CFG.GLOW
	l.Parent     = par
	return l
end

function Utils.addParticles(par, props)
	local e = Instance.new("ParticleEmitter")
	e.LightEmission  = 1
	e.LightInfluence = 0
	for k, v in pairs(props) do e[k] = v end
	e.Parent = par
	return e
end

-- Beam nativo de Roblox entre dos Parts (con Attachments)
function Utils.createBeamObject(partA, partB, parent, textureId, textureSpeed, textureLength, textureMode)
	local attA = Instance.new("Attachment"); attA.Parent = partA
	local attB = Instance.new("Attachment"); attB.Parent = partB

	local beam = Instance.new("Beam")
	beam.Attachment0    = attA
	beam.Attachment1    = attB
	beam.FaceCamera     = true
	beam.LightEmission  = 1
	beam.LightInfluence = 0
	beam.Transparency   = Utils.NSQ(0,0, 0.5,0, 1,0)
	beam.Width0         = CFG.BEAM_RADIUS * 2
	beam.Width1         = CFG.BEAM_RADIUS * 2
	beam.CurveSize0     = 0
	beam.CurveSize1     = 0
	beam.Segments       = 24
	if textureId and textureId ~= "" then
		beam.Texture        = textureId
		beam.TextureSpeed   = textureSpeed or 3
		beam.TextureLength  = textureLength or 10
		beam.TextureMode    = textureMode or Enum.TextureMode.Wrap
	end
	beam.Parent = parent or partA
	return beam, attA, attB
end

-- Punto de la "mano": en R15 el centro de la mano; en R6 no hay manos, es el extremo del brazo
-- (el centro del brazo queda ~1 stud antes y desfasaba la esfera y el rayo de la animación).
function Utils.handPoint(part)
	if part.Name == "Right Arm" or part.Name == "Left Arm" then
		return part.CFrame:PointToWorldSpace(Vector3.new(0, -0.85, 0))
	end
	return part.Position
end

-- Punto medio ENTRE LAS DOS MANOS: ahí vive la esfera de ki (así queda
-- sostenida por ambas manos, sin importar la pose).
function Utils.getHandPos(character)
	local rhand = character:FindFirstChild("RightHand") or character:FindFirstChild("Right Arm")
	local lhand = character:FindFirstChild("LeftHand")  or character:FindFirstChild("Left Arm")
	local root  = character:FindFirstChild("HumanoidRootPart")
	if rhand and lhand and rhand.Parent and lhand.Parent then
		return (Utils.handPoint(rhand) + Utils.handPoint(lhand)) * 0.5
	end
	if rhand and rhand.Parent then return Utils.handPoint(rhand) end
	if root then return root.Position + root.CFrame.LookVector * 2.5 + Vector3.new(0, 0.5, 0) end
	return Vector3.new()
end

return Utils