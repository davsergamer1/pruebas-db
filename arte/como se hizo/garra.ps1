# Letra propia de cortes rectos, piezas con zarpazo y logo. Todo plano: sin escamas, bisel ni brochazos
param([string]$Salida)
Add-Type -AssemblyName System.Drawing
Add-Type -ReferencedAssemblies System.Drawing -TypeDefinition @'
using System; using System.Collections.Generic; using System.Drawing; using System.Drawing.Drawing2D; using System.Drawing.Imaging; using System.Globalization; using System.Text;
public class Garra {
  static Dictionary<char,string> L = new Dictionary<char,string>();
  static string O="1.4,0 5.6,0 7,1.4 7,8.6 5.6,10 1.4,10 0,8.6 0,1.4|2.6,2.2 4.4,2.2 4.4,7.8 2.6,7.8";
  static string A="2.3,0 5.3,0 7.6,10 4.9,10 4.5,8.1 3.1,8.1 2.7,10 0,10|3.4,6 4.2,6 3.8,3.2";
  static string E="0,0 6.4,0 5.8,2.2 2.6,2.2 2.6,3.9 5.4,3.9 4.9,6 2.6,6 2.6,7.8 6.4,7.8 5.8,10 0,10";
  static string I="0,0 2.6,0 2.6,9.1 0,10", U="0,0 2.6,0 2.6,7.8 4.4,7.8 4.4,0 7,0 7,8.6 5.6,10 1.4,10 0,8.6";
  static string N="0,0 2.5,0 4.6,4.9 4.6,0 7.2,0 7.2,10 4.9,10 2.6,5 2.6,9.1 0,10";
  static string Ac(double x){ return "|"+P(x,-0.8)+" "+P(x+0.9,-2.6)+" "+P(x+2.7,-2.6)+" "+P(x+1.3,-0.8); }
  static string P(double x,double y){ return x.ToString(CultureInfo.InvariantCulture)+","+y.ToString(CultureInfo.InvariantCulture); }
  static Garra(){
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
  static void Poli(Graphics g,Brush b,float dx,float dy,params float[] p){ var l=new PointF[p.Length/2]; for(int i=0;i<l.Length;i++) l[i]=new PointF(p[2*i]+dx,p[2*i+1]+dy); g.FillPolygon(b,l); }
  static Bitmap Baja(Bitmap b,int w,int h){ var r=new Bitmap(w,h,PixelFormat.Format32bppArgb); using(var g=Graphics.FromImage(r)){ g.InterpolationMode=InterpolationMode.HighQualityBicubic; g.PixelOffsetMode=PixelOffsetMode.HighQuality; g.CompositingMode=CompositingMode.SourceCopy; g.DrawImage(b,new Rectangle(0,0,w,h)); } return r; }
  static void Blanco(Bitmap b){ for(int y=0;y<b.Height;y++) for(int x=0;x<b.Width;x++){ var c=b.GetPixel(x,y); b.SetPixel(x,y,Color.FromArgb(c.A,255,255,255)); } }
  // hoja de letras y piezas en blanco, para tenir. Devuelve la tabla de medidas en Luau
  public static string Hoja(string f){
    int S=3; var big=new Bitmap(1024*S,1024*S,PixelFormat.Format32bppArgb); var g=Graphics.FromImage(big); g.SmoothingMode=SmoothingMode.AntiAlias; g.ScaleTransform(S,S);
    var o=new StringBuilder(); double x=6,fila=0; const double U=9.4, SH=0.17, ALTO=130;
    foreach(char c in L.Keys){ double w=Ancho(c), px=(w+(10+2.6)*SH+0.9)*U; if(x+px>1018){ x=6; fila++; }
      double ox=x+0.35*U, oy=4+fila*ALTO+2.8*U; double sx=ox;
      var p=new GraphicsPath(FillMode.Alternate); Mete(p,L[c],delegate(double a,double b){ return F(sx+(a+(10-b)*SH)*U, oy+b*U); }); g.FillPath(Brushes.White,p);
      o.Append("[\""+c+"\"]={"+((int)Math.Round(x))+","+((int)fila)+","+((int)Math.Round(px))+","+w.ToString("0.0",CultureInfo.InvariantCulture)+"},"); x=Math.Round(x)+Math.Ceiling(px)+3; }
    var B=Brushes.White; float Y=790;
    Poli(g,B,4,Y, 24,0, 270,0, 246,120, 0,120); // tajo: 400 x 120 en (4,790)
    Poli(g,B,4,Y, 284,0, 326,0, 304,86, 258,120); Poli(g,B,4,Y, 340,0, 368,0, 353,56, 322,92); Poli(g,B,4,Y, 382,0, 398,0, 390,30, 372,52);
    Poli(g,B,420,Y, 24,0, 200,0, 176,120, 0,120); // sesgo: 200 x 120 en (420,790)
    Poli(g,B,640,Y, 0,0, 160,0, 160,104, 104,160, 0,160); Poli(g,B,640,Y, 160,114, 160,132, 132,160, 114,160); Poli(g,B,640,Y, 160,142, 160,160, 142,160); // carta: 160 x 160 en (640,790)
    using(var pen=new Pen(Color.White,5)){ pen.LineJoin=LineJoin.Miter; pen.Alignment=PenAlignment.Center; g.DrawPolygon(pen,new PointF[]{F(822.5,Y+2.5),F(977.5,Y+2.5),F(977.5,Y+103),F(923,Y+157.5),F(822.5,Y+157.5)}); }
    Poli(g,B,820,Y, 160,114, 160,132, 132,160, 114,160); Poli(g,B,820,Y, 160,142, 160,160, 142,160); // filo de carta en (820,790)
    // cresta: puas planas, desiguales y echadas hacia un lado, en (0,960) 1024 x 64
    var R=new Random(11); float cx=0; while(cx<1024){ float w=26+(float)R.NextDouble()*52, h=14+(float)(R.NextDouble()*R.NextDouble())*44; Poli(g,B,0,960, cx,64, cx+w*0.16f,64-h*0.55f, cx+w*0.95f,64-h, cx+w*0.72f,64-h*0.35f, cx+w,64); cx+=w; }
    g.Dispose(); var r=Baja(big,1024,1024); Blanco(r); r.Save(f,ImageFormat.Png); r.Dispose(); big.Dispose(); return o.ToString();
  }
  static void Estrella(Graphics g,Brush b,double cx,double cy,double r){ var p=new PointF[10]; for(int i=0;i<10;i++){ double a=-Math.PI/2+i*Math.PI/5, q=i%2==0?r:r*0.42; p[i]=F(cx+Math.Cos(a)*q,cy+Math.Sin(a)*q); } g.FillPolygon(b,p); }
  public static void Logo(string f, string esc){
    int S=3; var big=new Bitmap(1024*S,512*S,PixelFormat.Format32bppArgb); var g=Graphics.FromImage(big); g.SmoothingMode=SmoothingMode.AntiAlias; g.ScaleTransform(S,S);
    Color hueso=Color.FromArgb(240,232,214), jade=Color.FromArgb(34,132,82), hondo=Color.FromArgb(6,54,36), tinta=Color.FromArgb(18,16,14);
    // PRUEBAS crece hacia la derecha
    double tot=0; foreach(char c in "PRUEBAS") tot+=Ancho(c)+0.75; 
    double x0=0, W=800; var arriba=new GraphicsPath(FillMode.Alternate);
    foreach(char c in "PRUEBAS"){ double q=x0; Mete(arriba,L[c],delegate(double a,double b){ double u=(q+a)/tot, h=150+62*u; double X=26+u*W+(10-b)*0.17*h/10; double Yb=236-30*u; return F(X,Yb+12-h+b*h/10); }); x0+=Ancho(c)+0.75; }
    // DB, grande; el hueco de la D es la esfera
    var abajo=new GraphicsPath(FillMode.Alternate); double k=23.5; double by=232;
    Pon pd=delegate(double a,double b){ return F(548+(a+(10-b)*0.17)*k, by+b*k); };
    Mete(abajo,"0,0 6.8,0 9.2,2.4 9.2,7.6 6.8,10 0,10",pd);
    Pon pb=delegate(double a,double b){ return F(548+(a+10.0+(10-b)*0.17)*k, by+b*k); };
    Mete(abajo,L['B'],pb);
    // tres zarpazos de jade bajo PRUEBAS, hasta chocar con la D
    var J=new SolidBrush(jade); Poli(g,J,0,0, 40,300, 330,262, 556,256, 548,292, 330,292); Poli(g,J,0,0, 118,346, 360,312, 542,306, 534,338, 372,338); Poli(g,J,0,0, 250,390, 420,360, 530,354, 524,380, 430,382);
    foreach(var p in new GraphicsPath[]{arriba,abajo}){
      if(p==abajo) using(var pen=new Pen(tinta,14)){ pen.LineJoin=LineJoin.Miter; pen.MiterLimit=3; g.DrawPath(pen,p); }
      var bh=new SolidBrush(hondo); for(int i=12;i>0;i--){ var m=new Matrix(); m.Translate(i*0.35f,i*0.5f); var c=(GraphicsPath)p.Clone(); c.Transform(m); g.FillPath(bh,c); }
      g.FillPath(new SolidBrush(hueso),p); }
    // el corte: un tajo limpio que atraviesa PRUEBAS de lado a lado
    var st=g.Save(); g.SetClip(arriba); Poli(g,new SolidBrush(hondo),0,0, 0,214, 900,96, 900,105, 0,218); g.Restore(st);
    // esfera en la D
    PointF ce=pd(4.75,5); float r=(float)(3.2*k); g.FillEllipse(new SolidBrush(tinta),ce.X-r-3,ce.Y-r-3,2*r+6,2*r+6);
    using(var im=Image.FromFile(esc)){ g.InterpolationMode=InterpolationMode.HighQualityBicubic; g.DrawImage(im,new RectangleF(ce.X-r*1.04f,ce.Y-r*1.04f,2*r*1.04f,2*r*1.04f),new RectangleF(812,0,210,210),GraphicsUnit.Pixel); }
    var rojo=new SolidBrush(Color.FromArgb(150,16,18)); Estrella(g,rojo,ce.X-r*0.3,ce.Y-r*0.26,r*0.23); Estrella(g,rojo,ce.X+r*0.3,ce.Y-r*0.26,r*0.23); Estrella(g,rojo,ce.X-r*0.3,ce.Y+r*0.34,r*0.23); Estrella(g,rojo,ce.X+r*0.3,ce.Y+r*0.34,r*0.23);
    g.Dispose(); var o=Baja(big,1024,512); o.Save(f,ImageFormat.Png); o.Dispose(); big.Dispose();
  }
}
'@
$t=[Garra]::Hoja("$Salida\garra.png"); [IO.File]::WriteAllText("$Salida\garra.txt",$t,(New-Object Text.UTF8Encoding $false))
[Garra]::Logo("$Salida\logo2.png","C:\Users\usuario\.claude\projects\C--Users-usuario\memory\arte-shenlong-menu\escama.png")
foreach($n in 'garra','logo2'){ $a=[Drawing.Image]::FromFile("$Salida\$n.png"); $m=New-Object Drawing.Bitmap $a.Width,$a.Height; $g=[Drawing.Graphics]::FromImage($m); $g.Clear([Drawing.Color]::FromArgb(30,34,33)); $g.DrawImage($a,0,0,$a.Width,$a.Height); $g.Dispose(); $m.Save("$Salida\ver_$n.png"); $a.Dispose(); $m.Dispose() }
$t
