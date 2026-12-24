param([string]$d,[string]$sal)
Add-Type -AssemblyName System.Drawing
function Abrir($n){ [Drawing.Image]::FromFile("$d\$n.png") }
function Lienzo($w,$h){ $b=New-Object Drawing.Bitmap $w,$h; $g=[Drawing.Graphics]::FromImage($b); $g.InterpolationMode='HighQualityBicubic'; $g.SmoothingMode='AntiAlias'; $g.PixelOffsetMode='HighQuality'; @($b,$g) }
function Pon($g,$i,$x,$y,$w,$h,$sx,$sy,$sw,$sh){ $g.DrawImage($i,(New-Object Drawing.Rectangle $x,$y,$w,$h),$sx,$sy,$sw,$sh,'Pixel') }
function Velo($g,$a,$x,$y,$w,$h){ $q=New-Object Drawing.SolidBrush ([Drawing.Color]::FromArgb($a,3,12,12)); $g.FillRectangle($q,$x,$y,$w,$h); $q.Dispose() }
$altar=Abrir 'altar'; $aro=Abrir 'shenaro'; $bolas=Abrir 'letras'; $logo=Abrir 'logo3'
# icono: Discord lo recorta en circulo, por eso el dragon queda metido hacia el centro
$b,$g=Lienzo 512 512
Pon $g $altar 0 0 512 512 900 0 370 370
Velo $g 120 0 0 512 512
Pon $g $aro 56 14 400 475 0 0 512 608
Pon $g $bolas 154 224 158 158 428 779 140 140
$b.Save("$sal\icono.png"); $g.Dispose()
# portada de bienvenida
$b,$g=Lienzo 1400 560
Pon $g $altar 0 0 1400 560 0 34 1688 675
Velo $g 90 0 0 1400 560
Pon $g $logo 210 35 980 490 0 0 1024 512
$b.Save("$sal\bienvenida.png"); $g.Dispose()
# portada de la guia: el altar con las esferas
$b,$g=Lienzo 1400 440
Pon $g $altar 0 0 1400 440 144 230 1400 440
$b.Save("$sal\guia.png"); $g.Dispose()
$altar,$aro,$bolas,$logo | % { $_.Dispose() }
