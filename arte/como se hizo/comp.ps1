param([string]$s)
Add-Type -AssemblyName System.Drawing
$h=[Drawing.Image]::FromFile("$s\dragon\ozaru_hud.png"); $b=New-Object Drawing.Bitmap 1560,560; $g=[Drawing.Graphics]::FromImage($b); $g.InterpolationMode='HighQualityBicubic'; $g.Clear([Drawing.Color]::FromArgb(90,104,96)); $k=2.6
function Pon($x,$y,$w,$a,$sx,$sy,$sw,$sh){ $g.DrawImage($h,(New-Object Drawing.RectangleF ($x*$k),(($y+75)*$k),($w*$k),($a*$k)),(New-Object Drawing.RectangleF $sx,$sy,$sw,$sh),'Pixel') }
$X=131; $e=2.3; $w=1024/$e
Pon $X 62 $w (129/$e) 0 838 1024 129
Pon 60 (-60.6) 120 139 0 0 396 459
Pon ($X+14) 2 $w (64/$e) 0 700 1024 64
Pon $X (2+64/$e) $w (74/$e) 0 764 1024 74
Pon 60 (-60.6) 120 139 400 0 396 459
Pon 499 4 60.6 51.4 800 0 224 190
$b.Save("$s\comp.png"); $g.Dispose(); $h.Dispose()
