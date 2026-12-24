# Colores de Shenlong: placas rubi y jade, chapa del nivel, logo y panel de vida sin naranja
param([string]$Arte, [string]$Logo, [string]$Salida)
Add-Type -AssemblyName System.Drawing
Add-Type -ReferencedAssemblies System.Drawing -TypeDefinition @'
using System; using System.Drawing; using System.Drawing.Imaging; using System.Runtime.InteropServices;
public class Joya {
  public static byte[] Lee(string f, out int w, out int h) {
    using (var o = new Bitmap(f)) { w = o.Width; h = o.Height;
      using (var b = o.Clone(new Rectangle(0,0,w,h), PixelFormat.Format32bppArgb)) {
        var d = b.LockBits(new Rectangle(0,0,w,h), ImageLockMode.ReadOnly, PixelFormat.Format32bppArgb);
        var r = new byte[w*h*4]; Marshal.Copy(d.Scan0, r, 0, r.Length); b.UnlockBits(d); return r; } } }
  public static void Guarda(byte[] p, int w, int h, string f) {
    using (var b = new Bitmap(w,h,PixelFormat.Format32bppArgb)) {
      var d = b.LockBits(new Rectangle(0,0,w,h), ImageLockMode.WriteOnly, PixelFormat.Format32bppArgb);
      Marshal.Copy(p, 0, d.Scan0, p.Length); b.UnlockBits(d); b.Save(f, ImageFormat.Png); } }
  static byte C(double v) { return (byte)Math.Max(0, Math.Min(255, v)); }
  // modo: 0 copia, 1 escama oscura -> rampa (a..b), 2 naranja -> color b segun su luz, 3 todo a marfil
  public static void Pasa(byte[] s, int sw, int sx, int sy, int w, int h, byte[] t, int tw, int tx, int ty, int modo, double[] a, double[] b, double gan) {
    for (int y=0;y<h;y++) for (int x=0;x<w;x++) {
      int i=((sy+y)*sw+sx+x)*4, j=((ty+y)*tw+tx+x)*4;
      double B=s[i],G=s[i+1],R=s[i+2]; byte A=s[i+3];
      if (modo==1 && G>=R && G>4) { // las escamas; el borde de cuerno (marron) no se toca
        double k=Math.Pow(Math.Min(1,(G-4)/gan),0.8);
        double v=1.12-0.3*y/h; // un poco mas de luz arriba
        R=(a[0]+(b[0]-a[0])*k)*v; G=(a[1]+(b[1]-a[1])*k)*v; B=(a[2]+(b[2]-a[2])*k)*v;
      } else if (modo==2 && R>60 && R>G*1.5 && R>B*2.0) {
        double sat=(R-B)/R, k=R/255.0, m=Math.Min(1,(sat-0.45)/0.25); if(m<0)m=0;
        R=R*(1-m)+b[0]*k*m; G=G*(1-m)+b[1]*k*m; B=B*(1-m)+b[2]*k*m;
      } else if (modo==4 && R-B>0.18*R && R>40) {
        double m=Math.Min(1,((R-B)/R-0.18)/0.5), k=R/255.0; // el logo: hueso intacto, el brochazo cambia de color
        R=R*(1-m)+b[0]*k*m; G=G*(1-m)+b[1]*k*m; B=B*(1-m)+b[2]*k*m;
      } else if (modo==3) {
        double l=(0.35*R+0.5*G+0.15*B)/255.0; l=Math.Min(1,l*1.12);
        R=246*l; G=232*l; B=204*l;
      }
      t[j]=C(B); t[j+1]=C(G); t[j+2]=C(R); t[j+3]=A;
    } }
}
'@
$w=0;$h=0
$nada=[double[]](0,0,0)
$t = New-Object byte[] (1024*1024*4)
$e=[Joya]::Lee("$Arte\escama.png",[ref]$w,[ref]$h); "escama $w x $h"
[Joya]::Pasa($e,$w,0,600,500,155,$t,1024,0,0,1,[double[]](34,4,9),[double[]](164,22,30),38)
[Joya]::Pasa($e,$w,512,600,500,155,$t,1024,512,0,1,[double[]](6,42,29),[double[]](44,150,90),38)
$n=[Joya]::Lee("$Arte\energia.png",[ref]$w,[ref]$h); "energia $w x $h"
[Joya]::Pasa($n,$w,0,360,336,80,$t,1024,0,180,2,$nada,[double[]](214,34,42),0)
$l=[Joya]::Lee($Logo,[ref]$w,[ref]$h); "logo $w x $h"
[Joya]::Pasa($l,$w,0,0,$w,[Math]::Min($h,700),$t,1024,0,300,4,$nada,[double[]](36,150,88),0)
[Joya]::Guarda($t,1024,1024,"$Salida\joya.png")
$p=[Joya]::Lee("$Arte\hud_guia.png",[ref]$w,[ref]$h); "panel $w x $h"
$q = New-Object byte[] $p.Length
[Joya]::Pasa($p,$w,0,0,$w,$h,$q,$w,0,0,2,$nada,[double[]](48,176,108),0)
[Joya]::Pasa($p,$w,0,304,$w,67,$q,$w,0,304,3,$nada,$nada,0)
[Joya]::Guarda($q,$w,$h,"$Salida\panel2.png")
# muestra sobre fondo oscuro
$m = New-Object System.Drawing.Bitmap 1024,1500
$g=[System.Drawing.Graphics]::FromImage($m); $g.Clear([System.Drawing.Color]::FromArgb(40,46,44))
$a=[System.Drawing.Image]::FromFile("$Salida\joya.png"); $b=[System.Drawing.Image]::FromFile("$Salida\panel2.png")
$g.DrawImage($a,0,0,1024,1024); $g.DrawImage($b,0,720,1024,1024); $g.Dispose()
$m.Save("$Arte\hoja_joya.png"); $a.Dispose(); $b.Dispose(); $m.Dispose()
