-- TallerBasalto (solo para Studio): esculpe las columnas de basalto del altar. El juego no usa este módulo.
local V, C3 = Vector3.new, Color3.new
local AS = game:GetService("AssetService")
local B = {}
local function nueva()
	local em = AS:CreateEditableMesh()
	local P = {em = em, n = 0}
	local function cara(a, b, c, d, nor, ca, cb, cc, cd) -- cuadrilátero de cara plana
		local vs, ns, us, cs = {}, em:AddNormal(nor), {}, {}
		local u = math.abs(nor.Y) > 0.7 and V(1, 0, 0) or V(0, 1, 0):Cross(nor).Unit
		local w = nor:Cross(u)
		for i, p in {a, b, c, d} do vs[i], us[i] = em:AddVertex(p), em:AddUV(Vector2.new(p:Dot(u), -p:Dot(w)) / 7) end
		for i, k in {ca, cb, cc, cd} do cs[i] = em:AddColor(k, 1) end
		for _, t in (d and {{1, 2, 3}, {1, 3, 4}} or {{1, 2, 3}}) do
			local g = em:AddTriangle(vs[t[1]], vs[t[2]], vs[t[3]])
			em:SetFaceNormals(g, {ns, ns, ns}) em:SetFaceUVs(g, {us[t[1]], us[t[2]], us[t[3]]}) em:SetFaceColors(g, {cs[t[1]], cs[t[2]], cs[t[3]]})
			P.n += 1
		end
	end
	-- columna de seis caras partida en tramos: cada junta se remete un poco y los tramos no encajan del todo
	function P.columna(R, x, z, r, y0, y1, tramo, tinte)
		local giro, y = R:NextNumber(-0.06, 0.06), y0
		local incl = V(R:NextNumber(-0.02, 0.02), 0, R:NextNumber(-0.02, 0.02))
		local lado = {}
		for i = 0, 5 do lado[i] = R:NextNumber(0.9, 1.08) end
		while y < y1 - 0.05 do
			local alto = math.min(tramo * R:NextNumber(0.6, 1.5), y1 - y)
			if y1 - y - alto < tramo * 0.35 then alto = y1 - y end
			local c = V(x + R:NextNumber(-0.06, 0.06) * r, 0, z + R:NextNumber(-0.06, 0.06) * r) + incl * (y - y0)
			local k, g, bis = r * R:NextNumber(0.95, 1.03), giro + R:NextNumber(-0.04, 0.04), math.min(0.13 * r, alto * 0.2)
			local claro = tinte * R:NextNumber(0.8, 1.15)
			local ultimo = y + alto >= y1 - 0.05
			local caida = ultimo and V(R:NextNumber(-0.16, 0.16), 0, R:NextNumber(-0.16, 0.16)) or V(0, 0, 0) -- la cima, rota en ángulo
			local function pt(i, kk, yy, cima)
				local a = g + i * math.pi / 3
				local d = V(math.cos(a), 0, math.sin(a)) * k * kk * lado[i % 6]
				return c + d + V(0, yy + (cima and d:Dot(caida) or 0), 0)
			end
			local function col(e) return C3(claro * e * 0.95, claro * e, claro * e * 0.98) end
			local a, b, m = col(0.5), col(0.85), col(1.25)
			for i = 0, 5 do
				local am = g + (i + 0.5) * math.pi / 3
				local n = V(math.cos(am), 0, math.sin(am))
				cara(pt(i, 0.96, y), pt(i, 1, y + alto - bis, ultimo), pt(i + 1, 1, y + alto - bis, ultimo), pt(i + 1, 0.96, y), n, a, b, b, a)
				cara(pt(i, 1, y + alto - bis, ultimo), pt(i, 0.9, y + alto, ultimo), pt(i + 1, 0.9, y + alto, ultimo), pt(i + 1, 1, y + alto - bis, ultimo), (n + V(0, 1, 0)).Unit, m, m, m, m)
				if ultimo then cara(c + V(0, y + alto, 0), pt(i + 1, 0.9, y + alto, true), pt(i, 0.9, y + alto, true), nil, (V(0, 1, 0) - caida).Unit, col(1.05), col(1.05), col(1.05)) end
				if y == y0 then cara(c + V(0, y - r * 0.5, 0), pt(i, 0.96, y), pt(i + 1, 0.96, y), nil, (n * 0.4 - V(0, 1, 0)).Unit, a, a, a) end
			end
			y += alto
		end
	end
	return P
end
local function panal(radio, r, fn) -- recorre una rejilla de hexágonos
	local dx, dz = r * 1.5, r * math.sqrt(3)
	local n = math.ceil(radio / dx) + 1
	for i = -n, n do for j = -n, n do
		local x, z = i * dx, (j + (i % 2) * 0.5) * dz
		local d = math.sqrt(x * x + z * z)
		if d < radio then fn(x, z, d) end
	end end
end
B.piezas = {
	basalto_isla = function() -- la plataforma va encima (radio 9). Por detrás (+Z) sube como un trono roto
		local P, R = nueva(), Random.new(4)
		panal(13.2, 1.5, function(x, z, d)
			local abajo = -(3.5 + 13 * (1 - d / 13.2) ^ 1.1) - R:NextNumber(0, 3.5)
			local arriba = -1.35
			if d > 8.7 then
				local g = math.atan2(x, z) -- 0 = justo detrás
				local detras = math.clamp((math.cos(g) + 0.25) / 1.25, 0, 1)
				local hueco = math.clamp(math.abs(g) / 0.55, 0.25, 1) -- más bajo en el centro, para que se vea el fondo
				arriba = -2.6 + R:NextNumber(0, 1.9) + detras * hueco * R:NextNumber(1.2, 6.2) - (d > 11.5 and 1.5 or 0)
			end
			P.columna(R, x, z, 1.46, abajo, arriba, d > 8.7 and 2.3 or 3.4, 0.8)
		end)
		return P
	end,
	basalto_aguja = function() -- farallón para el fondo
		local P, R = nueva(), Random.new(9)
		panal(9.5, 2.1, function(x, z, d)
			local k = 1 - d / 9.5
			P.columna(R, x, z, 2.05, -30 - R:NextNumber(0, 5), -9 + 34 * k ^ 0.8 * R:NextNumber(0.55, 1.05), 6, 0.75)
		end)
		return P
	end,
	basalto_trozo = function() -- pedazo arrancado que flota
		local P, R = nueva(), Random.new(21)
		panal(1.5, 0.62, function(x, z, d) P.columna(R, x, z, 0.6, -R:NextNumber(0.7, 2.1) + d * 0.4, R:NextNumber(0.4, 1.7) - d * 0.4, 1, 0.85) end)
		return P
	end,
	basalto_pie = function() -- un solo pedestal: su cima está en y = 0
		local P, R = nueva(), Random.new(2)
		P.columna(R, 0, 0, 0.72, -5, 0, 1.1, 0.95)
		return P
	end,
}
return B
