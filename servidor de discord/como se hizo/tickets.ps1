# Paso 3 del servidor: tickets y nombres de canales con estilo
param([string]$Dir)
$ErrorActionPreference='Stop'
$todo=[IO.File]::ReadAllText("$PSScriptRoot\paneles.ps1"); $m0=[IO.File]::ReadAllText("$PSScriptRoot\montar.ps1"); $a=$m0.IndexOf('$ErrorActionPreference'); . ([scriptblock]::Create($m0.Substring($a,$m0.IndexOf('# ---------- roles, de mayor')-$a)))
$ids=Get-Content "$Dir\ids.json" -Raw -Encoding UTF8 | ConvertFrom-Json; $IDR=@{}; $ids.roles.PSObject.Properties | % { $IDR[$_.Name]=$_.Value }; $IDC=@{}; $ids.canales.PSObject.Properties | % { $IDC[$_.Name]=$_.Value }
function M($k){ "<#$($IDC[$k])>" }; function Ro($k){ "<@&$($IDR[$k])>" }; function Regla($id,$tipo,$si,$no){ @{id=$id;type=$tipo;allow="$si";deny="$no"} }
$a=$todo.IndexOf('$JADE=0x2E8B57'); . ([scriptblock]::Create($todo.Substring($a,$todo.IndexOf("Panel 'bienvenida'")-$a)))
Add-Type -ReferencedAssemblies System.Drawing -Path "$PSScriptRoot\Pincel.cs"; (New-Object Pincel 'C:\Users\usuario\Bot Discord PRUEBASDB\arte').Portada('SOPORTE',4,"$Dir\p_soporte.png")

Intento 'el bot puede leer los tickets para guardarlos' { Pedir PATCH '/applications/@me' @{flags=557056} }
$VER=1024L; $VOZ=1048576L; $ESC=2048L+(1L -shl 35)+(1L -shl 36)+(1L -shl 38)
$lectura=@((Regla $G 0 0 $ESC),(Regla $BOT 1 ($VER+2048+16384+32768) 0),(Regla $IDR.zeno 0 $ESC 0),(Regla $IDR.sacerdote 0 $ESC 0))
$cerrada=@((Regla $G 0 0 ($VER+$VOZ)),(Regla $BOT 1 ($VER+$VOZ+2048+16384+32768+65536) 0))
$equipo=$cerrada+@((Regla $IDR.zeno 0 $VER 0),(Regla $IDR.sacerdote 0 $VER 0),(Regla $IDR.angel 0 $VER 0))
$can=@(Pedir GET "/guilds/$G/channels" | % { $_ })
if(-not $IDC.c_tickets){ $IDC.c_tickets=(Pedir POST "/guilds/$G/channels" @{name='⟡ 🎫 TICKETS ⟡';type=4;permission_overwrites=$cerrada}).id }
if(-not $IDC.archivo){ $IDC.archivo=(Pedir POST "/guilds/$G/channels" @{name='archivo';type=0;topic='Conversaciones de los tickets ya cerrados.';parent_id=$IDC.c_staff;permission_overwrites=$equipo}).id }
$IDC.soporte=$IDC.errores # el canal de errores pasa a ser la ventanilla de tickets
Intento 'soporte' { Pedir PATCH "/channels/$($IDC.soporte)" @{parent_id=$IDC.c_info;permission_overwrites=$lectura;rate_limit_per_user=0;topic='Errores, reportes y ayuda. Se abre una sala privada con el equipo.'} }
[IO.File]::WriteAllText("$Dir\ids.json",(ConvertTo-Json @{servidor=$G;app=$BOT;roles=$IDR;canales=$IDC}),(New-Object Text.UTF8Encoding $false))

# ---------- nombres ----------
$plan=@(
 @('c_info','⟡ 🏯 TEMPLO DE KAMI ⟡',@(@('bienvenida','🐉┃bienvenida'),@('reglas','📜┃reglas'),@('verificar','🔮┃la-prueba'),@('roles','🎭┃elige-tu-raza'),@('anuncios','📢┃anuncios'),@('novedades','✨┃novedades'),@('rangos','👑┃rangos'),@('soporte','🎫┃soporte'),@('llegadas','🚪┃llegadas'))),
 @('c_com','⟡ 🏝️ KAME HOUSE ⟡',@(@('general','💬┃general'),@('capturas','📸┃capturas-y-clips'),@('memes','😂┃memes'),@('teorias','🍥┃dragon-ball'))),
 @('c_juego','⟡ 🥊 TORNEO MUNDIAL ⟡',@(@('guia','📖┃guía'),@('guerreros','🥋┃tu-guerrero'),@('pelea','⚔️┃buscar-pelea'),@('ideas','💡┃sugerencias'))),
 @('c_voz','⟡ ⏳ SALA DEL TIEMPO ⟡',@(@('voz1','🏝️ Kame House'),@('voz2','⏳ Entrenamiento'),@('voz3','🥊 Torneo'),@('duo','💥 Fusión de dos'),@('afk','😇 Otro Mundo'))),
 @('c_tickets','⟡ 🎫 TICKETS ⟡',@()),
 @('c_cap','⟡ 🧪 CAPSULE CORP ⟡',@(@('lab','🔬┃laboratorio'),@('vozlab','🔬 Laboratorio'))),
 @('c_staff','⟡ ⚖️ PALACIO DE ZENO ⟡',@(@('staff','🛡️┃staff'),@('casos','📕┃casos'),@('archivo','🗃️┃archivo'),@('vozstaff','🛡️ Reunión'))))
$puesto=@(); $i=0; $bien=0
foreach($q in $plan){ $puesto+=@{id=$IDC[$q[0]];position=$i}; $i++; $n=$q[2].Count; $x=0
  foreach($h in @(,@($q[0],$q[1]))+$q[2]){ $nom=$h[1]; if($h[0] -ne $q[0]){ $voz=$h[0] -match '^voz|^duo|^afk'; $pre=if($x -eq 0){'╭'}elseif($x -eq $n-1){'╰'}else{'┊'}; if(-not $voz){ $ult=($x -eq $n-1) -or ($q[2][$x+1][0] -match '^voz'); $pre=if($x -eq 0){'╭'}elseif($ult){'╰'}else{'┊'}; $nom="$pre$nom" }; $puesto+=@{id=$IDC[$h[0]];position=$x}; $x++ }
    $ahora=($can | ? { $_.id -eq $IDC[$h[0]] }).name; if($ahora -ne $nom){ try{ Pedir PATCH "/channels/$($IDC[$h[0]])" @{name=$nom} | Out-Null; $bien++ }catch{ "NO  nombre $nom : $($_.Exception.Message)" } } } }
"OK  nombres cambiados: $bien"
Intento 'orden' { Pedir PATCH "/guilds/$G/channels" $puesto }

# ---------- paneles ----------
Panel 'soporte' $RUBI 'p_soporte.png' @((T "### ¿Algo salió mal?`nElige una opción, rellena el formulario y se abre **una sala privada** contigo y con el equipo."),(Fila @{type=2;style=4;custom_id='ticket:error';label='Error del juego';emoji=@{name='🐛'}} @{type=2;style=4;custom_id='ticket:reporte';label='Reportar a alguien';emoji=@{name='🚨'}} @{type=2;style=3;custom_id='ticket:ayuda';label='Necesito ayuda';emoji=@{name='🙋'}} @{type=2;style=2;custom_id='ticket:otro';label='Otra cosa';emoji=@{name='✉️'}}),$RAYA,(T "-# Un ticket a la vez por persona. Al terminar, el equipo guarda la conversación en su archivo privado. No escribas contraseñas ni datos personales."))
Panel 'verificar' $RUBI 'p_verificar.png' @((T "### Solo entran los de buen corazón`nShenlong te hará una pregunta sencilla. Si aciertas, recibes el rango $(Ro 'z') y se abre el resto del servidor.`n`nAl pasarla aceptas las $(M 'reglas')."),(Fila @{type=2;style=3;label='Pasar la prueba';custom_id='verificar';emoji=@{name='🐉'}}),(T "-# ¿No puedes pasar? Abre un ticket en $(M 'soporte')."))
Panel 'staff' $HUESO 'p_staff.png' @((T "**Tickets:** llegan solos a su categoría. **Atender** avisa de quién se encarga, **Cerrar** deja la sala en solo lectura y **Guardar y borrar** manda la conversación a $(M 'archivo').`n**Reportes:** no los ven los $(Ro 'kaioshin')."),$RAYA,(T "**Dar un rango:** clic derecho en la persona > Roles.`n**Nuevos:** el bot les da $(Ro 'z') al pasar la prueba. Si está apagado, dáselo a mano.`n**Sanciones:** anótalas en $(M 'casos') con el motivo.`n**Nadie** pide contraseñas ni códigos a un miembro, nunca."))
$t=@(Pedir GET "/guilds/$G/channels" | % { $_ }); foreach($c1 in ($t | ? { $_.type -eq 4 } | Sort position)){ $c1.name; $t | ? { $_.parent_id -eq $c1.id } | Sort type,position | % { "   $($_.name)" } }
