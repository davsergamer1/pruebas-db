local ReplicatedStorage = game:GetService("ReplicatedStorage")

local CFG = require(ReplicatedStorage:WaitForChild("KamehamehaConfig"))

CFG.QUALITY = "HIGH" -- "LOW" / "MED" / "HIGH"

local qualityMult = {LOW = 0.35, MED = 0.7, HIGH = 1.0}
CFG.PART_MULT = qualityMult[CFG.QUALITY] or 1.0
CFG.LOW_END   = (CFG.QUALITY == "LOW")

return CFG