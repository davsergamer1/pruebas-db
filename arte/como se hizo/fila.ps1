param($r,$s)
Add-Type -ReferencedAssemblies System.Drawing -TypeDefinition @"
using System; using System.Drawing; using System.Drawing.Imaging; using System.Runtime.InteropServices;
public static class Fila {
 static byte[] Lee(string f,out int w,out int h){ using(var b=new Bitmap(f)){ w=b.Width;h=b.Height; var d=b.LockBits(new Rectangle(0,0,w,h),ImageLockMode.ReadOnly,PixelFormat.Format32bppArgb); var q=new byte[w*h*4]; Marshal.Copy(d.Scan0,q,0,q.Length); b.UnlockBits(d); return q; } }
 static double C(double v){return v<0?0:v>1?1:v;}
 static Bitmap De(byte[] q,int w,int h){ var b=new Bitmap(w,h,PixelFormat.Format32bppArgb); var d=b.LockBits(new Rectangle(0,0,w,h),ImageLockMode.WriteOnly,PixelFormat.Format32bppArgb); Marshal.Copy(q,0,d.Scan0,q.Length); b.UnlockBits(d); return b; }
 public static Bitmap Corta(string n,string g){ int w,h; var K=Lee(n,out w,out h); var G=Lee(g,out w,out h); double b0=0; for(int c=0;c<3;c++) b0+=G[(5*w+w-6)*4+c]-K[(5*w+w-6)*4+c]; var o=new byte[w*h*4];
  for(int i=0;i<w*h;i++){ int z=i*4; double d=0; for(int c=0;c<3;c++) d+=G[z+c]-K[z+c]; double a=C((1-d/b0-.12)/.7); double k=a>0?1/Math.Max(.4,a):0; for(int c=0;c<3;c++) o[z+c]=(byte)Math.Min(255,K[z+c]*k); o[z+3]=(byte)(a*255); } return De(o,w,h); }
 static double[][] J={new double[]{8,44,26},new double[]{30,168,84},new double[]{128,244,150},new double[]{238,255,220}};
 public static Bitmap Prende(Bitmap b){ int w=b.Width,h=b.Height; var d=b.LockBits(new Rectangle(0,0,w,h),ImageLockMode.ReadOnly,PixelFormat.Format32bppArgb); var q=new byte[w*h*4]; Marshal.Copy(d.Scan0,q,0,q.Length); b.UnlockBits(d);
  for(int i=0;i<w*h;i++){ int z=i*4; double R=q[z+2],V=q[z+1],B=q[z]; if(q[z+3]==0||R>1.7*V&&R>70) continue; double L=C((.35*R+.5*V+.15*B)/150)*3; int n=Math.Min(2,(int)L); double t=L-n; q[z+2]=(byte)(J[n][0]+(J[n+1][0]-J[n][0])*t); q[z+1]=(byte)(J[n][1]+(J[n+1][1]-J[n][1])*t); q[z]=(byte)(J[n][2]+(J[n+1][2]-J[n][2])*t); } return De(q,w,h); }
}
"@
$a=[Fila]::Corta("${r}1798072570121-0v1hs4.jpg","${r}1798072570864-zb0j1i.jpg"); $b=[Fila]::Corta("${r}1798072572247-xq6nga.jpg","${r}1798072571586-3tvif8.jpg")
$T=New-Object Drawing.Bitmap 3356,295; $g=[Drawing.Graphics]::FromImage($T); $g.SmoothingMode='AntiAlias'
# penacho
$px=3292;$py=161; $k=0; foreach($q in @(@(38,-58,.2),@(52,-40,.1),@(60,-20,0),@(22,-66,.3),@(56,-6,-.1),@(8,-60,.35),@(46,-50,.15))){ $ex=$px+$q[0];$ey=$py+$q[1]; $mx=$px+$q[0]*.45+14*$q[2]*3;$my=$py+$q[1]*.35+8; $p=New-Object Drawing.Drawing2D.GraphicsPath; $p.AddCurve([Drawing.PointF[]]@((New-Object Drawing.PointF ($px-14),($py+8)),(New-Object Drawing.PointF $mx,($my+3)),(New-Object Drawing.PointF $ex,$ey))); $p.AddCurve([Drawing.PointF[]]@((New-Object Drawing.PointF $ex,$ey),(New-Object Drawing.PointF ($mx-6),($my-3)),(New-Object Drawing.PointF ($px-16),($py)))); $br=New-Object Drawing.SolidBrush ([Drawing.Color]::FromArgb(255,14+5*$k,58+9*$k,34+5*$k)); $g.FillPath($br,$p); $k++ }
$g.DrawImage($b,(New-Object Drawing.Rectangle 1608,0,1688,295),0,155,1688,295,'Pixel')
$g.DrawImage($a,(New-Object Drawing.Rectangle 0,0,1609,295),0,155,1609,295,'Pixel'); $g.Dispose()
$L=[Fila]::Prende($T)
$O=New-Object Drawing.Bitmap 1024,1024; $g=[Drawing.Graphics]::FromImage($O); $g.InterpolationMode='HighQualityBicubic'; $g.PixelOffsetMode='HighQuality'; $at=New-Object Drawing.Imaging.ImageAttributes; $at.SetWrapMode('TileFlipXY'); $y=0
foreach($m in $T,$L){ foreach($x in 0,1678){ $g.DrawImage($m,(New-Object Drawing.Rectangle 0,$y,1024,180),$x,0,1678,295,'Pixel',$at); $y+=256 } }
$g.Dispose(); $O.Save("$s\dragon\shennada.png")
$H=New-Object Drawing.Bitmap 1100,1024; $g=[Drawing.Graphics]::FromImage($H); $g.Clear([Drawing.Color]::FromArgb(255,90,80,90)); $g.DrawImage($O,0,0,1024,1024); $H.Save("$s\dragon\ver.png")
