--!optimize 2
--[[
Kamehameha / Aura2D.lua  (ModuleScript)
Aura hecha con piezas sueltas modeladas y animadas en Blender (aura.blend): llamas, rayos y destellos, blancos con
transparencia para teñirlos con el color de cada forma.

  local a = Aura2D.nueva(root, color, tam, padre)
  a.escala = 1.3        -- crece o encoge (suave)
  a.ritmo = 1.2         -- más rápida
  a.visible = false     -- se esconde (primer plano de la cara)
  a.pulso(2)            -- estallido
  a.apagar()

Cada llama nace en la silueta, crece, sube y se deshace, y vuelve a nacer distinta. El aura NO gira con el cuerpo:
la silueta se amolda a él y, al moverse, el viento dobla cada llama hacia atrás por su cuenta.
]]
local RunService = game:GetService("RunService")
local CFG = require(script.Parent.Config)

local LLAMA, LUZ, EXTRAS = "rbxassetid://105582982810433", "rbxassetid://121892012661708", "rbxassetid://127238522551614"
local CW, CH, CUADROS = 146, 341, 7
local LADO = 34 -- studs del lienzo (cabe el aura entera, también doblada)
local BLANCO = Color3.new(1, 1, 1)
local sin, cos, sqrt, clamp, floor, rad, deg, atan2, exp = math.sin, math.cos, math.sqrt, math.clamp, math.floor, math.rad, math.deg, math.atan2, math.exp

task.spawn(function() pcall(function() game:GetService("ContentProvider"):PreloadAsync({LLAMA, LUZ, EXTRAS}) end) end)

-- sitios de la silueta: ángulo desde los pies, cuánto se abre la llama (desde la vertical), largo
local SITIOS = {}
for _, s in {{8, 14, 0.4}, {24, 40, 0.62}, {40, 40, 0.86}, {56, 34, 1.02}, {72, 28, 1.14}, {88, 23, 1.2}, {103, 18, 1.28}, {117, 13, 1.32}, {131, 9, 1.22}, {146, 5, 0.9}} do
	table.insert(SITIOS, {s[1], s[2], s[3], 1}) table.insert(SITIOS, {s[1], s[2], s[3], -1})
end
-- arriba queda abierta: las llamas de los lados pasan la cabeza sin cerrarse en arco

local function suave(a, b, x) x = clamp((x - a) / (b - a), 0, 1) return x * x * (3 - 2 * x) end

local Aura2D = {}

function Aura2D.nueva(root, color, tam, padre)
	tam = tam or 1
	local self = {escala = 1, visible = true, ritmo = 1}
	local rng = Random.new()
	local claro = color:Lerp(BLANCO, 0.5)
	local gui = Instance.new("BillboardGui")
	gui.Name, gui.Adornee, gui.AlwaysOnTop, gui.LightInfluence, gui.Brightness = "Aura2D", root, false, 0, 1.35
	gui.Size, gui.ResetOnSpawn, gui.ClipsDescendants, gui.MaxDistance = UDim2.fromScale(LADO, LADO), false, false, 450
	gui.StudsOffset = Vector3.new(0, 0, -1.3)

	-- capa de delante: llamas de los pies y destellos, para que el cuerpo quede DENTRO del aura
	local frente = gui:Clone()
	frente.Name, frente.StudsOffset = "Aura2DFrente", Vector3.new(0, 0, 1.7)

	local function pieza(z, hojaColor, hojaLuz, delante)
		local function img(id, c, zz)
			local i = Instance.new("ImageLabel")
			i.BackgroundTransparency, i.AnchorPoint, i.Image, i.ImageColor3, i.ZIndex, i.ImageTransparency = 1, Vector2.new(0.5, 0.5), id, c, zz, 1
			i.Parent = delante and frente or gui
			return i
		end
		return {a = img(hojaColor, color, z), b = img(hojaLuz, claro, z + 1)}
	end
	local function cuadro(p, colu, filaA, filaB, espejo)
		local tamR = Vector2.new(espejo and -CW or CW, CH)
		local x = colu * CW + (espejo and CW or 0)
		p.a.ImageRectSize, p.b.ImageRectSize = tamR, tamR
		p.a.ImageRectOffset, p.b.ImageRectOffset = Vector2.new(x, filaA * CH), Vector2.new(x, filaB * CH)
	end
	local function colocar(p, x, y, w, h, giro, ta, tb)
		local pos, s = UDim2.fromScale(0.5 + x / LADO, 0.5 - y / LADO), UDim2.fromScale(w / LADO, h / LADO)
		local a, b = p.a, p.b
		a.Position, a.Size, a.Rotation, a.ImageTransparency = pos, s, giro, ta
		b.Position, b.Size, b.Rotation, b.ImageTransparency = pos, s, giro, tb
	end

	-- llamas: dos por sitio, a media vida una de otra, para que nunca quede un hueco
	local llamas = {}
	for v = 1, CFG.LOW_END and 1 or 2 do
		for i, s in SITIOS do
			local del = v == 1 and s[1] <= 40
			local p = pieza(v == 1 and 3 or 1, LLAMA, LUZ, del)
			p.del = del
			p.s, p.t, p.vida, p.dx, p.dy, p.lag, p.sem = s, (i * 0.37 + v * 0.5) % 1, 0.56 + 0.2 * ((i * 0.618) % 1), 0, 1, rng:NextNumber(5, 10), rng:NextNumber(0, 6)
			p.var, p.fl, p.fw, p.df = rng:NextInteger(0, 2), rng:NextNumber(0.85, 1.15), rng:NextNumber(0.9, 1.2), rng:NextNumber(-9, 9)
			table.insert(llamas, p)
		end
	end
	local sueltos, rayos = {}, {}
	for i = 1, CFG.LOW_END and 3 or 8 do local p = pieza(5, EXTRAS, EXTRAS, i % 3 == 0) p.t, p.vida = 1, rng:NextNumber(0.1, 0.9) p.espera = p.vida table.insert(sueltos, p) end
	for i = 1, CFG.LOW_END and 2 or 4 do local p = pieza(7, EXTRAS, EXTRAS) p.t, p.espera = 1, rng:NextNumber(0.2, 1) table.insert(rayos, p) end
	gui.Parent, frente.Parent = padre, padre

	local e, ev, alfa, fin, k, salta, acum = 0.45, 0, 0, nil, 0, 0, 0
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
		for _ = 1, math.max(1, math.ceil(dt / 0.02)) do local h = dt / math.max(1, math.ceil(dt / 0.02)) ev += ((meta - e) * 170 - ev * 15) * h e += ev * h end
		alfa += ((fin and 0 or self.visible and 1 or 0) - alfa) * (1 - exp(-(fin and 9 or 16) * dt))
		if fin and os.clock() - fin > 0.6 then quitar() return end
		gui.Enabled, frente.Enabled = alfa > 0.02, alfa > 0.02
		if alfa <= 0.02 then return end

		-- viento y cuerpo, vistos desde la cámara
		local vel, cf = root.AssemblyLinearVelocity, cam.CFrame
		local rapidez = vel.Magnitude
		local derecha, arriba = cf.RightVector, cf.UpVector
		local f1 = 1 - exp(-7 * dt)
		k += (clamp((rapidez - 12) / 50, 0, 1) - k) * f1
		if rapidez > 2 then
			local u = -vel / rapidez
			wx += (u:Dot(derecha) - wx) * f1
			wy += (u:Dot(arriba) - wy) * f1
		end
		local eje = root.CFrame.UpVector
		ax += (eje:Dot(derecha) - ax) * f1
		ay += (eje:Dot(arriba) - ay) * f1
		local wl = sqrt(wx * wx + wy * wy)
		local esc = tam * (root.Size.Y / 2)
		local g = esc * (0.55 + 0.45 * e)
		-- silueta: óvalo que se amolda al cuerpo sin girar
		local pie = (1 - k) * math.abs(ay) -- de pie: muralla ancha y alta; volando se ciñe
		local rx = (2.45 + 0.95 * math.abs(ax) + 0.95 * pie) * g
		local ry = (2.5 + 1.3 * math.abs(ay) + 1.15 * pie) * g
		local cx = (ax * 0.95 + wx * k * 0.9) * esc
		local cy = (ay * 0.95 + wy * k * 0.9 + 0.95 * pie) * esc + (g - esc) * 2.6 * (1 - k) * ay
		local ahora = os.clock()

		for _, p in llamas do
			local s = p.s
			p.t += dt / p.vida * self.ritmo
			if p.t >= 1 then -- vuelve a nacer, distinta
				p.t %= 1
				p.var, p.fl, p.fw, p.df, p.n = rng:NextInteger(0, 2), rng:NextNumber(0.82, 1.2), rng:NextNumber(0.95, 1.3), rng:NextNumber(-7, 7), nil
			end
			local t, lado = p.t, s[4]
			local fi = rad(s[1] + p.df + t * 9 * (1 - k))
			local ox, oy = sin(fi) * lado, -cos(fi)
			local ab = rad(s[2] + p.df * 0.5)
			local qx, qy = sin(ab) * lado, cos(ab)
			local largo = s[3]
			if k > 0.01 then
				-- volando: hacia fuera y hacia atrás; la de delante se abre a los lados en vez de cruzar el cuerpo
				local vx, vy = ox, oy
				if wl > 0.05 then
					local nx, ny = wx / wl, wy / wl
					local c = vx * nx + vy * ny
					if c < 0 then vx, vy = vx - nx * c * wl, vy - ny * c * wl end
				end
				vx, vy = vx * 0.5 + wx * 1.25, vy * 0.5 + wy * 1.25
				local l = sqrt(vx * vx + vy * vy)
				if l > 0.01 then qx, qy = qx + (vx / l - qx) * k, qy + (vy / l - qy) * k end
				largo += ((0.62 + 0.5 * wl) - largo) * k
			end
			local f2 = 1 - exp(-p.lag * dt) -- cada llama tarda lo suyo en doblarse
			p.dx += (qx - p.dx) * f2
			p.dy += (qy - p.dy) * f2
			local l = sqrt(p.dx * p.dx + p.dy * p.dy)
			local dx, dy = p.dx / math.max(l, 0.01), p.dy / math.max(l, 0.01)
			local H = (6.4 - 1.5 * k) * largo * p.fl * esc * e * (0.9 + 0.12 * k)
			local W = (3.5 - 0.8 * k) * p.fw * esc * (0.6 + 0.4 * e) * (0.75 + 0.25 * largo)
			local sube = (t * 0.9 - 0.75) * esc
			local bx, by = cx + ox * rx + dx * sube, cy + oy * ry + dy * sube
			if pie > 0.5 then by = math.max(by, (p.del and -3.1 or -2.75) * esc) end -- que el suelo no la corte
			local n = floor(t * CUADROS)
			if p.n ~= n then p.n = n cuadro(p, n, p.var, p.var, lado < 0) end
			local a = suave(-0.03, 0.09, t) * suave(1, 0.84, t) * alfa * (p.del and 0.72 or 1)
			local giro = deg(atan2(dx, dy)) + sin(ahora * 7 + p.sem) * 3
			colocar(p, bx + dx * H * 0.44, by + dy * H * 0.44, W, H, giro, 1 - 0.95 * a, 1 - 0.5 * a)
		end

		-- destellos que suben por dentro
		for _, p in sueltos do
			if p.espera > 0 then
				p.espera -= dt
				if p.espera <= 0 then
					p.t, p.vida = 0, rng:NextNumber(0.35, 0.65)
					local fi, r = rng:NextNumber(0.35, 2.7), rng:NextNumber(0.62, 0.86)
					p.lado = rng:NextInteger(0, 1) * 2 - 1
					p.x, p.y, p.h = sin(fi) * r * p.lado, -cos(fi) * r, rng:NextNumber(1.2, 2.6)
					cuadro(p, rng:NextInteger(4, 6), 0, 1, p.lado < 0)
				end
			else
				p.t += dt / p.vida
				local a = suave(0, 0.25, p.t) * suave(1, 0.5, p.t) * alfa
				local qx, qy = p.lado * 0.22 * (1 - k) + wx * k, (1 - k) + wy * k
				local l = math.max(sqrt(qx * qx + qy * qy), 0.05)
				qx, qy = qx / l, qy / l
				local H = p.h * esc * (0.8 + 0.4 * p.t)
				colocar(p, cx + p.x * rx + qx * p.t * 2.4 * esc, cy + p.y * ry + qy * p.t * 2.4 * esc, H * 0.42, H, deg(atan2(qx, qy)), 1 - 0.9 * a, 1 - 0.75 * a)
				if p.t >= 1 then p.espera = rng:NextNumber(0.05, 0.5) p.a.ImageTransparency, p.b.ImageTransparency = 1, 1 end
			end
		end
		-- rayos: chispazo doble y se van
		for _, p in rayos do
			if p.espera > 0 then
				p.espera -= dt * self.ritmo
				if p.espera <= 0 then
					p.t = 0
					local fi = rng:NextNumber(0.4, 2.7)
					p.lado = rng:NextInteger(0, 1) * 2 - 1
					p.x, p.y, p.h, p.g = sin(fi) * 0.98 * p.lado, -cos(fi) * 0.98, rng:NextNumber(2.2, 3.6), rng:NextNumber(5, 38) * p.lado
					cuadro(p, rng:NextInteger(0, 3), 0, 1, p.lado > 0)
				end
			else
				p.t += dt / 0.24
				local a = (p.t < 0.35 or (p.t > 0.5 and p.t < 0.8)) and alfa or alfa * 0.25
				local H = p.h * esc
				colocar(p, cx + p.x * rx, cy + p.y * ry, H * 0.5, H, p.g, 1 - 0.85 * a, 1 - a)
				if p.t >= 1 then p.espera = rng:NextNumber(0.15, 0.9) p.a.ImageTransparency, p.b.ImageTransparency = 1, 1 end
			end
		end
	end)
	function self.pulso(f) ev += f or 2 end
	function self.apagar() fin = fin or os.clock() end
	self.destruir = quitar
	return self
end

return Aura2D
