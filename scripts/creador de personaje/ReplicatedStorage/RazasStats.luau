--[[
RazasStats (ModuleScript): ventajas y desventajas de cada raza. Lo leen el servidor (daño, vida, ki, experiencia)
y el cliente (velocidad y las fichas del creador). La raza de cada jugador está en su atributo "Raza".
1 = normal; 1.1 = +10 %; 0.9 = -10 %.
]]
local R = {}
local NORMAL = {vida = 1, golpe = 1, poder = 1, defensa = 1, ki = 1, recarga = 1, velocidad = 1, xp = 1, vuelo = 1, regen = 0, zenkai = 1}
R.razas = {
	-- defensa: daño que recibe · vuelo: ki que gasta volando · regen: vida por segundo (parte de la máxima) · zenkai: daño con menos del 35 % de vida
	saiyajin  = {golpe = 1.12, zenkai = 1.15, recarga = 0.88},
	terricola = {xp = 1.2, recarga = 1.15, vida = 0.92},
	namekiano = {regen = 0.008, ki = 1.12, golpe = 0.9},
	majin     = {vida = 1.22, regen = 0.004, velocidad = 0.9, poder = 0.93},
	frio      = {poder = 1.14, velocidad = 1.1, defensa = 1.12},
	androide  = {defensa = 0.88, vuelo = 0.5, xp = 0.9},
}
for _, r in pairs(R.razas) do for k, v in pairs(NORMAL) do if r[k] == nil then r[k] = v end end end
-- textos de la ficha: {texto, bueno}
R.ficha = {
	saiyajin  = {{"+12 % daño de golpes", true}, {"+15 % daño con poca vida", true}, {"-12 % recarga de ki", false}},
	terricola = {{"+20 % experiencia", true}, {"+15 % recarga de ki", true}, {"-8 % vida", false}},
	namekiano = {{"Se cura solo con el tiempo", true}, {"+12 % ki máximo", true}, {"-10 % daño de golpes", false}},
	majin     = {{"+22 % vida", true}, {"Se cura poco a poco", true}, {"-10 % velocidad", false}, {"-7 % daño de ki", false}},
	frio      = {{"+14 % daño de ki", true}, {"+10 % velocidad", true}, {"Recibe +12 % de daño", false}},
	androide  = {{"Recibe -12 % de daño", true}, {"Volar gasta la mitad", true}, {"-10 % experiencia", false}},
}
-- barras de la ficha, de 1 a 5: fuerza, ki, aguante, velocidad
R.barras = {
	saiyajin = {5, 3, 3, 3}, terricola = {3, 4, 2, 3}, namekiano = {2, 4, 4, 3}, majin = {3, 2, 5, 2}, frio = {3, 5, 2, 4}, androide = {3, 3, 4, 3},
}
function R.de(plr) return plr and R.razas[plr:GetAttribute("Raza")] or NORMAL end
return R
