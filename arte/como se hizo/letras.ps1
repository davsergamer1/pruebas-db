# Letra tallada (puntas abiertas), placas de esquina oriental, esferas de 1 a 7 estrellas y logo con Shenlong. El dibujo esta en letras.cs
param([string]$Salida,[string]$Arte)
Add-Type -AssemblyName System.Drawing
Add-Type -ReferencedAssemblies System.Drawing -TypeDefinition ([IO.File]::ReadAllText("$PSScriptRoot\letras.cs"))
$t=[Shen]::Hoja("$Salida\letras.png","$Arte\escama.png","$Arte\garra.png"); [IO.File]::WriteAllText("$Salida\letras.txt",$t,(New-Object Text.UTF8Encoding $false))
[Shen]::Logo("$Salida\logo3.png","$Arte\escama.png","$Arte\shenruge.png")
foreach($n in 'letras','logo3'){ $a=[Drawing.Image]::FromFile("$Salida\$n.png"); $m=New-Object Drawing.Bitmap $a.Width,$a.Height; $g=[Drawing.Graphics]::FromImage($m); $g.Clear([Drawing.Color]::FromArgb(30,34,33)); $g.DrawImage($a,0,0,$a.Width,$a.Height); $g.Dispose(); $m.Save("$Salida\ver_$n.png"); $a.Dispose(); $m.Dispose() }
$t
