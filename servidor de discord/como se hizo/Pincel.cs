using System; using System.Collections.Generic; using System.Drawing; using System.Drawing.Drawing2D; using System.Drawing.Imaging; using System.Globalization; using System.IO; using System.Text.RegularExpressions;
// Dibuja con el arte del juego: letra tallada, altar, esferas y Shenlong
public class Pincel {
  const float U=9.4f; readonly string dir; readonly Dictionary<char,float[]> L=new Dictionary<char,float[]>(); readonly Bitmap letras,altar,aro,ruge;
  public static readonly Color Hueso=Color.FromArgb(244,236,218), Tinta=Color.FromArgb(10,12,12), Rubi=Color.FromArgb(196,28,40), Jade=Color.FromArgb(88,196,130);
  public Pincel(string d){ dir=d; letras=Abre("letras"); altar=Abre("altar"); aro=Abre("shenaro"); ruge=Abre("shenruge");
    foreach(Match m in Regex.Matches(File.ReadAllText(Path.Combine(d,"letras.txt")),"\\[\"(.)\"\\]=\\{(\\d+),(\\d+),(\\d+),([\\d.]+)\\}")) L[m.Groups[1].Value[0]]=new float[]{N(m,2),N(m,3),N(m,4),N(m,5)}; }
  static float N(Match m,int i){ return float.Parse(m.Groups[i].Value,CultureInfo.InvariantCulture); }
  Bitmap Abre(string n){ using(var i=Image.FromFile(Path.Combine(dir,n+".png"))) return new Bitmap(i); }
  static Graphics Lienzo(Bitmap b){ var g=Graphics.FromImage(b); g.InterpolationMode=InterpolationMode.HighQualityBicubic; g.SmoothingMode=SmoothingMode.AntiAlias; g.PixelOffsetMode=PixelOffsetMode.HighQuality; g.TextRenderingHint=System.Drawing.Text.TextRenderingHint.AntiAliasGridFit; return g; }
  static void Velo(Graphics g,int a,RectangleF r){ using(var q=new SolidBrush(Color.FromArgb(a,3,12,12))) g.FillRectangle(q,r); }
  static ImageAttributes Tinte(Color c){ var m=new ColorMatrix(new float[][]{new float[]{0,0,0,0,0},new float[]{0,0,0,0,0},new float[]{0,0,0,0,0},new float[]{0,0,0,c.A/255f,0},new float[]{c.R/255f,c.G/255f,c.B/255f,0,1}}); var a=new ImageAttributes(); a.SetColorMatrix(m); return a; }
  public bool Sabe(string t){ foreach(char c in t) if(c!=' '&&!L.ContainsKey(c)) return false; return t.Trim().Length>0; }
  public float Ancho(string t){ float x=0; foreach(char c in t) x+=c==' '?4.2f:L[c][3]+1.05f; return (x-1.05f)*U/94f; } // para letras de 1 px de alto
  void Pasa(Graphics g,string t,float x,float y,float alto,Color c){ float s=alto/94f; using(var a=Tinte(c)) foreach(char q in t){ if(q==' '){ x+=4.2f*U*s; continue; } var l=L[q]; float px=x-0.7f*U*s, py=y-2.8f*U*s, w=l[2]*s, h=126*s; g.DrawImage(letras,new PointF[]{new PointF(px,py),new PointF(px+w,py),new PointF(px,py+h)},new RectangleF(l[0],4+l[1]*130,l[2],126),GraphicsUnit.Pixel,a); x+=(l[3]+1.05f)*U*s; } }
  // y = borde de arriba de la letra; se encoge si no cabe en «max»
  public float Titulo(Graphics g,string t,float x,float y,float alto,float max,Color c){ float an=Ancho(t)*alto; if(an>max){ float k=max/an; y+=alto*(1-k)/2; alto*=k; } float b=Math.Max(2.5f,alto*0.075f); for(int i=0;i<16;i++){ double a=i*Math.PI/8; Pasa(g,t,x+(float)Math.Cos(a)*b,y+(float)Math.Sin(a)*b+b*0.4f,alto,Tinta); } Pasa(g,t,x,y,alto,c); return Ancho(t)*alto; }
  void Fondo(Graphics g,int w,int h,float sx,float sy,float sw,int velo){ g.DrawImage(altar,new RectangleF(0,0,w,h),new RectangleF(sx,sy,sw,sw*h/w),GraphicsUnit.Pixel); Velo(g,velo,new RectangleF(0,0,w,h)); }
  static void Marco(Graphics g,int w,int h){ using(var p=new Pen(Color.FromArgb(210,Rubi),5)) g.DrawLine(p,0,h-2.5f,w,h-2.5f); using(var p=new Pen(Color.FromArgb(150,Hueso),1.5f)) g.DrawLine(p,0,h-8.5f,w,h-8.5f); }
  public void Portada(string titulo,int bola,string sal){ const int W=1200,H=260; using(var b=new Bitmap(W,H)) using(var g=Lienzo(b)){ Fondo(g,W,H,120+bola*50,40,1150,105);
      g.DrawImage(ruge,new RectangleF(W-390,-14,400,405),new RectangleF(0,10,500,506),GraphicsUnit.Pixel);
      g.DrawImage(letras,new RectangleF(44,52,150,150),new RectangleF((bola-1)*142+1,777,142,142),GraphicsUnit.Pixel);
      Titulo(g,titulo,226,86,84,590,Hueso); Marco(g,W,H); b.Save(sal,ImageFormat.Png); } }
  // portada con una escena del juego: la foto a sangre, sombra a la izquierda para el título y la esfera del canal
  public void Escena(string titulo,string sub,int bola,string foto,float sx,float sy,float sw,int velo,string sal,int[] corte,string capa){ const int W=1200,H=340; using(var b=new Bitmap(W,H)) using(var g=Lienzo(b)) using(var ori=new Bitmap(foto)) using(var im=corte==null?new Bitmap(ori):ori.Clone(new Rectangle(corte[0],corte[1],corte[2],corte[3]),PixelFormat.Format32bppArgb)){
      using(var a=new ImageAttributes()){ float k=1.12f,o=-0.07f; a.SetColorMatrix(new ColorMatrix(new float[][]{new float[]{k,0,0,0,0},new float[]{0,k,0,0,0},new float[]{0,0,k,0,0},new float[]{0,0,0,1,0},new float[]{o,o,o,0,1}})); a.SetWrapMode(WrapMode.TileFlipXY); g.DrawImage(im,new Rectangle(0,0,W,H),sx,sy,sw,sw*H/W,GraphicsUnit.Pixel,a); }
      using(var q=new LinearGradientBrush(new RectangleF(-1,0,860,H),Color.FromArgb(velo,4,12,12),Color.FromArgb(0,4,12,12),0f)) g.FillRectangle(q,0,0,858,H);
      using(var q=new LinearGradientBrush(new RectangleF(0,H-121,W,121),Color.FromArgb(0,4,12,12),Color.FromArgb(170,4,12,12),90f)) g.FillRectangle(q,0,H-120,W,120);
      if(capa=="ruge") g.DrawImage(ruge,new RectangleF(W-470,-22,480,486),new RectangleF(0,10,500,506),GraphicsUnit.Pixel); else if(capa.Length>0) using(var z=new Bitmap(capa)) g.DrawImage(z,new RectangleF(W-420,-34,374,330),new RectangleF(425,0,385,340),GraphicsUnit.Pixel);
      g.DrawImage(letras,new RectangleF(40,100,140,140),new RectangleF((bola-1)*142+1,777,142,142),GraphicsUnit.Pixel);
      Titulo(g,titulo,208,108,82,620,Hueso); Titulo(g,sub,210,212,25,600,Jade); Marco(g,W,H); b.Save(sal,ImageFormat.Png); } }
  // tarjeta de llegada: la foto de la persona dentro del aro de Shenlong
  public byte[] Llegada(Image foto,string nombre,int numero){ const int W=1000,H=380; using(var b=new Bitmap(W,H)) using(var g=Lienzo(b)){ Fondo(g,W,H,330,120,1150,85);
      float k=0.60f, ox=34, oy=6, cx=ox+224*k, cy=oy+376*k, r=163*k; using(var c=new GraphicsPath()){ c.AddEllipse(cx-r,cy-r,2*r,2*r); var e=g.Save(); g.SetClip(c); g.DrawImage(foto,new RectangleF(cx-r,cy-r,2*r,2*r)); g.Restore(e); }
      g.DrawImage(aro,new RectangleF(ox,oy,512*k,608*k),new RectangleF(0,0,512,608),GraphicsUnit.Pixel);
      const float X=392; Titulo(g,"NUEVO PODER",X,84,40,560,Jade); string m=nombre.ToUpper(new CultureInfo("es-ES"));
      if(Sabe(m)) Titulo(g,m,X,154,78,560,Hueso); else { float t=66; Font f=new Font("Segoe UI",t,FontStyle.Bold,GraphicsUnit.Pixel); while(t>24&&g.MeasureString(nombre,f).Width>560){ t-=3; f.Dispose(); f=new Font("Segoe UI",t,FontStyle.Bold,GraphicsUnit.Pixel); } using(f) using(var q=new GraphicsPath()) using(var p=new Pen(Tinta,9){LineJoin=LineJoin.Round}) using(var s=new SolidBrush(Hueso)) using(var fm=new StringFormat{Trimming=StringTrimming.EllipsisCharacter,FormatFlags=StringFormatFlags.NoWrap,LineAlignment=StringAlignment.Center}){ q.AddString(nombre,f.FontFamily,(int)FontStyle.Bold,t,new RectangleF(X-8,140,590,106),fm); g.DrawPath(p,q); g.FillPath(s,q); } }
      Titulo(g,"LLEGADA "+numero,X,270,30,560,Color.FromArgb(232,80,84)); Marco(g,W,H);
      using(var s=new MemoryStream()){ b.Save(s,ImageFormat.Png); return s.ToArray(); } } }
}
