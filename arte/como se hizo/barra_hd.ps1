$dir = Split-Path $MyInvocation.MyCommand.Path
Add-Type -ReferencedAssemblies System.Drawing -TypeDefinition @'
using System; using System.Drawing; using System.Drawing.Imaging; using System.Runtime.InteropServices;
public static class Barra {
 static double Hash(int x,int y,int s){ unchecked{ uint h=(uint)(x*374761393+y*668265263+s*1274126177); h=(h^(h>>13))*1274126177; h^=h>>16; return (h&0xffffff)/16777215.0; } }
 static double Ruido(double x,double y,int s){ int xi=(int)Math.Floor(x),yi=(int)Math.Floor(y); double u=x-xi,v=y-yi; u=u*u*(3-2*u); v=v*v*(3-2*v);
  double a=Hash(xi,yi,s),b=Hash(xi+1,yi,s),c=Hash(xi,yi+1,s),d=Hash(xi+1,yi+1,s); return (a+(b-a)*u)*(1-v)+(c+(d-c)*u)*v; }
 static double Fbm(double x,double y,int s){ double t=0,a=.5; for(int i=0;i<5;i++){ t+=a*Ruido(x,y,s+i); x*=2.03; y*=2.03; a*=.5; } return t/.97; }
 static double C01(double v){ return v<0?0:v>1?1:v; }
 static double Paso(double a,double b,double x){ x=C01((x-a)/(b-a)); return x*x*(3-2*x); }
 static double Poli(double[] p,double x,double y){ int n=p.Length/2; double d=1e18; bool dentro=false;
  for(int i=0,j=n-1;i<n;j=i++){ double ex=p[j*2]-p[i*2],ey=p[j*2+1]-p[i*2+1],wx=x-p[i*2],wy=y-p[i*2+1]; double t=C01((wx*ex+wy*ey)/(ex*ex+ey*ey)); double bx=wx-ex*t,by=wy-ey*t; d=Math.Min(d,bx*bx+by*by);
   if((p[i*2+1]>y)!=(p[j*2+1]>y) && x<(p[j*2]-p[i*2])*(y-p[i*2+1])/(p[j*2+1]-p[i*2+1])+p[i*2]) dentro=!dentro; }
  d=Math.Sqrt(d); return dentro?-d:d; }
 static double[] V(double x,double y,double w,double h){ double s=h*.37; return new double[]{x+s,y,x+w,y,x+w-s,y+h,x,y+h}; }
 static double[] vida=V(92,30,292,19), ki=V(84,55,230,11), xp=V(80,71,226,3.6);
 static double[] placa={76,25.5, 390.5,25.5, 380.2,53.5, 323,53.5, 313,79, 56,79};
 static double Aro(double x,double y){ double r=Math.Sqrt((x-39)*(x-39)+(y-45)*(y-45)); return Math.Max(r-43.5,33-r); }
 static double DPlaca(double x,double y){ double w=Math.Min(Poli(vida,x,y),Math.Min(Poli(ki,x,y),Poli(xp,x,y))); return Math.Max(Poli(placa,x,y),-w); }
 delegate double F(double x,double y);
 static void Sobre(double[] o,double r,double g,double b,double a){ a=C01(a); double na=a+o[3]*(1-a); if(na<=0) return; o[0]=(r*a+o[0]*o[3]*(1-a))/na; o[1]=(g*a+o[1]*o[3]*(1-a))/na; o[2]=(b*a+o[2]*o[3]*(1-a))/na; o[3]=na; }
 // metal pavonado: cepillado fino, bisel iluminado desde arriba a la izquierda y cantos gastados
 static double[] Metal(F f,double x,double y,double d,double bis,bool redondo){
  double h=.25, nx=(f(x+h,y)-f(x-h,y))/(2*h), ny=(f(x,y+h)-f(x,y-h))/(2*h);
  double cep=redondo? Ruido(Math.Atan2(y-45,x-39)*26,Math.Sqrt((x-39)*(x-39)+(y-45)*(y-45))*2.4,3) : Ruido(x*.09,y*3.2,3)*.65+Ruido(x*.4,y*6,9)*.35;
  double mugre=Fbm(x*.07,y*.12,21);
  double L=.155+.05*(1-C01((y-10)/80))+(cep-.5)*.055+(mugre-.5)*.11;
  if(redondo){ double an=Math.Atan2(y-45,x-39); L+=.13*Math.Pow(Math.Abs(Math.Cos(an+.85)),6); } else L+=.05*Math.Exp(-Math.Pow((x-y*.8-200)/46,2));
  double e=-d; double luz=-(nx*.45+ny*.89);
  double k=1-Paso(bis*.55,bis,e); if(k>0){ L+=k*(luz>0? luz*.42 : luz*.13); }
  double gasto=Paso(.56,.74,Fbm(x*.33,y*.45,40))*(1-Paso(.2,1.1,e)); L+=gasto*.34;
  L=C01(L); return new double[]{255*C01(L*1.07),255*L*.985,255*L*.90}; }
 static void Marco(double x,double y,double px,double[] o){
  double dp=DPlaca(x,y), fuera=Poli(placa,x,y-1.6);
  bool ventana=Poli(placa,x,y)<0&&dp>0;
  if(!ventana) Sobre(o,0,0,0,fuera<0?.62:.62*Math.Exp(-fuera*fuera/9));
  if(ventana){ // cristal: sombra por dentro, brillo arriba
   foreach(double[] v in new double[][]{vida,ki,xp}){ double d=Poli(v,x,y); if(d<0){ double alto=v[5]-v[1], t=(y-v[1])/alto; Sobre(o,0,0,0,.72*Math.Exp(d/(alto*.085))); Sobre(o,0,0,0,.34*Paso(.6,1,t));
     if(alto>5) Sobre(o,255,246,228,.25*(1-Paso(.16,.44,t))*Paso(.03,.11,t));
     if(v==ki){ double u=(x+.37*(y-v[1])-(84+.37*11))/(230-.37*11)*7; double r=Math.Abs(u-Math.Round(u))*32.3; if(Math.Round(u)>0&&Math.Round(u)<7){ Sobre(o,22,20,18,C01((1.25-r)/px+.5)); Sobre(o,150,140,122,.5*C01((.35-Math.Abs(u*32.3-Math.Round(u)*32.3+.85))/px+.5)); } } } } }
  double a=C01(.5-dp/px); if(a>0){ double[] c=Metal(DPlaca,x,y,dp,2.0,false); Sobre(o,c[0],c[1],c[2],a);
   double dv=Poli(vida,x,y); double hilo=C01((.5-Math.Abs(dv-1.75))/px+.5); Sobre(o,204,68,14,hilo*.92*a); }
 }
 static double[] Rampa(double[][] c,double v){ v=C01(v)*(c.Length-1); int i=Math.Min((int)v,c.Length-2); double t=v-i; return new double[]{c[i][0]+(c[i+1][0]-c[i][0])*t,c[i][1]+(c[i+1][1]-c[i][1])*t,c[i][2]+(c[i+1][2]-c[i][2])*t}; }
 static double[][] FUEGO={new double[]{6,40,14},new double[]{20,98,30},new double[]{56,164,46},new double[]{132,220,84},new double[]{232,255,206}};
 static double[][] SANGRE={new double[]{52,4,6},new double[]{128,12,12},new double[]{196,28,20},new double[]{240,84,58},new double[]{255,214,196}};
 static double[][] VIOLETA={new double[]{30,10,66},new double[]{82,30,158},new double[]{142,72,224},new double[]{204,150,250},new double[]{248,236,255}};
 static double[][] AZUL={new double[]{8,34,66},new double[]{22,88,144},new double[]{54,150,206},new double[]{132,212,242},new double[]{238,252,255}};
 // energia: corrientes alargadas que se doblan, con el frente encendido
 static void Energia(double x,double y,double w,double h,double px,double[][] c,int s,double[] o){
  double d=Poli(V(0,0,w,h),x,y); double a=C01(.5-d/px); if(a<=0) return; if(c==null){ Sobre(o,255,255,255,a); return; }
  double t=y/h, dob=Fbm(x*.03,y*.09,s)*9; double n=Fbm(x*.028+dob*.12,y*.34+dob*.5,s+7); double hilos=Math.Pow(1-Math.Abs(2*Fbm(x*.02,y*.26+dob*.35,s+13)-1),7);
  double v=.33+(n-.5)*.62+hilos*.30+.16*(1-Math.Pow(Math.Abs(2*t-1),2))-.12*t; double frente=w-(x+.37*y); v+=.75*Math.Exp(-frente/3.2)+.16*Math.Exp(-frente/26);
  double[] r=Rampa(c,v); Sobre(o,r[0],r[1],r[2],a); }
 static double[] chapa={7,1.2, 83,1.2, 77,18.8, 1,18.8};
 static double DChapa(double x,double y){ return Poli(chapa,x,y); }
 static void Chapa(double x,double y,double px,double[] o){ double d=DChapa(x,y); double a=C01(.5-d/px); if(a<=0) return; double[] c=Metal(DChapa,x,y,d,1.8,false); Sobre(o,c[0],c[1],c[2],a);
  double q=C01((-d-2.1)/px+.5); if(q>0){ double n=Fbm(x*.16,y*.5,60); double k=.86-.34*(y/20)+(n-.5)*.34; Sobre(o,214*k,74*k,18*k,q); Sobre(o,0,0,0,.4*q*Math.Exp((d+2.1)/1.1)); } }
 static void Guardar(string f,int W,int H,Action<double,double,double[]> pinta){
  byte[] q=new byte[W*H*4]; for(int j=0;j<H;j++) for(int i=0;i<W;i++){ double r=0,g=0,b=0,a=0; for(int k=0;k<4;k++){ double[] o=new double[4]; pinta(i+.25+.5*(k%2),j+.25+.5*(k/2),o); r+=o[0]*o[3]; g+=o[1]*o[3]; b+=o[2]*o[3]; a+=o[3]; }
   int z=(j*W+i)*4; if(a>0){ q[z]=(byte)C255(b/a); q[z+1]=(byte)C255(g/a); q[z+2]=(byte)C255(r/a); q[z+3]=(byte)C255(a/4*255); } }
  Bitmap m=new Bitmap(W,H,PixelFormat.Format32bppArgb); BitmapData bd=m.LockBits(new Rectangle(0,0,W,H),ImageLockMode.WriteOnly,PixelFormat.Format32bppArgb); Marshal.Copy(q,0,bd.Scan0,q.Length); m.UnlockBits(bd); m.Save(f,ImageFormat.Png); m.Dispose(); }
 static void Aura(double x,double y,double[] o){ double an=Math.Atan2(y,x), r=Math.Sqrt(x*x+y*y); double n=Fbm(x*3.2+9,y*1.7+r*2+9,90); double b=.98-.52*n-.10*Math.Max(0,y); Sobre(o,255,255,255,Math.Pow(1-Paso(b*.30,b,r),1.25)*(1-Paso(.86,1,Math.Max(Math.Abs(x),Math.Abs(y))))); }
 static double C255(double v){ return Math.Max(0,Math.Min(255,v+.5)); }
 public static void Todo(string dir){
  double S=2.56; Guardar(dir+"\\marco_vida.png",1024,268,delegate(double i,double j,double[] o){ Marco(i/S-8,j/S-2,.7/S,o); });
  double A=1024/292.0, B=1024/230.0, D=4;
  Guardar(dir+"\\energia.png",1024,1024,delegate(double i,double j,double[] o){
   if(j>=520&&j<587) Energia(i/A,(j-520)/A,292,19,.7/A,VIOLETA,113,o); else if(j>=596&&j<663) Energia(i/A,(j-596)/A,292,19,.7/A,AZUL,140,o); else if(j<67) Energia(i/A,j/A,292,19,.7/A,FUEGO,5,o); else if(j>=76&&j<143) Energia(i/A,(j-76)/A,292,19,.7/A,SANGRE,31,o);
   else if(j>=152&&j<201) Energia(i/B,(j-152)/B,230,11,.7/B,AZUL,77,o); else if(j>=216&&j<283) Energia(i/A,(j-216)/A,292,19,.7/A,null,0,o);
   else if(j>=292&&j<341) Energia(i/B,(j-292)/B,230,11,.7/B,null,0,o); else if(j>=360&&j<440&&i<336) Chapa(i/D,(j-360)/D,.7/D,o); else if(j>=356&&i>=360&&i<530) Aura((i-445)/85,(j-436)/76,o); }); }
}
'@
[Barra]::Todo($dir)
# muestra armada
$b=New-Object Drawing.Bitmap 1040,560; $g=[Drawing.Graphics]::FromImage($b); $g.InterpolationMode='HighQualityBicubic'; $g.Clear([Drawing.Color]::FromArgb(255,120,150,120))
$e=[Drawing.Image]::FromFile("$dir\energia.png"); $m=[Drawing.Image]::FromFile("$dir\marco_vida.png"); $S=2.56
function Pega($x,$y,$w,$h,$ry,$rh,$f){ $c=New-Object Drawing.RectangleF ([single](($x+8)*$S)),([single](($y+2)*$S)),([single]($w*$S)),([single]($h*$S)); $g.SetClip($c); $r=New-Object Drawing.RectangleF ([single](($x+8-$w*(1-$f))*$S)),$c.Y,$c.Width,$c.Height; $g.DrawImage($e,$r,(New-Object Drawing.RectangleF 0,$ry,1024,$rh),'Pixel'); $g.ResetClip() }
Pega 92 30 292 19 0 67 0.8; Pega 84 55 230 11 152 49 0.62
$g.DrawImage($m,0,0,1024,268); $g.DrawImage($e,0,290,1024,1024)
$b.Save("$dir\hoja_barra.png"); $g.Dispose(); $b.Dispose(); $e.Dispose(); $m.Dispose(); 'listo'
