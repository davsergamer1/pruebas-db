--[[
Gaviotas  (LocalScript)
Dos bandadas que vuelan en círculos sobre la playa y las islas del cielo: aletean, planean y se inclinan al girar.
Solo existen en el cliente y solo se mueven si la cámara está cerca.
]]
local RunService = game:GetService("RunService")
local template = game:GetService("ReplicatedStorage"):WaitForChild("Gaviota", 20)
if not template then return end

local FAR = 650 -- más lejos no se ven: no se gasta nada
local flocks = {
	{center = Vector3.new(-1560, 36, -150), radius = 70, n = 6},
	{center = Vector3.new(-1182, 335, -1120), radius = 95, n = 4},
}
local HINGE_L, HINGE_R = CFrame.new(-0.6, -0.1, -0.3), CFrame.new(0.6, -0.1, -0.3)

local folder = Instance.new("Folder")
folder.Name = "Gaviotas"
folder.Parent = workspace

local birds, rng = {}, Random.new(7)
for _, fl in ipairs(flocks) do
	for i = 1, fl.n do
		local m = template:Clone()
		local body, l, r = m:FindFirstChild("Cuerpo"), m:FindFirstChild("AlaIzq"), m:FindFirstChild("AlaDer")
		if body and l and r then
			local base = m:GetPivot()
			local relB, relL, relR = base:ToObjectSpace(body.CFrame), base:ToObjectSpace(l.CFrame), base:ToObjectSpace(r.CFrame)
			birds[#birds + 1] = {
				fl = fl, parts = {body, l, r}, body = relB, l = HINGE_L:Inverse() * relL, r = HINGE_R:Inverse() * relR,
				rad = fl.radius * rng:NextNumber(0.55, 1.15), h = rng:NextNumber(-8, 10), a = rng:NextNumber(0, math.pi * 2),
				w = rng:NextNumber(12, 17), dir = (i % 3 == 0) and -1 or 1, seed = rng:NextNumber(0, 100),
			}
			m:PivotTo(CFrame.new(fl.center)) -- nunca en el centro del mapa, aunque todavía no vuele
			m.Parent = folder
		end
	end
end

local moved, cfs = {}, {}
RunService.RenderStepped:Connect(function(dt)
	local cam = workspace.CurrentCamera
	if not cam then return end
	local eye, now = cam.CFrame.Position, os.clock()
	table.clear(moved)
	table.clear(cfs)
	for _, b in ipairs(birds) do
		if (b.fl.center - eye).Magnitude < FAR then
			b.a += dt * b.dir * b.w / b.rad
			local wobble = math.noise(now * 0.12, b.seed) * 14
			local r = b.rad + wobble
			local pos = b.fl.center + Vector3.new(math.cos(b.a) * r, b.h + math.noise(now * 0.2, b.seed + 9) * 8, math.sin(b.a) * r)
			local fwd = Vector3.new(-math.sin(b.a), 0, math.cos(b.a)) * b.dir
			local cf = CFrame.lookAt(pos, pos + fwd) * CFrame.Angles(0, 0, math.rad(-16) * b.dir)
			-- a ratos aletea y a ratos planea con las alas abiertas
			local flap = math.clamp(math.noise(now * 0.35, b.seed + 40) * 4 + 0.6, 0, 1)
			local ang = math.rad(34) + math.sin(now * 9 + b.seed) * math.rad(34) * flap
			local n = #moved
			moved[n + 1], cfs[n + 1] = b.parts[1], cf * b.body
			moved[n + 2], cfs[n + 2] = b.parts[2], cf * HINGE_L * CFrame.Angles(0, 0, ang) * b.l
			moved[n + 3], cfs[n + 3] = b.parts[3], cf * HINGE_R * CFrame.Angles(0, 0, -ang) * b.r
		end
	end
	if #moved > 0 then workspace:BulkMoveTo(moved, cfs, Enum.BulkMoveMode.FireCFrameChanged) end
end)
