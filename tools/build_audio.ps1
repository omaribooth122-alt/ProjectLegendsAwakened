<#
.SYNOPSIS
    Procedural original anime RPG soundtrack & SFX synthesizer for PROJECT: LEGENDS AWAKENED.
    Produces 16-bit 44.1 kHz PCM WAV tracks cleanly playable on Desktop, Android, and iOS.
#>
$ErrorActionPreference = "Stop"
$ProjectRoot = Split-Path -Parent $PSScriptRoot
$BgmDir = Join-Path $ProjectRoot "assets\audio\bgm"
$SfxDir = Join-Path $ProjectRoot "assets\audio\sfx"
New-Item -ItemType Directory -Path $BgmDir -Force | Out-Null
New-Item -ItemType Directory -Path $SfxDir -Force | Out-Null

# Compile fast C# DSP generator in memory via Add-Type for crisp, studio-clean synthesis in <2 seconds
$csharp = @"
using System;
using System.IO;

public static class LegendsAudioSynth {
    private const int SampleRate = 44100;

    private static double MidiToHz(double midi) {
        return 440.0 * Math.Pow(2.0, (midi - 69.0) / 12.0);
    }

    private static void WriteWav(string path, float[] samples) {
        using (var fs = new FileStream(path, FileMode.Create, FileAccess.Write))
        using (var bw = new BinaryWriter(fs)) {
            int dataBytes = samples.Length * 2;
            bw.Write(new char[] { 'R', 'I', 'F', 'F' });
            bw.Write(36 + dataBytes);
            bw.Write(new char[] { 'W', 'A', 'V', 'E' });
            bw.Write(new char[] { 'f', 'm', 't', ' ' });
            bw.Write(16);
            bw.Write((short)1); // PCM
            bw.Write((short)1); // Mono (compact & crisp for mobile)
            bw.Write(SampleRate);
            bw.Write(SampleRate * 2);
            bw.Write((short)2);
            bw.Write((short)16);
            bw.Write(new char[] { 'd', 'a', 't', 'a' });
            bw.Write(dataBytes);
            for (int i = 0; i < samples.Length; i++) {
                float clamped = Math.Max(-0.98f, Math.Min(0.98f, samples[i]));
                short pcm = (short)(clamped * 32767.0f);
                bw.Write(pcm);
            }
        }
    }

    private static double Saw(double phase) {
        double f = phase - Math.Floor(phase);
        return 2.0 * f - 1.0;
    }

    private static double Triangle(double phase) {
        double f = phase - Math.Floor(phase);
        return 4.0 * Math.Abs(f - 0.5) - 1.0;
    }

    public static void BuildAll(string bgmDir, string sfxDir) {
        // 1. Hub Meridian Theme (16s seamless loop, heroic anime sky citadel arp + warm pads)
        BuildHubTheme(Path.Combine(bgmDir, "bgm_hub_meridian.wav"));
        // 2. Battle Vanguard Theme (12s seamless loop, driving anime tactical synth + lead + pulse drums)
        BuildBattleTheme(Path.Combine(bgmDir, "bgm_battle_vanguard.wav"), false);
        // 3. Boss Eclipse Theme (12s seamless loop, dramatic minor orchestral-synth pulse)
        BuildBattleTheme(Path.Combine(bgmDir, "bgm_boss_eclipse.wav"), true);

        // UI & Combat SFX
        BuildToneSweep(Path.Combine(sfxDir, "sfx_ui_tap.wav"), 0.08, 720, 980, 0.28);
        BuildChordChime(Path.Combine(sfxDir, "sfx_ui_confirm.wav"), new double[] { 74, 78, 81 }, 0.24, 0.30);
        BuildToneSweep(Path.Combine(sfxDir, "sfx_ui_back.wav"), 0.11, 560, 340, 0.26);
        BuildToneSweep(Path.Combine(sfxDir, "sfx_ui_error.wav"), 0.18, 220, 155, 0.32);

        BuildSlash(Path.Combine(sfxDir, "sfx_slash.wav"), 0.22, false);
        BuildSlash(Path.Combine(sfxDir, "sfx_crit.wav"), 0.34, true);
        BuildMagic(Path.Combine(sfxDir, "sfx_magic.wav"), 0.42);
        BuildChordChime(Path.Combine(sfxDir, "sfx_heal.wav"), new double[] { 76, 80, 83, 88 }, 0.55, 0.32);
        BuildUltimate(Path.Combine(sfxDir, "sfx_ultimate.wav"), 0.85);
        BuildChordChime(Path.Combine(sfxDir, "sfx_summon_ssr.wav"), new double[] { 62, 66, 69, 74, 78, 86 }, 1.15, 0.38);
        BuildChordChime(Path.Combine(sfxDir, "sfx_level_up.wav"), new double[] { 69, 73, 76, 81 }, 0.62, 0.34);
        BuildFanfare(Path.Combine(sfxDir, "sfx_victory.wav"), true);
        BuildFanfare(Path.Combine(sfxDir, "sfx_defeat.wav"), false);
    }

    private static void BuildHubTheme(string path) {
        double dur = 16.0;
        int n = (int)(dur * SampleRate);
        float[] buf = new float[n];
        // Progression: Dmaj7 -> Bm7 -> Gmaj7 -> A6 (4 seconds per bar)
        int[][] chords = new int[][] {
            new int[] { 50, 57, 62, 66, 69 },
            new int[] { 47, 54, 59, 62, 66 },
            new int[] { 43, 50, 55, 59, 62 },
            new int[] { 45, 52, 57, 61, 64 }
        };
        int[] melody = new int[] {
            74, 76, 78, 81, 78, 76, 74, 73,
            71, 74, 78, 81, 79, 78, 76, 74,
            71, 74, 76, 79, 78, 76, 74, 71,
            73, 76, 78, 81, 83, 81, 78, 76
        };

        for (int i = 0; i < n; i++) {
            double t = (double)i / SampleRate;
            int bar = ((int)(t / 4.0)) % 4;
            double barT = t % 4.0;
            double sample = 0.0;

            // Warm pad chord
            for (int c = 0; c < chords[bar].Length; c++) {
                double hz = MidiToHz(chords[bar][c]);
                sample += Math.Sin(2.0 * Math.PI * hz * t) * 0.065;
            }
            // Flowing harp arpeggio (eighth notes = 0.25s)
            int arpStep = (int)(barT / 0.25);
            double arpLocal = barT % 0.25;
            int arpNote = chords[bar][arpStep % chords[bar].Length] + 12;
            double arpEnv = Math.Exp(-arpLocal * 9.5);
            sample += Triangle(MidiToHz(arpNote) * t) * arpEnv * 0.14;

            // Gentle crystalline lead melody (0.5s notes)
            int melIdx = ((int)(t / 0.5)) % melody.Length;
            double melLocal = t % 0.5;
            double melEnv = Math.Min(1.0, melLocal / 0.03) * Math.Exp(-melLocal * 3.2);
            double melHz = MidiToHz(melody[melIdx]);
            sample += (Math.Sin(2.0 * Math.PI * melHz * t) * 0.7 + Math.Sin(4.0 * Math.PI * melHz * t) * 0.3) * melEnv * 0.16;

            // Smooth loop edge micro-fade (10ms)
            if (i < 441) sample *= (i / 441.0);
            if (i > n - 441) sample *= ((n - i) / 441.0);
            buf[i] = (float)(sample * 0.75);
        }
        WriteWav(path, buf);
    }

    private static void BuildBattleTheme(string path, bool isBoss) {
        double dur = 12.0;
        int n = (int)(dur * SampleRate);
        float[] buf = new float[n];
        double stepDur = isBoss ? 0.1875 : 0.25; // Faster pulse for boss
        int[] bassSeq = isBoss
            ? new int[] { 36, 36, 43, 36, 39, 39, 46, 39, 41, 41, 48, 41, 43, 44, 43, 38 }
            : new int[] { 40, 40, 47, 40, 43, 43, 50, 43, 45, 45, 52, 45, 47, 47, 50, 47 };
        int[] leadSeq = isBoss
            ? new int[] { 72, 75, 79, 78, 75, 72, 70, 72, 74, 75, 79, 82, 80, 79, 75, 74 }
            : new int[] { 76, 79, 83, 81, 79, 76, 74, 76, 79, 83, 86, 83, 81, 79, 78, 76 };

        Random rng = new Random(isBoss ? 909 : 404);
        for (int i = 0; i < n; i++) {
            double t = (double)i / SampleRate;
            int step = (int)(t / stepDur);
            double local = t % stepDur;

            // Driving synth bass
            double bassHz = MidiToHz(bassSeq[step % bassSeq.Length]);
            double bassEnv = Math.Exp(-local * 7.0);
            double bass = (Saw(bassHz * t) * 0.45 + Math.Sin(2.0 * Math.PI * bassHz * t) * 0.55) * bassEnv * 0.22;

            // Anime synth lead
            int leadStep = (int)(t / (stepDur * 2.0));
            double leadLocal = t % (stepDur * 2.0);
            double leadHz = MidiToHz(leadSeq[leadStep % leadSeq.Length]);
            double leadEnv = Math.Min(1.0, leadLocal / 0.015) * Math.Exp(-leadLocal * 2.6);
            double lead = (Saw(leadHz * t) * 0.35 + Triangle(leadHz * t) * 0.65) * leadEnv * 0.17;

            // Kick + hi-hat pulse
            double kickEnv = Math.Exp(-local * 26.0);
            double kickFreq = 45.0 + 95.0 * Math.Exp(-local * 32.0);
            double kick = (step % 2 == 0) ? Math.Sin(2.0 * Math.PI * kickFreq * local) * kickEnv * 0.26 : 0.0;
            double hat = (step % 2 == 1 && local < 0.04) ? (rng.NextDouble() * 2.0 - 1.0) * Math.Exp(-local * 70.0) * 0.10 : 0.0;

            double sample = bass + lead + kick + hat;
            if (i < 441) sample *= (i / 441.0);
            if (i > n - 441) sample *= ((n - i) / 441.0);
            buf[i] = (float)(sample * 0.78);
        }
        WriteWav(path, buf);
    }

    private static void BuildToneSweep(string path, double dur, double f0, double f1, double vol) {
        int n = (int)(dur * SampleRate);
        float[] buf = new float[n];
        double phase = 0.0;
        for (int i = 0; i < n; i++) {
            double u = (double)i / n;
            double f = f0 + (f1 - f0) * u;
            phase += f / SampleRate;
            double env = Math.Sin(Math.PI * Math.Min(1.0, u / 0.15)) * (1.0 - u);
            if (u > 0.15) env = (1.0 - u);
            buf[i] = (float)(Math.Sin(2.0 * Math.PI * phase) * env * vol);
        }
        WriteWav(path, buf);
    }

    private static void BuildChordChime(string path, double[] midiNotes, double dur, double vol) {
        int n = (int)(dur * SampleRate);
        float[] buf = new float[n];
        for (int i = 0; i < n; i++) {
            double t = (double)i / SampleRate;
            double s = 0.0;
            for (int k = 0; k < midiNotes.Length; k++) {
                double delay = k * 0.055;
                if (t < delay) continue;
                double lt = t - delay;
                double hz = MidiToHz(midiNotes[k]);
                double env = Math.Min(1.0, lt / 0.01) * Math.Exp(-lt * 4.5);
                s += (Math.Sin(2.0 * Math.PI * hz * lt) * 0.72 + Triangle(hz * 2.0 * lt) * 0.28) * env;
            }
            buf[i] = (float)(s * vol / Math.Max(1.0, midiNotes.Length * 0.45));
        }
        WriteWav(path, buf);
    }

    private static void BuildSlash(string path, double dur, bool crit) {
        int n = (int)(dur * SampleRate);
        float[] buf = new float[n];
        Random rng = new Random(crit ? 77 : 33);
        double phase = 0.0;
        for (int i = 0; i < n; i++) {
            double t = (double)i / SampleRate;
            double u = (double)i / n;
            double noise = (rng.NextDouble() * 2.0 - 1.0) * Math.Exp(-u * 8.5) * 0.35;
            double f = (crit ? 1400.0 : 950.0) * Math.Exp(-u * 3.8) + 120.0;
            phase += f / SampleRate;
            double ring = Saw(phase) * Math.Exp(-u * 6.5) * (crit ? 0.35 : 0.22);
            double punch = Math.Sin(2.0 * Math.PI * (crit ? 110.0 : 85.0) * t) * Math.Exp(-u * 14.0) * (crit ? 0.40 : 0.22);
            buf[i] = (float)(noise + ring + punch);
        }
        WriteWav(path, buf);
    }

    private static void BuildMagic(string path, double dur) {
        int n = (int)(dur * SampleRate);
        float[] buf = new float[n];
        for (int i = 0; i < n; i++) {
            double t = (double)i / SampleRate;
            double u = (double)i / n;
            double env = Math.Min(1.0, u / 0.08) * Math.Exp(-u * 3.5);
            double f1 = 440.0 + 520.0 * u;
            double f2 = 660.0 + 780.0 * Math.Sin(u * Math.PI);
            double s = (Math.Sin(2.0 * Math.PI * f1 * t) + Math.Sin(2.0 * Math.PI * f2 * t) * 0.6) * env * 0.28;
            buf[i] = (float)s;
        }
        WriteWav(path, buf);
    }

    private static void BuildUltimate(string path, double dur) {
        int n = (int)(dur * SampleRate);
        float[] buf = new float[n];
        Random rng = new Random(1337);
        double phase = 0.0;
        for (int i = 0; i < n; i++) {
            double t = (double)i / SampleRate;
            double u = (double)i / n;
            double s = 0.0;
            if (u < 0.38) {
                double r = u / 0.38;
                double f = 220.0 + 1320.0 * r * r;
                phase += f / SampleRate;
                s = (Math.Sin(2.0 * Math.PI * phase) * 0.6 + Saw(phase * 0.5) * 0.4) * r * 0.38;
            } else {
                double b = (u - 0.38) / 0.62;
                double boom = Math.Sin(2.0 * Math.PI * (75.0 - 35.0 * b) * t) * Math.Exp(-b * 5.0) * 0.48;
                double sparkle = Math.Sin(2.0 * Math.PI * 1046.5 * t) * Math.Exp(-b * 6.0) * 0.20;
                double burst = (rng.NextDouble() * 2.0 - 1.0) * Math.Exp(-b * 9.0) * 0.22;
                s = boom + sparkle + burst;
            }
            buf[i] = (float)s;
        }
        WriteWav(path, buf);
    }

    private static void BuildFanfare(string path, bool victory) {
        double[] notes = victory ? new double[] { 62, 66, 69, 74, 78, 86 } : new double[] { 64, 62, 60, 57 };
        double dur = victory ? 1.25 : 0.95;
        int n = (int)(dur * SampleRate);
        float[] buf = new float[n];
        for (int i = 0; i < n; i++) {
            double t = (double)i / SampleRate;
            double s = 0.0;
            for (int k = 0; k < notes.Length; k++) {
                double delay = k * (victory ? 0.11 : 0.16);
                if (t < delay) continue;
                double lt = t - delay;
                double hz = MidiToHz(notes[k]);
                double env = Math.Min(1.0, lt / 0.015) * Math.Exp(-lt * (victory ? 3.2 : 3.8));
                s += (Triangle(hz * lt) * 0.6 + Math.Sin(2.0 * Math.PI * hz * lt) * 0.4) * env;
            }
            buf[i] = (float)(s * 0.25);
        }
        WriteWav(path, buf);
    }
}
"@

Add-Type -TypeDefinition $csharp -Language CSharp
[LegendsAudioSynth]::BuildAll($BgmDir, $SfxDir)
Write-Host "Synthesized BGM and SFX WAV library into $BgmDir and $SfxDir" -ForegroundColor Green
