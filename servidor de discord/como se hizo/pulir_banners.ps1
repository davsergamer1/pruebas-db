param(
    [string]$Entrada = (Join-Path $PSScriptRoot '../arte'),
    [Parameter(Mandatory=$true)][string]$Salida
)
$ErrorActionPreference = 'Stop'
Add-Type -AssemblyName System.Drawing
if ($PSVersionTable.PSVersion.Major -ge 7) {
    Add-Type -Path (Join-Path $PSScriptRoot 'PulirBanners.cs') -ReferencedAssemblies @(
        [Drawing.Bitmap].Assembly.Location, [Drawing.Color].Assembly.Location,
        (Join-Path $PSHOME 'System.Private.Windows.GdiPlus.dll'),
        (Join-Path $PSHOME 'System.Private.Windows.Core.dll')
    )
} else {
    Add-Type -Path (Join-Path $PSScriptRoot 'PulirBanners.cs') -ReferencedAssemblies System.Drawing
}
New-Item -ItemType Directory -Force -Path $Salida | Out-Null
$colores = @{
    bienvenida=0xF6B849; reglas=0xE65348; anuncios=0xF3A83B; novedades=0xF6C34B
    rangos=0xB699F5; soporte=0x63C9A3; general=0x56C5A0; capturas=0x65BDF3
    memes=0xF4B74B; teorias=0xA78BEC; ingles=0x6FADFC; espanol=0xF39B48
    guia=0xEFB64A; guerreros=0xF49B40; pelea=0xEF5745; ideas=0x62CBA2
    lab=0x60B8ED; staff=0xBBA6F5; errores=0xE65348; roles=0xA790ED; verificar=0x6CCFAD
}
$archivos = Get-ChildItem -LiteralPath $Entrada -File -Filter '*.png' | Where-Object {
    $_.BaseName -eq 'bienvenida' -or $_.BaseName -match '^[ep]_.+'
} | Sort-Object Name
foreach ($archivo in $archivos) {
    $tema = $archivo.BaseName -replace '^[ep]_',''
    $color = if ($colores.ContainsKey($tema)) { $colores[$tema] } else { 0xEFB64A }
    $semilla = 0; foreach ($letra in $archivo.Name.ToCharArray()) { $semilla += [int]$letra }
    [PulirBanners]::Render($archivo.FullName, (Join-Path (Resolve-Path $Salida).Path $archivo.Name), $color, $semilla)
}
Write-Output ("Banners preparados: " + @($archivos).Count)
