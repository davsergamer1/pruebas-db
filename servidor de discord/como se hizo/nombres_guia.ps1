# Nombres y orden de los canales, segun la imagen guia del usuario: icono, raya y nombre; categorias con letra tallada
param([string]$Dir)
$ErrorActionPreference='Stop'; [Net.ServicePointManager]::SecurityProtocol='Tls12'
$ids=Get-Content "$Dir\ids.json" -Raw -Encoding UTF8 | ConvertFrom-Json; $C=$ids.canales; $G=$ids.servidor
$h=@{Authorization='Bot '+[IO.File]::ReadAllText('C:\Users\usuario\.discord-pruebas-db\clave.txt').Trim()}
function Api($m,$ruta,$obj){ $p=@{Uri="https://discord.com/api/v10$ruta";Method=$m;Headers=$h;UserAgent='DiscordBot (https://discord.com, 1.0)';TimeoutSec=20}; if($null -ne $obj){ $p.Body=[Text.Encoding]::UTF8.GetBytes((ConvertTo-Json -InputObject $obj -Depth 6 -Compress)); $p.ContentType='application/json' }; Invoke-RestMethod @p }
function Talla($t){ $raras=@{C=0x2102;H=0x210D;N=0x2115;P=0x2119;Q=0x211A;R=0x211D;Z=0x2124}; $o=''; foreach($x in $t.ToCharArray()){ $n=[int]$x; if($n -ge 65 -and $n -le 90){ $k=if($raras.ContainsKey([string]$x)){$raras[[string]$x]}else{0x1D538+$n-65}; $o+=[char]::ConvertFromUtf32($k) }elseif($n -ge 97 -and $n -le 122){ $o+=[char]::ConvertFromUtf32(0x1D552+$n-97) }else{ $o+=$x } }; $o }
$plan=@(
 @($null,$null,$null,@(@('bienvenida','🐉','bienvenida'),@('reglas','📜','reglas'),@('verificar','🔮','la-prueba'),@('anuncios','📢','anuncios'))),
 @('c_info','🏯','Templo de Kami',@(@('novedades','✨','novedades'),@('roles','🎭','elige-tu-raza'),@('rangos','👑','rangos'),@('soporte','🎫','abrir-ticket'),@('llegadas','🚪','llegadas'))),
 @('c_com','🏝️','Kame House',@(@('general','💬','general'),@('capturas','📸','fotos-y-clips'),@('memes','😂','memes'),@('teorias','🍥','dragon-ball'))),
 @('c_juego','🥊','Torneo Mundial',@(@('guia','📖','guía'),@('guerreros','🥋','tu-guerrero'),@('pelea','⚔️','buscar-pelea'),@('ideas','💡','sugerencias'))),
 @('c_voz','⏳','Sala del Tiempo',@(@('voz1','🍵','Kame House'),@('voz2','🔥','Entrenamiento'),@('voz3','🏆','Torneo'),@('duo','💥','Fusión de dos'),@('afk','😇','Otro Mundo'))),
 @('c_tickets','🎫','Tickets',@()),
 @('c_cap','🧪','Capsule Corp',@(@('lab','🔬','laboratorio'),@('vozlab','🎧','Laboratorio'))),
 @('c_staff','⚖️','Palacio de Zeno',@(@('staff','🛡️','staff'),@('casos','📕','casos'),@('archivo','🗃️','archivo'),@('vozstaff','🎧','Reunión'))))
$can=@(Api GET "/guilds/$G/channels" | % { $_ }); $orden=@(); $i=0; $bien=0; $quedan=0
foreach($q in $plan){ $lista=@(); if($q[0]){ $lista+=,@($q[0],"$($q[1]) $(Talla $q[2])"); $orden+=@{id=$C.($q[0]);position=$i}; $i++ }; $n=0
  foreach($x in $q[3]){ $lista+=,@($x[0],"$($x[1])┃$($x[2])"); $orden+=@{id=$C.($x[0]);position=$n}; $n++ }
  foreach($x in $lista){ $id=$C.($x[0]); $e=$can | ? { $_.id -eq $id }; $o=@{}; if($e.name -cne $x[1]){ $o.name=$x[1] }; if(-not $q[0] -and $e.parent_id){ $o.parent_id=$null }; if($o.Count){ try{ [void](Api PATCH "/channels/$id" $o); $bien++ }catch{ $quedan++; "espera: $($x[1]) $($_.ErrorDetails.Message)" } } } }
"cambiados $bien, pendientes $quedan"
try{ [void](Api PATCH "/guilds/$G/channels" $orden); 'orden puesto' }catch{ "orden: $($_.ErrorDetails.Message)" }
$t=@(Api GET "/guilds/$G/channels" | % { $_ }); $t | ? { -not $_.parent_id -and $_.type -ne 4 } | Sort position | % { "- $($_.name)  reglas:$($_.permission_overwrites.Count)" }; foreach($k in ($t | ? { $_.type -eq 4 } | Sort position)){ $k.name; $t | ? { $_.parent_id -eq $k.id } | Sort type,position | % { "   $($_.name)" } }
