# Garras del Ozaru en la barra de vida. Dibujo en garras.cs
param([string]$Piel,[string]$Panel,[string]$Salida,[string]$Previa)
Add-Type -AssemblyName System.Drawing
Add-Type -ReferencedAssemblies System.Drawing -Path "$PSScriptRoot\garras.cs"
$t=Get-Date; [Garras]::Hoja($Piel,$Panel,"$Salida\garras_hud.png"); [Garras]::Previa("$Salida\garras_hud.png",$Previa); "$(((Get-Date)-$t).TotalSeconds) s"
