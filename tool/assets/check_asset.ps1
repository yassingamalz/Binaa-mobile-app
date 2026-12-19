<#
.SYNOPSIS
  Automatic quality check of one generated PNG asset (size, transparency, padding), plus previews
  on a light and a dark background for Claude's visual check.

.DESCRIPTION
  Procedure: design/asset-generation-codex.md. Uses .NET System.Drawing (no Python/Pillow needed on Windows).

  Automatic checks (exit code 1 if one fails):
    - pixel size equals -Size
    - transparent assets: corners and edges fully transparent, subject inside the canvas with at least
      -MinPaddingPercent on every side
  Reported for the visual check:
    - alpha statistics (subject opacity, faint halo pixels)
    - previews <name>.on-light.png and <name>.on-dark.png next to the file, in a 'previews' folder

  -Reframe 10 writes <name>.framed.png: subject cropped (alpha >= 16), scaled to fit inside 10% padding and
  centred, so a set of icons has the same visual size.

  -Clean writes <name>.clean.png: faint halo removed (alpha < 16 -> 0) and subject made fully opaque
  (alpha >= 240 -> 255, linear in between), the same rule as clean_ar018.py.

.EXAMPLE
  powershell -File tool/assets/check_asset.ps1 -Path $env:USERPROFILE\codex-image-work\AR-028\apple_red.png -Clean
#>
param(
  [Parameter(Mandatory)] [string] $Path,
  [int] $Size = 1024,
  [double] $MinPaddingPercent = 8,
  [switch] $Opaque,     # scenes: no transparency expected
  [switch] $Clean,
  [double] $Reframe = 0  # e.g. 10: writes <name>.framed.png, subject cropped, centred, fitted inside this padding (%)
)
$ErrorActionPreference = 'Stop'
Add-Type -AssemblyName System.Drawing
if (-not ('AssetCheck' -as [type])) {
Add-Type -ReferencedAssemblies System.Drawing -TypeDefinition @'
using System; using System.Drawing; using System.Drawing.Imaging; using System.Runtime.InteropServices;
public static class AssetCheck {
  public static byte[] Read(Bitmap bmp, out int stride) {
    var d = bmp.LockBits(new Rectangle(0, 0, bmp.Width, bmp.Height), ImageLockMode.ReadOnly, PixelFormat.Format32bppArgb);
    stride = d.Stride; var b = new byte[d.Stride * bmp.Height]; Marshal.Copy(d.Scan0, b, 0, b.Length); bmp.UnlockBits(d); return b;
  }
  // returns: transparent, faint (1..15), semi (16..239), opaque (240..255), minx, miny, maxx, maxy, edgeVisible
  public static long[] Stats(Bitmap bmp) {
    int s; var b = Read(bmp, out s); int W = bmp.Width, H = bmp.Height;
    long t = 0, f = 0, m = 0, o = 0, edge = 0; int minx = W, miny = H, maxx = -1, maxy = -1;
    for (int y = 0; y < H; y++) for (int x = 0; x < W; x++) {
      byte a = b[y * s + x * 4 + 3];
      if (a == 0) t++; else if (a < 16) f++; else if (a < 240) m++; else o++;
      if (a >= 16) { if (x < minx) minx = x; if (y < miny) miny = y; if (x > maxx) maxx = x; if (y > maxy) maxy = y;
        if (x == 0 || y == 0 || x == W - 1 || y == H - 1) edge++; }
    }
    return new long[] { t, f, m, o, minx, miny, maxx, maxy, edge };
  }
  public static void Clean(Bitmap src, string outPath) {
    int s; var b = Read(src, out s);
    for (int i = 3; i < b.Length; i += 4) { int a = b[i];
      b[i] = (byte)(a < 16 ? 0 : a >= 240 ? 255 : (a - 16) * 255 / (240 - 16)); }
    var dst = new Bitmap(src.Width, src.Height, PixelFormat.Format32bppArgb);
    var d = dst.LockBits(new Rectangle(0, 0, dst.Width, dst.Height), ImageLockMode.WriteOnly, PixelFormat.Format32bppArgb);
    Marshal.Copy(b, 0, d.Scan0, b.Length); dst.UnlockBits(d); dst.Save(outPath, ImageFormat.Png); dst.Dispose();
  }
  public static void Reframe(Bitmap src, int minx, int miny, int maxx, int maxy, double padPct, string outPath) {
    int W = src.Width, H = src.Height, bw = maxx - minx + 1, bh = maxy - miny + 1;
    double box = W * (1 - 2 * padPct / 100.0), k = Math.Min(box / bw, box / bh);
    int nw = (int)Math.Round(bw * k), nh = (int)Math.Round(bh * k);
    var dst = new Bitmap(W, H, PixelFormat.Format32bppArgb);
    using (var g = Graphics.FromImage(dst)) {
      g.Clear(Color.Transparent);
      g.InterpolationMode = System.Drawing.Drawing2D.InterpolationMode.HighQualityBicubic;
      g.PixelOffsetMode = System.Drawing.Drawing2D.PixelOffsetMode.HighQuality;
      g.CompositingMode = System.Drawing.Drawing2D.CompositingMode.SourceCopy;
      using (var ia = new ImageAttributes()) { ia.SetWrapMode(System.Drawing.Drawing2D.WrapMode.TileFlipXY);
        g.DrawImage(src, new Rectangle((W - nw) / 2, (H - nh) / 2, nw, nh), minx, miny, bw, bh, GraphicsUnit.Pixel, ia); }
    }
    dst.Save(outPath, ImageFormat.Png); dst.Dispose();
  }
  public static void Preview(Bitmap src, Color bg, string outPath) {
    var p = new Bitmap(src.Width, src.Height);
    using (var g = Graphics.FromImage(p)) { g.Clear(bg); g.DrawImage(src, 0, 0, src.Width, src.Height); }
    p.Save(outPath, ImageFormat.Png); p.Dispose();
  }
}
'@
}

$full = (Resolve-Path $Path).Path
$bmp = [System.Drawing.Bitmap]::new($full)
$fails = @()
try {
  $W = $bmp.Width; $H = $bmp.Height; $n = [double]($W * $H)
  if ($W -ne $Size -or $H -ne $Size) { $fails += "size is ${W}x${H}, expected ${Size}x${Size}" }
  $st = [AssetCheck]::Stats($bmp)
  $pct = { param($v) [math]::Round(100 * $v / $n, 1) }
  Write-Host ("File: {0}" -f $full)
  Write-Host ("Size: {0}x{1}, pixel format {2}" -f $W, $H, $bmp.PixelFormat)
  Write-Host ("Alpha: transparent {0}%, faint halo (1-15) {1}%, semi (16-239) {2}%, opaque (240-255) {3}%" -f (& $pct $st[0]), (& $pct $st[1]), (& $pct $st[2]), (& $pct $st[3]))
  if (-not $Opaque) {
    if ($st[0] -lt $n * 0.05) { $fails += 'almost no transparent pixels: background is probably not transparent' }
    if ($st[6] -lt 0) { $fails += 'image is empty' } else {
      $pad = @((100.0 * $st[4] / $W), (100.0 * $st[5] / $H), (100.0 * ($W - 1 - $st[6]) / $W), (100.0 * ($H - 1 - $st[7]) / $H))
      Write-Host ("Padding: left {0:N1}%, top {1:N1}%, right {2:N1}%, bottom {3:N1}%" -f $pad[0], $pad[1], $pad[2], $pad[3])
      if (($pad | Measure-Object -Minimum).Minimum -lt $MinPaddingPercent) { $fails += "padding under $MinPaddingPercent% on at least one side" }
      $dx = [math]::Abs($pad[0] - $pad[2]); if ($dx -gt 10) { Write-Warning ("subject off-centre horizontally by {0:N1} points" -f $dx) }
    }
    if ($st[8] -gt 0) { $fails += "subject touches the canvas edge ($($st[8]) pixels)" }
    if ($st[1] -gt $n * 0.001) { Write-Host "Note: faint halo pixels present; visible on dark backgrounds. Use -Clean if the dark preview shows specks." }
  }
  $prevDir = Join-Path (Split-Path $full) 'previews'
  New-Item -ItemType Directory -Force $prevDir | Out-Null
  $stem = [IO.Path]::GetFileNameWithoutExtension($full)
  [AssetCheck]::Preview($bmp, [System.Drawing.Color]::White, (Join-Path $prevDir "$stem.on-light.png"))
  [AssetCheck]::Preview($bmp, [System.Drawing.Color]::FromArgb(255, 32, 24, 40), (Join-Path $prevDir "$stem.on-dark.png"))
  Write-Host "Previews: $prevDir\$stem.on-light.png, $stem.on-dark.png"
  if ($Reframe -gt 0 -and $st[6] -ge 0) {
    $framedPath = Join-Path (Split-Path $full) "$stem.framed.png"
    [AssetCheck]::Reframe($bmp, [int]$st[4], [int]$st[5], [int]$st[6], [int]$st[7], $Reframe, $framedPath)
    Write-Host "Reframed copy ($Reframe% padding, centred): $framedPath (check it again before integrating)"
  }
  if ($Clean) {
    $cleanPath = Join-Path (Split-Path $full) "$stem.clean.png"
    [AssetCheck]::Clean($bmp, $cleanPath)
    Write-Host "Cleaned copy: $cleanPath (check it again before integrating)"
  }
} finally { $bmp.Dispose() }

Write-Host 'Visual check (Claude, on the previews): one subject, no text/letters/numbers/logos, same family as the references, recognisable at 64 px.'
if ($fails.Count) { $fails | ForEach-Object { Write-Host "FAIL: $_" }; exit 1 }
Write-Host 'Automatic checks: PASS'
