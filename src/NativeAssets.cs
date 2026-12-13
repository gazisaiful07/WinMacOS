using System;
using System.Drawing;
using System.Drawing.Drawing2D;
using System.Drawing.Imaging;
using System.IO;

namespace WinMacOS.Artwork {
    public static class NativeAssets {
        private static Color C(string hex) { return ColorTranslator.FromHtml(hex); }
        private static void Polygon(Graphics g, Point[] pts) {
            using (var outline = new Pen(Color.White, 3f) { LineJoin = LineJoin.Round })
            using (var fill = new SolidBrush(Color.FromArgb(20, 24, 33))) {
                g.DrawPolygon(outline, pts); g.FillPolygon(fill, pts);
            }
        }
        private static void Stroke(Graphics g, Point[] pts) {
            using (var white = new Pen(Color.White, 5f) { StartCap = LineCap.Round, EndCap = LineCap.Round, LineJoin = LineJoin.Round })
            using (var black = new Pen(Color.FromArgb(20,24,33), 2.5f) { StartCap = LineCap.Round, EndCap = LineCap.Round, LineJoin = LineJoin.Round }) {
                g.DrawLines(white, pts); g.DrawLines(black, pts);
            }
        }
        private static Point P(int x,int y) { return new Point(x,y); }
        private static void DoubleArrow(Graphics g) {
            Stroke(g,new[]{P(4,16),P(28,16)});
            Stroke(g,new[]{P(10,10),P(4,16),P(10,22)});
            Stroke(g,new[]{P(22,10),P(28,16),P(22,22)});
        }
        private static void Rotate(Graphics g,float degrees) {
            g.TranslateTransform(16,16); g.RotateTransform(degrees); g.TranslateTransform(-16,-16);
        }
        private static void Cursor(string dir,string role) {
            int hx=16,hy=16;
            using (var bmp=new Bitmap(32,32,PixelFormat.Format32bppArgb)) {
                using(var g=Graphics.FromImage(bmp)) {
                    g.Clear(Color.Transparent); g.SmoothingMode=SmoothingMode.AntiAlias;
                    switch(role) {
                        case "Arrow": case "Help": case "AppStarting":
                            hx=4;hy=3;
                            Polygon(g,new[]{P(4,3),P(4,26),P(10,19),P(15,29),P(19,27),P(14,17),P(23,17)});
                            if(role!="Arrow") {
                                using(var b=new SolidBrush(C("#4189DC"))) g.FillEllipse(b,20,2,10,10);
                                using(var p=new Pen(Color.White,1.6f)) {
                                    if(role=="Help") { g.DrawArc(p,23,4,4,4,190,240);g.DrawLine(p,25,9,25,10); }
                                    else g.DrawLine(p,25,4,25,8);
                                }
                            } break;
                        case "Hand":
                            hx=12;hy=3;
                            Polygon(g,new[]{P(10,3),P(14,3),P(14,14),P(17,10),P(20,14),P(23,12),P(26,16),P(26,24),P(21,29),P(13,29),P(5,20),P(5,16),P(10,18)});break;
                        case "IBeam":
                            Stroke(g,new[]{P(11,5),P(21,5)}); Stroke(g,new[]{P(16,5),P(16,27)}); Stroke(g,new[]{P(11,27),P(21,27)});break;
                        case "Crosshair":
                            Stroke(g,new[]{P(16,4),P(16,12)});Stroke(g,new[]{P(16,20),P(16,28)});
                            Stroke(g,new[]{P(4,16),P(12,16)});Stroke(g,new[]{P(20,16),P(28,16)});break;
                        case "SizeNS": Rotate(g,90);DoubleArrow(g);break;
                        case "SizeNWSE": Rotate(g,45);DoubleArrow(g);break;
                        case "SizeNESW": Rotate(g,-45);DoubleArrow(g);break;
                        case "SizeWE": DoubleArrow(g);break;
                        case "SizeAll": DoubleArrow(g);Rotate(g,90);DoubleArrow(g);break;
                        case "UpArrow":
                            hx=16;hy=3;
                            Polygon(g,new[]{P(16,3),P(5,16),P(12,16),P(12,28),P(20,28),P(20,16),P(27,16)});break;
                        case "NWPen":
                            hx=4;hy=28;
                            Polygon(g,new[]{P(4,28),P(7,19),P(23,3),P(29,9),P(13,25)});break;
                        case "Wait":
                            using(var p=new Pen(Color.White,5f)) g.DrawEllipse(p,6,6,20,20);
                            using(var p=new Pen(C("#367AD1"),3f)) g.DrawArc(p,6,6,20,20,20,285);break;
                        case "No":
                            using(var p=new Pen(Color.White,5f)) {g.DrawEllipse(p,5,5,22,22);g.DrawLine(p,8,8,24,24);}
                            using(var p=new Pen(C("#C53F4A"),3f)) {g.DrawEllipse(p,5,5,22,22);g.DrawLine(p,8,8,24,24);}break;
                    }
                }
                // CUR with a 32-bit BGRA DIB and a one-bit transparency mask.
                using(var w=new BinaryWriter(File.Create(Path.Combine(dir,role+".cur")))) {
                    const int xorSize=32*32*4, andSize=32*4;
                    w.Write((ushort)0);w.Write((ushort)2);w.Write((ushort)1);
                    w.Write((byte)32);w.Write((byte)32);w.Write((byte)0);w.Write((byte)0);
                    w.Write((ushort)hx);w.Write((ushort)hy);w.Write((uint)(40+xorSize+andSize));w.Write((uint)22);
                    w.Write((uint)40);w.Write(32);w.Write(64);w.Write((ushort)1);w.Write((ushort)32);
                    w.Write((uint)0);w.Write((uint)xorSize);w.Write(0);w.Write(0);w.Write((uint)0);w.Write((uint)0);
                    for(int y=31;y>=0;y--) for(int x=0;x<32;x++) { var c=bmp.GetPixel(x,y);w.Write(c.B);w.Write(c.G);w.Write(c.R);w.Write(c.A); }
                    for(int y=31;y>=0;y--) for(int group=0;group<4;group++) {
                        byte b=0;for(int bit=0;bit<8;bit++) if(bmp.GetPixel(group*8+bit,y).A==0) b|=(byte)(128>>bit);w.Write(b);
                    }
                }
            }
        }
        private static void Icon(string dir,string role) {
            using(var bmp=new Bitmap(256,256,PixelFormat.Format32bppArgb)) {
                using(var g=Graphics.FromImage(bmp)) {
                    g.Clear(Color.Transparent);g.SmoothingMode=SmoothingMode.AntiAlias;
                    var r=new Rectangle(22,25,212,206);
                    using(var path=new GraphicsPath()) {
                        int d=45;path.AddArc(r.X,r.Y,d,d,180,90);path.AddArc(r.Right-d,r.Y,d,d,270,90);path.AddArc(r.Right-d,r.Bottom-d,d,d,0,90);path.AddArc(r.X,r.Bottom-d,d,d,90,90);path.CloseFigure();
                        using(var brush=new LinearGradientBrush(r,C("#D6EEFF"),C("#4789DB"),65f)) g.FillPath(brush,path);
                    }
                    using(var white=new SolidBrush(Color.White))
                    using(var navy=new SolidBrush(C("#23538A")))
                    using(var pen=new Pen(Color.White,12f){StartCap=LineCap.Round,EndCap=LineCap.Round}) {
                        if(role=="Computer") { g.FillRectangle(navy,55,62,146,106);g.FillRectangle(white,64,71,128,85);g.DrawLine(pen,128,169,128,192);g.DrawLine(pen,96,193,160,193); }
                        else if(role=="User") { g.FillEllipse(white,98,59,60,60);g.FillEllipse(white,70,129,116,66); }
                        else if(role=="Network") { g.DrawEllipse(pen,70,70,116,116);g.DrawEllipse(pen,105,70,46,116);g.DrawLine(pen,70,128,186,128); }
                        else { g.FillRectangle(white,86,91,84,100);g.DrawLine(pen,76,80,180,80);g.DrawLine(pen,111,66,145,66); if(role=="TrashFull") {g.FillRectangle(navy,104,112,13,62);g.FillRectangle(navy,139,112,13,62);} }
                    }
                }
                using(var ms=new MemoryStream()) {
                    bmp.Save(ms,ImageFormat.Png);byte[] data=ms.ToArray();
                    using(var w=new BinaryWriter(File.Create(Path.Combine(dir,role+".ico")))) {
                        w.Write((ushort)0);w.Write((ushort)1);w.Write((ushort)1);w.Write((byte)0);w.Write((byte)0);w.Write((byte)0);w.Write((byte)0);
                        w.Write((ushort)1);w.Write((ushort)32);w.Write((uint)data.Length);w.Write((uint)22);w.Write(data);
                    }
                }
            }
        }
        private static void Sound(string dir,string name,double f1,double f2) {
            const int rate=44100;int count=(int)(rate*0.36);
            using(var w=new BinaryWriter(File.Create(Path.Combine(dir,name+".wav")))) {
                w.Write(new[]{'R','I','F','F'});w.Write(36+count*2);w.Write(new[]{'W','A','V','E'});
                w.Write(new[]{'f','m','t',' '});w.Write(16);w.Write((ushort)1);w.Write((ushort)1);w.Write(rate);w.Write(rate*2);w.Write((ushort)2);w.Write((ushort)16);
                w.Write(new[]{'d','a','t','a'});w.Write(count*2);
                for(int i=0;i<count;i++) {
                    double t=(double)i/rate;double env=Math.Min(1,t/.012)*Math.Exp(-10*t)*Math.Min(1,(.36-t)/.03);
                    double wave=(Math.Sin(2*Math.PI*f1*t)+.4*Math.Sin(2*Math.PI*f2*t))*env*.16;
                    w.Write((short)(wave*32767));
                }
            }
        }
        public static void Generate(string directory) {
            Directory.CreateDirectory(directory);
            foreach(string s in new[]{"Arrow","Help","AppStarting","Wait","NWPen","No","SizeNS","SizeWE","Crosshair","IBeam","SizeNWSE","SizeNESW","SizeAll","UpArrow","Hand"}) Cursor(directory,s);
            foreach(string s in new[]{"Computer","User","Network","TrashFull","TrashEmpty"}) Icon(directory,s);
            Sound(directory,"Notice",660,990);Sound(directory,"Warning",330,495);Sound(directory,"Trash",440,660);Sound(directory,"Question",550,825);
        }
    }
}
