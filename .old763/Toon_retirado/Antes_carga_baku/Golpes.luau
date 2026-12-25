-- Golpes.lua: combo cuerpo a cuerpo animado en Blender (cuerpo R6). Poses.lua lo lee; el golpe conecta en el cuadro 6 (0,1 s).
-- Cada fila: cuadro (a 60/s) | cadera pos x100, giro x100 | cuello giro | brazo der: empuje, giro | brazo izq: empuje, giro | pierna der | pierna izq
local Golpes = {}
local CLIPS = {
	{ -- 1 directo de derecha
		{0,7,-10,-2,-2,-39,-3,3,32,3,-5,76,8,-16,0,78,-8,-40,1,0,19,8,0,-12},
		{2,6,-7,14,0,-45,-3,1,37,3,-6,69,7,5,0,66,-7,-49,6,0,17,4,0,-14},
		{4,2,-35,-52,-9,-7,-1,9,6,1,0,93,9,-10,0,66,-7,69,-21,0,10,36,0,-7},
		{6,-23,-55,-88,-11,42,8,11,-34,-7,11,56,6,54,-3,-19,2,-93,-20,0,-24,40,0,22},
		{8,-30,-49,-99,-12,50,11,13,-41,-9,13,42,4,63,-3,9,-1,-87,-15,0,-31,38,0,23},
		{12,-20,-50,-83,-9,43,7,10,-35,-6,8,58,6,53,-3,3,0,-86,-21,0,-25,37,0,21},
		{16,-15,-47,-65,-7,39,5,8,-32,-4,3,67,7,67,-3,4,0,-83,-24,0,-19,36,0,19},
		{20,-5,-27,-42,-7,10,2,7,-8,-1,1,80,8,-45,-2,-95,10,19,-20,0,0,33,0,2},
		{24,6,-13,-16,-6,-23,-1,6,19,1,0,55,6,-63,0,90,-9,12,-5,0,14,20,0,-11},
		{28,6,-12,-10,-5,-28,-2,6,23,1,0,52,5,-64,0,89,-9,-6,-3,0,16,17,0,-13},
		{33,5,-13,-9,-5,-24,-1,5,19,1,0,55,6,-62,0,88,-9,4,-6,0,15,18,0,-12},
	},
	{ -- 2 gancho de izquierda
		{0,-15,-47,-65,-7,39,5,8,-32,-4,3,67,7,67,-3,4,0,-83,-24,0,-19,36,0,19},
		{2,-15,-54,-53,-5,46,6,5,-37,-6,0,36,4,85,-6,65,-6,-59,-25,0,-25,34,0,23},
		{4,-6,-16,-91,-8,9,3,9,-7,-2,3,-12,-1,-94,-3,31,-3,-77,-29,0,0,29,0,-1},
		{6,18,-8,-96,-6,-41,-7,7,33,6,0,63,6,-76,11,66,-7,-44,-4,0,35,7,0,-4},
		{8,25,-13,-92,-4,-55,-9,6,45,9,-3,78,8,44,13,72,-7,-34,9,0,41,-1,0,0},
		{12,20,-7,-74,-3,-51,-7,4,41,6,0,52,5,60,7,73,-7,-34,5,0,36,1,0,1},
		{16,17,-5,-61,-3,-48,-5,4,40,5,0,54,5,56,3,30,-3,-85,4,0,33,3,0,-4},
		{20,13,-7,-37,-4,-42,-3,5,34,3,0,81,8,-24,1,80,-8,-46,1,0,26,8,0,-10},
		{24,8,-10,-14,-6,-33,-2,6,27,2,0,51,5,-65,0,88,-9,-18,-1,0,18,14,0,-13},
		{28,6,-12,-10,-6,-26,-2,6,21,1,0,53,5,-64,0,89,-9,-2,-4,0,15,18,0,-12},
		{33,5,-13,-9,-5,-24,-1,5,19,1,0,55,6,-62,0,88,-9,4,-6,0,15,18,0,-12},
	},
	{ -- 3 patada circular de derecha
		{0,17,-5,-61,-3,-48,-5,4,40,5,0,54,5,56,3,30,-3,-85,4,0,33,3,0,-4},
		{2,-3,-10,-38,4,-50,-6,-3,41,6,0,72,7,-35,3,53,-5,-53,12,0,48,1,0,0},
		{4,-49,6,-31,7,-1,12,-7,1,-12,0,-23,-2,33,3,55,-5,55,-1,0,60,-4,0,-5},
		{6,-32,5,-1,20,44,11,-18,-35,-13,0,-57,-6,-34,3,43,-4,60,38,0,65,-12,0,-9},
		{8,-14,6,-8,20,63,6,-19,-51,-8,0,-35,-3,-60,3,49,-5,54,35,0,68,-10,0,-9},
		{12,-24,-4,-37,0,63,6,1,-52,-6,0,-42,-4,-43,0,57,-6,9,15,0,42,12,0,-15},
		{16,-26,-28,-70,-18,47,2,19,-38,0,0,-82,-8,6,0,16,-2,-13,3,0,24,16,0,-16},
		{20,-2,-16,-55,-16,16,-2,16,-12,3,0,70,7,-65,0,-7,1,9,3,0,13,9,0,-4},
		{24,9,-10,-26,-11,-16,-3,11,13,3,0,54,5,-66,0,76,-8,40,-1,0,14,19,0,-6},
		{28,7,-13,-12,-7,-26,-2,7,21,2,0,52,5,-65,0,89,-9,0,-3,0,15,19,0,-12},
		{33,5,-13,-9,-5,-24,-1,5,19,1,0,55,6,-62,0,88,-9,4,-6,0,15,18,0,-12},
	},
	{ -- 4 gancho hacia arriba con la izquierda
		{0,-26,-28,-70,-18,47,2,19,-38,0,0,-82,-8,6,0,16,-2,-13,3,0,24,16,0,-16},
		{2,-38,-55,-78,-26,50,5,26,-41,-2,0,-79,-8,-6,0,28,-3,-1,3,0,33,25,0,-22},
		{4,3,-5,-82,-11,8,-2,11,-7,3,0,-59,-6,-59,0,49,-5,18,18,0,18,-16,0,-8},
		{6,-24,26,-63,7,-35,10,7,26,-14,0,10,1,19,10,85,-8,45,-19,0,10,-29,0,2},
		{9,-34,35,-70,9,-47,15,9,35,-22,0,14,1,15,13,51,-5,81,-18,0,14,-36,0,-1},
		{12,-20,55,-55,3,-52,10,5,41,-14,0,29,3,18,6,55,-5,80,-7,0,15,-19,0,-6},
		{16,4,-3,-34,-5,-57,1,5,47,-1,-3,63,6,40,0,8,-1,100,10,0,23,-3,0,-13},
		{20,10,-7,-19,-6,-49,-2,7,40,1,-2,86,9,0,0,72,-7,-67,8,0,22,6,0,-15},
		{24,9,-11,-14,-7,-33,-2,8,27,2,-1,52,5,-67,0,90,-9,-16,1,0,18,16,0,-14},
		{28,7,-13,-13,-7,-25,-2,8,20,2,0,52,5,-66,0,90,-9,1,-3,0,15,20,0,-12},
		{33,5,-13,-9,-5,-24,-1,5,19,1,0,55,6,-62,0,88,-9,4,-6,0,15,18,0,-12},
	},
	{ -- 5 remate de derecha
		{0,4,-3,-34,-5,-57,1,5,47,-1,-3,63,6,40,0,8,-1,100,10,0,23,-3,0,-13},
		{2,-4,-12,2,-2,-67,4,1,55,-5,-7,69,7,27,0,-14,1,-92,16,0,16,-13,0,-21},
		{4,8,-24,-93,-12,-17,-2,12,14,2,-3,-4,0,96,0,-61,6,66,-13,0,17,31,0,-12},
		{6,-39,-80,-143,-16,51,14,17,-42,-12,13,34,3,65,-6,-34,3,-77,-15,0,-36,45,0,32},
		{8,-48,-80,-156,-16,61,19,18,-50,-17,17,13,1,66,-6,-18,2,-86,-7,0,-45,41,0,35},
		{12,-41,-84,-147,-15,55,15,17,-45,-13,13,25,3,67,-6,-26,3,-83,-14,0,-40,42,0,35},
		{18,-42,-85,-147,-15,56,16,17,-46,-14,13,22,2,68,-6,-26,3,-82,-13,0,-41,43,0,36},
		{24,-29,-66,-128,-15,40,9,16,-32,-8,7,59,6,54,-3,-62,6,-54,-20,0,-25,46,0,23},
		{30,-3,-31,-71,-10,7,1,10,-6,-1,0,52,5,-66,0,-5,1,89,-20,0,2,37,0,1},
		{36,4,-16,-24,-6,-17,-1,6,13,1,0,57,6,-60,0,82,-8,24,-10,0,13,23,0,-9},
		{42,5,-13,-9,-5,-24,-1,5,19,1,0,55,6,-62,0,88,-9,4,-6,0,15,18,0,-12},
	},
	{ -- 6 vuelo: flotar (bucle)
		{0,-1,0,-7,-4,8,0,6,-4,0,0,1,0,26,0,26,-1,-20,32,0,10,-9,0,-5},
		{10,-1,4,-6,-4,7,1,6,-4,0,0,1,0,25,0,25,-1,-21,30,0,9,-9,0,-5},
		{20,0,12,-4,-2,7,1,5,-3,-1,0,0,0,25,0,22,-1,-23,26,0,8,-9,0,-6},
		{30,1,16,-3,-2,6,1,5,-3,-1,0,0,0,26,0,21,-1,-25,24,0,7,-9,0,-6},
		{40,0,15,-2,-2,7,1,5,-3,-1,0,1,0,27,0,24,-1,-25,26,0,7,-9,0,-6},
		{50,0,11,-2,-3,8,1,4,-3,-1,0,2,0,29,0,28,-1,-25,30,0,9,-11,0,-6},
		{60,-1,5,-3,-3,9,0,4,-3,0,0,3,0,31,0,31,-2,-24,34,0,11,-12,0,-5},
		{70,-2,-3,-5,-5,9,0,5,-4,0,0,3,0,32,0,33,-2,-22,37,0,13,-12,0,-5},
		{80,-3,-10,-9,-6,9,-1,6,-4,1,0,3,0,29,0,33,-2,-18,39,0,14,-12,0,-4},
		{90,-3,-13,-10,-6,9,-1,6,-4,1,0,4,0,28,0,32,-2,-17,40,0,15,-12,0,-4},
		{100,-2,-9,-9,-6,9,-1,6,-4,1,0,3,0,27,0,30,-2,-17,38,0,14,-12,0,-4},
		{110,-1,-3,-8,-5,8,0,5,-3,1,0,2,0,26,0,27,-1,-19,34,0,12,-12,0,-4},
		{120,-1,0,-7,-4,8,0,6,-4,0,0,1,0,26,0,26,-1,-20,32,0,10,-9,0,-5},
	},
	{ -- 7 vuelo: arrancar
		{0,-1,0,-7,-4,8,0,6,-4,0,0,1,0,26,0,26,-1,-20,32,0,10,-9,0,-5},
		{3,-4,-17,-14,-14,8,1,18,-5,-1,0,32,2,19,0,55,-3,-3,49,0,13,24,0,-4},
		{6,-10,-49,-20,-29,10,3,34,-8,-2,0,81,4,-10,0,70,-3,52,71,0,22,67,0,2},
		{9,-12,-59,-17,-32,12,4,39,-9,-3,0,87,4,-14,0,60,-3,68,75,0,27,74,0,6},
		{11,-9,-40,-25,-28,8,3,39,-7,-2,0,76,4,12,0,81,-4,36,67,0,17,62,0,-1},
		{13,-3,-1,-40,-19,1,1,36,-1,-1,0,18,1,40,0,31,-2,-51,34,0,5,26,0,-6},
		{15,1,28,-50,-12,-4,0,35,3,-1,0,-7,0,44,0,-20,1,-44,2,0,4,-6,0,-2},
		{17,2,33,-53,-11,-5,-1,38,4,-1,0,-23,-1,39,0,-35,2,-34,-11,0,5,-18,0,0},
		{20,3,24,-67,-20,-4,-1,49,3,-1,0,-29,-1,26,0,-35,2,-19,-15,0,5,-21,0,1},
		{23,2,10,-72,-27,-3,-1,55,2,0,0,-26,-1,17,0,-28,1,-13,-15,0,4,-20,0,0},
		{27,1,-4,-46,-22,0,0,49,0,0,0,-24,-1,15,0,-23,1,-15,-10,0,2,-17,0,-2},
		{31,-1,-10,-24,-18,1,0,43,-1,0,0,-21,-1,17,0,-19,1,-18,-3,0,1,-12,0,-3},
		{35,0,-10,-28,-19,1,0,44,0,0,0,-21,-1,17,0,-21,1,-18,-3,0,1,-13,0,-3},
		{40,0,-7,-33,-21,0,0,47,0,0,0,-23,-1,18,0,-23,1,-18,-4,0,1,-14,0,-3},
	},
	{ -- 8 vuelo: rapido (bucle)
		{0,0,-7,-33,-21,0,0,47,0,0,0,-23,-1,18,0,-23,1,-18,-4,0,1,-14,0,-3},
		{5,-1,-4,-34,-21,1,2,48,-2,-1,0,-24,-1,16,0,-21,1,-19,-6,0,-1,-11,0,-5},
		{10,-3,-4,-34,-22,3,3,48,-3,-2,0,-25,-1,15,0,-19,1,-20,-7,0,-4,-8,0,-7},
		{15,-2,-4,-33,-21,2,2,47,-2,-2,0,-25,-1,15,0,-21,1,-20,-10,0,-2,-6,0,-6},
		{20,0,-7,-32,-20,0,0,45,0,0,0,-24,-1,17,0,-24,1,-18,-13,0,2,-7,0,-3},
		{25,2,-10,-33,-21,-2,-2,47,2,2,0,-22,-1,20,0,-26,1,-16,-11,0,5,-7,0,1},
		{30,3,-12,-34,-22,-3,-3,48,3,2,0,-20,-1,21,0,-26,1,-15,-8,0,6,-9,0,2},
		{35,1,-9,-34,-21,-1,-2,48,2,1,0,-22,-1,19,0,-24,1,-16,-5,0,4,-12,0,0},
		{40,0,-7,-33,-21,0,0,47,0,0,0,-23,-1,18,0,-23,1,-18,-4,0,1,-14,0,-3},
	},
	{ -- 9 vuelo: frenar
		{0,0,-7,-33,-21,0,0,47,0,0,0,-23,-1,18,0,-23,1,-18,-4,0,1,-14,0,-3},
		{3,0,-1,-10,-9,0,0,27,0,0,0,-26,-1,24,0,-26,1,-24,-13,0,2,-23,0,-3},
		{5,0,0,16,3,0,0,3,0,0,0,-19,-1,36,0,-20,1,-35,-17,0,3,-26,0,-3},
		{8,1,-2,41,15,1,0,-20,-1,0,0,23,1,39,0,19,-1,-39,7,0,5,-6,0,-3},
		{11,2,0,48,17,3,-1,-28,-3,0,0,35,2,33,0,36,-2,-29,23,0,8,9,0,-2},
		{14,2,3,44,16,5,-1,-25,-4,0,0,31,2,35,0,37,-2,-27,24,0,9,7,0,-1},
		{18,2,6,28,10,7,-1,-14,-5,0,0,22,1,36,0,37,-2,-24,28,0,10,3,0,-1},
		{22,0,3,3,0,8,0,1,-5,0,0,8,0,32,0,32,-2,-22,30,0,11,-5,0,-3},
		{27,-2,-5,-16,-8,9,1,11,-4,0,0,-2,0,23,0,23,-1,-20,27,0,10,-12,0,-6},
		{32,-2,-3,-12,-6,8,1,9,-4,0,0,-1,0,24,0,24,-1,-20,29,0,10,-10,0,-5},
		{38,-1,0,-7,-4,8,0,6,-4,0,0,1,0,26,0,26,-1,-20,32,0,10,-9,0,-5},
	},
	{ -- 10 salto parado (avanza con la velocidad vertical, no con el tiempo)
		{0,0,-36,-31,-19,0,0,31,0,0,0,-31,-2,18,0,-29,1,-18,41,0,3,-3,0,-3},
		{2,0,-10,-11,-7,0,0,18,0,0,0,-12,-1,54,0,0,0,-47,12,0,2,-10,0,-2},
		{4,0,12,9,5,0,0,3,0,0,0,68,3,41,0,61,-3,-36,-14,0,1,-19,0,-1},
		{6,0,10,5,3,1,0,4,-1,0,0,66,3,53,0,62,-3,-44,-2,0,2,-17,0,-2},
		{8,0,7,-1,-1,3,0,6,-2,0,0,43,2,76,0,56,-3,-56,24,0,4,-14,0,-3},
		{10,-1,3,-7,-4,4,0,9,-3,0,0,14,1,86,0,46,-2,-65,35,0,6,-14,0,-4},
		{12,-1,1,-10,-6,5,0,9,-4,0,0,1,0,80,0,39,-2,-65,39,0,8,-18,0,-5},
		{14,-1,-1,-12,-7,5,0,8,-4,0,0,-2,0,72,0,33,-2,-62,41,0,8,-21,0,-6},
		{16,-1,-1,-13,-8,5,0,7,-4,0,0,-7,0,70,0,28,-1,-64,42,0,8,-20,0,-6},
		{18,-1,-1,-15,-9,4,0,6,-4,0,0,-12,-1,71,0,20,-1,-71,40,0,7,-19,0,-6},
		{20,-1,-1,-15,-9,3,0,4,-3,0,0,-17,-1,73,0,9,0,-78,36,0,6,-16,0,-5},
		{22,-1,-2,-16,-10,3,0,3,-2,0,0,-19,-1,75,0,0,0,-82,31,0,5,-13,0,-5},
		{24,-1,-1,-14,-9,2,0,0,-2,0,0,-16,-1,78,0,-3,0,-84,26,0,5,-11,0,-5},
		{26,-1,-1,-11,-7,2,0,-3,-1,0,0,-9,0,81,0,-1,0,-84,21,0,4,-9,0,-4},
		{28,0,0,-9,-5,1,0,-5,-1,0,0,0,0,83,0,2,0,-85,18,0,4,-8,0,-4},
		{30,0,0,-7,-4,0,0,-6,0,0,0,7,0,84,0,1,0,-85,16,0,4,-9,0,-4},
	},
	{ -- 11 salto corriendo
		{0,4,-23,-22,-14,-9,-1,21,7,0,0,-22,-1,19,0,41,-2,-30,49,0,-3,-16,0,4},
		{2,2,-6,-15,-9,-8,-1,15,6,0,0,-31,-2,22,0,57,-3,-37,52,0,-4,-21,0,3},
		{4,1,10,-7,-4,-6,0,10,5,0,0,-39,-2,30,0,69,-3,-38,53,0,-3,-27,0,2},
		{6,1,8,-9,-5,-5,0,11,4,0,0,-42,-2,36,0,67,-3,-43,56,0,-3,-30,0,2},
		{8,1,5,-12,-8,-5,0,13,4,0,0,-40,-2,39,0,61,-3,-53,59,0,-2,-32,0,1},
		{10,1,2,-16,-10,-4,0,15,3,0,0,-39,-2,42,0,52,-3,-63,61,0,-1,-33,0,1},
		{12,1,-1,-18,-11,-2,0,15,2,0,0,-37,-2,46,0,42,-2,-68,61,0,0,-33,0,-1},
		{14,0,-2,-20,-12,-1,0,15,1,0,0,-36,-2,50,0,33,-2,-71,59,0,2,-32,0,-2},
		{16,0,-2,-20,-12,1,0,13,-1,0,0,-34,-2,55,0,22,-1,-74,56,0,4,-31,0,-3},
		{18,-1,-2,-20,-12,2,0,11,-1,0,0,-30,-2,60,0,8,0,-75,53,0,5,-29,0,-4},
		{20,-1,-2,-19,-12,3,0,9,-2,0,0,-26,-1,65,0,-5,0,-75,48,0,5,-26,0,-5},
		{22,-1,-2,-18,-11,3,0,8,-3,0,0,-20,-1,68,0,-15,1,-73,44,0,5,-23,0,-5},
		{24,-1,-2,-18,-11,4,0,8,-3,0,0,-12,-1,69,0,-20,1,-70,41,0,5,-21,0,-5},
		{26,-2,-2,-17,-11,5,1,8,-4,-1,0,-3,0,67,0,-22,1,-66,37,0,5,-19,0,-5},
		{28,-2,-2,-17,-11,5,1,9,-4,-1,0,4,0,63,0,-23,1,-64,35,0,5,-18,0,-5},
		{30,-2,-2,-17,-10,5,1,9,-4,-1,0,7,0,60,0,-23,1,-62,34,0,5,-17,0,-5},
	},
	{ -- 12 caida larga (bucle)
		{0,0,-2,-20,-12,0,0,7,0,0,0,-34,-2,72,0,-32,2,-75,32,0,6,-14,0,-5},
		{6,-3,-2,-18,-11,1,1,6,-1,-1,0,-32,-2,76,0,-32,2,-73,24,0,6,-10,0,-8},
		{12,-5,-2,-17,-10,3,3,5,-2,-3,0,-21,-1,80,0,-33,2,-71,19,0,5,-5,0,-9},
		{18,-4,-2,-19,-12,2,2,7,-2,-2,0,-13,-1,81,0,-21,1,-76,27,0,5,-2,0,-9},
		{24,0,-3,-21,-13,0,0,8,0,0,0,-5,0,80,0,-11,1,-79,37,0,6,0,0,-7},
		{30,4,-2,-20,-12,-2,-2,7,2,2,0,-17,-1,77,0,-17,1,-80,40,0,6,-10,0,-3},
		{36,5,-2,-18,-11,-3,-3,6,2,3,0,-31,-2,71,0,-21,1,-81,39,0,6,-19,0,-1},
		{42,3,-2,-19,-12,-1,-1,7,1,1,0,-35,-2,70,0,-28,1,-78,38,0,6,-18,0,-3},
		{48,0,-2,-20,-12,0,0,7,0,0,0,-34,-2,72,0,-32,2,-75,32,0,6,-14,0,-5},
	},
	{ -- 13 aterrizar
		{0,0,0,-9,-5,0,0,-2,0,0,0,7,0,78,0,0,0,-80,17,0,4,-7,0,-4},
		{2,-1,-25,-21,-13,1,0,13,-1,0,0,4,0,70,0,0,0,-73,36,0,6,-9,0,-6},
		{4,-3,-62,-40,-25,3,1,37,-3,0,0,1,0,55,0,4,0,-59,58,0,12,-9,0,-10},
		{6,-4,-74,-46,-29,4,1,46,-3,0,0,-5,0,30,0,-2,0,-32,63,0,13,-8,0,-11},
		{8,-4,-72,-45,-29,4,1,46,-3,0,0,-12,-1,19,0,-8,0,-23,63,0,13,-8,0,-11},
		{10,-3,-57,-38,-24,4,1,40,-3,0,0,-14,-1,17,0,-10,0,-20,55,0,11,-8,0,-9},
		{12,-2,-37,-27,-17,3,1,29,-2,0,0,-15,-1,17,0,-11,1,-19,43,0,8,-9,0,-7},
		{14,-1,-20,-15,-9,2,0,17,-2,0,0,-14,-1,17,0,-12,1,-19,30,0,5,-10,0,-5},
		{16,0,-8,-5,-3,1,0,6,-1,0,0,-8,0,19,0,-7,0,-19,18,0,3,-12,0,-4},
		{18,0,-2,2,1,0,0,-2,0,0,0,1,0,19,0,0,0,-18,10,0,2,-12,0,-2},
		{20,0,0,4,3,0,0,-5,0,0,0,6,0,18,0,3,0,-17,5,0,1,-11,0,-1},
		{22,0,0,4,2,0,0,-5,0,0,0,5,0,17,0,3,0,-16,3,0,1,-8,0,-1},
		{24,0,0,3,2,0,0,-4,0,0,0,4,0,16,0,3,0,-15,1,0,0,-6,0,0},
		{26,0,0,2,1,0,0,-3,0,0,0,3,0,14,0,2,0,-14,0,0,0,-4,0,0},
		{28,0,0,1,1,0,0,-1,0,0,0,2,0,13,0,1,0,-12,-1,0,0,-2,0,0},
		{30,0,0,0,0,0,0,0,0,0,0,0,0,12,0,0,0,-12,-1,0,0,-1,0,0},
		{32,0,0,0,0,0,0,0,0,0,0,0,0,11,0,0,0,-11,-1,0,0,-1,0,0},
	},
}
Golpes._CLIPS = CLIPS

local function giro(f, i)
	local x, y, z = f[i] / 100, f[i + 1] / 100, f[i + 2] / 100
	return CFrame.new(0, 0, 0, x, y, z, math.sqrt(math.max(0, 1 - x * x - y * y - z * z)))
end
local BR, BL = Vector3.new(0.15, -1.5, 0).Unit, Vector3.new(-0.15, -1.5, 0).Unit
-- Los miembros giran desde su propio centro y no desde la esquina de la articulación R6: así no se separan del cuerpo
local CENTRO = {rShoulder = 0.7, lShoulder = 0.7, rHip = 1, lHip = 1}
local listos = {}
for i, clip in CLIPS do
	local out = {}
	for k, f in clip do
		local r, l = giro(f, 12), giro(f, 16)
		out[k] = {t = f[1] / 60, pose = {
			rootJoint = CFrame.new(f[2] / 100, f[3] / 100, f[4] / 100) * giro(f, 5),
			neck = giro(f, 8),
			rShoulder = r + r * BR * (f[11] / 100), -- el hombro acompaña al puño
			lShoulder = l + l * BL * (f[15] / 100),
			rHip = giro(f, 19), lHip = giro(f, 22),
		}}
	end
	listos[i] = out
end

-- El cuerpo con malla (CuerpoRightArm / CuerpoLeftArm) trae el brazo inclinado hacia fuera y la manga nace junto al torso.
-- MEDIDO en la malla: manga a (1.15, 0.6) del centro de la pieza y mano a (0.1, -1.32). Aquí se endereza y gira desde la manga.
local MALLA = {rShoulder = {"CuerpoRightArm", 1, BR}, lShoulder = {"CuerpoLeftArm", -1, BL}}
for _, e in MALLA do
	local u = Vector3.new(1.25 * e[2], -1.92, 0).Unit
	e[4] = CFrame.Angles(0, 0, math.atan2(e[3].Y, e[3].X) - math.atan2(u.Y, u.X))
end

function Golpes.dur(i) local c = listos[i]; return c[#c].t end

-- Articulación n del clip i en el instante t, sin pasar aún a los ejes del Motor6D
local function cruda(i, t, n)
	local c = listos[i]
	local k = 1
	while k < #c - 1 and t >= c[k + 1].t do k += 1 end
	local a, b = c[k], c[k + 1]
	return a.pose[n]:Lerp(b.pose[n], math.clamp((t - a.t) / (b.t - a.t), 0, 1))
end

-- Pasa una pose cruda a los ejes de cada Motor6D de m
local function ejes(raw, m)
	local alto = m.rHip and math.abs(m.rHip.C0.Y) or 1 -- cuerpos más altos o bajos
	local out = {}
	for n, cf in raw do
		local j = m[n]
		if not j then continue end
		if alto ~= 1 then cf = cf.Rotation + cf.Position * alto end
		local c = CENTRO[n]
		if c then
			local d = Vector3.new(-j.C1.X * c, 0, 0)
			local e = MALLA[n]
			if e and j.Part1 and j.Part1.Parent and j.Part1.Parent:FindFirstChild(e[1]) then
				d = Vector3.new(-j.C1.X - 1.15 * e[2], 0.6 - j.C1.Y, 0)
				cf *= e[4]
			end
			cf = cf + d - cf:VectorToWorldSpace(d)
		end
		local R = j.C0.Rotation
		out[n] = R:Inverse() * cf * R
	end
	return out
end

-- Pose del golpe i en el instante t, ya en los ejes de cada Motor6D de m
function Golpes.pose(i, t, m)
	local raw = {}
	for n in m do raw[n] = cruda(i, t, n) end
	return ejes(raw, m)
end

local function hacia(a, b, vel, dt) return a + (b - a) * (1 - math.exp(-vel * dt)) end
local ID = CFrame.identity
local PARTES = {"rootJoint", "neck", "rShoulder", "lShoulder", "rHip", "lHip"}

-- ───────── Vuelo ─────────
-- Mezcla flotar y volar rápido según lo inclinado que vaya el cuerpo, con arranque y frenada animados.
-- Encima: inercia (brazos y piernas llegan tarde y se pasan un poco), el cuerpo apunta a donde sube o baja y se ladea al girar.
local EJE = Vector3.new(0, math.sin(math.rad(50)), -math.cos(math.rad(50))) -- hacia dónde se avanza, visto desde el cuerpo inclinado
-- cada parte lleva su propio compás al flotar: si todas van a la vez parece un muñeco
local COMPAS = {rootJoint = {1, 0}, neck = {0.9, 0.25}, rShoulder = {0.83, 0.5}, lShoulder = {0.71, 1.3}, rHip = {0.77, 0.9}, lHip = {0.9, 1.6}}
function Golpes.vuelo(v, root, now, m)
	local dt = math.clamp(now - (v.ult or now), 0, 0.1)
	v.ult = now
	v.sem = v.sem or math.random() * 100
	local look = root.CFrame.LookVector
	local inc = math.clamp(-look.Y / 0.64, 0, 1)
	v.s = hacia(v.s or inc, inc, 8, dt)
	-- arranque
	if v.s < 0.12 and inc < 0.12 then v.listo = true end
	if v.listo and inc > 0.2 then v.listo, v.arr, v.fre = false, now, nil end
	local el = v.arr and now - v.arr or math.huge
	v.k = hacia(v.k or 0, el < Golpes.dur(7) and not (inc < 0.1 and el > 0.15) and 1 or 0, 18, dt)
	-- frenada
	if not v.fre and v.s > 0.55 and inc < v.s - 0.25 then v.fre = now end
	local ef = v.fre and now - v.fre or math.huge
	if ef > Golpes.dur(9) or (ef > 0.1 and inc > 0.6) then v.fre = nil end
	if v.fre then v.efre = ef end
	v.kf = hacia(v.kf or 0, v.fre and 1 or 0, v.fre and 22 or 9, dt)

	local rumbo = math.atan2(-look.X, -look.Z)
	local giroV = dt > 0 and ((rumbo - (v.rumbo or rumbo) + math.pi) % (2 * math.pi) - math.pi) / dt or 0
	v.rumbo = rumbo
	v.lado = hacia(v.lado or 0, math.clamp(giroV * 0.16, -0.5, 0.5) * v.s, 6, dt)

	-- inercia: x = de lado, y = arriba, z = adelante; muelle que se pasa un poco y vuelve
	local vel = root.AssemblyLinearVelocity
	v.vs = (v.vs or vel):Lerp(vel, 1 - math.exp(-5 * dt))
	local dif = (vel - v.vs) / 45
	local fr = Vector3.new(-math.sin(rumbo), 0, -math.cos(rumbo))
	local d = Vector3.new(dif:Dot(Vector3.new(-fr.Z, 0, fr.X)), dif.Y, dif:Dot(fr))
	if d.Magnitude > 1 then d = d.Unit end
	v.x, v.xv = v.x or Vector3.zero, v.xv or Vector3.zero
	for _ = 1, 4 do
		local h = dt / 4
		v.xv += ((d - v.x) * 110 - v.xv * 9) * h
		v.x += v.xv * h
	end
	local lx, ly, lz = v.x.X, v.x.Y, v.x.Z
	-- subir y bajar en picado
	local plano = Vector3.new(vel.X, 0, vel.Z).Magnitude
	v.sube = hacia(v.sube or 0, vel.Magnitude > 8 and math.clamp(math.atan2(vel.Y, math.max(plano, 1)), -0.9, 0.9) * v.s or 0, 6, dt)

	local raw = {}
	for _, n in PARTES do
		local c = COMPAS[n]
		local a = cruda(6, (now * c[1] + c[2] + v.sem) % Golpes.dur(6), n)
		local cf = a:Lerp(cruda(8, (now * (0.85 + 0.15 * c[1]) + c[2]) % Golpes.dur(8), n), v.s)
		if v.kf > 0.01 then cf = cf:Lerp(cruda(9, v.efre or 0, n), v.kf) end
		if v.k > 0.01 then cf = cf:Lerp(cruda(7, math.min(el, Golpes.dur(7)), n), v.k) end
		raw[n] = cf
	end
	local r1, r2 = math.noise(now * 0.4, v.sem, 0) * 0.07, math.noise(now * 0.33, 0, v.sem) * 0.09
	raw.rootJoint = CFrame.fromAxisAngle(EJE, -v.lado) * CFrame.Angles(0.8 * v.sube - 0.12 * lz + r1 * 0.6, 0, -0.2 * lx) * raw.rootJoint.Rotation + raw.rootJoint.Position
	raw.neck = CFrame.Angles(0.12 * lz + r1, 0.6 * v.lado + r2, 0) * raw.neck
	raw.rShoulder = CFrame.Angles(-0.65 * lz, 0, -0.45 * ly - 0.2 * lx) * raw.rShoulder
	raw.lShoulder = CFrame.Angles(-0.55 * lz, 0, 0.45 * ly - 0.2 * lx) * raw.lShoulder
	raw.rHip = CFrame.Angles(-0.45 * lz - 0.35 * ly, 0, -0.35 * lx) * raw.rHip
	raw.lHip = CFrame.Angles(-0.35 * lz - 0.15 * ly, 0, -0.3 * lx) * raw.lHip
	return ejes(raw, m)
end

-- ───────── Salto, caída y aterrizaje ─────────
local ESPEJO = {rootJoint = "rootJoint", neck = "neck", rShoulder = "lShoulder", lShoulder = "rShoulder", rHip = "lHip", lHip = "rHip"}
local function espejo(cf)
	local x, y, z, a, b, c, d, e, f, g, h, i = cf:GetComponents()
	return CFrame.new(-x, y, z, a, -b, -c, -d, e, f, -g, h, i)
end
local function lados(i, t, n, girado) -- alterna la pierna que sube en cada salto
	return girado and espejo(cruda(i, t, ESPEJO[n])) or cruda(i, t, n)
end

local EST = Enum.HumanoidStateType
-- Se llama en cada cuadro: sabe si el jugador está en el aire y con qué fuerza cae
function Golpes.sentir(r, now, dt)
	local s = r.salto
	if not s then
		s = {f = 0, co = 0, caer = 0, vy = 0, yo = game:GetService("Players").LocalPlayer.Character == r.char}
		if not s.yo then
			s.params = RaycastParams.new()
			s.params.FilterDescendantsInstances = {r.char}
			s.params.RespectCanCollide = true
		end
		r.salto = s
	end
	local root, hum = r.char:FindFirstChild("HumanoidRootPart"), r.hum
	if not root then return end
	if r.char:GetAttribute("Flying") then s.aire, s.tierra, s.volaba = nil, nil, true return end
	local est = hum:GetState()
	if root.Anchored or hum.PlatformStand or hum.Sit or est == EST.Swimming or est == EST.Climbing then s.aire, s.tierra, s.volaba = nil, nil, nil return end
	local vel = root.AssemblyLinearVelocity
	local vy = vel.Y
	s.plano = Vector3.new(vel.X, 0, vel.Z).Magnitude
	local enAire
	if s.yo then
		enAire = est == EST.Freefall or est == EST.Jumping
	else -- el estado de los demás no llega a este cliente: se mira el suelo
		enAire = workspace:Raycast(root.Position, Vector3.new(0, -root.Size.Y * 1.5 - 0.5, 0), s.params) == nil or vy > 35
	end
	if enAire then
		local fuerza = math.max(hum.UseJumpPower and hum.JumpPower or math.sqrt(2 * workspace.Gravity * hum.JumpHeight), 30)
		if not s.aire or (vy > 25 and s.f > 0.6) then
			if vy > 20 then s.girado = not s.girado end
			s.aire, s.f, s.caer, s.vy, s.tierra = s.aire or now, 0, 0, 0, nil
			s.v0 = math.max(fuerza, vy)
			s.co = math.clamp(s.plano / 14, 0, 1)
		end
		s.v0 = math.max(s.v0, vy)
		s.f = math.max(s.f, math.clamp((s.v0 - vy) / (2 * s.v0), 0, 1))
		s.co = hacia(s.co, math.clamp(s.plano / 14, 0, 1), 4, dt)
		s.caer = hacia(s.caer, s.f > 0.98 and 1 or 0, 6, dt)
		s.vy = math.min(vy, s.vy)
	elseif s.aire or s.volaba then
		local golpe = -s.vy
		if s.volaba then
			s.tierra = {t0 = now, k = 0.4}
		elseif now - s.aire > 0.15 and golpe > 18 then
			s.tierra = {t0 = now, k = math.clamp((golpe + 5) / 78, 0.35, 1)}
		end
		s.aire = nil
	end
	s.volaba = nil
end

-- Pose del salto (o nil si está en el suelo tranquilo)
function Golpes.salto(r, now)
	local s = r.salto
	if not s then return end
	local raw = {}
	if s.aire then
		if now - s.aire < 0.07 and s.f > 0.3 then return end -- un bache al correr no es un salto
		local t = s.f * Golpes.dur(10)
		for _, n in PARTES do
			local cf = lados(10, t, n, s.girado):Lerp(lados(11, t, n, s.girado), s.co)
			if s.caer > 0.01 then cf = cf:Lerp(lados(12, now % Golpes.dur(12), n, s.girado), s.caer) end
			raw[n] = cf
		end
		return ejes(raw, r.m), 26
	end
	local a = s.tierra
	if not a then return end
	local el = now - a.t0
	local corre = (s.plano or 0) > 5
	if el > (corre and 0.3 or Golpes.dur(13)) then s.tierra = nil return end
	local k = corre and a.k * 0.4 or a.k
	for _, n in PARTES do
		if not (corre and (n == "rHip" or n == "lHip")) then raw[n] = ID:Lerp(lados(13, el, n, s.girado), k) end
	end
	local rj = raw.rootJoint
	if raw.rHip then -- la cadera baja justo lo que piden las piernas: los pies no se hunden ni flotan
		local bajo = math.huge
		for n, x in {rHip = 0.5, lHip = -0.5} do
			local pie = rj.Rotation * CFrame.new(x, -1, 0) * raw[n].Rotation
			for _, z in {-0.5, 0.5} do bajo = math.min(bajo, (pie * Vector3.new(0, -2, z)).Y) end
		end
		raw.rootJoint = rj.Rotation + Vector3.new(rj.X, -3 - bajo, rj.Z)
	end
	return ejes(raw, r.m), el < 0.05 and 30 or 60
end

return Golpes
