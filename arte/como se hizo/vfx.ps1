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
  double[][] lb=new double[64][]; for(int n=0;n<64;n++){ bool g=n<16; double an=n*2.39996+Hash(n,1,41)*.8,di=(g?Math.Sqrt(n/16.0)*.66:.45+.55*Hash(n,2,41)); lb[n]=new double[]{Math.Cos(an)*di,Math.Sin(an)*di,(g?.34+.16*Hash(n,3,41):.15+.13*Hash(n,3,41)),(g?.42:.62)*(1-di*di*.75)*(.6+.8*Hash(n,4,41)),Hash(n,5,41)}; }
  for(int w=0;w<2;w++){ bool ex=w==0; Guardar(dir+(ex?"\\vfx_explosion.png":"\\vfx_humo.png"),1024,1024,delegate(double i,double j,double[] o){ double u,v; int k; Celda(i,j,4,256,out u,out v,out k); double t=k/15.0,r=Math.Sqrt(u*u+v*v); if(r>.97) return;
   double ab=ex?.24+.44*(1-Math.Pow(1-t,3)):.46+.18*t, z=t*(ex?1.6:.9); double wx=(Fbm(u*3.2+20,v*3.2+20+z,611)-.5)*.20,wy=(Fbm(u*3.2+50+z,v*3.2+50,612)-.5)*.20; double x=u+wx,y=v+wy+(ex?0:.03);
   double H1=-9,H2=-9,nx=0,ny=0,nz=1,cob=0; foreach(double[] q in lb){ double rr=q[2]*(ex?.62+.45*t:.70+.22*t)*(1+.12*Math.Sin(z*3+q[4]*6)); double px=(x-q[0]*ab)/rr,py=(y-q[1]*ab)/rr,d2=px*px+py*py; if(d2>=1) continue; double zz=Math.Sqrt(1-d2),h=q[3]*ab*1.6+rr*zz; cob+=Math.Pow(1-d2,1.0); double p=Math.Exp((h)*16); if(H1==-9){H1=0;nx=ny=nz=0;} H1+=p; nx+=p*px; ny+=p*py; nz+=p*zz; if(h>H2) H2=h; }
   if(H1<=0) return; nx/=H1; ny/=H1; nz/=H1; double gr=(Fbm(u*9+70,v*9+70+z*2,613)-.5); double luz=(-nx*.42-ny*.72+nz*.52)+gr*.55; double occ=Paso(0,.9,cob); double a=Paso(.0,1.15,cob+(Fbm(u*7+30,v*7+30+z,615)-.5)*.9); double b=Fbm(x*3.4+80,y*3.4+80+z*.8,614); double hu=ex?-.45+1.15*Math.Pow(t,1.35):-.45+1.0*Math.Pow(t,1.15); a*=Paso(hu,hu+.52,b); a*=1-Paso(.80,.95,r);
   double L=.60+.36*luz+.06*occ; if(ex){ double cal=1-Paso(.05,.95,r/(ab+.2)*.55+t*.8+(b-.5)*.7); L=L*(1-.25*t)+cal*1.1; a*=1-.7*Paso(.82,1.02,t); } L=Math.Max(.34,Math.Min(1,L)); Sobre(o,255*L,255*L,255*L,C01(a)); }); }
  double[][][] ry=new double[4][][]; for(int q=0;q<4;q++){ ry[q]=new double[34][]; for(int n=0;n<34;n++) ry[q][n]=new double[]{(n+Hash(n,q,3)*1.6)/34*2*Math.PI,.010+.045*Math.Pow(Hash(n,q,4),3),.35+.6*Math.Pow(Hash(n,q,5),1.6),.35+.65*Hash(n,q,6)}; }
  Guardar(dir+"\\vfx_rayos.png",1024,1024,delegate(double i,double j,double[] o){ double u,v; int k; Celda(i,j,2,512,out u,out v,out k); double r=Math.Sqrt(u*u+v*v); if(r>.985) return; double th=Math.Atan2(v,u),s=0;
   foreach(double[] y in ry[k]){ double x=r/y[2]; if(x>=1) continue; double da=Wrap(th-y[0]); double w=y[1]*(1-.55*x)+.0015/Math.Max(r,.02); s+=y[3]*Math.Exp(-(da*da)/(w*w))*Math.Pow(1-x,1.15); }
   s=s*1.25*Paso(0,.10,r)+1.1*Math.Exp(-r*r/.012)+.28*Math.Exp(-r*r/.09); Sobre(o,255,255,255,C01(s)*(1-Paso(.9,.98,r))); });
  Guardar(dir+"\\vfx_onda.png",1024,1024,delegate(double i,double j,double[] o){ double u=(i/1024-.5)*2,v=(j/1024-.5)*2,r=Math.Sqrt(u*u+v*v); if(r>.99||r<.1) return; double c=u/r,s=v/r; double n=Fbm(c*3+9,s*3+9,700),f=Ruido(c*34+50,s*34+50,701),g=Ruido(c*90+99,s*90+99,702); double R=.90+.045*(n-.5);
   double e=R-r; double a=0; if(e<0) a=Math.Exp(-e*e/.00012); else a=.95*Math.Exp(-e/.018)+(.25+.75*f*g*1.6)*.62*Math.Exp(-e/(.05+.20*f))+.10*Math.Exp(-e/.32); a*=.65+.7*n; Sobre(o,255,255,255,C01(a)*Paso(.1,.35,r)); });
  for(int w=0;w<2;w++){ int m=w; Guardar(dir+(m==0?"\\vfx_plasma_x.png":"\\vfx_plasma_y.png"),512,512,delegate(double i,double j,double[] o){ double x=(m==0?i:j)/512,y=((m==0?j:i)/512-.5)*2; double res=0,bo=0; for(int q=0;q<2;q++){ double xx=x-q,pe=q==0?1-x:x; double wv=(Ruido(xx*5+30,y*1.5+30,800)-.5)*.35; double st=Fbm(xx*7+40,(y+wv)*9+40,801),fi=Ruido(xx*9+60,(y+wv)*26+60,802); res+=pe*(.6*st+.4*fi); bo+=pe*Fbm(xx*8+70+(y>0?40:0),3.3,803); }
    double d=Math.Abs(y),ed=.42+.75*(bo-.28); double a=1-Paso(ed-.34,ed,d); a*=1-Paso(.86,.99,d); double br=Paso(.40,.66,res); a*=.30+.95*br; Sobre(o,255,255,255,C01(a)); }); }
 }
"@
$cs=$cs.Replace(' public static void Todo(',$extra+"`n public static void Todo(")
Add-Type -ReferencedAssemblies System.Drawing -TypeDefinition $cs
[Barra]::Vfx($dir)
$b=New-Object Drawing.Bitmap 1800,1200; $g=[Drawing.Graphics]::FromImage($b); $g.Clear([Drawing.Color]::FromArgb(255,40,70,110)); $k=0
foreach($n in 'explosion','humo','rayos','onda','plasma_x','plasma_y'){ $e=[Drawing.Image]::FromFile("$dir\vfx_$n.png"); $g.DrawImage($e,[int](($k%3)*600),[int]([math]::Floor($k/3)*600),596,596); $e.Dispose(); $k++ }
$b.Save("$dir\hoja_vfx.png"); $g.Dispose(); $b.Dispose(); 'listo'
