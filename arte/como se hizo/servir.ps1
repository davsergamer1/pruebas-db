$dir=$PSScriptRoot; $l=New-Object Net.HttpListener; $l.Prefixes.Add('http://localhost:8765/'); $l.Start(); $fin=(Get-Date).AddMinutes(2)
while((Get-Date) -lt $fin){ $a=$l.BeginGetContext($null,$null); while(-not $a.AsyncWaitHandle.WaitOne(1000)){ if((Get-Date) -ge $fin){ $l.Stop(); exit } }
 $c=$l.EndGetContext($a); $n=[IO.Path]::GetFileName($c.Request.Url.LocalPath)
 if($n -match '^\w+\.(png|luau)$' -and (Test-Path "$dir\$n")){ $b=[IO.File]::ReadAllBytes("$dir\$n"); $c.Response.ContentType='image/png'; $c.Response.ContentLength64=$b.Length; if($c.Request.HttpMethod -ne 'HEAD'){ $c.Response.OutputStream.Write($b,0,$b.Length) } } else { $c.Response.StatusCode=404 }
 $c.Response.Close() }
$l.Stop()
