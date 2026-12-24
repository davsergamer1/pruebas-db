$dir = "C:\Users\usuario\AppData\Local\Temp\claude\s\451412719352\scratchpad\arte"
# tablillas de dojo, viga, tablones (madera.png) y pergamino con placas de laca (papel.png); reutiliza las funciones de barra_hd.ps1
$cs=[regex]::Match([IO.File]::ReadAllText("$dir\barra_hd.ps1"),"(?s)-TypeDefinition @'\r?\n(.*?)\r?\n'@").Groups[1].Value
$cs=$cs.Replace('for(int j=0;j<H;j++) for(int i=0;i<W;i++){','System.Threading.Tasks.Parallel.For(0,H,j=>{ for(int i=0;i<W;i++){').Replace('q[z+3]=(byte)C255(a/4*255); } }','q[z+3]=(byte)C255(a/4*255); } } });')
$extra=@'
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
   if(a>0){ double L=.50*cil+.10+.16*Math.Exp(-Math.Pow((t+.45)/.22,2))+.10*(Fbm(x*.03,y*.25,66)-.5); double idd; L=.10+.34*cil*(.45+.75*Escama(y*1.0+3,x*1.0,9,4.2,out idd)); double[] c=Rampa(JAD,L); Sobre(o,c[0],c[1],c[2],a); }
   foreach(double xx in new double[]{8,372}){ double x0=xx; double[] pm={x0-7,y0-12,x0+7,y0-12,x0+7,y0+12,x0-7,y0+12}; double p=Poli(pm,x,y),b=C01(.5-p/px); if(b>0){ double tt=(y-y0)/12; double L=.42*Math.Sqrt(Math.Max(0,1-tt*tt))+.04+.2*Math.Exp(-Math.Pow((tt+.45)/.18,2)); L-=.12*Math.Exp(-Math.Pow((Math.Abs(x-x0)-4)/.7,2)); double[] c=Rampa(ORV,L+.12); Sobre(o,c[0],c[1],c[2],b); } } } }
 // ===== Shenlong: escamas oscuras con filo de oro =====
 static double[][] JAD={new double[]{4,9,8},new double[]{9,24,18},new double[]{20,50,34},new double[]{44,92,56},new double[]{120,176,104}};
 static double[][] ORV={new double[]{20,13,8},new double[]{52,35,23},new double[]{92,66,44},new double[]{136,106,74},new double[]{196,168,126}};
 static double Escama(double x,double y,double w,double r,out double id){ int row=(int)Math.Floor(y/r); id=0; for(int k=-3;k<=0;k++){ int rr=row+k; double off=((rr%2+2)%2==1)?.5:0; double c=Math.Floor(x/w-off+.5); double dx=(x-(c+off)*w)/(w*.56),dy=(y-rr*r)/(r*2.5); if(dy<0) continue; double b=Math.Pow(Math.Abs(dx),2.3)+Math.Pow(dy,2.6); if(b<1){ id=Hash((int)c,rr,77); double domo=1-Math.Pow(b,3.2); return (.25+.75*dy)*(.3+.7*domo)*(1-.3*dx*dx); } } return 0; }
 static double[] PN={11,6,186,6,196,31,186,56,11,56,3,31}, TN={14,4,70,4,81,15,81,78,70,89,14,89,3,78,3,15};
 static void PlacaE(double[] p,double x,double y,double px,int s,double esc,double[] o){ F f=delegate(double a,double b){return Poli(p,a,b);};
  double sm=Poli(p,x-.6,y-2); Sobre(o,0,0,0,sm<0?.5:.5*Math.Exp(-sm*sm/5)); double d=f(x,y),al=C01(.5-d/px); if(al<=0) return; double e=-d,h=.3; double nx=(f(x+h,y)-f(x-h,y))/(2*h),ny=(f(x,y+h)-f(x,y-h))/(2*h),luz=-(nx*.45+ny*.9);
  if(e<2.1){ double t=(e-1.05)/1.05; double L=.40+luz*(-t)*.34+.26*Math.Exp(-Math.Pow((e-.75)/.3,2))*(luz>0?1:.35)+.16*(Fbm(x*.25,y*.25,s+3)-.5)-.24*Paso(.6,.72,Ruido(x*.5,y*.5,s+9)); double[] c=Rampa(ORV,L); Sobre(o,c[0],c[1],c[2],al); }
  else { double id; double m=Escama(x,y,esc,esc*.47,out id); double L=.09+.33*m*(.72+.5*id)+.10*(Fbm(x*.03,y*.05,s)-.5)+.05*C01(1-y/60); L-=.30*Math.Exp(-(e-2.1)/2.6)*(luz>0?1:.45); double[] c=Rampa(JAD,L); Sobre(o,c[0],c[1],c[2],al); } }
 static void Prende(double[] p,double x,double y,double px,double esc,double[] o){ double id; double m=Escama(x,y,esc,esc*.47,out id); double d=Poli(p,x,y)+2.2; Sobre(o,255,255,255,C01(.5-d/px)*(.30+.70*Math.Pow(m,1.1)*(.7+.4*id))); }
 static void Filo(double[] p,double x,double y,double px,double[] o){ double d=Poli(p,x,y); double a=d<0?Math.Exp(-Math.Pow((d+1.1)/1.0,2))+.55*Math.Exp(d/4.5):Math.Exp(-d/1.6); Sobre(o,255,255,255,a); }
 static void Bola(double x,double y,double px,double[] o){ double r=Math.Sqrt(x*x+y*y); double q=Math.Sqrt(x*x+(y-.07)*(y-.07)); Sobre(o,0,0,0,.55*C01((1.0-q)/.10)); double R=.90; double a=C01((R-r)/px+.5); if(a<=0) return; double u=x/R,v=y/R,rr=Math.Min(1,u*u+v*v),z=Math.Sqrt(1-rr);
  double l=Math.Max(0,-u*.45-v*.62+z*.64); double dentro=Math.Max(0,u*.40+v*.62-z*.1); double k=.20+.62*l; double[] c=Rampa(new double[][]{new double[]{92,22,2},new double[]{176,66,4},new double[]{236,122,14},new double[]{255,176,52},new double[]{255,226,140}},k+.34*Math.Pow(dentro,1.6)*Paso(1,.80,rr));
  double fr=Math.Pow(1-z,3.2); for(int i=0;i<3;i++) c[i]=c[i]*(1-.55*fr); double bx=(u+.36)/.30,by=(v+.50)/.15; double an=.5; double ca=Math.Cos(an),sa=Math.Sin(an); double e1=(u+.38)*ca-(v+.50)*sa,e2=(u+.38)*sa+(v+.50)*ca; double br=Math.Exp(-Math.Pow((e1/.26),4)-Math.Pow((e2/.115),4)); br=Math.Min(1,br*.92+.5*Math.Exp(-(Math.Pow(u-.52,2)+Math.Pow(v-.50,2))/.006)); for(int i=0;i<3;i++) c[i]=c[i]+(255-c[i])*br; Sobre(o,c[0],c[1],c[2],a); }
 public static void Shen(string dir){ double A=3.2,B=2.5,C=1.6;
  Guardar(dir+"\\escama.png",1024,1024,delegate(double i,double j,double[] o){
   if(i>=812&&i<1022){ double x=(i-917)/105; if(j<210) Bola(x,(j-105)/105,1/105.0,o); else if(j>=215&&j<425){ double r=Math.Sqrt(x*x+Math.Pow((j-320)/105,2)); Sobre(o,255,255,255,C01((.055-Math.Abs(r-.93))/.02+.5)); } else if(j>=430&&j<595){ double r=Math.Sqrt(Math.Pow((i-895)/82,2)+Math.Pow((j-512)/82,2)); Sobre(o,255,255,255,Math.Pow(C01(1-r),1.7)); } }
   if(j<295){ int n=(int)(i/269); if(n<3) PlacaE(TN,(i-n*269)/A,j/A,.7/A,7+n*50,11,o); }
   else if(j>=300&&j<595){ double y=(j-300)/A; if(i<269) Prende(TN,i/A,y,.7/A,11,o); else if(i<538) Filo(TN,(i-269)/A,y,.7/A,o); }
   else if(j>=600&&j<755||j>=760&&j<915){ int n=(i>=512?1:0)+(j>=760?2:0); double x=(i-(n%2)*512)/B,y=(j-(n<2?600:760))/B; if(x<200){ if(n<2) PlacaE(PN,x,y,.7/B,211+n*37,12,o); else if(n==2) Prende(PN,x,y,.7/B,12,o); else Filo(PN,x,y,.7/B,o); } } });
  Guardar(dir+"\\papiro.png",1024,1024,delegate(double i,double j,double[] o){ if(j<760&&i<608) Hoja(i/C,j/C,.7/C,o);
   else if(j>=800&&j<955&&(i<500||i>=512&&i<1012)){ bool m=i>=512; double x=(i-(m?512:0))/B,y=(j-800)/B; if(m) PlacaE(PN,x,y,.7/B,97,12,o); else { Pieza(PN,delegate(double a,double b){ return .42+.12*(Fbm(a*.05,b*.3,95)-.5)+.12*Math.Exp(-Math.Pow((b-15)/6,2)); },LAC,x,y,.7/B,97,.3,.16,o); double d=Poli(PN,x,y)+1.0; double[] c=Rampa(ORV,.45+.35*C01((30-y)/40)+.2*(Fbm(x*.2,y*.2,5)-.5)); Sobre(o,c[0],c[1],c[2],C01((1.0-Math.Abs(d))/(.7/B)+.5)); } } }); }
 static double Cv(double v){ v=C255(v)/255; return 255*Math.Min(1,Math.Pow(v,1.28)*1.06); }
 static double[] Lee(string f,out int w,out int h){ using(var b=new Bitmap(f)){ w=b.Width;h=b.Height; var d=b.LockBits(new Rectangle(0,0,w,h),System.Drawing.Imaging.ImageLockMode.ReadOnly,System.Drawing.Imaging.PixelFormat.Format24bppRgb); var q=new byte[d.Stride*h]; System.Runtime.InteropServices.Marshal.Copy(d.Scan0,q,0,q.Length); b.UnlockBits(d); var r=new double[w*h*3]; for(int y=0;y<h;y++)for(int x=0;x<w;x++)for(int c=0;c<3;c++) r[(y*w+x)*3+c]=q[y*d.Stride+x*3+2-c]; return r; } }
 public static Bitmap Recorta(string negro,string gris){ int w,h; var K=Lee(negro,out w,out h); var G=Lee(gris,out w,out h); double b0=0; for(int c=0;c<2;c++) b0+=G[(5*w+w-6)*3+c]-K[(5*w+w-6)*3+c]; var b=new Bitmap(w,h,System.Drawing.Imaging.PixelFormat.Format32bppArgb);
  for(int y=0;y<h;y++)for(int x=0;x<w;x++){ int i=(y*w+x)*3; double d=(G[i]-K[i]+G[i+1]-K[i+1])/b0; double a=C01((1-d-.12)/.62); if(Cursor&&Math.Abs(x-843)<11&&Math.Abs(y-370)<11&&K[i+1]<60) a=0; double k=a>0?1/Math.Max(.35,a):0; b.SetPixel(x,y,Color.FromArgb((int)(a*255),(int)Cv(K[i]*k),(int)Cv(K[i+1]*k),(int)Cv(K[i+2]*k))); } return b; }
 public static bool Cursor=true; static double Mx(double[] r,int i){ return Math.Max(r[i],Math.Max(r[i+1],r[i+2])); }
 // encendido: conserva el halo que se sale de la silueta
 public static Bitmap Encendido(Bitmap mate,string luz){ int w,h; var K=Lee(luz,out w,out h); var b=new Bitmap(w,h,System.Drawing.Imaging.PixelFormat.Format32bppArgb);
  for(int y=0;y<h;y++)for(int x=0;x<w;x++){ int i=(y*w+x)*3; double m=mate.GetPixel(x,y).A/255.0; double v=Math.Max(0,(Mx(K,i)-10)/245.0); if(Cursor&&Math.Abs(x-843)<11&&Math.Abs(y-370)<11&&K[i+1]<60) v=0; double a=Math.Max(m,v); if(a<=0){b.SetPixel(x,y,Color.FromArgb(0,255,120,20));continue;} double k=1/Math.Max(.2,a); b.SetPixel(x,y,Color.FromArgb((int)(a*255),(int)C255(K[i]*k),(int)C255(K[i+1]*k),(int)C255(K[i+2]*k))); } return b; }
 public static Bitmap Dorar(Bitmap s){ var b=new Bitmap(s.Width,s.Height,System.Drawing.Imaging.PixelFormat.Format32bppArgb); for(int y=0;y<s.Height;y++)for(int x=0;x<s.Width;x++){ var c=s.GetPixel(x,y); double g=c.G,q=g-Math.Max(c.R,c.B); if(q>14||(g>90&&c.B<c.R*.7&&c.R<=g*1.25)) b.SetPixel(x,y,Color.FromArgb(c.A,(int)C255(g*1.55+45),(int)C255(g*1.35+22),(int)C255(g*.22))); else b.SetPixel(x,y,c);} return b; }
 static double[][] LAC={new double[]{52,10,4},new double[]{132,34,10},new double[]{196,64,16},new double[]{230,104,42},new double[]{255,190,130}};
 public static void Dojo(string dir){ double A=3.2,B=2.5,C=1.6;
  Guardar(dir+"\\madera.png",1024,1024,delegate(double i,double j,double[] o){
   if(j<295){ int n=(int)(i/269); if(n<3) Tabla((i-n*269)/A,j/A,.7/A,7+n*50,o); }
   else if(j>=300&&j<595){ double y=(j-300)/A; if(i<269){ double d=Poli(TB,i/A,y)+1.6; Sobre(o,255,255,255,C01(.5-d/(.7/A))*(.72+.28*Ruido(i/A*.9,y*.08,80))); } else if(i<538) Brasa(TB,(i-269)/A,y,.7/A,7,o); else if(i<807&&y<36) Cordon((i-538)/A,y,.7/A,o); }
   else if(j>=600&&j<755||j>=760&&j<915){ int n=(i>=512?1:0)+(j>=760?2:0); double x=(i-(n%2)*512)/B,y=(j-(n<2?600:760))/B; if(x<200){ if(n<3){ int s=211+n*37; Pieza(PL,delegate(double a,double b){return Veta(a*.7,b*1.05,s);},MAD,x,y,.7/B,s,2.2,.25,o); } else Brasa(PL,x,y,.7/B,211,o); } }
   else if(j>=920&&j<968) Viga(i/A,(j-920)/A,.7/A,o); });
  Guardar(dir+"\\papel.png",1024,1024,delegate(double i,double j,double[] o){ if(j<760&&i<608) Hoja(i/C,j/C,.7/C,o);
   else if(j>=800&&j<955&&(i<500||i>=512&&i<1012)){ bool m=i>=512; double x=(i-(m?512:0))/B,y=(j-800)/B; Pieza(PL,delegate(double a,double b){ return (m?.24:.42)+.12*(Fbm(a*.05,b*.3,95)-.5)+.12*Math.Exp(-Math.Pow((b-15)/6,2))-.10*Paso(.62,.7,Fbm(a*.22,b*.3,96)); },m?MAD:LAC,x,y,.7/B,97,1.6,.16,o); } }); }
'@
$cs=$cs.Replace(' public static void Todo(',$extra+"`n public static void Todo(")
Add-Type -ReferencedAssemblies System.Drawing -TypeDefinition $cs

$r='C:\Users\usuario\.claude\projects\C--Users-usuario\676e98e0-8202-4101-b3cd-6a491b456646\tool-results\mcp-Roblox_Studio-blob-'
function Pega($src,$rx,$ry,$rw,$rh,$dst,$x,$y,$w,$h){ $g=[Drawing.Graphics]::FromImage($dst); $g.CompositingMode='SourceCopy'; $g.InterpolationMode='HighQualityBicubic'; $g.PixelOffsetMode='HighQuality'; $at=New-Object Drawing.Imaging.ImageAttributes; $at.SetWrapMode('TileFlipXY'); $g.DrawImage($src,(New-Object Drawing.Rectangle $x,$y,$w,$h),$rx,$ry,$rw,$rh,'Pixel',$at); $g.Dispose() }
[Barra]::Cursor=$false; $R1=[Barra]::Recorta("${r}1798069011833-7lujd9.jpg","${r}1798069030210-rk0gn7.jpg"); $R2=[Barra]::Encendido($R1,"${r}1798069031163-ygx0ul.jpg")
[Barra]::Cursor=$true; $E1=[Barra]::Recorta("${r}1798069032716-y9vp88.jpg","${r}1798069033601-8ygwog.jpg"); $E2=[Barra]::Encendido($E1,"${r}1798069034466-8of2dz.jpg")
$C1=[Barra]::Recorta("${r}1798069036072-ua4qzs.jpg","${r}1798069054936-2n0tzn.jpg"); $C2=[Barra]::Encendido($C1,"${r}1798069055833-6p6wt7.jpg")
$q=New-Object Drawing.Bitmap 1024,1024; Pega $R1 320 76 1220 618 $q 0 0 1000 507; Pega $R2 320 76 1220 618 $q 0 516 1000 507; $q.Save("$dir\shenruge.png")
$q=New-Object Drawing.Bitmap 1024,608; Pega $E1 576 22 552 658 $q 0 0 508 606; Pega $E2 576 22 552 658 $q 514 0 508 606; $q.Save("$dir\shenaro.png")
$C1.RotateFlip('Rotate270FlipNone'); $C2.RotateFlip('Rotate270FlipNone')
$q=New-Object Drawing.Bitmap 607,1024; Pega $C1 0 278 743 1253 $q 0 0 607 1024; $q.Save("$dir\shencol2.png")
$q=New-Object Drawing.Bitmap 607,1024; Pega $C2 0 278 743 1253 $q 0 0 607 1024; $q.Save("$dir\shencol_luz.png")
$f=New-Object Drawing.Bitmap "$dir\shenfila.png"; $f2=[Barra]::Dorar($f); $q=New-Object Drawing.Bitmap 1024,1024; Pega $f 0 0 1024 512 $q 0 0 1024 512; Pega $f2 0 0 1024 512 $q 0 512 1024 512; $q.Save("$dir\shenfila2.png")
$b=New-Object Drawing.Bitmap 2000,1100; $g=[Drawing.Graphics]::FromImage($b); $g.Clear([Drawing.Color]::FromArgb(255,96,110,130)); foreach($z in @(@('shenruge.png',0,0,700,700),@('shenaro.png',700,0,700,416),@('shencol.png',1400,0,300,506),@('shencol2.png',1700,0,300,506),@('shencol_luz.png',1700,520,300,506),@('shenfila2.png',800,480,600,600))){$m=[Drawing.Image]::FromFile("$dir\$($z[0])");$g.DrawImage($m,$z[1],$z[2],$z[3],$z[4]);$m.Dispose()}; $b.Save("$dir\hoja_epico.png")