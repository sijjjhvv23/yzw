param([string]$InputPath, [string]$OutputFolder)
Add-Type -AssemblyName System.Drawing
Add-Type -AssemblyName System.Windows.Forms
$ErrorActionPreference = 'Stop'

function Convert-Png([string]$path, [string]$folder) {
    $source = [Drawing.Image]::FromFile($path)
    try {
        $canvas = [Drawing.Bitmap]::new($source.Width, $source.Height, [Drawing.Imaging.PixelFormat]::Format24bppRgb)
        try {
            if ($source.HorizontalResolution -gt 0 -and $source.VerticalResolution -gt 0) {
                $canvas.SetResolution($source.HorizontalResolution, $source.VerticalResolution)
            }
            $graphics = [Drawing.Graphics]::FromImage($canvas)
            try {
                $graphics.PageUnit = [Drawing.GraphicsUnit]::Pixel
                $graphics.Clear([Drawing.Color]::White)
                $bounds = [Drawing.Rectangle]::new(0, 0, $source.Width, $source.Height)
                $graphics.DrawImage($source, $bounds, $bounds, [Drawing.GraphicsUnit]::Pixel)
            } finally { $graphics.Dispose() }

            $name = [IO.Path]::GetFileNameWithoutExtension($path)
            $target = Join-Path $folder ($name + '.jpg')
            $index = 1
            while (Test-Path -LiteralPath $target) {
                $target = Join-Path $folder ("$name ($index).jpg")
                $index++
            }
            $stream = [IO.File]::Open($target, 'CreateNew', 'Write', 'None')
            try {
                try { $canvas.Save($stream, $jpeg, $quality) }
                finally { $stream.Dispose() }
                Write-Host ("{0} × {1} 像素 -> {2}" -f $canvas.Width, $canvas.Height, $target)
            } catch {
                [IO.File]::Delete($target)
                throw
            }
        } finally { $canvas.Dispose() }
    } finally { $source.Dispose() }
}

if ($InputPath -and $OutputFolder) {
    $paths = @((Resolve-Path -LiteralPath $InputPath -ErrorAction Stop).Path)
    $folder = (Resolve-Path -LiteralPath $OutputFolder -ErrorAction Stop).Path
} else {
    $owner = [Windows.Forms.Form]::new()
    $owner.TopMost = $true
    $owner.ShowInTaskbar = $false
    $owner.Opacity = 0
    try {
        $owner.Show()
        $owner.Activate()
        $picker = [Windows.Forms.OpenFileDialog]::new()
        $picker.Title = '选择 PNG 图片（可按 Ctrl 或 Shift 多选）'
        $picker.Filter = 'PNG 图片 (*.png)|*.png'
        $picker.Multiselect = $true
        try {
            if ($picker.ShowDialog($owner) -ne 'OK') { return }
            $paths = $picker.FileNames
        } finally { $picker.Dispose() }
        
        $folderPicker = [Windows.Forms.FolderBrowserDialog]::new()
        $folderPicker.Description = '选择 JPG 输出文件夹'
        $folderPicker.SelectedPath = [IO.Path]::GetDirectoryName($paths[0])
        try {
            if ($folderPicker.ShowDialog($owner) -ne 'OK') { return }
            $folder = $folderPicker.SelectedPath
        } finally { $folderPicker.Dispose() }
    } finally { $owner.Dispose() }
}

$jpeg = [Drawing.Imaging.ImageCodecInfo]::GetImageEncoders() | Where-Object MimeType -eq 'image/jpeg'
$quality = [Drawing.Imaging.EncoderParameters]::new(1)
$quality.Param[0] = [Drawing.Imaging.EncoderParameter]::new([Drawing.Imaging.Encoder]::Quality, [long]90)
$failed = 0
try {
    foreach ($path in $paths) {
        try {
            Convert-Png $path $folder
            Write-Host "已转换 $path"
        } catch {
            $failed++
            Write-Host "失败 $path - $_"
        }
    }
} finally { $quality.Dispose() }
$message = "成功 $($paths.Count - $failed) 张，失败 $failed 张。输出目录为 $folder"
if ($failed) { $message += [Environment]::NewLine + '请查看命令窗口中的失败原因。' }
if ($InputPath -and $OutputFolder) { Write-Host $message } else { [void][Windows.Forms.MessageBox]::Show($message, 'PNG 批量转 JPG') }
if ($failed) { exit 1 }
