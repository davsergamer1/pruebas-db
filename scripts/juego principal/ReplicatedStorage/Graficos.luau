--[[
Graficos (ModuleScript, solo en el cliente): los tres modos de imagen que elige el jugador.
  Graficos.aplicar(id)        "rendimiento" | "equilibrado" | "maximo" (nil = el recomendado para el aparato)
  Graficos.actual             modo puesto
  Graficos.renderizar(avisar) espera a que terminen de llegar texturas y mundo; avisar(0 a 1). Devuelve los segundos que tardó
  Graficos.calidadRoblox()    calidad manual del menú de Roblox (1 a 10), o nil si está en automático
El modo se guarda con las preferencias del jugador (Controls.prefs.graficos). Aquí no se guarda nada.
Lo que de verdad manda sobre resolución y distancia es la barra de calidad de Roblox: un juego no puede cambiarla.
]]
local Lighting = game:GetService("Lighting")
local UIS = game:GetService("UserInputService")
local ContentProvider = game:GetService("ContentProvider")
local MaterialService = game:GetService("MaterialService")
local CFG = require(script.Parent:WaitForChild("KamehamehaConfig"))
local terreno = workspace.Terrain

local Graficos = {}
Graficos.MODOS = {
	{id = "rendimiento", nombre = "RENDIMIENTO", texto = "Para jugar fluido en móviles y equipos modestos. Sin sombras ni reflejos, menos efectos."},
	{id = "equilibrado", nombre = "EQUILIBRADO", texto = "Sombras, reflejos y efectos completos. El recomendado para la mayoría."},
	{id = "maximo", nombre = "MÁXIMO", texto = "Todo al tope: luces con sombra, mar espejo, fondo desenfocado y más partículas. Tarda en cargar y pide un buen equipo."},
}
local AJUSTES = {
	rendimiento = {particulas = 0.4, sombras = false, sol = false, brillo = false, fondo = false, nubes = false, detalle = false, luces = false,
		difusa = 0.42, especular = 0.4, reflejo = 0.25, ola = 0.05},
	equilibrado = {particulas = 0.85, sombras = true, sol = true, brillo = true, fondo = false, nubes = true, detalle = true, luces = false,
		difusa = 0.45, especular = 0.75, reflejo = 0.6, ola = 0.09},
	maximo = {particulas = 1.25, sombras = true, sol = true, brillo = true, fondo = true, nubes = true, detalle = true, luces = true,
		difusa = 0.5, especular = 0.85, reflejo = 0.75, ola = 0.11},
}
local cambio = Instance.new("BindableEvent")
Graficos.cambiado = cambio.Event

function Graficos.recomendado()
	return UIS.TouchEnabled and not UIS.MouseEnabled and "rendimiento" or "equilibrado"
end

-- El mapa llega a trozos: cada pieza nueva recibe el modo que esté puesto
local actual
local function esDetalle(o)
	local d = o:FindFirstAncestor("Detalle")
	return d ~= nil and d:FindFirstAncestor("Mapa") ~= nil
end
local function pintar(o)
	if o:IsA("BasePart") then
		if esDetalle(o) then o.LocalTransparencyModifier = actual.detalle and 0 or 1 end
	elseif o:IsA("PointLight") or o:IsA("SpotLight") then
		o.Shadows = actual.luces
	end
end
local vigilando = false
local function pintarMapa()
	local mapa = workspace:WaitForChild("Mapa", 60)
	if not mapa then return end
	if not vigilando then
		vigilando = true
		mapa.DescendantAdded:Connect(pintar)
	end
	local mio = actual
	for i, o in ipairs(mapa:GetDescendants()) do
		if mio ~= actual then return end -- se eligió otro modo mientras tanto
		pintar(o)
		if i % 1500 == 0 then task.wait() end
	end
end

function Graficos.aplicar(id)
	id = AJUSTES[id] and id or Graficos.recomendado()
	if Graficos.actual == id then return end
	local a = AJUSTES[id]
	Graficos.actual, actual = id, a
	CFG.PART_MULT, CFG.LOW_END = a.particulas, id == "rendimiento"
	CFG.DIFUSA = a.difusa -- CieloVivo la baja de noche
	Lighting.GlobalShadows = a.sombras
	Lighting.EnvironmentDiffuseScale, Lighting.EnvironmentSpecularScale = a.difusa, a.especular
	for n, si in pairs({Bloom = a.brillo, SunRays = a.sol, DepthOfField = a.fondo}) do
		local e = Lighting:FindFirstChild(n)
		if e then e.Enabled = si end
	end
	-- la hierba (Decoration, GrassLength) no la puede cambiar un script: es la misma en los tres modos
	terreno.WaterReflectance, terreno.WaterWaveSize = a.reflejo, a.ola
	local nubes = terreno:FindFirstChildOfClass("Clouds")
	if nubes then nubes.Enabled = a.nubes end
	task.spawn(pintarMapa)
	cambio:Fire(id)
end

-- El menú principal usa su propia luz; al cerrarlo se devuelve la del modo
function Graficos.reponerLuz()
	if actual then Lighting.EnvironmentDiffuseScale, Lighting.EnvironmentSpecularScale = actual.difusa, actual.especular end
end

function Graficos.calidadRoblox()
	local ok, q = pcall(function() return UserSettings():GetService("UserGameSettings").SavedQualityLevel.Value end)
	return ok and q > 0 and q or nil
end

local MAXIMO = 25 -- segundos: nunca se espera más
function Graficos.renderizar(avisar)
	local t0 = os.clock()
	local lista = {}
	for _, m in ipairs(MaterialService:GetChildren()) do if m:IsA("MaterialVariant") then lista[#lista + 1] = m end end
	local hechas, listo = 0, false
	task.spawn(function()
		pcall(function() ContentProvider:PreloadAsync(lista, function() hechas += 1 end) end)
		listo = true
	end)
	local pico, tranquilo, visto = 1, 0, 0
	while os.clock() - t0 < MAXIMO do
		local cola = ContentProvider.RequestQueueSize
		pico = math.max(pico, cola)
		local mundo = math.clamp(1 - cola / pico, 0, 1)
		visto = math.max(visto, math.min(0.98, 0.5 * (listo and 1 or math.min(hechas / math.max(#lista, 1), 1)) + 0.5 * mundo * math.min((os.clock() - t0) / 4, 1)))
		if avisar then avisar(visto) end
		tranquilo = (listo and cola < 4) and tranquilo + 1 or 0
		if tranquilo >= 15 and os.clock() - t0 > 4 then break end -- un segundo y medio sin nada pendiente
		task.wait(0.1)
	end
	if avisar then avisar(1) end
	return os.clock() - t0
end

return Graficos
