--!optimize 2
--[[
Kamehameha / Aura2D.lua  (ModuleScript)
Aura hecha con la imagen del usuario separada en sus propias llamas, destellos y rayos (recortes.js). Quieta se ve igual que
la imagen; cada llama crece, tiembla y suelta jirones hacia arriba por su cuenta. Las hojas son blancas: se tiñen con cada forma.

  local a = Aura2D.nueva(root, color, tam, padre)
  a.escala = 1.3        -- crece o encoge (suave)
  a.ritmo = 1.2         -- más rápida
  a.visible = false     -- se esconde (primer plano de la cara)
  a.pulso(2)            -- estallido
  a.apagar()

El aura NO gira con el cuerpo: lo rodea y, al moverse, cada llama se va hacia atrás desde su base.
]]
local RunService = game:GetService("RunService")
local CFG = require(script.Parent.Config)

local COLOR = {"rbxassetid://76283163486558", "rbxassetid://108206524302302"}
local LUZ = {"rbxassetid://105594563002728", "rbxassetid://102715896443268"}
local K = 0.62       -- píxeles de la hoja por píxel de la imagen
local PX = 0.0087    -- studs por píxel de la imagen
local MEDIO = 560    -- altura del centro del aura sobre los pies, en px
local LADO = 34      -- studs del lienzo
local BLANCO = Color3.new(1, 1, 1)
local sin, cos, sqrt, clamp, rad, deg, atan2, exp, max, abs = math.sin, math.cos, math.sqrt, math.clamp, math.rad, math.deg, math.atan2, math.exp, math.max, math.abs

-- {tipo, hoja, X, Y, ancho, alto, base x, base y (desde los pies), grados, borde izquierdo, borde de abajo, tamaño}
local PIEZAS = {
{"l",2,752,0,86,219,-226,-13,-69.5,-44.1,-83.6,1},{"l",2,96,0,98,271,-271,20,-52.3,-63.8,-111.5,1},{"l",1,876,516,96,329,-306,95,-40.1,-58.3,-150.9,1},
{"l",1,135,516,114,385,-336,255,-30.6,-74.7,-187.9,1},{"l",1,707,0,121,403,-366,425,-24.9,-59.9,-204.4,1},{"l",1,0,516,132,393,-376,625,-23.5,-61.4,-214.8,1},
{"l",1,279,0,162,475,-326,795,-15.7,-83.2,-257.8,1},{"l",1,252,516,129,371,-286,1035,-12.8,-77.8,-246.7,1},{"l",2,395,0,86,250,-241,1125,-4.5,-69.5,-149.1,1},
{"l",2,297,0,95,255,239,1125,4.3,-81.5,-157,1},{"l",1,643,516,114,354,289,1035,12.1,-106.6,-215.5,1},{"l",1,0,0,153,513,327,795,15.3,-163.4,-318.5,1},
{"l",1,566,0,138,432,377,625,23.1,-159.8,-237,1},{"l",1,831,0,128,400,367,425,24.9,-146.8,-209.5,1},{"l",1,384,516,140,371,337,255,30.3,-155.6,-187.7,1},
{"l",2,0,0,93,322,307,95,39.9,-92.8,-151.4,1},{"l",2,197,0,97,263,274,20,51.7,-94.3,-109.6,1},{"l",2,841,0,85,211,229,-13,69.8,-94.5,-81.9,1},
{"l",2,155,325,124,200,-231,0,-22.5,-82.4,-37,1},{"f",2,616,0,133,222,-129,-11,-4.6,-105.2,-11.6,1},{"f",2,361,325,122,147,4,-13,0,-98,-2,1},
{"f",2,484,0,129,235,139,-11,3.3,-101.4,-11.2,1},{"l",2,0,325,152,201,239,0,22.5,-163.9,-36.6,1},
{"l",1,444,0,119,475,-161,1135,-5,-83.2,-257.8,0.86},{"l",1,156,0,120,513,167,1135,5,-108.7,-318.5,0.86},{"l",1,527,516,113,371,-231,1055,-9,-77.8,-246.7,1.06},
{"l",1,760,516,113,354,239,1055,9,-103.8,-215.5,1.06},{"l",1,527,516,113,371,-163,1040,-2,-77.8,-246.7,0.78},{"l",1,760,516,113,354,169,1040,2,-103.8,-215.5,0.78},
{"l",1,444,0,119,475,-81,1190,-4,-83.2,-257.8,1},{"l",1,156,0,120,513,81,1190,4,-108.7,-318.5,1},{"l",1,156,0,120,513,0,1235,0,-108.7,-318.5,1.18}, -- la punta grande que cierra el aura
{"d",2,863,529,46,95,-71,1253,0,-41,-72,1},{"d",2,912,529,43,93,78,1251,0,-32,-70,1},{"d",2,958,529,40,91,146.5,1176.5,0,-30.5,-71.5,1},{"d",2,0,654,43,89,187.5,954.5,0,-31.5,-69.5,1},
{"d",2,46,654,29,81,-152,943,0,-26,-66,1},{"d",2,887,325,61,136,-288.5,836,0,-49.5,-109,1},{"d",2,951,325,46,129,174.5,664.5,0,-34.5,-107.5,1},{"d",2,831,325,53,138,-209,660,0,-43,-111,1},
{"d",2,282,325,76,151,-283,499.5,0,-61,-120.5,1},{"d",2,761,325,67,143,274.5,496,0,-52.5,-115,1},{"d",2,78,654,43,77,-219.5,511,0,-34.5,-62,1},{"d",2,821,529,39,96,171,347.5,0,-27,-80.5,1},
{"d",2,121,529,51,117,-211.5,324.5,0,-44.5,-93.5,1},{"d",2,124,654,31,72,-141,269,0,-27,-58,1},
{"r",2,612,325,146,144,273,630.5,0,-117,-115.5,1},{"r",2,175,529,157,117,-259.5,195,0,-126.5,-94,1},{"r",2,486,325,123,146,-302.5,430,0,-99.5,-117,1},{"r",2,474,529,139,115,274,311,0,-112,-92,1},
{"r",2,335,529,136,116,-312.5,672,0,-109.5,-93,1},{"r",2,616,529,132,111,278,946.5,0,-106,-89.5,1},{"r",2,0,529,118,122,-248.5,945,0,-95.5,-98,1},{"r",2,751,529,67,107,194,1117,0,-54,-86,1},
}

task.spawn(function() pcall(function() game:GetService("ContentProvider"):PreloadAsync({COLOR[1], COLOR[2], LUZ[1], LUZ[2]}) end) end)

local function suave(a, b, x) x = clamp((x - a) / (b - a), 0, 1) return x * x * (3 - 2 * x) end

local Aura2D = {}

function Aura2D.nueva(root, color, tam, padre)
	tam = tam or 1
	local self = {escala = 1, visible = true, ritmo = 1}
	local rng = Random.new()
	local h, s, v = color:ToHSV()
	local dorado = h > 0.09 and h < 0.18 and s > 0.45
	local fuerte = dorado and Color3.fromRGB(255, 221, 16) or Color3.fromHSV(h, math.min(1, s * 1.1), math.max(v, 0.95)) -- el dorado, con el tono de la imagen
	local claro = dorado and Color3.fromRGB(255, 252, 150) or color:Lerp(BLANCO, 0.62)
	local function lienzo(nombre, z)
		local g = Instance.new("BillboardGui")
		g.Name, g.Adornee, g.AlwaysOnTop, g.LightInfluence, g.Brightness = nombre, root, false, 0, 1.1
		g.Size, g.ResetOnSpawn, g.ClipsDescendants, g.MaxDistance = UDim2.fromScale(LADO, LADO), false, false, 450
		g.StudsOffset = Vector3.new(0, 0, z)
		return g
	end
	local gui, frente = lienzo("Aura2D", -1.2), lienzo("Aura2DFrente", 1.5) -- detrás y delante: el cuerpo queda dentro

	local function vestir(p, d)
		p.d = d
		local tr, of = Vector2.new(d[5], d[6]), Vector2.new(d[3], d[4])
		p.a.Image, p.b.Image = COLOR[d[2]], LUZ[d[2]]
		p.a.ImageRectSize, p.a.ImageRectOffset, p.b.ImageRectSize, p.b.ImageRectOffset = tr, of, tr, of
		local w, hh = d[5] / K, d[6] / K
		p.w, p.h, p.uc, p.vc = w * d[12], hh * d[12], (d[10] + w / 2) * d[12], (d[11] + hh / 2) * d[12]
		-- por dónde cae en el aura, para saber qué es "hacia fuera" al volar
		local ox, oy = d[7] / 376, (d[8] - MEDIO) / 620
		local l = max(sqrt(ox * ox + oy * oy), 0.01)
		p.ox, p.oy, p.qx, p.qy = ox / l, oy / l, sin(rad(d[9])), cos(rad(d[9]))
	end
	local function pieza(z, delante, d, luz)
		local function img(c, zz)
			local i = Instance.new("ImageLabel")
			i.BackgroundTransparency, i.AnchorPoint, i.ImageColor3, i.ZIndex, i.ImageTransparency = 1, Vector2.new(0.5, 0.5), c, zz, 1
			i.Parent = delante and frente or gui
			return i
		end
		local p = {a = img(fuerte, z), b = img(luz or claro, z + 1)}
		vestir(p, d)
		p.dx, p.dy, p.lag, p.sem, p.comp = p.qx, p.qy, rng:NextNumber(5, 10), rng:NextNumber(0, 6.28), rng:NextNumber(0.85, 1.2)
		return p
	end
	-- pone la pieza anclada en su base: (bx, by) studs desde el centro del cuerpo, dirección (dx, dy), estirón a lo largo y a lo ancho
	local function colocar(p, bx, by, dx, dy, px, largo, ancho, ta, tb)
		local vc, uc = p.vc * px * largo, p.uc * px * ancho
		local pos = UDim2.fromScale(0.5 + (bx + dx * vc + dy * uc) / LADO, 0.5 - (by + dy * vc - dx * uc) / LADO)
		local tm, giro = UDim2.fromScale(p.w * px * ancho / LADO, p.h * px * largo / LADO), deg(atan2(dx, dy))
		local a, b = p.a, p.b
		a.Position, a.Size, a.Rotation, a.ImageTransparency = pos, tm, giro, ta
		b.Position, b.Size, b.Rotation, b.ImageTransparency = pos, tm, giro, tb
	end

	local llamas, sueltos, rayos, jirones = {}, {}, {}, {}
	for i, d in PIEZAS do
		if d[1] == "l" or d[1] == "f" then table.insert(llamas, pieza(3, d[1] == "f", d))
		elseif d[1] == "d" and (not CFG.LOW_END or i % 2 == 0) then local p = pieza(5, false, d) p.t, p.vida, p.espera = rng:NextNumber(), rng:NextNumber(0.5, 0.9), 0 table.insert(sueltos, p)
		elseif d[1] == "r" and (not CFG.LOW_END or i % 2 == 0) then local p = pieza(7, false, d, Color3.fromRGB(255, 255, 232)) p.t, p.espera = 0, rng:NextNumber(0.1, 1.2) table.insert(rayos, p) end
	end
	for i = 1, CFG.LOW_END and 0 or 16 do local p = pieza(1, false, PIEZAS[i]) p.t, p.vida = i / 16, rng:NextNumber(0.45, 0.65) table.insert(jirones, p) end
	gui.Parent, frente.Parent = padre, padre

	local e, ev, alfa, fin, k, salta, acum, reloj = 0.45, 0, 0, nil, 0, 0, 0, rng:NextNumber(0, 50)
	local wx, wy, ax, ay = 0, 0, 0, 1
	local conn
	local function quitar()
		if conn then conn:Disconnect() conn = nil end
		gui:Destroy()
		frente:Destroy()
	end
	conn = RunService.PreRender:Connect(function(dt)
		local cam = workspace.CurrentCamera
		if not root.Parent or not cam then quitar() return end
		-- lejos se actualiza menos veces: no se nota y no pesa
		acum += dt
		salta += 1
		local dist = (cam.CFrame.Position - root.Position).Magnitude
		if dist > 450 or salta % (dist > 160 and 4 or dist > 80 and 2 or 1) ~= 0 then return end
		dt, acum = math.min(acum, 0.1), 0

		local meta = fin and 1.2 or self.escala
		local pasos = max(1, math.ceil(dt / 0.02))
		for _ = 1, pasos do local q = dt / pasos ev += ((meta - e) * 170 - ev * 15) * q e += ev * q end
		alfa += ((fin and 0 or self.visible and 1 or 0) - alfa) * (1 - exp(-(fin and 9 or 16) * dt))
		if fin and os.clock() - fin > 0.6 then quitar() return end
		gui.Enabled, frente.Enabled = alfa > 0.02, alfa > 0.02
		if alfa <= 0.02 then return end
		reloj += dt * self.ritmo

		-- viento y cuerpo, vistos desde la cámara
		local vel, cf = root.AssemblyLinearVelocity, cam.CFrame
		local rapidez = vel.Magnitude
		local derecha, arriba = cf.RightVector, cf.UpVector
		local f1 = 1 - exp(-7 * dt)
		k += (clamp((rapidez - 14) / 50, 0, 1) - k) * f1
		if rapidez > 2 then
			local u = -vel / rapidez
			wx += (u:Dot(derecha) - wx) * f1
			wy += (u:Dot(arriba) - wy) * f1
		end
		local eje = root.CFrame.UpVector
		ax += (eje:Dot(derecha) - ax) * f1
		ay += (eje:Dot(arriba) - ay) * f1
		-- volando todo pasa detrás del cuerpo, para no tapar la cara ni el pelo
		gui.StudsOffset, frente.StudsOffset = Vector3.new(0, 0, -1.2 - 0.9 * k), Vector3.new(0, 0, 1.5 - 3.5 * math.min(1, k * 1.6))
		local wl = sqrt(wx * wx + wy * wy)
		local nx, ny = wx / max(wl, 0.01), wy / max(wl, 0.01)
		local esc = tam * (root.Size.Y / 2)
		local px = PX * esc * e
		-- de pie, la imagen tal cual con la base en los pies; volando se ciñe al cuerpo sin girar
		local fx = 1.1 + ((0.62 + 0.36 * abs(ax)) - 1.1) * k
		local fy = 1 + ((0.4 + 0.34 * abs(ay)) - 1) * k
		local cx = (ax * 0.9 + wx * 0.9) * esc * k
		local cy = (MEDIO * px - 2.95 * esc) * (1 - k) + (ay * 0.9 + wy * 0.9) * esc * k

		local function rumbo(p) -- hacia dónde apunta la pieza ahora
			local qx, qy = p.qx, p.qy
			if k > 0.01 then
				local vx, vy = p.ox, p.oy
				local c = vx * nx + vy * ny
				if c < 0 then vx, vy = vx - nx * c * wl, vy - ny * c * wl end -- la de delante se abre en vez de cruzar el cuerpo
				vx, vy = vx * 0.45 + wx * 1.25, vy * 0.45 + wy * 1.25
				local l = max(sqrt(vx * vx + vy * vy), 0.01)
				qx, qy = qx + (vx / l - qx) * k, qy + (vy / l - qy) * k
			end
			local f2 = 1 - exp(-p.lag * dt)
			p.dx += (qx - p.dx) * f2
			p.dy += (qy - p.dy) * f2
			local l = max(sqrt(p.dx * p.dx + p.dy * p.dy), 0.01)
			return p.dx / l, p.dy / l
		end
		local tramo = 1 + (0.6 + 0.6 * wl - 1) * k
		local grueso = 1 + 0.5 * k -- volando las llamas se ensanchan y se montan unas sobre otras: sin huecos

		for _, p in llamas do
			local d = p.d
			local dx, dy = rumbo(p)
			-- una ola que sube por el aura + tirones rápidos de cada punta
			local t = reloj * p.comp
			local ola = sin(reloj * 9 - d[8] * 0.0075 + (d[7] > 0 and 0.9 or 0))
			local tiron = max(0, sin(t * 13 + p.sem)) ^ 3
			local largo = (0.97 + 0.085 * ola + 0.2 * tiron + 0.04 * sin(t * 29 + p.sem * 3)) * tramo
			local ancho = (1.02 - 0.05 * ola - 0.1 * tiron) * grueso
			local g = 0.045 * sin(t * 6.3 + p.sem * 2) + 0.02 * sin(t * 17 + p.sem)
			local c1, s1 = cos(g), sin(g)
			dx, dy = dx * c1 + dy * s1, dy * c1 - dx * s1
			local bx, by = cx + d[7] * px * fx, cy + (d[8] - MEDIO) * px * fy
			local a = alfa * (d[1] == "f" and 0.9 or 1)
			colocar(p, bx, by, dx, dy, px, largo, ancho, 1 - a, 1 - a * (0.82 + 0.18 * ola))
		end

		-- jirones: copias tenues que se sueltan de una llama y suben afinándose
		for _, p in jirones do
			p.t += dt / p.vida * self.ritmo
			if p.t >= 1 then p.t %= 1 vestir(p, llamas[rng:NextInteger(1, #llamas)].d) p.dx, p.dy = p.qx, p.qy end
			local d, t = p.d, p.t
			local dx, dy = rumbo(p)
			local sube = (0.3 - 1.1 * k + (2.2 + 0.8 * k) * t) * esc * e
			local fz = 0.6 + 0.35 * k
			local entre = p.sem / 6.28 * k * 1.5 * esc
			colocar(p, cx + d[7] * px * fx + dx * sube + dy * entre, cy + (d[8] - MEDIO) * px * fy + dy * sube - dx * entre, dx, dy, px, (0.8 + 0.35 * t) * tramo, (0.9 - 0.5 * t) * grueso, 1 - fz * alfa * suave(0, 0.25, t) * suave(1, 0.35, t), 1 - 0.5 * alfa * suave(0, 0.25, t) * suave(1, 0.35, t))
		end
		-- destellos sueltos: suben desde su sitio y vuelven a salir
		for _, p in sueltos do
			if p.espera > 0 then p.espera -= dt continue end
			p.t += dt / p.vida
			local d, t = p.d, p.t
			local dx, dy = wx * k, (1 - k) + wy * k
			local l = max(sqrt(dx * dx + dy * dy), 0.05)
			dx, dy = dx / l, dy / l
			local a = alfa * suave(0, 0.25, t) * suave(1, 0.6, t)
			local sube = (t - 0.4) * 2.2 * esc
			colocar(p, cx + d[7] * px * fx + dx * sube, cy + (d[8] - MEDIO) * px * fy + dy * sube, dx, dy, px, 0.8 + 0.5 * t, 1.1 - 0.4 * t, 1 - a, 1 - a)
			if t >= 1 then p.t, p.vida, p.espera = 0, rng:NextNumber(0.4, 0.8), rng:NextNumber(0, 0.35) end
		end
		-- rayos: chispazo doble y se van
		for _, p in rayos do
			if p.espera > 0 then
				p.espera -= dt * self.ritmo
				if p.espera <= 0 then p.t, p.g, p.tm = 0, rng:NextNumber(-0.25, 0.25), rng:NextNumber(0.85, 1.2) end
				continue
			end
			p.t += dt / 0.3
			local t, d = p.t, p.d
			local a = (t < 0.4 or (t > 0.52 and t < 0.85)) and alfa or alfa * 0.2
			colocar(p, cx + d[7] * px * fx, cy + (d[8] - MEDIO) * px * fy, sin(p.g), cos(p.g), px * p.tm, 1, 1, 1 - a, 1 - a)
			if t >= 1 then p.espera = rng:NextNumber(0.25, 1.3) p.a.ImageTransparency, p.b.ImageTransparency = 1, 1 end
		end
	end)
	function self.pulso(f) ev += f or 2 end
	function self.apagar() fin = fin or os.clock() end
	self.destruir = quitar
	return self
end

return Aura2D
