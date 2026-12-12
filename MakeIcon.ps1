$ErrorActionPreference = 'Stop'
Add-Type -AssemblyName PresentationCore,PresentationFramework,WindowsBase
$mark = [Windows.Markup.XamlReader]::Parse((Get-Content -Raw -LiteralPath "$PSScriptRoot\App\Theme.xaml"))["Brand"]
$ico = [IO.BinaryWriter]::new([IO.File]::Create("$PSScriptRoot\App\Finder.ico"))
try {
    $sizes = @(16,24,32,48,64,128,256)
    $ico.Write([uint16]0)
    $ico.Write([uint16]1)
    $ico.Write([uint16]$sizes.Count)
    $offset = 6 + 16 * $sizes.Count
    $frames = foreach ($size in $sizes) {
        $visual = [Windows.Media.DrawingVisual]::new()
        $context = $visual.RenderOpen()
        $context.DrawImage($mark,[Windows.Rect]::new(0,0,$size,$size))
        $context.Close()
        $image = [Windows.Media.Imaging.RenderTargetBitmap]::new($size,$size,96,96,[Windows.Media.PixelFormats]::Pbgra32)
        $image.Render($visual)
        $encoder = [Windows.Media.Imaging.PngBitmapEncoder]::new()
        $encoder.Frames.Add([Windows.Media.Imaging.BitmapFrame]::Create($image))
        $stream = [IO.MemoryStream]::new()
        $encoder.Save($stream)
        $ico.Write([byte]($size % 256))
        $ico.Write([byte]($size % 256))
        $ico.Write([uint16]0)
        $ico.Write([uint16]1)
        $ico.Write([uint16]32)
        $ico.Write([int]$stream.Length)
        $ico.Write([int]$offset)
        $offset += $stream.Length
        ,$stream.ToArray()
        $stream.Dispose()
    }
    foreach ($frame in $frames) { $ico.Write([byte[]]$frame) }
} finally { $ico.Dispose() }

