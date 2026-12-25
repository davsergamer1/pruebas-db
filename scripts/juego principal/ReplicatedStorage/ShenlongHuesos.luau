--[[
ShenlongHuesos (ModuleScript, solo cliente): mueve los huesos de la cabeza y las patas de Shenlong. Lo usan InvocacionDragon y ShenlongVuelo.
Probado antes en Blender con Baku (arte/shenlong y ozaru/shenlong roblox/shenlong_animado.blend): la lengua nunca toca el paladar.
Cada articulación va con su muelle y un poco por detrás de la anterior: por eso nada se mueve de golpe ni todo a la vez.
  local r = Huesos.nuevo(cabeza, boca, escala)           r.boca = apertura real de la mandíbula, 0..1
  r:cara(h, t, dt, boca, rapidez)                        h: marco de la cabeza; rapidez: studs/s a escala 1
  r:bigote(bigote, x, h, t, dt, nado)                    bigote = {p = pieza, h = {[0..10] = hueso}}
  local p = Huesos.pata(modelo, x, escala);  Huesos.moverPata(p, marco, t, dt, nado, abre, fase, desfase)
]]
local V, CF, A, sin = Vector3.new, CFrame.new, CFrame.Angles, math.sin
local GIRO = A(0, math.pi, 0) -- así vienen orientados los huesos desde Blender
local QUIJADA = V(0, -1.2, 9.4) -- bisagra de la mandíbula
local CERRADA = 0.37 -- la malla está esculpida con la boca abierta: esto la cierra

local Huesos = {}
Huesos.__index = Huesos

local function suave(a, b, x)
	local t = math.clamp((x - a) / (b - a), 0, 1)
	return t * t * (3 - 2 * t)
end
local function muelle(s, k, meta, dureza, freno, dt)
	local m = s[k]
	if not m then
		m = {0, 0}
		s[k] = m
	end
	m[2] += ((meta - m[1]) * dureza - m[2] * freno) * dt
	m[1] += m[2] * dt
	return m[1]
end

-- ═════ Lengua: por dónde pasa su línea media, como está esculpida y tendida en el suelo de la boca cerrada
local LEN = {V(0, -4.15, 0.7), V(0, -5, -1.6), V(0, -6.4, -3.9), V(0, -8.2, -5.7), V(0, -10, -7.6), V(0, -11.4, -9.6), V(0, -12.3, -11.8), V(0, -12.7, -13.8)}
local CER = {V(0, -3, -0.6), V(0, -3.2, -2.9), V(0, -3.75, -5.2), V(0, -4.35, -7.6), V(0, -5.05, -9.9), V(0, -5.9, -12.1), V(0, -6.7, -14.2), V(0, -7.6, -16.1)}
local RIZO = {0.22, 0.16, 0.06, -0.08, -0.1, 0.1, 0.4, 0.62}
local function tramos(p, menos)
	local o = {}
	for j = 1, 7 do o[j] = math.atan2(p[j + 1].Y - p[j].Y, p[j].Z - p[j + 1].Z) - menos end
	o[8] = o[7]
	return o
end
local ABRE, CIERRA, LARGO = tramos(LEN, 0), tramos(CER, CERRADA), {}
for j = 1, 7 do LARGO[j] = (LEN[j + 1] - LEN[j]).Magnitude end
local RAIZ = (CF(QUIJADA) * A(-CERRADA, 0, 0) * CF(-QUIJADA) * CER[1])

local MECHONES = {{"Alta", V(7.5, 3.5, 10), V(13.5, 5.5, 12.5), 0.12}, {"Media", V(8.5, -1.5, 10), V(14.5, -1.5, 11.5), 0}, {"Baja", V(7.5, -9, 8.5), V(13, -14.5, 8.5), -0.14}}
local LADOS = {{"D", 1}, {"I", -1}}

function Huesos.nuevo(cabeza, boca, escala)
	local r = setmetatable({E = escala or 1, m = {}, w = Vector3.zero, boca = 0, modelo = cabeza, dientes = boca, lengua = boca.Lengua}, Huesos)
	r.hc, r.hl = {}, {}
	for _, b in ipairs(cabeza.Craneo.Raiz:GetChildren()) do r.hc[b.Name] = b end
	for j = 1, 8 do r.hl[j] = r.lengua.Raiz["L" .. j - 1] end
	return r
end

function Huesos:pon(hueso, c) hueso.CFrame = (self.E == 1 and c or c.Rotation + c.Position * self.E) * GIRO end

function Huesos:cara(h, t, dt, boca, rapidez)
	local s, E, hc = self.m, self.E, self.hc
	local antes = self.h or h
	self.h = h
	local w, sube = Vector3.zero, 0 -- cómo gira la cabeza y cuánto sube, en su propio espacio
	if dt > 0 then
		local eje, ang = (antes.Rotation:Inverse() * h.Rotation):ToAxisAngle()
		w = eje * ang / dt
		sube = h:VectorToObjectSpace(h.Position - antes.Position).Y / dt / E
	end
	self.w = w
	muelle(s, "boca", boca, 190, 19, dt / 2)
	local ab = math.clamp(muelle(s, "boca", boca, 190, 19, dt / 2), 0, 1.12)
	self.boca = ab
	local muerde = CF(QUIJADA) * A(CERRADA - ab * 0.5 - (0.02 + 0.02 * sin(t * 1.4)) * suave(0, 0.3, ab), 0, 0)
	self:pon(hc.Quijada, muerde)
	local J = muerde * CF(-QUIJADA)
	self.modelo:PivotTo(h)
	self.dientes:PivotTo(h * (J.Rotation + J.Position * E))
	self.lengua.CFrame = h -- la lengua lleva sus huesos en el espacio de la cabeza

	-- lengua: cerrada, tendida; abierta, se levanta, se riza y vibra
	local a, ruge = suave(0.04, 0.6, ab), suave(0.7, 1, ab)
	local riza = suave(0.45, 1, ab)
	local p, ant = RAIZ:Lerp(LEN[1], a), nil
	local lat = muelle(s, "lat", math.clamp(-w.Y * 0.05, -0.25, 0.25), 60, 7, dt)
	for j = 1, 8 do
		local i = j - 1
		local k = i / 7
		local f = CIERRA[j] + (ABRE[j] - CIERRA[j]) * a + RIZO[j] * riza + a * k * (sin(t * 5.2 - i * 0.8) * 0.09 + sin(t * 23 - i * 1.3) * 0.05 * ruge)
		local gira = A(0, a * k * (sin(t * 2.7 - i * 0.6) * 0.12 + lat), 0)
		local reposo = j == 1 and ABRE[1] or (ABRE[j] + ABRE[j - 1]) / 2
		self:pon(self.hl[j], J * CF(p) * gira * A((ant and (f + ant) / 2 or f) - reposo, 0, 0))
		if j < 8 then p += (gira * A(f, 0, 0)):VectorToWorldSpace(V(0, 0, -LARGO[j])) end
		ant = f
	end

	-- melena: el aire la echa atrás, la sacudida la levanta y cada mechón llega tarde
	local aire = math.clamp(rapidez * 0.006, 0, 0.55)
	for _, l in ipairs(LADOS) do
		local n, x = l[1], l[2]
		for i, g in ipairs(MECHONES) do
			local r1, r2 = V(g[2].X * x, g[2].Y, g[2].Z), V(g[3].X * x, g[3].Y, g[3].Z)
			i -= 1
			local c = g[1] .. n
			local pliega = aire + math.clamp(w.Y * x * 0.07, -0.3, 0.3) - 0.3 * ab * riza + sin(t * 1.7 - i * 0.9 + x) * 0.05 + sin(t * 9.5 - i * 2 + x) * 0.1 * aire + sin(t * 31 + i * 2 + x) * 0.025 * ruge
			local alza = math.clamp(-w.Z * x * 0.06, -0.3, 0.3) + math.clamp(-sube * 0.004, -0.25, 0.25) + sin(t * 1.3 - i * 1.1 + x * 0.6) * 0.055 + g[4] * ab
			local f1, z1 = muelle(s, c .. "f", pliega, 70, 8, dt), muelle(s, c .. "z", alza, 70, 8, dt)
			local f2 = muelle(s, c .. "F", f1 * 1.25 + sin(t * 1.7 - i * 0.9 + x - 0.9) * 0.07, 34, 5, dt)
			local z2 = muelle(s, c .. "Z", z1 * 1.25 + sin(t * 1.3 - i * 1.1 + x * 0.6 - 0.9) * 0.08, 34, 5, dt)
			local c1 = CF(r1) * A(0, -x * f1, x * z1)
			self:pon(hc["Crin" .. c .. "1"], c1)
			self:pon(hc["Crin" .. c .. "2"], c1 * CF(r2 - r1) * A(0, -x * f2, x * z2))
		end
	end
	local ce = muelle(s, "ceja", riza + 0.18 * math.max(0, sin(t * 0.7)), 80, 11, dt) -- frunce el ceño al rugir
	for _, l in ipairs(LADOS) do
		local x = l[2]
		self:pon(hc["Ceja" .. l[1]], CF(3.6 * x - 0.35 * x * ce, 3 - 0.75 * ce, -3.2 - 0.3 * ce) * A(0, 0, x * 0.16 * ce))
	end
end

function Huesos:bigote(b, x, h, t, dt, nado) -- sale hacia delante y se dobla hacia atrás; al girar la cabeza se queda atrás
	local s, E = self.m, self.E
	local gx = muelle(s, "bx" .. x, math.clamp(self.w.Y * 0.35, -0.7, 0.7), 26, 4.5, dt)
	local gy = muelle(s, "by" .. x, math.clamp(-self.w.X * 0.35, -0.6, 0.6), 26, 4.5, dt)
	local p = V(3.7 * x, -3.3, -18.9)
	b.p.CFrame = h
	for j = 0, 10 do
		local k = j / 10
		local e = math.min(1, k * (2.2 + 1.6 * nado))
		local dir = V(x * (0.95 - (0.5 + 0.12 * nado) * e + 0.35 * sin(t * 1.7 - j * 0.6 + x) * k) + gx * k,
			-0.05 - 0.35 * e * (1 - nado) + (0.5 - 0.12 * nado) * sin(t * (1.3 + 2.6 * nado) - j * 0.55 + x * 0.4) * k + gy * k + 0.18 * self.boca * sin(t * 19 - j * 1.1) * k,
			-0.55 + (1.35 + 0.5 * nado) * e).Unit
		local der = Vector3.yAxis:Cross(dir).Unit
		b.h[j].CFrame = CFrame.fromMatrix(p * E, der, dir:Cross(der), dir) * GIRO
		p += dir * 6.5
	end
end

-- ═════ Patas: hombro, codo, muñeca y cuatro dedos de dos falanges (medidas de la derecha; la izquierda es su espejo)
local CODO, MUNECA, EJE_CODO, EJE_MUNECA = V(8.8, -11.3, 6.6), V(16.6, -14.5, -6.2), V(0.688, 0.681, 0.249).Unit, V(-0.756, 0.636, -0.157).Unit
local DEDOS = {
	{V(16.6, -13, -13.6), V(15.2, -11.6, -16.6), V(-0.69, 0.477, 0.545).Unit}, {V(18.6, -14.1, -14.2), V(18.6, -14.4, -17.6), V(-0.772, 0.633, -0.056).Unit},
	{V(19.1, -15.1, -13.1), V(21, -16.7, -14.9), V(-0.394, 0.44, -0.807).Unit}, {V(18.5, -15.2, -7.3), V(20.4, -16.4, -5.4), V(0.553, -0.333, -0.764).Unit},
}
-- dónde nace el brazo: en el costado del cuerpo y girado hacia fuera, para que los dos no se junten en la panza
function Huesos.hombro(x, escala) return CF(V(5 * x, -0.4, 0) * (escala or 1)) * A(0, 0, 0.5 * x) end
function Huesos.pata(modelo, x, escala)
	local p = {x = x, E = escala or 1, s = {}, mallas = {}, dedos = {}}
	local function q(u) return V(u.X * x, u.Y, u.Z) end -- puntos y ejes, en espejo
	local function eje(u) return V(u.X, u.Y * x, u.Z * x) end
	p.codo, p.muneca, p.ec, p.em = CF(q(CODO)), CF(q(MUNECA) - q(CODO)), eje(EJE_CODO), eje(EJE_MUNECA)
	for i, d in ipairs(DEDOS) do p.dedos[i] = {CF(q(d[1]) - q(MUNECA)), CF(q(d[2]) - q(d[1])), eje(d[3])} end
	for _, m in ipairs(modelo:GetChildren()) do
		if m:IsA("MeshPart") then
			local h = {}
			for _, b in ipairs(m.Raiz:GetChildren()) do h[b.Name] = b end
			p.mallas[#p.mallas + 1] = {p = m, h = h}
		end
	end
	return p
end
function Huesos.moverPata(p, marco, t, dt, nado, abre, fase, des)
	local s, x, E = p.s, p.x, p.E
	local f, r = fase * 1.15 + des, 1 - nado
	local function m(k, meta, dureza, freno) return muelle(s, k, meta, dureza, freno, dt) end
	local hx = m("hx", 0.25 - 0.95 * nado + sin(f) * 0.36 * nado + sin(t * 1.1 + des) * 0.12 * r + 0.5 * abre, 60, 10)
	local hy = m("hy", 0.1 - 0.35 * abre - 0.12 * nado - 0.3 * r * (1 - abre) + sin(f - 0.5) * 0.1 * nado, 60, 10)
	local hz = m("hz", 0.12 + 0.28 * abre + 0.08 * r * (1 - abre) + sin(t * 0.9 + des) * 0.07 * r + sin(f - 0.3) * 0.12 * nado, 60, 10)
	local co = m("co", (0.05 + sin(f - 0.9) * 0.34) * nado + (sin(t * 1.1 + des - 0.9) * 0.13 + 0.04) * r - 0.34 * abre, 52, 8)
	local mu = m("mu", (0.15 + sin(f - 1.8) * 0.36) * nado + sin(t * 1.1 + des - 1.8) * 0.16 * r - 0.42 * abre, 44, 7)
	local puno = 0.42 * nado + 0.2 * math.max(0, sin(t * 0.8 + des * 1.7)) ^ 2 * r - 0.34 * abre + sin(t * 17 + des) * 0.03 * abre
	local o = {}
	o.Hombro = A(hx, x * hy, x * hz)
	o.Codo = o.Hombro * p.codo * CFrame.fromAxisAngle(p.ec, co)
	o.Muneca = o.Codo * p.muneca * CFrame.fromAxisAngle(p.em, mu)
	for i, d in ipairs(p.dedos) do
		local g = m("d" .. i, puno + sin(f - 2.5 - (i - 1) * 0.45) * 0.2 * nado + sin(t * 1.1 + des - 2.5 - (i - 1) * 0.5) * 0.13 * r, 48, 7)
		local base = o.Muneca * d[1] * CFrame.fromAxisAngle(d[3], g)
		o["Dedo" .. i .. "a"] = base
		o["Dedo" .. i .. "b"] = base * d[2] * CFrame.fromAxisAngle(d[3], m("e" .. i, g * 1.15 + 0.05 * nado, 40, 6.5))
	end
	for n, c in pairs(o) do o[n] = (c.Rotation + c.Position * E) * GIRO end
	for _, malla in ipairs(p.mallas) do
		malla.p.CFrame = marco
		for n, b in pairs(malla.h) do b.CFrame = o[n] end
	end
end
return Huesos
