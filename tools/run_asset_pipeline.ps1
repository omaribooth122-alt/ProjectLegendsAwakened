<#
.SYNOPSIS
    Automated Asset Pipeline for PROJECT: LEGENDS AWAKENED.
    Processes raw artwork into mobile-optimized Godot textures (512x512 portraits + 768x1080
    high-resolution framed 2D anime collector cards), generates Android adaptive icons and iOS
    AppIcon sizes, renders vector emblems/relics/currencies/creatures, and writes assets/manifest.json.
#>
param(
    [string]$RawSourceDir = ""
)

$ErrorActionPreference = "Stop"
$ProjectRoot = Split-Path -Parent $PSScriptRoot
$RawDir = Join-Path $ProjectRoot "assets\raw"
$ArtDir = Join-Path $ProjectRoot "assets\art"
New-Item -ItemType Directory -Path $RawDir, (Join-Path $ArtDir "cards") -Force | Out-Null

# Pull newly generated raw images from artifact directories when provided
if (-not [string]::IsNullOrWhiteSpace($RawSourceDir) -and (Test-Path $RawSourceDir)) {
    $map = @{
        "anime_rpg_app_icon_emblem*"    = "app_icon_raw.jpg"
        "dawn_meridian_sky_citadel*"    = "bg_sky_citadel_raw.jpg"
        "sunken_astral_vault*"          = "bg_sunken_vault_raw.jpg"
        "umbral_rift_horizon*"          = "bg_umbral_rift_raw.jpg"
        "kaelen_voss*"                  = "hero_kaelen_voss_raw.jpg"
        "seraphina_lin*"                = "hero_seraphina_lin_raw.jpg"
        "ryohei_kurogane*"              = "hero_ryohei_kurogane_raw.jpg"
        "vespera_nyx*"                  = "hero_vespera_nyx_raw.jpg"
        "lyra_sylphwind*"               = "hero_lyra_sylphwind_raw.jpg"
        "bram_ironbastion*"             = "hero_bram_ironbastion_raw.jpg"
        "mira_emberheart*"              = "hero_mira_emberheart_raw.jpg"
        "talen_frostveil*"              = "hero_talen_frostveil_raw.jpg"
        "soraia_windcrest*"             = "hero_soraia_windcrest_raw.jpg"
        "darius_cinderbrand*"           = "hero_darius_cinderbrand_raw.jpg"
        "elowen_mossveil*"              = "hero_elowen_mossveil_raw.jpg"
        "noxian_drift*"                 = "hero_noxian_drift_raw.jpg"
        "valkor_warden*"                = "boss_valkor_raw.jpg"
        "nereia_siren*"                 = "boss_nereia_raw.jpg"
        "malakor_*portrait*"            = "boss_malakor_raw.jpg"
        "ignivar_furnace*"              = "boss_ignivar_raw.jpg"
        "borealis_permafrost*"          = "boss_borealis_raw.jpg"
    }
    foreach ($pattern in $map.Keys) {
        $match = Get-ChildItem -Path $RawSourceDir -Filter $pattern -File -ErrorAction SilentlyContinue |
            Where-Object { $_.Extension -in @(".jpg", ".jpeg", ".png", ".webp") } |
            Sort-Object LastWriteTime -Descending | Select-Object -First 1
        if ($match) {
            Copy-Item -Path $match.FullName -Destination (Join-Path $RawDir $map[$pattern]) -Force
            Write-Host "Staged raw asset: $($match.Name) -> $($map[$pattern])" -ForegroundColor Cyan
        }
    }
}

Add-Type -AssemblyName System.Drawing

$csharp = @"
using System;
using System.IO;
using System.Drawing;
using System.Drawing.Drawing2D;
using System.Drawing.Imaging;

public static class LegendsAssetProcessor {
    private static Graphics CreateHighQualityGraphics(Bitmap bmp) {
        Graphics g = Graphics.FromImage(bmp);
        g.SmoothingMode = SmoothingMode.AntiAlias;
        g.InterpolationMode = InterpolationMode.HighQualityBicubic;
        g.PixelOffsetMode = PixelOffsetMode.HighQuality;
        g.CompositingQuality = CompositingQuality.HighQuality;
        return g;
    }

    public static void ProcessCoverResize(string srcPath, string dstPath, int targetW, int targetH, float focusY = 0.5f) {
        Directory.CreateDirectory(Path.GetDirectoryName(dstPath));
        using (Image img = Image.FromFile(srcPath))
        using (Bitmap bmp = new Bitmap(targetW, targetH, PixelFormat.Format32bppArgb))
        using (Graphics g = CreateHighQualityGraphics(bmp)) {
            float srcRatio = (float)img.Width / img.Height;
            float dstRatio = (float)targetW / targetH;
            RectangleF srcRect;
            if (srcRatio > dstRatio) {
                float cropW = img.Height * dstRatio;
                srcRect = new RectangleF((img.Width - cropW) * 0.5f, 0, cropW, img.Height);
            } else {
                float cropH = img.Width / dstRatio;
                float yOff = (img.Height - cropH) * focusY;
                srcRect = new RectangleF(0, Math.Max(0, Math.Min(img.Height - cropH, yOff)), img.Width, cropH);
            }
            g.DrawImage(img, new RectangleF(0, 0, targetW, targetH), srcRect, GraphicsUnit.Pixel);
            bmp.Save(dstPath, ImageFormat.Png);
        }
    }

    public static void BuildHighResCollectorCard(string srcArtPath, string dstCardPath, Color rarityPrimary, Color rarityHighlight, Color elemColor, int rarityTier) {
        // Produces crisp 768x1080 high-resolution 2D anime collector card artwork (no baked text)
        const int W = 768;
        const int H = 1080;
        Directory.CreateDirectory(Path.GetDirectoryName(dstCardPath));
        using (Image src = Image.FromFile(srcArtPath))
        using (Bitmap bmp = new Bitmap(W, H, PixelFormat.Format32bppArgb))
        using (Graphics g = CreateHighQualityGraphics(bmp)) {
            // 1. Deep cosmic base
            using (var bg = new LinearGradientBrush(new Rectangle(0, 0, W, H), Color.FromArgb(14, 18, 38), Color.FromArgb(24, 20, 52), 115f))
                g.FillRectangle(bg, 0, 0, W, H);

            // 2. High-res cover-cropped anime character artwork (upper bias keeps face/eyes perfectly centered)
            float srcRatio = (float)src.Width / src.Height;
            float dstRatio = (float)W / H;
            RectangleF srcRect;
            if (srcRatio > dstRatio) {
                float cropW = src.Height * dstRatio;
                srcRect = new RectangleF((src.Width - cropW) * 0.5f, 0, cropW, src.Height);
            } else {
                float cropH = src.Width / dstRatio;
                srcRect = new RectangleF(0, (src.Height - cropH) * 0.22f, src.Width, cropH);
            }
            g.DrawImage(src, new RectangleF(14, 14, W - 28, H - 28), srcRect, GraphicsUnit.Pixel);

            // 3. Top elemental radiance & bottom dark plate gradient for UI legibility
            using (var topAura = new LinearGradientBrush(new Rectangle(0, 0, W, 240), Color.FromArgb(105, elemColor), Color.FromArgb(0, elemColor), 90f))
                g.FillRectangle(topAura, 14, 14, W - 28, 226);

            using (var botFade = new LinearGradientBrush(new Rectangle(0, H - 360, W, 360), Color.FromArgb(0, 10, 13, 28), Color.FromArgb(232, 10, 13, 28), 90f))
                g.FillRectangle(botFade, 14, H - 360, W - 28, 346);

            // 4. Diagonal prism light streaks for SSR / SR cards
            if (rarityTier >= 2) {
                using (var sheen = new LinearGradientBrush(new Point(0, 0), new Point(W, H), Color.FromArgb(0, rarityHighlight), Color.FromArgb(rarityTier == 3 ? 62 : 34, rarityHighlight))) {
                    PointF[] band = { new PointF(W * 0.42f, 14), new PointF(W * 0.62f, 14), new PointF(W * 0.22f, H - 14), new PointF(14, H - 14) };
                    g.FillPolygon(sheen, band);
                }
            }

            // 5. Outer dark matte bevel + double metallic rarity frame
            using (var outerPen = new Pen(Color.FromArgb(255, 16, 20, 38), 28f))
                g.DrawRectangle(outerPen, 0, 0, W, H);

            using (var frameGrad = new LinearGradientBrush(new Rectangle(0, 0, W, H), rarityHighlight, rarityPrimary, 135f))
            using (var mainPen = new Pen(frameGrad, rarityTier == 3 ? 11f : 8f))
                g.DrawRectangle(mainPen, 12, 12, W - 24, H - 24);

            using (var innerPen = new Pen(Color.FromArgb(170, elemColor), 3f))
                g.DrawRectangle(innerPen, 26, 26, W - 52, H - 52);

            // 6. Ornamental corner filigree chevrons
            using (var cornerBrush = new SolidBrush(rarityHighlight))
            using (var cornerPen = new Pen(rarityPrimary, 4f)) {
                int c = 54;
                PointF[][] corners = new PointF[][] {
                    new PointF[] { new PointF(12, 12), new PointF(12 + c, 12), new PointF(12, 12 + c) },
                    new PointF[] { new PointF(W - 12, 12), new PointF(W - 12 - c, 12), new PointF(W - 12, 12 + c) },
                    new PointF[] { new PointF(12, H - 12), new PointF(12 + c, H - 12), new PointF(12, H - 12 - c) },
                    new PointF[] { new PointF(W - 12, H - 12), new PointF(W - 12 - c, H - 12), new PointF(W - 12, H - 12 - c) }
                };
                foreach (var tri in corners) {
                    g.FillPolygon(cornerBrush, tri);
                    g.DrawPolygon(cornerPen, tri);
                }
            }

            // 7. Bottom center meridian diamond flourish
            PointF[] crest = { new PointF(W * 0.5f, H - 40), new PointF(W * 0.5f + 22, H - 24), new PointF(W * 0.5f, H - 8), new PointF(W * 0.5f - 22, H - 24) };
            using (var crFill = new SolidBrush(elemColor))
            using (var crRim = new Pen(rarityHighlight, 3f)) {
                g.FillPolygon(crFill, crest);
                g.DrawPolygon(crRim, crest);
            }

            bmp.Save(dstCardPath, ImageFormat.Png);
        }
    }

    public static void BuildAdaptiveAndroidIcons(string srcIconPath, string androidDir) {
        Directory.CreateDirectory(androidDir);
        ProcessCoverResize(srcIconPath, Path.Combine(androidDir, "ic_launcher_192.png"), 192, 192);

        using (Bitmap bg = new Bitmap(432, 432, PixelFormat.Format32bppArgb))
        using (Graphics g = CreateHighQualityGraphics(bg)) {
            using (var br = new LinearGradientBrush(new Rectangle(0, 0, 432, 432), Color.FromArgb(14, 18, 44), Color.FromArgb(28, 38, 86), 45f))
                g.FillRectangle(br, 0, 0, 432, 432);
            bg.Save(Path.Combine(androidDir, "ic_launcher_background_432.png"), ImageFormat.Png);
        }

        using (Image img = Image.FromFile(srcIconPath))
        using (Bitmap fg = new Bitmap(432, 432, PixelFormat.Format32bppArgb))
        using (Graphics g = CreateHighQualityGraphics(fg)) {
            g.Clear(Color.Transparent);
            int pad = 76;
            int size = 432 - pad * 2;
            using (GraphicsPath clip = new GraphicsPath()) {
                clip.AddEllipse(pad, pad, size, size);
                g.SetClip(clip);
                g.DrawImage(img, new Rectangle(pad, pad, size, size));
                g.ResetClip();
            }
            using (Pen rim = new Pen(Color.FromArgb(250, 206, 86), 8f))
                g.DrawEllipse(rim, pad + 3, pad + 3, size - 6, size - 6);
            fg.Save(Path.Combine(androidDir, "ic_launcher_foreground_432.png"), ImageFormat.Png);
        }
    }

    public static void BuildIosIcons(string srcIconPath, string iosDir) {
        Directory.CreateDirectory(iosDir);
        foreach (int s in new int[] { 76, 120, 152, 167, 180, 1024 })
            ProcessCoverResize(srcIconPath, Path.Combine(iosDir, "icon_" + s + ".png"), s, s);
    }

    public static void DrawElementEmblem(string dstPath, string elementName, Color cMain, Color cGlow) {
        Directory.CreateDirectory(Path.GetDirectoryName(dstPath));
        using (Bitmap bmp = new Bitmap(128, 128, PixelFormat.Format32bppArgb))
        using (Graphics g = CreateHighQualityGraphics(bmp)) {
            g.Clear(Color.Transparent);
            PointF[] oct = new PointF[8];
            for (int i = 0; i < 8; i++) {
                double a = (i * 45.0 + 22.5) * Math.PI / 180.0;
                oct[i] = new PointF(64f + (float)Math.Cos(a) * 56f, 64f + (float)Math.Sin(a) * 56f);
            }
            using (var bg = new LinearGradientBrush(new Rectangle(8, 8, 112, 112), Color.FromArgb(240, 18, 22, 42), Color.FromArgb(240, 32, 38, 68), 90f))
                g.FillPolygon(bg, oct);
            using (var rim = new Pen(cMain, 5f))
                g.DrawPolygon(rim, oct);
            using (var glowBrush = new SolidBrush(Color.FromArgb(90, cGlow)))
                g.FillEllipse(glowBrush, 24, 24, 80, 80);

            using (var fill = new SolidBrush(cMain))
            using (var hi = new SolidBrush(cGlow)) {
                if (elementName == "solar") {
                    PointF[] star = new PointF[8];
                    for (int i = 0; i < 8; i++) {
                        double a = i * Math.PI / 4.0;
                        float r = (i % 2 == 0) ? 38f : 15f;
                        star[i] = new PointF(64f + (float)Math.Cos(a) * r, 64f + (float)Math.Sin(a) * r);
                    }
                    g.FillPolygon(fill, star);
                    g.FillEllipse(hi, 51, 51, 26, 26);
                } else if (elementName == "umbra") {
                    g.FillEllipse(fill, 30, 28, 68, 68);
                    using (var cut = new SolidBrush(Color.FromArgb(245, 22, 26, 50)))
                        g.FillEllipse(cut, 48, 22, 60, 60);
                    g.FillEllipse(hi, 72, 44, 14, 14);
                } else if (elementName == "pyro") {
                    GraphicsPath flame = new GraphicsPath();
                    flame.AddBezier(new PointF(64, 22), new PointF(96, 52), new PointF(92, 92), new PointF(64, 102));
                    flame.AddBezier(new PointF(64, 102), new PointF(36, 92), new PointF(32, 52), new PointF(64, 22));
                    g.FillPath(fill, flame);
                    g.FillEllipse(hi, 52, 62, 24, 28);
                } else if (elementName == "verdant") {
                    GraphicsPath leaf = new GraphicsPath();
                    leaf.AddBezier(new PointF(92, 30), new PointF(92, 86), new PointF(56, 98), new PointF(32, 96));
                    leaf.AddBezier(new PointF(32, 96), new PointF(34, 52), new PointF(56, 30), new PointF(92, 30));
                    g.FillPath(fill, leaf);
                    using (var vein = new Pen(cGlow, 4f))
                        g.DrawLine(vein, 38, 90, 82, 40);
                } else {
                    GraphicsPath drop = new GraphicsPath();
                    drop.AddBezier(new PointF(64, 24), new PointF(94, 64), new PointF(90, 100), new PointF(64, 102));
                    drop.AddBezier(new PointF(64, 102), new PointF(38, 100), new PointF(34, 64), new PointF(64, 24));
                    g.FillPath(fill, drop);
                    g.FillEllipse(hi, 50, 66, 16, 18);
                }
            }
            bmp.Save(dstPath, ImageFormat.Png);
        }
    }

    public static void DrawRelicIcon(string dstPath, string slot, Color rarityColor, Color accentColor) {
        Directory.CreateDirectory(Path.GetDirectoryName(dstPath));
        using (Bitmap bmp = new Bitmap(192, 192, PixelFormat.Format32bppArgb))
        using (Graphics g = CreateHighQualityGraphics(bmp)) {
            g.Clear(Color.Transparent);
            Rectangle card = new Rectangle(10, 10, 172, 172);
            using (var bg = new LinearGradientBrush(card, Color.FromArgb(245, 22, 28, 52), Color.FromArgb(245, 42, 32, 72), 135f))
                g.FillRectangle(bg, card);
            using (var glow = new SolidBrush(Color.FromArgb(72, rarityColor)))
                g.FillEllipse(glow, 30, 30, 132, 132);
            using (var pen = new Pen(rarityColor, 8f))
                g.DrawRectangle(pen, 12, 12, 168, 168);
            using (var fill = new SolidBrush(accentColor))
            using (var rim = new Pen(Color.White, 4f)) {
                if (slot == "weapon") {
                    PointF[] blade = { new PointF(142, 34), new PointF(156, 48), new PointF(84, 128), new PointF(64, 108) };
                    g.FillPolygon(fill, blade); g.DrawPolygon(rim, blade);
                    using (var guard = new Pen(rarityColor, 10f)) { g.DrawLine(guard, 52, 98, 94, 140); g.DrawLine(guard, 46, 146, 74, 118); }
                } else if (slot == "armor") {
                    PointF[] shield = { new PointF(96, 36), new PointF(146, 56), new PointF(138, 118), new PointF(96, 156), new PointF(54, 118), new PointF(46, 56) };
                    g.FillPolygon(fill, shield); g.DrawPolygon(rim, shield);
                    using (var crest = new SolidBrush(rarityColor)) g.FillEllipse(crest, 78, 72, 36, 36);
                } else {
                    PointF[] gem = { new PointF(96, 32), new PointF(142, 96), new PointF(96, 160), new PointF(50, 96) };
                    g.FillPolygon(fill, gem); g.DrawPolygon(rim, gem);
                    using (var inner = new SolidBrush(Color.FromArgb(190, Color.White))) {
                        PointF[] facet = { new PointF(96, 54), new PointF(120, 96), new PointF(96, 134), new PointF(72, 96) };
                        g.FillPolygon(inner, facet);
                    }
                }
            }
            bmp.Save(dstPath, ImageFormat.Png);
        }
    }

    public static void DrawCurrencyIcon(string dstPath, string kind, Color primary, Color highlight) {
        Directory.CreateDirectory(Path.GetDirectoryName(dstPath));
        using (Bitmap bmp = new Bitmap(128, 128, PixelFormat.Format32bppArgb))
        using (Graphics g = CreateHighQualityGraphics(bmp)) {
            g.Clear(Color.Transparent);
            using (var aura = new SolidBrush(Color.FromArgb(65, primary)))
                g.FillEllipse(aura, 12, 12, 104, 104);
            using (var fill = new SolidBrush(primary))
            using (var hi = new SolidBrush(highlight))
            using (var border = new Pen(Color.White, 4f)) {
                if (kind == "gems" || kind == "rift") {
                    PointF[] hex = { new PointF(64, 14), new PointF(108, 44), new PointF(94, 108), new PointF(34, 108), new PointF(20, 44) };
                    g.FillPolygon(fill, hex); g.DrawPolygon(border, hex);
                    PointF[] inner = { new PointF(64, 30), new PointF(88, 52), new PointF(64, 92), new PointF(40, 52) };
                    g.FillPolygon(hi, inner);
                } else if (kind == "ticket") {
                    g.FillRectangle(fill, 18, 34, 92, 60); g.DrawRectangle(border, 18, 34, 92, 60);
                    PointF[] star = { new PointF(64, 42), new PointF(72, 58), new PointF(88, 64), new PointF(72, 70), new PointF(64, 86), new PointF(56, 70), new PointF(40, 64), new PointF(56, 58) };
                    g.FillPolygon(hi, star);
                } else if (kind == "echo") {
                    PointF[] star = new PointF[8];
                    for (int i = 0; i < 8; i++) {
                        double a = i * Math.PI / 4.0;
                        float r = (i % 2 == 0) ? 46f : 18f;
                        star[i] = new PointF(64f + (float)Math.Cos(a) * r, 64f + (float)Math.Sin(a) * r);
                    }
                    g.FillPolygon(fill, star); g.DrawPolygon(border, star);
                    g.FillEllipse(hi, 48, 48, 32, 32);
                } else if (kind == "tome" || kind == "scroll") {
                    g.FillRectangle(fill, 28, 22, 72, 84); g.DrawRectangle(border, 28, 22, 72, 84);
                    g.FillRectangle(hi, 42, 36, 44, 14); g.FillRectangle(hi, 42, 60, 44, 10);
                } else if (kind == "stamina") {
                    PointF[] bolt = { new PointF(76, 14), new PointF(34, 68), new PointF(62, 68), new PointF(48, 114), new PointF(94, 56), new PointF(66, 56) };
                    g.FillPolygon(fill, bolt); g.DrawPolygon(border, bolt);
                } else {
                    g.FillEllipse(fill, 20, 20, 88, 88); g.DrawEllipse(border, 20, 20, 88, 88);
                    g.FillEllipse(hi, 40, 38, 48, 48);
                }
            }
            bmp.Save(dstPath, ImageFormat.Png);
        }
    }

    public static void DrawEnemyIllustration(string dstPath, string archetype, Color cTop, Color cBot, Color cPrimary, Color cEye) {
        Directory.CreateDirectory(Path.GetDirectoryName(dstPath));
        using (Bitmap bmp = new Bitmap(512, 512, PixelFormat.Format32bppArgb))
        using (Graphics g = CreateHighQualityGraphics(bmp)) {
            using (var bg = new LinearGradientBrush(new Rectangle(0, 0, 512, 512), cTop, cBot, 90f))
                g.FillRectangle(bg, 0, 0, 512, 512);
            using (var ringPen = new Pen(Color.FromArgb(95, cPrimary), 6f)) {
                g.DrawEllipse(ringPen, 56, 56, 400, 400); g.DrawEllipse(ringPen, 96, 96, 320, 320);
            }
            using (var aura = new SolidBrush(Color.FromArgb(75, cPrimary)))
                g.FillEllipse(aura, 106, 86, 300, 320);
            using (var darkBody = new SolidBrush(Color.FromArgb(245, 22, 20, 36)))
            using (var armor = new SolidBrush(cPrimary))
            using (var rim = new Pen(Color.FromArgb(230, 250, 250, 255), 5f))
            using (var eyeBrush = new SolidBrush(cEye)) {
                if (archetype == "wisp" || archetype == "acolyte") {
                    PointF[] cloak = { new PointF(256, 84), new PointF(386, 220), new PointF(412, 476), new PointF(100, 476), new PointF(126, 220) };
                    g.FillPolygon(darkBody, cloak); g.DrawPolygon(new Pen(cPrimary, 7f), cloak);
                    g.FillEllipse(armor, 186, 120, 140, 130); g.FillEllipse(darkBody, 198, 136, 116, 110);
                    g.FillEllipse(eyeBrush, 218, 178, 28, 16); g.FillEllipse(eyeBrush, 266, 178, 28, 16);
                    PointF[] diamond = { new PointF(256, 284), new PointF(294, 344), new PointF(256, 404), new PointF(218, 344) };
                    g.FillPolygon(eyeBrush, diamond); g.DrawPolygon(rim, diamond);
                } else if (archetype == "stalker" || archetype == "shade") {
                    PointF[] torso = { new PointF(256, 130), new PointF(390, 250), new PointF(430, 480), new PointF(82, 480), new PointF(122, 250) };
                    g.FillPolygon(darkBody, torso);
                    PointF[] leftHorn = { new PointF(176, 160), new PointF(110, 68), new PointF(210, 128) };
                    PointF[] rightHorn = { new PointF(336, 160), new PointF(402, 68), new PointF(302, 128) };
                    g.FillPolygon(armor, leftHorn); g.FillPolygon(armor, rightHorn);
                    PointF[] mask = { new PointF(256, 118), new PointF(336, 188), new PointF(296, 282), new PointF(216, 282), new PointF(176, 188) };
                    g.FillPolygon(armor, mask); g.DrawPolygon(rim, mask);
                    PointF[] eL = { new PointF(204, 194), new PointF(244, 210), new PointF(216, 222) };
                    PointF[] eR = { new PointF(308, 194), new PointF(268, 210), new PointF(296, 222) };
                    g.FillPolygon(eyeBrush, eL); g.FillPolygon(eyeBrush, eR);
                } else {
                    PointF[] pauldrons = { new PointF(92, 260), new PointF(180, 198), new PointF(332, 198), new PointF(420, 260), new PointF(446, 486), new PointF(66, 486) };
                    g.FillPolygon(darkBody, pauldrons); g.DrawPolygon(new Pen(cPrimary, 8f), pauldrons);
                    PointF[] helm = { new PointF(256, 76), new PointF(332, 146), new PointF(314, 256), new PointF(198, 256), new PointF(180, 146) };
                    g.FillPolygon(armor, helm); g.DrawPolygon(rim, helm);
                    g.FillRectangle(darkBody, 206, 174, 100, 28); g.FillRectangle(eyeBrush, 216, 182, 80, 12);
                    g.FillEllipse(eyeBrush, 220, 310, 72, 72); g.DrawEllipse(rim, 220, 310, 72, 72);
                }
            }
            bmp.Save(dstPath, ImageFormat.Png);
        }
    }

    public static void BuildGradedBackdrop(string srcPath, string dstPath, Color tintTop, Color tintMid, Color tintBot, Color particleCol, int seed) {
        Directory.CreateDirectory(Path.GetDirectoryName(dstPath));
        const int W = 1080;
        const int H = 1920;
        using (Image img = Image.FromFile(srcPath))
        using (Bitmap bmp = new Bitmap(W, H, PixelFormat.Format32bppArgb))
        using (Graphics g = CreateHighQualityGraphics(bmp)) {
            float srcRatio = (float)img.Width / img.Height;
            float dstRatio = (float)W / H;
            RectangleF srcRect;
            if (srcRatio > dstRatio) {
                float cropW = img.Height * dstRatio;
                srcRect = new RectangleF((img.Width - cropW) * 0.5f, 0, cropW, img.Height);
            } else {
                float cropH = img.Width / dstRatio;
                srcRect = new RectangleF(0, (img.Height - cropH) * 0.5f, img.Width, cropH);
            }
            g.DrawImage(img, new RectangleF(0, 0, W, H), srcRect, GraphicsUnit.Pixel);

            // Multi-stop atmospheric color grade creating a genuinely distinct sky-continent biome
            using (var grad = new LinearGradientBrush(new Rectangle(0, 0, W, H), tintTop, tintBot, 90f)) {
                ColorBlend cb = new ColorBlend(3);
                cb.Colors = new Color[] { tintTop, tintMid, tintBot };
                cb.Positions = new float[] { 0.0f, 0.50f, 1.0f };
                grad.InterpolationColors = cb;
                g.FillRectangle(grad, 0, 0, W, H);
            }

            // Diagonal celestial god-rays + glowing atmospheric motes
            Random rng = new Random(seed);
            for (int r = 0; r < 5; r++) {
                float x = 80 + r * 240;
                PointF[] ray = { new PointF(x, 0), new PointF(x + 150, 0), new PointF(x - 180, H), new PointF(x - 310, H) };
                using (var rayBr = new LinearGradientBrush(new Point(0, 0), new Point(0, H), Color.FromArgb(46, particleCol), Color.FromArgb(0, particleCol)))
                    g.FillPolygon(rayBr, ray);
            }
            for (int i = 0; i < 65; i++) {
                int sz = rng.Next(6, 26);
                int px = rng.Next(0, W);
                int py = rng.Next(0, H);
                using (var glow = new SolidBrush(Color.FromArgb(rng.Next(40, 125), particleCol)))
                    g.FillEllipse(glow, px, py, sz, sz);
                using (var core = new SolidBrush(Color.FromArgb(rng.Next(90, 200), Color.White)))
                    g.FillEllipse(core, px + sz / 4, py + sz / 4, Math.Max(2, sz / 2), Math.Max(2, sz / 2));
            }
            bmp.Save(dstPath, ImageFormat.Png);
        }
    }

    public static void DrawBossIllustration(string dstPath, string style, Color cTop, Color cBot, Color cPrimary, Color cAccent, Color cEye) {
        Directory.CreateDirectory(Path.GetDirectoryName(dstPath));
        using (Bitmap bmp = new Bitmap(512, 512, PixelFormat.Format32bppArgb))
        using (Graphics g = CreateHighQualityGraphics(bmp)) {
            using (var bg = new LinearGradientBrush(new Rectangle(0, 0, 512, 512), cTop, cBot, 135f))
                g.FillRectangle(bg, 0, 0, 512, 512);

            // Radiant arcane boss halo & geometric astrolabe rings
            using (var haloGlow = new SolidBrush(Color.FromArgb(88, cAccent)))
                g.FillEllipse(haloGlow, 64, 46, 384, 384);
            using (var ring1 = new Pen(cAccent, 6f))
                g.DrawEllipse(ring1, 56, 42, 400, 400);
            using (var ring2 = new Pen(Color.FromArgb(160, Color.White), 3f))
                g.DrawEllipse(ring2, 92, 78, 328, 328);

            // Radial sovereign crest spikes behind silhouette
            for (int i = 0; i < 12; i++) {
                double a = i * Math.PI / 6.0;
                PointF p1 = new PointF(256f + (float)Math.Cos(a) * 140f, 240f + (float)Math.Sin(a) * 140f);
                PointF p2 = new PointF(256f + (float)Math.Cos(a) * 238f, 240f + (float)Math.Sin(a) * 238f);
                using (var sp = new Pen(Color.FromArgb(130, cAccent), (i % 2 == 0) ? 7f : 3f))
                    g.DrawLine(sp, p1, p2);
            }

            using (var dark = new SolidBrush(Color.FromArgb(248, 18, 16, 32)))
            using (var body = new LinearGradientBrush(new Rectangle(64, 96, 384, 400), cPrimary, Color.FromArgb(255, 22, 18, 38), 90f))
            using (var rim = new Pen(cAccent, 5f))
            using (var whiteRim = new Pen(Color.FromArgb(230, Color.White), 3f))
            using (var eyeBr = new SolidBrush(cEye)) {
                // Broad sovereign shoulders / wings / mantle
                PointF[] mantle = {
                    new PointF(54, 290), new PointF(146, 198), new PointF(256, 214),
                    new PointF(366, 198), new PointF(458, 290), new PointF(480, 502), new PointF(32, 502)
                };
                g.FillPolygon(dark, mantle);
                g.DrawPolygon(rim, mantle);

                // Distinct boss crown/headpiece per boss archetype
                if (style == "dryad" || style == "serpent") {
                    PointF[] antlerL = { new PointF(186, 164), new PointF(92, 54), new PointF(132, 128), new PointF(76, 118), new PointF(170, 194) };
                    PointF[] antlerR = { new PointF(326, 164), new PointF(420, 54), new PointF(380, 128), new PointF(436, 118), new PointF(342, 194) };
                    g.FillPolygon(body, antlerL); g.DrawPolygon(whiteRim, antlerL);
                    g.FillPolygon(body, antlerR); g.DrawPolygon(whiteRim, antlerR);
                } else if (style == "mech" || style == "archon") {
                    PointF[] wingL = { new PointF(166, 210), new PointF(28, 108), new PointF(68, 240), new PointF(158, 280) };
                    PointF[] wingR = { new PointF(346, 210), new PointF(484, 108), new PointF(444, 240), new PointF(354, 280) };
                    g.FillPolygon(body, wingL); g.DrawPolygon(rim, wingL);
                    g.FillPolygon(body, wingR); g.DrawPolygon(rim, wingR);
                } else {
                    PointF[] crown = { new PointF(176, 152), new PointF(156, 56), new PointF(216, 118), new PointF(256, 42), new PointF(296, 118), new PointF(356, 56), new PointF(336, 152) };
                    g.FillPolygon(body, crown); g.DrawPolygon(whiteRim, crown);
                }

                // Armored Sovereign Head / Visor
                PointF[] head = { new PointF(256, 98), new PointF(334, 168), new PointF(310, 272), new PointF(256, 300), new PointF(202, 272), new PointF(178, 168) };
                g.FillPolygon(body, head);
                g.DrawPolygon(whiteRim, head);

                // Glowing Sovereign Eyes & Chest Meridian Core
                PointF[] eL = { new PointF(198, 190), new PointF(244, 206), new PointF(210, 218) };
                PointF[] eR = { new PointF(314, 190), new PointF(268, 206), new PointF(302, 218) };
                g.FillPolygon(eyeBr, eL); g.FillPolygon(eyeBr, eR);

                PointF[] core = { new PointF(256, 316), new PointF(314, 386), new PointF(256, 456), new PointF(198, 386) };
                g.FillPolygon(eyeBr, core); g.DrawPolygon(whiteRim, core);
            }
            bmp.Save(dstPath, ImageFormat.Png);
        }
    }
}
"@

Add-Type -TypeDefinition $csharp -Language CSharp -ReferencedAssemblies System.Drawing

# 1. Process App Icon & Android/iOS launcher icon sets
$rawIcon = Join-Path $RawDir "app_icon_raw.jpg"
if (-not (Test-Path $rawIcon)) { throw "Missing raw app icon at $rawIcon" }
[LegendsAssetProcessor]::ProcessCoverResize($rawIcon, (Join-Path $ArtDir "app_icons\icon.png"), 512, 512)
[LegendsAssetProcessor]::BuildAdaptiveAndroidIcons($rawIcon, (Join-Path $ArtDir "app_icons\android"))
[LegendsAssetProcessor]::BuildIosIcons($rawIcon, (Join-Path $ArtDir "app_icons\ios"))

# 2. Process all 12 Playable Vanguards -> BOTH 512x512 portraits AND 768x1080 high-resolution 2D collector cards!
$rarityPal = @{
    3 = @{ p=@(246,184,42);  h=@(255,238,152) } # SSR Gold
    2 = @{ p=@(176,96,246);  h=@(230,186,255) } # SR Amethyst
    1 = @{ p=@(64,168,244);  h=@(168,224,255) } # R Sapphire
}
$elemPal = @{
    "solar"   = @(250,196,58)
    "umbra"   = @(182,92,248)
    "pyro"    = @(246,84,62)
    "verdant" = @(58,214,132)
    "azure"   = @(62,184,252)
}

$heroSpecs = @(
    @{ id="kaelen_voss";     raw="hero_kaelen_voss_raw.jpg";     rar=3; el="solar"   },
    @{ id="seraphina_lin";   raw="hero_seraphina_lin_raw.jpg";   rar=3; el="azure"   },
    @{ id="ryohei_kurogane"; raw="hero_ryohei_kurogane_raw.jpg"; rar=3; el="pyro"    },
    @{ id="vespera_nyx";     raw="hero_vespera_nyx_raw.jpg";     rar=3; el="umbra"   },
    @{ id="lyra_sylphwind";  raw="hero_lyra_sylphwind_raw.jpg";  rar=2; el="verdant" },
    @{ id="bram_ironbastion";raw="hero_bram_ironbastion_raw.jpg";rar=2; el="solar"   },
    @{ id="mira_emberheart"; raw="hero_mira_emberheart_raw.jpg"; rar=2; el="pyro"    },
    @{ id="soraia_windcrest";raw="hero_soraia_windcrest_raw.jpg";rar=2; el="verdant" },
    @{ id="talen_frostveil"; raw="hero_talen_frostveil_raw.jpg"; rar=1; el="azure"   },
    @{ id="darius_cinderbrand";raw="hero_darius_cinderbrand_raw.jpg";rar=1; el="pyro"},
    @{ id="elowen_mossveil"; raw="hero_elowen_mossveil_raw.jpg"; rar=1; el="verdant" },
    @{ id="noxian_drift";    raw="hero_noxian_drift_raw.jpg";    rar=1; el="umbra"   }
)

foreach ($h in $heroSpecs) {
    $src = Join-Path $RawDir $h.raw
    if (-not (Test-Path $src)) {
        throw "Missing bespoke high-res raw anime art for $($h.id) at $src (no placeholders allowed!)"
    }
    $dstPort = Join-Path $ArtDir ("portraits\hero_" + $h.id + ".png")
    $dstCard = Join-Path $ArtDir ("cards\card_" + $h.id + ".png")
    # Upper focus (0.20) ensures 3:4 full-body cards crop tightly on face/upper torso for 1:1 portraits
    [LegendsAssetProcessor]::ProcessCoverResize($src, $dstPort, 512, 512, 0.20)
    $rp = $rarityPal[$h.rar]
    $ep = $elemPal[$h.el]
    [LegendsAssetProcessor]::BuildHighResCollectorCard(
        $src,
        $dstCard,
        [System.Drawing.Color]::FromArgb($rp.p[0],$rp.p[1],$rp.p[2]),
        [System.Drawing.Color]::FromArgb($rp.h[0],$rp.h[1],$rp.h[2]),
        [System.Drawing.Color]::FromArgb($ep[0],$ep[1],$ep[2]),
        $h.rar
    )
}

# 3. Process Bespoke Chapter Boss Portraits (512x512) + Procedural Chapter Bosses & 13 Regular Enemies
foreach ($b in @("boss_valkor", "boss_nereia", "boss_malakor", "boss_ignivar", "boss_borealis")) {
    $src = Join-Path $RawDir ($b + "_raw.jpg")
    if (-not (Test-Path $src)) { throw "Missing bespoke boss artwork at $src" }
    [LegendsAssetProcessor]::ProcessCoverResize($src, (Join-Path $ArtDir ("enemies\" + $b + ".png")), 512, 512)
}

$extraBosses = @(
    @{ id="boss_sylvara";    style="dryad";   top=@(10,34,24);  bot=@(36,18,54);  pri=@(56,196,124);  acc=@(152,255,176); eye=@(224,132,255) },
    @{ id="boss_zephyrus";   style="mech";    top=@(14,38,44);  bot=@(24,78,66);  pri=@(72,216,162);  acc=@(176,255,216); eye=@(255,244,120) },
    @{ id="boss_aurelion";   style="archon";  top=@(44,28,12);  bot=@(96,58,18);  pri=@(246,192,62);  acc=@(255,238,158); eye=@(255,120,48) },
    @{ id="boss_nyxaria";    style="crown";   top=@(22,12,48);  bot=@(56,22,94);  pri=@(168,84,248);  acc=@(226,174,255); eye=@(96,232,255) },
    @{ id="boss_leviathor";  style="serpent"; top=@(8,24,52);   bot=@(16,64,108); pri=@(46,168,248);  acc=@(148,236,255); eye=@(255,232,102) },
    @{ id="boss_kagutsuchi"; style="crown";   top=@(46,12,14);  bot=@(98,24,18);  pri=@(244,74,48);   acc=@(255,188,82);  eye=@(255,248,180) },
    @{ id="boss_malakor_ascended"; style="archon"; top=@(32,8,48); bot=@(86,18,74); pri=@(248,68,142); acc=@(255,212,92); eye=@(128,248,255) },
    @{ id="boss_solon";      style="archon";  top=@(42,32,10);  bot=@(114,76,22); pri=@(255,204,72);  acc=@(255,246,186); eye=@(112,240,255) },
    @{ id="boss_thalassia";  style="serpent"; top=@(8,26,58);   bot=@(22,82,132); pri=@(74,202,255);  acc=@(196,246,255); eye=@(255,134,218) },
    @{ id="boss_vyridian";   style="dryad";   top=@(10,42,26);  bot=@(28,94,54);  pri=@(64,228,136);  acc=@(198,255,168); eye=@(255,222,86) },
    @{ id="boss_pyraxion";   style="mech";    top=@(56,12,10);  bot=@(128,34,16); pri=@(255,96,42);   acc=@(255,214,96);  eye=@(255,252,216) },
    @{ id="boss_chronovar";  style="archon";  top=@(16,24,58);  bot=@(48,40,118); pri=@(126,186,255); acc=@(216,238,255); eye=@(255,216,96) },
    @{ id="boss_umbrathos";  style="crown";   top=@(18,8,44);   bot=@(64,14,96);  pri=@(184,74,255);  acc=@(244,168,255); eye=@(255,74,148) },
    @{ id="boss_seraphiel";  style="archon";  top=@(44,26,56);  bot=@(118,82,36); pri=@(255,224,118); acc=@(255,250,214); eye=@(104,244,255) },
    @{ id="boss_aethelon";   style="crown";   top=@(26,10,56);  bot=@(102,28,88); pri=@(255,198,82);  acc=@(255,102,178); eye=@(140,252,255) }
)
foreach ($eb in $extraBosses) {
    [LegendsAssetProcessor]::DrawBossIllustration((Join-Path $ArtDir ("enemies\" + $eb.id + ".png")), $eb.style,
        [System.Drawing.Color]::FromArgb($eb.top[0],$eb.top[1],$eb.top[2]),
        [System.Drawing.Color]::FromArgb($eb.bot[0],$eb.bot[1],$eb.bot[2]),
        [System.Drawing.Color]::FromArgb($eb.pri[0],$eb.pri[1],$eb.pri[2]),
        [System.Drawing.Color]::FromArgb($eb.acc[0],$eb.acc[1],$eb.acc[2]),
        [System.Drawing.Color]::FromArgb($eb.eye[0],$eb.eye[1],$eb.eye[2]))
}

$enemySpecs = @(
    @{ id="enemy_hollow_wisp";      arch="wisp";    top=@(20,12,38); bot=@(48,24,78); pri=@(178,96,246);  eye=@(230,168,255) },
    @{ id="enemy_rift_stalker";     arch="stalker"; top=@(32,12,34); bot=@(68,22,64); pri=@(216,74,168);  eye=@(255,112,172) },
    @{ id="enemy_cinder_automaton"; arch="knight";  top=@(36,16,14); bot=@(84,34,20); pri=@(248,112,56);  eye=@(255,212,78) },
    @{ id="enemy_bramble_shade";    arch="shade";   top=@(12,30,24); bot=@(26,64,46); pri=@(68,214,132);  eye=@(162,255,152) },
    @{ id="enemy_tidebound_golem";  arch="knight";  top=@(12,26,48); bot=@(24,58,92); pri=@(68,182,252);  eye=@(140,240,255) },
    @{ id="enemy_umbral_acolyte";   arch="acolyte"; top=@(24,14,44); bot=@(54,26,88); pri=@(162,88,248);  eye=@(255,110,224) },
    @{ id="enemy_obsidian_knight";  arch="knight";  top=@(26,24,38); bot=@(62,48,34); pri=@(238,186,74);  eye=@(255,126,62) },
    @{ id="enemy_pyro_drake";       arch="stalker"; top=@(42,14,12); bot=@(92,30,18); pri=@(250,94,44);   eye=@(255,232,92) },
    @{ id="enemy_frost_sentinel";   arch="knight";  top=@(14,28,54); bot=@(28,68,110);pri=@(92,208,255);  eye=@(210,248,255) },
    @{ id="enemy_storm_harpy";      arch="shade";   top=@(14,36,36); bot=@(28,76,68); pri=@(64,224,168);  eye=@(255,246,134) },
    @{ id="enemy_solar_zealot";     arch="acolyte"; top=@(40,30,14); bot=@(88,64,22); pri=@(250,202,68);  eye=@(255,248,196) },
    @{ id="enemy_void_reaper";      arch="stalker"; top=@(20,10,42); bot=@(52,18,86); pri=@(192,72,248);  eye=@(255,96,176) },
    @{ id="enemy_astral_behemoth";  arch="knight";  top=@(28,18,48); bot=@(74,44,82); pri=@(244,174,78);  eye=@(168,96,255) }
)
foreach ($e in $enemySpecs) {
    [LegendsAssetProcessor]::DrawEnemyIllustration((Join-Path $ArtDir ("enemies\" + $e.id + ".png")), $e.arch,
        [System.Drawing.Color]::FromArgb($e.top[0],$e.top[1],$e.top[2]),
        [System.Drawing.Color]::FromArgb($e.bot[0],$e.bot[1],$e.bot[2]),
        [System.Drawing.Color]::FromArgb($e.pri[0],$e.pri[1],$e.pri[2]),
        [System.Drawing.Color]::FromArgb($e.eye[0],$e.eye[1],$e.eye[2]))
}

# 4. Process 6 Distinct Chapter Backdrops (1080x1920 Portrait)
foreach ($bg in @("bg_sky_citadel", "bg_sunken_vault", "bg_umbral_rift")) {
    $src = Join-Path $RawDir ($bg + "_raw.jpg")
    if (-not (Test-Path $src)) { throw "Missing bespoke backdrop at $src" }
    [LegendsAssetProcessor]::ProcessCoverResize($src, (Join-Path $ArtDir ("backgrounds\" + $bg + ".png")), 1080, 1920)
}
# 3 Additional Biome-Graded High-Res Portrait Chapter Backdrops (Ashen Forge, Emerald Canopy, Northreach Glacier)
[LegendsAssetProcessor]::BuildGradedBackdrop(
    (Join-Path $RawDir "bg_umbral_rift_raw.jpg"), (Join-Path $ArtDir "backgrounds\bg_ashen_forge.png"),
    [System.Drawing.Color]::FromArgb(128, 72, 18, 12), [System.Drawing.Color]::FromArgb(118, 192, 62, 22),
    [System.Drawing.Color]::FromArgb(150, 42, 12, 10), [System.Drawing.Color]::FromArgb(255, 255, 168, 64), 303
)
[LegendsAssetProcessor]::BuildGradedBackdrop(
    (Join-Path $RawDir "bg_sky_citadel_raw.jpg"), (Join-Path $ArtDir "backgrounds\bg_verdant_canopy.png"),
    [System.Drawing.Color]::FromArgb(112, 14, 72, 54), [System.Drawing.Color]::FromArgb(105, 36, 152, 98),
    [System.Drawing.Color]::FromArgb(148, 10, 42, 32), [System.Drawing.Color]::FromArgb(255, 148, 255, 182), 404
)
[LegendsAssetProcessor]::BuildGradedBackdrop(
    (Join-Path $RawDir "bg_sunken_vault_raw.jpg"), (Join-Path $ArtDir "backgrounds\bg_frost_bastion.png"),
    [System.Drawing.Color]::FromArgb(118, 18, 52, 108), [System.Drawing.Color]::FromArgb(108, 74, 184, 242),
    [System.Drawing.Color]::FromArgb(145, 14, 30, 68), [System.Drawing.Color]::FromArgb(255, 196, 244, 255), 505
)
# 2 Finale Celestial Biome Backdrops (Act V: Celestial Horizon, Act VI: Eternal Meridian Throne)
[LegendsAssetProcessor]::BuildGradedBackdrop(
    (Join-Path $RawDir "bg_sky_citadel_raw.jpg"), (Join-Path $ArtDir "backgrounds\bg_celestial_horizon.png"),
    [System.Drawing.Color]::FromArgb(118, 24, 32, 98), [System.Drawing.Color]::FromArgb(108, 128, 92, 212),
    [System.Drawing.Color]::FromArgb(145, 62, 34, 96), [System.Drawing.Color]::FromArgb(255, 255, 224, 118), 1316
)
[LegendsAssetProcessor]::BuildGradedBackdrop(
    (Join-Path $RawDir "bg_umbral_rift_raw.jpg"), (Join-Path $ArtDir "backgrounds\bg_eternal_meridian.png"),
    [System.Drawing.Color]::FromArgb(124, 52, 12, 74), [System.Drawing.Color]::FromArgb(116, 178, 56, 134),
    [System.Drawing.Color]::FromArgb(148, 36, 14, 62), [System.Drawing.Color]::FromArgb(255, 255, 216, 108), 1720
)

# 5. Render Element Emblems
$elems = @(
    @{ name="solar";   main=@(250,196,58);  glow=@(255,238,154) },
    @{ name="umbra";   main=@(182,92,248);  glow=@(228,176,255) },
    @{ name="pyro";    main=@(246,84,62);   glow=@(255,176,110) },
    @{ name="verdant"; main=@(58,214,132);  glow=@(162,252,198) },
    @{ name="azure";   main=@(62,184,252);  glow=@(170,234,255) }
)
foreach ($el in $elems) {
    [LegendsAssetProcessor]::DrawElementEmblem((Join-Path $ArtDir ("icons\elements\el_" + $el.name + ".png")), $el.name,
        [System.Drawing.Color]::FromArgb($el.main[0],$el.main[1],$el.main[2]),
        [System.Drawing.Color]::FromArgb($el.glow[0],$el.glow[1],$el.glow[2]))
}

# 6. Render Relic Icons
$rarCols = @{
    "common"    = @{ r=@(168,182,202); a=@(218,226,238) }
    "rare"      = @{ r=@(68,178,252);  a=@(162,226,255) }
    "epic"      = @{ r=@(188,104,252); a=@(228,178,255) }
    "legendary" = @{ r=@(252,194,54);  a=@(255,236,158) }
    "mythic"    = @{ r=@(255,78,136);  a=@(255,222,120) }
}
foreach ($slot in @("weapon","armor","charm")) {
    foreach ($rar in $rarCols.Keys) {
        $rc = $rarCols[$rar]
        [LegendsAssetProcessor]::DrawRelicIcon((Join-Path $ArtDir ("icons\relics\relic_" + $slot + "_" + $rar + ".png")), $slot,
            [System.Drawing.Color]::FromArgb($rc.r[0],$rc.r[1],$rc.r[2]),
            [System.Drawing.Color]::FromArgb($rc.a[0],$rc.a[1],$rc.a[2]))
    }
}

# 7. Render Currency & Material Icons (including Resonance Ticket & Starlight Echo)
$curs = @(
    @{ k="gold";    p=@(248,196,54);  h=@(255,238,162) },
    @{ k="gems";    p=@(74,202,255);  h=@(196,244,255) },
    @{ k="stamina"; p=@(66,226,142);  h=@(188,255,212) },
    @{ k="tome";    p=@(110,162,252); h=@(206,228,255) },
    @{ k="dust";    p=@(202,118,255); h=@(242,204,255) },
    @{ k="scroll";  p=@(248,158,64);  h=@(255,222,164) },
    @{ k="orb";     p=@(255,108,164); h=@(255,204,226) },
    @{ k="rift";    p=@(168,84,255);  h=@(228,186,255) },
    @{ k="ticket";          p=@(250,192,62);  h=@(255,244,186) },
    @{ k="echo";            p=@(248,140,255); h=@(255,232,255) },
    @{ k="essence_solar";   p=@(252,196,52);  h=@(255,244,174) },
    @{ k="essence_azure";   p=@(58,184,252);  h=@(186,240,255) },
    @{ k="essence_pyro";    p=@(248,84,54);   h=@(255,192,126) },
    @{ k="essence_verdant"; p=@(54,218,132);  h=@(180,255,208) },
    @{ k="essence_umbra";   p=@(178,86,248);  h=@(232,188,255) },
    @{ k="meridian_core";   p=@(255,212,92);  h=@(255,255,240) },
    @{ k="astral_crown";    p=@(255,96,158);  h=@(255,238,162) },
    @{ k="mythic_fragment"; p=@(248,68,128);  h=@(255,204,224) }
)
foreach ($c in $curs) {
    $shape = if ($c.k -like "essence_*" -or $c.k -eq "mythic_fragment") { "gems" } elseif ($c.k -eq "meridian_core" -or $c.k -eq "astral_crown") { "echo" } else { $c.k }
    [LegendsAssetProcessor]::DrawCurrencyIcon((Join-Path $ArtDir ("icons\currencies\cur_" + $c.k + ".png")), $shape,
        [System.Drawing.Color]::FromArgb($c.p[0],$c.p[1],$c.p[2]),
        [System.Drawing.Color]::FromArgb($c.h[0],$c.h[1],$c.h[2]))
}

# 8. Build Asset Manifest JSON
$entries = @()
$allFiles = Get-ChildItem -Path (Join-Path $ProjectRoot "assets") -Recurse -File | Where-Object {
    $_.FullName -notlike "*\assets\raw\*" -and ($_.Extension -in @(".png",".wav",".gdshader",".tres"))
}
foreach ($f in $allFiles) {
    $rel = $f.FullName.Substring($ProjectRoot.Length + 1).Replace("\", "/")
    $hash = (Get-FileHash -Path $f.FullName -Algorithm SHA256).Hash
    $w = 0; $h = 0
    if ($f.Extension -eq ".png") {
        $img = [System.Drawing.Image]::FromFile($f.FullName)
        $w = $img.Width; $h = $img.Height
        $img.Dispose()
    }
    $entries += [ordered]@{
        path = "res://$rel"
        ext = $f.Extension
        bytes = $f.Length
        width = $w
        height = $h
        sha256 = $hash
    }
}

$manifest = [ordered]@{
    project = "PROJECT: LEGENDS AWAKENED"
    pipeline_version = "2.0.0"
    generated_utc = (Get-Date).ToUniversalTime().ToString("o")
    asset_count = $entries.Count
    assets = $entries
}
$manifestPath = Join-Path $ProjectRoot "assets\manifest.json"
$manifest | ConvertTo-Json -Depth 5 | Set-Content -Path $manifestPath -Encoding UTF8
Write-Host "Asset pipeline v2 complete: $($entries.Count) assets (including 12 high-res 768x1080 anime cards) indexed in assets/manifest.json" -ForegroundColor Green
