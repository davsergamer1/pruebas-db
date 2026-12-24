$dir = Split-Path $MyInvocation.MyCommand.Path
Add-Type -ReferencedAssemblies System.Drawing @'
using System;using System.Drawing;using System.Drawing.Imaging;using System.Runtime.InteropServices;
public static class Tinta{
 static Random rnd;
 static double[,] red=new double[256,256];
 static void Semilla(int s){rnd=new Random(s);for(int i=0;i<256;i++)for(int j=0;j<256;j++)red[i,j]=rnd.NextDouble();}
 static double Ruido(double x,double y){int xi=(int)Math.Floor(x),yi=(int)Math.Floor(y);double fx=x-xi,fy=y-yi;fx=fx*fx*(3-2*fx);fy=fy*fy*(3-2*fy);
  double a=red[xi&255,yi&255],b=red[(xi+1)&255,yi&255],c=red[xi&255,(yi+1)&255],d=red[(xi+1)&255,(yi+1)&255];return (a+(b-a)*fx)*(1-fy)+(c+(d-c)*fx)*fy;}
 static double Suave(double a,double b,double x){double t=Math.Max(0,Math.Min(1,(x-a)/(b-a)));return t*t*(3-2*t);}
 static void Guardar(string ruta,int w,int h,Func<double,double,double> f){
  var bmp=new Bitmap(w,h,PixelFormat.Format32bppArgb);var d=bmp.LockBits(new Rectangle(0,0,w,h),ImageLockMode.WriteOnly,PixelFormat.Format32bppArgb);var px=new byte[d.Stride*h];
  for(int y=0;y<h;y++)for(int x=0;x<w;x++){double s=0;for(int k=0;k<4;k++)s+=f((x+0.25+0.5*(k&1))/w,(y+0.25+0.5*(k>>1))/h);int i=y*d.Stride+x*4;px[i]=px[i+1]=px[i+2]=255;px[i+3]=(byte)(Math.Max(0,Math.Min(1,s/4))*255);}
  Marshal.Copy(px,0,d.Scan0,px.Length);bmp.UnlockBits(d);bmp.Save(ruta,ImageFormat.Png);bmp.Dispose();}
 // borde irregular con puntas: angulo, largo, ancho
 static double Puntas(double a,double[][] p){double m=0;foreach(var q in p){double e=Math.Abs(Math.IEEERemainder(a-q[0],2*Math.PI))/q[2];if(e<1)m=Math.Max(m,q[1]*Math.Pow(1-e,1.6));}return m;}
 static double Gotas(double x,double y,double[][] g){double m=0;foreach(var q in g){double r=Math.Sqrt((x-q[0])*(x-q[0])+(y-q[1])*(y-q[1]));m=Math.Max(m,1-Suave(q[2]-0.003,q[2]+0.003,r));}return m;}
 public static void Todo(string dir){
  Semilla(7);
  var p=new double[16][];for(int i=0;i<16;i++)p[i]=new[]{rnd.NextDouble()*6.283,0.02+rnd.NextDouble()*0.05,0.05+rnd.NextDouble()*0.1};
  var g=new double[14][];for(int i=0;i<14;i++){double a=rnd.NextDouble()*6.283,r=0.43+rnd.NextDouble()*0.045;g[i]=new[]{0.5+Math.Cos(a)*r,0.5+Math.Sin(a)*r,0.004+rnd.NextDouble()*0.011};}
  Guardar(dir+"\\mancha.png",512,512,(x,y)=>{double dx=x-0.5,dy=y-0.5,r=Math.Sqrt(dx*dx+dy*dy),a=Math.Atan2(dy,dx);
   double R=0.392+0.03*(Ruido(5+Math.Cos(a)*2,5+Math.Sin(a)*2)-0.5)+0.022*(Ruido(40+Math.Cos(a)*9,40+Math.Sin(a)*9)-0.5)+Puntas(a,p);
   return Math.Max(1-Suave(R-0.004,R+0.004,r),Gotas(x,y,g));});
  Semilla(21);
  Guardar(dir+"\\enso.png",1024,1024,(x,y)=>{double dx=x-0.5,dy=y-0.5,r=Math.Sqrt(dx*dx+dy*dy),a=Math.Atan2(dy,dx)+Math.PI*0.62;while(a<0)a+=2*Math.PI;while(a>=2*Math.PI)a-=2*Math.PI;double t=a/(2*Math.PI);
   double centro=0.405+0.012*Math.Sin(a*1.0+0.6)-0.012*t, ancho=0.052*(0.55+0.45*Math.Sin(Math.PI*Math.Min(1,t*1.25+0.12)))+0.01;
   double u=(r-centro)/ancho; if(Math.Abs(u)>1.25)return 0;
   double borde=1-Suave(0.86,1.0,Math.Abs(u)+0.22*(Ruido(t*70,u*3+9)-0.5));
   double cerda=Ruido(u*13+50,t*5), fina=Ruido(u*34+90,t*14);
   double seco=Suave(0.35,1.0,t)*0.95; double lleno=Suave(seco-0.16,seco+0.06,cerda*0.65+fina*0.35+0.16);
   double fin=1-Suave(0.80+0.16*Ruido(u*11+20,3),0.83+0.16*Ruido(u*11+20,3),t); double ini=Suave(0.0,0.012+0.02*Ruido(u*9,77),t);
   return borde*lleno*fin*ini;});
  Semilla(33);
  var q2=new double[70][];for(int i=0;i<70;i++)q2[i]=new[]{rnd.NextDouble()*6.283,0.05+Math.Pow(rnd.NextDouble(),1.7)*0.3,0.018+rnd.NextDouble()*0.06};
  var g2=new double[46][];for(int i=0;i<46;i++){double a=rnd.NextDouble()*6.283,r=0.26+rnd.NextDouble()*0.21;g2[i]=new[]{Math.Cos(a)*r,Math.Sin(a)*r,0.003+Math.Pow(rnd.NextDouble(),2)*0.014};}
  Guardar(dir+"\\golpe.png",1024,512,(x,y)=>{double dx=x-0.5,dy=(y-0.5),r=Math.Sqrt(dx*dx+dy*dy),a=Math.Atan2(dy,dx);
   double R=0.2+0.035*(Ruido(5+Math.Cos(a)*4,5+Math.Sin(a)*4)-0.5)+Puntas(a,q2)*0.92;
   return Math.Max(1-Suave(R-0.005,R+0.005,r),Gotas(dx,dy,g2));});
  Semilla(48);
  Guardar(dir+"\\losa.png",512,512,(x,y)=>{
   double izq=0.045+0.05*Ruido(y*46,3)+0.03*Ruido(y*9,8), der=0.955-0.075*Ruido(y*52,13)-0.035*Ruido(y*8,18);
   double arr=0.05+0.03*Ruido(x*5,23)+0.008*Ruido(x*40,27), aba=0.95-0.03*Ruido(x*5,33)-0.008*Ruido(x*40,37);
   double m=Suave(izq-0.004,izq+0.004,x)*(1-Suave(der-0.004,der+0.004,x))*Suave(arr-0.004,arr+0.004,y)*(1-Suave(aba-0.004,aba+0.004,y));
   double seco=Suave(0.72,1.0,x)*0.5; m*=Suave(seco-0.12,seco+0.02,Ruido(y*60+100,x*5));return m;});
 }}
'@
[Tinta]::Todo($dir)
# hoja para revisar: hueso sobre gris
Add-Type -AssemblyName System.Drawing
$b=New-Object Drawing.Bitmap 1500,400; $gr=[Drawing.Graphics]::FromImage($b); $gr.Clear([Drawing.Color]::FromArgb(70,110,80))
$x=10; foreach($n in 'mancha','enso','golpe','losa'){ $i=[Drawing.Image]::FromFile("$dir\$n.png"); $w=if($n -eq 'golpe'){700}else{250}; $h=if($n -eq 'golpe'){350}else{250}; $gr.DrawImage($i,$x,20,$w,$h); $x+=$w+10; $i.Dispose() }
$b.Save("$dir\hoja.png"); $gr.Dispose(); $b.Dispose()
Get-ChildItem $dir | Select-Object Name,Length
