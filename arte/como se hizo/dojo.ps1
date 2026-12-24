$dir = Split-Path $MyInvocation.MyCommand.Path
# tablillas de dojo, viga, tablones (madera.png) y pergamino con placas de laca (papel.png); reutiliza las funciones de barra_hd.ps1
$cs=[regex]::Match([IO.File]::ReadAllText("$dir\barra_hd.ps1"),"(?s)-TypeDefinition @'\r?\n(.*?)\r?\n'@").Groups[1].Value
$cs=$cs.Replace('for(int j=0;j<H;j++) for(int i=0;i<W;i++){','System.Threading.Tasks.Parallel.For(0,H,j=>{ for(int i=0;i<W;i++){').Replace('q[z+3]=(byte)C255(a/4*255); } }','q[z+3]=(byte)C255(a/4*255); } } });')
$extra=@"
 static double[][] MAD={new double[]{18,12,8},new double[]{54,34,21},new double[]{98,63,37},new double[]{146,100,60},new double[]{200,152,102}};
 static double Veta(double u,double v,int s){ double ku=30+Hash(s,1,5)*30,kv=20+Hash(s,2,5)*45,du=u-ku,dv=v-kv; double nudo=Math.Exp(-(du*du/170+dv*dv/26)); double w=v+Fbm(u*.016,v*.05,s)*17+nudo*7*(dv<0?-1:1);
  double an=.5+.5*Math.Sin(w*1.25+Fbm(u*.03,v*.2,s+3)*3); double fib=Ruido(u*.06,v*3.4,s+5); double L=.27+.17*an*an+.15*(fib-.5)+.24*(Fbm(u*.02,v*.09,s+9)-.5)-.12*Paso(.7,.8,Ruido(u*.045,v*2.1,s+11))-.16*Math.Exp(-(du*du/12+dv*dv/5)); return L; }
 delegate double Ve(double x,double y);
 static void Pieza(double[] p,Ve veta,double[][] ramp,double x,double y,double px,int s,double tosco,double quema,double[] o){
  F f=delegate(double a,double b){ return Poli(p,a,b)+(Ruido(a*.3,b*.3,s+20)-.5)*tosco+(Ruido(a*1.3,b*1.3,s+21)-.5)*tosco*.35; };
  double sm=Poli(p,x-.8,y-2.2); Sobre(o,0,0,0,sm<0?.5:.5*Math.Exp(-sm*sm/5));
  double d=f(x,y),a1=C01(.5-d/px); if(a1<=0) return; double e=-d,h=.3; double nx=(f(x+h,y)-f(x-h,y))/(2*h),ny=(f(x,y+h)-f(x,y-h))/(2*h); double L=veta(x,y);
  L-=quema*Math.Exp(-e/3.6)*(.55+.9*Fbm(x*.12,y*.12,s+30)); double luz=-(nx*.4+ny*.9); double k=1-Paso(.7,1.9,e); L+=k*(luz>0?luz*.30:luz*.10); double r2=Math.Exp(-Math.Pow((e-2.3)/.5,2)); L-=r2*.07;
  double[] c=Rampa(ramp,L); Sobre(o,c[0],c[1],c[2],a1); }
 static double[] TB={12,3,72,3,80,13,81,88,3,88,4,13}, PL={6,4,193,3,197,30,194,58,5,59,3,28};
 static void Tabla(double x,double y,double px,int s,double[] o){ Pieza(TB,delegate(double a,double b){return Veta(b,a,s);},MAD,x,y,px,s,1.5,.27,o);
  foreach(double hx in new double[]{28,56}){ double r=Math.Sqrt((x-hx)*(x-hx)+(y-10)*(y-10)); Sobre(o,205,160,112,.45*Math.Exp(-Math.Pow((r-3.1)/.5,2))*(y>10?1:.2)); Sobre(o,8,5,4,C01((2.6-r)/px+.5)); } }
 static void Brasa(double[] p,double x,double y,double px,int s,double[] o){ double d=Poli(p,x,y)+(Ruido(x*.3,y*.3,s+20)-.5)*1.5; double n=.45+.9*Fbm(x*.14,y*.14,s+40); double a=d<0?(.95*Math.Exp(d/1.3)+.55*Math.Exp(d/5))*n:Math.Exp(-d/.9); Sobre(o,255,255,255,a); }
 static double Seg(double x,double y,double ax,double ay,double bx,double by,out double t){ double ex=bx-ax,ey=by-ay; t=C01(((x-ax)*ex+(y-ay)*ey)/(ex*ex+ey*ey)); double qx=x-ax-ex*t,qy=y-ay-ey*t; return Math.Sqrt(qx*qx+qy*qy); }
 static void Cordon(double x,double y,double px,double[] o){ foreach(double hx in new double[]{28,56}){ double t,d=Seg(x,y,42,4,hx,30,out t); double a=C01((1.5-d)/px+.5); if(a>0){ double tr=.5+.5*Math.Sin((t*29.5+((x-42)*(hx>42?1:-1))*.9)*2.3); double v=255*(.52+.48*tr)*(1-.35*d/1.5); Sobre(o,v,v,v,a); }
   double q=Math.Sqrt((x-hx)*(x-hx)+(y-31)*(y-31)); double b=C01((2.9-q)/px+.5); if(b>0){ double v=255*(.95-.16*q+.12*Math.Sin((x+y)*2.4)); Sobre(o,v,v,v,b); } }
   double g=Math.Sqrt((x-42)*(x-42)+(y-4)*(y-4)); double c=C01((3.4-g)/px+.5); if(c>0){ double v=255*(.95-.14*g+.12*Math.Sin((x-y)*2.2)); Sobre(o,v,v,v,c); } }
 static double[] VG={2,2,318,2,318,12,2,12};
 static void Viga(double x,double y,double px,double[] o){ Pieza(VG,delegate(double a,double b){return Veta(a*.8,b*1.1,91)-.05;},MAD,x,y,px,91,.7,.12,o); foreach(double[] t in new double[][]{new double[]{1,.8,17,.8,17,13.2,1,13.2},new double[]{303,.8,319,.8,319,13.2,303,13.2}}){ double[] z=t; F q=delegate(double a,double b){return Poli(z,a,b);}; double d=q(x,y),al=C01(.5-d/px); if(al>0){ double[] c=Metal(q,x,y,d,1.6,false); Sobre(o,c[0],c[1],c[2],al); double r=Math.Sqrt(Math.Pow(x-(z[0]+8),2)+Math.Pow(y-7,2)); Sobre(o,150,136,116,C01((2-r)/px+.5)*(y<7?.9:.35)); } } }
 static double[][] PAP={new double[]{74,46,24},new double[]{142,104,62},new double[]{196,164,116},new double[]{224,202,160},new double[]{240,226,194}};
 static double[] HJ={16,14,364,14,364,461,16,461};
 static void Hoja(double x,double y,double px,double[] o){ Pieza(HJ,delegate(double a,double b){ double fib=Ruido(a*.35,b*.05,60)*.4+Ruido(a*.04,b*.5,61)*.6; return .74+.07*(fib-.5)+.26*(Fbm(a*.012,b*.012,62)-.5)-.07*Paso(.66,.74,Fbm(a*.05,b*.05,63)); },PAP,x,y,px,64,2.2,.30,o);
  double ds=Math.Min(y-24,451-y); if(x>16&&x<364&&ds>0) Sobre(o,60,34,14,.42*Math.Exp(-ds/7));
  foreach(double yy in new double[]{13,462}){ double y0=yy; double[] rl={8,y0-10,372,y0-10,372,y0+10,8,y0+10}; double d=Poli(rl,x,y); double sb=Poli(rl,x,y-3); Sobre(o,0,0,0,sb<0?.4:.4*Math.Exp(-sb*sb/9)); double t=(y-y0)/10; double a=C01(.5-d/px); double cil=Math.Sqrt(Math.Max(0,1-t*t));
   if(a>0){ double L=.50*cil+.10+.16*Math.Exp(-Math.Pow((t+.45)/.22,2))+.10*(Fbm(x*.03,y*.25,66)-.5); double[] c=Rampa(PAP,L); Sobre(o,c[0],c[1],c[2],a); }
   foreach(double xx in new double[]{8,372}){ double x0=xx; double[] pm={x0-7,y0-12,x0+7,y0-12,x0+7,y0+12,x0-7,y0+12}; double p=Poli(pm,x,y),b=C01(.5-p/px); if(b>0){ double tt=(y-y0)/12; double L=.42*Math.Sqrt(Math.Max(0,1-tt*tt))+.04+.2*Math.Exp(-Math.Pow((tt+.45)/.18,2)); L-=.12*Math.Exp(-Math.Pow((Math.Abs(x-x0)-4)/.7,2)); double[] c=Rampa(MAD,L); Sobre(o,c[0],c[1],c[2],b); } } } }
 static double[][] LAC={new double[]{52,10,4},new double[]{132,34,10},new double[]{196,64,16},new double[]{230,104,42},new double[]{255,190,130}};
 public static void Dojo(string dir){ double A=3.2,B=2.5,C=1.6;
  Guardar(dir+"\\madera.png",1024,1024,delegate(double i,double j,double[] o){
   if(j<295){ int n=(int)(i/269); if(n<3) Tabla((i-n*269)/A,j/A,.7/A,7+n*50,o); }
   else if(j>=300&&j<595){ double y=(j-300)/A; if(i<269){ double d=Poli(TB,i/A,y)+1.6; Sobre(o,255,255,255,C01(.5-d/(.7/A))*(.72+.28*Ruido(i/A*.9,y*.08,80))); } else if(i<538) Brasa(TB,(i-269)/A,y,.7/A,7,o); else if(i<807&&y<36) Cordon((i-538)/A,y,.7/A,o); }
   else if(j>=600&&j<755||j>=760&&j<915){ int n=(i>=512?1:0)+(j>=760?2:0); double x=(i-(n%2)*512)/B,y=(j-(n<2?600:760))/B; if(x<200){ if(n<3){ int s=211+n*37; Pieza(PL,delegate(double a,double b){return Veta(a*.7,b*1.05,s);},MAD,x,y,.7/B,s,2.2,.25,o); } else Brasa(PL,x,y,.7/B,211,o); } }
   else if(j>=920&&j<968) Viga(i/A,(j-920)/A,.7/A,o); });
  Guardar(dir+"\\papel.png",1024,1024,delegate(double i,double j,double[] o){ if(j<760&&i<608) Hoja(i/C,j/C,.7/C,o);
   else if(j>=800&&j<955&&(i<500||i>=512&&i<1012)){ bool m=i>=512; double x=(i-(m?512:0))/B,y=(j-800)/B; Pieza(PL,delegate(double a,double b){ return (m?.24:.42)+.12*(Fbm(a*.05,b*.3,95)-.5)+.12*Math.Exp(-Math.Pow((b-15)/6,2))-.10*Paso(.62,.7,Fbm(a*.22,b*.3,96)); },m?MAD:LAC,x,y,.7/B,97,1.6,.16,o); } }); }
"@
$cs=$cs.Replace(' public static void Todo(',$extra+"`n public static void Todo(")
Add-Type -ReferencedAssemblies System.Drawing -TypeDefinition $cs
[Barra]::Dojo($dir)
$b=New-Object Drawing.Bitmap 1640,1000; $g=[Drawing.Graphics]::FromImage($b); $g.Clear([Drawing.Color]::FromArgb(255,96,128,96)); $e=[Drawing.Image]::FromFile("$dir\madera.png"); $f=[Drawing.Image]::FromFile("$dir\papel.png"); $g.DrawImage($e,0,0,1024,1024); $g.DrawImage($f,1024,0,1024,1024); $b.Save("$dir\hoja_dojo.png"); $g.Dispose();$b.Dispose();$e.Dispose();$f.Dispose(); 'listo'