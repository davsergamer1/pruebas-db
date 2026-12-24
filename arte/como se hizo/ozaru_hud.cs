using System; using System.Drawing; using System.Drawing.Drawing2D; using System.Drawing.Imaging; using System.Runtime.InteropServices;
public class OzHud {
  static byte[] Lee(Bitmap o){ var b=o.Clone(new Rectangle(0,0,o.Width,o.Height),PixelFormat.Format32bppArgb); var d=b.LockBits(new Rectangle(0,0,b.Width,b.Height),ImageLockMode.ReadOnly,PixelFormat.Format32bppArgb); var r=new byte[b.Width*b.Height*4]; Marshal.Copy(d.Scan0,r,0,r.Length); b.UnlockBits(d); b.Dispose(); return r; }
  static Bitmap Haz(byte[] p,int w,int h){ var b=new Bitmap(w,h,PixelFormat.Format32bppArgb); var d=b.LockBits(new Rectangle(0,0,w,h),ImageLockMode.WriteOnly,PixelFormat.Format32bppArgb); Marshal.Copy(p,0,d.Scan0,p.Length); b.UnlockBits(d); return b; }
  static double Cl(double v){ return v<0?0:v>255?255:v; }
  static PointF F(double x,double y){ return new PointF((float)x,(float)y); }
  public static string Hoja(string fn,string fg,string fp,string pan,string sal){
    int X=455,Y=12,W=600,H=695; var di=new float[600*695]; byte[] a,b,q; int w,pw,ph;
    using(var i=new Bitmap(fn)){ a=Lee(i); w=i.Width; } using(var i=new Bitmap(fg)) b=Lee(i); using(var i=new Bitmap(fp)){ q=Lee(i); pw=i.Width; ph=i.Height; }
    int e=(20*w+20)*4; double fondo=(b[e]+b[e+1]+b[e+2])-(a[e]+a[e+1]+a[e+2]);
    var r=new byte[W*H*4];
    for(int y=0;y<H;y++) for(int x=0;x<W;x++){ int s=((y+Y)*w+x+X)*4, t=(y*W+x)*4;
      double al=1-((b[s]+b[s+1]+b[s+2])-(a[s]+a[s+1]+a[s+2]))/fondo; al=al<0.06?0:al>0.94?1:al; if(al<=0) continue;
      double B=a[s]/al,G=a[s+1]/al,R=a[s+2]/al; double l=0.3*R+0.6*G+0.1*B, max=Math.Max(R,Math.Max(G,B)), min=Math.Min(R,Math.Min(G,B)), sat=max>0?(max-min)/max:0;
      bool ojo=R>225&&G<40&&B<40, diente=y>395&&l>150&&sat<0.3, boca=!ojo&&R>70&&sat>0.62&&B>G*0.9;
      if(ojo){ R=255; G=46; B=24; }
      else { int m=(((y*2)%ph)*pw+(x*2)%pw)*4; double rel=((q[m+2]-128)+(q[m+1]-128))/128.0; // relieve de la piel
        double k=l/255.0, c=k*k*(3-2*k); double f=(0.42+0.95*c)/(0.42+0.95*0.5)*1.02;
        if(diente){ di[y*W+x]=1; double v=0.72+0.34*(l-150)/90; R*=v; G*=v*0.965; B*=v*0.88; }
        else if(boca){ R*=0.62*f; G*=0.4*f; B*=0.42*f; }
        else { double g=Math.Pow(l/255.0,1.35)*255*1.02; double z=1+rel*0.6; R=g*1.0*z+5; G=g*0.86*z+3; B=g*0.82*z+3; } }
      r[t]=(byte)Cl(B); r[t+1]=(byte)Cl(G); r[t+2]=(byte)Cl(R); r[t+3]=(byte)(al*255); }
    // luz de borde: rojo oscuro donde la silueta mira a la derecha y arriba
    var r2=(byte[])r.Clone(); for(int y=8;y<H-8;y++) for(int x=8;x<W-8;x++){ int t=(y*W+x)*4; if(r[t+3]<200) continue; double h1=0,h2=0; for(int d=1;d<=7;d++){ h1+=(255-r[((y-d)*W+x+d)*4+3])/255.0/7; h2+=(255-r[((y-d)*W+x-d)*4+3])/255.0/7; } double hueco=Math.Max(h1,h2); if(hueco>0.05){ r2[t+2]=(byte)Cl(r2[t+2]+150*hueco); r2[t+1]=(byte)Cl(r2[t+1]+34*hueco); r2[t]=(byte)Cl(r2[t]+26*hueco); } }
    var hoja=new Bitmap(1024,1024,PixelFormat.Format32bppArgb); var g2=Graphics.FromImage(hoja); g2.InterpolationMode=InterpolationMode.HighQualityBicubic; g2.PixelOffsetMode=PixelOffsetMode.HighQuality; g2.SmoothingMode=SmoothingMode.AntiAlias;
    using(var cab=Haz(r2,W,H)) g2.DrawImage(cab,new Rectangle(0,0,396,459));
    // colmillos sueltos, con su sombra: van por delante de la barra
    var t2=new byte[W*H*4]; for(int y=9;y<H-1;y++) for(int x=9;x<W-1;x++){ float d=0,so=0; for(int v=-1;v<=1;v++) for(int u=-1;u<=1;u++) d+=di[(y+v)*W+x+u]; d=Math.Min(1,d/6f); if(x>470) for(int v=-3;v<=3;v+=2) for(int u=-3;u<=3;u+=2) so+=di[(y-5+v)*W+x-4+u]/16f; int t=(y*W+x)*4; double al=d+(1-d)*so*0.6; if(al<=0) continue; for(int k=0;k<3;k++) t2[t+k]=(byte)(r2[t+k]*d/al); t2[t+3]=(byte)(al*255); }
    using(var dt=Haz(t2,W,H)) g2.DrawImage(dt,new Rectangle(400,0,396,459));
    // la garra, y su sombra sobre la barra
    using(var ma=Mano.Hacer(224,190,17,105,q,pw,ph)){ var pm=Lee(ma); var sm=new byte[pm.Length]; for(int y=105;y<190;y++) for(int x=0;x<224;x++){ double a1=0; for(int v=-4;v<=4;v+=2) for(int u=-4;u<=4;u+=2){ int xx=x-5+u, yy=y-6+v; if(xx>=0&&xx<224&&yy>=0&&yy<190) a1+=pm[(yy*224+xx)*4+3]/25.0; } sm[(y*224+x)*4+3]=(byte)(a1*0.65); } using(var so=Haz(sm,224,190)) g2.DrawImage(so,new Rectangle(800,0,224,190)); g2.DrawImage(ma,new Rectangle(800,0,224,190)); }
    // placa de metal con filo rubi. 2.3 px por unidad, desde y = 700; la fila de la vida lleva 30 unidades mas de metal para que quepa la garra
    using(var im=new Bitmap(pan)){ var p=Lee(im); for(int i=0;i<im.Width*300*4;i+=4){ double B=p[i],G=p[i+1],R=p[i+2]; if(G>R*1.3&&G>B*1.15&&G>50){ double kk=G/255.0; p[i]=(byte)Cl(46*kk*1.3); p[i+1]=(byte)Cl(34*kk*1.3); p[i+2]=(byte)Cl(214*kk*1.3); } }
      using(var m=Haz(p,im.Width,im.Height)){ float k=2.3f/2.56f; var donde=new RectangleF(0,700,1024*k,297*k); var todo=new RectangleF(0,0,1024,297);
        g2.SetClip(new Rectangle(0,700,1024,64)); g2.DrawImage(m,donde,todo,GraphicsUnit.Pixel); g2.SetClip(new Rectangle(0,838,1024,140)); g2.DrawImage(m,donde,todo,GraphicsUnit.Pixel);
        g2.SetClip(new Rectangle(0,764,790,74)); g2.DrawImage(m,donde,todo,GraphicsUnit.Pixel); g2.SetClip(new Rectangle(790,764,234,74)); g2.DrawImage(m,new RectangleF(69,700,1024*k,297*k),todo,GraphicsUnit.Pixel); g2.ResetClip(); } }
    g2.Dispose(); hoja.Save(sal,ImageFormat.Png); var ver=new Bitmap(1024,1024); using(var g=Graphics.FromImage(ver)){ g.Clear(Color.FromArgb(70,84,78)); g.DrawImage(hoja,0,0,1024,1024); } ver.Save(sal.Replace("ozaru_hud","ver_ozaru_hud"),ImageFormat.Png); return "fondo "+fondo;
  }
}