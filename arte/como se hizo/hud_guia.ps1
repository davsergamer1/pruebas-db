$dir = Split-Path $MyInvocation.MyCommand.Path
# reutiliza el metal y la energía de barra_hd.ps1 y dibuja el panel del jugador y las placas de habilidad (hud_guia.png)
$cs=[regex]::Match([IO.File]::ReadAllText("$dir\barra_hd.ps1"),"(?s)-TypeDefinition @'\r?\n(.*?)\r?\n'@").Groups[1].Value
$extra=@"
 static double[] L(double y,double w,double h){ return V(44-.37*(y+h),y,w,h); }
 static double[] gP=L(4,150,21), gV=L(30,370,27), gK=L(62,318,21), gX=L(88,280,14);
 static double[] In(double[] s,double x0,double w,double m){ double h=s[5]-s[1]; return V(s[6]+x0+.37*m,s[1]+m,w,h-2*m); }
 static double[] wV=In(gV,50,226,4), wK=In(gK,50,190,4), wX=In(gX,50,222,3.2);
 static double[][] SL={gP,gV,gK,gX}; static double[][] WI={null,wV,wK,wX};
 static void Panel(double x,double y,double px,double[] o){
  for(int i=0;i<4;i++){ double[] s=SL[i],w=WI[i]; double ds=Poli(s,x,y), f=Poli(s,x,y-1.4); if(ds>12) continue; double dw=w==null?99:Poli(w,x,y);
   if(dw>0) Sobre(o,0,0,0,f<0?.6:.6*Math.Exp(-f*f/6));
   if(dw<=0){ double alto=w[5]-w[1],t=(y-w[1])/alto; Sobre(o,0,0,0,.72*Math.Exp(dw/(alto*.09))); Sobre(o,0,0,0,.32*Paso(.6,1,t)); Sobre(o,255,246,228,.24*(1-Paso(.16,.44,t))*Paso(.03,.11,t)); }
   F q=delegate(double a,double b){ return Math.Max(Poli(s,a,b),w==null?-99:-Poli(w,a,b)); };
   double d=q(x,y), al=C01(.5-d/px); if(al<=0) continue; double[] c=Metal(q,x,y,d,1.7,false); double osc=1-.5*Paso(2.2,3.4,-ds)*Paso(.8,2,dw); Sobre(o,c[0]*osc,c[1]*osc,c[2]*osc,al);
   Sobre(o,226,86,22,C01((.5-Math.Abs(ds+2.1))/px+.5)*.95); } }
 static double[] pl=V(3,3,210,30), te=V(3,3,42,30);
 static double Brocha(double x,double y){ double u=x+.37*(y-3); double fin=180+30*Ruido(y*.85,3,70)+10*Ruido(y*2.3,9,71); return (1-Paso(-3,3,u-fin))*(1-.75*Paso(150,205,u)*Paso(.55,.8,Ruido(x*.05,y*1.9,72))); }
 static void Base(double x,double y,double px,double[] o){ double d=Poli(pl,x,y), k=Brocha(x,y), f=Poli(pl,x,y-1.5); Sobre(o,0,0,0,(f<0?.35:.35*Math.Exp(-f*f/4))*k);
  double a=C01(.5-d/px); if(a<=0) return; double n=Ruido(x*.07,y*2.6,73)*.6+Fbm(x*.05,y*.3,74)*.4; double v=17+22*n+10*(1-C01((y-3)/14)); Sobre(o,v*1.06,v*.97,v*.88,a*k*.88);
  double t=Poli(te,x,y), b=C01(.5-t/px); if(b>0){ F q=delegate(double g,double h){ return Poli(te,g,h); }; double[] c=Metal(q,x,y,t,2.4,false); double osc=1-.35*Paso(2.6,4,-t); Sobre(o,c[0]*osc,c[1]*osc,c[2]*osc,b); } }
 static void Borde(double x,double y,double px,double[] o){ double d=Poli(pl,x,y), t=Poli(te,x,y); double a=Math.Max(C01((.75-Math.Abs(d+.9))/px+.5), d<0?C01((.6-Math.Abs(t))/px+.5):0); double g=d<0?.30*Math.Exp((d+.9)/2.2):0; Sobre(o,255,255,255,Math.Max(a,g)*Brocha(x,y)); }
 static void Lleno(double x,double y,double px,double[] o){ double d=Math.Max(Poli(pl,x,y)+2,-Poli(te,x,y)+1); Sobre(o,255,255,255,C01(.5-d/px)*Brocha(x,y)*(.78+.22*Ruido(x*.06,y*1.5,75))); }
 static double[][] ORO={new double[]{58,30,8},new double[]{132,78,22},new double[]{204,140,52},new double[]{240,200,120},new double[]{255,246,216}};
 public static void Guia(string dir){ double S=2.56,D=4,A=1024/292.0; Guardar(dir+"\\hud_guia.png",1024,1024,delegate(double i,double j,double[] o){
   if(j<297) Panel(i/S,j/S,.7/S,o); else if(j>=304&&j<371) Energia(i/A,(j-304)/A,292,19,.7/A,ORO,53,o);
   else if(i<880&&j>=380&&j<524) Base(i/D,(j-380)/D,.7/D,o); else if(i<880&&j>=530&&j<674) Borde(i/D,(j-530)/D,.7/D,o); else if(i<880&&j>=680&&j<824) Lleno(i/D,(j-680)/D,.7/D,o); }); }
"@
$cs=$cs.Replace(' public static void Todo(',$extra+"`n public static void Todo(")
Add-Type -ReferencedAssemblies System.Drawing -TypeDefinition $cs
[Barra]::Guia($dir)
$b=New-Object Drawing.Bitmap 1024,860; $g=[Drawing.Graphics]::FromImage($b); $g.Clear([Drawing.Color]::FromArgb(255,120,150,120)); $e=[Drawing.Image]::FromFile("$dir\hud_guia.png"); $g.DrawImage($e,0,0,1024,1024); $b.Save("$dir\hoja_guia.png"); $g.Dispose();$b.Dispose();$e.Dispose(); 'listo'