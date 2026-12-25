using System;
using System.Drawing;
using System.Drawing.Drawing2D;
using System.Drawing.Imaging;

public static class PulirBanners {
    static Color C(int a, Color c) { return Color.FromArgb(a, c.R, c.G, c.B); }
    static PointF P(float x, float y) { return new PointF(x,y); }
    static void Line(Graphics g, Color c, float width, params PointF[] pts) {
        using (var p = new Pen(c,width)) { p.LineJoin=LineJoin.Round; g.DrawLines(p,pts); }
    }
    static void Poly(Graphics g, Color c, params PointF[] pts) {
        using(var b=new SolidBrush(c)) g.FillPolygon(b,pts);
    }
    public static void Render(string input, string output, int rgb, int seed) {
        Color accent=Color.FromArgb(rgb>>16 & 255,rgb>>8 & 255,rgb & 255);
        Color gold=Color.FromArgb(255,193,91), ink=Color.FromArgb(13,17,31);
        using(var src=new Bitmap(input)) using(var dst=new Bitmap(src.Width,src.Height,PixelFormat.Format32bppArgb))
        using(var g=Graphics.FromImage(dst)) {
            int w=src.Width,h=src.Height;
            g.SmoothingMode=SmoothingMode.AntiAlias;
            g.InterpolationMode=InterpolationMode.HighQualityBicubic;
            g.PixelOffsetMode=PixelOffsetMode.HighQuality;
            // A gentle contrast and color adjustment keeps the original character artwork intact.
            using(var ia=new ImageAttributes()) {
                ia.SetColorMatrix(new ColorMatrix(new float[][] {
                    new float[]{1.055f,0,0,0,0},new float[]{0,1.055f,0,0,0},
                    new float[]{0,0,1.055f,0,0},new float[]{0,0,0,1,0},
                    new float[]{-.018f,-.018f,-.018f,0,1}}));
                g.DrawImage(src,new Rectangle(0,0,w,h),0,0,w,h,GraphicsUnit.Pixel,ia);
            }
            // Thin, layered ink and metallic edges inspired by printed action comics.
            using(var b=new LinearGradientBrush(new Rectangle(0,0,w,24),C(110,ink),C(0,ink),90f)) g.FillRectangle(b,0,0,w,24);
            using(var b=new LinearGradientBrush(new Rectangle(0,h-24,w,24),C(0,ink),C(145,ink),90f)) g.FillRectangle(b,0,h-24,w,24);
            var rng=new Random(seed);
            // Reflected ki light along the perimeter.
            using(var b=new LinearGradientBrush(new Rectangle(0,0,w,18),C(65,accent),C(0,accent),90f)) g.FillRectangle(b,0,0,w,18);
            using(var b=new LinearGradientBrush(new Rectangle(0,h-18,w,18),C(0,accent),C(75,accent),90f)) g.FillRectangle(b,0,h-18,w,18);
            // Broken, tapered energy arcs at the corners of the frame.
            for(int corner=0;corner<4;corner++) {
                bool right=(corner%2)==1, bottom=corner>=2;
                float scale=(float)(.8+rng.NextDouble()*.4);
                PointF[] local={P(10,38),P(29,24),P(22,25),P(51,13),P(45,22),P(75,13)};
                PointF[] arc=new PointF[local.Length];
                for(int n=0;n<local.Length;n++) {
                    float x=local[n].X*scale, y=local[n].Y*scale;
                    arc[n]=P(right?w-x:x,bottom?h-y:y);
                }
                Line(g,C(45,accent),6,arc); Line(g,C(120,accent),2.5f,arc);
                Line(g,Color.FromArgb(170,255,235,189),.9f,arc);
            }
            // Small motion strokes stay near the outer edges, clear of lettering and faces.
            for(int side=0;side<2;side++) {
                for(int i=0;i<22;i++) {
                    float x=12+rng.Next(0,165), y=8+rng.Next(0,24), len=8+rng.Next(0,44);
                    if(side==1) { x=w-x; y=h-y; }
                    float dir=side==0?1:-1;
                    Line(g,C(22+rng.Next(0,32),i%3==0?gold:accent),1.1f,P(x,y),P(x+dir*len,y-dir*len*.18f));
                }
            }
            // Halftone accents confined to the corner margins.
            for(int side=0;side<2;side++) for(int row=0;row<5;row++) for(int col=0;col<13;col++) {
                float x=14+col*6+(row%2)*3, y=14+row*5;
                float r=(1-col/15f)*(1-row/7f)*1.35f;
                if(side==1) {x=w-x;y=h-y;}
                using(var b=new SolidBrush(C(65,accent))) g.FillEllipse(b,x-r,y-r,r*2,r*2);
            }
            using(var p=new Pen(C(230,ink),4)) g.DrawRectangle(p,2,2,w-4,h-4);
            using(var p=new Pen(C(200,accent),1.7f)) g.DrawRectangle(p,6,6,w-12,h-12);
            Line(g,C(170,gold),1,P(16,10),P(w*.31f,10));
            Line(g,C(170,gold),1,P(w*.69f,h-10),P(w-16,h-10));
            // Angular corner plates and short diagonal cuts.
            Poly(g,C(220,ink),P(0,0),P(84,0),P(65,8),P(10,8),P(0,20));
            Line(g,C(235,accent),2,P(2,21),P(12,8),P(65,8),P(85,2));
            Poly(g,C(220,ink),P(w,h),P(w-84,h),P(w-65,h-8),P(w-10,h-8),P(w,h-20));
            Line(g,C(235,accent),2,P(w-2,h-21),P(w-12,h-8),P(w-65,h-8),P(w-85,h-2));
            for(int i=0;i<3;i++) {
                float x=88+i*8;
                Line(g,C(185,accent),2,P(x,3),P(x-5,9));
                Line(g,C(185,accent),2,P(w-x,h-3),P(w-x+5,h-9));
            }
            dst.Save(output,ImageFormat.Png);
        }
    }
}
