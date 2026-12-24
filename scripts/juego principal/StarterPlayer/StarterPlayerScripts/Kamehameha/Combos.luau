--[[
====================================================
Kamehameha / Combos.lua  (ModuleScript)
====================================================
Reconoce combinaciones al pulsar una ranura y dice qué VARIANTE toca
(definidas en SkillsConfig.variants). No ejecuta nada: Main pregunta con
Combos.check(ranura, idHabilidad) y, si devuelve una variante, la pide al
servidor en vez de la técnica normal. Así una pulsación nunca lanza dos cosas.

  modifier  : modificador pulsado + ranura
  sequence  : usar `after` y, dentro de SEQUENCE_WINDOW, la ranura de `base`
  double    : dos toques a la misma ranura dentro de COMBO_WINDOW

Prioridad: modificador > secuencia > doble pulsación > técnica normal.
Las secuencias a medias se limpian con Combos.reset() (morir, abrir el menú).
El servidor vuelve a comprobar todo (equipada, maestría, ki, cooldown, secuencia).
]]

local Skills   = require(game:GetService("ReplicatedStorage"):WaitForChild("SkillsConfig"))
local Controls = require(script.Parent.Controls)

local Combos = {}

local env = {isUnlocked = function() return false end, cooldownLeft = function() return 0 end}
local lastSlot, lastSlotT = nil, 0
local lastPress = {} -- [idHabilidad] = cuándo se pulsó por última vez

-- env.isUnlocked(idVariante) -> bool ; env.cooldownLeft(id) -> segundos
function Combos.Init(e) env = e end

function Combos.reset()
	lastSlot, lastSlotT = nil, 0
	table.clear(lastPress)
end

-- Variantes de una técnica, en orden de prioridad
local PRIORITY = {modifier = 1, sequence = 2, double = 3}
local byBase = {}
for _, vid in ipairs(Skills.variantOrder) do
	local v = Skills.variants[vid]
	byBase[v.base] = byBase[v.base] or {}
	table.insert(byBase[v.base], vid)
end
for _, list in pairs(byBase) do
	table.sort(list, function(a, b) return PRIORITY[Skills.variants[a].trigger] < PRIORITY[Skills.variants[b].trigger] end)
end

function Combos.check(slot, id)
	local now = os.clock()
	local found
	if Controls.combosEnabled then
		for _, vid in ipairs(byBase[id] or {}) do
			local v = Skills.variants[vid]
			if env.isUnlocked(vid) and env.cooldownLeft(vid) <= 0 then
				if v.trigger == "modifier" then
					if Controls.modifierDown() then found = vid end
				elseif v.trigger == "sequence" then
					if lastPress[v.after] and now - lastPress[v.after] <= Skills.SEQUENCE_WINDOW then found = vid end
				elseif v.trigger == "double" then
					if lastSlot == slot and now - lastSlotT <= Skills.COMBO_WINDOW then found = vid end
				end
			end
			if found then break end
		end
	end
	if Controls.touchModifier() then Controls.setTouchModifier(false) end -- el botón COMBO vale para una sola técnica
	if found then
		-- la combinación se consume: un tercer toque no la repite ni encadena otra
		lastSlot, lastSlotT = nil, 0
		lastPress[Skills.variants[found].after or ""] = nil
		return found
	end
	lastSlot, lastSlotT = slot, now
	lastPress[id] = now
	return nil
end

return Combos
