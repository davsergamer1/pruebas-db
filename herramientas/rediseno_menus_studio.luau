-- Copia de los cambios de Studio para el proyecto original anterior al rediseño.
assert(not game:GetService("RunService"):IsRunning())
assert(not game.StarterPlayer.StarterPlayerScripts.MenuPrincipal.Source:find("templo = true",1,true),"El menú ya está actualizado")
do
local sp=game.StarterPlayer.StarterPlayerScripts
local result={}
for _,s in {game.ReplicatedFirst.Tinta,sp.MenuPrincipal,sp.CreadorPersonaje,sp.Kamehameha.Menu,sp.Kamehameha.MenuPages,sp.Kamehameha.MenuStats,sp.Kamehameha.MenuStage,sp.AdminCliente,sp.Kamehameha.ArenaUI,sp.EsferasRadar,sp.InvocacionDragon,sp.Kamehameha.Extras} do
local original=s.Source
local src=original
local function rep(a,b)
src=src:gsub(a:gsub("([^%w])","%%%1"),function() return b end)
end
for a,b in {["18, 16, 14"]="9, 19, 43",["36, 32, 28"]="19, 39, 74",["62, 56, 49"]="38, 63, 103",["58, 52, 46"]="38, 63, 103",["240, 232, 214"]="255, 244, 212",["168, 160, 146"]="187, 204, 229",["112, 214, 150"]="255, 196, 54",["72, 65, 57"]="67, 89, 128",["30, 36, 33"]="19, 39, 74",["74, 88, 80"]="210, 156, 48",["54, 66, 60"]="143, 111, 58",["48, 58, 53"]="41, 71, 119"} do rep("("..a..")","("..b..")") end
if s==game.ReplicatedFirst.Tinta then
rep("local ver = not o.libre",[[if o.templo and not rojo then
			placa.ImageColor3 = o.color or si and Tinta.JADE2 or encima and Color3.fromRGB(40,67,112) or MATE
			filo.ImageColor3 = encima and Tinta.HUESO or Tinta.JADE2
		end
		local ver = not o.libre]])
rep("l.TextColor3 = (si or encima) and Tinta.HUESO or b.TextColor3","l.TextColor3 = o.templo and si and not rojo and Tinta.INK or (si or encima) and Tinta.HUESO or b.TextColor3")
elseif s==sp.MenuPrincipal or s==sp.CreadorPersonaje then
rep("Tinta.corte(b)","Tinta.corte(b, {templo = true})")
rep("rgb(236, 52, 48)","rgb(255, 230, 105)")
rep("rgb(160, 20, 30)","rgb(255, 210, 32)")
rep("{bola = 4, color","{templo = true, bola = 4, color")
rep("{bola = i, libre = true","{bola = i, templo = true")
rep("if on then t.TextColor3 = CREMA","if on then t.TextColor3 = TINTA")
rep("on and CREMA or col","on and TINTA or col")
rep("Tinta.rotula(titulo)",[[local cabecera = new("Frame", {Name="Cabecera", BackgroundColor3=rgb(115,21,45), BorderSizePixel=0, Position=UDim2.fromOffset(0,3), Size=UDim2.new(0,420,0,52), ZIndex=0}, titulo.Parent)
	new("UIStroke", {Color=ORO, Thickness=2}, cabecera)
	Tinta.rotula(titulo)]])
if s==sp.CreadorPersonaje then
rep("420,0,52","436,0,66")
rep('placa("placa", JADE','placa("placa", ORO')
rep("on = elegida()","on = elegida()\n\t\t\tt.TextColor3 = on and TINTA or CREMA")
rep("n and JADE or TINTA3","n and ORO or TINTA3")
rep("rgb(84, 77, 69)","rgb(58, 79, 115)")
rep("rgb(255, 210, 32)} or nil","rgb(255, 210, 32)} or {templo = true}")
rep("TextSize = tam, TextColor3 = CREMA, ZIndex = 4}, o)","TextSize = tam, TextColor3 = orden == 4 and TINTA or CREMA, ZIndex = 4}, o)")
end
end
if src~=original then game:GetService("ScriptEditorService"):UpdateSourceAsync(s,function(old) assert(old==original) return src end) end
table.insert(result,s.Name..":"..(#src-#original))
end print(table.concat(result,","))
end
do
local sp=game.StarterPlayer.StarterPlayerScripts
local result={}
for _,s in {game.ReplicatedFirst.Tinta,sp.MenuPrincipal,sp.CreadorPersonaje,sp.Kamehameha.Menu,sp.Kamehameha.MenuPages,sp.Kamehameha.MenuStats,sp.Kamehameha.MenuStage,sp.AdminCliente,sp.Kamehameha.ArenaUI,sp.EsferasRadar,sp.InvocacionDragon,sp.Kamehameha.Extras} do
local original=s.Source
local src=original
local function rep(a,b)
src=src:gsub(a:gsub("([^%w])","%%%1"),function() return b end)
end
for a,b in {["20, 21, 27"]="9, 19, 43",["240, 234, 220"]="255, 244, 212",["214, 168, 78"]="255, 196, 54",["44, 45, 54"]="115, 21, 45",["8, 9, 12"]="9, 19, 43",["240, 238, 230"]="255, 244, 212",["52, 56, 64"]="38, 63, 103",["150, 255, 170"]="255, 206, 74",["64, 58, 54"]="38, 63, 103",["30, 18, 20"]="19, 39, 74"} do rep("("..a..")","("..b..")") end
if s==sp.CreadorPersonaje then
rep("cartelGui.Enabled = paso == 1 or paso == 7","cartelGui.Enabled = false")
rep('letra(izq, "", 58, CREMA, 2, 6, 1, 66','letra(izq, "", 58, CREMA, 16, 4, 0.94, 66')
rep("titulo.TextSize = 58","titulo.TextSize = 50")
rep("ficha.BackgroundTransparency = 1",[[ficha.BackgroundTransparency = 0.12
	new("UIStroke", {Color=ORO, Thickness=1.5}, ficha)
	new("Frame",{Position=UDim2.fromOffset(-19,-11),Size=UDim2.new(1,36,0,58),BackgroundColor3=rgb(115,21,45),BorderSizePixel=0,ZIndex=0},ficha)]])
rep("transf.BackgroundTransparency = 1",[[transf.BackgroundTransparency = 0.12
	new("UIStroke", {Color=ORO, Thickness=1.5}, transf)]])
rep("caja.BackgroundTransparency = 1",[[caja.BackgroundTransparency = 0.18
	new("UIStroke", {Color=rgb(156,121,60),Thickness=1},caja)]])
rep("t.TextColor3 = on and TINTA or CREMA","t.TextColor3 = on and TINTA or CREMA\n\t\t\tt.TextStrokeTransparency = on and 1 or 0.5")
rep('local abajo = new("Frame", {','local abajo = new("Frame", {Name="Acciones", ')
elseif s==sp.Kamehameha.Menu then
rep("34, 132, 82","134, 32, 53")
rep("10, 9, 8","9, 19, 43")
rep("196, 190, 184","166, 194, 238")
rep("168, 240, 140","255, 205, 78")
rep("70, 86, 80","38, 63, 103")
rep("local vivoRuge =",[[make("UIStroke",{Color=C.cyan,Thickness=2},board)
local vivoRuge =]])
end
if src~=original then game:GetService("ScriptEditorService"):UpdateSourceAsync(s,function(old) assert(old==original) return src end) end
table.insert(result,s.Name..":"..(#src-#original))
end print(table.concat(result,","))
end
do
local s=game.ReplicatedFirst.Tinta
game:GetService("ScriptEditorService"):UpdateSourceAsync(s,function(src)
assert(not src:find("PlacaMenu",1,true))
local insert=[[
	if pieza:match("^tablon[123]$") or pieza:match("^tabla[123]$") or pieza=="laca" or pieza=="tablonbrasa" or pieza=="brasa" then
		local glow=pieza=="tablonbrasa" or pieza=="brasa"
		local i=Tinta.placa(glow and "filo" or "placa",color or Color3.new(1,1,1),props,parent)
		if not glow then
			local grad=Instance.new("UIGradient")
			grad.Name="PlacaMenu"
			grad.Rotation=90
			grad.Color=pieza=="laca" and ColorSequence.new(Color3.fromRGB(164,41,61),Color3.fromRGB(93,15,37)) or ColorSequence.new(Color3.fromRGB(34,62,110),Color3.fromRGB(12,26,58))
			grad.Parent=i
			local borde=Tinta.placa("filo",Tinta.JADE2,{ZIndex=i.ZIndex},i)
			local function sync() borde.ImageTransparency=0.22+0.78*i.ImageTransparency end
			sync()
			i:GetPropertyChangedSignal("ImageTransparency"):Connect(sync)
		end
		return i
	end
]]
src=src:gsub("local d = DOJO%[pieza%]",function() return insert.."\n\tlocal d = DOJO[pieza]" end,1)
src=src:gsub("local s = i.ImageRectSize","if i.Image == Tinta.GARRA then i.Parent=parent return i end\n\tlocal s = i.ImageRectSize")
src=src:gsub("on.Visible = c.G >","on.Visible = c == Color3.fromRGB(134,32,53) or c.G >")
return src
end)

end
do
local s=game.ReplicatedFirst.Tinta
game:GetService("ScriptEditorService"):UpdateSourceAsync(s,function(src)
return (src:gsub("if c.R > 0.5 and c.G < 0.25 then on.Visible, on.ImageRectOffset","if on.Image == Tinta.GARRA then on.Visible = on.Visible or (c.R > 0.5 and c.G < 0.25) elseif c.R > 0.5 and c.G < 0.25 then on.Visible, on.ImageRectOffset"))
end)
end
do
local s=game.StarterPlayer.StarterPlayerScripts.Kamehameha.Menu
game:GetService("ScriptEditorService"):UpdateSourceAsync(s,function(src)
local function rep(a,b) src=src:gsub(a:gsub("([^%w])","%%%1"),function() return b end) end
rep("Size = UDim2.new(0, 0, 1, 0), AutomaticSize = Enum.AutomaticSize.X","Size = UDim2.new(0, i == 2 and 166 or 138, 1, 0)")
rep('"laca", 34)','"laca", 0)')
rep("Padding = UDim.new(0, 26), SortOrder","Padding = UDim.new(0, 14), SortOrder")
rep("Size = UDim2.new(1, 6, 1, 6)","Size = UDim2.new(1, -2, 1, -2)")
return src end)
end
