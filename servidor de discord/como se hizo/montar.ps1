# Arma el servidor de Discord de ShenKai DB. Se puede repetir: lo que ya existe no se duplica.
param([string]$Dir)
$ErrorActionPreference='Stop'; Add-Type -AssemblyName System.Net.Http; [Net.ServicePointManager]::SecurityProtocol='Tls12'
$G='1585661069534175354'; $BOT='1585662098791465044'; $DUENO='512034895485337630'
$cli=New-Object Net.Http.HttpClient; $cli.DefaultRequestHeaders.TryAddWithoutValidation('Authorization','Bot '+[IO.File]::ReadAllText('C:\Users\usuario\.discord-pruebas-db\clave.txt').Trim()) | Out-Null; $cli.DefaultRequestHeaders.TryAddWithoutValidation('User-Agent','DiscordBot (https://discord.com, 1.0)') | Out-Null
function Pedir($m,$ruta,$obj,$img){ for($n=0;$n -lt 6;$n++){ $r=New-Object Net.Http.HttpRequestMessage (New-Object Net.Http.HttpMethod $m),"https://discord.com/api/v10$ruta"
    if($null -ne $obj){ $c=New-Object Net.Http.StringContent (ConvertTo-Json -InputObject $obj -Depth 12 -Compress),([Text.Encoding]::UTF8),'application/json'
      if($img){ $f=New-Object Net.Http.MultipartFormDataContent; $f.Add($c,'payload_json'); $a=New-Object Net.Http.ByteArrayContent (,[IO.File]::ReadAllBytes("$Dir\$img")); $a.Headers.ContentType=New-Object Net.Http.Headers.MediaTypeHeaderValue 'image/png'; $f.Add($a,'files[0]',$img); $r.Content=$f } else { $r.Content=$c } }
    $x=$cli.SendAsync($r).Result; $t=$x.Content.ReadAsStringAsync().Result
    if([int]$x.StatusCode -eq 429){ Start-Sleep -Milliseconds ([int](([double](ConvertFrom-Json $t).retry_after)*1000)+200); continue }
    if(-not $x.IsSuccessStatusCode){ throw "$m $ruta -> $([int]$x.StatusCode) $t" }
    if($t){ return (ConvertFrom-Json $t) } else { return } }
  throw "demasiados intentos: $ruta" }
function Intento($que,[scriptblock]$b){ try{ & $b | Out-Null; "OK  $que" }catch{ "NO  $que : $($_.Exception.Message)" } }

# ---------- roles, de mayor a menor ----------
$roles=@(
 @('zeno','👑 Zeno-sama · Creador',0xF2EBDC,$true,0), @('sacerdote','🔱 Gran Sacerdote · Admin',0xC4182A,$true,8208), @('angel','🪽 Ángel · Moderador',0x7FD6E8,$true,8192), @('kaioshin','🌌 Kaioshin · Ayudante',0xA98BE0,$true,0),
 @('capsule','🧪 Capsule Corp · Probador',0x4F9BE8,$true,0), @('campeon','🏆 Campeón del Torneo',0xE0523A,$true,0), @('cronista','🎥 Reportero Z · Contenido',0xE07AB0,$true,0),
 @('ui','🌀 Ultra Instinto',0xD5DCE6,$true,0), @('blue','🔵 Super Saiyan Blue',0x2FB4F0,$true,0), @('god','🔴 Super Saiyan God',0xE8405A,$true,0), @('ssj3','⚡ Super Saiyan 3',0xF0C83C,$true,0), @('ssj','🟡 Super Saiyan',0xF5DD70,$true,0), @('z','🐉 Guerrero Z',0x3FA66B,$true,0))
$ya=@(Pedir GET "/guilds/$G/roles" | % { $_ }); $IDR=@{}
foreach($r in $roles){ $e=$ya | ? { $_.name -eq $r[1] } | Select -First 1; if(-not $e){ $e=Pedir POST "/guilds/$G/roles" @{name=$r[1];color=$r[2];hoist=$r[3];permissions="$($r[4])";mentionable=$false} }; $IDR[$r[0]]=$e.id }
$n=$roles.Count; Intento 'jerarquia de roles' { $k=@(); for($i=0;$i -lt $n;$i++){ $k+=@{id=$IDR[$roles[$i][0]];position=$n-$i} }; Pedir PATCH "/guilds/$G/roles" $k }
Intento 'rol de creador para el dueno' { Pedir PUT "/guilds/$G/members/$DUENO/roles/$($IDR.zeno)" @{} }

# ---------- permisos por canal ----------
$VER=1024L; $ESC=2048L+(1L -shl 35)+(1L -shl 36)+(1L -shl 38); $VOZ=1048576L
function Regla($id,$tipo,$si,$no){ @{id=$id;type=$tipo;allow="$si";deny="$no"} }
$lectura=@((Regla $G 0 0 $ESC),(Regla $BOT 1 ($VER+2048+16384+32768) 0),(Regla $IDR.zeno 0 $ESC 0),(Regla $IDR.sacerdote 0 $ESC 0))
$staff=@((Regla $G 0 0 ($VER+$VOZ)),(Regla $BOT 1 ($VER+$VOZ+2048) 0)); foreach($q in 'zeno','sacerdote','angel','kaioshin'){ $staff+=Regla $IDR[$q] 0 ($VER+$VOZ) 0 }
$prueba=$staff+@(,(Regla $IDR.capsule 0 ($VER+$VOZ) 0))

# ---------- categorias y canales ----------  clave, tipo, nombre, tema, espera
$plan=@(
 @{k='c_info';n='🏯 TEMPLO DE KAMI';p=$lectura;h=@(@('bienvenida',0,'🐉・bienvenida','Aquí empieza tu entrenamiento.',0),@('reglas',0,'📜・reglas','Léelas antes de hablar.',0),@('anuncios',0,'📢・anuncios','Lo importante del juego y del servidor.',0),@('novedades',0,'✨・novedades','Lo nuevo de cada versión del juego.',0),@('rangos',0,'👑・rangos','Quién es quién y cómo se sube.',0),@('llegadas',0,'🚪・llegadas','Los guerreros que van entrando.',0))},
 @{k='c_com';n='🏝️ KAME HOUSE';p=@();h=@(@('general',0,'💬・general','Para hablar de todo.',0),@('capturas',0,'📸・capturas-y-clips','Tus mejores fotos y peleas.',0),@('memes',0,'😂・memes','Con respeto.',0),@('teorias',0,'🍥・dragon-ball','Series, películas, manga y teorías. Avisa si cuentas algo nuevo.',0))},
 @{k='c_juego';n='🥊 TORNEO MUNDIAL';p=@();h=@(@('guia',0,'📖・guía','Controles y primeros pasos.',0),@('guerreros',0,'🥋・tu-guerrero','Enseña el personaje que creaste.',0),@('pelea',0,'⚔️・buscar-pelea','Encuentra rival o equipo.',10),@('ideas',0,'💡・sugerencias','Una idea por mensaje.',30),@('errores',0,'🐛・errores','Cuéntanos qué falló.',15))},
 @{k='c_cap';n='🧪 CAPSULE CORP';p=$prueba;h=@(@('lab',0,'🔬・laboratorio','Lo que hay que probar antes que nadie. No se comparte fuera.',0),@('vozlab',2,'🔬 Laboratorio','',0))},
 @{k='c_staff';n='⚖️ PALACIO DE ZENO';p=$staff;h=@(@('staff',0,'🛡️・staff','Solo para el equipo.',0),@('casos',0,'📕・casos','Avisos y sanciones: quién, qué pasó y qué se hizo.',0),@('vozstaff',2,'🛡️ Reunión','',0))},
 @{k='c_voz';n='⏳ SALA DEL TIEMPO';p=@();h=@(@('voz1',2,'🏝️ Kame House','',0),@('voz2',2,'⏳ Entrenamiento','',0),@('voz3',2,'🥊 Torneo','',0),@('duo',2,'💥 Fusión (2)','',2),@('afk',2,'😇 Otro Mundo','',0))})
$can=@(Pedir GET "/guilds/$G/channels" | % { $_ }); $IDC=@{}
# lo que traia el servidor se aprovecha: se renombra, no se borra
$viejo=@{c_com='1585661070838735039';c_voz='1585661070838735040';general='1585661070838735041';voz1='1585661070838735042'}
$pos=0
foreach($q in $plan){ $e=$can | ? { $_.name -eq $q.n -and $_.type -eq 4 } | Select -First 1; if($e){ $IDC[$q.k]=$e.id }elseif($viejo[$q.k]){ Pedir PATCH "/channels/$($viejo[$q.k])" @{name=$q.n} | Out-Null; $IDC[$q.k]=$viejo[$q.k] }else{ $IDC[$q.k]=(Pedir POST "/guilds/$G/channels" @{name=$q.n;type=4;permission_overwrites=@($q.p)}).id }
  foreach($h in $q.h){ $o=@{name=$h[2];parent_id=$IDC[$q.k]}; $per=$q.p; if($h[0] -eq 'guia'){ $per=$lectura }; if($h[0] -eq 'afk'){ $per=@(,(Regla $G 0 0 2097152)) }
    if($h[1] -eq 0){ $o.topic=$h[3]; $o.rate_limit_per_user=$h[4] }elseif($h[4]){ $o.user_limit=$h[4] }
    $e=$can | ? { $_.name -eq $h[2] -and $_.type -eq $h[1] } | Select -First 1; if($e){ $IDC[$h[0]]=$e.id }elseif($viejo[$h[0]]){ Pedir PATCH "/channels/$($viejo[$h[0]])" $o | Out-Null; $IDC[$h[0]]=$viejo[$h[0]] }else{ $o.type=$h[1]; if(@($per).Count){ $o.permission_overwrites=@($per) }; $IDC[$h[0]]=(Pedir POST "/guilds/$G/channels" $o).id } } }
Intento 'orden de los canales' { $k=@(); $i=0; foreach($q in $plan){ $k+=@{id=$IDC[$q.k];position=$i}; $i++; $j=0; foreach($h in $q.h){ $k+=@{id=$IDC[$h[0]];position=$j}; $j++ } }; Pedir PATCH "/guilds/$G/channels" $k }

# ---------- ajustes ----------
Intento 'icono y ajustes' { Pedir PATCH "/guilds/$G" @{icon='data:image/png;base64,'+[Convert]::ToBase64String([IO.File]::ReadAllBytes("$Dir\icono.png"));default_message_notifications=1;explicit_content_filter=2;verification_level=1;system_channel_id=$IDC.llegadas;system_channel_flags=4;afk_channel_id=$IDC.afk;afk_timeout=900} }
Intento 'foto del bot' { Pedir PATCH '/users/@me' @{avatar='data:image/png;base64,'+[Convert]::ToBase64String([IO.File]::ReadAllBytes("$Dir\icono.png"))} }
Intento 'quitar @everyone a los miembros' { $e=Pedir GET "/guilds/$G/roles" | % { $_ } | ? { $_.id -eq $G }; $p=[long]$e.permissions; if($p -band 131072L){ Pedir PATCH "/guilds/$G/roles/$G" @{permissions="$($p -band (-bnot 131072L))"} } }
$libre=@($IDR.zeno,$IDR.sacerdote,$IDR.angel); $reg=@(Pedir GET "/guilds/$G/auto-moderation/rules" | % { $_ } | % { $_.name })
foreach($a in @(@{name='Anti spam';trigger_type=3},@{name='Menciones en masa';trigger_type=5;trigger_metadata=@{mention_total_limit=5}},@{name='Insultos fuertes';trigger_type=4;trigger_metadata=@{presets=@(2,3)}},@{name='Invitaciones a otros servidores';trigger_type=1;trigger_metadata=@{keyword_filter=@('*discord.gg/*','*discord.com/invite/*')}})){ if($reg -contains $a.name){ continue }; $a.event_type=1; $a.enabled=$true; $a.exempt_roles=$libre; $a.actions=@(@{type=1;metadata=@{custom_message='Mensaje bloqueado por las reglas del servidor.'}}); Intento "filtro: $($a.name)" { Pedir POST "/guilds/$G/auto-moderation/rules" $a } }

# ---------- textos ----------
$JADE=0x2E8B57; $RUBI=0xB5182B; $HUESO=0xEDE6D6
function M($k){ "<#$($IDC[$k])>" }; function Ro($k){ "<@&$($IDR[$k])>" }
function Publica($k,$embeds,$img){ $h=@(Pedir GET "/channels/$($IDC[$k])/messages?limit=20" | % { $_ } | ? { $_.author.id -eq $BOT -and $_.type -eq 0 }); if($h.Count){ return "ya habia mensaje en $k" }; Intento "mensaje en $k" { Pedir POST "/channels/$($IDC[$k])/messages" @{embeds=@($embeds);allowed_mentions=@{parse=@()}} $img } }
Publica 'bienvenida' @(@{title='Bienvenido al Templo de Kami, guerrero';color=$JADE;image=@{url='attachment://bienvenida.png'};description="Este es el servidor de **ShenKai DB**, un juego de Dragon Ball en Roblox que estamos construyendo poco a poco.`n`nCrea tu guerrero, entrena, transfórmate y reúne las siete esferas para llamar a Shenlong."},
 @{color=$HUESO;title='Por dónde empezar';description="📜 Lee las $(M 'reglas')`n📖 Aprende los controles en la $(M 'guia')`n👑 Mira cómo se sube en $(M 'rangos')`n🥋 Enseña tu personaje en $(M 'guerreros')`n💬 Y saluda en $(M 'general')"},
 @{color=$RUBI;description="**El juego sigue en pruebas.** Todavía no hay enlace público; cuando se abra, lo sabrás en $(M 'anuncios')."}) 'bienvenida.png'
Publica 'reglas' @(@{title='El código del guerrero';color=$RUBI;description="**1. Respeto ante todo.** Nada de insultos, acoso ni discriminación.`n`n**2. Sin spam.** Ni mensajes repetidos, ni menciones en masa, ni publicidad de otros servidores.`n`n**3. Contenido para todos.** Nada sexual, sangriento ni ilegal.`n`n**4. Cada cosa en su canal.** Las ideas en $(M 'ideas') y los fallos en $(M 'errores').`n`n**5. Pelea limpio.** Nada de trampas ni de aprovechar errores del juego. Si encuentras uno, repórtalo.`n`n**6. Cuida tu cuenta.** No compartas contraseñas ni datos personales. El equipo **nunca** te los va a pedir.`n`n**7. Sin spoilers por sorpresa.** Si cuentas algo reciente, avisa y ocúltalo.`n`n**8. La edad mínima es la de Discord:** 13 años, o más si tu país lo pide."},
 @{title='Si alguien las rompe';color=$HUESO;description="Primero, un aviso. Después, silencio por un tiempo. Si sigue, fuera del servidor. Las faltas graves van directo a lo último.`n`n¿Problemas con alguien? Escríbele a un $(Ro 'angel') o a un $(Ro 'sacerdote')."}) $null
Publica 'rangos' @(@{title='El equipo';color=$RUBI;description="$(Ro 'zeno')`nCrea el juego y tiene la última palabra.`n`n$(Ro 'sacerdote')`nDirige el servidor.`n`n$(Ro 'angel')`nCuida el chat y hace cumplir las reglas.`n`n$(Ro 'kaioshin')`nGuía a los nuevos y resuelve dudas."},
 @{title='Reconocimientos';color=$HUESO;description="$(Ro 'capsule')`nPrueba las novedades antes que nadie.`n`n$(Ro 'campeon')`nGanó un torneo del servidor.`n`n$(Ro 'cronista')`nHace videos, clips o dibujos del juego."},
 @{title='El camino del guerrero';color=$JADE;description="$(Ro 'ui')`n$(Ro 'blue')`n$(Ro 'god')`n$(Ro 'ssj3')`n$(Ro 'ssj')`n$(Ro 'z')`n`nSe sube participando, ayudando y reportando errores. Los rangos los entrega el equipo: pedirlos no los acerca."}) $null
Publica 'guia' @(@{title='Guía del guerrero';color=$JADE;image=@{url='attachment://guia.png'};description="**1. Crea tu personaje.** Elige raza, cuerpo, pelo y ropa. Cada raza tiene sus ventajas y sus puntos débiles.`n**2. Entrena.** Pelea para ganar experiencia. Cada 5 niveles ganas +2 en todas las estadísticas.`n**3. Desbloquea técnicas y transformaciones** al subir de nivel.`n**4. Busca las 7 esferas** con el radar de la pantalla y llama a Shenlong en su altar."},
 @{title='Controles básicos (PC)';color=$HUESO;description="``G``  Transformarte: un toque es al instante; mantenida, con la escena completa`n``N``  Quitar o poner el aura`n``Alt``  Fijar la cámara`n``M``  Menú: técnicas, estadísticas, progreso y controles`n`nLas teclas de tus técnicas salen a la derecha de la pantalla, y puedes cambiarlas en ``M`` > Controles."}) 'guia.png'
Publica 'anuncios' @(@{title='Se abre el templo';color=$RUBI;description="Este es el servidor oficial de **ShenKai DB**.`n`nEl juego sigue en pruebas y aquí contaremos cada avance. Las ideas de $(M 'ideas') y los fallos de $(M 'errores') los lee el equipo."}) $null
Publica 'novedades' @(@{title='Últimos cambios · versión 699';color=$JADE;description="**Barra de vida nueva:** las garras del Ozaru la agarran por las dos puntas y aprietan cuando te golpean.`n**Shenlong rehecho:** verde, con su escena, su voz y su rugido.`n**Choque de poderes** entre rayos, cada uno con su color.`n**Menú nuevo** con el dragón y las siete esferas.`n**Super Saiyan 3** con la melena que se merece."}) $null
Publica 'ideas' @(@{title='Cómo proponer una idea';color=$JADE;description="Una idea por mensaje: **qué** te gustaría y **por qué** haría mejor el juego.`n`nSi te gusta la de otro, reacciona con 👍. Las más votadas se miran primero."}) $null
Publica 'errores' @(@{title='Cómo reportar un error';color=$RUBI;description="Copia esto y rellénalo:`n``````¿Qué pasó?`n¿Qué estabas haciendo?`n¿PC, celular o consola?`n¿Pasa siempre o solo a veces?``````Si tienes captura o video, mejor. Y si es una trampa que da ventaja, no la expliques aquí: escríbele a un $(Ro 'sacerdote')."}) $null
Publica 'lab' @(@{title='Laboratorio';color=0x4F9BE8;description='Aquí van las versiones por probar. Di qué probaste, en qué equipo y cómo salió. Lo que se ve aquí no se comparte fuera.'}) $null
Publica 'staff' @(@{title='Notas para el equipo';color=$HUESO;description="**Dar un rango:** clic derecho en la persona > Roles.`n**Nuevos:** su primer rango es $(Ro 'z').`n**Sanciones:** anótalas en $(M 'casos') con el motivo.`n**Nadie** pide contraseñas ni códigos a un miembro, nunca."}) $null

ConvertTo-Json @{servidor=$G;roles=$IDR;canales=$IDC} | Out-File "$Dir\ids.json" -Encoding utf8
'--- resultado'; Pedir GET "/guilds/$G/roles" | % { $_ } | Sort position -Descending | % { "rol $($_.position) $($_.name) perm:$($_.permissions)" }
$t=@(Pedir GET "/guilds/$G/channels" | % { $_ }); foreach($c1 in ($t | ? { $_.type -eq 4 } | Sort position)){ $c1.name; $t | ? { $_.parent_id -eq $c1.id } | Sort type,position | % { "   $($_.name)  reglas:$(@($_.permission_overwrites).Count)" } }
