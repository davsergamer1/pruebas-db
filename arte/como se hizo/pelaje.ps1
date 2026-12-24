# Pelaje y piel del Ozaru: color y relieve, repetibles sin junta. Uso: -Salida <carpeta>
param([string]$Salida)
Add-Type -ReferencedAssemblies System.Drawing @'
using System; using System.Drawing; using System.Drawing.Imaging; using System.Runtime.InteropServices;
public static class Pelaje {
  const int N = 1024;
  static int W(int a) { a %= N; return a < 0 ? a + N : a; }
  static void Guarda(byte[] p, string f) {
    using (var b = new Bitmap(N, N, PixelFormat.Format32bppArgb)) {
      var d = b.LockBits(new Rectangle(0, 0, N, N), ImageLockMode.WriteOnly, PixelFormat.Format32bppArgb);
      Marshal.Copy(p, 0, d.Scan0, p.Length); b.UnlockBits(d); b.Save(f, ImageFormat.Png);
    }
  }
  static void Normal(float[] h, float k, string f) {
    var p = new byte[N * N * 4];
    for (int y = 0; y < N; y++) for (int x = 0; x < N; x++) {
      double dx = (h[y * N + W(x - 1)] - h[y * N + W(x + 1)]) * k, dy = (h[W(y + 1) * N + x] - h[W(y - 1) * N + x]) * k;
      double l = Math.Sqrt(dx * dx + dy * dy + 1); int o = (y * N + x) * 4;
      p[o + 2] = (byte)((dx / l * .5 + .5) * 255); p[o + 1] = (byte)((dy / l * .5 + .5) * 255); p[o] = (byte)((1 / l * .5 + .5) * 255); p[o + 3] = 255;
    }
    Guarda(p, f);
  }
  static void Color(float[] c, string f) {
    var p = new byte[N * N * 4];
    for (int i = 0; i < N * N; i++) { byte v = (byte)Math.Max(0, Math.Min(255, c[i] * 255)); p[i * 4] = p[i * 4 + 1] = p[i * 4 + 2] = v; p[i * 4 + 3] = 255; }
    Guarda(p, f);
  }
  public static void Pelo(string dir) {
    var r = new Random(4); var c = new float[N * N]; var h = new float[N * N];
    for (int i = 0; i < N * N; i++) { c[i] = .3f; }
    int total = 15000;
    for (int s = 0; s < total; s++) {
      double x = r.NextDouble() * N, y = r.NextDouble() * N, L = 90 + r.NextDouble() * 130, w = 2.2 + r.NextDouble() * 3.2;
      double fase = Math.Sin(x / N * Math.PI * 6) * .22 + Math.Sin(y / N * Math.PI * 4 + 1) * .16; // el pelo ondea por mechones
      double a = fase + (r.NextDouble() - .5) * .34, curva = (r.NextDouble() - .5) * .006;
      double tono = .5 + r.NextDouble() * .42, alto = (double)s / total * .55 + .2;
      for (double t = 0; t < L; t += .7) {
        double u = t / L, g = w * (u < .15 ? .6 + u * 2.7 : 1 - Math.Pow((u - .15) / .85, 2) * .92);
        double an = a + curva * t; x += Math.Sin(an) * .7; y += Math.Cos(an) * .7;
        int q = (int)Math.Ceiling(g);
        for (int d = -q; d <= q; d++) {
          double e = (d - (x - Math.Floor(x))) / g; if (Math.Abs(e) > 1) continue;
          double pf = Math.Sqrt(1 - e * e); int o = W((int)y) * N + W((int)Math.Floor(x) + d);
          float nh = (float)(alto + pf * .16 + u * .1);
          if (nh > h[o] - .12f) { h[o] = nh; c[o] = (float)(tono * (.45 + .55 * pf) * (.62 + .45 * u)); }
        }
      }
    }
    Color(c, dir + "\\pelo_c.png"); Normal(h, 7, dir + "\\pelo_n.png");
  }
  static double Ruido(double x, double y, int per, int sem) {
    int xi = (int)Math.Floor(x), yi = (int)Math.Floor(y); double fx = x - xi, fy = y - yi; fx = fx * fx * (3 - 2 * fx); fy = fy * fy * (3 - 2 * fy);
    Func<int, int, double> v = (a, b) => { a = ((a % per) + per) % per; b = ((b % per) + per) % per; int k = a * 374761393 + b * 668265263 + sem * 982451653; k = (k ^ (k >> 13)) * 1274126177; return ((k ^ (k >> 16)) & 0xffff) / 65535.0; };
    return (v(xi, yi) * (1 - fx) + v(xi + 1, yi) * fx) * (1 - fy) + (v(xi, yi + 1) * (1 - fx) + v(xi + 1, yi + 1) * fx) * fy;
  }
  public static void Piel(string dir) { // celdas de piel con pliegues
    var r = new Random(9); int G = 46; var px = new double[G * G]; var py = new double[G * G];
    for (int i = 0; i < G * G; i++) { px[i] = r.NextDouble(); py[i] = r.NextDouble(); }
    var c = new float[N * N]; var h = new float[N * N];
    for (int y = 0; y < N; y++) for (int x = 0; x < N; x++) {
      double gx = x * (double)G / N + (Ruido(x / 64.0, y / 64.0, 16, 1) - .5) * 1.6, gy = y * (double)G / N + (Ruido(x / 64.0, y / 64.0, 16, 2) - .5) * 1.6;
      int cx = (int)Math.Floor(gx), cy = (int)Math.Floor(gy); double d1 = 9, d2 = 9;
      for (int j = -1; j <= 1; j++) for (int i = -1; i <= 1; i++) {
        int k = (((cy + j) % G + G) % G) * G + ((cx + i) % G + G) % G; double dx = cx + i + px[k] - gx, dy = cy + j + py[k] - gy, d = Math.Sqrt(dx * dx + dy * dy);
        if (d < d1) { d2 = d1; d1 = d; } else if (d < d2) d2 = d;
      }
      double s = Math.Min(1, (d2 - d1) * 3.2); s = s * s * (3 - 2 * s);
      double arr = Math.Abs(Ruido(x / 32.0, y / 128.0, 32, 5) - .5) * 2; // arrugas largas
      double p = Ruido(x / 128.0, y / 128.0, 8, 7);
      h[y * N + x] = (float)(s * .5 + Math.Min(1, arr * 3.5) * .5); c[y * N + x] = (float)((.62 + .3 * s) * (.8 + .2 * Math.Min(1, arr * 3.5)) * (.88 + .24 * p));
    }
    Color(c, dir + "\\piel_c.png"); Normal(h, 2.6f, dir + "\\piel_n.png");
  }
}
'@
[Pelaje]::Pelo($Salida); [Pelaje]::Piel($Salida)
