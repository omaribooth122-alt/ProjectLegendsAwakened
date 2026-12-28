<#
.SYNOPSIS
    Generates crisp 128x128 anime energy orb, special Resonance Core, and Rift Hazard textures
    into assets/art/orbs/ for the Meridian Resonance Orb-Matching RPG Combat System.
#>
$ErrorActionPreference = "Stop"
$ProjectRoot = Split-Path -Parent $PSScriptRoot
$OrbDir = Join-Path $ProjectRoot "assets\art\orbs"
New-Item -ItemType Directory -Path $OrbDir -Force | Out-Null

Add-Type -AssemblyName System.Drawing

$csharp = @"
using System;
using System.IO;
using System.Drawing;
using System.Drawing.Drawing2D;
using System.Drawing.Imaging;

public static class LegendsOrbArt {
    private static Graphics MakeG(Bitmap bmp) {
        Graphics g = Graphics.FromImage(bmp);
        g.SmoothingMode = SmoothingMode.AntiAlias;
        g.InterpolationMode = InterpolationMode.HighQualityBicubic;
        g.PixelOffsetMode = PixelOffsetMode.HighQuality;
        g.CompositingQuality = CompositingQuality.HighQuality;
        return g;
    }

    public static void DrawEnergyOrb(string dst, string kind, Color core, Color deep, Color glow) {
        using (Bitmap bmp = new Bitmap(128, 128, PixelFormat.Format32bppArgb))
        using (Graphics g = MakeG(bmp)) {
            g.Clear(Color.Transparent);
            // Outer ambient halo
            using (var halo = new SolidBrush(Color.FromArgb(62, glow)))
                g.FillEllipse(halo, 6, 6, 116, 116);

            // Crystal sphere body
            Rectangle sphere = new Rectangle(14, 14, 100, 100);
            using (var path = new GraphicsPath()) {
                path.AddEllipse(sphere);
                using (var pgb = new PathGradientBrush(path)) {
                    pgb.CenterPoint = new PointF(48f, 44f);
                    pgb.CenterColor = glow;
                    pgb.SurroundColors = new Color[] { deep };
                    g.FillEllipse(pgb, sphere);
                }
            }
            // Inner luminous ring
            using (var rim = new Pen(core, 5f))
                g.DrawEllipse(rim, 16, 16, 96, 96);
            using (var hiRim = new Pen(Color.FromArgb(190, Color.White), 2.5f))
                g.DrawEllipse(hiRim, 22, 22, 84, 84);

            // Specular anime crystal highlight
            using (var spec = new SolidBrush(Color.FromArgb(145, Color.White)))
                g.FillEllipse(spec, 30, 24, 34, 20);

            // Central elemental glyph
            using (var glyph = new SolidBrush(Color.FromArgb(240, Color.White)))
            using (var outline = new Pen(deep, 3f)) {
                if (kind == "solar") {
                    PointF[] star = new PointF[8];
                    for (int i = 0; i < 8; i++) {
                        double a = i * Math.PI / 4.0;
                        float r = (i % 2 == 0) ? 28f : 11f;
                        star[i] = new PointF(64f + (float)Math.Cos(a) * r, 64f + (float)Math.Sin(a) * r);
                    }
                    g.FillPolygon(glyph, star); g.DrawPolygon(outline, star);
                } else if (kind == "umbra") {
                    GraphicsPath cres = new GraphicsPath();
                    cres.AddEllipse(40, 38, 48, 48);
                    g.FillPath(glyph, cres);
                    using (var cut = new SolidBrush(deep))
                        g.FillEllipse(cut, 54, 34, 42, 42);
                    g.FillEllipse(glyph, 72, 54, 10, 10);
                } else if (kind == "pyro") {
                    GraphicsPath fl = new GraphicsPath();
                    fl.AddBezier(new PointF(64, 34), new PointF(90, 58), new PointF(86, 88), new PointF(64, 94));
                    fl.AddBezier(new PointF(64, 94), new PointF(42, 88), new PointF(38, 58), new PointF(64, 34));
                    g.FillPath(glyph, fl); g.DrawPath(outline, fl);
                } else if (kind == "verdant") {
                    GraphicsPath lf = new GraphicsPath();
                    lf.AddBezier(new PointF(86, 40), new PointF(86, 82), new PointF(58, 92), new PointF(40, 88));
                    lf.AddBezier(new PointF(40, 88), new PointF(42, 56), new PointF(58, 40), new PointF(86, 40));
                    g.FillPath(glyph, lf); g.DrawPath(outline, lf);
                } else if (kind == "azure") {
                    GraphicsPath dp = new GraphicsPath();
                    dp.AddBezier(new PointF(64, 34), new PointF(88, 66), new PointF(84, 92), new PointF(64, 94));
                    dp.AddBezier(new PointF(64, 94), new PointF(44, 92), new PointF(40, 66), new PointF(64, 34));
                    g.FillPath(glyph, dp); g.DrawPath(outline, dp);
                } else {
                    // Aether Heart-Bloom (Heal / Harmony)
                    GraphicsPath ht = new GraphicsPath();
                    ht.AddBezier(new PointF(64, 92), new PointF(32, 72), new PointF(34, 40), new PointF(64, 52));
                    ht.AddBezier(new PointF(64, 52), new PointF(94, 40), new PointF(96, 72), new PointF(64, 92));
                    g.FillPath(glyph, ht); g.DrawPath(outline, ht);
                }
            }
            bmp.Save(dst, ImageFormat.Png);
        }
    }

    public static void DrawSpecialOverlay(string dst, string kind) {
        using (Bitmap bmp = new Bitmap(128, 128, PixelFormat.Format32bppArgb))
        using (Graphics g = MakeG(bmp)) {
            g.Clear(Color.Transparent);
            if (kind == "row" || kind == "col") {
                using (var pen = new Pen(Color.FromArgb(245, 255, 245, 160), 6f)) {
                    g.DrawEllipse(pen, 10, 10, 108, 108);
                }
                using (var arr = new SolidBrush(Color.White))
                using (var rim = new Pen(Color.FromArgb(255, 250, 180, 40), 3f)) {
                    if (kind == "row") {
                        PointF[] left = { new PointF(4, 64), new PointF(28, 46), new PointF(28, 82) };
                        PointF[] right = { new PointF(124, 64), new PointF(100, 46), new PointF(100, 82) };
                        g.FillPolygon(arr, left); g.DrawPolygon(rim, left);
                        g.FillPolygon(arr, right); g.DrawPolygon(rim, right);
                    } else {
                        PointF[] up = { new PointF(64, 4), new PointF(46, 28), new PointF(82, 28) };
                        PointF[] down = { new PointF(64, 124), new PointF(46, 100), new PointF(82, 100) };
                        g.FillPolygon(arr, up); g.DrawPolygon(rim, up);
                        g.FillPolygon(arr, down); g.DrawPolygon(rim, down);
                    }
                }
            } else if (kind == "nova") {
                // Radiant 8-point starburst ring for 3x3 Nova Core
                PointF[] burst = new PointF[16];
                for (int i = 0; i < 16; i++) {
                    double a = i * Math.PI / 8.0;
                    float r = (i % 2 == 0) ? 60f : 44f;
                    burst[i] = new PointF(64f + (float)Math.Cos(a) * r, 64f + (float)Math.Sin(a) * r);
                }
                using (var pen = new Pen(Color.FromArgb(245, 255, 232, 110), 5f))
                    g.DrawPolygon(pen, burst);
                using (var ring = new Pen(Color.White, 3f))
                    g.DrawEllipse(ring, 24, 24, 80, 80);
            } else if (kind == "prism") {
                // Full Rainbow Astral Meridian Prism Orb
                using (var halo = new SolidBrush(Color.FromArgb(95, 255, 235, 160)))
                    g.FillEllipse(halo, 4, 4, 120, 120);
                Color[] cols = {
                    Color.FromArgb(255, 250, 198, 56),
                    Color.FromArgb(255, 246, 86, 68),
                    Color.FromArgb(255, 186, 88, 252),
                    Color.FromArgb(255, 62, 184, 252),
                    Color.FromArgb(255, 58, 218, 138),
                    Color.FromArgb(255, 255, 124, 192)
                };
                for (int i = 0; i < 6; i++) {
                    using (var br = new SolidBrush(cols[i]))
                        g.FillPie(br, 14, 14, 100, 100, i * 60f, 60f);
                }
                using (var center = new SolidBrush(Color.White)) {
                    PointF[] star = new PointF[8];
                    for (int i = 0; i < 8; i++) {
                        double a = i * Math.PI / 4.0;
                        float r = (i % 2 == 0) ? 38f : 14f;
                        star[i] = new PointF(64f + (float)Math.Cos(a) * r, 64f + (float)Math.Sin(a) * r);
                    }
                    g.FillPolygon(center, star);
                }
                using (var rim = new Pen(Color.White, 5f))
                    g.DrawEllipse(rim, 14, 14, 100, 100);
            } else if (kind == "rift") {
                // Boss Corrupted Rift-Lock Cage Overlay
                using (var fill = new SolidBrush(Color.FromArgb(145, 26, 8, 42)))
                    g.FillRectangle(fill, 8, 8, 112, 112);
                using (var chain = new Pen(Color.FromArgb(245, 224, 72, 255), 7f)) {
                    g.DrawRectangle(chain, 10, 10, 108, 108);
                    g.DrawLine(chain, 12, 12, 116, 116);
                    g.DrawLine(chain, 116, 12, 12, 116);
                }
                using (var core = new SolidBrush(Color.FromArgb(230, 255, 68, 168)))
                    g.FillEllipse(core, 48, 48, 32, 32);
            }
            bmp.Save(dst, ImageFormat.Png);
        }
    }
}
"@

Add-Type -TypeDefinition $csharp -Language CSharp -ReferencedAssemblies System.Drawing

[LegendsOrbArt]::DrawEnergyOrb((Join-Path $OrbDir "orb_solar.png"),   "solar",   [System.Drawing.Color]::FromArgb(250,196,52),  [System.Drawing.Color]::FromArgb(148,88,12),  [System.Drawing.Color]::FromArgb(255,242,168))
[LegendsOrbArt]::DrawEnergyOrb((Join-Path $OrbDir "orb_umbra.png"),   "umbra",   [System.Drawing.Color]::FromArgb(182,88,248),  [System.Drawing.Color]::FromArgb(66,22,126),  [System.Drawing.Color]::FromArgb(234,186,255))
[LegendsOrbArt]::DrawEnergyOrb((Join-Path $OrbDir "orb_pyro.png"),    "pyro",    [System.Drawing.Color]::FromArgb(248,82,58),   [System.Drawing.Color]::FromArgb(136,24,18),  [System.Drawing.Color]::FromArgb(255,186,136))
[LegendsOrbArt]::DrawEnergyOrb((Join-Path $OrbDir "orb_verdant.png"), "verdant", [System.Drawing.Color]::FromArgb(52,216,132),  [System.Drawing.Color]::FromArgb(16,104,58),  [System.Drawing.Color]::FromArgb(176,255,208))
[LegendsOrbArt]::DrawEnergyOrb((Join-Path $OrbDir "orb_azure.png"),   "azure",   [System.Drawing.Color]::FromArgb(54,184,252),  [System.Drawing.Color]::FromArgb(16,74,148),  [System.Drawing.Color]::FromArgb(182,238,255))
[LegendsOrbArt]::DrawEnergyOrb((Join-Path $OrbDir "orb_aether.png"),  "aether",  [System.Drawing.Color]::FromArgb(252,118,178), [System.Drawing.Color]::FromArgb(142,32,96),  [System.Drawing.Color]::FromArgb(255,208,232))

[LegendsOrbArt]::DrawSpecialOverlay((Join-Path $OrbDir "orb_special_row.png"),   "row")
[LegendsOrbArt]::DrawSpecialOverlay((Join-Path $OrbDir "orb_special_col.png"),   "col")
[LegendsOrbArt]::DrawSpecialOverlay((Join-Path $OrbDir "orb_special_nova.png"),  "nova")
[LegendsOrbArt]::DrawSpecialOverlay((Join-Path $OrbDir "orb_special_prism.png"), "prism")
[LegendsOrbArt]::DrawSpecialOverlay((Join-Path $OrbDir "orb_hazard_rift.png"),   "rift")

Write-Host "Generated 11 high-DPI energy orb, special Resonance Core & Rift Hazard textures in $OrbDir" -ForegroundColor Green
