Add-Type -AssemblyName System.Drawing

$base = 'C:/Users/林俊龙/cc学习/桌面宠物/DesktopPet/Assets'
$charPath = "$base/character.png"
$dl = 'C:/Users/林俊龙/Downloads'

# Get the 3 AI image paths
$aiReading = Get-ChildItem "$dl/jimeng-2026-05-27-2465-*.png" | Select-Object -First 1
$aiFishing = Get-ChildItem "$dl/jimeng-2026-05-27-5216-*.png" | Select-Object -First 1
$aiSleep   = Get-ChildItem "$dl/jimeng-2026-05-27-5320-*.png" | Select-Object -First 1

# Target character size
$charW = 151
$charH = 200
$pad = 60
$canvasW = $charW + $pad * 2
$canvasH = $charH + $pad * 2

# Load original character
$charImg = [System.Drawing.Image]::FromFile($charPath)

# Helper: remove white/gray background from an image
function Remove-BG($img) {
    $bmp = New-Object System.Drawing.Bitmap($img)
    for ($y = 0; $y -lt $bmp.Height; $y++) {
        for ($x = 0; $x -lt $bmp.Width; $x++) {
            $p = $bmp.GetPixel($x, $y)
            if ($p.R -gt 240 -and $p.G -gt 240 -and $p.B -gt 240) {
                $bmp.SetPixel($x, $y, [System.Drawing.Color]::Transparent)
            }
        }
    }
    return $bmp
}

# Helper: resize image to target size
function Resize-Char($img) {
    $bmp = New-Object System.Drawing.Bitmap($charW, $charH)
    $g = [System.Drawing.Graphics]::FromImage($bmp)
    $g.InterpolationMode = 'HighQualityBicubic'
    $g.SmoothingMode = 'AntiAlias'
    # Calculate scale to fit within charW x charH while maintaining aspect ratio
    $scale = [Math]::Min($charW / $img.Width, $charH / $img.Height)
    $newW = [int]($img.Width * $scale)
    $newH = [int]($img.Height * $scale)
    $x = ($charW - $newW) / 2
    $y = ($charH - $newH) / 2
    $g.Clear([System.Drawing.Color]::Transparent)
    $g.DrawImage($img, $x, $y, $newW, $newH)
    $g.Dispose()
    return $bmp
}

# Helper: create a new frame canvas and draw
function New-Frame($path, $action) {
    $bmp = New-Object System.Drawing.Bitmap($canvasW, $canvasH)
    $g = [System.Drawing.Graphics]::FromImage($bmp)
    $g.InterpolationMode = 'HighQualityBicubic'
    $g.SmoothingMode = 'AntiAlias'
    $g.TranslateTransform($pad, $pad)
    & $action $g
    $g.Dispose()
    $bmp.Save($path, [System.Drawing.Imaging.ImageFormat]::Png)
    $bmp.Dispose()
}

# Helper: draw character with transforms
function DrawChar($g, $dx, $dy, $sx, $sy, $angle, $img) {
    $cw = $img.Width
    $ch = $img.Height
    $g.TranslateTransform($dx + $cw/2, $dy + $ch/2)
    if ($angle -ne 0) { $g.RotateTransform($angle) }
    $g.ScaleTransform($sx, $sy)
    $g.TranslateTransform(-$cw/2, -$ch/2)
    $g.DrawImage($img, 0, 0, $cw, $ch)
}

Write-Output "=== Processing AI images ==="

# Process Reading image
Write-Output "Processing Reading pose..."
$readingRaw = [System.Drawing.Image]::FromFile($aiReading.FullName)
$readingBG = Remove-BG $readingRaw
$readingImg = Resize-Char $readingBG
$readingImg.Save("$base/pose_reading.png", [System.Drawing.Imaging.ImageFormat]::Png)
$readingRaw.Dispose(); $readingBG.Dispose()
Write-Output "  Reading pose saved: $($readingImg.Width)x$($readingImg.Height)"

# Process Fishing image
Write-Output "Processing Fishing pose..."
$fishingRaw = [System.Drawing.Image]::FromFile($aiFishing.FullName)
$fishingBG = Remove-BG $fishingRaw
$fishingImg = Resize-Char $fishingBG
$fishingImg.Save("$base/pose_fishing.png", [System.Drawing.Imaging.ImageFormat]::Png)
$fishingRaw.Dispose(); $fishingBG.Dispose()
Write-Output "  Fishing pose saved: $($fishingImg.Width)x$($fishingImg.Height)"

# Process Sleep image
Write-Output "Processing Sleep pose..."
$sleepRaw = [System.Drawing.Image]::FromFile($aiSleep.FullName)
$sleepBG = Remove-BG $sleepRaw
$sleepImg = Resize-Char $sleepBG
$sleepImg.Save("$base/pose_sleep.png", [System.Drawing.Imaging.ImageFormat]::Png)
$sleepRaw.Dispose(); $sleepBG.Dispose()
Write-Output "  Sleep pose saved: $($sleepImg.Width)x$($sleepImg.Height)"

# Reload all images to avoid disposal issues
$charImg.Dispose()
$readingImg.Dispose()
$fishingImg.Dispose()
$sleepImg.Dispose()

$charImg   = [System.Drawing.Image]::FromFile($charPath)
$readingImg = [System.Drawing.Image]::FromFile("$base/pose_reading.png")
$fishingImg = [System.Drawing.Image]::FromFile("$base/pose_fishing.png")
$sleepImg   = [System.Drawing.Image]::FromFile("$base/pose_sleep.png")

Write-Output ""
Write-Output "=== Generating animation frames ==="

# ===== IDLE: 4 frames from original character =====
Write-Output "Idle (4 frames)..."
$idleData = @(
    @(0, 0, 1.0, 1.0, 0),
    @(0, -4, 1.02, 1.03, 0),
    @(0, 0, 1.0, 1.0, 0),
    @(0, 4, 0.98, 0.97, 0)
)
for ($i=0; $i -lt $idleData.Count; $i++) {
    $d = $idleData[$i]
    $idx = $i.ToString('D2')
    New-Frame "$base/Animations/idle/${idx}.png" { param($g)
        DrawChar $g $d[0] $d[1] $d[2] $d[3] $d[4] $charImg
    }
}

# ===== WALK: 8 frames from original character =====
Write-Output "Walk (8 frames)..."
$walkData = @(
    @(0, 0, 1.0, 1.0, 0),
    @(15, -10, 1.0, 1.0, -4),
    @(30, 0, 1.0, 1.0, 0),
    @(45, -10, 1.0, 1.0, 4),
    @(60, 0, 1.0, 1.0, 0),
    @(75, -10, 1.0, 1.0, -4),
    @(90, 0, 1.0, 1.0, 0),
    @(105, -10, 1.0, 1.0, 4)
)
for ($i=0; $i -lt $walkData.Count; $i++) {
    $d = $walkData[$i]
    $idx = $i.ToString('D2')
    New-Frame "$base/Animations/walk/${idx}.png" { param($g)
        DrawChar $g $d[0] $d[1] $d[2] $d[3] $d[4] $charImg
    }
}

# ===== REACT: 6 frames from original character =====
Write-Output "React (6 frames)..."
$reactData = @(
    @(0, 0, 1.0, 1.0, 0),
    @(0, -15, 1.10, 1.10, 0),
    @(0, -25, 1.18, 1.18, 0),
    @(0, -10, 1.08, 1.08, 0),
    @(0, 3, 0.94, 0.94, 0),
    @(0, 0, 1.0, 1.0, 0)
)
for ($i=0; $i -lt $reactData.Count; $i++) {
    $d = $reactData[$i]
    $idx = $i.ToString('D2')
    New-Frame "$base/Animations/react/${idx}.png" { param($g)
        DrawChar $g $d[0] $d[1] $d[2] $d[3] $d[4] $charImg
    }
}

# ===== DRAG: 4 frames from original character =====
Write-Output "Drag (4 frames)..."
$dragData = @(
    @(0, -5, 1.0, 1.0, -3),
    @(0, -8, 1.0, 1.0, 3),
    @(0, -5, 1.0, 1.0, -3),
    @(0, -8, 1.0, 1.0, 3)
)
for ($i=0; $i -lt $dragData.Count; $i++) {
    $d = $dragData[$i]
    $idx = $i.ToString('D2')
    New-Frame "$base/Animations/drag/${idx}.png" { param($g)
        DrawChar $g $d[0] $d[1] $d[2] $d[3] $d[4] $charImg
    }
}

# ===== DRINK: 6 frames from original character =====
Write-Output "Drink (6 frames)..."
$drinkData = @(
    @(0, 0, 1.0, 1.0, 0),
    @(0, -8, 1.04, 1.06, -3),
    @(0, -12, 1.05, 1.08, -4),
    @(0, -6, 1.03, 1.04, -2),
    @(0, -10, 1.05, 1.07, -4),
    @(0, 0, 1.0, 1.0, 0)
)
for ($i=0; $i -lt $drinkData.Count; $i++) {
    $d = $drinkData[$i]
    $idx = $i.ToString('D2')
    New-Frame "$base/Animations/drink/${idx}.png" { param($g)
        DrawChar $g $d[0] $d[1] $d[2] $d[3] $d[4] $charImg
    }
}

# ===== READING: 6 frames from AI reading pose =====
Write-Output "Reading (6 frames)..."
$readFrames = @(
    @(0, 0, 1.0, 1.0, 0),
    @(0, -2, 1.02, 1.02, 0),
    @(0, 0, 1.0, 1.0, 0),
    @(0, -1, 1.01, 1.01, 1),
    @(0, 0, 1.0, 1.0, 0),
    @(0, -2, 1.02, 1.02, -1)
)
for ($i=0; $i -lt $readFrames.Count; $i++) {
    $d = $readFrames[$i]
    $idx = $i.ToString('D2')
    New-Frame "$base/Animations/reading/${idx}.png" { param($g)
        DrawChar $g $d[0] $d[1] $d[2] $d[3] $d[4] $readingImg
    }
}

# ===== FISHING Cast: 4 frames from AI fishing pose =====
Write-Output "Fishing Cast (4 frames)..."
$castData = @(
    @(0, 0, 1.0, 1.0, -12),
    @(0, -10, 1.0, 1.0, -5),
    @(10, -5, 1.0, 1.0, 8),
    @(20, 5, 1.0, 1.0, 3)
)
for ($i=0; $i -lt $castData.Count; $i++) {
    $d = $castData[$i]
    $idx = $i.ToString('D2')
    New-Frame "$base/Animations/fishing/cast_${idx}.png" { param($g)
        DrawChar $g $d[0] $d[1] $d[2] $d[3] $d[4] $fishingImg
    }
}

# ===== FISHING Wait: 4 frames from AI fishing pose =====
Write-Output "Fishing Wait (4 frames)..."
$waitData = @(
    @(0, 0, 1.0, 1.0, 0),
    @(0, -2, 1.01, 1.01, 1),
    @(0, 0, 1.0, 1.0, -1),
    @(0, -2, 1.01, 1.0, 0)
)
for ($i=0; $i -lt $waitData.Count; $i++) {
    $d = $waitData[$i]
    $idx = $i.ToString('D2')
    New-Frame "$base/Animations/fishing/wait_${idx}.png" { param($g)
        DrawChar $g $d[0] $d[1] $d[2] $d[3] $d[4] $fishingImg
    }
}

# ===== FISHING Fight: 8 frames from AI fishing pose =====
Write-Output "Fishing Fight (8 frames)..."
$fightData = @(
    @(-15, -8, 1.0, 1.0, -18),
    @(-25, -15, 1.0, 1.0, -25),
    @(10, -10, 1.0, 1.0, 12),
    @(20, -18, 1.0, 1.0, 20),
    @(-20, -8, 1.0, 1.0, -20),
    @(15, -12, 1.0, 1.0, 15),
    @(-10, -10, 1.0, 1.0, -15),
    @(5, -5, 1.0, 1.0, 5)
)
for ($i=0; $i -lt $fightData.Count; $i++) {
    $d = $fightData[$i]
    $idx = $i.ToString('D2')
    New-Frame "$base/Animations/fishing/fight_${idx}.png" { param($g)
        DrawChar $g $d[0] $d[1] $d[2] $d[3] $d[4] $fishingImg
    }
}

# ===== FISHING Land: 6 frames from AI fishing pose =====
Write-Output "Fishing Land (6 frames)..."
$landData = @(
    @(0, 0, 1.0, 1.0, 0),
    @(0, -15, 1.25, 1.25, -22),
    @(0, -10, 1.15, 1.15, -10),
    @(0, 5, 0.90, 0.90, 6),
    @(0, -3, 1.05, 1.05, -4),
    @(0, 0, 1.0, 1.0, 0)
)
for ($i=0; $i -lt $landData.Count; $i++) {
    $d = $landData[$i]
    $idx = $i.ToString('D2')
    New-Frame "$base/Animations/fishing/land_${idx}.png" { param($g)
        DrawChar $g $d[0] $d[1] $d[2] $d[3] $d[4] $fishingImg
    }
}

# ===== SLEEP: 6 frames from AI sleep pose =====
Write-Output "Sleep (6 frames)..."
$sleepFrames = @(
    @(0, 0, 1.0, 1.0, 0),
    @(0, 2, 1.01, 1.01, 0),
    @(0, 0, 1.0, 1.0, 0),
    @(0, 3, 1.02, 1.02, 0),
    @(0, 0, 1.0, 1.0, 0),
    @(0, 2, 1.01, 1.01, 0)
)
for ($i=0; $i -lt $sleepFrames.Count; $i++) {
    $d = $sleepFrames[$i]
    $idx = $i.ToString('D2')
    New-Frame "$base/Animations/sleep/${idx}.png" { param($g)
        DrawChar $g $d[0] $d[1] $d[2] $d[3] $d[4] $sleepImg
    }
    # Add Zzz text on some frames
    if ($i -eq 0) {
        $font = New-Object System.Drawing.Font('Arial', 14, [System.Drawing.FontStyle]::Bold)
        $brush = New-Object System.Drawing.SolidBrush([System.Drawing.Color]::FromArgb(180, 100, 100, 120))
        $bmp2 = [System.Drawing.Bitmap]::FromFile("$base/Animations/sleep/${idx}.png")
        $g2 = [System.Drawing.Graphics]::FromImage($bmp2)
        $g2.DrawString('z', $font, $brush, $pad + $charW + 5, $pad - 10)
        $g2.Dispose()
        $bmp2.Save("$base/Animations/sleep/${idx}.png", [System.Drawing.Imaging.ImageFormat]::Png)
        $bmp2.Dispose()
        $font.Dispose(); $brush.Dispose()
    }
}

# Cleanup
$charImg.Dispose(); $readingImg.Dispose(); $fishingImg.Dispose(); $sleepImg.Dispose()

Write-Output ""
Write-Output "=== ALL DONE ==="
# Count all frames
$dirs = @('idle','walk','react','drag','reading','fishing','drink','sleep')
foreach ($d in $dirs) {
    $count = (Get-ChildItem "$base/Animations/$d/*.png").Count
    Write-Output "$d`: $count frames"
}
