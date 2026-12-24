--[[
Kamehameha / Palette.lua  (ModuleScript)
Color y carácter de cada transformación. Los efectos se diseñaron en dorado (SSJ):
"shift" lleva esos dorados al color de la forma, conservando claros y oscuros.

  local p = Palette.Of(char)          -- p.main, p.hair, p.size, p.arcRate, p.arc, p.shift(color)
  local Color3, use = Palette.Scoped() -- Color3 que tiñe solo; use(char) antes de crear efectos
]]
local CFG    = require(script.Parent.Config)
local Skills = require(game:GetService("ReplicatedStorage"):WaitForChild("SkillsConfig"))
local rgb = Color3.fromRGB

local Palette = {}

-- hue: tono destino (grados) · spread: cuánto separa claros y oscuros · sat: saturación
-- hair: color del pelo (material liso: con neón se pierde la forma de los mechones)
local FORMS = {
	ssj  = {hair = rgb(255, 200, 48), size = 1, arcRate = 3, arc = rgb(255, 250, 200)},
	ssj2 = {hue = 50, spread = 0.8, sat = 0.9, hair = rgb(255, 214, 84), size = 1.1, arcRate = 6, arc = rgb(150, 205, 255)},
	ssj3 = {hue = 44, spread = 1, sat = 1.05, hair = rgb(255, 198, 46), size = 1.25, arcRate = 6, arc = rgb(170, 215, 255)},
	ssg  = {hue = 6, spread = 0.8, sat = 0.95, hair = rgb(200, 24, 34), size = 0.95, arcRate = 0, arc = rgb(255, 190, 170)},
	ssb  = {hue = 205, spread = -0.8, sat = 0.95, hair = rgb(48, 150, 255), size = 1.12, arcRate = 5, arc = rgb(215, 245, 255)},
	ui   = {hue = 226, spread = 0.2, sat = 0.2, matte = true, hair = rgb(222, 224, 234), size = 1.05, arcRate = 4, arc = rgb(235, 240, 255)},
}

FORMS.kaioken = {hue = 2, spread = 0.55, sat = 1, hair = rgb(196, 18, 30), size = 1.05, arcRate = 5, arc = rgb(255, 170, 150),
	main = CFG.CRIMSON or rgb(255, 35, 45)}

local function shifter(f)
	if not f.hue then return function(c) return c end end
	return function(c)
		local h, s, v = c:ToHSV()
		if s < 0.06 or h < 0.02 or h > 0.2 then return c end
		return Color3.fromHSV((f.hue / 360 + (h - 0.125) * f.spread) % 1, math.clamp(s * f.sat, 0, 1), v)
	end
end
for id, f in pairs(FORMS) do
	f.id, f.shift = id, shifter(f)
	f.main = f.main or Skills.formInfo(id, CFG).color
end

function Palette.Of(char)
	if char and char:GetAttribute("Kaioken") then return FORMS.kaioken end
	return FORMS[char and char:GetAttribute("Form") or "ssj"] or FORMS.ssj
end

function Palette.Scoped()
	local cur = FORMS.ssj
	local tinted = setmetatable({fromRGB = function(r, g, b) return cur.shift(rgb(r, g, b)) end}, {__index = Color3})
	return tinted, function(char) cur = Palette.Of(char) return cur end
end

return Palette
