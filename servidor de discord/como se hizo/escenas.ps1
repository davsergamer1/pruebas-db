param([string[]]$Solo)
$s='C:\Users\usuario\AppData\Local\Temp\claude\s\451412719352\scratchpad'; $d="$s\discord"; Add-Type -AssemblyName System.Drawing; Add-Type -Path "$d\Pincel.cs" -ReferencedAssemblies System.Drawing
$p=New-Object Pincel 'C:\Users\usuario\Bot Discord PRUEBASDB\arte'; $l=Get-Content "$s\capturas_lista.txt"; New-Item -ItemType Directory -Force "$d\escenas" | Out-Null
$altar='C:\Users\usuario\Bot Discord PRUEBASDB\arte\altar.png'; $garra="$s\dragon\garras_hud.png"
$t=@( # nombre, título, subtítulo, esfera, captura, x, y, ancho, sombra, recorte, encima
 @('bienvenida','WELCOME WARRIOR','YOUR TRAINING STARTS HERE',4,$altar,120,20,1300,170,$null,'ruge'),
 @('reglas','ROSHI RULES','THE WAY OF THE TURTLE',1,44,-90,110,1300,225,$null,''),
 @('anuncios','KING KAI SAYS','NEWS FOR THE WHOLE UNIVERSE',2,220,-45,100,1500,225,$null,''),
 @('novedades','POWER UPS','NEW IN EVERY VERSION',3,678,-60,150,1250,225,$null,''),
 @('rangos','POWER LEVELS','BREAK YOUR LIMITS',4,139,-327,0,1200,215,@(200,190,1400,420),''),
 @('soporte','SENZU SUPPORT','WE GET YOU BACK ON YOUR FEET',5,$altar,300,60,1300,170,$null,$garra),
 @('general','KAME HOUSE','COME IN AND SIT DOWN',1,43,150,150,1450,225,$null,''),
 @('capturas','SCOUTER SHOTS','ART AND CLIPS',2,525,-600,60,1700,235,$null,''),
 @('memes','OZARU MEMES','MAKE THE OZARU LAUGH',3,679,60,140,1150,225,$null,''),
 @('teorias','DRAGON BALL','EVERY SAGA AND EVERY THEORY',4,241,-341,50,1000,180,@(430,0,1250,560),''),
 @('ingles','ENGLISH','PICK YOUR UNIVERSE',1,2,0,120,1688,225,$null,''),
 @('espanol','ESPAÑOL','ELIGE TU UNIVERSO',2,67,0,200,1500,225,$null,''),
 @('guia','ROSHI TRAINING','GAME GUIDE AND CONTROLS',5,66,0,130,1688,215,$null,''),
 @('guerreros','Z FIGHTERS','SHOW WHO YOU CREATED',6,688,-324,0,900,225,@(470,160,580,480),''),
 @('pelea','FIND A RIVAL','STEP INTO THE ARENA',7,493,318,278,1330,215,$null,''),
 @('ideas','MAKE A WISH','SHENLONG IS LISTENING',7,$altar,-190,330,1450,120,$null,''),
 @('lab','BULMA LAB','CAPSULE CORP',6,42,0,150,1688,225,$null,''),
 @('staff','ZENO PALACE','TEAM ONLY',7,44,-90,110,1300,225,$null,''))
foreach($q in $t){ if($Solo -and $Solo -notcontains $q[0]){continue}; $o=if($q[4] -is [string]){$q[4]}else{$l[$q[4]]}; $p.Escena($q[1],$q[2],$q[3],$o,$q[5],$q[6],$q[7],$q[8],"$d\escenas\e_$($q[0]).png",$q[9],$q[10]) }
$b=New-Object Drawing.Bitmap 1800,1044; $g=[Drawing.Graphics]::FromImage($b); $g.InterpolationMode='HighQualityBicubic'; $i=0; foreach($q in $t){ $im=[Drawing.Image]::FromFile("$d\escenas\e_$($q[0]).png"); $g.DrawImage($im,($i%3)*600,[Math]::Floor($i/3)*174,596,169); $im.Dispose(); $i++ }; $b.Save("$d\ver_escenas.png")
