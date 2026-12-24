using System; using System.Collections.Generic; using System.Drawing; using System.Drawing.Drawing2D; using System.Drawing.Imaging; using System.Globalization; using System.Text; using System.Runtime.InteropServices;
public class Shen {
  static Dictionary<char,string> L = new Dictionary<char,string>();
  static string O="1.4,0 5.6,0 7,1.4 7,8.6 5.6,10 1.4,10 0,8.6 0,1.4|2.6,2.2 4.4,2.2 4.4,7.8 2.6,7.8";
  static string A="2.3,0 5.3,0 7.6,10 4.9,10 4.5,8.1 3.1,8.1 2.7,10 0,10|3.4,6 4.2,6 3.8,3.2";
  static string E="0,0 6.4,0 5.8,2.2 2.6,2.2 2.6,3.9 5.4,3.9 4.9,6 2.6,6 2.6,7.8 6.4,7.8 5.8,10 0,10";
  static string I="0,0 2.6,0 2.6,9.1 0,10", U="0,0 2.6,0 2.6,7.8 4.4,7.8 4.4,0 7,0 7,8.6 5.6,10 1.4,10 0,8.6";
  static string N="0,0 2.5,0 4.6,4.9 4.6,0 7.2,0 7.2,10 4.9,10 2.6,5 2.6,9.1 0,10";
  static string Ac(double x){ return "|"+P(x,-0.8)+" "+P(x+0.9,-2.6)+" "+P(x+2.7,-2.6)+" "+P(x+1.3,-0.8); }
  static string P(double x,double y){ return x.ToString(CultureInfo.InvariantCulture)+","+y.ToString(CultureInfo.InvariantCulture); }
  static Shen(){
    L['A']=A; L['B']="0,0 5.6,0 7,1.4 7,3.9 6.1,4.9 7.2,6 7.2,8.6 5.8,10 0,10|2.6,2 4.4,2 4.4,3.9 2.6,3.9|2.6,6 4.6,6 4.6,7.9 2.6,7.9";
    L['C']="1.4,0 6.6,0 5.9,2.2 2.6,2.2 2.6,7.8 6.6,7.8 5.9,10 1.4,10 0,8.6 0,1.4"; L['D']="0,0 5.4,0 7.2,1.8 7.2,8.2 5.4,10 0,10|2.6,2.2 4.6,2.2 4.6,7.8 2.6,7.8";
    L['E']=E; L['F']="0,0 6.4,0 5.8,2.2 2.6,2.2 2.6,4.1 5.4,4.1 4.9,6.3 2.6,6.3 2.6,9.1 0,10";
    L['G']="1.4,0 7,0 6.3,2.2 2.6,2.2 2.6,7.8 4.4,7.8 4.4,6.3 3.6,6.3 3.6,4.4 7,4.4 7,10 1.4,10 0,8.6 0,1.4";
    L['H']="0,0 2.6,0 2.6,3.9 4.4,3.9 4.4,0 7,0 7,9.1 4.4,10 4.4,6.1 2.6,6.1 2.6,9.1 0,10"; L['I']=I; L['J']="4,0 6.6,0 6.6,8.6 5.2,10 0,10 0.6,7.8 4,7.8";
    L['K']="0,0 2.6,0 2.6,3.8 4.3,0 7.2,0 4.9,4.9 7.4,10 4.5,10 2.6,6.1 2.6,9.1 0,10"; L['L']="0,0 2.6,0 2.6,7.8 6.4,7.8 5.8,10 0,10";
    L['M']="0,0 2.5,0 4.3,3.6 6.1,0 8.6,0 8.6,9.1 6.1,10 6.1,4.8 4.9,7.2 3.7,7.2 2.5,4.8 2.5,9.1 0,10"; L['N']=N; L['O']=O;
    L['P']="0,0 5.6,0 7,1.4 7,5 5.6,6.4 2.6,6.4 2.6,9.1 0,10|2.6,2.1 4.4,2.1 4.4,4.3 2.6,4.3"; L['Q']="1.4,0 5.6,0 7,1.4 7,8 8,10.6 5.4,10 1.4,10 0,8.6 0,1.4|2.6,2.2 4.4,2.2 4.4,7.8 2.6,7.8";
    L['R']="0,0 5.6,0 7,1.4 7,4.6 5.9,5.9 7.2,10 4.5,10 3.4,6.4 2.6,6.4 2.6,9.1 0,10|2.6,2.1 4.4,2.1 4.4,4.3 2.6,4.3";
    L['S']="1.4,0 7,0 6.3,2.2 2.6,2.2 2.6,3.9 5.6,3.9 7,5.3 7,8.6 5.6,10 0,10 0.7,7.8 4.4,7.8 4.4,6.1 1.4,6.1 0,4.7 0,1.4";
    L['T']="0,0 7,0 6.4,2.2 4.8,2.2 4.8,9.1 2.2,10 2.2,2.2 0,2.2"; L['U']=U; L['V']="0,0 2.7,0 3.8,6 4.9,0 7.6,0 5.2,10 2.4,10";
    L['W']="0,0 2.5,0 3.1,5.6 4.2,1.6 6,1.6 7.1,5.6 7.7,0 10.2,0 8.6,10 6.4,10 5.1,5.6 3.8,10 1.6,10"; L['X']="0,0 2.9,0 3.9,2.8 4.9,0 7.6,0 5.4,5 7.7,10 4.8,10 3.8,7.2 2.8,10 0,10 2.3,5";
    L['Y']="0,0 2.8,0 3.8,3.2 4.8,0 7.6,0 5.1,6 5.1,9.1 2.5,10 2.5,6"; L['Z']="0,0 7,0 7,2.4 3.3,7.8 7,7.8 6.4,10 0,10 0,7.6 3.7,2.2 0,2.2";
    L['\u00C1']=A+Ac(2.9); L['\u00C9']=E+Ac(2); L['\u00CD']=I+Ac(0.4); L['\u00D3']=O+Ac(2.4); L['\u00DA']=U+Ac(2.4); L['\u00D1']=N+"|1.4,-0.9 2,-2.4 6,-2.4 5.4,-0.9";
    L['0']=O; L['1']="0,1.2 2,0 4,0 4,9.1 1.4,10 1.4,2.8 0,2.8"; L['2']="0,0 5.6,0 7,1.4 7,4.7 5.6,6.1 2.6,6.1 2.6,7.8 7,7.8 6.4,10 0,10 0,5.3 1.4,3.9 4.4,3.9 4.4,2.2 0,2.2";
    L['3']="0,0 5.6,0 7,1.4 7,3.9 6.2,5 7,6.1 7,8.6 5.6,10 0,10 0.6,7.8 4.4,7.8 4.4,6.1 1.4,6.1 1.4,3.9 4.4,3.9 4.4,2.2 0,2.2"; L['4']="0,0 2.6,0 2.6,3.9 4.4,3.9 4.4,0 7,0 7,9.1 4.4,10 4.4,6.1 0,6.1";
    L['5']="0,0 7,0 6.4,2.2 2.6,2.2 2.6,3.9 5.6,3.9 7,5.3 7,8.6 5.6,10 0,10 0.6,7.8 4.4,7.8 4.4,6.1 0,6.1"; L['6']="1.4,0 7,0 6.4,2.2 2.6,2.2 2.6,3.9 5.6,3.9 7,5.3 7,8.6 5.6,10 1.4,10 0,8.6 0,1.4|2.6,6 4.4,6 4.4,7.9 2.6,7.9";
    L['7']="0,0 7,0 7,2.4 4.4,10 1.6,10 4.2,2.2 0,2.2"; L['8']="1.4,0 5.6,0 7,1.4 7,3.9 6.2,5 7,6.1 7,8.6 5.6,10 1.4,10 0,8.6 0,6.1 0.8,5 0,3.9 0,1.4|2.6,2.1 4.4,2.1 4.4,3.9 2.6,3.9|2.6,6 4.4,6 4.4,7.9 2.6,7.9";
    L['9']="1.4,0 5.6,0 7,1.4 7,8.6 5.6,10 0,10 0.6,7.8 4.4,7.8 4.4,6.1 1.4,6.1 0,4.7 0,1.4|2.6,2.1 4.4,2.1 4.4,4 2.6,4";
    L['!']="0,0 2.7,0 2.1,6.4 0.6,6.4|0.1,7.7 2.5,7.7 2.5,10 0.1,10"; L['\u00A1']="0.1,0 2.5,0 2.5,2.3 0.1,2.3|0.6,3.6 2.1,3.6 2.7,10 0,10"; L['.']="0,7.7 2.4,7.7 2.4,10 0,10"; L['-']="0,3.9 3.8,3.9 3.8,6.1 0,6.1"; L['_']="0,8.6 6,8.6 6,10 0,10";
    L['%']="0,0 3.2,0 3.2,3.4 0,3.4|6.4,0 8.4,0 3.4,10 1.4,10|5.6,6.6 8.8,6.6 8.8,10 5.6,10"; L['+']="2.2,2 4.4,2 4.4,3.9 6.4,3.9 6.4,6.1 4.4,6.1 4.4,8 2.2,8 2.2,6.1 0.2,6.1 0.2,3.9 2.2,3.9";
  }
  public delegate PointF Pon(double x,double y);
  static double Ancho(char c){ double m=0; foreach(var q in L[c].Split('|')) foreach(var p in q.Split(' ')) { double x=double.Parse(p.Split(',')[0],CultureInfo.InvariantCulture); if(x>m&&!(q.Contains("-2.6")||q.Contains("-2.4"))) m=x; } return m; }
  static void Mete(GraphicsPath g,string d,Pon f){ foreach(var q in d.Split('|')){ var l=new List<PointF>(); foreach(var p in q.Split(' ')){ var s=p.Split(','); l.Add(f(double.Parse(s[0],CultureInfo.InvariantCulture),double.Parse(s[1],CultureInfo.InvariantCulture))); } g.AddPolygon(l.ToArray()); } }
  static PointF F(double x,double y){ return new PointF((float)x,(float)y); }
  static Bitmap Baja(Bitmap b,int w,int h){ var r=new Bitmap(w,h,PixelFormat.Format32bppArgb); using(var g=Graphics.FromImage(r)){ g.InterpolationMode=InterpolationMode.HighQualityBicubic; g.PixelOffsetMode=PixelOffsetMode.HighQuality; g.CompositingMode=CompositingMode.SourceCopy; g.DrawImage(b,new Rectangle(0,0,w,h)); } return r; }
  static byte[] Lee(Bitmap b){ var d=b.LockBits(new Rectangle(0,0,b.Width,b.Height),ImageLockMode.ReadOnly,PixelFormat.Format32bppArgb); var o=new byte[d.Stride*b.Height]; Marshal.Copy(d.Scan0,o,0,o.Length); b.UnlockBits(d); return o; }
  static Bitmap Hace(float[] a,int W,int H,Color c){ var o=new byte[W*H*4]; for(int i=0;i<W*H;i++){ o[4*i]=c.B; o[4*i+1]=c.G; o[4*i+2]=c.R; o[4*i+3]=(byte)Math.Max(0,Math.Min(255,a[i]*255)); } var b=new Bitmap(W,H,PixelFormat.Format32bppArgb); var d=b.LockBits(new Rectangle(0,0,W,H),ImageLockMode.WriteOnly,PixelFormat.Format32bppArgb); Marshal.Copy(o,0,d.Scan0,o.Length); b.UnlockBits(d); return b; }
  static float[] Borra(float[] a,int W,int H,int r){ var s=(float[])a.Clone(); var t=new float[a.Length]; for(int q=0;q<3;q++){
      for(int y=0;y<H;y++){ float m=0; for(int x=-r;x<W;x++){ if(x+r<W) m+=s[y*W+x+r]; if(x-r-1>=0) m-=s[y*W+x-r-1]; if(x>=0) t[y*W+x]=m/(2*r+1); } }
      for(int x=0;x<W;x++){ float m=0; for(int y=-r;y<H;y++){ if(y+r<H) m+=t[(y+r)*W+x]; if(y-r-1>=0) m-=t[(y-r-1)*W+x]; if(y>=0) s[y*W+x]=m/(2*r+1); } } } return s; }
  static float[] Tinte(GraphicsPath p,int W,int H,int S){ var b=new Bitmap(W*S,H*S,PixelFormat.Format32bppArgb); using(var g=Graphics.FromImage(b)){ g.SmoothingMode=SmoothingMode.AntiAlias; g.ScaleTransform(S,S); g.FillPath(Brushes.White,p); } var d=Lee(b); var a=new float[W*S*H*S]; for(int i=0;i<a.Length;i++) a[i]=d[4*i+3]/255f; b.Dispose(); return a; }
  public delegate double Alto(double x,double y); // -1 arriba, 0 en medio, 1 abajo
  // los trazos se abren en las puntas y se afinan en medio, como tallados a cincel; las esquinas se redondean apenas
  static float[] Talla(float[] a,int W,int H,int S,int r,double abre,double afina,Alto v){ var s=Borra(a,W,H,r); for(int y=0;y<H;y++) for(int x=0;x<W;x++){ int i=y*W+x; if(s[i]<=0.02f){ s[i]=0; continue; } double q=Math.Min(1,Math.Abs(v((x+0.5)/S,(y+0.5)/S))); double t=0.5+afina-(afina+abre)*q*q; s[i]=(float)Math.Max(0,Math.Min(1,(s[i]-t)*r*2.2+0.5)); } return s; }
  static float[] Crece(float[] a,int W,int H,int r){ var s=Borra(a,W,H,r); for(int i=0;i<s.Length;i++) s[i]=Math.Max(a[i],Math.Max(0,Math.Min(1,(s[i]-0.05f)*14))); return s; }
  static void Estrella(Graphics g,Brush b,double cx,double cy,double r){ var p=new PointF[10]; for(int i=0;i<10;i++){ double a=-Math.PI/2+i*Math.PI/5, q=i%2==0?r:r*0.42; p[i]=F(cx+Math.Cos(a)*q,cy+Math.Sin(a)*q); } g.FillPolygon(b,p); }
  static double[][] E7={new double[]{0,0},new double[]{-0.27,0.16,0.27,-0.16},new double[]{0,-0.3,-0.3,0.2,0.3,0.2},new double[]{-0.27,-0.25,0.27,-0.25,-0.27,0.29,0.27,0.29},new double[]{0,-0.38,-0.38,-0.08,0.38,-0.08,-0.24,0.36,0.24,0.36},new double[]{0,-0.42,-0.37,-0.18,0.37,-0.18,-0.37,0.24,0.37,0.24,0,0.46},new double[]{0,0,0,-0.46,-0.4,-0.22,0.4,-0.22,-0.4,0.24,0.4,0.24,0,0.47}};
  static void Bola(Graphics g,Image im,int n,float cx,float cy,float r){ g.InterpolationMode=InterpolationMode.HighQualityBicubic; g.DrawImage(im,new RectangleF(cx-r,cy-r,2*r,2*r),new RectangleF(813,1,208,208),GraphicsUnit.Pixel);
    var rojo=new SolidBrush(Color.FromArgb(168,16,18)); var e=E7[n-1]; for(int i=0;i<e.Length;i+=2) Estrella(g,rojo,cx+e[i]*r,cy+e[i+1]*r,r*(n==1?0.42:n<5?0.25:0.2)); }
  // placa de esquinas metidas hacia dentro, como los letreros del templo
  static GraphicsPath Placa(float x,float y,float w,float h,float r){ var p=new GraphicsPath(); p.AddArc(x-r,y-r,2*r,2*r,90,-90); p.AddArc(x+w-r,y-r,2*r,2*r,180,-90); p.AddArc(x+w-r,y+h-r,2*r,2*r,270,-90); p.AddArc(x-r,y+h-r,2*r,2*r,0,-90); p.CloseFigure(); return p; }
  public static string Hoja(string f,string esc,string puas){
    const int S=3,W=1024,H=1024; const double U=9.4,M=0.7,ALTO=130; var o=new StringBuilder(); double x=4,fila=0; var todo=new GraphicsPath(FillMode.Alternate);
    foreach(char c in L.Keys){ double w=Ancho(c), px=Math.Ceiling((w+2*M)*U); if(x+px>1018){ x=4; fila++; } double ox=x+M*U, oy=4+fila*ALTO+2.8*U;
      Mete(todo,L[c],delegate(double a,double b){ return F(ox+a*U,oy+b*U); });
      o.Append("[\""+c+"\"]={"+((int)x)+","+((int)fila)+","+((int)px)+","+w.ToString("0.0",CultureInfo.InvariantCulture)+"},"); x+=px+3; }
    var m=Talla(Tinte(todo,W,H,S),W*S,H*S,S,5,0.4,0.16,delegate(double a,double b){ double z=(b-4)-Math.Floor((b-4)/ALTO)*ALTO; return (z/U-2.8)/5-1; });
    var hb=Hace(m,W*S,H*S,Color.White); var r=Baja(hb,W,H); hb.Dispose();
    using(var g=Graphics.FromImage(r)){ g.SmoothingMode=SmoothingMode.AntiAlias; g.FillPath(Brushes.White,Placa(4,660,96,96,24));
      using(var pen=new Pen(Color.White,5)) g.DrawPath(pen,Placa(112.5f,662.5f,91,91,24));
      using(var im=Image.FromFile(esc)) for(int n=1;n<=7;n++) Bola(g,im,n,(n-1)*142+72,848,68);
      using(var pu=Image.FromFile(puas)) g.DrawImage(pu,new Rectangle(0,960,1024,64),new Rectangle(0,960,1024,64),GraphicsUnit.Pixel); }
    r.Save(f,ImageFormat.Png); r.Dispose(); return o.ToString(); }
  static void Capa(Graphics g,float[] a,int W,int H,Color c,float dx,float dy,int w,int h){ using(var b=Hace(a,W,H,c)) g.DrawImage(b,new RectangleF(dx,dy,w,h),new RectangleF(0,0,W,H),GraphicsUnit.Pixel); }
  public static void Logo(string f,string esc,string shen){
    const int S=2,W=1024,H=512; var r=new Bitmap(W*S,H*S,PixelFormat.Format32bppArgb); var g=Graphics.FromImage(r); g.SmoothingMode=SmoothingMode.AntiAlias; g.InterpolationMode=InterpolationMode.HighQualityBicubic; g.ScaleTransform(S,S);
    Color hueso=Color.FromArgb(244,236,218), tinta=Color.FromArgb(14,13,12), rubi=Color.FromArgb(186,22,34);
    using(var im=(Bitmap)Image.FromFile(shen)){ g.DrawImage(im,new PointF[]{F(1024,0),F(0,0),F(1024,512)},new RectangleF(0,0,1000,507),GraphicsUnit.Pixel); }
    double tot=-1.05; foreach(char c in "PRUEBAS") tot+=Ancho(c)+1.05; double x0=0; var uno=new GraphicsPath(FillMode.Alternate); const double A=640, X0=22, B1=262;
    foreach(char c in "PRUEBAS"){ double q=x0; Mete(uno,L[c],delegate(double a,double b){ double u=(q+a)/tot, z=2*u-1, h=128+44*z*z; return F(X0+u*A,B1-h+b*h/10); }); x0+=Ancho(c)+1.05; }
    var dos=new GraphicsPath(FillMode.Alternate); const double k=20.5, dx=150, dy=282; Mete(dos,"0,0 6.8,0 9.4,2.4 9.4,7.6 6.8,10 0,10",delegate(double a,double b){ return F(dx+a*k,dy+b*k); }); Mete(dos,L['B'],delegate(double a,double b){ return F(dx+(a*1.12+10.3)*k,dy+b*k); });
    var m1=Talla(Tinte(uno,W,H,S),W*S,H*S,S,7,0.4,0.14,delegate(double a,double b){ double z=2*(a-X0)/A-1, h=128+44*z*z; return (b-(B1-h))/h*2-1; });
    var m2=Talla(Tinte(dos,W,H,S),W*S,H*S,S,8,0.38,0.12,delegate(double a,double b){ return (b-dy)/(10*k)*2-1; });
    foreach(var a in new float[][]{m2,m1}){ bool db=a==m2; Capa(g,Crece(a,W*S,H*S,db?11:9),W*S,H*S,tinta,0,3,W,H); if(db) Capa(g,Crece(a,W*S,H*S,4),W*S,H*S,hueso,0,0,W,H); Capa(g,a,W*S,H*S,db?rubi:hueso,0,0,W,H); }
    using(var im=Image.FromFile(esc)){ float cx=(float)(dx+4.75*k), cy=(float)(dy+5*k), rr=(float)(3.3*k); g.FillEllipse(new SolidBrush(tinta),cx-rr-4,cy-rr-4,2*rr+8,2*rr+8); Bola(g,im,4,cx,cy,rr); }
    g.Dispose(); var o=Baja(r,W,H); o.Save(f,ImageFormat.Png); o.Dispose(); r.Dispose(); }
}
