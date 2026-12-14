param([string]$Src, [string]$Res, [string]$Docs)
Add-Type -AssemblyName PresentationCore, WindowsBase
$fs = [IO.File]::OpenRead($Src)
$bmp = [Windows.Media.Imaging.BitmapDecoder]::Create($fs, 'None', 'OnLoad').Frames[0]
$fs.Close()
$orange = [Windows.Media.Color]::FromRgb(255, 122, 21)

function Save-Png($visual, [int]$size, [string]$path) {
  $rtb = [Windows.Media.Imaging.RenderTargetBitmap]::new($size, $size, 96, 96, [Windows.Media.PixelFormats]::Pbgra32)
  $rtb.Render($visual)
  $enc = New-Object Windows.Media.Imaging.PngBitmapEncoder
  $enc.Frames.Add([Windows.Media.Imaging.BitmapFrame]::Create($rtb))
  New-Item -ItemType Directory -Force (Split-Path $path) | Out-Null
  $out = [IO.File]::Create($path); $enc.Save($out); $out.Close()
}

# Ícone clássico: o quadrado laranja arredondado da imagem, cantos transparentes.
function New-Legacy([int]$size) {
  $dv = New-Object Windows.Media.DrawingVisual
  $dc = $dv.RenderOpen()
  $k = $size / 1194.0           # a área laranja vai de 30 a 1224 px
  $dc.PushClip(([Windows.Media.RectangleGeometry]::new(([Windows.Rect]::new(0, 0, $size, $size)), 318 * $k, 318 * $k)))
  $dc.DrawRectangle(([Windows.Media.SolidColorBrush]::new($orange)), $null, ([Windows.Rect]::new(0, 0, $size, $size)))
  $dc.DrawImage($bmp, ([Windows.Rect]::new(-30 * $k, -30 * $k, 1254 * $k, 1254 * $k)))
  $dc.Pop(); $dc.Close()
  $dv
}

# Ícone adaptável (Android 8+): fundo laranja e a mochila centralizada na zona segura.
function New-Foreground([int]$size) {
  $dv = New-Object Windows.Media.DrawingVisual
  $dc = $dv.RenderOpen()
  $dc.DrawRectangle(([Windows.Media.SolidColorBrush]::new($orange)), $null, ([Windows.Rect]::new(0, 0, $size, $size)))
  $s = $size * 0.30 / 1000 * 1254 / 1254   # mochila (~1000 px) ocupa ~30% do lado... ajustado abaixo
  $w = 1254 * $size * 0.78 / 1254 * 1254 / 1194
  $off = ($size - $w) / 2
  $k = $w / 1254
  $dc.PushClip(([Windows.Media.RectangleGeometry]::new(([Windows.Rect]::new($off + 44 * $k, $off + 44 * $k, 1166 * $k, 1166 * $k)), 300 * $k, 300 * $k)))
  $dc.DrawImage($bmp, ([Windows.Rect]::new($off, $off, $w, $w)))
  $dc.Pop(); $dc.Close()
  $dv
}

$dens = @{ mdpi = 48; hdpi = 72; xhdpi = 96; xxhdpi = 144; xxxhdpi = 192 }
foreach ($d in $dens.Keys) {
  $n = $dens[$d]
  Save-Png (New-Legacy $n) $n "$Res\mipmap-$d\ic_launcher.png"
  Save-Png (New-Foreground ($n * 2.25)) ($n * 2.25) "$Res\mipmap-$d\ic_launcher_foreground.png"
}
Save-Png (New-Legacy 512) 512 "$Docs\icone.png"
Save-Png (New-Foreground 432) 432 "$Docs\icone-adaptavel.png"
'ok'


