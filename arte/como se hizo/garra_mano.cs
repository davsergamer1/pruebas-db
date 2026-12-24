using System; using System.Collections.Generic; using System.Drawing; using System.Drawing.Imaging; using System.Runtime.InteropServices; using System.Threading.Tasks;
// Garra del Ozaru agarrada al canto de la barra: dedos, unas y pelo esculpidos con distancias y alumbrados pixel a pixel.
// El canto de arriba de la barra es y = 0 y su cara es z = 0; lo que queda detras de la barra no se dibuja.
public class Mano {
  struct V { public double x,y,z; public V(double a,double b,double c){ x=a; y=b; z=c; }
    public static V operator+(V a,V b){ return new V(a.x+b.x,a.y+b.y,a.z+b.z); } public static V operator-(V a,V b){ return new V(a.x-b.x,a.y-b.y,a.z-b.z); } public static V operator*(V a,double k){ return new V(a.x*k,a.y*k,a.z*k); }
    public double D(V b){ return x*b.x+y*b.y+z*b.z; } public double L(){ return Math.Sqrt(D(this)); } public V N(){ return this*(1/L()); } }
  struct C { public V a,b; public double r,s; public C(V a_,V b_,double r_,double s_){ a=a_; b=b_; r=r_; s=s_; } }
  static double Cono(V p,C c){ V q=p-c.a, d=c.b-c.a; double h=q.D(d)/d.D(d); h=h<0?0:h>1?1:h; return (q-d*h).L()-(c.r+(c.s-c.r)*h); }
  static double Sm(double a,double b,double k){ double h=Math.Max(k-Math.Abs(a-b),0)/k; return Math.Min(a,b)-h*h*k*0.25; }
  static List<C[]> dedos=new List<C[]>(); static List<C[]> unas=new List<C[]>(); static List<C> pelo=new List<C>(); static C palma1,palma2;
  static void Arma(){ double[] X={-3.35,-1.15,1.1,3.15}, K={0.92,1.06,1.0,0.86}; var R=new Random(5);
    for(int i=0;i<4;i++){ double x=X[i],k=K[i],ab=(i-1.5)*0.16; V a=new V(x*0.86,1.5,-3.2), b=new V(x,2.35*k,-0.1), c=new V(x+ab,0.55,1.75), d=new V(x+ab*1.5,-1.35*k,1.55), e=new V(x+ab*1.7,-2.75*k,1.35), f=new V(x+ab*1.7,-4.3*k,0.25);
      dedos.Add(new C[]{new C(a,b,1.15,1.16*k),new C(b,c,1.16*k,0.98*k),new C(c,d,1.02*k,0.86*k)}); unas.Add(new C[]{new C(d+new V(0,0.1,0.25),e,0.66*k,0.42*k),new C(e,f,0.42*k,0.03)}); }
    palma1=new C(new V(-2.2,1.2,-4.6),new V(2.2,1.2,-4.6),2.1,2.0); palma2=new C(new V(-1.6,1.1,-5.6),new V(1.6,1.1,-5.6),2.1,2.1);
    for(int i=0;i<210;i++){ double t=R.NextDouble()*Math.PI*1.1-0.15, z=-6.4+R.NextDouble()*2.6; V n=new V(Math.Cos(t),Math.Sin(t),0); V a=new V(n.x*(2.3+1.5*Math.Abs(n.x)),1.1+n.y*2.0,z); V b=a+new V(n.x*0.9+(R.NextDouble()-0.5)*0.9,n.y*1.1+0.35,0.35+R.NextDouble()*0.9).N()*(1.0+R.NextDouble()*1.3); pelo.Add(new C(a,b,0.4,0.02)); } }
  static double F(V p,out int mat){ double m=1e9; for(int i=0;i<4;i++){ var d=dedos[i]; double q=Sm(Sm(Cono(p,d[0]),Cono(p,d[1]),0.5),Cono(p,d[2]),0.35);
      double n=(p-d[0].b).L(), n2=(p-d[1].b).L(); q-=0.12*Math.Exp(-n*n*0.9)+0.1*Math.Exp(-n2*n2*1.2); // nudillos
      q+=0.035*Math.Sin(p.y*9+p.z*3)*Math.Exp(-n2*n2*0.8)+0.03*Math.Sin(p.z*9)*Math.Exp(-n*n*0.7); m=Sm(m,q,0.22); }
    m=Sm(m,Sm(Cono(p,palma1),Cono(p,palma2),1.2),0.9); mat=0;
    for(int i=0;i<4;i++){ double u=Math.Min(Cono(p,unas[i][0]),Cono(p,unas[i][1])); if(u<m){ m=u; mat=1; } }
    if(p.z<-1.2) foreach(var c in pelo){ double u=Cono(p,c); if(u<m){ m=u; mat=2; } } return m; }
  // PX pixeles por unidad; devuelve la imagen con el canto de la barra a la altura «canto» (px desde arriba) y el centro de la mano en el medio
  public static Bitmap Hacer(int W,int H,double PX,double canto,byte[] piel,int pw,int ph){ Arma(); const int S=2; var o=new byte[W*H*4]; double ca=Math.Cos(0.30),sa=Math.Sin(0.30),cy=Math.Cos(-0.16),sy=Math.Sin(-0.16);
    Func<V,V> gira=delegate(V v){ double y=v.y*ca+v.z*sa, z=-v.y*sa+v.z*ca; return new V(v.x*cy+z*sy,y,-v.x*sy+z*cy); }; // camara un poco por encima y a un lado
    V luz=gira(new V(0.5,0.62,0.62)).N(), lejos=gira(new V(0,0,1));
    Parallel.For(0,H,delegate(int py){ for(int px=0;px<W;px++){ double r=0,g=0,b=0,al=0; for(int s=0;s<S*S;s++){ double u=(px+(s%S+0.5)/S-W/2.0)/PX, v=(canto-(py+(s/S+0.5)/S))/PX;
          V p=gira(new V(u,v,12)), dir=lejos*-1; double t=0; int mat=0; bool ok=false; for(int i=0;i<110&&t<28;i++){ V q=p+dir*t; double d=F(q,out mat); if(d<0.006){ ok=true; break; } t+=d*0.75; }
          if(!ok) continue; V h=p+dir*t; if(h.y<0&&h.z<0) continue; int mm; double e=0.02; V n=new V(F(h+new V(e,0,0),out mm)-F(h-new V(e,0,0),out mm),F(h+new V(0,e,0),out mm)-F(h-new V(0,e,0),out mm),F(h+new V(0,0,e),out mm)-F(h-new V(0,0,e),out mm)).N();
          double ao=0; for(int k=1;k<=4;k++){ double dd=k*0.22; ao+=Math.Max(0,dd-F(h+n*dd,out mm))/dd; } ao=Math.Max(0.12,1-ao*0.42);
          double di=Math.Max(0,n.D(luz)), me=Math.Pow(Math.Max(0,(luz+lejos).N().D(n)),26), bo=Math.Pow(1-Math.Max(0,n.D(lejos)),3); double R,G,B;
          if(mat==1){ double c=(0.62+0.6*di)*Math.Max(ao,0.55); double punta=Math.Max(0,Math.Min(1,(h.y+4.2)/2.6)); R=(226-34*punta)*c+120*me; G=(214-46*punta)*c+116*me; B=(190-58*punta)*c+108*me; }
          else { double re=0; if(mat==0){ int ix=(int)Math.Abs(h.x*52+400)%pw, iy=(int)Math.Abs((h.y-h.z)*52+400)%ph, m=(iy*pw+ix)*4; re=((piel[m+2]-128)+(piel[m+1]-128))/128.0; } double c=(0.13+0.86*di)*ao*(1+re*0.6); double lu=mat==2?84:128; R=lu*c+34*me*ao+5; G=lu*0.86*c+30*me*ao+3; B=lu*0.82*c+30*me*ao+3; if(n.y>-0.2){ R+=120*bo; G+=22*bo; B+=20*bo; } }
          r+=R; g+=G; b+=B; al+=1; }
        if(al>0){ int i=(py*W+px)*4; o[i]=(byte)Math.Max(0,Math.Min(255,b/al)); o[i+1]=(byte)Math.Max(0,Math.Min(255,g/al)); o[i+2]=(byte)Math.Max(0,Math.Min(255,r/al)); o[i+3]=(byte)(255*al/(S*S)); } } });
    var bm=new Bitmap(W,H,PixelFormat.Format32bppArgb); var da=bm.LockBits(new Rectangle(0,0,W,H),ImageLockMode.WriteOnly,PixelFormat.Format32bppArgb); Marshal.Copy(o,0,da.Scan0,o.Length); bm.UnlockBits(da); return bm; }
  public static void Prueba(string fp,string sal){ byte[] q; int w,h; using(var i=new Bitmap(fp)) using(var k=i.Clone(new Rectangle(0,0,i.Width,i.Height),PixelFormat.Format32bppArgb)){ w=k.Width; h=k.Height; var d=k.LockBits(new Rectangle(0,0,w,h),ImageLockMode.ReadOnly,PixelFormat.Format32bppArgb); q=new byte[w*h*4]; Marshal.Copy(d.Scan0,q,0,q.Length); k.UnlockBits(d); }
    using(var m=Hacer(440,400,40,220,q,w,h)) using(var f=new Bitmap(440,400)) using(var g=Graphics.FromImage(f)){ g.Clear(Color.FromArgb(90,104,96)); g.FillRectangle(new SolidBrush(Color.FromArgb(26,24,24)),0,220,440,170); g.DrawImage(m,0,0,440,400); f.Save(sal,ImageFormat.Png); } }
}
