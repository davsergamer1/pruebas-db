$dir = Split-Path $MyInvocation.MyCommand.Path
Add-Type -AssemblyName System.Drawing
function Lienzo($w,$h){ $b=New-Object Drawing.Bitmap $w,$h,([Drawing.Imaging.PixelFormat]::Format32bppArgb); $g=[Drawing.Graphics]::FromImage($b); $g.SmoothingMode='AntiAlias'; $g.PixelOffsetMode='HighQuality'; $g.InterpolationMode='HighQualityBicubic'; ,@($b,$g) }
function Pto($x,$y){ New-Object Drawing.PointF ([single]$x),([single]$y) }
function Col($a,$r,$g,$b){ [Drawing.Color]::FromArgb($a,$r,$g,$b) }
function Poli($g,$c,$pts){ $br=New-Object Drawing.SolidBrush $c; $g.FillPolygon($br,[Drawing.PointF[]]$pts); $br.Dispose() }
function Estrella($cx,$cy,$r,$rot=0){ $p=@(); for($i=0;$i -lt 10;$i++){ $a=-[math]::PI/2+$i*[math]::PI/5+$rot; $q=if($i%2){$r*0.42}else{$r}; $p+=Pto ($cx+[math]::Cos($a)*$q) ($cy+[math]::Sin($a)*$q) }; ,$p }
function Lineal($p0,$p1,$cols,$pos){ $b=New-Object Drawing.Drawing2D.LinearGradientBrush $p0,$p1,([Drawing.Color]::Black),([Drawing.Color]::White); $cb=New-Object Drawing.Drawing2D.ColorBlend; $cb.Colors=[Drawing.Color[]]$cols; $cb.Positions=[single[]]$pos; $b.InterpolationColors=$cb; $b.WrapMode='TileFlipXY'; ,$b }

# 1. Panel lateral: azul noche con borde inclinado y franjas del dogi. El borde va de x=880 (arriba) a x=560 (abajo)
$l=Lienzo 1024 1024; $b=$l[0]; $g=$l[1]
function X($y,$d){ 880-0.3125*$y+$d }
function Franja($d0,$d1,$c){ Poli $g $c @((Pto (X -2 $d0) -2),(Pto (X -2 $d1) -2),(Pto (X 1026 $d1) 1026),(Pto (X 1026 $d0) 1026)) }
$cuerpo=[Drawing.PointF[]]@((Pto -2 -2),(Pto (X -2 0) -2),(Pto (X 1026 0) 1026),(Pto -2 1026))
$br=Lineal (Pto 0 0) (Pto 0 1024) @((Col 248 24 48 122),(Col 250 15 30 84),(Col 252 7 13 42)) @(0,0.5,1)
$g.FillPolygon($br,$cuerpo)
$cam=New-Object Drawing.Drawing2D.GraphicsPath; $cam.AddPolygon($cuerpo); $g.SetClip($cam)
# lineas de velocidad paralelas al borde
$rnd=New-Object Random 5
for($i=0;$i -lt 26;$i++){ $d=-[math]::Pow($rnd.NextDouble(),1.5)*760-10; $w=2+$rnd.NextDouble()*26; $a=[int](7+$rnd.NextDouble()*15); $y0=$rnd.Next(-200,700); $y1=$y0+$rnd.Next(260,900)
 Poli $g (Col $a 120 170 255) @((Pto (X $y0 $d) $y0),(Pto (X $y0 ($d+$w)) $y0),(Pto (X $y1 ($d+$w*0.4)) $y1),(Pto (X $y1 ($d+$w*0.3)) $y1)) }
# esfera de cuatro estrellas enorme, apenas insinuada, cortada por la esquina
$cx=120;$cy=880;$r=330
$pg=New-Object Drawing.Drawing2D.GraphicsPath; $pg.AddEllipse([single]($cx-$r),[single]($cy-$r),[single]($r*2),[single]($r*2))
$pb=New-Object Drawing.Drawing2D.PathGradientBrush $pg; $pb.CenterPoint=Pto ($cx-90) ($cy-120); $pb.CenterColor=Col 62 255 168 60; $pb.SurroundColors=[Drawing.Color[]]@((Col 26 240 110 20)); $g.FillPath($pb,$pg)
$pen=New-Object Drawing.Pen (Col 70 255 150 50),3; $g.DrawPath($pen,$pg)
foreach($o in @(-78,-70),@(84,-62),@(-70,84),@(80,88)){ Poli $g (Col 70 190 40 14) (Estrella ($cx+$o[0]) ($cy+$o[1]) 58) }
$g.ResetClip()
Franja 0 9 (Col 255 6 10 30)
Franja 6 30 (Col 255 240 100 20)
Franja 30 38 (Col 255 255 196 44)
Franja 46 50 (Col 255 240 100 20)
$b.Save("$dir\panel.png"); $g.Dispose(); $b.Dispose()

# 2. Franja inclinada en blanco (se tine). 9 cortes: 60 px de cada lado
$l=Lienzo 512 128; $b=$l[0]; $g=$l[1]
Poli $g ([Drawing.Color]::White) @((Pto 42 2),(Pto 510 2),(Pto 470 126),(Pto 2 126))
$b.Save("$dir\franja.png"); $g.Dispose(); $b.Dispose()

# 3. Barra de 20 segmentos inclinados en blanco
$l=Lienzo 1024 64; $b=$l[0]; $g=$l[1]
for($i=0;$i -lt 20;$i++){ $x=$i*50.4; Poli $g ([Drawing.Color]::White) @((Pto ($x+18) 1),(Pto ($x+61) 1),(Pto ($x+43) 63),(Pto $x 63)) }
$b.Save("$dir\segmentos.png"); $g.Dispose(); $b.Dispose()

# 4. Logo: letra gruesa inclinada, fuego por dentro, borde azul; la O... no hay O: la esfera va detras de DB
$l=Lienzo 1024 460; $b=$l[0]; $g=$l[1]
function Letras($t,$tam,$x,$y,$cols){
 $gp=New-Object Drawing.Drawing2D.GraphicsPath; $ff=New-Object Drawing.FontFamily 'Impact'
 $gp.AddString($t,$ff,0,[single]$tam,(Pto 0 0),[Drawing.StringFormat]::GenericTypographic)
 $m=New-Object Drawing.Drawing2D.Matrix 1,-0.045,-0.24,1,([single]$x),([single]$y); $gp.Transform($m); $bb=$gp.GetBounds()
 foreach($s in @(30,(Col 255 8 14 44)),@(18,(Col 255 255 255 255)),@(9,(Col 255 20 42 120))){ $p=New-Object Drawing.Pen $s[1],([single]$s[0]); $p.LineJoin='Miter'; $p.MiterLimit=3; $g.DrawPath($p,$gp); $p.Dispose() }
 $br=Lineal (Pto 0 ($bb.Top)) (Pto 0 ($bb.Bottom)) $cols @(0,0.42,0.5,1)
 $g.FillPath($br,$gp) }
$fuego=@((Col 255 255 226 84),(Col 255 255 170 30),(Col 255 246 116 18),(Col 255 214 40 14))
Letras 'PRUEBAS' 212 70 34 $fuego
# esfera
$cx=560;$cy=346;$r=84
$g.FillEllipse((New-Object Drawing.SolidBrush (Col 255 8 14 44)),[single]($cx-$r-13),[single]($cy-$r-13),[single](2*$r+26),[single](2*$r+26))
$pg=New-Object Drawing.Drawing2D.GraphicsPath; $pg.AddEllipse([single]($cx-$r),[single]($cy-$r),[single]($r*2),[single]($r*2))
$pb=New-Object Drawing.Drawing2D.PathGradientBrush $pg; $pb.CenterPoint=Pto ($cx+20) ($cy+36); $pb.CenterColor=Col 255 255 190 60; $pb.SurroundColors=[Drawing.Color[]]@((Col 255 206 84 8)); $g.FillPath($pb,$pg)
foreach($o in @(-24,-26),@(27,-22),@(-27,24),@(24,28)){ Poli $g (Col 255 176 24 12) (Estrella ($cx+$o[0]) ($cy+$o[1]) 20) }
$g.TranslateTransform($cx-38,$cy-48); $g.RotateTransform(-38); $g.FillEllipse((New-Object Drawing.SolidBrush (Col 190 255 255 255)),-20,-8,40,17); $g.ResetTransform()
Letras 'DB' 196 720 252 $fuego
$b.Save("$dir\logo_db.png"); $g.Dispose(); $b.Dispose()

# 5. Fondo de pagina entera, sin deformar
$l=Lienzo 1024 450; $b=$l[0]; $g=$l[1]
$br=Lineal (Pto 0 0) (Pto 0 450) @((Col 255 22 44 114),(Col 255 14 28 80),(Col 255 7 13 42)) @(0,0.5,1)
$g.FillRectangle($br,0,0,1024,450)
$rnd=New-Object Random 9
for($i=0;$i -lt 40;$i++){ $x=$rnd.Next(-60,1150); $y0=$rnd.Next(-150,350); $h=$rnd.Next(120,420); $w=1+$rnd.NextDouble()*14; $a=[int](6+$rnd.NextDouble()*13)
 Poli $g (Col $a 120 170 255) @((Pto $x $y0),(Pto ($x+$w) $y0),(Pto ($x+$w*0.4-0.3125*$h) ($y0+$h)),(Pto ($x+$w*0.3-0.3125*$h) ($y0+$h))) }
$cx=930;$cy=400;$r=190
$pg=New-Object Drawing.Drawing2D.GraphicsPath; $pg.AddEllipse([single]($cx-$r),[single]($cy-$r),[single]($r*2),[single]($r*2))
$pb=New-Object Drawing.Drawing2D.PathGradientBrush $pg; $pb.CenterPoint=Pto ($cx-50) ($cy-70); $pb.CenterColor=Col 46 255 168 60; $pb.SurroundColors=[Drawing.Color[]]@((Col 20 240 110 20)); $g.FillPath($pb,$pg)
foreach($o in @(-46,-52),@(50,-46),@(-42,48),@(48,52)){ Poli $g (Col 46 190 40 14) (Estrella ($cx+$o[0]) ($cy+$o[1]) 33) }
$b.Save("$dir\pagina.png"); $g.Dispose(); $b.Dispose()
$l=Lienzo 1500 760; $b=$l[0]; $g=$l[1]; $g.Clear((Col 255 150 175 200)); $x=0
foreach($n in @('panel',0,0,700,760),@('logo_db',720,10,760,341),@('franja',740,360,400,60),@('segmentos',740,460,700,30)){ $i=[Drawing.Image]::FromFile("$dir\$($n[0]).png"); $g.DrawImage($i,$n[1],$n[2],$n[3],$n[4]); $i.Dispose() }
$b.Save("$dir\hoja_db.png"); $g.Dispose(); $b.Dispose(); 'listo'
