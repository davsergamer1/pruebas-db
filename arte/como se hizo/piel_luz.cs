using System;using System.Drawing;using System.Drawing.Imaging;using System.Runtime.InteropServices;using System.Threading.Tasks;
public static class Piel{
 const int N=1024;
 static double H(int a,int b,int c){unchecked{uint h=(uint)(a*374761393+b*668265263+c*1274126177);h=(h^(h>>13))*1274126177;h^=h>>16;return (h&0xffffff)/16777215.0;}}
 static int M(int a,int m){a%=m;return a<0?a+m:a;}
 static double S(double a,double b,double x){x=Math.Max(0,Math.Min(1,(x-a)/(b-a)));return x*x*(3-2*x);}
 static double Noise(double x,double y,int per,int s){int xi=(int)Math.Floor(x),yi=(int)Math.Floor(y);double fx=x-xi,fy=y-yi;fx=fx*fx*(3-2*fx);fy=fy*fy*(3-2*fy);
  double a=H(M(xi,per),M(yi,per),s),b=H(M(xi+1,per),M(yi,per),s),c=H(M(xi,per),M(yi+1,per),s),d=H(M(xi+1,per),M(yi+1,per),s);return (a+(b-a)*fx)*(1-fy)+(c+(d-c)*fx)*fy;}
 static double F(double u,double v,int p,int s){double t=0,a=.5;for(int o=0;o<5;o++){t+=a*Noise(u*p,v*p,p,s+o);p*=2;a*=.5;}return t;}
 // escama en (x,y) en px: devuelve altura, id, posicion local
 static void Esc(double x,double y,int cols,int rows,out double h,out double id,out double lx,out double ly){
  double w=(double)N/cols,r=(double)N/rows;int row=(int)Math.Floor(y/r);h=0;id=0;lx=0;ly=0;
  for(int k=-3;k<=0;k++){int rr=row+k;double off=(M(rr,2)==1)?.5:0;int c=(int)Math.Floor(x/w-off+.5);double cx=(c+off)*w,cy=rr*r;
   double dx=(x-cx)/(w*.56),dy=(y-cy)/(r*2.55); if(dy<0)continue;
   double borde=Math.Pow(Math.Abs(dx),2.3)+Math.Pow(dy,2.6); if(borde<1){lx=dx;ly=dy;id=H(M(c,cols),M(rr,rows),7);
     double domo=1-Math.Pow(borde,3.5);h=(.30+.7*dy)*(.35+.65*domo)*(1-.28*dx*dx)+.10*Math.Exp(-dx*dx*60)*domo;return;}}
 }
 static byte B(double v){return (byte)Math.Max(0,Math.Min(255,v*255));}
 static void Save(byte[] p,string f){using(var m=new Bitmap(N,N,PixelFormat.Format24bppRgb)){var d=m.LockBits(new Rectangle(0,0,N,N),ImageLockMode.WriteOnly,PixelFormat.Format24bppRgb);for(int y=0;y<N;y++)Marshal.Copy(p,y*N*3,d.Scan0+y*d.Stride,N*3);m.UnlockBits(d);m.Save(f,ImageFormat.Png);}}
 public static void Go(string dir,bool cuerpo){
  var hh=new double[N*N];var col=new byte[N*N*3];var ro=new byte[N*N*3];
  int cols=cuerpo?26:20,rows=cuerpo?44:34;
  Parallel.For(0,N,y=>{for(int x=0;x<N;x++){double u=x/(double)N,v=y/(double)N;double h,id,lx,ly;Esc(x,y,cols,rows,out h,out id,out lx,out ly);
   double n1=F(u,v,4,1),n2=F(u,v,16,9);double r,g,b,rg;
   double som=.42+.58*S(.05,.55,h); // oscuro entre escamas
   double filo=S(.72,.95,ly)*(1-lx*lx*.5);
   if(cuerpo){double c=Math.Min(u,1-u);/*0=vientre .5=lomo*/ double t=S(.15,.46,c);
     double r0=.330,g0=.560,b0=.180, r1=.075,g1=.360,b1=.135, r2=.022,g2=.155,b2=.075; double a=S(.15,.27,c),e=S(.27,.47,c);
     r=(r0+(r1-r0)*a);g=(g0+(g1-g0)*a);b=(b0+(b1-b0)*a);r+=(r2-r)*e;g+=(g2-g)*e;b+=(b2-b)*e;
     double va=.72+.5*id; r*=va*(.8+.4*n1);g*=va*(.85+.3*n1);b*=va*(.8+.5*n2);
     r=r*som+filo*.085;g=g*som+filo*.13;b=b*som+filo*.05; rg=.34+.22*n2+(1-S(0,.4,h))*.3;
     double per=N/12.0; double sx=c/.165; double yy=y+ (sx*sx)*26; double pv=yy/per;int pi=(int)Math.Floor(pv);double pf=pv-pi;
     double lim=.150+.008*Math.Cos(2*Math.PI*pf);
     if(c<lim){double q=S(lim,lim-.018,c);double ph=(.25+.75*Math.Pow(pf,.55))*(1-S(.86,1,pf)*1.0)*(1-.22*sx*sx);ph=ph*q;
       double id2=H(M(pi,12),3,5);double gr=S(.0,.12,pf)*(1-S(.84,.98,pf))*q; double est=Noise(u*90,v*12,12,33);
       double k=(.78+.2*id2)*(.75+.5*n1)*(.9+.2*est);
       double br=.80*k,bg=.62*k,bb=.33*k; r=br*(.25+.75*gr);g=bg*(.2+.8*gr);b=bb*(.18+.82*gr); r-=sx*sx*.10;g-=sx*sx*.03;b-=sx*sx*.05; h=ph*1.15+est*.03;rg=.5+.2*n2;}
   } else {double va=.74+.36*id;double k=va*som*(.85+.3*n1)+filo*.14;r=g=b=Math.Min(1,k*1.12);rg=.38+.2*n2+(1-S(0,.4,h))*.3;}
   h+=n2*.05; hh[y*N+x]=h;int i=(y*N+x)*3;
   col[i+2]=B(Math.Pow(Math.Max(0,r),cuerpo?.80:1));col[i+1]=B(Math.Pow(Math.Max(0,g),cuerpo?.80:1));col[i]=B(Math.Pow(Math.Max(0,b),cuerpo?.80:1));ro[i]=ro[i+1]=ro[i+2]=B(rg);}});
  var nm=new byte[N*N*3];Parallel.For(0,N,y=>{for(int x=0;x<N;x++){double k=7.5;double dx=(hh[y*N+M(x+1,N)]-hh[y*N+M(x-1,N)])*k,dy=(hh[M(y+1,N)*N+x]-hh[M(y-1,N)*N+x])*k;double nx=-dx,ny=dy,nz=1,l=Math.Sqrt(nx*nx+ny*ny+1);int i=(y*N+x)*3;nm[i+2]=B(nx/l*.5+.5);nm[i+1]=B(ny/l*.5+.5);nm[i]=B(nz/l*.5+.5);}});
  string p=dir+(cuerpo?"\\cuerpo":"\\cabeza");Save(col,p+"_c.png");Save(nm,p+"_n.png");Save(ro,p+"_r.png");}
 public static void Luz(string dir,bool cuerpo){
  var o=new byte[N*N*3];int cols=cuerpo?26:20,rows=cuerpo?44:34;
  using(var bm=new Bitmap(dir+"\\cuerpo_c.png")){var col=new double[N*N];if(cuerpo)for(int y=0;y<N;y++)for(int x=0;x<N;x++){var c=bm.GetPixel(x,y);col[y*N+x]=(c.R*.45+c.G*.45+c.B*.1)/255.0;}
  Parallel.For(0,N,y=>{for(int x=0;x<N;x++){double u=x/(double)N,v=y/(double)N,h,id,lx,ly;Esc(x,y,cols,rows,out h,out id,out lx,out ly);
   double rio=S(.34,.68,F(u,v,4,51)); // zonas por donde corre mas energia
   double filo=S(.55,.95,ly)*(1-lx*lx*.6);
   double m=S(.10,.75,h)*(.16+.30*id)+filo*(.35+.65*rio);
   if(cuerpo){double c=Math.Min(u,1-u);double lum=col[y*N+x];
     if(c<.152){m=S(.22,.75,lum)*(.42+.4*rio);m*=.75;}
     else m=m*Math.Min(2.6,.36/Math.Max(.07,Math.Pow(lum,1.15)))*S(.05,.16,lum+.03);}
   int i=(y*N+x)*3;o[i]=o[i+1]=o[i+2]=B(m);}});}
  Save(o,dir+(cuerpo?"\\cuerpo":"\\cabeza")+"_e.png");}
 public static void Ojo(string dir){var o=new byte[N*N*3];Parallel.For(0,N,y=>{for(int x=0;x<N;x++){double X=(x+.5)/N*2-1,Y=(y+.5)/N*2-1,r=Math.Sqrt(X*X+Y*Y),a=(Math.Atan2(Y,X)/Math.PI+1)/2;
   double fib=.55*Noise(a*96,r*5,96,3)+.45*Noise(a*220,r*9,220,8);
   double R,G,Bl; double q=S(.08,.72,r);
   R=1.0-.42*q;G=.50*(1-q)*(1-q)+.025;Bl=.06*(1-q)+.015; // ambar junto a la pupila, carmesi fuera
   double k=.55+.75*fib;R*=k;G*=k*k;Bl*=k; 
   double anillo=1-.80*Math.Exp(-Math.Pow((r-.74)/.055,2)); R*=anillo;G*=anillo;Bl*=anillo;
   if(r>.74){double f=S(.74,.9,r);double ven=Noise(a*60+r*3,r*8,60,21);R=R*(1-f)+f*(.36+.16*ven);G=G*(1-f)+f*.012;Bl=Bl*(1-f)+f*.012;}
   double an=.115*Math.Sqrt(Math.Max(0,1-Math.Pow(Y/.66,2)));double pup=an>0?1-S(an*.80,an+.03,Math.Abs(X)):0;if(Math.Abs(Y)>.68)pup=0;
   double halo=Math.Exp(-Math.Max(0,Math.Abs(X)-an)*16)*S(.75,.3,Math.Abs(Y));R+=.35*halo;G+=.26*halo;
   R*=1-pup;G*=1-pup;Bl*=1-pup;
   double br=Math.Exp(-(Math.Pow((X+.26)/.085,2)+Math.Pow((Y+.34)/.12,2)));R+=br*.95;G+=br*.9;Bl+=br*.85;
   int i=(y*N+x)*3;o[i+2]=B(R);o[i+1]=B(G);o[i]=B(Bl);}});Save(o,dir+"\\ojo.png");}
}