$dir = Split-Path $MyInvocation.MyCommand.Path
# dibujos HD de los ataques: explosion y humo animados (4x4), rayos de luz (2x2), onda y plasma. Reutiliza las funciones de barra_hd.ps1
$cs=[regex]::Match([IO.File]::ReadAllText("$dir\barra_hd.ps1"),"(?s)-TypeDefinition @'\r?\n(.*?)\r?\n'@").Groups[1].Value
$cs=$cs.Replace('for(int j=0;j<H;j++) for(int i=0;i<W;i++){','System.Threading.Tasks.Parallel.For(0,H,j=>{ for(int i=0;i<W;i++){').Replace('q[z+3]=(byte)C255(a/4*255); } }','q[z+3]=(byte)C255(a/4*255); } } });')
$extra=@"
 static double N3(double x,double y,double z,int s){ double f=Math.Floor(z),t=z-f; t=t*t*(3-2*t); return Ruido(x,y,s+(int)f*13)*(1-t)+Ruido(x,y,s+(int)f*13+13)*t; }
 static double Bol(double x,double y,double z,int s){ double v=0,a=.5,q=0; for(int k=0;k<5;k++){ v+=a*(1-Math.Abs(2*N3(x,y,z,s+k*101)-1)); q+=a; a*=.52; double nx=x*1.63-y*1.13,ny=x*1.13+y*1.63; x=nx+3.1; y=ny+7.7; z*=1.35; } return v/q; }
 static double Den(double u,double v,double t,int s,double R,double tur){ double wx=(N3(u*2.2+5,v*2.2,t*3,s+7)-.5)*.35,wy=(N3(u*2.2,v*2.2+9,t*3,s+9)-.5)*.35; double r=Math.Sqrt((u+wx)*(u+wx)+(v+wy)*(v+wy)); double b=Bol((u+wx)*2.5+20,(v+wy)*2.5+20,t*2.6,s); return R-r+(b-.62)*tur; }
 static void Celda(double i,double j,int n,double lado,out double u,out double v,out int k){ int cx=Math.Min(n-1,(int)(i/lado)),cy=Math.Min(n-1,(int)(j/lado)); k=cy*n+cx; u=((i-cx*lado)/lado-.5)*2; v=((j-cy*lado)/lado-.5)*2; }
 static double Wrap(double a){ while(a>Math.PI) a-=2*Math.PI; while(a<-Math.PI) a+=2*Math.PI; return a; }
 public static void Vfx(string dir){
  for(int w=0;w<2;w++){ int m=w; Guardar(dir+(m==0?"\\vfx_domo.png":"\\vfx_nucleo.png"),1024,1024,delegate(double i,double j,double[] o){ double u,v; int k; Celda(i,j,4,256,out u,out v,out k); double t=k/15.0,r=Math.Sqrt(u*u+v*v); if(r>.985) return; double th=Math.Atan2(v,u),c=u/Math.Max(r,.001),s=v/Math.Max(r,.001);
   double z=t*2.2; double borde=(Fbm(c*2.6+20,s*2.6+20+z,911)-.5), fino=(Bol(c*3.2+40,s*3.2+40,z+r*1.4,912)-.55);
   double R=.62+.14*Math.Sqrt(t)+borde*(.16+.16*t)+fino*(.10+.22*t);
   if(m==1) R=(.50+.05*Math.Sqrt(t))*(1-.75*Paso(.25,1,t))+borde*.12+fino*.10;
   double e=R-r; if(e<-.10) return;
   double nz=Math.Sqrt(Math.Max(0,1-r*r/(R*R+.0001))); double q=.35+.65*nz; double sx=u/q*1.5,sy=v/q*1.5; // la superficie se curva como una esfera
   double venas=Bol(sx+12,sy+12-z*.6,z*.8+3,913); double nub=Fbm(sx*1.7+60,sy*1.7+60-z,914);
   if(m==1){ double a1=Paso(-.02,.20,e); a1*=1-Paso(.55,1,t)*.9; Sobre(o,255,255,255,C01(a1)); return; }
   double a=Paso(-.025,.045,e); double hueco=-.4+1.35*Math.Pow(t,1.5); a*=Paso(hueco,hueco+.30,nub*.55+venas*.45+.25*(1-nz)); 
   double fila=Math.Exp(-Math.Max(0,e)/.055), L=.40+.42*Paso(.50,.80,venas)+.42*fila+.22*nz*(1-t); L*=1-.22*t; a*=1-Paso(.86,.98,r); L=Math.Max(.26,Math.Min(1,L)); Sobre(o,255*L,255*L,255*L,C01(a)); }); }
  Guardar(dir+"\\vfx_haz.png",512,512,delegate(double i,double j,double[] o){ double x=i/512,y=(j/512-.5)*2,d=Math.Abs(y); double res=0,bo=0,ll=0; for(int q=0;q<2;q++){ double xx=x-q,pe=q==0?1-x:x; double lado=y>0?40:0; bo+=pe*Fbm(xx*5+70+lado,2.3+d*1.2,921); ll+=pe*Ruido(xx*14+(d*5)+30+lado,d*2.5+9,922); res+=pe*Fbm(xx*4+40,y*7+40,923); }
   double ed=.56+.34*(bo-.4)+.22*(ll-.5)*d; double a=1-Paso(ed-.05,ed+.12,d); a*=1-Paso(.84,.98,d); double L=.52+.55*Paso(.38,.62,res)+.45*Math.Exp(-Math.Abs(d-ed)/.06); L=Math.Max(.42,Math.Min(1,L)); Sobre(o,255*L,255*L,255*L,C01(a)); });
 }
"@
$cs=$cs.Replace(' public static void Todo(',$extra+"`n public static void Todo(")
Add-Type -ReferencedAssemblies System.Drawing -TypeDefinition $cs
[Barra]::Vfx($dir)
$b=New-Object Drawing.Bitmap 1800,600; $g=[Drawing.Graphics]::FromImage($b); $g.Clear([Drawing.Color]::FromArgb(255,40,70,110)); $k=0
foreach($n in 'domo','nucleo','haz'){ $e=[Drawing.Image]::FromFile("$dir\vfx_$n.png"); $g.DrawImage($e,[int](($k%3)*600),[int]([math]::Floor($k/3)*600),596,596); $e.Dispose(); $k++ }
$b.Save("$dir\hoja_vfx3.png"); $g.Dispose(); $b.Dispose(); 'listo'
