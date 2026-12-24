using System; using System.Collections.Generic; using System.Drawing; using System.Drawing.Drawing2D; using System.Drawing.Imaging; using System.Runtime.InteropServices; using System.Threading.Tasks;
// Las dos garras del Ozaru que agarran la barra de vida, y la placa de metal alargada para que quepan.
// Mano: el canto de la barra es y = 0 y su cara z = 0; los dedos cuelgan hacia -y por delante. Lo que queda detras no se dibuja.
public class Garras {
  struct V { public double x,y,z; public V(double a,double b,double c){ x=a; y=b; z=c; }
    public static V operator+(V a,V b){ return new V(a.x+b.x,a.y+b.y,a.z+b.z); } public static V operator-(V a,V b){ return new V(a.x-b.x,a.y-b.y,a.z-b.z); } public static V operator*(V a,double k){ return new V(a.x*k,a.y*k,a.z*k); }
    public double D(V b){ return x*b.x+y*b.y+z*b.z; } public double L(){ return Math.Sqrt(D(this)); } public V N(){ return this*(1/L()); } }
  struct C { public V a,d; public double r,s,dd; public C(V a_,V b_,double r_,double s_){ a=a_; d=b_-a_; r=r_; s=s_; dd=d.D(d); } }
  static double Cono(V p,C c){ V q=p-c.a; double h=q.D(c.d)/c.dd; h=h<0?0:h>1?1:h; return (q-c.d*h).L()-(c.r+(c.s-c.r)*h); }
  static double Sm(double a,double b,double k){ double h=Math.Max(k-Math.Abs(a-b),0)/k; return Math.Min(a,b)-h*h*k*0.25; }
  class Mano { public C[][] ded=new C[4][], una=new C[4][]; public V[] n1=new V[4], n2=new V[4], cut=new V[4]; public List<C> pelo=new List<C>(); public C p1,p2;
    public Mano(int sem){ double[] X={-3.3,-1.12,1.08,3.1}, K={0.93,1.08,1.02,0.86}, AB={-0.42,-0.14,0.12,0.4}; var R=new Random(sem);
      for(int i=0;i<4;i++){ double x=X[i],k=K[i],ab=AB[i]; V a=new V(x*0.8,1.3,-3.3), b=new V(x,2.05*k,-0.1), c=new V(x+ab*0.7,0.5,1.75), d=new V(x+ab*1.3,-1.25*k,1.6);
        V e=new V(x+ab*1.7,-2.5*k,2.0), f=new V(x+ab*1.45,-3.75*k,1.6), g=new V(x+ab*1.0,-5.2*k,0.75); n1[i]=b; n2[i]=c; cut[i]=d;
        ded[i]=new C[]{new C(a,b,1.05,1.12*k),new C(b,c,1.1*k,0.94*k),new C(c,d,0.98*k,0.8*k)}; una[i]=new C[]{new C(d+new V(0,0.25,0.16),e,0.76*k,0.56*k),new C(e,f,0.56*k,0.32*k),new C(f,g,0.32*k,0.01)}; }
      p1=new C(new V(-2.1,0.9,-4.4),new V(2.1,0.9,-4.4),1.9,1.8); p2=new C(new V(-1.3,0.7,-6.2),new V(1.3,0.7,-6.2),1.9,1.9);
      for(int i=0;i<300;i++){ double t=R.NextDouble()*3.5-0.18, q=R.NextDouble(), z=-6.6+q*3.4; double nx=Math.Cos(t), ny=Math.Sin(t); V a=new V(nx*(2.0+1.75*Math.Abs(nx)),0.8+ny*1.75,z);
        V b=a+new V(nx*0.5+(R.NextDouble()-0.5)*0.55,ny*0.55+0.05,1.0+R.NextDouble()*0.5).N()*(1.5+R.NextDouble()*1.7); pelo.Add(new C(a,b,0.3,0.015)); } }
    public double F(V p,out int mat){ double m=1e9; for(int i=0;i<4;i++){ var d=ded[i]; double q=Sm(Sm(Cono(p,d[0]),Cono(p,d[1]),0.45),Cono(p,d[2]),0.3); double a=(p-n1[i]).L(), b=(p-n2[i]).L(), c=(p-cut[i]).L();
        q-=0.17*Math.Exp(-a*a*1.0)+0.13*Math.Exp(-b*b*1.5)+0.07*Math.Exp(-c*c*2.5); q+=0.03*Math.Sin(p.y*11+p.z*4)*Math.Exp(-b*b*0.9)+0.03*Math.Sin(p.z*10)*Math.Exp(-a*a*0.8); m=Sm(m,q,0.16); }
      double pa=Sm(Cono(p,p1),Cono(p,p2),1.2); m=Sm(m,pa,0.9); mat=0;
      for(int i=0;i<4;i++){ var w=una[i]; double u=Sm(Sm(Cono(p,w[0]),Cono(p,w[1]),0.1),Cono(p,w[2]),0.06); if(u<m){ m=u; mat=1; } }
      if(pa<3.2){ foreach(var c in pelo){ double u=Cono(p,c); if(u<m){ m=u; mat=2; } } } else m=Math.Min(m,pa-2.7); return m; } }
  static byte[] Lee(Bitmap i,out int w,out int h){ w=i.Width; h=i.Height; using(var k=i.Clone(new Rectangle(0,0,w,h),PixelFormat.Format32bppArgb)){ var d=k.LockBits(new Rectangle(0,0,w,h),ImageLockMode.ReadOnly,PixelFormat.Format32bppArgb); var q=new byte[w*h*4]; Marshal.Copy(d.Scan0,q,0,q.Length); k.UnlockBits(d); return q; } }
  static Bitmap Haz(byte[] o,int W,int H){ var bm=new Bitmap(W,H,PixelFormat.Format32bppArgb); var da=bm.LockBits(new Rectangle(0,0,W,H),ImageLockMode.WriteOnly,PixelFormat.Format32bppArgb); Marshal.Copy(o,0,da.Scan0,o.Length); bm.UnlockBits(da); return bm; }
  static byte Cl(double v){ return (byte)(v<0?0:v>255?255:v); }
  // ang: hacia donde apuntan los dedos, en grados (0 = abajo, 90 = derecha). (cx,cy) = punto del canto bajo el centro de la mano
  static Bitmap Hacer(int W,int H,double PX,double cx,double cy,double ang,int sem,byte[] piel,int pw,int ph){ var M=new Mano(sem); const int S=2; var o=new byte[W*H*4]; var ade=new float[W*H]; double A=ang*Math.PI/180, co=Math.Cos(A), si=Math.Sin(A), ca=Math.Cos(0.34), sa=Math.Sin(0.34);
    Func<V,V> gira=delegate(V v){ double x=v.x*co+v.y*si, y=-v.x*si+v.y*co; return new V(x,y*ca+v.z*sa,-y*sa+v.z*ca); };
    V luz=gira(new V(-0.3,0.72,0.62)).N(), lejos=gira(new V(0,0,1)), contra=gira(new V(0.85,0.35,-0.25)).N();
    Parallel.For(0,H,delegate(int py){ for(int px=0;px<W;px++){ double r=0,g=0,b=0,al=0; for(int s=0;s<S*S;s++){ double u=(px+(s%S+0.5)/S-cx)/PX, v=(cy-(py+(s/S+0.5)/S))/PX;
        V p=gira(new V(u,v,12)), dir=lejos*-1; double t=5; int mat=0; bool ok=false; for(int i=0;i<90&&t<24;i++){ double d=M.F(p+dir*t,out mat); if(d<0.008){ ok=true; break; } t+=d*0.8; }
        if(!ok) continue; V h=p+dir*t; if(h.y<0&&h.z<0) continue; int mm; double e=0.025; V n=new V(M.F(h+new V(e,0,0),out mm)-M.F(h-new V(e,0,0),out mm),M.F(h+new V(0,e,0),out mm)-M.F(h-new V(0,e,0),out mm),M.F(h+new V(0,0,e),out mm)-M.F(h-new V(0,0,e),out mm)).N();
        double ao=0; for(int k=1;k<=4;k++){ double dd=k*0.22; ao+=Math.Max(0,dd-M.F(h+n*dd,out mm))/dd; } ao=Math.Max(0.14,1-ao*0.4);
        double di=Math.Max(0,n.D(luz)), co2=Math.Pow(Math.Max(0,n.D(contra)),1.5), me=Math.Max(0,(luz+lejos).N().D(n)); double R,G,B;
        if(mat==1){ double q=Math.Max(0,Math.Min(1,(-h.y-1.3)/2.6)), c=(0.4+0.75*di)*Math.Max(ao,0.45)*(1+0.05*Math.Sin(h.x*34)), es=Math.Pow(me,50); R=(66+168*q)*c+190*es; G=(56+160*q)*c+182*es; B=(48+142*q)*c+165*es; }
        else { double re=0; if(mat==0){ int ix=(int)Math.Abs(h.x*40+400)%pw, iy=(int)Math.Abs((h.y-h.z)*40+400)%ph, m=(iy*pw+ix)*4; re=((piel[m+2]-128)+(piel[m+1]-128))/128.0; }
          double c=(0.16+0.92*di)*ao*(1+re*0.42), es=Math.Pow(me,mat==0?22:9)*(mat==0?44:20)*ao; if(mat==0){ R=98*c; G=78*c; B=69*c; } else { c=(0.4+0.95*di)*Math.Max(ao,0.42); R=112*c; G=76*c; B=58*c; } R+=es+5+95*co2*ao; G+=es+3+26*co2*ao; B+=es+3+22*co2*ao; }
        r+=R; g+=G; b+=B; al+=1; if(h.y<0.25) ade[py*W+px]+=1f/(S*S); }
      if(al>0){ int i=(py*W+px)*4; o[i]=Cl(b/al); o[i+1]=Cl(g/al); o[i+2]=Cl(r/al); o[i+3]=(byte)(255*al/(S*S)); } } });
    // sombra que los dedos dejan en el metal (solo del lado de la barra)
    var f=new byte[o.Length]; Parallel.For(0,H,delegate(int y){ for(int x=0;x<W;x++){ int i=(y*W+x)*4; double u=(x-cx)/PX, v=(cy-y)/PX, hy=-u*si+v*co, so=0; if(hy<-0.05){ for(int b=-3;b<=3;b++) for(int a=-3;a<=3;a++){ int xx=x-(int)(PX*0.3)+a*3, yy=y-(int)(PX*0.42)+b*3; if(xx>=0&&yy>=0&&xx<W&&yy<H) so+=ade[yy*W+xx]/49.0; } so*=0.8; }
      double al=o[i+3]/255.0, to=al+(1-al)*so; if(to<=0) continue; for(int k=0;k<3;k++) f[i+k]=(byte)(o[i+k]*al/to); f[i+3]=(byte)(255*to); } });
    return Haz(f,W,H); }
  public static void Hoja(string fp,string pan,string sal){ int w,h; byte[] q; using(var i=new Bitmap(fp)) q=Lee(i,out w,out h);
    using(var hoja=new Bitmap(1024,1024,PixelFormat.Format32bppArgb)) using(var g=Graphics.FromImage(hoja)){ g.InterpolationMode=InterpolationMode.HighQualityBicubic; g.PixelOffsetMode=PixelOffsetMode.HighQuality;
      using(var a=Hacer(400,440,34,185,220,70,7,q,w,h)) g.DrawImage(a,new Rectangle(0,0,400,440)); // izquierda: agarra las tres placas por la punta
      using(var a=Hacer(400,380,34,200,190,0,5,q,w,h)) g.DrawImage(a,new Rectangle(420,0,400,380)); // derecha: por encima de la barra de vida
      // placa: 1024 px = 483 unidades, desde y = 700; cada fila se corta por metal liso y se alarga (30 a la izquierda; la de la vida, 38 mas a la derecha)
      using(var im=new Bitmap(pan)){ int W,H; var p=Lee(im,out W,out H); for(int i=0;i<W*300*4;i+=4){ double B=p[i],G=p[i+1],R=p[i+2]; if(G>R*1.3&&G>B*1.15&&G>50){ double k=G/255.0; p[i]=Cl(60*k); p[i+1]=Cl(44*k); p[i+2]=Cl(278*k); } }
        using(var m=Haz(p,W,H)){ float P=1024f/495f, k=P/2.56f; Action<double,double,double,double,double> tr=delegate(double x0,double x1,double y0,double y1,double c){ int a=(int)Math.Round(x0*P), b=(int)Math.Round(x1*P), t=700+(int)Math.Round(y0*P), u=700+(int)Math.Round(y1*P); g.SetClip(new Rectangle(a,t,b-a,u-t)); g.DrawImage(m,new RectangleF((float)(c*P),700,1024*k,297*k),new RectangleF(0,0,1024,297),GraphicsUnit.Pixel); g.ResetClip(); };
          tr(0,495,0,27.8,44); tr(0,52,27.8,60.4,0); tr(52,67,27.8,60.4,15); tr(67,373,27.8,60.4,30); tr(373,398,27.8,60.4,55); tr(398,495,27.8,60.4,80);
          tr(0,45,60.4,88,0); tr(45,60,60.4,88,15); tr(60,495,60.4,88,30); tr(0,40,88,116,0); tr(40,55,88,116,15); tr(55,495,88,116,30); } }
      hoja.Save(sal,ImageFormat.Png); } }
  // vista previa a 2,6x con las mismas medidas del HUD
  public static void Previa(string hoja,string sal){ using(var h=new Bitmap(hoja)) using(var b=new Bitmap(1640,430)) using(var g=Graphics.FromImage(b)){ g.InterpolationMode=InterpolationMode.HighQualityBicubic; g.Clear(Color.FromArgb(90,104,96)); double k=2.6;
      Action<double,double,double,double,int,int,int,int> pon=delegate(double cx,double cy,double an,double al,int x,int y,int w,int t){ g.DrawImage(h,new RectangleF((float)((cx-an/2)*k),(float)((cy-al/2+30)*k),(float)(an*k),(float)(al*k)),new RectangleF(x,y,w,t),GraphicsUnit.Pixel); };
      pon(98+247.5,60,495,116,0,700,1024,240); pon(119,68,94,103.4,0,0,400,440); pon(531,32.6,96,91.2,420,0,400,380); b.Save(sal,ImageFormat.Png); } }
}
