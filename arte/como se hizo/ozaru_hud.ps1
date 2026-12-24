# Ozaru que muerde y agarra la barra de vida: cabeza, colmillos sueltos, garra y placas. Dibujo en ozaru_hud.cs y garra_mano.cs
param([string]$Negro,[string]$Gris,[string]$Piel,[string]$Panel,[string]$Salida)
Add-Type -AssemblyName System.Drawing
Add-Type -ReferencedAssemblies System.Drawing -Path "$PSScriptRoot\ozaru_hud.cs","$PSScriptRoot\garra_mano.cs"
[OzHud]::Hoja($Negro,$Gris,$Piel,$Panel,"$Salida\ozaru_hud.png")
